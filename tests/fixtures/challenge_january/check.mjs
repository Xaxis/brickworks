// supabase/challenge_january.sql in a Postgres of its own (tests/fixtures/beta/pg.mjs), over the columns it reads
// as challenges.sql, challenge_year.sql and challenge_words.sql make them, and challenge_today() as a setting:
// January's told row is changed once, to the plan's; applied again, nothing; every other row, and January once
// it opened, has an entry, words or a rule, or reads otherwise, is left as it was. Prints one JSON object.
//
//   PG_MODULE=... PG_BIN=... node tests/fixtures/challenge_january/check.mjs
import { readFileSync } from "node:fs";
import { startPostgres } from "../beta/pg.mjs";
import { MONTHS } from "../../../api/_prompt_plan.js";

const sorted = (v) => (v && typeof v === "object" && !Array.isArray(v)
  ? Object.fromEntries(Object.keys(v).sort().map((k) => [k, sorted(v[k])])) : v);
const FILE = readFileSync(new URL("../../../supabase/challenge_january.sql", import.meta.url), "utf8");
const told = MONTHS[0].told.brief;
const db = await startPostgres();
const out = {};
try {
  await db.q(`create table public.challenges (
      id bigint primary key, kind text not null default 'month', title text not null, brief text not null,
      starts_on date not null, ends_on date not null, most_parts integer, set_number text, set_name text,
      tested boolean not null default false, test boolean not null default false, ended_at timestamptz,
      announced_at timestamptz, words jsonb,
      check (char_length(brief) between 1 and 600));
    create table public.challenge_entries (challenge bigint not null, model text not null, primary key (challenge, model));
    create function public.challenge_today() returns date language sql stable as $$ select current_setting('bw.today')::date $$;`);
  const row = (id) => db.q("select id, brief, most_parts, words from public.challenges where id = $1", [id]).then((r) => r[0]);
  const fresh = async (extra = {}) => {
    await db.q("delete from public.challenge_entries; delete from public.challenges");
    const one = { id: 110, title: "It moves", brief: told, starts_on: "2027-01-01", ends_on: "2027-01-31", most_parts: null, words: null,
      test: false, ...extra };
    await db.q(`insert into public.challenges (id, title, brief, starts_on, ends_on, most_parts, words, test, announced_at)
      values ($1, $2, $3, $4, $5, $6, $7, $8, '2026-12-01')`,
    [one.id, one.title, one.brief, one.starts_on, one.ends_on, one.most_parts, one.words ? JSON.stringify(one.words) : null, one.test]);
    await db.q(`insert into public.challenges (id, title, brief, starts_on, ends_on) values
      (109, 'Winter village', 'A cabin in the snow.', '2026-12-01', '2026-12-31'),
      (111, 'Tiny homes', $1, '2027-02-01', '2027-02-28')`, [told]);
  };
  const apply = async (today) => {
    const client = await db.connect();
    try {
      await client.query(`set bw.today = '${today}'`);
      return (await client.query(FILE)).rowCount;
    } finally {
      await client.end();
    }
  };

  await fresh();
  out.first = await apply("2026-12-26");
  const after = await row(110);
  // jsonb keeps its keys in its own order: compared key by key.
  const same = (a, b) => JSON.stringify(sorted(a)) === JSON.stringify(sorted(b));
  out.changed = { brief: after.brief === MONTHS[0].brief, most_parts: after.most_parts, words: same(after.words, MONTHS[0].words) };
  out.again = await apply("2026-12-26");
  out.others = { 109: (await row(109)).brief === "A cabin in the snow.", 111: (await row(111)).brief === told };

  const left = async (setUp, today = "2026-12-26") => {
    await fresh(setUp.row || {});
    if (setUp.entry) await db.q("insert into public.challenge_entries values (110, 'AbCdEfGhIj')");
    const n = await apply(today);
    return { rows: n, kept: (await row(setUp.row?.id || 110)).brief === (setUp.row?.brief || told) };
  };
  out.opened = await left({}, "2027-01-01");
  out.entered = await left({ entry: true });
  out.worded = await left({ row: { words: { de: { title: "Es bewegt sich", brief: "Schon übersetzt." } } } });
  out.ruled = await left({ row: { most_parts: 300 } });
  out.rebriefed = await left({ row: { brief: "Something else the owner wrote." } });
  out.other_id = await left({ row: { id: 112 } });
  out.test_row = await left({ row: { test: true } });
} finally {
  await db.stop();
}
process.stdout.write(JSON.stringify(out));
