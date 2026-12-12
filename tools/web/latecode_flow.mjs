// The code a first visit does not run before its Welcome comes after the start
// (index.code.bin, speed1 2026-12-11), and a feature of it asked for before it
// has come still opens, in a real browser on a slow line.
//
//   python3 tools/web/serve.py build/web 16204 --parts assets/generated/parts --delay 0 --compressed --cached &
//   node tools/web/latecode_flow.mjs --url=http://127.0.0.1:16204/index.html --out=DIR [--mbps=2]
//
// A stranger's first visit (/app?start, not signed in, a fresh browser), the
// line held to --mbps (2 by default) and 150 ms, so the late code is still on
// its way when the Welcome is up:
//   1. the Welcome is told to the page before the late code is written in:
//      the start did not wait for it;
//   2. Settings asked for at once (Ctrl+,; ControlsDialog, one of the late
//      code's classes): Later brings the code on the page's thread
//      (brickworksCodeNow) and Settings' class loads, once (the dialog
//      itself is not read: the Welcome is still up over the studio);
//   3. then the line let go: the worker's copy of the code comes and is not
//      written twice, and no page error said a late class did not come.
// And /app?assistant=on (an address that opens something), the line held the
// same: the start waits for the late code as it did for the data pack, and the
// assistant's panel is told (its class from the late code).
// And the elements to order, which come with the late code (speed4): a second
// stranger's start, the line held; the Welcome closed and P pressed over the
// model before the late code has come, the parts list (a late class) opens,
// and its CSV carries the element numbers (how many is printed: the same on a
// build whose table is in the data pack).
//
// A local export only: the line it needs is the browser's own throttling, and
// a preview's CDN answers in a different time. Pictures and summary.json in --out.
import { chromium } from "playwright";
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { SOFTWARE, START_MS, clickStill } from "./browser.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = String(args.url || "");
if (!url || /(^|\.)brickworks\.diy$/i.test(new URL(url).hostname)) {
  console.error("latecode_flow: --url=<a local export's page> (never brickworks.diy)");
  process.exit(2);
}
const out = String(args.out || "shots/latecode");
mkdirSync(out, { recursive: true });
const mbps = Number(args.mbps || 2);
const results = [];
const check = (ok, what) => {
  results.push({ ok: Boolean(ok), what });
  console.log(`${ok ? "PASS" : "FAIL"} ${what}`);
};
const withQuery = (u, q) => `${u}${u.includes("?") ? "&" : "?"}${q}`;

async function visit(query) {
  const dir = mkdtempSync(join(tmpdir(), "latecode-"));
  const context = await chromium.launchPersistentContext(dir, { args: SOFTWARE, viewport: { width: 1280, height: 800 } });
  const page = await context.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
  page.on("console", (m) => { if (m.type() === "error") errors.push(m.text().slice(0, 200)); });
  const cdp = await context.newCDPSession(page);
  await cdp.send("Network.enable");
  await cdp.send("Network.setBlockedURLs", { urls: ["*overlook.technology*"] });
  const hold = (down) => cdp.send("Network.emulateNetworkConditions", {
    offline: false, latency: down ? 150 : 0, downloadThroughput: down ? (down * 1e6) / 8 : -1, uploadThroughput: down ? 1.5e6 / 8 : -1,
  });
  await hold(mbps);
  await page.goto(withQuery(url, query), { waitUntil: "commit", timeout: 120000 });
  const done = async () => { await context.close().catch(() => {}); rmSync(dir, { recursive: true, force: true }); };
  return { page, errors, hold, done };
}

const state = (page) => page.evaluate(() => ({
  controls: Object.keys(window.brickworksControls || {}),
  code: (window.brickworksPacks || {}).code || null,
  loaded: window.brickworksLoaded || {},
  boot: window.brickworksBoot || {},
  now: performance.now(),
})).catch(() => null);

async function until(page, test, ms) {
  const end = Date.now() + ms;
  for (;;) {
    const s = await state(page);
    if (s && test(s)) return s;
    if (Date.now() > end) return s;
    await page.waitForTimeout(100);
  }
}

const summary = { url, mbps };
// 1-3: a stranger's plain start.
{
  const { page, errors, hold, done } = await visit("start");
  try {
    const welcome = await until(page, (s) => s.controls.includes("welcome_close"), START_MS);
    const up = Boolean(welcome && welcome.controls.includes("welcome_close"));
    const early = up && !(welcome.code && welcome.code.written);
    summary.welcome = welcome && { at: Math.round(welcome.now), code: welcome.code, boot: welcome.boot };
    check(up, `the Welcome is told to a stranger (${up ? `${(welcome.now / 1000).toFixed(1)} s` : "never"})`);
    check(early, `it came before the late code was written in (code: ${JSON.stringify(welcome && welcome.code)})`);
    // Whatever the line and the box's load, the start never took the late code
    // at once (brickworksCodeNow sets its "now"): the elements table rides in
    // it, and an Inventory lot made at the start that asked for its number
    // pulled it in before the Welcome (speed3's try, speed4).
    check(up && !(welcome.code && welcome.code.now),
      `nothing before the Welcome brought the late code at once (${welcome && welcome.code && welcome.code.now ? `at ${Math.round(welcome.code.now)} ms, for ${welcome.code.by || "?"}` : "no brickworksCodeNow"})`);
    await page.screenshot({ path: join(out, "welcome.png") }).catch(() => {});
    if (up) {
      // The key goes to the canvas, which takes the focus as the studio comes up.
      await page.waitForTimeout(800);
      await page.keyboard.press("Control+Comma");
      const opened = await until(page, (s) => Boolean(s.loaded.ControlsDialog), 120000);
      const loaded = Boolean(opened && opened.loaded.ControlsDialog);
      summary.settings = opened && { at: Math.round(opened.now), code: opened.code, loaded: opened.loaded.ControlsDialog };
      check(loaded, `Settings asked for at once: its class (ControlsDialog) loaded ${loaded ? `at ${(opened.loaded.ControlsDialog[0] / 1000).toFixed(1)} s` : "never"}`);
      check(opened && opened.code && opened.code.written, `the late code was written in for it (${early ? "brought at once" : "it had come"}: ${JSON.stringify(opened && opened.code)})`);
      await page.waitForTimeout(1500);
      await page.screenshot({ path: join(out, "settings.png") }).catch(() => {});
    }
    await hold(0);
    const settled = await until(page, (s) => s.code && s.code.came, 60000);
    await page.waitForTimeout(1000);
    const after = await state(page);
    summary.after = after && after.code;
    check(after && after.code && after.code.written && after.code.files > 100, `the worker's copy came and the code is in once (${after && after.code && after.code.files} files)`);
    if (up && after && after.code && after.code.written) {
      summary.welcome_lead_s = Math.round(after.code.written - welcome.now) / 1000;
      console.log(`  --    the Welcome came ${summary.welcome_lead_s.toFixed(1)} s before the late code was written`);
    }
    const bad = errors.filter((e) => /did not come|Could not load|Parse Error|Failed loading resource/i.test(e));
    summary.errors = errors.slice(0, 20);
    check(!bad.length, `no page error says a script was missing${bad.length ? `: ${bad.slice(0, 3).join(" | ")}` : ""}`);
    void settled;
  } finally {
    await done();
  }
}
// The assistant's address waits for the code, as it waited for the data pack.
{
  const { page, errors, done } = await visit("assistant=on");
  try {
    const panel = await until(page, (s) => ["brief", "connect_claude", "key_field"].some((n) => s.controls.includes(n)), START_MS);
    const up = Boolean(panel && ["brief", "connect_claude", "key_field"].some((n) => panel.controls.includes(n)));
    summary.assistant = panel && { at: Math.round(panel.now), code: panel.code, boot: panel.boot };
    check(up, `/app?assistant=on: the assistant's panel is told (${up ? `${(panel.now / 1000).toFixed(1)} s` : "never"})`);
    check(panel && panel.boot && panel.boot.code && panel.code && panel.code.written && panel.code.written <= panel.boot.code + 1,
      `its start waited for the late code ("code" mark ${panel && panel.boot && Math.round(panel.boot.code)} ms)`);
    await page.screenshot({ path: join(out, "assistant.png") }).catch(() => {});
    const bad = errors.filter((e) => /did not come|Could not load|Parse Error|Failed loading resource/i.test(e));
    check(!bad.length, `no page error says a script was missing${bad.length ? `: ${bad.slice(0, 3).join(" | ")}` : ""}`);
  } finally {
    await done();
  }
}
// The parts list opened before the late code (and the element table with it)
// has come: its numbers are there without another press (speed4).
{
  const { page, errors, done } = await visit("start");
  try {
    const welcome = await until(page, (s) => s.controls.includes("welcome_close"), START_MS);
    const up = Boolean(welcome && welcome.controls.includes("welcome_close"));
    check(up && !(welcome.code && welcome.code.written),
      `parts: a second stranger's Welcome, before the late code (${up ? `${(welcome.now / 1000).toFixed(1)} s` : "never"})`);
    if (up) {
      // Its x puts it away, the bare baseplate behind it; a part put down as
      // a person does (its tile, then the baseplate's middle), so there is a
      // list; then P over the model.
      await clickStill(page, "welcome_close", { seconds: 30, optional: true });
      await page.waitForTimeout(800);
      await clickStill(page, "parts_tile_3004", { seconds: 30, optional: true });
      await page.waitForTimeout(600);
      const view = await page.evaluate(() => (window.brickworksControls || {}).view || null);
      if (view) await page.mouse.click(view.x, view.y);
      await page.waitForTimeout(1500);
      await page.keyboard.press("Escape");
      const bricks = await page.evaluate(() => (window.brickworksState || {}).bricks ?? null).catch(() => null);
      console.log(`  --    a part put down: ${bricks} on the baseplate`);
      const asked = await state(page);
      // The first part put down asks nothing of the late code: on a slow
      // phone line the page was held for all of it, a minute on slow 3G, at
      // a stranger's very first act (speed5). Its "by" names what asked.
      const held = asked && asked.code && asked.code.now ? asked.code : null;
      check(Number(bricks) > 0 && !held,
        `parts: putting the first part down did not bring the late code at once (${held ? `at ${Math.round(held.now)} ms, for ${held.by || "?"}` : `${bricks} part, no brickworksCodeNow`})`);
      if (view) await page.mouse.move(view.x, view.y);
      await page.keyboard.press("p");
      let open = await until(page, (s) => s.controls.includes("parts_export"), 150000);
      if (!(open && open.controls.includes("parts_export"))) {
        await page.keyboard.press("p");
        open = await until(page, (s) => s.controls.includes("parts_export"), 60000);
      }
      const early = Boolean(asked && !(asked.code && asked.code.written));
      summary.parts = { asked: asked && Math.round(asked.now), code: asked && asked.code, open: open && Math.round(open.now) };
      check(open && open.controls.includes("parts_export"),
        `P pressed ${early ? "before the late code had come" : "(the late code had come)"}: the parts list opens`);
      check(early, `that press came before the late code was written in (${JSON.stringify(asked && asked.code)})`);
      await page.screenshot({ path: join(out, "parts.png") }).catch(() => {});
      const coming = page.waitForEvent("download", { timeout: 90000 }).catch(() => null);
      await clickStill(page, "parts_export", { seconds: 30, optional: true });
      await page.waitForTimeout(800);
      await clickStill(page, "parts_csv", { seconds: 30, optional: true });
      const download = await coming;
      const file = download ? join(out, download.suggestedFilename()) : "";
      if (download) await download.saveAs(file).catch(() => {});
      const rows = file ? readFileSync(file, "utf8").trim().split("\n").slice(1) : [];
      const numbered = rows.filter((row) => /^\d{6,8}$/.test(row.split(",")[1] || "")).length;
      summary.parts.lots = rows.length;
      summary.parts.numbered = numbered;
      check(rows.length > 0 && numbered > 0,
        `its CSV (${download ? download.suggestedFilename() : "none"}): ${numbered} of ${rows.length} lots with an element number`);
    }
    const bad = errors.filter((e) => /did not come|Could not load|Parse Error|Failed loading resource/i.test(e));
    check(!bad.length, `parts: no page error says a script was missing${bad.length ? `: ${bad.slice(0, 3).join(" | ")}` : ""}`);
  } finally {
    await done();
  }
}
writeFileSync(join(out, "summary.json"), JSON.stringify({ ...summary, results }, null, 1));
const failed = results.filter((r) => !r.ok).length;
console.log(`latecode_flow: ${results.length - failed} PASS, ${failed} FAIL`);
process.exit(failed ? 1 : 0);
