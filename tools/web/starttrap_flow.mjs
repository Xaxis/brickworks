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
//   5. a start that fails with no trap (the hook's "plain", a TypeError): its
//      own words, no stop screen, nothing sent.
//
//   tools/web/serve.py build/web 17831 --parts assets/generated/parts --delay 0
//   node tools/web/starttrap_flow.mjs --url=http://127.0.0.1:17831 --out=DIR [--cases=1,2]
import { launch, START_MS } from "./browser.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
import path from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = String(args.url || "http://127.0.0.1:17831").replace(/\/+$/, "").replace(/\/(app|index\.html)$/, "");
const page0 = /\/\/(127\.0\.0\.1|localhost)[:/]/.test(site) ? "/index.html" : "/app";
const out = path.resolve(String(args.out || "shots/starttrap"));
mkdirSync(out, { recursive: true });
const cases = new Set(String(args.cases || "1,2,3,4,5").split(",").map(Number));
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

/// A page whose engine will trap [when], GPC on or off, the reports it sends kept in [reports].
async function trapPage({ when, gpc, width, height }) {
  const context = await browser.newContext({ viewport: { width, height } });
  await context.grantPermissions(["clipboard-read", "clipboard-write"], { origin: site });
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
  const page = await context.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
  return { context, page, reports, errors };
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
    console.log("\n== 5. another start failure keeps its own words");
    const { context, page, reports } = await trapPage({ when: "plain", gpc: false, width: 1280, height: 800 });
    await page.goto(`${site}${page0}`, { waitUntil: "domcontentloaded", timeout: 180000 });
    const now = await waitFor(page, (s) => s.bad, START_MS);
    await page.waitForTimeout(3000);
    const after = await screen(page);
    await page.screenshot({ path: path.join(out, "5_other_failure.png") });
    check("5: a start that fails with no trap: its own words, no stop screen, nothing sent",
      after.bad && /^TypeError: a start that failed with no trap/.test(after.note) && !after.report && !after.reload
        && reports.length === 0, `${now.note || after.note}`);
    await context.close();
  }
} catch (trouble) {
  check("the flow ran to its end", false, String(trouble).split("\n")[0]);
} finally {
  await browser.close().catch(() => {});
}
console.log(`\nstarttrap: ${failed} FAIL  [${Math.round((Date.now() - t0) / 1000)}s]`);
process.exit(failed ? 1 : 0);
