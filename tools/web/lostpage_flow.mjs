// A studio session lost without a word, told at the next start (lostpage, 2026-12-24).
//
// iOS ends a web page's process that holds too much and loads it again: no
// trap, no report, no event. The studio's page keeps one record in
// localStorage while it runs (src/boot/shell.html liveWatch: a heartbeat with
// the page's visibility, its Wasm memory, how far the start came) and lets it
// go at a clean end; the next start in the browser tells each record left as
// a lost session, once (web/tally.js lostSessions: studio_lost_<inuse|away>_
// <threads|nothreads>, how long it ran, and _mb its Wasm memory). Here a
// running studio's page process is ended the way iOS does (Chromium: CDP
// Page.crash; WebKit: its web process killed), and /app opened again in the
// same browser profile, the counter's beacons answered here (page.route) and
// never stored:
//
//   1. in use: the studio up and on screen, its page process ended; the next
//      start tells studio_lost_inuse_<engine> once, with how long it ran,
//      whether it had come up (ok) and its Wasm memory in MB (_mb), and its
//      record is let go.
//   2. a clean close (the page closed: pagehide): the next start tells nothing,
//      and the told session is not told again (a normal second visit).
//   3. a reload the page asked for (location.reload()): nothing told.
//   4. put away: the studio's tab hidden (another tab brought in front; where
//      the browser hides no headless tab, the page told it is hidden as a
//      browser tells it), then its process ended: studio_lost_away_<engine>,
//      never in use.
//   5. lost while starting: the page process ended before the studio came
//      up: in use, ok false (it had not come up).
//   6. a normal visit after: nothing told, one record (its own) kept.
//   7. two tabs started together after a loss: told once between them (each
//      start claims what it tells under one lock).
//   8. closed while its thread is held (lostuse, 2026-12-30): the studio up,
//      its thread held 5 s as a long open or build holds it, the tab closed
//      1.2 s in. Chromium ends the tab's process half a second after the
//      close and its pagehide never runs: told studio_lost_held_<engine>
//      (with _mb and _gap), never in use; the held watch keeps nothing of it.
//   9. closed while the start holds its thread (Godot's main, seconds in one
//      task), before the studio is up: held, ok false, never in use (the
//      shape of most of the live in-use losses: 0.1 s run, 0 MB, not up).
//  10. a hold that ended, then the page process ended: in use, not held (the
//      watch lets the page's id go once its thread is free); its tab loaded
//      again (a new page carrying the tab's sessionStorage), which tells it as
//      found in its own tab (_back).
//   Every lost session's rows: the name (ran), _mb, and the ms from its last
//   beat to the start that told it: _gap from another tab, _back from its
//   own. A page's process is ended in a quiet moment (no 0.3 s task for 3 s):
//   one ended inside a task that long went while held. 8-10 in Chromium only.
//
// Against a local export behind a relay (memory brickworks-web-flows), the
// threaded export for Chromium and the export without threads for WebKit as
// an iPhone, each on its own port, with .env sourced:
//   node tools/web/relay_server.mjs 17901 --static=build/web
//   node tools/web/lostpage_flow.mjs --url=http://127.0.0.1:17901 --engine=chromium --out=DIR
//   node tools/web/relay_server.mjs 17902 --static=build/web-nothreads
//   node tools/web/lostpage_flow.mjs --url=http://127.0.0.1:17902 --engine=webkit --out=DIR
import { launch, START_MS } from "./browser.mjs";
import { devices } from "playwright";
import { mkdirSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import path from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = String(args.url || "http://127.0.0.1:17901").replace(/\/+$/, "").replace(/\/(app|index\.html)$/, "");
if (/(^|\.)brickworks\.diy$/i.test(new URL(site).hostname)) throw new Error("lostpage_flow: never on brickworks.diy");
const engine = args.engine === "webkit" ? "webkit" : "chromium";
const threads = engine === "webkit" ? "nothreads" : "threads";
const out = path.resolve(String(args.out || `shots/lostpage_${engine}`));
mkdirSync(out, { recursive: true });
const cases = new Set(String(args.cases || "1,2,3,4,5,6,7,8,9,10").split(",").map(Number));
const t0 = Date.now();

let failed = 0;
const check = (what, ok, detail = "") => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}${detail ? ` (${detail})` : ""}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  if (!ok) failed += 1;
  return ok;
};
const pause = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

// counted: the page's counting left as a person's (its beacons say check), so
// the studio keeps its record; quiet: the example car, no first screen.
const browser = await launch({ signedOut: true, counted: true, quiet: true, engine });
// WebKit as an iPhone: its user agent, touch and size (the page then starts
// the engine it was served, here the one without threads). A clock where
// counting needs no yes first (web/counting.js asksFirst).
const { defaultBrowserType: _b, viewport: _v, screen: _s, deviceScaleFactor: _d, ...iphone } = devices["iPhone 13"];
const context = await browser.newContext(engine === "webkit"
  ? { ...iphone, viewport: { width: 390, height: 844 }, deviceScaleFactor: 1, timezoneId: "America/New_York" }
  : { viewport: { width: 1280, height: 800 }, timezoneId: "America/New_York" });
const beacons = [];
await context.route("**/api/plans?op=tally", async (route) => {
  beacons.push({ at: Date.now(), body: route.request().postData() || "" });
  await route.fulfill({ status: 204, body: "" });
});
const errors = [];

/// The studio opened in a new page of this one profile.
async function open(label, before = null) {
  const page = await context.newPage();
  page.on("pageerror", (e) => errors.push(`${label}: ${String(e).slice(0, 200)}`));
  page.on("crash", () => console.log(`  (${label}: its page process ended)`));
  if (before) await before(page);
  await page.goto(`${site}/app`, { waitUntil: "domcontentloaded", timeout: 120000 });
  return page;
}

/// The studio up as its page says (brickworksStudioUp, 2 s after the loading screen is done).
async function up(page, label) {
  const ok = await page.waitForFunction(() => window.brickworksStudioUp === true, null, { timeout: START_MS })
    .then(() => true, () => false);
  check(`${label}: the studio came up`, ok);
  return ok;
}

/// This profile's records, as a page of it reads them.
const records = (page) => page.evaluate(() => {
  const found = {};
  for (let at = 0; at < localStorage.length; at += 1) {
    const key = localStorage.key(at);
    if (key && key.startsWith("brickworks.live.")) {
      try { found[key] = JSON.parse(localStorage.getItem(key)); } catch { found[key] = null; }
    }
  }
  return { found, own: window.brickworksLive ? window.brickworksLive.record.id : null, lost: window.brickworksLost || null };
});

/// The lost sessions' rows in the beacons sent since [since].
function lostRows(since) {
  const rows = [];
  for (const one of beacons.filter((b) => b.at >= since)) {
    try {
      rows.push(...(JSON.parse(one.body).e || []).filter((row) => row[1] === "load" && /^studio_lost_/.test(row[2])));
    } catch { /* not a beacon */ }
  }
  return rows;
}
async function rowsWithin(since, ms) {
  const until = Date.now() + ms;
  while (Date.now() < until && !lostRows(since).length) await pause(500);
  // Anything sent beside them, a beat later.
  await pause(1500);
  return lostRows(since);
}

/// Its own record written by the heartbeat, with [want] (the page's visibility) and a beat or two.
async function ownRecord(page, label, want) {
  await pause(6000);
  const seen = await records(page);
  const mine = seen.own ? seen.found[`brickworks.live.${seen.own}`] : null;
  check(`${label}: its record is kept, ${want}`, Boolean(mine && mine.seen === want && mine.beat > 0),
    JSON.stringify(mine || seen).slice(0, 240));
  return mine;
}

// The web process of a page, by elimination: this run's WebKit's web process
// holding the most memory (the studio's: over a GB, a spare one a few hundred MB).
function webkitPageProcess() {
  const parent = new Map();
  const comm = new Map();
  for (const name of readdirSync("/proc")) {
    if (!/^\d+$/.test(name)) continue;
    try {
      const stat = readFileSync(`/proc/${name}/stat`, "utf8");
      const close = stat.lastIndexOf(")");
      comm.set(Number(name), stat.slice(stat.indexOf("(") + 1, close));
      parent.set(Number(name), Number(stat.slice(close + 2).split(" ")[1]));
    } catch { /* gone */ }
  }
  const mine = (pid) => {
    for (let at = pid, hops = 0; at > 1 && hops < 30; at = parent.get(at), hops += 1) if (at === process.pid) return true;
    return false;
  };
  let best = 0;
  let most = -1;
  for (const [pid, name] of comm) {
    // Playwright's WebKit on Linux is the WPE port: its web process is WPEWebProcess.
    if (!/^(WPEWebProcess|WebKitWebProces)/.test(name) || !mine(pid)) continue;
    let rss = 0;
    try { rss = Number((/VmRSS:\s+(\d+)/.exec(readFileSync(`/proc/${pid}/status`, "utf8")) || [])[1]) || 0; } catch { /* gone */ }
    if (rss > most) {
      most = rss;
      best = pid;
    }
  }
  return { pid: best, rssMb: Math.round(most / 1024) };
}

/// Once the page has run no task of 0.3 s or more for 3 s: a page ended inside
/// a task that long went while its thread was held (case 8), and the studio
/// here writes its late files in tasks of a second some moments after it is up.
async function quiet(page) {
  await page.evaluate(() => {
    if (window.lostpageQuiet !== undefined) return;
    window.lostpageQuiet = performance.now();
    try {
      new PerformanceObserver((list) => {
        for (const e of list.getEntries()) if (e.duration >= 300) window.lostpageQuiet = Math.max(window.lostpageQuiet, e.startTime + e.duration);
      }).observe({ type: "longtask", buffered: true });
    } catch { /* none */ }
  }).catch(() => {});
  await page.waitForFunction(() => performance.now() - window.lostpageQuiet > 3000, null, { timeout: 120000, polling: 250 })
    .catch(() => {});
}

/// The page's process ended as iOS ends it: no pagehide, nothing run; in a quiet
/// moment, so it went while it answered.
async function endProcess(page, label) {
  await quiet(page);
  const gone = page.waitForEvent("crash", { timeout: 60000 }).then(() => true, () => false);
  if (engine === "chromium") {
    const cdp = await context.newCDPSession(page);
    cdp.send("Page.crash").catch(() => {});
  } else {
    const { pid, rssMb } = webkitPageProcess();
    console.log(`  (${label}: killing the web process ${pid}, ${rssMb} MB)`);
    check(`${label}: its web process found`, pid > 0, `${rssMb} MB`);
    if (pid) process.kill(pid, "SIGKILL");
  }
  check(`${label}: its page process ended`, await gone);
  await page.close().catch(() => {});
}

/// The tab hidden: another brought in front; where that hides nothing (a
/// headless browser draws every tab), the page told so as a browser tells it.
async function putAway(page, label) {
  const other = await context.newPage();
  await other.bringToFront();
  await pause(1000);
  let how = "another tab brought in front";
  if (await page.evaluate(() => document.visibilityState) !== "hidden") {
    how = "told hidden (this headless browser hides no tab)";
    await page.evaluate(() => {
      Object.defineProperty(Document.prototype, "visibilityState", { get: () => "hidden", configurable: true });
      Object.defineProperty(Document.prototype, "hidden", { get: () => true, configurable: true });
      document.dispatchEvent(new Event("visibilitychange"));
    });
  }
  console.log(`  (${label}: ${how})`);
  return other;
}

const summary = { engine, site, cases: {} };
let page = null;

if (cases.has(1)) {
  console.log(`1. in use: the studio up and on screen, its page process ended (${engine})`);
  page = await open("1a");
  if (await up(page, "1a")) {
    const mine = await ownRecord(page, "1a", "visible");
    check("1a: the record says it came up, its memory and how far the start came",
      Boolean(mine && mine.up === true && mine.mb > 0 && mine.reached && mine.threads === (threads === "threads")),
      mine ? `up ${mine.up}, ${mine.mb} MB, reached ${mine.reached}, threads ${mine.threads}` : "none");
    await endProcess(page, "1a");
    const since = Date.now();
    page = await open("1b");
    const rows = await rowsWithin(since, 120000);
    const main = rows.filter((row) => row[2] === `studio_lost_inuse_${threads}`);
    const mb = rows.filter((row) => row[2] === `studio_lost_inuse_${threads}_mb`);
    const gap = rows.filter((row) => row[2] === `studio_lost_inuse_${threads}_gap`);
    summary.cases[1] = rows;
    check(`1b: the next start tells studio_lost_inuse_${threads} once`,
      main.length === 1 && mb.length === 1 && gap.length === 1 && rows.length === 3, JSON.stringify(rows));
    check("1b: with how long it ran, that it had come up, and its Wasm memory",
      main.length === 1 && main[0][4] > 5000 && main[0][5] === true && mb.length === 1 && mb[0][4] > 0 && mb[0][5] === true,
      main.length ? `ran ${main[0][4]} ms, ok ${main[0][5]}, ${mb[0]?.[4]} MB (the record said ${mine?.mb} a beat before)` : "");
    // Its last beat at most a beat before the crash, the next start opened at once.
    check("1b: and how long before this start its last beat was (_gap: the moments the next start took)",
      gap.length === 1 && gap[0][4] > 0 && gap[0][4] < Date.now() - since + 6000, gap.length ? `${gap[0][4]} ms` : "");
    await pause(2000);
    const seen = await records(page);
    check("1b: the lost record is let go once told; only its own is kept",
      Object.keys(seen.found).length === 1 && Boolean(seen.found[`brickworks.live.${seen.own}`]), Object.keys(seen.found).join(", "));
  }
}

if (cases.has(2)) {
  console.log("2. a clean close, then a normal second visit");
  if (!page) page = await open("2a");
  await up(page, "2a");
  await ownRecord(page, "2a", "visible");
  await page.close({ runBeforeUnload: false });
  const since = Date.now();
  page = await open("2b");
  const ok = await up(page, "2b");
  await pause(8000);
  const rows = lostRows(since);
  summary.cases[2] = rows;
  check("2b: nothing told after a clean close, nor the session told before", ok && rows.length === 0, JSON.stringify(rows));
  const seen = await records(page);
  check("2b: one record kept, its own", Object.keys(seen.found).length === 1 && Boolean(seen.found[`brickworks.live.${seen.own}`]),
    Object.keys(seen.found).join(", "));
}

if (cases.has(3)) {
  console.log("3. a reload the page asked for");
  if (!page) page = await open("3a");
  await up(page, "3a");
  await ownRecord(page, "3a", "visible");
  const before = (await records(page)).own;
  const since = Date.now();
  await page.evaluate(() => location.reload());
  await page.waitForFunction((had) => window.brickworksLive && window.brickworksLive.record.id !== had, before, { timeout: 120000 })
    .catch(() => {});
  const ok = await up(page, "3b");
  await pause(8000);
  const rows = lostRows(since);
  summary.cases[3] = rows;
  check("3b: nothing told after the page's own reload", ok && rows.length === 0, JSON.stringify(rows));
  const seen = await records(page);
  check("3b: one record kept, the new page's", seen.own !== before && Object.keys(seen.found).length === 1,
    Object.keys(seen.found).join(", "));
}

if (cases.has(4)) {
  console.log("4. put away: the tab hidden, then its process ended");
  if (!page) page = await open("4a");
  await up(page, "4a");
  const other = await putAway(page, "4a");
  await ownRecord(page, "4a", "hidden");
  await endProcess(page, "4a");
  await other.close();
  const since = Date.now();
  page = await open("4b");
  const rows = await rowsWithin(since, 120000);
  summary.cases[4] = rows;
  check(`4b: the next start tells studio_lost_away_${threads} once, never in use`,
    rows.filter((row) => row[2] === `studio_lost_away_${threads}`).length === 1
      && rows.filter((row) => row[2] === `studio_lost_away_${threads}_mb`).length === 1 && rows.length === 3,
    JSON.stringify(rows));
}

if (cases.has(5)) {
  console.log("5. lost while starting");
  if (!page) page = await open("5a");
  await up(page, "5a");
  await page.close();
  // The engine's wasm held back, so the start waits on the network with its
  // thread free when its process ends (ended inside the engine's own start,
  // which holds the thread for seconds, it is held: case 9).
  page = await open("5b", (fresh) => fresh.route("**/*.wasm*", async (route) => {
    await pause(90000);
    await route.continue().catch(() => {});
  }));
  // Its record written, and the studio not up yet.
  const written = await page.waitForFunction(() => {
    const id = window.brickworksLive && window.brickworksLive.record.id;
    return Boolean(id && localStorage.getItem(`brickworks.live.${id}`) && window.brickworksStudioUp !== true);
  }, null, { timeout: 120000 }).then(() => true, () => false);
  check("5b: its record is kept while it starts", written);
  await endProcess(page, "5b");
  const since = Date.now();
  page = await open("5c");
  const rows = await rowsWithin(since, 120000);
  summary.cases[5] = rows;
  const main = rows.filter((row) => row[2] === `studio_lost_inuse_${threads}`);
  check(`5c: told as studio_lost_inuse_${threads}, ok false (it had not come up)`,
    main.length === 1 && main[0][5] === false && rows.length === 3, JSON.stringify(rows));
}

if (cases.has(6)) {
  console.log("6. a normal visit after");
  if (!page) page = await open("6a");
  await up(page, "6a");
  await page.close();
  const since = Date.now();
  page = await open("6b");
  const ok = await up(page, "6b");
  await pause(8000);
  const rows = lostRows(since);
  summary.cases[6] = rows;
  check("6b: nothing told", ok && rows.length === 0, JSON.stringify(rows));
  const seen = await records(page);
  check("6b: one record kept, its own", Object.keys(seen.found).length === 1, Object.keys(seen.found).join(", "));
}

if (cases.has(7)) {
  console.log("7. two tabs start together after a loss");
  if (!page) page = await open("7a");
  await up(page, "7a");
  await ownRecord(page, "7a", "visible");
  await endProcess(page, "7a");
  const since = Date.now();
  const [left, right] = await Promise.all([open("7b"), open("7c")]);
  await rowsWithin(since, 120000);
  // Both starts past their judging.
  await pause(8000);
  const all = lostRows(since);
  summary.cases[7] = all;
  check(`7: told once between them (studio_lost_inuse_${threads} and its _mb), never twice`,
    all.filter((row) => row[2] === `studio_lost_inuse_${threads}`).length === 1 && all.length === 3, JSON.stringify(all));
  // Closed once up: closed in its start, whose first task holds the thread for
  // seconds, it is itself a session lost while held (case 9), told by the next.
  await up(right, "7c");
  await right.close();
  page = left;
}

// The page's thread held for [ms] from a timer, as a long open or build holds
// it (evaluate itself returns at once).
const hold = (page, ms) => page.evaluate((ms) => {
  setTimeout(() => {
    const at = performance.now();
    while (performance.now() - at < ms) { /* held */ }
  }, 20);
}, ms);
/// This profile's ids the held watch keeps (shell.html LIVE_HELD), as a page of it reads them.
const heldIds = (page) => page.evaluate(() => new Promise((resolve) => {
  const ask = indexedDB.open("brickworks-live", 1);
  ask.onupgradeneeded = () => ask.result.createObjectStore("held");
  ask.onerror = () => resolve(null);
  ask.onsuccess = () => {
    const all = ask.result.transaction("held").objectStore("held").getAllKeys();
    all.onsuccess = () => { ask.result.close(); resolve(all.result); };
    all.onerror = () => resolve(null);
  };
}));
/// The told rows of one lost session named [name], and nothing else told.
function toldOnce(rows, name) {
  return ["", "_mb", "_gap"].every((also) => rows.filter((row) => row[2] === `${name}${also}`).length === 1) && rows.length === 3;
}

// 8-10 close a tab, which a headless WebKit here does not end the way a
// person's close does: Chromium's alone (lostuse).
if (cases.has(8) && engine === "chromium") {
  console.log("8. closed while its thread is held (a page that stopped answering, given up on)");
  if (!page) page = await open("8a");
  await up(page, "8a");
  const gone = await ownRecord(page, "8a", "visible");
  await hold(page, 5000);
  // The worker keeps the page's id once it has heard nothing for 0.4 s.
  await pause(1200);
  const closing = Date.now();
  await page.close({ runBeforeUnload: false });
  const took = Date.now() - closing;
  const since = Date.now();
  page = await open("8b");
  const rows = await rowsWithin(since, 120000);
  summary.cases[8] = rows;
  check("8a: the tab closed before its thread was free (its pagehide never ran)", took < 4000, `${took} ms`);
  check(`8b: told as studio_lost_held_${threads} once (with _mb and _gap), never in use`,
    toldOnce(rows, `studio_lost_held_${threads}`) && rows[0][5] === true, JSON.stringify(rows));
  // (The new page's own start may hold its thread meanwhile, and keep its own id until its next ping.)
  const kept = await heldIds(page);
  check("8b: the held watch keeps nothing of the told session", Array.isArray(kept) && Boolean(gone?.id)
    && !kept.includes(gone.id), `${gone?.id} among ${JSON.stringify(kept)}`);
}

if (cases.has(9) && engine === "chromium") {
  console.log("9. closed while the start holds its thread (Godot's main), before the studio is up");
  await page?.close();
  page = await open("9a");
  let closed = false;
  let last = null;
  for (let i = 0; i < 2000 && !closed; i += 1) {
    // The page answers at once unless a task holds its thread.
    const answer = await Promise.race([page.evaluate(() => ({ beat: window.brickworksLive ? window.brickworksLive.record.beat : 0,
      up: window.brickworksStudioUp === true })).catch(() => null), pause(1500).then(() => "held")]);
    if (answer === "held" && last && last.beat > 0 && !last.up) {
      await page.close({ runBeforeUnload: false });
      closed = true;
    } else if (answer && answer !== "held") {
      last = answer;
      if (answer.up) break;
      await pause(100);
    }
  }
  check("9a: the start held its thread for 1.5 s once its record was written, and the tab was closed then", closed,
    JSON.stringify(last));
  const since = Date.now();
  page = await open("9b");
  const rows = await rowsWithin(since, 120000);
  summary.cases[9] = rows;
  check(`9b: told as studio_lost_held_${threads} once, ok false (it had not come up), never in use`,
    toldOnce(rows, `studio_lost_held_${threads}`) && rows[0][5] === false, JSON.stringify(rows));
}

if (cases.has(10) && engine === "chromium") {
  console.log("10. a hold that ended, then the page process ended: in use, not held");
  if (!page) page = await open("10a");
  await up(page, "10a");
  const mine = await ownRecord(page, "10a", "visible");
  const tab = await page.evaluate(() => sessionStorage.getItem("brickworks.live")).catch(() => null);
  check("10a: the tab keeps its page's id (sessionStorage brickworks.live)", Boolean(mine) && tab === mine.id, String(tab));
  await hold(page, 1500);
  await pause(4000);
  const after = await heldIds(page);
  // Only its own: case 9 closes the page before it inside its start's hold,
  // whose telling page was closed in its own hold before the mark's delete
  // could commit, so that mark is kept, never told (its record is gone), until
  // a worker's start lets it go a week on.
  check("10a: the held watch let the page's id go once its thread was free",
    Boolean(mine) && Array.isArray(after) && !after.includes(mine.id), `${mine?.id} among ${JSON.stringify(after)}`);
  await endProcess(page, "10a");
  // Loaded again in the same tab, as the browser does after a crash (iOS by
  // itself, Chromium's Reload): Playwright gives up a crashed page, so a new
  // one carries the tab's sessionStorage, which the browser keeps with the tab.
  const since = Date.now();
  page = await open("10b", (fresh) => fresh.addInitScript((id) => {
    try { if (!sessionStorage.getItem("brickworks.live")) sessionStorage.setItem("brickworks.live", id); } catch { /* none */ }
  }, String(tab)));
  const rows = await rowsWithin(since, 120000);
  summary.cases[10] = rows;
  check(`10b: told as studio_lost_inuse_${threads} once, never held, found again in its own tab (_back, not _gap)`,
    ["", "_mb", "_back"].every((also) => rows.filter((row) => row[2] === `studio_lost_inuse_${threads}${also}`).length === 1)
      && rows.length === 3, JSON.stringify(rows));
}

if (page) await page.screenshot({ path: path.join(out, `last_${engine}.png`) }).catch(() => {});
const shellErrors = errors.filter((line) => /liveWatch|brickworksLive|brickworksLost|tally/i.test(line));
check("no page error from the record or the counter", shellErrors.length === 0, shellErrors.slice(0, 3).join(" | "));
summary.errors = errors.slice(0, 40);
summary.beacons = beacons.length;
writeFileSync(path.join(out, `summary_${engine}.json`), JSON.stringify(summary, null, 2));
await context.close().catch(() => {});
await browser.close().catch(() => {});
console.log(`lostpage_flow ${engine}: ${failed ? `${failed} FAIL` : "all ok"} in ${Math.round((Date.now() - t0) / 1000)} s`);
process.exit(failed ? 1 : 0);
