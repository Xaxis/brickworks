// A Postgres of its own, made, given supabase/beta.sql and thrown away: for
// db_check.mjs (the database itself) and api_check.mjs (the API against it).
// startPostgres({also: ["supabase/feedback.sql"]}) gives it more files after
// beta.sql, in order (tests/fixtures/feedback/, tools/web/feedback_stand_in.mjs).
//
// node's pg and Postgres's initdb and postgres are where tools/pgwhere.mjs
// finds them (PG_MODULE and PG_BIN first); a missing one throws, saying which.
//   BETA_DB_DIR=<where its data goes>                 the system's temporary folder without it
//
// It listens on a socket in a folder of its own, never a port. Supabase's
// part is stood in for: its three roles, auth.users with the columns the
// file reads, the two tables of models it counts, and storage's buckets.
import { spawn, spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync } from "node:fs";
import { createRequire } from "node:module";
import { tmpdir } from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { missing, pgModule, postgresBin } from "../../../tools/pgwhere.mjs";

const here = path.dirname(fileURLToPath(import.meta.url));
export const SQL = readFileSync(path.join(here, "../../../supabase/beta.sql"), "utf8");

/// node's pg, the one module every fixture sets its type parsers on.
export function nodePg() {
  if (!pgModule()) throw new Error(`no Postgres here: ${missing()}`);
  return createRequire(import.meta.url)(pgModule());
}

export async function startPostgres({ also = [] } = {}) {
  const lacks = missing({ server: true });
  if (lacks) throw new Error(`no Postgres here: ${lacks}`);
  const pg = nodePg();
  const bin = postgresBin();
  const lib = path.join(bin, "..", "lib");
  const env = { ...process.env, LD_LIBRARY_PATH: `${lib}${process.env.LD_LIBRARY_PATH ? `:${process.env.LD_LIBRARY_PATH}` : ""}` };
  // The socket's folder is short, under the system's own temporary folder:
  // a socket's path is at most 107 bytes.
  const dir = mkdtempSync(path.join(tmpdir(), "beta-"));
  const store = mkdtempSync(path.join(process.env.BETA_DB_DIR || tmpdir(), "beta-db-"));
  const data = path.join(store, "data");
  const made = spawnSync(path.join(bin, "initdb"), ["-D", data, "-U", "postgres", "-A", "trust", "--no-sync"], { env });
  if (made.status !== 0) throw new Error(`initdb: ${String(made.stderr).slice(0, 500)}`);
  // In UTC, as Supabase's database is: initdb takes the box's own zone, and
  // in Alaska's evening current_date was a day behind the UTC dates the
  // fixtures write, so the day's counts read as empty (11-18).
  const server = spawn(path.join(bin, "postgres"), ["-D", data, "-k", dir, "-c", "listen_addresses=", "-c", "fsync=off",
    "-c", "max_connections=60", "-c", "timezone=UTC", "-c", "log_timezone=UTC"], { env, stdio: ["ignore", "ignore", "pipe"] });
  let log = "";
  server.stderr.on("data", (chunk) => { log += chunk; });
  const connect = async () => {
    const client = new pg.Client({ host: dir, user: "postgres", database: "postgres" });
    await client.connect();
    return client;
  };
  let admin;
  for (let tries = 0; ; tries += 1) {
    try {
      admin = await connect();
      break;
    } catch (trouble) {
      if (tries > 100) throw new Error(log || String(trouble));
      await new Promise((done) => setTimeout(done, 100));
    }
  }
  const q = async (sql, params = [], client = admin) => (await client.query(sql, params)).rows;
  const one = async (sql, params = [], client = admin) => Object.values((await q(sql, params, client))[0] || {})[0];
  await q(`create role anon nologin; create role authenticated nologin; create role service_role nologin;
    create schema auth;
    create table auth.users (id uuid primary key, email text, created_at timestamptz not null default now(),
      email_confirmed_at timestamptz, last_sign_in_at timestamptz);
    create table public.account_models (owner uuid not null references auth.users (id) on delete cascade, name text);
    create table public.shared_models (owner uuid not null references auth.users (id) on delete cascade, id text);
    create schema storage;
    create table storage.buckets (id text primary key, name text not null, public boolean not null default false,
      file_size_limit bigint, allowed_mime_types text[]);`);
  await q(SQL);
  for (const file of also) await q(readFileSync(path.join(here, "../../..", file), "utf8"));
  let n = 0;
  return {
    q,
    one,
    connect,
    /// An account in auth.users: its id.
    async user(email, { made = "2026-11-01T00:00:00Z", confirmed = true } = {}) {
      n += 1;
      const id = `00000000-0000-4000-8000-${String(n).padStart(12, "0")}`;
      await q("insert into auth.users (id, email, created_at, email_confirmed_at, last_sign_in_at) values ($1, $2, $3, $4, $4)",
        [id, email, made, confirmed ? made : null]);
      return id;
    },
    /// PostgREST's rpc for a public function: its named arguments, its answer.
    async rpc(name, args) {
      const names = Object.keys(args || {});
      if (names.some((key) => !/^p_[a-z_]+$/.test(key)) || !/^(beta_|feedback_|admin_audit_|admin_mail_|site_setting|app_crash)[a-z_]*$/.test(name)) throw new Error(`no rpc ${name}`);
      const sql = `select public.${name}(${names.map((key, at) => `${key} => $${at + 1}`).join(", ")}) as answer`;
      const values = names.map((key) => (args[key] !== null && typeof args[key] === "object" ? JSON.stringify(args[key]) : args[key]));
      return (await q(sql, values))[0].answer;
    },
    async stop() {
      await admin.end().catch(() => {});
      server.kill("SIGINT");
      await new Promise((done) => server.on("exit", done));
      rmSync(dir, { recursive: true, force: true });
      rmSync(store, { recursive: true, force: true });
    },
  };
}
