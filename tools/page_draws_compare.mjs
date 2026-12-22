// Whether supabase/page_draws.sql answers each read as PostgREST does: every
// {rpc, args} and {get} page_model gave in a dry run (tools/page_draws_try.sql)
// asked of PostgREST as the page asks it, and the two answers compared, key
// order and all. Read only; four requests at a time. pagedraw, 2026-12-22.
//
//   set -a; . ./.env; set +a
//   node tools/page_draws_compare.mjs DRY_RUN_OUTPUT
import { readFileSync } from "node:fs";

const file = process.argv[2];
const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
const key = process.env.SUPABASE_SECRET_KEY;
if (!file || !base || !key) {
  console.error("page_draws_compare: name a dry run's output, with .env sourced");
  process.exit(2);
}
// Each try row that is a page's reads, {<kind>: which, reads: [...]}, named by its first column.
const sets = readFileSync(file, "utf8").split("\n").filter((line) => /^ {2}\{"[a-z_]+":[^,]+,"reads":\[/.test(line))
  .map((line) => JSON.parse(line)).map((row) => {
    const [kind, which] = Object.entries(row)[0];
    return { model: `${kind} ${which}`, reads: row.reads };
  });
const ask = async (read) => {
  const headers = { apikey: key, authorization: `Bearer ${key}`, "content-type": "application/json" };
  const answer = read.rpc
    ? await fetch(`${base}/rest/v1/rpc/${read.rpc}`, { method: "POST", headers, body: JSON.stringify(read.args) })
    : await fetch(`${base}/rest/v1/${read.get ?? read.all}`, { headers });
  const text = await answer.text();
  return { status: answer.status, value: text ? JSON.parse(text) : null };
};
const sorted = (value) => (Array.isArray(value) ? value.map(sorted) : value && typeof value === "object"
  ? Object.fromEntries(Object.keys(value).sort().map((name) => [name, sorted(value[name])])) : value);
// A function's read that writes (page_shelves' challenge_settle_due, pagecost): never asked
// again here, which would make the write on the live database; said so.
const WRITES = new Set(["challenge_settle_due"]);
let same = 0;
let differ = 0;
for (const { model, reads: all } of sets) {
  const reads = all.filter((read) => !WRITES.has(read.rpc));
  for (const read of all.filter((one) => WRITES.has(one.rpc))) console.log(`NOT ASKED (it writes) ${model} rpc ${read.rpc}`);
  const queue = [...reads];
  const results = [];
  const worker = async () => {
    for (let read = queue.shift(); read; read = queue.shift()) results.push({ read, got: await ask(read) });
  };
  await Promise.all([worker(), worker(), worker(), worker()]);
  for (const { read, got } of results) {
    const what = read.rpc ? `rpc ${read.rpc} ${JSON.stringify(read.args).slice(0, 60)}`
      : read.get ? `get ${read.get.split("&select")[0]}` : `all ${read.all.split("&select")[0]}`;
    const exact = got.status < 300 && JSON.stringify(got.value) === JSON.stringify(read.answer);
    const asSet = got.status < 300 && JSON.stringify(sorted(got.value)) === JSON.stringify(sorted(read.answer));
    if (exact) same += 1; else differ += 1;
    console.log(`${exact ? "SAME" : asSet ? "DIFFER (key order only)" : "DIFFER"} ${model} ${what}`
      + (exact ? "" : ` (PostgREST ${got.status}: ${JSON.stringify(got.value).slice(0, 160)} | page_model: ${JSON.stringify(read.answer).slice(0, 160)})`));
  }
  console.log(`${model}: ${reads.length} reads`);
}
console.log(`${same} same, ${differ} differ`);
process.exitCode = differ ? 1 : 0;
