// supabase/launch.sql, with console.sql's audit, held in a Postgres of this
// machine's own (tests/fixtures/beta/pg.mjs), for proving the console's Launch
// board (/admin#launch, api/_console_launch.js) and the box's two scripts
// (tools/launch_facts.py, tools/launch_status.py) before the file is applied.
//
//   set -a; . ./.env; set +a
//   node tools/web/relay_server.mjs 17870 --hold=launch --owner=delivered+bw-launch-owner@resend.dev
//
// The files themselves answer every launch_* and admin_audit_* function, as
// PostgREST would call them; everything else the server asks goes to the
// project, read only (the relay was not started --live-db). The checks' own
// leftovers that launch_counts counts are a few rows of this Postgres's own
// (STAND_INS), never the project's.
//
// At /__held/launch, on this machine only:
//   GET                     the notes and facts held, and the variables set here
//   POST {reset, env, releases}  reset: true, the notes, facts and their acts taken away (a run's start);
//                           env: {NAME: "a stand-in" | null} set or taken out
//                           of this server's own variables (never a real key);
//                           releases: a releases.json for the board to read
//                           (BRICKWORKS_RELEASES_FILE), or null for the
//                           checkout's own
//   /__held/launch/rest/v1/rpc/<name>   PostgREST for tools/launch_facts.py and
//                           launch_status.py (SUPABASE_URL=http://127.0.0.1:PORT/__held/launch):
//                           launch_* here, site_releases_list and site_env_list
//                           read from the project
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import path from "node:path";
import { startPostgres } from "../../tests/fixtures/beta/pg.mjs";

const SUPABASE = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
const SECRET = process.env.SUPABASE_SECRET_KEY || "";
const HELD = /^(launch_[a-z_]+|admin_audit_[a-z_]+)$/;
const PASSED = new Set(["site_releases_list", "site_env_list"]);
// Where a check's releases.json is put, made when the first one is (tests import STAND_INS alone).
let folder = "";

/// What launch_counts counts, as the project's tables have it: a few rows of each.
export const STAND_INS = `
  alter table auth.users add column if not exists raw_app_meta_data jsonb not null default '{}'::jsonb;
  alter table public.shared_models add column if not exists test boolean not null default false,
    add column if not exists published boolean not null default true, add column if not exists listed boolean not null default false;
  create table if not exists public.challenges (id bigint generated always as identity primary key, test boolean not null default false);
  create table if not exists public.people (account uuid primary key, handle text not null);
  create table if not exists public.app_crashes (id bigint generated always as identity primary key, test boolean not null default false,
    at timestamptz not null default now());
  insert into public.challenges (test) select true from generate_series(1, 7);
  insert into public.challenges (test) values (false);
  insert into public.app_crashes (test, at) values (false, now() - interval '2 days'), (false, now() - interval '9 days'), (true, now());`;

let db = null;
let inner = null;

const json = (status, body) => new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json" } });

async function call(name, args = {}) {
  const names = Object.keys(args);
  if (!HELD.test(name) || names.some((key) => !/^p_[a-z_]+$/.test(key))) throw new Error(`no rpc ${name}`);
  const values = names.map((key) => (args[key] !== null && typeof args[key] === "object" ? JSON.stringify(args[key]) : args[key]));
  const rows = await db.q(`select public.${name}(${names.map((key, at) => `${key} => $${at + 1}`).join(", ")}) as answer`, values);
  return rows[0]?.answer ?? null;
}

export async function hold() {
  if (inner) return;
  // console.sql reads feedback.sql's and beta_join.sql's tables (as feedback_stand_in.mjs holds them).
  db = await startPostgres({ also: ["supabase/feedback.sql", "supabase/beta_join.sql", "supabase/console.sql"] });
  await db.q(STAND_INS);
  // Two test accounts with a model each, one listed, and a Talk check's profile.
  const a = await db.user("delivered+bw-launch-a@resend.dev");
  await db.q("insert into public.shared_models (owner, id, test, published, listed) values ($1, 'TestModel1', true, true, true), "
    + "($1, 'TestModel2', true, true, false)", [a]);
  await db.q("insert into public.people (account, handle) values ($1, 'tk-ann-standin')", [a]);
  await db.q((await import("node:fs")).readFileSync(new URL("../../supabase/launch.sql", import.meta.url), "utf8"));
  inner = globalThis.fetch;
  globalThis.fetch = async (url, init = {}) => {
    const where = String(url);
    const rpc = where.startsWith(`${SUPABASE}/rest/v1/rpc/`) && /\/rest\/v1\/rpc\/([a-z_]+)$/.exec(where.split("?")[0]);
    if (rpc && HELD.test(rpc[1])) {
      let body = {};
      try {
        body = init.body ? JSON.parse(init.body) : {};
      } catch {
        body = {};
      }
      try {
        return json(200, await call(rpc[1], body));
      } catch (trouble) {
        return json(/does not exist/.test(String(trouble.message)) ? 404 : 400, { message: String(trouble.message) });
      }
    }
    return inner(url, init);
  };
  const stop = async () => {
    await db.stop().catch(() => {});
    if (folder) rmSync(folder, { recursive: true, force: true });
    process.exit(0);
  };
  process.once("SIGINT", stop);
  process.once("SIGTERM", stop);
  console.log("launch.sql and console.sql held here, in a Postgres of this machine's own; /__held/launch to read and set");
}

/// Whether a request's every write lands in what is held here, so a relay that only reads may let it
/// through (relay_server.mjs): a note on the board writes launch_notes and the audit, both held.
export function writesHeld(url) {
  return Boolean(db) && url.pathname === "/api/admin" && url.searchParams.get("op") === "launch_note";
}

async function bodyOf(incoming) {
  const chunks = [];
  for await (const chunk of incoming) chunks.push(chunk);
  try {
    return JSON.parse(Buffer.concat(chunks).toString() || "{}");
  } catch {
    return {};
  }
}

/// /__held/launch and below (relay_server.mjs routes them here).
export async function serve(incoming, outgoing, url) {
  const send = (status, body) => {
    outgoing.writeHead(status, { "content-type": "application/json", "cache-control": "no-store" });
    outgoing.end(JSON.stringify(body));
  };
  const rest = /^\/__held\/launch\/rest\/v1\/rpc\/([a-z_]+)$/.exec(url.pathname);
  if (rest) {
    const args = incoming.method === "POST" ? await bodyOf(incoming) : {};
    if (PASSED.has(rest[1])) {
      const said = await inner(`${SUPABASE}/rest/v1/rpc/${rest[1]}`, { method: "POST", body: JSON.stringify(args),
        headers: { apikey: SECRET, authorization: `Bearer ${SECRET}`, "content-type": "application/json" } });
      outgoing.writeHead(said.status, { "content-type": "application/json" });
      return outgoing.end(await said.text());
    }
    try {
      return send(200, await call(rest[1], args));
    } catch (trouble) {
      return send(/no rpc|does not exist/.test(String(trouble.message)) ? 404 : 400, { message: String(trouble.message) });
    }
  }
  if (url.pathname !== "/__held/launch") return send(404, { error: "not held here" });
  if (incoming.method === "POST") {
    const asked = await bodyOf(incoming);
    if (asked.reset === true) {
      await db.q("truncate public.launch_notes, public.launch_facts; delete from public.admin_audit where op = 'launch_note'");
    }
    for (const [name, value] of Object.entries(asked.env || {})) {
      if (!/^[A-Z][A-Z0-9_]{0,63}$/.test(name)) continue;
      if (value === null) delete process.env[name];
      else process.env[name] = String(value);
    }
    if (asked.releases === null) delete process.env.BRICKWORKS_RELEASES_FILE;
    else if (asked.releases) {
      folder ||= mkdtempSync(path.join(tmpdir(), "launch-held-"));
      const file = path.join(folder, `releases-${Date.now()}.json`);
      writeFileSync(file, JSON.stringify(asked.releases));
      process.env.BRICKWORKS_RELEASES_FILE = file;
    }
  }
  return send(200, {
    notes: await db.q("select id::int as id, item, note, choice, at, by, test from public.launch_notes order by id"),
    facts: await db.q("select key, value, at from public.launch_facts order by key"),
    audit: await db.q("select op, target, status from public.admin_audit where op = 'launch_note' order by id"),
    releases_file: process.env.BRICKWORKS_RELEASES_FILE || null,
  });
}
