// A Supabase of this machine's own for proving the challenge plan end to end
// with no live database anywhere (challengecycle, 2026-12-25;
// docs/CHALLENGES.md): plan_set.py sets the weeks into it, the real hourly
// run (/api/share/prompts through tools/web/relay_server.mjs) publishes week
// 1's template into it, /challenge?id= draws the quick build and January
// from it, and tools/launch_status.py reads its two lines from it.
//
//   node tools/challenges/plan_stand_in.mjs 17941 [--january=told|plan] [--today=2026-12-28] [--log=FILE]
//   env -i PATH=$PATH HOME=$HOME SUPABASE_URL=http://127.0.0.1:17941 SUPABASE_SECRET_KEY=stand-in \
//     SUPABASE_PUBLISHABLE_KEY=stand-in CRON_SECRET=stand-in-cron node tools/web/relay_server.mjs 17942 --real-store
//
// It answers PostgREST (/rest/v1/<table> and /rest/v1/rpc/<function>) and
// Storage (/storage/v1/object/...) from memory. Its world is the live one as
// it was read on 2026-12-25: the four quick builds the house wrote (ended),
// November's and December's months and January's It moves as told (with
// --january=plan, as supabase/challenge_january.sql leaves it), the house's
// account. Its functions are the challenge files' own, written again here in
// JavaScript from supabase/challenge_prompts.sql, challenges.sql,
// challenge_year.sql and challenge_words.sql for what the plan, the hourly
// run and the pages ask; a table any of them reads or writes is kept as
// rows. A function it does not have answers 404, which every caller reads
// as its file not applied yet, as on a project without it. The parts bucket
// is this checkout's assets/generated/parts. /__stand_in says what it holds
// and every function asked; nothing is kept past the process.

import http from "node:http";
import { existsSync, readFileSync, appendFileSync } from "node:fs";
import { MONTHS } from "../../api/_prompt_plan.js";

const port = Number(process.argv[2] || 17941);
const january = (process.argv.find((a) => a.startsWith("--january=")) || "--january=told").slice(10);
const logTo = (process.argv.find((a) => a.startsWith("--log=")) || "").slice(6);
const PARTS = new URL("../../assets/generated/parts/", import.meta.url);
const HOUSE = "00000000-0000-4000-8000-00000000b0b0";
// --today=2026-12-28: the day its functions count from (a week's open state before its Monday); else today, UTC.
const pinned = (process.argv.find((a) => a.startsWith("--today=")) || "").slice(8);
const today = () => pinned || new Date().toISOString().slice(0, 10);
const dayNum = (iso) => Date.parse(`${String(iso).slice(0, 10)}T00:00:00Z`);
const plusDays = (iso, n) => new Date(dayNum(iso) + n * 864e5).toISOString().slice(0, 10);
const log = (line) => logTo && appendFileSync(logTo, `${new Date().toISOString()} ${line}\n`);

// ---------------------------------------------------------------------------
// The world.

const tables = new Map();
const rows = (name) => {
  if (!tables.has(name)) tables.set(name, []);
  return tables.get(name);
};
const storage = new Map();
const asked = [];
let nextId = 2000;
let cronRun = 0;

rows("people").push({ account: HOUSE, handle: "brickworks", name: "Brickworks" });
const told = MONTHS[0];
rows("challenges").push(
  ...[[737, "Habitat", "habitat", "2026-11-23"], [738, "Snowed in", "snowed-in", "2026-11-30"],
    [739, "Tiny workshop", "workshop", "2026-12-07"], [740, "What's in the box", "gift-box", "2026-12-14"]]
    .map(([id, title, seed, starts]) => ({ id, kind: "prompt", title, brief: `${title}, as the house wrote it.`, starts_on: starts,
      ends_on: plusDays(starts, 6), seed, template: null, stack: null, test: false, ended_at: null, settled_at: null,
      created_at: `${starts}T00:00:00Z`, announced_at: null, words: null, most_parts: null, set_number: null, set_name: null, tested: false })),
  { id: 108, kind: "month", title: "Microscale", brief: "Something big, built small.", starts_on: "2026-11-01", ends_on: "2026-11-30" },
  { id: 109, kind: "month", title: "Winter village", brief: "A cabin in the snow, a market stall, a skating pond, a train "
    + "through the hills. Light it up: transparent parts make lamps, lanterns and lit windows.", starts_on: "2026-12-01", ends_on: "2026-12-31" },
  { id: 110, kind: "month", title: "It moves", brief: january === "plan" ? told.brief : told.told.brief,
    most_parts: january === "plan" ? told.most_parts : null, words: january === "plan" ? told.words : null,
    starts_on: "2027-01-01", ends_on: "2027-01-31", announced_at: "2026-12-01T00:00:00Z" },
  { id: 111, kind: "month", title: "Tiny homes", brief: "A home of your own, small.", starts_on: "2027-02-01", ends_on: "2027-02-28",
    announced_at: "2027-01-01T00:00:00Z" },
);
for (const c of rows("challenges")) {
  Object.assign(c, { test: false, ended_at: null, settled_at: null, template: null, stack: null, seed: null, created_at: "2026-10-24T00:00:00Z",
    announced_at: null, words: null, most_parts: null, set_number: null, set_name: null, tested: false, ...c });
}

// ---------------------------------------------------------------------------
// The challenge files' functions, as their SQL answers them.

const state = (c) => (c.ended_at ? "ended" : today() < c.starts_on ? "upcoming" : today() > c.ends_on ? "ended" : "open");
const announced = (c) => !c.announced_at || Date.parse(c.announced_at) <= Date.now();
const entriesOf = (c) => rows("challenge_entries").filter((e) => e.challenge === c.id);
const model = (id) => rows("shared_models").find((m) => m.id === id) || null;
const card = (m) => (m ? {
  id: m.id, name: m.name, author: m.author, parts: m.parts, has_image: m.has_image === true, has_thumb: m.has_thumb === true,
  listed_at: m.listed_at ?? null, updated_at: m.updated_at, kind: m.kind ?? null, tags: m.tags || [], licence: m.licence ?? null,
  steps: m.steps ?? null, own_steps: m.own_steps === true, technic: m.technic === true, views: 0, likes: 0, builds: 0,
  remixes: rows("shared_models").filter((r) => r.remixed_from === m.id && r.published).length,
  by: m.author ? (({ handle, name }) => ({ handle, name }))(rows("people").find((p) => p.account === m.owner) || {}) : null,
  tested: false, made_with: m.made_with ?? null, made_with_shown: m.made_with_shown === true, modelled_by: null,
  moves: null, motions: null, wip: false, comments: 0 } : null);
const promptRow = (c) => ({ id: c.id, kind: c.kind, title: c.title, brief: c.brief, starts_on: c.starts_on, ends_on: c.ends_on,
  state: state(c), test: c.test, ended_at: c.ended_at, created_at: c.created_at, template: c.template, stack: c.stack, seed: c.seed,
  entries: entriesOf(c).length, makers: new Set(entriesOf(c).map((e) => e.owner)).size });
const order = { open: 0, upcoming: 1, ended: 2 };
const listed = (kind, tests) => rows("challenges").filter((c) => c.kind === kind && (!c.test || tests))
  .sort((a, b) => order[state(a)] - order[state(b)] || (state(a) === "upcoming" ? a.starts_on.localeCompare(b.starts_on) : 0)
    || b.starts_on.localeCompare(a.starts_on) || b.id - a.id).slice(0, 24);
const overlapping = (kind, test, first, last) => rows("challenges").find((c) => c.kind === kind && c.test === test && !c.ended_at
  && c.starts_on <= last && c.ends_on >= first);
const wordsOk = (words) => words && typeof words === "object" && Object.keys(words).length
  && Object.entries(words).every(([k, w]) => ["de", "fr", "es"].includes(k) && w && Object.keys(w).sort().join() === "brief,title"
    && w.title.trim().length >= 1 && w.title.trim().length <= 80 && w.brief.trim().length >= 1 && w.brief.trim().length <= 600);

const RPC = {
  talk_house: () => HOUSE,
  cron_begin: () => ({ locked: false, run: (cronRun += 1) }),
  cron_end: () => null,
  may_publish: () => true,
  may_list: () => true,
  may_publish_listed: () => "ok",
  is_barred: () => false,
  trust_may_go_public: () => true,
  trust_kept_private: () => false,
  feed_who: ({ account }) => (account === HOUSE ? { handle: "brickworks", name: "Brickworks" } : null),
  prompt_list: ({ tests }) => listed("prompt", tests).map(promptRow),
  challenge_list: ({ tests }) => listed("month", tests).map((c) => ({ id: c.id, title: c.title, brief: c.brief, starts_on: c.starts_on,
    ends_on: c.ends_on, announced_at: c.announced_at, state: state(c), test: c.test, ended_at: c.ended_at, settled: false,
    rules: { most_parts: c.most_parts, set_number: c.set_number, set_name: c.set_name, tested: c.tested },
    entries: { hand: 0, assistant: 0 }, votes: { hand: 0, assistant: 0 }, winners: [] })),
  challenge_words: ({ ids }) => Object.fromEntries(rows("challenges").filter((c) => (ids || []).map(Number).includes(c.id) && c.words)
    .map((c) => [String(c.id), c.words])),
  challenge_words_set: ({ challenge_id: id, words }) => {
    const c = rows("challenges").find((x) => x.id === Number(id));
    if (!c) return { refused: "none" };
    if (words && !wordsOk(words)) return { refused: "words" };
    c.words = words || null;
    return { set: true, words: c.words };
  },
  prompt_set: ({ title, brief, starts_on: first, ends_on: given, template = null, seed = null, test = false }) => {
    const last = given || plusDays(first, 6);
    if (last < today()) return { refused: "past" };
    if (last < first || dayNum(last) > dayNum(first) + 13 * 864e5) return { refused: "days" };
    if (template && !model(template)?.published) return { refused: "no_template" };
    const other = overlapping("prompt", Boolean(test), first, last);
    if (other) return { refused: "overlap", with: { id: other.id, title: other.title } };
    if (seed && rows("challenges").some((c) => c.seed === seed && c.test === Boolean(test))) {
      throw Object.assign(new Error("duplicate key value violates unique constraint \"challenges_seed\""), { status: 409 });
    }
    const made = { id: (nextId += 1), kind: "prompt", title, brief, starts_on: first, ends_on: last, template, seed, test: Boolean(test),
      stack: null, ended_at: null, settled_at: null, created_at: new Date().toISOString(), announced_at: null, words: null,
      most_parts: null, set_number: null, set_name: null, tested: false };
    rows("challenges").push(made);
    return { challenge: made.id, starts_on: made.starts_on, ends_on: made.ends_on };
  },
  challenge_set: ({ title, brief, starts_on: first, ends_on: last, most_parts = null, tested = false, test = false }) => {
    if (last < today()) return { refused: "past" };
    const other = overlapping("month", Boolean(test), first, last);
    if (other) return { refused: "overlap", with: { id: other.id, title: other.title } };
    const made = { id: (nextId += 1), kind: "month", title, brief, starts_on: first, ends_on: last, most_parts, tested: Boolean(tested),
      test: Boolean(test), set_number: null, set_name: null, template: null, stack: null, seed: null, ended_at: null, settled_at: null,
      created_at: new Date().toISOString(), announced_at: null, words: null };
    rows("challenges").push(made);
    return { challenge: made.id, starts_on: first, ends_on: last };
  },
  prompt_house_due: ({ tests }) => rows("challenges").filter((c) => c.kind === "prompt" && c.test === Boolean(tests)).filter((c) => {
    const have = entriesOf(c).filter((e) => e.owner === HOUSE).length;
    return (!c.template && !c.ended_at && c.ends_on >= today() && c.starts_on <= plusDays(today(), 7))
      || (state(c) === "open" && c.seed && have < 2)
      || (state(c) === "ended" && !c.stack && c.template && c.ends_on >= plusDays(today(), -30) && entriesOf(c).length);
  }).sort((a, b) => a.starts_on.localeCompare(b.starts_on) || a.id - b.id).slice(0, 8).map((c) => ({ id: c.id, title: c.title,
    brief: c.brief, starts_on: c.starts_on, ends_on: c.ends_on, state: state(c), seed: c.seed, test: c.test, template: c.template,
    have: entriesOf(c).filter((e) => e.owner === HOUSE).length, entries: state(c) === "ended" && !c.stack ? [] : null })),
  prompt_template_set: ({ challenge_id: id, model_id: m }) => {
    const c = rows("challenges").find((x) => x.id === Number(id) && x.kind === "prompt" && !x.template);
    if (!c || !model(m)?.published) return { kept: false };
    c.template = m;
    return { kept: true };
  },
  prompt_of: ({ model_id: m }) => {
    const c = rows("challenges").find((x) => x.kind === "prompt" && x.template === m && state(x) === "open");
    return c ? { id: c.id, title: c.title, brief: c.brief, starts_on: c.starts_on, ends_on: c.ends_on, template: c.template, test: c.test,
      open: true } : null;
  },
  prompt_page_at: ({ challenge_id: id, tests }) => {
    const c = rows("challenges").find((x) => x.id === Number(id) && x.kind === "prompt" && (!x.test || tests));
    if (!c) return null;
    const t = model(c.template);
    return { id: c.id, kind: c.kind, title: c.title, brief: c.brief, starts_on: c.starts_on, ends_on: c.ends_on,
      ended_on: c.ends_on, state: state(c), test: c.test, created_at: c.created_at,
      template: t && t.published && !t.barred ? card(t) : null, stack: null, entries: [], makers: 0 };
  },
  challenge_page_at: ({ challenge_id: id, tests }) => {
    const c = rows("challenges").find((x) => x.id === Number(id) && x.kind === "month" && (!x.test || tests));
    if (!c) return null;
    const shown = state(c) === "open" || (state(c) === "upcoming" ? announced(c) : c.starts_on <= today());
    if (!shown) return null;
    return { id: c.id, title: c.title, brief: c.brief, starts_on: c.starts_on, ends_on: c.ends_on, state: state(c), test: c.test,
      settled: false, rules: { most_parts: c.most_parts, set_number: c.set_number, set_name: c.set_name, tested: c.tested },
      entries: [], winners: [] };
  },
  challenge_next: ({ tests, after = null }) => rows("challenges").filter((c) => c.kind === "month" && (!c.test || tests)
    && state(c) === "upcoming" && announced(c) && c.id !== after).sort((a, b) => a.starts_on.localeCompare(b.starts_on))[0] || null,
  challenge_past: () => [],
  challenge_open: ({ tests }) => rows("challenges").find((c) => c.kind === "month" && c.test === Boolean(tests) && state(c) === "open")
    || null,
  challenge_shown: ({ tests }) => rows("challenges").filter((c) => c.kind === "month" && (!c.test || tests) && state(c) !== "ended"
    && (state(c) !== "upcoming" || announced(c))).sort((a, b) => order[state(a)] - order[state(b)] || a.starts_on.localeCompare(b.starts_on))[0]
    || null,
};

// ---------------------------------------------------------------------------
// PostgREST's tables, as far as the functions ask of them.

function filters(params) {
  const tests = [];
  for (const [key, said] of params) {
    if (["select", "order", "limit", "offset", "on_conflict", "or", "and"].includes(key)) continue;
    const [, op, value] = /^(not\.is|eq|neq|in|is|gt|gte|lt|lte|like|ilike|cs)\.(.*)$/.exec(said) || [];
    if (!op) continue;
    const cast = (v, row) => (typeof row[key] === "number" ? Number(v) : typeof row[key] === "boolean" ? v === "true" : v);
    tests.push((row) => {
      const v = row[key];
      if (op === "eq") return String(v) === String(cast(value, row));
      if (op === "neq") return String(v) !== String(cast(value, row));
      if (op === "in") return value.replace(/^\(|\)$/g, "").split(",").map((x) => x.replace(/^"|"$/g, "")).includes(String(v));
      if (op === "is") return value === "null" ? v === null || v === undefined : String(v) === value;
      if (op === "not.is") return value === "null" ? v !== null && v !== undefined : String(v) !== value;
      if (op === "gt") return String(v) > value;
      if (op === "gte") return String(v) >= value;
      if (op === "lt") return String(v) < value;
      if (op === "lte") return String(v) <= value;
      return true;
    });
  }
  return (row) => tests.every((t) => t(row));
}

function picked(row, select) {
  if (!select || select === "*") return row;
  const out = {};
  for (const name of select.split(",")) {
    const [alias, real] = name.includes(":") ? name.split(":") : [name, name];
    if (!real.includes("(")) out[alias] = row[real] ?? null;
  }
  return out;
}

function rest(method, table, params, body, prefer) {
  const all = rows(table);
  const match = filters(params);
  if (method === "GET" || method === "HEAD") {
    let found = all.filter(match);
    const [col, dir] = String(params.get("order") || "").split(".");
    if (col) found = [...found].sort((a, b) => String(a[col] ?? "").localeCompare(String(b[col] ?? "")) * (dir === "desc" ? -1 : 1));
    const limit = Number(params.get("limit") || 0);
    if (limit) found = found.slice(0, limit);
    return [200, found.map((row) => picked(row, params.get("select")))];
  }
  if (method === "POST") {
    const given = Array.isArray(body) ? body : [body];
    const made = given.map((one) => ({ created_at: new Date().toISOString(), ...one }));
    if (table === "shared_models") {
      for (const one of made) {
        if (all.some((r) => r.id === one.id)) return [409, { code: "23505", message: "duplicate key" }];
        Object.assign(one, { updated_at: one.updated_at || new Date().toISOString(), published: one.published ?? true });
      }
    }
    all.push(...made);
    return [201, /return=representation/.test(prefer) ? made : null];
  }
  if (method === "PATCH") {
    const changed = all.filter(match);
    for (const row of changed) Object.assign(row, body);
    return [200, /return=representation/.test(prefer) ? changed : null];
  }
  if (method === "DELETE") {
    const gone = all.filter(match);
    tables.set(table, all.filter((row) => !match(row)));
    return [200, /return=representation/.test(prefer) ? gone : null];
  }
  return [405, { message: method }];
}

// ---------------------------------------------------------------------------
// The server.

const send = (out, status, value, type = "application/json") => {
  const data = value === null || value === undefined ? (type === "application/json" ? "null" : "")
    : Buffer.isBuffer(value) ? value : type === "application/json" ? JSON.stringify(value) : String(value);
  out.writeHead(status, { "content-type": type, "access-control-allow-origin": "*" });
  out.end(data);
};

http.createServer(async (incoming, out) => {
  const url = new URL(incoming.url, "http://127.0.0.1");
  const chunks = [];
  for await (const chunk of incoming) chunks.push(chunk);
  const raw = Buffer.concat(chunks);
  if (url.pathname === "/__stand_in") {
    return send(out, 200, { asked, challenges: rows("challenges"), shared_models: rows("shared_models").map(({ id, name, owner, published,
      listed, remixed_from, has_image }) => ({ id, name, owner, published, listed, remixed_from, has_image })),
    storage: [...storage.keys()] });
  }
  const call = /^\/rest\/v1\/rpc\/([a-z_0-9]+)$/.exec(url.pathname);
  if (call) {
    const name = call[1];
    const body = raw.length ? JSON.parse(raw.toString("utf8")) : {};
    asked.push(name);
    log(`rpc ${name}`);
    if (!RPC[name]) return send(out, 404, { message: `Could not find the function public.${name}` });
    try {
      return send(out, 200, await RPC[name](body));
    } catch (trouble) {
      return send(out, trouble.status || 400, { message: String(trouble.message) });
    }
  }
  const table = /^\/rest\/v1\/([a-z_0-9]+)$/.exec(url.pathname);
  if (table) {
    const body = raw.length ? JSON.parse(raw.toString("utf8")) : null;
    asked.push(`${incoming.method} ${table[1]}`);
    log(`rest ${incoming.method} ${table[1]}${url.search}`);
    const [status, value] = rest(incoming.method, table[1], url.searchParams, body, String(incoming.headers.prefer || ""));
    return send(out, status, value);
  }
  const object = /^\/storage\/v1\/object\/(?:public\/|authenticated\/)?([^/]+)\/(.+)$/.exec(url.pathname);
  if (object) {
    const [, bucket, path] = object;
    const key = `${bucket}/${decodeURIComponent(path)}`;
    if (incoming.method === "POST" || incoming.method === "PUT") {
      storage.set(key, { bytes: raw, type: String(incoming.headers["content-type"] || "application/octet-stream") });
      log(`storage put ${key} ${raw.length}`);
      return send(out, 200, { Key: key });
    }
    if (storage.has(key)) return send(out, 200, storage.get(key).bytes, storage.get(key).type);
    if (bucket === "parts") {
      const at = new URL(decodeURIComponent(path), PARTS);
      if (existsSync(at)) return send(out, 200, readFileSync(at), "application/octet-stream");
    }
    return send(out, 400, { statusCode: "404", error: "not_found", message: "Object not found" });
  }
  if (/^\/storage\/v1\/object\/[^/]+$/.test(url.pathname) && incoming.method === "DELETE") return send(out, 200, []);
  if (/^\/storage\/v1\/object\/list\//.test(url.pathname)) return send(out, 200, []);
  log(`unknown ${incoming.method} ${url.pathname}`);
  return send(out, 404, { message: "not here" });
}).listen(port, "127.0.0.1", () => console.log(`plan_stand_in: http://127.0.0.1:${port} (January ${january}${pinned ? `, today ${pinned}` : ""}; nothing live)`));
