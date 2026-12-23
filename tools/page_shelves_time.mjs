// The database time of one draw of the gallery's shelves, before and after
// supabase/page_shelves.sql: before, each of the 13 reads the draw asks of PostgREST
// (as page_shelves itself lists them) timed alone and summed; after, page_shelves'
// one call. EXPLAIN ANALYZE, the best of three each, in one transaction rolled back
// (the settle's write with it; before the file is applied, page_shelves is made in
// pg_temp). Read only in effect; one connection. pagecost, 2026-12-22.
//
//   set -a; . ./.env; set +a
//   node tools/page_shelves_time.mjs [--tests]        (node's pg where tools/pgwhere.mjs finds it)
import { readFileSync } from "node:fs";
import { importPg } from "./pgwhere.mjs";

const tests = process.argv.includes("--tests");
const pg = await importPg("page_shelves_time");
if (!pg) process.exit(2);
const client = new pg.Client({
  host: process.env.SUPABASE_POOLER || "aws-0-us-east-1.pooler.supabase.com", port: 5432,
  user: `postgres.${process.env.SUPABASE_PROJECT_REF}`, password: process.env.SUPABASE_DB_PASSWORD,
  database: "postgres", ssl: { rejectUnauthorized: false },
});
await client.connect();
const one = async (sql, args = []) => (await client.query(sql, args)).rows;
const timed = async (sql, args = []) => {
  let best = Infinity;
  for (let round = 0; round < 3; round += 1) {
    const plan = (await one(`explain (analyze) ${sql}`, args)).map((row) => row["QUERY PLAN"]).join("\n");
    best = Math.min(best, Number((plan.match(/Planning Time: ([\d.]+)/) || [])[1] || 0)
      + Number((plan.match(/Execution Time: ([\d.]+)/) || [])[1] || 0));
  }
  return Number(best.toFixed(1));
};
// Each read as PostgREST asks it: the function, or the GET's select.
const asSql = (read) => {
  if (read.rpc) {
    const args = read.args || {};
    const names = Object.keys(args);
    const values = names.map((key) => (Array.isArray(args[key]) ? args[key] : typeof args[key] === "object" && args[key] !== null
      ? JSON.stringify(args[key]) : args[key]));
    return [`select * from public.${read.rpc}(${names.map((key, i) => `${key} => $${i + 1}`).join(", ")})`, values];
  }
  const [table, query] = read.get.split("?");
  const params = new URLSearchParams(query);
  const where = [];
  const values = [];
  for (const [key, value] of params) {
    if (key === "select") continue;
    if (value.startsWith("in.(")) { values.push(value.slice(4, -1).split(",")); where.push(`${key}::text = any ($${values.length})`); }
    else if (value.startsWith("eq.")) { values.push(value.slice(3)); where.push(`${key}::text = $${values.length}`); }
    else if (value === "is.true") where.push(`${key} is true`);
    else if (value === "is.null") where.push(`${key} is null`);
  }
  return [`select ${params.get("select")} from public.${table} where ${where.join(" and ") || "true"}`, values];
};
try {
  await one("begin");
  await one("set local statement_timeout = '20s'");
  const live = (await one("select to_regprocedure('public.page_shelves(boolean)') is not null as there"))[0].there;
  let name = "public.page_shelves";
  if (!live) {
    const file = readFileSync(new URL("../supabase/page_shelves.sql", import.meta.url), "utf8");
    await one(file.slice(file.indexOf("create or replace function public.page_shelves("), file.indexOf("\n$$;") + 4)
      .replace("create or replace function public.page_shelves(", "create function pg_temp.page_shelves("));
    name = "pg_temp.page_shelves";
  }
  const reads = JSON.parse((await one(`select ${name}($1)::text as r`, [tests]))[0].r);
  let before = 0;
  for (const read of reads) {
    const [sql, values] = asSql(read);
    const ms = await timed(sql, values);
    before += ms;
    console.log(`  ${ms} ms  ${read.rpc ? `rpc ${read.rpc}` : `get ${read.get.split("&select")[0].slice(0, 60)}`}`);
  }
  const after = await timed(`select ${name}($1)`, [tests]);
  console.log(JSON.stringify({ shelves: tests ? "tests" : "everybody", reads: reads.length, before_ms_sum: Number(before.toFixed(1)), after_ms: after }));
} finally {
  await one("rollback").catch(() => null);
  await client.end();
}
