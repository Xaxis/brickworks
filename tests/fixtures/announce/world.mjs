// supabase/announce.sql and announce2.sql in a test's Postgres
// (tests/fixtures/beta/pg.mjs), after the console's own files, for api_check.mjs here and the local
// server's stand-in (tools/web/announce_stand_in.mjs): the files themselves
// answer, as PostgREST calls them.
//
// The notifications' marks are stood in for, with the columns announce.sql
// reads. Its notification_rows reads the notifications' own files' tables,
// which this world does not hold: it is made unchecked and never run here;
// tools/announce_try.sql runs it on the project's own, rolled back.
import { readFileSync } from "node:fs";
import { startPostgres } from "../beta/pg.mjs";
import { NEEDS3, STAND_INS } from "../console/needs3.mjs";

export const MARKS = `
  create table if not exists public.notification_marks (account uuid primary key references auth.users (id) on delete cascade,
    seen_at timestamptz, read_at timestamptz, at timestamptz not null default now());
  create table if not exists public.feed_marks (account uuid primary key references auth.users (id) on delete cascade,
    seen_at timestamptz);
`;

/// What announce2.sql reads besides: moderation.sql's barred accounts and
/// schema.sql's sign-in codes asked for, as those files make them.
export const ALSO2 = `
  create table if not exists public.barred_accounts (account uuid primary key references auth.users (id) on delete cascade,
    at timestamptz not null default now(), reason text check (reason is null or char_length(reason) <= 200));
  create table if not exists public.otp_requests (id bigserial primary key, email text not null, ip text not null default '',
    asked_at timestamptz not null default now());
  create index if not exists otp_requests_recent on public.otp_requests (asked_at desc);
`;

/// What mail_desk.sql reads besides: console2.sql's mail_events (Resend's
/// word of each mail) and storage's buckets, as those make them.
export const ALSO3 = `
  create table if not exists storage.buckets (id text primary key, name text not null, public boolean default false,
    file_size_limit bigint, allowed_mime_types text[]);
  create table if not exists public.mail_events (id bigint generated always as identity primary key, event_id text not null,
    email_id text not null, type text not null, at timestamptz not null, address text, subject text,
    kind text not null default 'other', detail text, test boolean not null default false, received_at timestamptz not null default now());
  create unique index if not exists mail_events_once on public.mail_events (event_id);
  create index if not exists mail_events_mail on public.mail_events (email_id, at);
`;

const file = (name) => readFileSync(new URL(`../../../${name}`, import.meta.url), "utf8");

/// The world: pg.mjs's, with db.call(name, args) answering any public
/// function as PostgREST does, each call on a connection of a small pool
/// so two at once run at once (a double press is two).
export async function announceWorld() {
  const db = await startPostgres({ also: NEEDS3 });
  await db.q(STAND_INS);
  await db.q(file("supabase/console3.sql"));
  await db.q(MARKS);
  await db.q("set check_function_bodies = off");
  await db.q(file("supabase/announce.sql"));
  await db.q("set check_function_bodies = on");
  // The review's fixes (anfix), after it, as the project has them.
  await db.q(ALSO2);
  await db.q(file("supabase/announce2.sql"));
  // The mail desk (mailer1), after them, as the project will have it.
  await db.q(ALSO3);
  await db.q(file("supabase/mail_desk.sql"));
  const pool = [];
  for (let at = 0; at < 4; at += 1) pool.push(await db.connect());
  let next = 0;
  db.call = async (name, args = {}) => {
    const names = Object.keys(args || {});
    if (!/^[a-z_]+$/.test(name) || names.some((key) => !/^[a-z_]+$/.test(key))) throw new Error(`rpc ${name}`);
    const values = names.map((key) => (args[key] !== null && typeof args[key] === "object" ? JSON.stringify(args[key]) : args[key]));
    const client = pool[next++ % pool.length];
    const rows = (await client.query(`select * from public.${name}(${names.map((key, at) => `${key} => $${at + 1}`).join(", ")}) as answer`,
      values)).rows;
    const [{ set }] = (await client.query("select bool_or(proretset) as set from pg_proc where proname = $1", [name])).rows;
    const plain = rows.every((row) => Object.keys(row).length === 1 && "answer" in row);
    if (!set && rows.length === 1 && plain) return JSON.parse(JSON.stringify(rows[0].answer));
    return JSON.parse(JSON.stringify(plain ? rows.map((row) => row.answer) : rows));
  };
  const stop = db.stop;
  db.stop = async () => {
    for (const client of pool) await client.end().catch(() => {});
    await stop();
  };
  return db;
}
