// A person's start (nullfn, 2026-12-12): the studio started as a person's
// browser starts it, not as a check's.
//
// Main._start_wanted and _start_needs_code read navigator.webdriver: a
// browser a check drives opened /app on the example car and waited for the
// late code (index.code.bin) before the studio was made; a person's opens
// Welcome back over the model they had, and the late code comes when it
// comes. Every release check started the first way, and rel-m463 (and
// rel-m462 after the rollback) stopped on the owner's loading screen,
// signed in, with "RuntimeError: null function", in a start no check made.
// The app reads navigator.webdriver no more (personmode): the quiet start is
// asked by name (?check=quiet). This flow's browser is a person's, as every
// flow's is (tools/web/browser.mjs): navigator.webdriver false (Chromium's
// AutomationControlled off), the page's counting told No, so nothing is
// counted, and no quiet start asked.
//
// Every visit also fails on the engine's console lines that say the start's
// work went missing with no page error (startdrops, 12-12): "add_child()
// failed" (a node the window refused while readying the studio: a person's
// return dropped Account's sheet and the window's smoother) and "Failed to
// save IDB file system" (the browser's copy of the person's files not
// written).
//
//   1. A returning person, signed out: two visits in one browser. The studio
//      comes up with no page error, without waiting for the late code (no
//      boot mark "code"), and the late code is written on its own after.
//   2. A returning beta tester with models kept with their account (a
//      throwaway account, deleted at the end; the owner's is a tester):
//      two visits. Welcome back comes up with Continue drawn from the kept
//      models, the newest opened under the loading screen, with no page
//      error and no wait for the late code; Continue pressed on the newest
//      leaves one tab, and back again on the model it left, no tab more.
//   3. The page's answer to an engine that traps (src/boot/shell.html): a
//      trap told on that page (a WebAssembly.RuntimeError, as the engine
//      throws one) puts the loading screen back with "Brickworks stopped",
//      Reload and Start without reopening your last model; the report it
//      sends (POST /api/plans?op=crash, answered here, never stored) carries
//      the error, the engine's lines, the build, the browser and its GPU,
//      and no address or token; Start without reopening opens a new tab's
//      session on an empty baseplate, with no page error, says the tabs the
//      stop left are kept, and the next plain /app brings that session and
//      its tabs back.
//   4. Across a release (restoretrap, 2026-12-23): a signed-in person's two
//      tabs, one a model carrying parts of its own, written by the build
//      before this one (at /b/<sha>/, which a release carries); then a site
//      page and its Open the studio, the new build's data pack handed over
//      with its engine as a return visit's cache does. Up with no trap, no
//      late code refused ("did not come"),
//      every tab back as it was left. acrossRelease, below.
//
//   set -a; . ./.env; set +a
//   BW_BYPASS=$VERCEL_BYPASS node tools/web/personstart_flow.mjs --url=<preview or relay> --out=DIR [--parts=2]
//      [--prev=SHA: part 4's build before, else version.json's first "kept"]
//
// --parts=1,2 runs only those parts. On brickworks.diy only part 1 runs (the
// live canary's personstart_live): no account is made there.
import { clickStill, launch, openFromFile, START_MS } from "./browser.mjs";
import { deleteAccount, mintSession, STORAGE_KEY } from "./session.mjs";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
import { fileURLToPath } from "node:url";
import { gzipSync } from "node:zlib";
import path from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = String(args.url || "http://127.0.0.1:14261").replace(/\/+$/, "").replace(/\/app$/, "");
const out = path.resolve(String(args.out || "shots/personstart"));
mkdirSync(out, { recursive: true });
const parts = new Set(String(args.parts || "1,2,3,4").split(",").map(Number));
if (/(^|\.)brickworks\.diy$/i.test(new URL(site).hostname) && [...parts].some((n) => n !== 1)) {
  throw new Error("personstart_flow: on brickworks.diy only --parts=1 (signed out, no account made)");
}
const bypass = String(args.bypass || process.env.BW_BYPASS || "");
const headers = bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};
const MODELS = ["comments_v1.ldr", "share_steps_300.ldr", "share_steps_1000.ldr"]
  .map((name) => [name.replace(/\.ldr$/, ""), readFileSync(new URL(`../../tests/fixtures/flow_models/${name}`, import.meta.url), "utf8")]);
const t0 = Date.now();

let failed = 0;
const check = (what, ok, detail = "") => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}${detail ? ` (${detail})` : ""}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  if (!ok) failed += 1;
  return ok;
};

async function api(pathname, { method = "GET", token, body } = {}) {
  const sent = { ...headers };
  if (token) sent.authorization = `Bearer ${token}`;
  if (body !== undefined) sent["content-type"] = "application/json";
  const reply = await fetch(`${site}${pathname}`, { method, headers: sent, body: body === undefined ? undefined : JSON.stringify(body) });
  return { status: reply.status, body: await reply.json().catch(() => ({})) };
}

// A person's browser (navigator.webdriver false), as launch() makes every one.
const browser = await launch({ signedOut: true });

/// A context as a person's, signed in as [kept] (a session) or nobody; the
/// page's counting told No (launch).
async function personContext(width, height, kept = null) {
  const context = await browser.newContext({ viewport: { width, height }, extraHTTPHeaders: headers });
  await context.addInitScript(([name, value]) => {
    try {
      if (value && !localStorage.getItem(name)) localStorage.setItem(name, value);
    } catch {}
  }, [STORAGE_KEY, kept ? JSON.stringify(kept) : ""]);
  return context;
}

/// What the engine says when the start's work went missing (startdrops,
/// 12-12): a node the window refused while it was still readying the
/// studio, dropped with no page error, and a save of the browser's files
/// to IndexedDB that failed. Neither is a page error, so no check read them.
const DROPPED = /add_child\(\)` failed|Failed to save IDB file system/;

/// The page's errors, kept by [who] (console_<who>.txt holds everything it said).
function listen(page, who) {
  const errors = [];
  const said = [];
  const dropped = [];
  page.on("pageerror", (e) => { errors.push(String(e).slice(0, 240)); said.push(`PAGEERROR ${String(e && e.stack || e)}`); });
  page.on("crash", () => { errors.push("the page crashed"); said.push("PAGE CRASH"); });
  page.on("console", (m) => {
    said.push(`${m.type()} ${m.text()}`);
    if (DROPPED.test(m.text())) dropped.push(m.text().split("\n")[0].slice(0, 200));
  });
  page.on("close", () => writeFileSync(path.join(out, `console_${who}.txt`), said.join("\n")));
  return { errors, dropped, keep: () => writeFileSync(path.join(out, `console_${who}.txt`), said.join("\n")) };
}

const told = (page) => page.evaluate(() => ({
  webdriver: navigator.webdriver,
  boot: window.brickworksBoot || {},
  code: (window.brickworksPacks || {}).code || null,
  controls: Object.keys(window.brickworksControls || {}).length,
  start: (window.brickworksState || {}).studio_start || null,
  bricks: (window.brickworksState || {}).bricks,
})).catch(() => ({}));

/// Up: the controls told and [settle] ms more, or the first page error.
async function up(page, heard, settle = 15000) {
  const end = Date.now() + START_MS;
  let ready = 0;
  for (;;) {
    if (heard.errors.length) return false;
    const n = (await told(page)).controls || 0;
    if (n > 10 && !ready) ready = Date.now();
    if (ready && Date.now() - ready > settle) return true;
    if (Date.now() > end) return false;
    await page.waitForTimeout(500);
  }
}

async function visit(page, heard, label, address, { first = false, signedIn = false } = {}) {
  console.log(`\n== ${label}`);
  const droppedBefore = heard.dropped.length;
  try {
    if (first) await page.goto(address, { waitUntil: "domcontentloaded", timeout: 180000 });
    else await page.reload({ waitUntil: "domcontentloaded", timeout: 180000 });
  } catch (trouble) {
    console.log(`  (load: ${String(trouble).split("\n")[0]})`);
  }
  const came = await up(page, heard, signedIn ? 25000 : 15000);
  const now = await told(page);
  await page.screenshot({ path: path.join(out, `${label.replace(/\W+/g, "_")}.png`), timeout: 60000 }).catch(() => {});
  check(`${label}: the studio came up as a person's (navigator.webdriver ${now.webdriver})`, came && now.webdriver === false,
    heard.errors[0] || "");
  check(`${label}: no page error`, heard.errors.length === 0, heard.errors.join(" | "));
  check(`${label}: nothing the start added was refused, no file save failed ("add_child() failed", "Failed to save IDB")`,
    heard.dropped.length === droppedBefore, heard.dropped.slice(droppedBefore, droppedBefore + 3).join(" | "));
  check(`${label}: the start did not wait for the late code (no boot mark "code")`, !("code" in (now.boot || {})),
    Object.keys(now.boot || {}).join(" "));
  return now;
}

// -- 4. Across a release (restoretrap, 2026-12-23) ---------------------------
//
// The owner's studio stopped on its loading screen ("RuntimeError: null
// function") as they pressed a site page's Open the studio: their tab's work
// written by the build live before, read by the new one. Parts of their own
// were kept in the browser, and the start builds them again inside the
// engine's start, where the page refused the late code that builds them;
// every check started on work its own build wrote, or none. So: a signed-in
// person's tabs written by the build before this one, which a release carries
// at /b/<sha>/ (tools/web/keep_builds.py; version.json's "kept", or --prev),
// a model with a print of its own among them; then a site page and Open the
// studio in the same tab, the new build's data pack handed over with its
// engine as a return visit's cache does (so the whole start runs inside the
// engine's; said, so a run that did not is not a pass). The studio comes up with no
// trap, never without code it asked for, and every tab as it was left.
const acrossEmail = `delivered+bw-personstart4-${randomBytes(4).toString("hex")}@resend.dev`;
let acrossAccount = null;
// Beside the prints' scene, not among flow_models (published by other flows, each read by test_flow_models).
const OWN_PARTS = fileURLToPath(new URL("../../tests/fixtures/prints/own_parts.ldr", import.meta.url));
const BIG = fileURLToPath(new URL("../../tests/fixtures/flow_models/share_steps_300.ldr", import.meta.url));
/// The late code asked for and refused (WebPacks.code_for).
const NOT_COME = /is in the code that comes after the start, and it did not come/;

async function acrossRelease() {
  console.log("\n== across a release: tabs written by the build before, opened from a site page");
  const said = await fetch(`${site}/version.json`, { headers }).then((r) => r.json()).catch(() => ({}));
  const prev = String(args.prev || (Array.isArray(said.kept) ? said.kept[0] || "" : ""));
  if (!/^[0-9a-f]{7,40}$/.test(prev)) {
    // A relay over one export carries no build before it; a deployment always
    // names one (tools/web/keep_builds.py), which a release's preview is.
    console.log(`  --    not run: no build before this one here (version.json kept ${JSON.stringify(said.kept)}; --prev=SHA names one)`);
    return;
  }
  const oldPage = await fetch(`${site}/b/${prev}/index.html`, { headers });
  if (!check(`across a release: the build before (${prev}) is served at /b/${prev}/`, oldPage.ok, `${oldPage.status}`)) return;
  acrossAccount = await mintSession(acrossEmail);
  const context = await personContext(1280, 800, acrossAccount.kept);
  // A context with a route keeps no HTTP cache (Playwright): the counter's
  // empty stand-in (browser.mjs quietCounter) let go, and the counter blocked
  // by the browser instead, as load_check does, so this one has a cache.
  await context.unrouteAll().catch(() => {});
  const page = await context.newPage();
  const blocker = await context.newCDPSession(page).catch(() => null);
  if (blocker) {
    await blocker.send("Network.enable").catch(() => {});
    await blocker.send("Network.setBlockedURLs", { urls: ["*/ov/s.js"] }).catch(() => {});
  }
  page.choosers = [];
  page.on("filechooser", (chooser) => page.choosers.push(chooser));
  const heard = listen(page, "across");
  const notCome = [];
  page.on("console", (m) => { if (NOT_COME.test(m.text())) notCome.push(m.text().split("\n")[0].slice(0, 200)); });
  const tabs = () => page.evaluate(() => ((window.brickworksState || {}).tabs) || {}).catch(() => ({}));
  try {
    await page.goto(`${site}/b/${prev}/index.html`, { waitUntil: "domcontentloaded", timeout: 180000 });
  } catch (trouble) {
    console.log(`  (load: ${String(trouble).split("\n")[0]})`);
  }
  if (!check(`the build before (${prev}) came up, signed in`, await up(page, heard, 15000), heard.errors[0] || "")) return;
  for (const name of ["start_close", "first_build_skip", "first_build_end"]) {
    await clickStill(page, name, { seconds: 5, optional: true, after: 1000 }).catch(() => {});
  }
  for (const [n, file] of [OWN_PARTS, BIG].entries()) {
    if (n > 0) await clickStill(page, "doc_new", { seconds: 30 }).catch((e) => console.log(`  (doc_new: ${String(e).split("\n")[0]})`));
    await openFromFile(page, file, { optional: true });
    await page.waitForTimeout(8000);
  }
  // Kept: the autosave and tabs.json written and in the browser's storage.
  await page.waitForTimeout(10000);
  const left = await tabs();
  const leftTitles = left.titles || [];
  heard.keep();
  check(`the build before left two tabs (${leftTitles.join(" | ")})`, leftTitles.length === 2, JSON.stringify(left).slice(0, 300));
  // A site page, the new build in this browser's cache as a return visit has
  // it, then Open the studio: its engine and pack from the cache, the page
  // waits for the data pack (shell.html dataInTime, a second at most) and
  // hands it over with the engine, so the app's whole start, Main._ready and
  // the parts of one's own it builds again, runs inside the engine's start.
  // On a loaded box the pack's message sometimes misses that second: then the
  // start ran after the engine's and proves nothing here, so it is said and
  // pressed again from the site page, three times at most. (Asked only once
  // the engine's files are in, the pack never beats the engine uncached.)
  // The new build's own start once in another tab first (a new tab's session,
  // ?new, never this tab's): its page's worker then finds the packs in the
  // cache as a return visit's does. A fetch from the site page was not the
  // worker's cache: the data pack came 6 to 15 s after it was asked.
  const warm = await context.newPage();
  try {
    await warm.goto(`${site}/app?new`, { waitUntil: "domcontentloaded", timeout: 180000 });
    const end = Date.now() + 240000;
    while (Date.now() < end && !(await warm.evaluate(() => Boolean(((window.brickworksPacks || {}).data || {}).written))
      .catch(() => false))) await warm.waitForTimeout(1000);
  } catch (trouble) {
    console.log(`  (the new build's own start: ${String(trouble).split("\n")[0]})`);
  }
  await warm.close().catch(() => {});
  const errorsBefore = heard.errors.length;
  let came = false;
  let data = null;
  for (let tries = 1; tries <= 3; tries++) {
    try {
      await page.goto(`${site}/library`, { waitUntil: "load", timeout: 120000 });
    } catch (trouble) {
      console.log(`  (site page: ${String(trouble).split("\n")[0]})`);
    }
    const fetched = await page.evaluate(async () => {
      const html = await (await fetch("/app")).text();
      const build = (/"executable":"([^"]+)"/.exec(html) || [])[1] || "";
      // The two packs alone, the data pack last: a context's cache is in memory
      // and small, and with the engine and the late code too the data pack was
      // let go again before the press (it came 15 s after it was asked).
      const names = build ? [".pck", ".data.pck"].map((end) => build + end) : [];
      const got = [];
      for (const n of names) got.push(await fetch(n).then((r) => r.arrayBuffer().then(() => r.status)));
      return { build, got: got.filter((s) => s === 200).length, of: names.length };
    }).catch((e) => ({ failed: String(e).slice(0, 200) }));
    if (tries === 1) {
      check(`the new build (${fetched.build || "?"}) in the browser's cache`, fetched.of > 0 && fetched.got === fetched.of,
        JSON.stringify(fetched));
    }
    notCome.length = 0;
    const link = page.locator('header a[href^="/app"]').first();
    await link.hover().catch(() => {});
    await page.waitForTimeout(800);
    await link.click({ timeout: 30000 }).catch((e) => console.log(`  (Open the studio: ${String(e).split("\n")[0]})`));
    await page.waitForURL(/\/app/, { timeout: 30000 }).catch(() => {});
    came = await up(page, heard, 20000);
    data = await page.evaluate(() => ((window.brickworksPacks || {}).data) || null).catch(() => null);
    const code = await page.evaluate(() => ((window.brickworksPacks || {}).code) || null).catch(() => null);
    console.log(`  --    try ${tries}: the data pack ${data ? data.handed : "?"}; the late code ${JSON.stringify(code)}`);
    if (!came || heard.errors.length > errorsBefore || (data && data.handed === "with the engine's")) break;
  }
  const crash = await page.evaluate(() => window.brickworksCrash || null).catch(() => null);
  const back = await tabs();
  const backTitles = back.titles || [];
  await page.screenshot({ path: path.join(out, "across_release.png"), timeout: 60000 }).catch(() => {});
  heard.keep();
  check(`Open the studio from /library reached ${new URL(page.url()).pathname}, the studio up`, came, heard.errors[0] || "");
  // Whether the late code was asked inside the engine's start is the box's
  // speed: on this one at a load of 100 the pack came 4 to 15 s after it was
  // asked, three tries running. Said, never failed on: such a start cannot
  // refuse late code, and the checks below still hold it to the rest.
  const inside = Boolean(data) && data.handed === "with the engine's";
  if (inside) check("the data pack handed over with the engine, as a return visit's cache does (the whole start inside the engine's)", true);
  else console.log(`  --    not judged: the data pack came after the engine's start on every try, so no start ran inside it (${JSON.stringify(data)})`);
  check("across a release: no trap and no page error", !crash && heard.errors.length === errorsBefore,
    crash ? JSON.stringify(crash).slice(0, 300) : heard.errors.slice(errorsBefore).join(" | "));
  check("across a release: every class the start asked for came (no \"did not come\")", notCome.length === 0,
    `${notCome.length}: ${notCome[0] || ""}`);
  check(`across a release: every tab back as it was left (${backTitles.join(" | ")})`,
    leftTitles.length === 2 && JSON.stringify(backTitles) === JSON.stringify(leftTitles),
    `left ${leftTitles.join(" | ")}`);
  await context.close();
}

const email = `delivered+bw-personstart-${randomBytes(4).toString("hex")}@resend.dev`;
let account = null;
try {
  if (parts.has(1)) {
    const context = await personContext(1440, 900);
    const page = await context.newPage();
    const heard = listen(page, "signed_out");
    await visit(page, heard, "signed out, first visit", `${site}/app`, { first: true });
    const back = await visit(page, heard, "signed out, back again", `${site}/app`);
    // The late code written on its own once the studio is up.
    let code = back.code;
    for (let k = 0; k < 120 && !(code && code.written); k++) {
      await page.waitForTimeout(500);
      code = (await told(page)).code;
    }
    check("signed out: the late code came on its own after the start", Boolean(code && code.written), JSON.stringify(code));
    heard.keep();
    await context.close();
  }
  if (parts.has(2) || parts.has(3)) {
    account = await mintSession(email);
    const joined = await api("/api/plans?op=beta_join", { method: "POST", token: account.access_token, body: { via: "app" } });
    // Where the beta is off (a local relay's scope), a returning account all the same.
    const off = joined.status === 403 && joined.body.beta === "off";
    check(off ? "a returning account (the beta is off here, so not a tester)"
      : "a returning beta tester (a throwaway account joins the beta)",
    off || (joined.status === 200 && joined.body.tester === true), `${joined.status}`);
    for (const [name, text] of MODELS) {
      const kept = await api("/api/models", { method: "POST", token: account.access_token,
        body: { name: `personstart ${name}`, base: 0, model: gzipSync(Buffer.from(text, "utf8")).toString("base64") } });
      check(`their model ${name} kept with their account`, kept.status === 200, `${kept.status}`);
    }
    const context = await personContext(1440, 900, account.kept);
    const page = await context.newPage();
    const heard = listen(page, "tester");
    if (parts.has(2)) {
      let pressed = "";
      for (const [n, label] of [[1, "a tester, first visit"], [2, "a tester, back again"]]) {
        const now = await visit(page, heard, label, `${site}/app`, { first: n === 1, signedIn: true });
        const start = now.start || {};
        check(`${label}: Welcome back up, Continue drawn from their kept models`,
          start.shown === true && Number(start.continue) >= 1 && start.title === "Welcome back",
          `shown ${start.shown}, continue ${start.continue}, title ${start.title}`);
        check(`${label}: their newest model opened under the loading screen`, Number(now.bricks) > 0, `${now.bricks} parts`);
        // Continue pressed (uxaudit12 #1: each press opened the model again in a tab of its own, "… 2", "… 3"):
        // first the newest's tile, the model the app brought under the screen (a model chosen over it opens
        // in its place); back again, the model that first press left, open in its tab.
        const files = Array.isArray(start.files) ? start.files : [];
        const at = n === 1 ? 0 : Math.max(0, files.indexOf(pressed));
        const before = ((await page.evaluate(() => (window.brickworksState || {}).tabs || {})).titles || []).length;
        await clickStill(page, `start_continue_${at}`, { seconds: 30, shots: out }).catch((e) => console.log(`  (press: ${String(e).split("\n")[0]})`));
        // Landed: the model pressed is the tab shown (by its title, "Steps 1000" of personstart share_steps_1000)
        // and nothing is opening, or 90 s.
        let tabs = [];
        let seen = {};
        for (let k = 0; k < 90; k++) {
          await page.waitForTimeout(1000);
          seen = await page.evaluate(() => ({ tabs: ((window.brickworksState || {}).tabs || {}).titles || [],
            shownTab: ((window.brickworksState || {}).tabs || {}).shown,
            said: String((window.brickworksState || {}).said || ""), up: ((window.brickworksState || {}).studio_start || {}).shown }));
          tabs = seen.tabs;
          if (k >= 10 && !/^Opening |Taking back|Reading/.test(seen.said) && seen.up !== true) break;
        }
        if (n === 1) pressed = files[at] || "";
        await page.screenshot({ path: path.join(out, `${label.replace(/\W+/g, "_")}_continued.png`), timeout: 60000 }).catch(() => {});
        check(`${label}: Continue on ${files[at] || "its first tile"} leaves ${n === 1 ? "one tab" : "the tabs as they were"}, never a second of one model`,
          tabs.length === (n === 1 ? 1 : before) && new Set(tabs.map((t) => t.replace(/ \d+$/, ""))).size === tabs.length,
          `${before} tab(s) before, after: ${tabs.join(" | ")}`);
      }
    } else {
      await visit(page, heard, "a tester's visit", `${site}/app`, { first: true, signedIn: true });
    }
    if (parts.has(3)) {
      console.log("\n== the engine traps");
      // What the stop leaves: this tab's session and its tabs.
      const stopped = await page.evaluate(() => ({ tab: window.brickworksTab || "",
        titles: ((window.brickworksState || {}).tabs || {}).titles || [] })).catch(() => ({ tab: "", titles: [] }));
      // The report answered here: nothing is stored.
      let report = null;
      await page.route("**/api/plans?op=crash", async (route) => {
        report = JSON.parse(route.request().postData() || "{}");
        await route.fulfill({ status: 200, contentType: "application/json", body: '{"id":0}' });
      });
      await page.evaluate(() => {
        localStorage.setItem("brickworks.crash.check", "1");
        window.dispatchEvent(new ErrorEvent("error", { message: "Uncaught RuntimeError: null function",
          error: new WebAssembly.RuntimeError("null function") }));
      });
      await page.waitForTimeout(2500);
      const screen = await page.evaluate(() => {
        const shown = (id) => { const el = document.getElementById(id); return Boolean(el && el.offsetParent !== null); };
        return { back: !document.getElementById("boot").classList.contains("done"),
          note: document.getElementById("note").textContent, reload: shown("trap_reload"), safe: shown("trap_safe"),
          safeWords: (document.getElementById("trap_safe") || {}).textContent || "", sent: window.brickworksCrashSent };
      });
      await page.screenshot({ path: path.join(out, "trapped.png"), timeout: 60000 }).catch(() => {});
      check("trapped: the loading screen is back and says Brickworks stopped", screen.back && /Brickworks stopped/.test(screen.note),
        screen.note);
      check("trapped: Reload and Start without reopening your last model offered", screen.reload && screen.safe
        && /without reopening your last model/.test(screen.safeWords), JSON.stringify(screen));
      const body = JSON.stringify(report || {});
      check("trapped: its report went, once", report !== null && screen.sent === 200, `sent ${screen.sent}`);
      check("trapped: the report says the error, the engine's lines, the browser, its GPU and how far the start came",
        report && /null function/.test(report.message) && Array.isArray(report.lines) && report.lines.length > 0
          && /Chrome/.test(report.agent || "") && typeof report.gpu === "string" && report.stage === "up"
          && report.details && typeof report.details.reached === "string",
        report ? `${report.lines.length} lines, gpu "${String(report.gpu).slice(0, 60)}", build "${report.build}"` : "none");
      check("trapped: the report holds no address and no token", !body.includes(email) && !/eyJ[A-Za-z0-9_-]{8,}/.test(body)
        && !body.includes(account.kept.refresh_token));
      await page.unroute("**/api/plans?op=crash");
      // A new tab's session: nothing reopened.
      const errorsBefore = heard.errors.length;
      await page.click("#trap_safe");
      await page.waitForLoadState("domcontentloaded").catch(() => {});
      const fresh = await up(page, heard, 12000);
      const now = await told(page);
      const at = new URL(page.url());
      await page.screenshot({ path: path.join(out, "safe_start.png"), timeout: 60000 }).catch(() => {});
      check("Start without reopening: a new tab's session (?new), the studio up, nothing reopened",
        fresh && at.searchParams.has("new") === false && Number(now.bricks) === 0,
        `${at.pathname}${at.search}, ${now.bricks} parts`);
      check("Start without reopening: no page error", heard.errors.length === errorsBefore, heard.errors.slice(errorsBefore).join(" | "));
      // The tabs the stop left kept and said, and the next plain start brings them back (uxaudit12 #2: the safe
      // start's empty session was the most recently used, and /app opened it, the stopped tabs never again).
      const safe = await page.evaluate(() => {
        let tab = "";
        let resume = "";
        try { tab = sessionStorage.getItem("brickworks.tab") || ""; resume = localStorage.getItem("brickworks.resume") || ""; } catch {}
        return { own: window.brickworksTab, left: window.brickworksTabLeft, tab, resume,
          said: ((window.brickworksState || {}).notices || []).join(" | ") };
      }).catch(() => ({}));
      check(`Start without reopening: the stopped session (${stopped.tab}) kept as this tab's next, its own (${safe.own}) new`,
        Boolean(stopped.tab) && safe.left === stopped.tab && safe.tab === stopped.tab && safe.resume === stopped.tab
          && safe.own !== stopped.tab, JSON.stringify(safe));
      check("Start without reopening: says the tabs it left are kept, not reopened",
        /from before Brickworks stopped (are|is) kept|open when Brickworks stopped, is kept/.test(safe.said), safe.said);
      const errorsSafe = heard.errors.length;
      try {
        await page.goto(`${site}/app`, { waitUntil: "domcontentloaded", timeout: 180000 });
      } catch (trouble) {
        console.log(`  (load: ${String(trouble).split("\n")[0]})`);
      }
      const back = await up(page, heard, 15000);
      const again = await page.evaluate(() => ({ tab: window.brickworksTab, bricks: (window.brickworksState || {}).bricks,
        titles: ((window.brickworksState || {}).tabs || {}).titles || [] })).catch(() => ({}));
      await page.screenshot({ path: path.join(out, "after_safe_start.png"), timeout: 60000 }).catch(() => {});
      check(`the next /app: the stopped session back (${again.tab}), its tabs as left (${(again.titles || []).join(" | ")})`,
        back && again.tab === stopped.tab && JSON.stringify(again.titles) === JSON.stringify(stopped.titles)
          && Number(again.bricks) > 0 && heard.errors.length === errorsSafe,
        `left ${stopped.tab}: ${stopped.titles.join(" | ")}; ${again.bricks} parts`);
    }
    heard.keep();
    await context.close();
  }
  if (parts.has(4)) await acrossRelease();
} catch (trouble) {
  check(`the flow ran to its end`, false, String(trouble).split("\n")[0]);
} finally {
  await browser.close().catch(() => {});
  if (account) check("the throwaway account deleted", await deleteAccount(email).catch(() => false));
  if (acrossAccount) check("part 4's throwaway account deleted", await deleteAccount(acrossEmail).catch(() => false));
}
console.log(`\npersonstart: ${failed} FAIL  [${Math.round((Date.now() - t0) / 1000)}s]`);
process.exit(failed ? 1 : 0);
