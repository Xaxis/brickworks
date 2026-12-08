// Simulate's check of where the orrery stops, timed in a browser (sweepfast):
// the orrery opened by its address, Simulate opened by its key (Alt+U), and
// the seconds from the panel reading the mechanism to its stop lines said,
// "Checking where it stops…" gone from the page's working jobs by then. The
// page's frames are timed by requestAnimationFrame for 5 s before and all
// through the check: in software the drawing runs behind the page
// (memory: brickworks-measuring-speed), so a gap is the page's own work and
// waits, compared with the same page before the check began.
//
//   python3 tools/web/serve.py build/web 14901 --parts assets/generated/parts --delay 0 &
//   node --env-file=.env tools/web/sweepfast_flow.mjs --url=http://127.0.0.1:14901/index.html --out=DIR
//
// The desktop's own check is src/dev/sweepfast_probe.gd (the whole cycle in
// under 10 s of work, no slice past 12 ms). Bar here: under 30 s.
import { launch } from "./browser.mjs";
import { mkdirSync, writeFileSync } from "node:fs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = args.url || "http://127.0.0.1:14901/index.html";
const out = args.out || "shots/sweepfast_web";
const BAR_S = 30;
mkdirSync(out, { recursive: true });

let failed = 0;
const ok = (passed, line) => {
  console.log(`  ${passed ? "ok  " : "FAIL"}  ${line}`);
  if (!passed) failed += 1;
  return passed;
};

const browser = await launch();
const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
const errors = [];
page.on("console", (m) => {
  if (/SCRIPT ERROR|USER SCRIPT ERROR|Uncaught/.test(m.text())) errors.push(m.text());
});
page.on("pageerror", (e) => errors.push(String(e)));
const wait = (ms) => page.waitForTimeout(ms);
const state = () => page.evaluate(() => window.brickworksState || {});
const sim = () => page.evaluate(() => window.brickworksSimulate || {});
async function controlAt(name, seconds = 400) {
  for (let n = 0; n < seconds * 2; n++) {
    const where = await page.evaluate(() => window.brickworksControls || {});
    if (where && where[name]) return where[name];
    await wait(500);
  }
  throw new Error(`the app never showed "${name}"`);
}
const gaps = () => page.evaluate(() => {
  const all = window.sweepGaps || [];
  window.sweepGaps = [];
  return all;
});
const said = (list) => {
  const sorted = [...list].sort((a, b) => a - b);
  const at = (q) => sorted.length ? sorted[Math.min(sorted.length - 1, Math.floor(q * sorted.length))] : 0;
  return { frames: list.length, median: at(0.5), p95: at(0.95), most: sorted.length ? sorted[sorted.length - 1] : 0 };
};

await page.goto(`${url}${url.includes("?") ? "&" : "?"}model=res://models/orrery.ldr`,
  { waitUntil: "domcontentloaded", timeout: 180000 });
await controlAt("model_name");
let opened = {};
for (let n = 0; n < 480; n++) {
  opened = await state();
  if (opened.bricks > 400 && opened.awaited === 0) break;
  await wait(500);
}
ok(opened.bricks > 400, `the orrery is open: ${opened.bricks} parts`);
await wait(8000);
const view = await controlAt("view");
await page.mouse.move(view.x - 120, view.y + 80, { steps: 4 });
await page.keyboard.press("Escape");
await page.evaluate(() => {
  window.sweepGaps = [];
  let last = performance.now();
  const next = (now) => {
    window.sweepGaps.push(now - last);
    last = now;
    requestAnimationFrame(next);
  };
  requestAnimationFrame(next);
});
await wait(5000);
const before = said(await gaps());

const pressed = Date.now();
await page.keyboard.press("Alt+u");
let read = {};
let readAt = 0;
let doneAt = 0;
let checkingSeen = false;
let checkingGone = 0;
for (let n = 0; n < 1200; n++) {
  read = await sim();
  const now = await state();
  const checking = JSON.stringify(now.working || "").includes("Checking where it stops");
  if (checking) checkingSeen = true;
  if (!readAt && read.open && /Mars/.test(read.readout || "")) readAt = Date.now();
  if (readAt && !doneAt && String(read.stops || "").length > 0) doneAt = Date.now();
  if (doneAt && !checking) {
    checkingGone = Date.now();
    break;
  }
  await wait(250);
}
const during = said(await gaps());
await page.screenshot({ path: `${out}/orrery_stops.png` });
const seconds = doneAt && readAt ? (doneAt - readAt) / 1000 : Infinity;
console.log(`    Simulate read the orrery ${((readAt - pressed) / 1000).toFixed(1)} s after Alt+U; its stops said`
  + ` ${seconds.toFixed(1)} s after that: ${String(read.stops || "").replace(/\n/g, " | ").slice(0, 300)}`);
console.log(`    frames, ms between them: before ${JSON.stringify(before)}; while it checked ${JSON.stringify(during)}`);
ok(seconds < BAR_S, `the whole cycle checked in ${seconds.toFixed(1)} s (under ${BAR_S} s)`);
ok(/nothing meets/.test(read.stops || ""), "nothing meets over the cycle, as the desktop says");
ok(checkingGone > 0, `"Checking where it stops…" ${checkingSeen ? "shown, and" : "never seen (done before a read),"} gone`
  + ` ${((checkingGone - readAt) / 1000).toFixed(1)} s after the read`);
ok(errors.length === 0, `no script errors (${errors.length}${errors.length ? ": " + errors[0].slice(0, 200) : ""})`);
writeFileSync(`${out}/sweepfast.json`, JSON.stringify({ seconds, before, during, stops: read.stops }, null, 2));
await browser.close();
console.log(`\nsweepfast_flow: ${failed === 0 ? "PASS" : "FAIL"} (${failed} failed)`);
process.exit(failed === 0 ? 0 : 1);
