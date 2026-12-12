// The studio's crash reports (api/_crash.js through api/plans.js and
// api/admin.js) against supabase/app_crashes.sql itself, in
// tests/fixtures/beta/pg.mjs's Postgres: what tests/test_app_crashes.py asks.
//
//   PG_MODULE=... PG_BIN=... node tests/fixtures/crash/api_check.mjs
//
// Prints one JSON object, each scenario's findings by name.
import { askAdmin, askPlans, SUPABASE_URL, world } from "../billing/world.mjs";
import { startPostgres } from "../beta/pg.mjs";

const db = await startPostgres({ also: ["supabase/app_crashes.sql"] });
const out = {};
let noSql = false;
try {
  const w = await world({ billing: "" });
  const stood = globalThis.fetch;
  globalThis.fetch = async (input, init = {}) => {
    const url = new URL(String(input));
    const rpc = /^\/rest\/v1\/rpc\/(app_crash[a-z_]*)$/.exec(url.pathname);
    if (url.origin === SUPABASE_URL && rpc) {
      if (noSql) return new Response(JSON.stringify({ message: "not there" }), { status: 404 });
      try {
        return new Response(JSON.stringify(await db.rpc(rpc[1], JSON.parse(String(init.body || "{}")))), { status: 200 });
      } catch (trouble) {
        return new Response(JSON.stringify({ message: String(trouble.message) }), { status: 400 });
      }
    }
    return stood(input, init);
  };
  const owner = await w.signIn({ sub: "00000000-0000-4000-8000-0000000000ff", email: "owner@example.com" });
  const send = (body, ip = "203.0.113.20") => askPlans({ method: "POST", query: { op: "crash" },
    headers: { "x-real-ip": ip }, body });
  const crash = {
    message: "RuntimeError: null function",
    stack: "RuntimeError: null function\n    at https://brickworks.diy/e/abc/index.wasm:wasm-function[12345]:0x1a2b3c\n"
      + "    at https://brickworks.diy/app?copy=AbCdEfGhIj&token=eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.sig:1:2",
    lines: ["Godot Engine v4.7.2", "opened “Ada’s secret castle” · 61 parts", "signed in as ada@example.com",
      "token eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.abcdefghij", "refresh abcdefghijklmnopqrstuvwxyz0123456789ABCD"],
    build: "91771fadb", agent: "Mozilla/5.0 (Macintosh) Chrome/157.0.0.0 Safari/537.36",
    gpu: "ANGLE (Apple, ANGLE Metal Renderer: Apple M2, Unspecified Version)", page: "/app?copy=AbCdEfGhIj",
    stage: "starting", details: { reached: "ui", threads: true, signed_in: true, width: 1512, "Bad Key": "x", note: "a@b.co" },
  };
  out.sent = await send(crash);
  out.no_message = await send({ stack: "x" });
  out.get = await askPlans({ query: { op: "crash" } });
  // The rate: 3 an hour from one place, then 429; another place goes on.
  out.rate = [];
  for (let n = 0; n < 3; n++) out.rate.push((await send({ message: "RuntimeError: unreachable" })).status);
  out.other_place = (await send({ message: "RuntimeError: unreachable" }, "203.0.113.21")).status;
  out.check = (await send({ message: "RuntimeError: unreachable", agent: "Mozilla/5.0 HeadlessChrome/159" }, "203.0.113.22")).status;
  // The owner's list; nobody else's.
  out.stranger = await askAdmin({ query: { op: "crashes" } });
  out.list = await askAdmin({ query: { op: "crashes" }, headers: { authorization: `Bearer ${owner}` } });
  out.list_tests = await askAdmin({ query: { op: "crashes", tests: "1" }, headers: { authorization: `Bearer ${owner}` } });
  out.swept = await db.rpc("app_crashes_sweep", {});
  // Before app_crashes.sql: words, never a crash.
  noSql = true;
  out.no_sql_send = await send({ message: "RuntimeError: null function" }, "203.0.113.30");
  out.no_sql_list = await askAdmin({ query: { op: "crashes" }, headers: { authorization: `Bearer ${owner}` } });
} finally {
  await db.stop();
}
console.log(JSON.stringify(out));
