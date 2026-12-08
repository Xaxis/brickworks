// Opening Simulate on the orrery in a browser, timed (simopen): the orrery
// opened by its address and left to stand until the drag's joints and
// Simulate's mechanism are read ahead (window.brickworksState.simulate_ahead),
// then Alt+U, and the seconds to the readout naming Mars's turns, with the
// page's frames timed by requestAnimationFrame from the press until where it
// stops is said. In software the drawing runs behind the page (memory:
// brickworks-measuring-speed): a gap here is the page's own work and waits.
// The app's own account of each step (window.brickworksSimulate.took) is
// printed beside it.
//
// Before simopen (sweepfast's FINDINGS, fe14b39a8): 21.1 s from Alt+U to the
// readout, one frame of 15.6 s. Bars: the readout under 1 s, no frame past
// 50 ms.
//
//   python3 tools/web/serve.py build/web 14921 --parts assets/generated/parts --delay 0 &
//   node --env-file=.env tools/web/simopen_flow.mjs --url=http://127.0.0.1:14921/index.html --out=DIR
//
// The desktop's own check is src/dev/simopen_probe.gd.
import { launch } from "./browser.mjs";
import { mkdirSync, writeFileSync } from "node:fs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = args.url || "http://127.0.0.1:14921/index.html";
const out = args.out || "shots/simopen_web";
const BAR_S = 1.0;
const FRAME_MS = 50;
mkdirSync(out, { recursive: true });

let failed = 0;
const ok = (passed, line) => {
  console.log(`  ${passed ? "ok  " : "FAIL"}  ${line}`);
  if (!passed) failed += 1;
  return passed;
};

const browser = await launch();
const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
// Each shader program linked, and how long the page waited on its status
// (memory: brickworks-web-shader-links): a frame that waits on SwiftShader
// to link a look drawn for the first time is the drawing's, not the app's.
await page.addInitScript(() => {
  window.glLinks = [];
  const proto = WebGL2RenderingContext.prototype;
  const link = proto.linkProgram;
  proto.linkProgram = function (program) {
    const began = performance.now();
    const out = link.call(this, program);
    window.glLinks.push(["link", began, performance.now() - began]);
    return out;
  };
  const param = proto.getProgramParameter;
  proto.getProgramParameter = function (program, name) {
    const began = performance.now();
    const out = param.call(this, program, name);
    const took = performance.now() - began;
    if (took > 5) window.glLinks.push(["status", began, took]);
    return out;
  };
});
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
  const all = window.openGaps || [];
  window.openGaps = [];
  return all;
});
const said = (list) => {
  const sorted = [...list].sort((a, b) => a - b);
  const at = (q) => sorted.length ? sorted[Math.min(sorted.length - 1, Math.floor(q * sorted.length))] : 0;
  return { frames: list.length, median: at(0.5), p95: at(0.95), most: sorted.length ? sorted[sorted.length - 1] : 0 };
};

const began = Date.now();
await page.goto(`${url}${url.includes("?") ? "&" : "?"}model=res://models/orrery.ldr`,
  { waitUntil: "domcontentloaded", timeout: 180000 });
await controlAt("model_name");
let opened = {};
for (let n = 0; n < 480; n++) {
  opened = await state();
  if (opened.bricks > 400 && opened.awaited === 0) break;
  await wait(500);
}
const openAt = Date.now();
ok(opened.bricks > 400, `the orrery is open: ${opened.bricks} parts, ${((openAt - began) / 1000).toFixed(1)} s after the page was asked for`);
let ahead = false;
for (let n = 0; n < 600 && !ahead; n++) {
  ahead = Boolean((await state()).simulate_ahead);
  if (!ahead) await wait(250);
}
const aheadAt = Date.now();
ok(ahead, `Simulate's mechanism read ahead ${((aheadAt - openAt) / 1000).toFixed(1)} s after the orrery was open`);
await wait(3000);
const view = await controlAt("view");
await page.mouse.move(view.x - 120, view.y + 80, { steps: 4 });
await page.keyboard.press("Escape");
await page.evaluate(() => {
  window.openGaps = [];
  let last = performance.now();
  const next = (now) => {
    window.openGaps.push(now - last);
    last = now;
    requestAnimationFrame(next);
  };
  requestAnimationFrame(next);
});
await wait(3000);
const before = said(await gaps());

const pressed = Date.now();
await page.evaluate(() => { window.pressedAt = performance.now(); });
await page.keyboard.press("Alt+u");
let read = {};
let readAt = 0;
let doneAt = 0;
let toRead = null;
for (let n = 0; n < 2400; n++) {
  read = await sim();
  if (!readAt && read.open && /Mars/.test(read.readout || "")) {
    readAt = Date.now();
    toRead = said(await page.evaluate(() => window.openGaps.slice()));
  }
  if (readAt && read.took && read.took.stops !== undefined) {
    doneAt = Date.now();
    break;
  }
  await wait(50);
}
const during = said(await gaps());
// The programs linked from the press on: [what, ms from the press, ms it took].
const links = await page.evaluate(() => (window.glLinks || []).filter((l) => l[1] >= window.pressedAt)
  .map((l) => [l[0], Math.round(l[1] - window.pressedAt), Math.round(l[2])]));
await page.screenshot({ path: `${out}/orrery_simulate.png` });
const seconds = readAt ? (readAt - pressed) / 1000 : Infinity;
console.log(`    Alt+U to the readout ${seconds.toFixed(2)} s (the page polled every 50 ms); to the stops said`
  + ` ${doneAt ? ((doneAt - pressed) / 1000).toFixed(2) : "never"} s`);
console.log(`    the app's own account, ms from the press: ${JSON.stringify(read.took || {})}`);
console.log(`    frames, ms between them: before ${JSON.stringify(before)}; to the readout ${JSON.stringify(toRead)};`
  + ` to the stops ${JSON.stringify(during)}`);
console.log(`    readout: ${String(read.readout || "").split("\n")[0]}; stops: ${String(read.stops || "").replace(/\n/g, " | ").slice(0, 200)}`);
console.log(`    shader programs from the press: ${links.filter((l) => l[0] === "link").length} linked;`
  + ` waits on a link's status over 5 ms [ms from the press, ms]: ${JSON.stringify(links.filter((l) => l[0] === "status").map((l) => [l[1], l[2]]))}`);
ok(seconds < BAR_S, `the readout ${seconds.toFixed(2)} s after Alt+U (under ${BAR_S} s)`);
ok(during.most <= FRAME_MS, `no frame past ${FRAME_MS} ms from the press until the stops are said (${during.most.toFixed(1)} ms)`);
ok(/nothing meets/.test(read.stops || ""), "nothing meets over the cycle, as the desktop says");
ok(errors.length === 0, `no script errors (${errors.length}${errors.length ? ": " + errors[0].slice(0, 200) : ""})`);
writeFileSync(`${out}/simopen.json`, JSON.stringify({ seconds, before, toRead, during, took: read.took,
  ahead_s: (aheadAt - openAt) / 1000 }, null, 2));
await browser.close();
console.log(`\nsimopen_flow: ${failed === 0 ? "PASS" : "FAIL"} (${failed} failed)`);
process.exit(failed === 0 ? 0 : 1);
