// The database, as the server: PostgREST with the project's secret key.
//
// Row level security keeps every other key out of the relay's and the
// connector's tables (supabase/relay.sql, supabase/oauth.sql), so this is
// the only way in to them. Shared by the relay (api/mcp.js) and the
// connector's sign-in (api/oauth.js); deploy.sh puts a copy beside each.

import { AsyncLocalStorage } from "node:async_hooks";

export function dbConfigured() {
  return Boolean(process.env.SUPABASE_URL && process.env.SUPABASE_SECRET_KEY);
}

/// fetch, for one call to the project that names itself when it fails:
/// [what] is its verb and its table or bucket ("storage POST png"), never a
/// row or a file's name. Given up after [seconds], its answer's reading
/// included, it throws "<what>: no answer in <seconds> s"; never reaching
/// the project, "<what>: not reached". A bare abort says only "The
/// operation was aborted due to timeout", which is all seven refused
/// publishes left in the log on 2026-11-02, when Supabase's storage took
/// up to 40 s a write (sharetime).
export async function reach(what, seconds, url, init = {}) {
  const deadline = new AbortController();
  setTimeout(() => deadline.abort(new Error(`${what}: no answer in ${seconds} s`)), seconds * 1000).unref?.();
  try {
    return await fetch(url, { ...init, signal: deadline.signal });
  } catch (trouble) {
    if (deadline.signal.aborted) throw deadline.signal.reason;
    throw new Error(`${what}: not reached (${trouble?.cause?.code || trouble?.message || trouble})`);
  }
}

/// A read of Supabase Storage that rides out a burst: asked once more, a
/// short and jittered pause later, where storage answered 429 or 5xx or
/// was not reached; given up after [seconds] is never asked again, which
/// would double a wait already too long. Storage answered 502 in bursts
/// twice on 2026-12-10 (rel-m430's and rel-m434's previews): every
/// /m/<id>.webp, .mpd, cutout and avatar asked in them failed, and a
/// model's page was drawn without its parts (uxaudit8 #8). The parts
/// bucket's reads do the same (api/_omr_credit.js storeBytes). Only for a
/// read: a write asked twice may land twice. The answer as reach gives it,
/// the last one where both failed.
export const STORAGE_TRIES = 2;
const STORAGE_WAIT_MS = 400;
export async function reachStorage(what, seconds, url, init = {}) {
  for (let tried = 1; ; tried += 1) {
    let answer = null;
    try {
      answer = await reach(what, seconds, url, init);
    } catch (trouble) {
      if (tried >= STORAGE_TRIES || !/: not reached/.test(String(trouble?.message || ""))) throw trouble;
    }
    if (answer && answer.status !== 429 && answer.status < 500) return answer;
    if (tried >= STORAGE_TRIES) return answer;
    await answer?.body?.cancel().catch(() => {});
    await new Promise((resolve) => setTimeout(resolve, STORAGE_WAIT_MS * (1 + Math.random())));
  }
}

/// The files of Storage's [bucket] whose names start with [start] (the whole
/// bucket for ""), as storage lists them ({name, id, updated_at, created_at,
/// metadata}), a thousand a page by the name after the last (list-v2's
/// cursor). Never by offset: storage.search walks every name before an
/// offset one at a time, so page k of a listing cost k pages (the parts
/// bucket's 130,552 names, up to 5.7 s a page; storage.search was the live
/// database's largest cost, 13,784 s from 11-14 to 12-22). [start] matches
/// case and all: `${id}.` is exactly one link's files, read by an index seek.
export async function storedFiles(bucket, start = "") {
  const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
  const key = process.env.SUPABASE_SECRET_KEY;
  const out = [];
  for (let cursor = null; ;) {
    const answer = await reach(`storage list ${bucket}`, 20, `${base}/storage/v1/object/list-v2/${bucket}`, {
      method: "POST",
      headers: { apikey: key, authorization: `Bearer ${key}`, "content-type": "application/json" },
      body: JSON.stringify({ prefix: start, limit: 1000, ...(cursor ? { cursor } : {}) }),
    });
    // No such bucket yet (before its .sql): nothing in it.
    if (answer.status === 400 || answer.status === 404) return out;
    if (!answer.ok) throw new Error(`storage list ${bucket}: ${answer.status}`);
    const page = await answer.json();
    for (const file of page?.objects || []) if (file && file.id !== null) out.push(file);
    if (!page?.hasNext || !page.nextCursor) return out;
    cursor = page.nextCursor;
  }
}

/// What the CDN may serve of a picture or a file it kept while Brickworks
/// answers 5xx (Vercel honours stale-if-error): its last good copy for a
/// day, rather than a broken picture (uxaudit8 #8). A taken-down model
/// answers 404 or 410, which no stale copy stands in for, and its pages
/// and pictures leave the CDN by their tags (api/_directory.js forgetPages).
export const STALE_IF_ERROR = "stale-if-error=86400";

/// [read], a lookup beside what was asked for (a count, a mark, a credit,
/// what a model is based on), or null when it fails: the answer it is part
/// of still goes out with that field unknown, and the failure is logged by
/// the name db() gives it ("share: database GET model_stats: 555"). One
/// read of a build count failing took a whole shared model down with it
/// (rel-m251, 2026-11-03). Never for what was asked for itself: that fails.
export function orUnknown(where, read) {
  return Promise.resolve(read).catch((trouble) => {
    console.error(`${where}: ${String(trouble?.message || trouble).slice(0, 160)}`);
    return null;
  });
}

// ---------------------------------------------------------------------------
// A page's reads in one round trip (pagedraw, 2026-12-22).
//
// At 11:23:44Z on 12-22, 51 stale model pages were drawn again at once, each
// with 20 PostgREST requests in seven waves one after another; 59 requests
// then waited 15-28 s for a connection. A page kind's own function
// (supabase/page_draws.sql) answers every read its draw makes in one call,
// each as {rpc, args, answer}, {get, answer} or {all, answer} (dbAll's every
// row): the request as db() is asked
// it, and what PostgREST would have answered. The draw runs as before inside
// withReads, and db() answers a read that is among them from them; one that
// is not (a read the page gained later, a page that is gone) is asked as
// before, so a function behind its page costs round trips, never a wrong page.

const drawing = new AsyncLocalStorage();

/// How long a read of a page's draw waits: a stuck draw gives up in seconds
/// (the CDN goes on serving the copy it kept), never holding a connection 15.
export const DRAW_SECONDS = 5;

/// [value] as JSON with each object's keys in order: a body as the function
/// writes it and as a page writes it are the same key.
function inOrder(value) {
  if (Array.isArray(value)) return `[${value.map(inOrder).join(",")}]`;
  if (value && typeof value === "object") {
    return `{${Object.keys(value).sort().filter((name) => value[name] !== undefined)
      .map((name) => `${JSON.stringify(name)}:${inOrder(value[name])}`).join(",")}}`;
  }
  return JSON.stringify(value ?? null);
}

const readKey = (method, path, body) => `${method} ${path}${body === undefined ? "" : ` ${inOrder(body)}`}`;

/// What [drawn] holds for this request, a copy (a page changes what it is
/// given in place), or undefined. A read marked subset ({arg, row}) answers a
/// call asking for some of its [arg], with the rows whose [row] is one of them.
function keptRead(drawn, method, path, body) {
  const key = readKey(method, path, body);
  if (drawn.kept.has(key)) return structuredClone(drawn.kept.get(key));
  const part = method === "POST" ? drawn.subsets.get(path) : null;
  const asked = part && body && Array.isArray(body[part.subset.arg]) ? body[part.subset.arg].map(String) : null;
  if (!asked || !Array.isArray(part.answer) || !asked.every((one) => part.of.has(one))) return undefined;
  return structuredClone(part.answer.filter((row) => asked.includes(String(row?.[part.subset.row]))));
}

/// [draw] run with [reads] (a page kind's function's answer) answering the
/// reads it makes; with none (null: before its function, or a page that has
/// none), as before, each read asked in its turn. Every read asked in it,
/// kept or not, gives up after DRAW_SECONDS. What it asked that was not
/// among them is logged by name, never with a value.
export async function withReads(reads, draw) {
  const drawn = { kept: new Map(), subsets: new Map(), missed: new Set() };
  for (const read of Array.isArray(reads) ? reads : []) {
    if (read?.rpc && read.subset && Array.isArray(read.args?.[read.subset.arg])) {
      drawn.subsets.set(`rpc/${read.rpc}`, { ...read, of: new Set(read.args[read.subset.arg].map(String)) });
    } else if (read?.rpc) drawn.kept.set(readKey("POST", `rpc/${read.rpc}`, read.args ?? {}), read.answer);
    else if (read?.get) drawn.kept.set(readKey("GET", read.get), read.answer);
    else if (read?.all) drawn.kept.set(readKey("ALL", read.all), read.answer);
  }
  try {
    return await drawing.run(drawn, draw);
  } finally {
    if (Array.isArray(reads) && drawn.missed.size) console.error(`reads: asked besides its function: ${[...drawn.missed].join(", ")}`);
  }
}

/// A page kind's function's answer ([name], [args]), for withReads: null
/// before its file is applied, and the page is drawn as before. One that
/// does not answer in DRAW_SECONDS throws: the draw fails in seconds.
export async function drawReads(name, args) {
  try {
    const reads = await db(`rpc/${name}`, { method: "POST", body: args, seconds: DRAW_SECONDS });
    return Array.isArray(reads) ? reads : null;
  } catch (trouble) {
    if (/: 404$/.test(String(trouble?.message || ""))) return null;
    throw trouble;
  }
}

/// One PostgREST request. Throws on anything but a success, naming the
/// table and the status and nothing else (no row ever ends up in a log).
/// Given up after [seconds]: a read in the way of every call (the session
/// behind a token, api/_auth.js) gives up sooner than one asked for itself.
export async function db(path, { method = "GET", body, prefer, seconds = 15 } = {}) {
  const drawn = drawing.getStore();
  if (drawn && !prefer) {
    const kept = keptRead(drawn, method, path, body);
    if (kept !== undefined) return kept;
    drawn.missed.add(`${method} ${path.split("?")[0]}`);
    seconds = Math.min(seconds, DRAW_SECONDS);
  }
  const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
  const key = process.env.SUPABASE_SECRET_KEY;
  const headers = {
    apikey: key,
    authorization: `Bearer ${key}`,
    "content-type": "application/json",
  };
  if (prefer) headers.prefer = prefer;
  const what = `database ${method} ${path.split("?")[0]}`;
  const answer = await reach(what, seconds, `${base}/rest/v1/${path}`, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  if (!answer.ok) {
    // What the database said, for a caller that must tell its own
    // refusal (a trigger's words) from any other: kept off the message, and
    // not enumerable, so a log of the error never prints a row's values.
    // And the status it answered, for one that asks again only after a 5xx
    // (api/_auth.js sessionOf); not .status, which callers read as theirs.
    const trouble = new Error(`${what}: ${answer.status}`);
    const said = await answer.text().catch(() => "");
    let message = "";
    try { message = String(JSON.parse(said)?.message || ""); } catch { /* not PostgREST's JSON */ }
    Object.defineProperty(trouble, "said", { value: message, enumerable: false });
    Object.defineProperty(trouble, "answered", { value: answer.status, enumerable: false });
    throw trouble;
  }
  const text = await answer.text();
  return text ? JSON.parse(text) : null;
}

/// How many rows [path] (a table and its filter) has, counted by the
/// database: never the length of a read, which PostgREST stops at its page
/// of 1,000 rows (review of lists1: a list of 2,000 sets read as 1,000).
export async function dbCount(path) {
  const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
  const key = process.env.SUPABASE_SECRET_KEY;
  const what = `database COUNT ${path.split("?")[0]}`;
  const answer = await reach(what, 15, `${base}/rest/v1/${path}`, { method: "HEAD",
    headers: { apikey: key, authorization: `Bearer ${key}`, prefer: "count=exact" } });
  if (!answer.ok) throw new Error(`${what}: ${answer.status}`);
  const total = Number(String(answer.headers.get("content-range") || "").split("/")[1]);
  if (!Number.isInteger(total)) throw new Error(`${what}: no count`);
  return total;
}

/// Every row [path] reads, however many: page after page in [order] (a
/// unique order, so no row is read twice or missed) until the database's
/// own count of them is read, where one read stops at PostgREST's page
/// (max-rows, 1,000 here).
export async function dbAll(path, order) {
  const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
  const key = process.env.SUPABASE_SECRET_KEY;
  const what = `database GET ${path.split("?")[0]}`;
  const joined = `${path}${path.includes("?") ? "&" : "?"}order=${order}`;
  // Among a page's reads ({all}: every row, in its order).
  const drawn = drawing.getStore();
  if (drawn?.kept.has(readKey("ALL", joined))) return structuredClone(drawn.kept.get(readKey("ALL", joined)));
  if (drawn) drawn.missed.add(`ALL ${path.split("?")[0]}`);
  const rows = [];
  let total = Infinity;
  while (rows.length < total) {
    const answer = await reach(what, 15, `${base}/rest/v1/${joined}&offset=${rows.length}`, {
      headers: { apikey: key, authorization: `Bearer ${key}`, prefer: "count=exact" } });
    if (!answer.ok) throw new Error(`${what}: ${answer.status}`);
    const counted = Number(String(answer.headers.get("content-range") || "").split("/")[1]);
    const page = JSON.parse((await answer.text()) || "[]");
    if (Number.isInteger(counted)) total = counted;
    if (!Array.isArray(page) || page.length === 0) break;
    rows.push(...page);
  }
  return rows;
}
