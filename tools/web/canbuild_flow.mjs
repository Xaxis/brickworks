// "You have 87%" on every model (canbuild, 2026-12-10): a collector who owns
// three sets sees, on the home feed's posts, the gallery's cards and a
// model's own page, how much of each model they own, Build it one press
// away, Missing N parts on its page, and the gallery's I can build now.
//
//   node --env-file=.env tools/web/relay_server.mjs 15761 --live-db &
//   node --env-file=.env tools/web/canbuild_flow.mjs --url=http://127.0.0.1:15761 --out=DIR
//
// supabase/canbuild.sql is applied (owned_shares_of in the project, 12-22),
// so a local relay needs no hold (above, the flow reading its raw rows with
// node's pg, where tools/pgwhere.mjs finds it), or a preview
// (tools/release/preview_checks.sh's canbuild). --hold=owned_shares (tools/web/canbuild_stand_in.mjs) is for a
// tree whose canbuild.sql changes, and its relay needs pg too.
// Never against brickworks.diy.
//
//   1. A throwaway account owns three sets of the gallery's own LDraw models
//      (10183 Hobby Train, 5891 Apple Tree House, 928 Galaxy Explorer), on
//      the site's own op "own".
//   2. The API: op=owned for the feed's first pages, each share against a
//      count made here from the raw rows (the collection's row and the sets'
//      inventories, model_needs: read only, through the database's own
//      connection); op=list&mine=1 says the same of the same models;
//      can=1 lists only 90% and up, the most complete first; signed out
//      both are refused; a second account with no collection is told
//      nothing, whatever ids or account it names.
//   3. In a browser, at 1280 and 390, light and dark: the home feed (every
//      post's line is its numbers' ownedLine, drawn within 300 ms of the
//      feed; Build it opens the guided build), the gallery with I can build
//      now ticked, and a model's page (its line, Missing N parts opening the
//      Parts tab with Missing chosen); signed out, none of it, and nothing
//      asked. Nothing sideways.
//
// Pictures in --out. The account is deleted at the end with its collection.
import { launch } from "./browser.mjs";
import { deleteAccounts, mintSession, STORAGE_KEY } from "./session.mjs";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { importPg } from "../pgwhere.mjs";
import { builtCount, ownedKey, shardOf } from "../../api/_owned.js";
import { ownedLine } from "../../web/card.js";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "../..");
const site = String(args.url || "http://127.0.0.1:15761").replace(/\/+$/, "").replace(/\/app$/, "");
if (/brickworks\.diy/.test(site)) {
  console.log("canbuild_flow: never against brickworks.diy; a local relay or a preview");
  process.exit(2);
}
const out = path.resolve(String(args.out || "shots/canbuild"));
mkdirSync(out, { recursive: true });
const bypass = process.env.BW_BYPASS || "";
const headers = bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};
const rand = randomBytes(4).toString("hex");
const emails = { ada: `delivered+bw-canbuild-ada-${rand}@resend.dev`, bo: `delivered+bw-canbuild-bo-${rand}@resend.dev` };
// Three sets whose LDraw models the house shares in the gallery: two of them
// 90% and more from their own set, one under. Where they stand in the lists
// is the whole pool's order, so they are asked by id and found by their page
// (pagesOf), never expected on the first.
const SETS = ["10183-1", "5891-1", "928-1"];
const MODELS = { "10183-1": "RGcHLSCnQj", "5891-1": "4b8TcCfUFu", "928-1": "CQGKA45Wdy" };
const SHARDS = path.join(root, "assets/generated/sets");
// How soon after the feed is drawn its posts say what is owned.
const WITHIN_MS = 300;

let failed = 0;
let passed = 0;
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (ok) passed += 1;
  else failed += 1;
  return ok;
};
const errors = [];
const findings = { sets: SETS, shares: [], feed: {}, gallery: {}, model: {}, signed_out: {} };

async function api(pathname, { method = "GET", token, body } = {}) {
  const sent = { ...headers };
  if (token) sent.authorization = `Bearer ${token}`;
  if (body !== undefined) sent["content-type"] = "application/json";
  const started = performance.now();
  const reply = await fetch(`${site}${pathname}`, { method, headers: sent, body: body === undefined ? undefined : JSON.stringify(body) });
  const text = await reply.text();
  let parsed = {};
  try { parsed = JSON.parse(text); } catch { parsed = { text }; }
  return { status: reply.status, body: parsed, ms: Math.round(performance.now() - started) };
}

/// The page of the list at [listed] (an op=list address without its page)
/// each of [wanted] is on, id -> page, or none for one not met in [bound]
/// pages: the pool's other models put the house's anywhere.
async function pagesOf(wanted, listed, token, bound = 20) {
  const found = {};
  for (let page = 1; page <= bound && wanted.some((id) => !found[id]); page += 1) {
    const reply = await api(`${listed}&page=${page}`, { token });
    for (const one of reply.body.models || []) if (wanted.includes(one.id) && !found[one.id]) found[one.id] = page;
    if (reply.status !== 200 || !reply.body.more) break;
  }
  return found;
}

/// Every model of the list at [listed], page after page while it says
/// there are more (at most [bound]).
async function everyPage(listed, token, bound = 10) {
  const all = [];
  let first = null;
  for (let page = 1; page <= bound; page += 1) {
    const reply = await api(`${listed}&page=${page}`, { token });
    first ??= reply;
    all.push(...(reply.body.models || []));
    if (reply.status !== 200 || !reply.body.more) break;
  }
  return { first, all };
}

// The raw rows, read only, through the database's own connection.
if (!process.env.SUPABASE_DB_PASSWORD) {
  console.log("canbuild_flow: needs .env's SUPABASE_DB_PASSWORD");
  process.exit(2);
}
const pg = await importPg("canbuild_flow");
if (!pg) process.exit(2);
// One connection, made again at the next read when the database drops it. A lost connection was an 'error'
// nothing heard, which ended the flow before it deleted its accounts (pgtests, 12-22: read ETIMEDOUT).
let client = null;
async function connection() {
  if (client) return client;
  const made = new pg.Client({ host: process.env.SUPABASE_POOLER || "aws-0-us-east-1.pooler.supabase.com", port: 5432,
    user: `postgres.${process.env.SUPABASE_PROJECT_REF}`, password: process.env.SUPABASE_DB_PASSWORD, database: "postgres",
    ssl: { rejectUnauthorized: false } });
  made.on("error", (trouble) => {
    console.log(`  (the database's connection was lost: ${trouble.code || trouble.message}; made again at the next read)`);
    if (client === made) client = null;
  });
  await made.connect();
  await made.query("set default_transaction_read_only = on");
  client = made;
  return made;
}
await connection();
const rows = async (sql, values = []) => (await (await connection()).query(sql, values)).rows;

const shards = new Map();
const inventory = (set) => {
  const n = shardOf(set);
  if (!shards.has(n)) shards.set(n, JSON.parse(readFileSync(path.join(SHARDS, `${String(n).padStart(3, "0")}.json`), "utf8")));
  return shards.get(n).sets?.[String(set).toLowerCase()] || null;
};

/// What [account] owns, key -> qty, from their collection's raw row: each
/// set's inventory times its copies kept apart, and the loose parts.
async function ownedRaw(account) {
  const [row] = await rows("select sets, parts from public.collections where owner = $1", [account]);
  const own = new Map();
  // Spelled as a pool is (api/_owned.js poolOf): a set's 3001a, a moulding
  // the catalogue does not name, is the 3001 it stands in for.
  const add = (part, colour, n) => {
    const key = ownedKey(part, colour, undefined, { moulds: true });
    if (key && n > 0) own.set(key, (own.get(key) || 0) + n);
  };
  for (const one of row?.sets || []) {
    const record = inventory(one.set);
    const apart = Math.max(1, Number(one.qty) || 1) - builtCount(one);
    for (const [part, colour, qty] of record?.p || []) add(part, colour, qty * apart);
  }
  for (const lot of row?.parts || []) add(lot.part, lot.colour, Number(lot.qty) || 0);
  return own;
}

/// Each model's share of [own], from model_needs' raw rows: {pieces, have,
/// shaped} (shaped: each part in any colour).
async function sharesRaw(ids, own) {
  const found = await rows(`select n.model, n.part, n.colour, n.qty from public.model_needs n
    join public.shared_models m on m.id = n.model where m.published and not m.barred and n.model = any($1)`, [ids]);
  const byPart = new Map();
  for (const [key, qty] of own) {
    const part = key.slice(0, key.lastIndexOf("/"));
    byPart.set(part, (byPart.get(part) || 0) + qty);
  }
  const out = new Map();
  const need = new Map();
  for (const row of found) {
    const one = out.get(row.model) || { pieces: 0, have: 0, shaped: 0 };
    one.pieces += Number(row.qty);
    one.have += Math.min(Number(row.qty), own.get(`${row.part}/${row.colour}`) || 0);
    out.set(row.model, one);
    const parts = need.get(row.model) || new Map();
    parts.set(row.part, (parts.get(row.part) || 0) + Number(row.qty));
    need.set(row.model, parts);
  }
  for (const [model, parts] of need) {
    let shaped = 0;
    for (const [part, n] of parts) shaped += Math.min(n, byPart.get(part) || 0);
    const one = out.get(model);
    one.shaped = Math.max(shaped, one.have);
  }
  return out;
}

// --api: the API's checks alone, no browser (a quick look while building).
const WIDTHS = args.api ? [] : [1280, 390];
const browser = args.api ? null : await launch({ signedOut: true });
async function context({ as = null, width = 1280, height = 900, dark = false } = {}) {
  const phone = width < 600;
  const made = await browser.newContext({ viewport: { width, height }, extraHTTPHeaders: headers,
    colorScheme: dark ? "dark" : "light", isMobile: phone, hasTouch: phone,
    ...(phone ? { deviceScaleFactor: 2 } : {}) });
  if (as) {
    await made.addInitScript(([name, value]) => {
      try {
        if (!localStorage.getItem(name) && !sessionStorage.getItem("canbuild.seeded")) localStorage.setItem(name, value);
        sessionStorage.setItem("canbuild.seeded", "1");
      } catch {}
    }, [STORAGE_KEY, JSON.stringify(as.kept)]);
  }
  // When the feed is drawn and when each post says what is owned, by the
  // page's own clock (performance.now), watched from the first byte.
  await made.addInitScript(() => {
    const marks = { feed: null, posts: {}, lines: {} };
    globalThis.__canbuild = marks;
    const watch = () => {
      const look = () => {
        const now = performance.now();
        if (marks.feed === null && document.documentElement.dataset.feedLive) marks.feed = now;
        for (const post of document.querySelectorAll("article.post.build[data-id]")) {
          const id = post.dataset.id;
          if (!(id in marks.posts)) marks.posts[id] = now;
          if (!(id in marks.lines) && post.querySelector(".post-owned")) marks.lines[id] = now;
        }
      };
      look();
      new MutationObserver(look).observe(document.documentElement, { attributes: true, attributeFilter: ["data-feed-live"],
        childList: true, subtree: true });
    };
    if (document.documentElement) watch();
    else addEventListener("DOMContentLoaded", watch, { once: true });
  });
  return made;
}
function listen(page, who) {
  page.on("pageerror", (e) => errors.push(`${who}: ${String(e).slice(0, 200)}`));
  page.on("console", (m) => {
    if (/SCRIPT ERROR|Content Security Policy|Refused to/.test(m.text())) errors.push(`${who}: ${m.text().slice(0, 220)}`);
  });
}
const shot = (page, name, clip = null) => (clip ? page.locator(clip).first().screenshot({ path: path.join(out, name), timeout: 60000 })
  : page.screenshot({ path: path.join(out, name), timeout: 60000 }))
  .catch((trouble) => console.log(`  --    no picture ${name}: ${String(trouble).split("\n")[0]}`));
const sideways = (page) => page.evaluate(() => document.documentElement.scrollWidth > document.documentElement.clientWidth + 1);
async function until(page, test, what, seconds = 45, arg = null) {
  const end = Date.now() + seconds * 1000;
  for (;;) {
    const value = await page.evaluate(test, arg).catch(() => null);
    if (value) return value;
    if (Date.now() > end) throw new Error(`${what}: not within ${seconds} s`);
    await page.waitForTimeout(200);
  }
}

const who = {};
try {
  console.log(`against ${site}`);
  for (const [name, email] of Object.entries(emails)) who[name] = await mintSession(email);
  for (const one of Object.values(who)) one.id = one.kept.user_id;

  // --- 1. The collection ---------------------------------------------------
  console.log("Ada owns three sets");
  for (const set of SETS) {
    const done = await api("/api/collection", { method: "POST", token: who.ada.access_token,
      body: { op: "own", set, was: 0, qty: 1, id: `own-${rand}-${set}` } });
    check(`Ada owns ${set}: ${done.status} ${JSON.stringify(done.body.done || done.body.error)}`, done.status === 200 && done.body.done?.owned === 1);
  }

  // --- 2. The API ----------------------------------------------------------
  console.log("what she owns of each, asked by id and counted from the raw rows");
  const [top, newest] = await Promise.all(["top", "newest"].map((sort) => api(`/api/share?op=list&page=1&sort=${sort}`)));
  const firstIds = [...new Set([...(top.body.models || []), ...(newest.body.models || [])].map((one) => one.id))]
    .filter((id) => /^[A-Za-z0-9]{10}$/.test(id));
  // The three sets' own models are asked by id beside the first pages',
  // wherever the pool puts them; the page of Top each is on (as Ada's feed
  // asks it) is how far her feed's Show more must go to draw their posts.
  const ids = [...new Set([...firstIds, ...Object.values(MODELS)])];
  const onTop = await pagesOf(Object.values(MODELS), "/api/share?op=list&sort=top&mine=1", who.ada.access_token);
  findings.on_top = onTop;
  check(`the feed's first pages: ${firstIds.length} models; the three sets' own models asked by id beside them, `
    + `on Top's page ${Object.values(MODELS).map((id) => onTop[id] || "none in 20").join(", ")}`,
  firstIds.length >= 24 && Object.values(MODELS).every((id) => onTop[id]));
  const asked = await api(`/api/share?op=owned&ids=${ids.join(",")}`, { token: who.ada.access_token });
  check(`op=owned for ${ids.length}: ${asked.status}, ${Object.keys(asked.body.shares || {}).length} counted, in ${asked.ms} ms`,
    asked.status === 200 && asked.body.collection === true && Object.keys(asked.body.shares || {}).length >= 20);
  const again = await api(`/api/share?op=owned&ids=${ids.join(",")}`, { token: who.ada.access_token });
  findings.api = { first_ms: asked.ms, again_ms: again.ms };
  const raw = await sharesRaw(ids, await ownedRaw(who.ada.id));
  let same = 0;
  for (const id of ids) {
    const said = asked.body.shares?.[id] || null;
    const counted = raw.get(id) || null;
    const ok = (!said && !counted) || (said && counted && said.pieces === counted.pieces && said.have === counted.have
      && said.shaped === counted.shaped);
    if (ok) same += 1;
    findings.shares.push({ id, said, raw: counted, line: said ? ownedLine(said) : "" });
  }
  check(`each model's share as the raw rows count it: ${same} of ${ids.length}`, same === ids.length);
  const sets = Object.entries(MODELS).map(([set, id]) => [set, asked.body.shares?.[id]]);
  check(`the three sets' own models: ${sets.map(([set, s]) => `${set} ${s ? `${s.have}/${s.pieces}` : "none"}`).join(", ")}`,
    sets.every(([, s]) => s && s.have / s.pieces >= 0.5));
  const listMine = await api("/api/share?op=list&page=1&sort=top&mine=1", { token: who.ada.access_token });
  const listSame = (listMine.body.models || []).filter((one) => one.owned && asked.body.shares?.[one.id])
    .every((one) => one.owned.have === asked.body.shares[one.id].have && one.owned.pieces === asked.body.shares[one.id].pieces);
  check("the gallery's list (mine=1) says the same of the same models", listMine.status === 200 && listSame);

  console.log("I can build now");
  // Every page of it, so a model wrongly listed is seen wherever it falls.
  const { first: can, all: canAll } = await everyPage("/api/share?op=list&can=1&mine=1", who.ada.access_token);
  const canIds = canAll.map((one) => one.id);
  const shares = canAll.map((one) => one.owned ? one.owned.have / one.owned.pieces : 0);
  findings.gallery.can = canAll.map((one) => ({ id: one.id, name: one.name, owned: one.owned }));
  check(`can=1: ${can.status}, ${canIds.length} models on its pages, each 90% or more, the most complete first; sorted ${can.body.sort}`,
    can.status === 200 && canIds.length >= 2 && shares.every((s) => s >= 0.9)
    && shares.every((s, i) => i === 0 || s <= shares[i - 1] + 1e-9) && can.body.can === true);
  const under = Object.entries(MODELS).filter(([set]) => (asked.body.shares?.[MODELS[set]]?.have || 0)
    / (asked.body.shares?.[MODELS[set]]?.pieces || 1) < 0.9).map(([, id]) => id);
  check(`a model under 90% is on none of its pages (${under.join(", ") || "none under"}), one over is`,
    under.every((id) => !canIds.includes(id)) && Object.values(MODELS).some((id) => canIds.includes(id)));

  console.log("only ever her own");
  const out1 = await api(`/api/share?op=owned&ids=${ids.slice(0, 5).join(",")}`);
  const out2 = await api("/api/share?op=list&page=1&can=1");
  check(`signed out: op=owned ${out1.status}, can=1 ${out2.status}`, out1.status === 401 && out2.status === 401);
  const bo = await api(`/api/share?op=owned&ids=${ids.join(",")}&account=${who.ada.id}&owner=${who.ada.id}`, { token: who.bo.access_token });
  check(`Bo (no collection) naming Ada's account: ${bo.status} ${JSON.stringify(bo.body).slice(0, 80)}`,
    bo.status === 200 && bo.body.collection === false && Object.keys(bo.body.shares || {}).length === 0);
  const boCan = await api("/api/share?op=list&page=1&can=1&mine=1", { token: who.bo.access_token });
  check(`Bo's I can build now: ${boCan.status} (nothing in his collection)`, boCan.status === 422);
  for (const [bad, why] of [["x", "not an id"], [Array(61).fill("RGcHLSCnQj").map((id, n) => `${id.slice(0, 8)}${String(n).padStart(2, "0")}`).join(","), "61 ids"], ["", "none"]]) {
    const refused = await api(`/api/share?op=owned&ids=${bad}`, { token: who.ada.access_token });
    check(`ids ${why}: ${refused.status}`, refused.status === 400);
  }

  // --- 3. In a browser -----------------------------------------------------
  const lineOf = new Map(findings.shares.map((one) => [one.id, one.line]));
  for (const width of WIDTHS) {
    for (const dark of [true, false]) {
      const theme = dark ? "dark" : "light";
      console.log(`Ada's home feed, gallery and a model's page, ${width} px, ${theme}`);
      const ctx = await context({ as: who.ada, width, height: width < 600 ? 844 : 900, dark });
      const page = await ctx.newPage();
      listen(page, `Ada ${width} ${theme}`);
      const asks = [];
      page.on("request", (request) => { if (new URL(request.url()).pathname === "/api/share" && /op=owned/.test(request.url())) asks.push(request.url()); });
      await page.goto(`${site}/`, { waitUntil: "load" });
      await until(page, () => document.documentElement.dataset.feedLive, `the feed, ${width} px`);
      // Every post drawn, the three sets' too: Show more until they are, a
      // page of Top a press, as far as the farthest of them stands (onTop).
      const reach = Math.max(6, ...Object.values(onTop).map(Number));
      let presses = 0;
      for (; presses < reach; presses += 1) {
        const there = await page.evaluate((wanted) => wanted.every((id) => document.querySelector(`article.post.build[data-id="${id}"]`)),
          Object.values(MODELS));
        if (there) break;
        await page.locator("#feed-more").click({ timeout: 5000 }).catch(() => {});
        await page.waitForTimeout(1200);
      }
      await page.waitForTimeout(800);
      // Build it's address is in data-app until a person points at it (crawlcut, web/theme.js).
      const drawn = await page.evaluate(() => [...document.querySelectorAll("article.post.build[data-id]")].map((post) => ({
        id: post.dataset.id, owned: post.dataset.owned ?? null, line: post.querySelector(".post-owned > span")?.textContent || "",
        build: ((a) => a?.dataset.app || a?.getAttribute("href") || "")(post.querySelector(".post-go [data-verb=\"build\"]")) })));
      const marks = await page.evaluate(() => globalThis.__canbuild);
      const wrong = drawn.filter((post) => lineOf.has(post.id) && post.line !== lineOf.get(post.id));
      const lined = drawn.filter((post) => post.line);
      // How long after the feed was drawn each post said it, or after the
      // post itself went in, for one drawn later (Show more).
      const late = lined.map((post) => Math.round((marks.lines[post.id] ?? Infinity)
        - Math.max(marks.posts[post.id] ?? 0, marks.feed ?? 0)));
      const firstScreen = lined.filter((post) => Object.values(MODELS).includes(post.id));
      findings.feed[`${width}-${theme}`] = { posts: drawn.length, lines: lined.length, after_feed_ms: late, asks: asks.length, presses };
      check(`${drawn.length} posts, ${lined.length} with a line, ${wrong.length} not as their numbers say; `
        + `the three sets' posts lined: ${firstScreen.length} (after ${presses} Show more); Build it opens the guided build`,
      drawn.length >= 6 && wrong.length === 0 && firstScreen.length >= 2
        && lined.every((post) => /view=[A-Za-z0-9]{10}&build/.test(post.build)));
      check(`each line drawn within ${WITHIN_MS} ms of the feed (or of its post, drawn later): ${late.join(", ")} ms`,
        lined.length > 0 && late.every((ms) => ms <= WITHIN_MS));
      check(`nothing sideways; ${asks.length} op=owned asks, none for one post alone`, !(await sideways(page))
        && asks.every((url) => (new URL(url).searchParams.get("ids") || "").split(",").length >= 1));
      const post = page.locator(`article.post.build[data-id="${MODELS["10183-1"]}"]`);
      await post.scrollIntoViewIfNeeded().catch(() => {});
      await page.waitForTimeout(400);
      await shot(page, `feed-${width}-${theme}.png`);
      await shot(page, `feed-post-${width}-${theme}.png`, `article.post.build[data-id="${MODELS["10183-1"]}"]`);

      // The gallery, I can build now ticked by its address.
      await page.goto(`${site}/gallery?can=1`, { waitUntil: "load" });
      await until(page, () => document.documentElement.dataset.gallery === "ready", `the gallery, ${width} px`);
      await page.waitForTimeout(600);
      const gallery = await page.evaluate(() => ({ ticked: document.getElementById("can")?.checked === true,
        offered: !document.getElementById("can-label")?.hidden,
        chip: [...document.querySelectorAll("#chips button")].map((b) => b.textContent),
        cards: [...document.querySelectorAll("#models .model[data-id]")].map((card) => ({ id: card.dataset.id,
          owned: card.dataset.owned || "", line: card.querySelector("small.owned > span")?.textContent || "",
          build: ((a) => a?.dataset.app || a?.getAttribute("href") || "")(card.querySelector(":is(.go, .pick-go) [data-verb=\"build\"]")) })) }));
      findings.gallery[`${width}-${theme}`] = gallery;
      check(`gallery?can=1: ticked ${gallery.ticked}, offered ${gallery.offered}, chip ${JSON.stringify(gallery.chip)}, `
        + `${gallery.cards.length} cards, each 90% or more with Build it`,
      gallery.ticked && gallery.offered && gallery.chip.some((c) => /build now/i.test(c)) && gallery.cards.length >= 2
        && gallery.cards.every((card) => { const [h, p] = card.owned.split("/").map(Number); return h / p >= 0.9 && card.build; }));
      await shot(page, `gallery-can-${width}-${theme}.png`);

      // A model's page: its line under Build it, and Missing N parts.
      const model = MODELS["928-1"];
      await page.goto(`${site}/m/${model}`, { waitUntil: "load" });
      await until(page, () => document.documentElement.dataset.ownedLine, `the model's line, ${width} px`);
      const said = await page.evaluate(() => ({ line: document.getElementById("owned-line")?.textContent || "",
        missing: document.querySelector("#owned-line [data-missing]")?.textContent || "" }));
      const share = asked.body.shares?.[model];
      findings.model[`${width}-${theme}`] = said;
      check(`the model's page: "${said.line}"`, Boolean(share) && said.line.includes(String(share.pieces - share.have))
        && /Missing/.test(said.missing));
      await shot(page, `model-${width}-${theme}.png`, ".model-page .side");
      await page.locator("#owned-line [data-missing]").click();
      const shown = await until(page, () => document.documentElement.dataset.partsShown === "missing"
        && document.querySelector(".parts-mine [data-show='missing'][aria-pressed='true']") ? "missing" : "", "Missing chosen", 45)
        .catch(() => "");
      check(`Missing N parts opens the Parts tab with Missing chosen: ${shown || "no"}`, shown === "missing" && !(await sideways(page)));
      await shot(page, `model-missing-${width}-${theme}.png`, "#parts");
      await ctx.close();
    }
  }

  console.log("signed out, nothing changes and nothing is asked");
  for (const width of WIDTHS) {
    const ctx = await context({ width, height: width < 600 ? 844 : 900, dark: true });
    const page = await ctx.newPage();
    listen(page, `out ${width}`);
    const asks = [];
    page.on("request", (request) => { if (/op=owned|mine=1|can=1/.test(request.url())) asks.push(request.url()); });
    await page.goto(`${site}/`, { waitUntil: "load" });
    await until(page, () => document.documentElement.dataset.feedLive, "the feed signed out");
    await page.waitForTimeout(800);
    const home = await page.evaluate(() => document.querySelectorAll(".post-owned, .owned").length);
    await page.goto(`${site}/gallery`, { waitUntil: "load" });
    await until(page, () => document.documentElement.dataset.gallery === "ready", "the gallery signed out");
    const gallery = await page.evaluate(() => ({ lines: document.querySelectorAll("small.owned").length,
      offered: !document.getElementById("can-label")?.hidden }));
    await page.goto(`${site}/m/${MODELS["928-1"]}`, { waitUntil: "load" });
    await page.waitForTimeout(1500);
    const model = await page.evaluate(() => Boolean(document.getElementById("owned-line")));
    findings.signed_out[width] = { home, gallery, model, asks: asks.length };
    check(`signed out ${width} px: home lines ${home}, gallery lines ${gallery.lines}, offered ${gallery.offered}, `
      + `model line ${model}, asks ${asks.length}`, home === 0 && gallery.lines === 0 && !gallery.offered && !model && asks.length === 0);
    await ctx.close();
  }
  check(`no script errors${errors.length ? `: ${errors.slice(0, 3).join(" | ")}` : ""}`, errors.length === 0);
} catch (trouble) {
  check(`ran to its end: ${String(trouble?.stack || trouble).split("\n").slice(0, 3).join(" ")}`, false);
} finally {
  writeFileSync(path.join(out, "findings.json"), `${JSON.stringify(findings, null, 1)}\n`);
  await browser?.close().catch(() => {});
  await client?.end().catch(() => {});
  // Ada's collection goes with her account; said, so the checks' pool is
  // seen to keep nothing of the run.
  const left = await deleteAccounts(Object.values(emails)).catch((trouble) => [String(trouble)]);
  if (who.ada) check(`the run's two accounts are gone, Ada's collection with them: ${left.join(", ") || "none left"}`, !left.length);
  console.log(`canbuild_flow: ${passed} ok, ${failed} FAIL; pictures and findings.json in ${out}`);
  process.exit(failed ? 1 : 0);
}
