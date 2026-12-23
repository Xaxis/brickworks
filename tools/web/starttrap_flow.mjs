// The stop screen when the engine traps, at its start and after (trapgap, 2026-12-23).
//
// The owner, on Brave: the loader reached step 39 and said "RuntimeError: null
// function", and nothing more. The trap was in the engine's main(), inside
// startGame's promise, whose rejection the page handled by writing the error's
// words: no stop screen, no Start without reopening, no report. And Brave sends
// GPC, where the page sent no report at all. Now a wasm trap at the start goes
// to the same stop screen as one after it; where counting is told no the screen
// offers Send this report; and either way it shows Details, the whole report,
// to read, select and copy.
//
// The trap is a real one made by the page's check hook (src/boot/shell.html
// trapForCheck: window.brickworksTrapTest, set here before the page runs, a
// "null function" from a one-function wasm module), thrown where the engine's
// would be: "start" as the engine's main() returns, "up" once the studio is up.
// The crash report is answered here (page.route), never stored: the count of
// POSTs is what reached the "server".
//
//   1. start, GPC, English (1280 x 800): "Brickworks stopped while starting",
//      Reload, Start without reopening, "This browser asks us not to count
//      anything", Send this report; Details open with the error, a wasm frame,
//      the engine's last lines, the build, the browser and the GPU, selectable;
//      Copy details puts the same words on the clipboard; nothing sent in 4 s;
//      Send this report pressed: exactly one report, plain (no token, no email),
//      marked a check's, the same as the page's brickworksCrash, and "sent".
//   2. start, GPC, German (390 x 844): the same screen in German.
//   3. start, counting allowed: sent once on its own, no Send this report.
//   4. up, counting allowed: "Brickworks stopped", sent once, Details.
//   5. the engine's wasm refused: its own words, no stop screen, nothing sent.
//   6. a start that fails with no trap and no file (the hook's "plain", a
//      TypeError): its own words, no stop screen, nothing sent.
//
// A file of the start that does not come (loadsilent, 2026-12-23). Case 5 sat
// at "Fetching parts…" for 174 s with no other word: Godot's loader never
// told the page (tools/web/engine_js_fix.py settle). Now each says what did
// not come, why, and Reload, within seconds; never the stop screen, no report;
// counted as a stage of its own (studio_failed_*) where counting is allowed,
// and nothing at all fetched or sent where it is told no.
//   7. the wasm answers 404, threads, English (1280 x 800), counted: the words,
//      Reload, its stage in the tally's beacon.
//   8. the wasm fails on the network, no threads (the page not isolated), in
//      German (390 x 844), GPC: the words, Reload, nothing fetched or sent.
//   9. the pack comes cut short each time (this flow's proxy), threads.
//  10. the wasm stalls a quarter in for 25 s, then comes: "This is taking
//      longer than it should" with Reload, never a failure, taken back once
//      bytes come, and the start goes on.
//  11. the parts catalogue answers 404, no threads, in Spanish: its words.
//
// Cases 8 to 11 go through this flow's own proxy (--proxy-port, the next port
// up by default), which cuts a file short or holds it (a route cannot) and,
// for no threads, takes the page's isolation off. Served as deployed, the
// engine without threads beside (tools/web/place_build.py; else the page has
// none to choose and 8 and 11 run with threads, and say so):
//   tools/web/serve.py STATIC 17831 --parts assets/generated/parts --delay 0 --site web --app /b/SHA/index.html
//   node tools/web/starttrap_flow.mjs --url=http://127.0.0.1:17831 --page=/app --out=DIR [--cases=1,2]
import { launch, START_MS } from "./browser.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
import http from "node:http";
import path from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = String(args.url || "http://127.0.0.1:17831").replace(/\/+$/, "").replace(/\/(app|index\.html)$/, "");
const page0 = args.page ? String(args.page) : /\/\/(127\.0\.0\.1|localhost)[:/]/.test(site) ? "/index.html" : "/app";
const out = path.resolve(String(args.out || "shots/starttrap"));
mkdirSync(out, { recursive: true });
const cases = new Set(String(args.cases || "1,2,3,4,5,6,7,8,9,10,11").split(",").map(Number));
if (/(^|\.)brickworks\.diy$/i.test(new URL(site).hostname)) throw new Error("starttrap_flow: never on brickworks.diy");
const t0 = Date.now();

let failed = 0;
const check = (what, ok, detail = "") => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}${detail ? ` (${detail})` : ""}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  if (!ok) failed += 1;
  return ok;
};

// counted: the page's counting not told No by launch(), so GPC alone (or nothing) decides.
const browser = await launch({ signedOut: true, counted: true });
const SECRET = "eyJhbGciOiJIUzI1NiJ9.trapgapsecretpayload.signature";
const EMAIL = "trapgap-person@example.com";

// The proxy for cases 8 to 11: every request passed to the site as it came (no
// compression asked, so a body's bytes are the file's), except [fault.file],
// which is cut short ("cut": its length said whole, half of it sent, the
// connection dropped) or held a quarter in until [fault.release] ("stall");
// and with [fault.threads] false the page's isolation headers taken off, so it
// starts the engine without threads (src/boot/shell.html brickworksEngine).
const fault = { file: "", kind: "", release: null, threads: true, served: 0 };
const upstream = new URL(site);
const proxyPort = Number(args["proxy-port"] || Number(upstream.port) + 1);
const proxied = `http://127.0.0.1:${proxyPort}`;
const proxy = http.createServer((req, res) => {
  const headers = { ...req.headers, host: upstream.host };
  delete headers["accept-encoding"];
  const up = http.request({ host: upstream.hostname, port: upstream.port, path: req.url, method: req.method, headers }, (answer) => {
    const said = { ...answer.headers };
    if (!fault.threads) {
      delete said["cross-origin-opener-policy"];
      delete said["cross-origin-embedder-policy"];
    }
    const name = req.url.split("?")[0].split("/").pop();
    if (fault.file && name === fault.file && answer.statusCode === 200) {
      const parts = [];
      answer.on("data", (part) => parts.push(part));
      answer.on("end", async () => {
        const body = Buffer.concat(parts);
        said["content-length"] = String(body.length);
        delete said["transfer-encoding"];
        delete said["content-encoding"];
        fault.served += 1;
        res.writeHead(200, said);
        if (fault.kind === "cut") {
          res.write(body.subarray(0, body.length >> 1), () => setTimeout(() => res.socket?.destroy(), 100));
        } else {
          res.write(body.subarray(0, body.length >> 2));
          await fault.release;
          res.end(body.subarray(body.length >> 2));
        }
      });
      return;
    }
    res.writeHead(answer.statusCode || 502, said);
    answer.pipe(res);
  });
  up.on("error", () => res.destroy());
  req.pipe(up);
});
await new Promise((resolve) => proxy.listen(proxyPort, "127.0.0.1", resolve));

/// A page whose engine will trap [when], GPC on or off, the reports it sends kept in [reports], the
/// counter's beacons in [beacons]; at [origin] (the site, or the proxy).
async function trapPage({ when, gpc, width, height, origin = site }) {
  // A clock where counting needs no yes first (web/counting.js asksFirst), so "counted" is the browser's say.
  const context = await browser.newContext({ viewport: { width, height }, timezoneId: "America/New_York" });
  await context.grantPermissions(["clipboard-read", "clipboard-write"], { origin });
  await context.addInitScript(([trap, privacy, secret, email]) => {
    if (trap) window.brickworksTrapTest = trap;
    if (privacy) {
      try { Object.defineProperty(Navigator.prototype, "globalPrivacyControl", { get: () => true, configurable: true }); } catch {}
    }
    // What a person's browser holds that a report must never carry.
    try {
      if (!localStorage.getItem("brickworks.session")) {
        localStorage.setItem("brickworks.session", JSON.stringify({ access_token: secret, refresh_token: "r" + secret,
          user: { email } }));
      }
    } catch {}
  }, [when, gpc, SECRET, EMAIL]);
  const reports = [];
  await context.route("**/api/plans?op=crash", async (route) => {
    reports.push(route.request().postData() || "");
    await route.fulfill({ status: 200, contentType: "application/json", body: '{"id":0}' });
  });
  const beacons = [];
  const asked = [];
  await context.route("**/api/plans?op=tally", async (route) => {
    beacons.push(route.request().postData() || "");
    await route.fulfill({ status: 200, contentType: "application/json", body: '{"ok":true}' });
  });
  const page = await context.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
  page.on("request", (request) => { if (/\/tally\.js(\?|$)/.test(request.url())) asked.push(request.url()); });
  return { context, page, reports, errors, beacons, asked };
}

/// The page's own record of a start that failed as a file did not come, and of a stall.
const loadState = (page) => page.evaluate(() => {
  const shown = (id) => { const el = document.getElementById(id); return Boolean(el && el.offsetParent !== null && !el.hidden); };
  const boot = document.getElementById("boot");
  return {
    note: document.getElementById("note").textContent,
    bad: document.getElementById("note").classList.contains("bad"),
    reload: shown("load_reload"), reloadWords: (document.getElementById("load_reload") || {}).textContent || "",
    trapReload: shown("trap_reload"), report: shown("trap_report"), stopped: boot.classList.contains("stopped"),
    slow: shown("slow_line"), slowWords: (document.getElementById("slow_line") || {}).textContent || "",
    slowReload: shown("slow_reload"),
    failed: window.brickworksLoadFailed ? { ...window.brickworksLoadFailed } : null,
    stall: window.brickworksStall ? { ...window.brickworksStall } : null,
    threads: window.brickworksEngine ? window.brickworksEngine.threads : null,
    other: Boolean(window.brickworksEngine && window.brickworksEngine.at && /\/e\//.test(window.brickworksEngine.at)),
    marks: Object.keys(window.brickworksBoot || {}),
    up: boot.classList.contains("done"),
    sent: String(window.brickworksCrashSent),
  };
});

/// The rows of [beacons] (the counter's posts) for kind "load".
function loadRows(beacons) {
  const rows = [];
  for (const body of beacons) {
    try { rows.push(...(JSON.parse(body).e || []).filter((row) => row[1] === "load")); } catch {}
  }
  return rows;
}

/// One case of a file that does not come: the page at [origin], [setup] routing or faulting it, then the
/// failure's words awaited [most] ms and checked against [words]; [counted]: its stage in a beacon.
async function noFile({ label, origin = site, gpc, width = 1280, height = 800, lang = "", setup, words, name, counted, shot,
  most = 90000, threads = true }) {
  const { context, page, reports, errors, beacons, asked } = await trapPage({ when: "", gpc, width, height, origin });
  if (setup) await setup(context);
  const t = Date.now();
  await page.goto(`${origin}${page0}${lang ? `?lang=${lang}` : ""}`, { waitUntil: "domcontentloaded", timeout: 180000 });
  let now = null;
  for (const end = Date.now() + most; Date.now() < end;) {
    now = await loadState(page).catch(() => null);
    if (now && now.bad) break;
    await page.waitForTimeout(250);
  }
  const took = Math.round((Date.now() - t) / 100) / 10;
  await page.waitForTimeout(1500);
  now = await loadState(page);
  await page.screenshot({ path: path.join(out, shot) });
  check(`${label}: its own words, within seconds`, now.bad && words.test(now.note), `${now.note} [${took} s]`);
  check(`${label}: Reload, and not the stop screen`, now.reload && now.reloadWords.length > 0 && !now.trapReload && !now.report
    && !now.stopped, `reload ${now.reload} "${now.reloadWords}", trap ${now.trapReload}, stopped ${now.stopped}`);
  check(`${label}: the engine ${threads ? "with" : "without"} threads`, now.threads === threads, `threads ${now.threads}`);
  check(`${label}: the page's record names its stage`, now.failed && now.failed.name === name, JSON.stringify(now.failed));
  if (counted) {
    let rows = [];
    for (const end = Date.now() + 30000; Date.now() < end;) {
      rows = loadRows(beacons);
      if (rows.some((row) => row[2] === name)) break;
      await page.waitForTimeout(1000);
    }
    const row = rows.find((one) => one[2] === name) || null;
    check(`${label}: counted as its own stage, failed, with when`, Boolean(row) && row[0] === "studio" && row[5] === false
      && Number.isFinite(row[4]) && !loadRows(beacons).some((one) => one[2] === "studio_ui"),
      JSON.stringify(row) + ` of ${beacons.length} beacons`);
    check(`${label}: no report sent`, reports.length === 0, `${reports.length}`);
  } else {
    await page.waitForTimeout(18000);
    check(`${label}: nothing fetched or sent (told no)`, reports.length === 0 && beacons.length === 0 && asked.length === 0
      && now.failed && now.failed.counted === false, `${reports.length} reports, ${beacons.length} beacons, ${asked.length} tally.js`);
  }
  check(`${label}: no page error`, errors.length === 0, errors.join(" | "));
  await context.close();
  return now;
}

const screen = (page) => page.evaluate(() => {
  const shown = (id) => { const el = document.getElementById(id); return Boolean(el && el.offsetParent !== null); };
  const text = document.getElementById("trap_text");
  const details = document.getElementById("trap_details");
  return {
    back: !document.getElementById("boot").classList.contains("done"),
    note: document.getElementById("note").textContent,
    bad: document.getElementById("note").classList.contains("bad"),
    reload: shown("trap_reload"), safe: shown("trap_safe"), send: shown("trap_send"),
    sendWords: (document.getElementById("trap_send") || {}).textContent || "",
    told: (document.getElementById("trap_told") || {}).textContent || "",
    report: shown("trap_report"),
    open: Boolean(details && details.open),
    summary: details ? details.querySelector("summary").textContent : "",
    text: text ? text.textContent : "",
    selectable: text ? getComputedStyle(text).userSelect : "",
    copyWords: (document.getElementById("trap_copy") || {}).textContent || "",
    sent: String(window.brickworksCrashSent),
    crash: window.brickworksCrash ? JSON.stringify(window.brickworksCrash) : "",
  };
});

async function waitFor(page, test, ms) {
  const end = Date.now() + ms;
  for (;;) {
    const now = await screen(page).catch(() => null);
    if (now && test(now)) return now;
    if (Date.now() > end) return now || {};
    await page.waitForTimeout(500);
  }
}

/// The Details hold what we need from a screenshot alone.
function detailsWhole(label, now) {
  const text = now.text;
  check(`${label}: Details open, with the error, a wasm frame, the engine's lines, the build, the browser, the GPU`,
    now.open && /null function/.test(text) && /wasm-function\[\d+\]:0x[0-9a-f]+/.test(text)
      && /the engine's last lines:/.test(text) && /^build /m.test(text) && /^browser .*Chrome/m.test(text) && /^GPU /m.test(text),
    text.split("\n").slice(0, 8).join(" / ").slice(0, 400));
  check(`${label}: the Details can be selected`, now.selectable === "text", now.selectable);
  check(`${label}: no token or email in the Details`, !text.includes(SECRET) && !text.includes(EMAIL)
    && !/eyJ[A-Za-z0-9_-]{8,}/.test(text));
}

function reportPlain(label, body, now) {
  let report = {};
  try { report = JSON.parse(body); } catch {}
  check(`${label}: the report is plain (no token, no email) and a check's`, !body.includes(SECRET) && !body.includes(EMAIL)
    && !/eyJ[A-Za-z0-9_-]{8,}/.test(body) && report.test === true, `test ${report.test}`);
  check(`${label}: the report is what the Details show (the page's brickworksCrash)`, body === now.crash
    && /null function/.test(report.message) && /wasm-function\[0\]/.test(report.stack || ""),
    `${(report.message || "").slice(0, 80)}; ${(report.lines || []).length} lines`);
}

try {
  if (cases.has(1)) {
    console.log("\n== 1. start, GPC, English (1280 x 800)");
    const { context, page, reports, errors } = await trapPage({ when: "start", gpc: true, width: 1280, height: 800 });
    await page.goto(`${site}${page0}`, { waitUntil: "domcontentloaded", timeout: 180000 });
    let now = await waitFor(page, (s) => s.report, START_MS);
    await page.waitForTimeout(4000);
    now = await screen(page);
    await page.screenshot({ path: path.join(out, "1_start_gpc_en.png") });
    check("1: the stop screen at the start: Brickworks stopped while starting, Reload and Start without reopening",
      now.back && now.bad && /^Brickworks stopped while starting/.test(now.note) && now.reload && now.safe, now.note);
    check("1: told no (GPC): it says nothing was sent and offers Send this report",
      now.send && now.sendWords === "Send this report" && /^This browser asks us not to count anything, so nothing was sent/.test(now.told),
      now.told);
    check("1: nothing sent before the press (4 s)", reports.length === 0, `${reports.length} sent, ${now.sent}`);
    detailsWhole("1", now);
    await page.click("#trap_copy");
    await page.waitForTimeout(500);
    const clip = await page.evaluate(() => navigator.clipboard.readText()).catch((e) => `(${e})`);
    const copied = await screen(page);
    check("1: Copy details puts the Details on the clipboard", clip === copied.text && copied.copyWords === "Copied",
      `${clip.length} chars, button "${copied.copyWords}"`);
    await page.click("#trap_send");
    now = await waitFor(page, (s) => /^This report was sent/.test(s.told) || /could not/.test(s.told), 15000);
    await page.waitForTimeout(2000);
    now = await screen(page);
    await page.screenshot({ path: path.join(out, "1_start_gpc_en_sent.png") });
    check("1: Send this report pressed: one report sent, and the screen says so", reports.length === 1 && now.sent === "200"
      && !now.send && /^This report was sent to Brickworks/.test(now.told), `${reports.length} sent, ${now.sent}: ${now.told}`);
    if (reports.length) reportPlain("1", reports[0], now);
    check("1: no page error but the trap itself", errors.every((e) => /null function/.test(e)), errors.join(" | "));
    writeFileSync(path.join(out, "1_report.json"), reports[0] || "");
    writeFileSync(path.join(out, "1_details.txt"), now.text);
    await context.close();
  }
  if (cases.has(2)) {
    console.log("\n== 2. start, GPC, German (390 x 844)");
    const { context, page, reports } = await trapPage({ when: "start", gpc: true, width: 390, height: 844 });
    await page.goto(`${site}${page0}?lang=de`, { waitUntil: "domcontentloaded", timeout: 180000 });
    let now = await waitFor(page, (s) => s.report, START_MS);
    await page.waitForTimeout(3000);
    now = await screen(page);
    await page.screenshot({ path: path.join(out, "2_start_gpc_de_390.png") });
    await page.screenshot({ path: path.join(out, "2_start_gpc_de_390_full.png"), fullPage: true });
    check("2: in German: Brickworks wurde beim Starten angehalten, Neu laden, Starten ohne",
      /^Brickworks wurde beim Starten angehalten/.test(now.note) && now.reload && now.safe, now.note);
    check("2: in German: Diesen Bericht senden, Details, Details kopieren", now.sendWords === "Diesen Bericht senden"
      && now.summary === "Details" && now.copyWords === "Details kopieren"
      && /^Dieser Browser bittet uns, nichts zu zählen/.test(now.told), `${now.sendWords} | ${now.copyWords} | ${now.told}`);
    detailsWhole("2", now);
    check("2: nothing sent", reports.length === 0, `${reports.length}`);
    await context.close();
  }
  if (cases.has(3)) {
    console.log("\n== 3. start, counting allowed");
    const { context, page, reports } = await trapPage({ when: "start", gpc: false, width: 1280, height: 800 });
    await page.goto(`${site}${page0}`, { waitUntil: "domcontentloaded", timeout: 180000 });
    let now = await waitFor(page, (s) => s.report && /^This report was sent/.test(s.told), START_MS);
    await page.waitForTimeout(3000);
    now = await screen(page);
    await page.screenshot({ path: path.join(out, "3_start_sent.png") });
    check("3: sent once on its own, no Send this report, the screen says it went",
      reports.length === 1 && !now.send && /^This report was sent to Brickworks/.test(now.told), `${reports.length}: ${now.told}`);
    if (reports.length) reportPlain("3", reports[0], now);
    detailsWhole("3", now);
    await context.close();
  }
  if (cases.has(4)) {
    console.log("\n== 4. up, counting allowed");
    const { context, page, reports } = await trapPage({ when: "up", gpc: false, width: 1280, height: 800 });
    await page.goto(`${site}${page0}`, { waitUntil: "domcontentloaded", timeout: 180000 });
    let now = await waitFor(page, (s) => s.report, START_MS);
    await page.waitForTimeout(4000);
    now = await screen(page);
    await page.screenshot({ path: path.join(out, "4_up_sent.png") });
    check("4: after the start: Brickworks stopped, Reload, sent once on its own",
      /^Brickworks stopped\. Reload/.test(now.note) && now.reload && reports.length === 1 && !now.send
        && /^This report was sent/.test(now.told), `${now.note} | ${reports.length} | ${now.told}`);
    check("4: its stage is up and the engine's lines are in it", /· up/.test(now.text)
      && !/the engine's last lines:\n\(none\)/.test(now.text), now.text.split("\n")[2] || "");
    detailsWhole("4", now);
    writeFileSync(path.join(out, "4_details.txt"), now.text);
    await context.close();
  }
  if (cases.has(5)) {
    console.log("\n== 5. the engine's wasm refused");
    const { context, page, reports } = await trapPage({ when: "", gpc: false, width: 1280, height: 800 });
    await context.route("**/index.wasm", (route) => route.abort("connectionrefused"));
    const t = Date.now();
    await page.goto(`${site}${page0}`, { waitUntil: "domcontentloaded", timeout: 180000 });
    const now = await waitFor(page, (s) => s.bad, 60000);
    const took = Math.round((Date.now() - t) / 100) / 10;
    await page.waitForTimeout(3000);
    const after = await screen(page);
    await page.screenshot({ path: path.join(out, "5_wasm_refused.png") });
    check("5: the engine's wasm refused: its own words, no stop screen, nothing sent",
      after.bad && /^The studio's engine did not come\. The connection failed or cut it short\. Reload to try again\.$/.test(after.note)
        && !after.report && !after.reload && reports.length === 0 && took < 30, `${now.note || after.note} [${took} s]`);
    await context.close();
  }
  if (cases.has(6)) {
    console.log("\n== 6. another start failure keeps its own words");
    const { context, page, reports } = await trapPage({ when: "plain", gpc: false, width: 1280, height: 800 });
    await page.goto(`${site}${page0}`, { waitUntil: "domcontentloaded", timeout: 180000 });
    const now = await waitFor(page, (s) => s.bad, START_MS);
    await page.waitForTimeout(3000);
    const after = await screen(page);
    const state = await loadState(page);
    await page.screenshot({ path: path.join(out, "6_other_failure.png") });
    check("6: a start that fails with no trap and no file: its own words, no stop screen, nothing sent",
      after.bad && /^TypeError: a start that failed with no trap/.test(after.note) && !after.report && !after.reload
        && !state.reload && !state.failed && reports.length === 0, `${now.note || after.note}`);
    await context.close();
  }
  if (cases.has(7)) {
    console.log("\n== 7. the wasm answers 404, threads, English, counted");
    await noFile({ label: "7", gpc: false, shot: "7_wasm_404_en.png", counted: true, name: "studio_failed_engine_threads",
      words: /^The studio's engine did not come\. The site did not have it \(404\)\. Reload to try again\.$/,
      setup: (context) => context.route("**/index.wasm", (route) => route.fulfill({ status: 404, body: "not here" })) });
  }
  if (cases.has(8)) {
    console.log("\n== 8. the wasm fails on the network, no threads, German, GPC");
    fault.threads = false;
    await noFile({ label: "8", origin: proxied, gpc: true, width: 390, height: 844, lang: "de", shot: "8_wasm_network_de_390.png",
      threads: false, name: "studio_failed_engine_nothreads",
      words: /^Die Engine des Studios ist nicht angekommen\. Die Verbindung ist fehlgeschlagen oder wurde unterbrochen\. Lade neu, um es noch einmal zu versuchen\.$/,
      setup: (context) => context.route("**/index.wasm", (route) => route.abort("failed")) });
    fault.threads = true;
  }
  if (cases.has(9)) {
    console.log("\n== 9. the pack comes cut short, threads");
    Object.assign(fault, { file: "index.pck", kind: "cut", served: 0 });
    await noFile({ label: "9", origin: proxied, gpc: false, shot: "9_pack_cut_en.png", counted: true, name: "studio_failed_files_threads",
      words: /^The studio's own files did not come\. The connection failed or cut it short\. Reload to try again\.$/ });
    check("9: the proxy cut it short each time the loader asked (4)", fault.served >= 4, `${fault.served}`);
    Object.assign(fault, { file: "", kind: "" });
  }
  if (cases.has(10)) {
    console.log("\n== 10. the wasm stalls a quarter in, then comes");
    let release = () => {};
    Object.assign(fault, { file: "index.wasm", kind: "stall", served: 0, release: new Promise((resolve) => { release = resolve; }) });
    const { context, page, reports, errors } = await trapPage({ when: "", gpc: false, width: 1280, height: 800, origin: proxied });
    await page.goto(`${proxied}${page0}`, { waitUntil: "domcontentloaded", timeout: 180000 });
    let now = null;
    const t = Date.now();
    for (const end = Date.now() + 45000; Date.now() < end;) {
      now = await loadState(page).catch(() => null);
      if (now && (now.slow || now.bad)) break;
      await page.waitForTimeout(500);
    }
    const saidAt = Math.round((Date.now() - t) / 1000);
    await page.waitForTimeout(3000);
    now = await loadState(page);
    await page.screenshot({ path: path.join(out, "10_stalled_en.png") });
    check("10: stalled: This is taking longer than it should, with Reload, still waiting",
      now.slow && /^This is taking longer than it should: nothing has come for \d+ s\. Still waiting\.$/.test(now.slowWords)
        && now.slowReload && !now.bad && !now.failed && !now.stopped, `${now.slowWords} [${saidAt} s] bad ${now.bad}`);
    check("10: said after the stall time (15 s), not before", saidAt >= 14 && now.stall && now.stall.ms === 15000,
      `${saidAt} s, ${JSON.stringify(now.stall)}`);
    release();
    let after = null;
    for (const end = Date.now() + 30000; Date.now() < end;) {
      after = await loadState(page).catch(() => null);
      if (after && !after.slow) break;
      await page.waitForTimeout(500);
    }
    check("10: the bytes came: the words taken back, Reload gone", after && !after.slow && !after.slowReload && !after.bad,
      `${after && after.slowWords} slow ${after && after.slow}`);
    for (const end = Date.now() + START_MS; Date.now() < end;) {
      after = await loadState(page).catch(() => null);
      if (after && (after.bad || after.marks.includes("compiled"))) break;
      await page.waitForTimeout(1000);
    }
    await page.screenshot({ path: path.join(out, "10_after.png") });
    check("10: and the start went on (the scripts compiled), never failed", after && !after.bad && after.marks.includes("compiled")
      && !after.failed && reports.length === 0, `${after && after.note}; marks ${after && after.marks.join(",")}`);
    check("10: no page error", errors.length === 0, errors.join(" | "));
    Object.assign(fault, { file: "", kind: "", release: null });
    await context.close();
  }
  if (cases.has(11)) {
    console.log("\n== 11. the parts catalogue answers 404, no threads, Spanish");
    fault.threads = false;
    await noFile({ label: "11", origin: proxied, gpc: false, lang: "es", shot: "11_data_404_es.png", counted: true,
      threads: false, name: "studio_failed_data_nothreads", most: START_MS,
      words: /^El catálogo de piezas no llegó\. El sitio no tenía el archivo \(404\)\. Vuelve a cargar para intentarlo de nuevo\.$/,
      setup: (context) => context.route("**/index.data.pck", (route) => route.fulfill({ status: 404, body: "not here" })) });
    fault.threads = true;
  }
} catch (trouble) {
  check("the flow ran to its end", false, String(trouble).split("\n")[0]);
} finally {
  await browser.close().catch(() => {});
  proxy.close();
  proxy.closeAllConnections?.();
}
console.log(`\nstarttrap: ${failed} FAIL  [${Math.round((Date.now() - t0) / 1000)}s]`);
process.exit(failed ? 1 : 0);
