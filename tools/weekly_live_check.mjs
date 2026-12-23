// Whether This week, drafted for real people (the live pool, tests false),
// could hold anything of the checks': a build, a Talk thread or a challenge
// made by an account at resend.dev, or marked a test one (weekly, 2026-12-09;
// docs/ADMIN.md § This week). It asks the letter's own sources as the Monday
// cron does (api/_weekly.js weekBuilds, threadsOf, challengeOf: every build
// the letter may show, not only the four it does), then reads each one's
// maker's address and test mark from the database itself, in a read-only
// transaction (talk_threads and challenges are closed to the server's key).
// Nothing is written, and no picture is fetched. Run by hand, never in the
// suite (merges must not wait on production): before the first Monday
// draft, and after any change to the letter's sources (docs/ADMIN.md §
// This week); tests/test_weekly.py holds the same with fixtures.
//
//   set -a; . ./.env; set +a
//   node tools/weekly_live_check.mjs [--pool=tests] [--out=FILE]     (node's pg where tools/pgwhere.mjs finds it)
//
// --pool=tests asks the checks' own pool instead, which is all test content:
// the same check then fails, showing it can. Prints one JSON line
// {pool, builds, threads, challenge, test_content: [...]}; exits 1 when
// test_content is not empty, 2 when it could not ask.
import { writeFileSync } from "node:fs";
import { importPg } from "./pgwhere.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const tests = args.pool === "tests";
const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
const key = process.env.SUPABASE_SECRET_KEY || "";
if (!base || !key) {
  console.error("weekly_live_check: no SUPABASE_URL / SUPABASE_SECRET_KEY: source .env");
  process.exit(2);
}
if (!process.env.SUPABASE_PROJECT_REF || !process.env.SUPABASE_DB_PASSWORD) {
  console.error("weekly_live_check: no SUPABASE_PROJECT_REF / SUPABASE_DB_PASSWORD: source .env");
  process.exit(2);
}
const isTestAddress = (email) => /@resend\.dev$/i.test(String(email || ""));

let out;
let client = null;
try {
  const { weekBuilds, threadsOf, challengeOf } = await import("../api/_weekly.js");
  const now = Date.now();
  const [{ week }, threads, challenge] = await Promise.all([weekBuilds(tests, now), threadsOf(tests), challengeOf(tests, now)]);
  const pg = await importPg("weekly_live_check");
  if (!pg) process.exit(2);
  client = new pg.Client({ host: process.env.SUPABASE_POOLER || "aws-0-us-east-1.pooler.supabase.com", port: 5432,
    user: `postgres.${process.env.SUPABASE_PROJECT_REF}`, password: process.env.SUPABASE_DB_PASSWORD, database: "postgres",
    ssl: { rejectUnauthorized: false } });
  await client.connect();
  await client.query("begin read only");
  const rows = async (sql, values) => (await client.query(sql, values)).rows;
  const found = [];
  const ids = week.map((card) => card.id).filter((id) => /^[A-Za-z0-9_-]{4,40}$/.test(id));
  const models = ids.length ? await rows(`select m.id, m.test, u.email from public.shared_models m left join auth.users u on u.id = m.owner
    where m.id = any($1::text[])`, [ids]) : [];
  for (const one of models) {
    if (one.test === true || isTestAddress(one.email)) found.push({ kind: "build", id: one.id, test: one.test === true, from_test_account: isTestAddress(one.email) });
  }
  const numbers = threads.map((one) => one.id).filter((n) => Number.isSafeInteger(n));
  const talk = numbers.length ? await rows(`select t.id, t.test, u.email from public.talk_threads t left join auth.users u on u.id = t.author
    where t.id = any($1::bigint[])`, [numbers]) : [];
  for (const one of talk) {
    if (one.test === true || isTestAddress(one.email)) found.push({ kind: "thread", id: Number(one.id), test: one.test === true, from_test_account: isTestAddress(one.email) });
  }
  if (challenge) {
    const [row] = await rows("select id, test from public.challenges where id = $1", [challenge.id]);
    if (row?.test === true) found.push({ kind: "challenge", id: Number(row.id), test: true });
  }
  await client.query("rollback");
  out = { pool: tests ? "tests" : "live", builds: ids.length, builds_read: models.length, threads: numbers.length, threads_read: talk.length,
    challenge: challenge ? challenge.title : null, test_content: found };
} catch (trouble) {
  console.error(`weekly_live_check: could not ask: ${String(trouble?.message || trouble).slice(0, 200)}`);
  process.exit(2);
} finally {
  await client?.end().catch(() => {});
}
if (args.out) writeFileSync(String(args.out), `${JSON.stringify(out, null, 1)}\n`);
console.log(JSON.stringify(out));
process.exit(out.test_content.length ? 1 : 0);
