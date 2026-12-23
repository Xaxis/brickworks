// Whether supabase/page_foot.sql's page_model answers as gallery_models does: for
// every listed model (test models too), each gallery_models read the page's
// function gives is asked of gallery_models itself in the same snapshot, and
// the two compared byte for byte. Before the file is applied it also says
// whether the whole answer is the one production's page_model gives, and the
// database time of each (EXPLAIN ANALYZE, the best of three). pagecost, 2026-12-22.
//
//   set -a; . ./.env; set +a
//   node tools/page_foot_compare.mjs [--live] [model ...]     (node's pg where tools/pgwhere.mjs finds it)
//
// Before the file is applied, its page_model is made as pg_temp.page_model_foot
// in a transaction that is rolled back: nothing in public is touched. --live
// asks the applied public.page_model alone. One connection.
import { readFileSync } from "node:fs";
import { importPg } from "./pgwhere.mjs";

const live = process.argv.includes("--live");
const asked = process.argv.slice(2).filter((one) => !one.startsWith("--"));
const ref = process.env.SUPABASE_PROJECT_REF;
const password = process.env.SUPABASE_DB_PASSWORD;
if (!ref || !password) {
  console.error("page_foot_compare: no SUPABASE_PROJECT_REF / SUPABASE_DB_PASSWORD — source .env");
  process.exit(2);
}
const pg = await importPg("page_foot_compare");
if (!pg) process.exit(2);
const client = new pg.Client({
  host: process.env.SUPABASE_POOLER || "aws-0-us-east-1.pooler.supabase.com",
  port: 5432, user: `postgres.${ref}`, password, database: "postgres", ssl: { rejectUnauthorized: false },
});
await client.connect();
const one = async (sql, args = []) => (await client.query(sql, args)).rows;
const timed = async (sql, args) => {
  let best = Infinity;
  for (let round = 0; round < 3; round += 1) {
    const plan = (await one(`explain (analyze) ${sql}`, args)).map((row) => row["QUERY PLAN"]).join("\n");
    const ms = Number((plan.match(/Planning Time: ([\d.]+)/) || [])[1] || 0) + Number((plan.match(/Execution Time: ([\d.]+)/) || [])[1] || 0);
    best = Math.min(best, ms);
  }
  return Number(best.toFixed(1));
};
let same = 0;
let differ = 0;
let whole = 0;
let wholeDiffer = 0;
try {
  await one("begin");
  await one("set local statement_timeout = '20s'");
  let theirs = "public.page_model";
  if (!live) {
    const file = readFileSync(new URL("../supabase/page_foot.sql", import.meta.url), "utf8");
    const made = file.slice(file.indexOf("create or replace function public.page_model("), file.indexOf("\n$$;") + 4)
      .replace("create or replace function public.page_model(", "create function pg_temp.page_model_foot(");
    await one(made);
    theirs = "pg_temp.page_model_foot";
  }
  const models = asked.length ? asked : (await one(
    "select id from public.shared_models where published and listed and not barred order by test, listed_at desc")).map((row) => row.id);
  for (const id of models) {
    const reads = (await one(`select ${theirs}($1)::text as reads`, [id]))[0].reads;
    const parsed = JSON.parse(reads || "null");
    const gallery = (Array.isArray(parsed) ? parsed : []).filter((read) => read.rpc === "gallery_models");
    const marks = [];
    for (const read of gallery) {
      const answer = (await one(`select (select coalesce(jsonb_agg(r), '[]'::jsonb) from public.gallery_models($1::jsonb) r)::text
          = $2::jsonb::text as same`, [JSON.stringify(read.args.query), JSON.stringify(read.answer)]))[0].same;
      if (answer) same += 1; else differ += 1;
      const by = Object.keys(read.args.query).find((key) => !["sort", "tests", "size"].includes(key)) || "top";
      marks.push(`${by}:${read.answer.length}${answer ? "" : " DIFFER"}`);
    }
    const line = { id, gallery: marks.join(" ") };
    if (!live) {
      const alike = (await one(`select public.page_model($1)::text = ${theirs}($1)::text as same`, [id]))[0].same;
      if (alike) whole += 1; else wholeDiffer += 1;
      line.whole = alike ? "same" : "DIFFER";
      line.before_ms = await timed("select public.page_model($1)", [id]);
      line.after_ms = await timed(`select ${theirs}($1)`, [id]);
    }
    console.log(JSON.stringify(line));
  }
} finally {
  await one("rollback").catch(() => null);
  await client.end();
}
console.log(`gallery_models reads: ${same} same, ${differ} differ` + (live ? "" : `; whole answers: ${whole} same, ${wholeDiffer} differ`));
process.exitCode = differ || wholeDiffer ? 1 : 0;
