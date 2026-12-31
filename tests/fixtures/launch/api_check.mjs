// The console's Launch board (api/admin.js ?op=launch and ?op=launch_note, api/_console_launch.js)
// against supabase/launch.sql itself, in pg.mjs's Postgres with console.sql's audit and the tables
// launch_counts counts (tools/web/launch_stand_in.mjs STAND_INS): what tests/test_launch.py asks of it.
// Functions are answered by the real files, as PostgREST calls them; the session reads by the world.
//
//   PG_MODULE=... PG_BIN=... node tests/fixtures/launch/api_check.mjs
//
// Prints one JSON object, each finding by name.
import { readFileSync } from "node:fs";
import { askAdmin, SESSION_READS, SUPABASE_URL, world } from "../billing/world.mjs";
import { startPostgres } from "../beta/pg.mjs";
import { STAND_INS } from "../../../tools/web/launch_stand_in.mjs";

const db = await startPostgres({ also: ["supabase/feedback.sql", "supabase/beta_join.sql", "supabase/console.sql"] });
const out = {};

async function rpc(name, args = {}) {
  const names = Object.keys(args);
  if (!/^[a-z_]+$/.test(name) || names.some((key) => !/^[a-z_]+$/.test(key))) throw new Error(`rpc ${name}`);
  const values = names.map((key) => (args[key] !== null && typeof args[key] === "object" ? JSON.stringify(args[key]) : args[key]));
  const rows = await db.q(`select public.${name}(${names.map((key, at) => `${key} => $${at + 1}`).join(", ")}) as answer`, values);
  return rows[0]?.answer ?? null;
}

try {
  await db.q(STAND_INS);
  const w = await world({ billing: "" });
  const fromWorld = globalThis.fetch;
  globalThis.fetch = async (input, init = {}) => {
    const url = new URL(String(input));
    const call = /^\/rest\/v1\/rpc\/([a-z_]+)$/.exec(url.pathname);
    if (url.origin === SUPABASE_URL && call && !SESSION_READS.has(url.pathname)) {
      try {
        return new Response(JSON.stringify(await rpc(call[1], JSON.parse(String(init.body || "{}")))), { status: 200 });
      } catch (trouble) {
        return new Response(JSON.stringify({ message: String(trouble.message) }), { status: /does not exist/.test(String(trouble.message)) ? 404 : 400 });
      }
    }
    return fromWorld(input, init);
  };
  const ownerId = await db.user("owner@example.com");
  const adaId = await db.user("ada@example.com");
  const owner = await w.signIn({ sub: ownerId, email: "owner@example.com" });
  const ada = await w.signIn({ sub: adaId, email: "ada@example.com" });
  const as = (token) => ({ host: "brickworks-abc123-xaxis-projects.vercel.app", ...(token ? { authorization: `Bearer ${token}` } : {}) });
  const read = (query = {}) => askAdmin({ query: { op: "launch", ...query }, headers: as(owner) });
  const note = (body, query = {}) => askAdmin({ method: "POST", query: { op: "launch_note", ...query }, headers: as(owner), body });

  // Before launch.sql: the board still draws what it reads elsewhere, and says it is not ready; a note is refused.
  const before = await read();
  out.before = { status: before.status, ready: before.json?.ready, total: before.json?.total,
    google: before.json?.items?.find((one) => one.id === "google_sign_in")?.state,
    weekly: before.json?.items?.find((one) => one.id === "desktop_weekly")?.state };
  out.note_before = (await note({ item: "general", note: "too soon" })).status;

  await db.q(readFileSync(new URL("../../../supabase/launch.sql", import.meta.url), "utf8"));
  // Applied again: nothing changes.
  await db.q(readFileSync(new URL("../../../supabase/launch.sql", import.meta.url), "utf8"));

  // The gate: 401 signed out, 404 to anybody but the owner, nothing kept.
  out.gate = [];
  for (const [method, op] of [["GET", "launch"], ["POST", "launch_note"]]) {
    for (const token of [null, ada]) {
      out.gate.push((await askAdmin({ method, query: { op }, headers: as(token), body: { item: "general", note: "a stranger" } })).status);
    }
  }
  out.notes_after_gate = (await db.q("select count(*)::int as n from public.launch_notes"))[0].n;

  // The variables, by name: Google's keys here, GitHub's not.
  process.env.GOOGLE_CLIENT_ID = "id-for-this-test";
  process.env.GOOGLE_CLIENT_SECRET = "secret-for-this-test";
  delete process.env.GITHUB_CLIENT_ID;
  delete process.env.GITHUB_CLIENT_SECRET;
  const board = (await read()).json;
  out.board = { ready: board.ready, total: board.total, done: board.done, you: board.you,
    google: board.items.find((one) => one.id === "google_sign_in").state,
    github: board.items.find((one) => one.id === "github_sign_in").state,
    leftovers: board.items.find((one) => one.id === "test_data").next,
    crashes: board.items.find((one) => one.id === "crash_reports").next,
    leaks: ["id-for-this-test", "secret-for-this-test"].filter((value) => JSON.stringify(board).includes(value)) };
  out.counts = await rpc("launch_counts");

  // Notes: refused unless an item's own; kept with who; a test's apart; each in the audit.
  out.refused = {
    no_item: (await note({ item: "nope", note: "x" })).status,
    proto: (await note({ item: "constructor", note: "x" })).status,
    no_words: (await note({ item: "general" })).status,
    blank: (await note({ item: "general", note: "   " })).status,
    long: (await note({ item: "general", note: "x".repeat(4001) })).status,
    bad_choice: (await note({ item: "test_data", choice: "burn" })).status,
    done_not_owner_step: (await note({ item: "linux", choice: "done" })).status,
  };
  const kept = await note({ item: "general", note: "  The launch: after New Year.  " });
  out.kept = { status: kept.status, item: kept.json?.item, audit: typeof kept.json?.audit };
  out.choice = (await note({ item: "test_data", choice: "delete" })).status;
  out.done = (await note({ item: "mac_signing", choice: "done", note: "Enrolled today" })).status;
  out.test_note = (await note({ item: "general", note: "a check's own" }, { tests: "1" })).status;
  const after = (await read()).json;
  out.after = { test_data: after.items.find((one) => one.id === "test_data").state,
    mac_signing: after.items.find((one) => one.id === "mac_signing").state,
    general: after.general.map((one) => one.note), mac_notes: after.items.find((one) => one.id === "mac_signing").notes.length };
  out.tests_view = (await read({ tests: "1" })).json.general.map((one) => one.note);
  out.rows = await db.q("select item, note, choice, by, test from public.launch_notes order by id");
  out.audit = await db.q("select op, target, status, test from public.admin_audit where op = 'launch_note' order by id");

  // Facts: one row a key, the newest kept. Dated from now: the board counts a nightly older than 8 days as
  // not done, so fixed dates (12-23 19:29Z) held every release from 12-31 19:29Z.
  const stamp = (hoursAgo) => new Date(Date.now() - hoursAgo * 36e5).toISOString().replace(/\.\d+Z$/, "Z");
  const older = stamp(72);
  out.ran = stamp(1);
  await rpc("launch_fact_put", { p_key: "desktop.nightly", p_value: { line: `${older} desktop nightly 0.0.1220: NOT READY x`, ran_at: older } });
  await rpc("launch_fact_put", { p_key: "desktop.nightly", p_value: { line: `${out.ran} desktop nightly 0.0.1223 of x x: READY desk-0.0.1223 in 85 min`, ran_at: out.ran } });
  out.facts = (await db.q("select key, value ->> 'ran_at' as ran from public.launch_facts")).map((one) => `${one.key}@${one.ran}`);
  out.weekly = (await read()).json.items.find((one) => one.id === "desktop_weekly");

  // Nothing reachable but by the service role.
  out.privileges = await db.q(`select r.rolname as role,
      has_table_privilege(r.rolname, 'public.launch_notes', 'select') as notes,
      has_table_privilege(r.rolname, 'public.launch_facts', 'select') as facts,
      has_function_privilege(r.rolname, 'public.launch_read(timestamptz, boolean)', 'execute') as read,
      has_function_privilege(r.rolname, 'public.launch_note_add(text, text, text, text, boolean)', 'execute') as add
    from pg_roles r where r.rolname in ('anon', 'authenticated', 'service_role') order by 1`);
  out.rls = (await db.q("select relname, relrowsecurity from pg_class where relname in ('launch_notes', 'launch_facts') order by 1"))
    .map((one) => `${one.relname}:${one.relrowsecurity}`);
} catch (trouble) {
  out.error = String(trouble?.stack || trouble);
} finally {
  await db.stop();
}
console.log(JSON.stringify(out));
