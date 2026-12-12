// The frames a builder feels, in a browser: opening a model, turning the
// view, a part in hand over the model, selecting it all, delete and undo,
// and a step of the timeline. The browser half of tools/bench/cadtask.py
// frames; src/dev/cadtask_frames.gd is the desktop half.
//
//   python3 tools/web/serve.py build/web 8862 --parts assets/generated/parts --delay 0 &
//   set -a; . ./.env; set +a
//   node tools/web/cad_frames.mjs --url=http://127.0.0.1:8862/ --out=DIR MODEL.mpd ...
//
// Every engine frame is timed in the page, as progress_check.mjs times
// them: the whole frame callback (the app's work and its WebGL calls, which
// on SwiftShader are the software drawing) and, apart, the time inside
// WebGL. Each act is a person's: the file handed to File, Open; a right
// drag; a part taken by its number and the pointer swept over the model;
// Ctrl-A; Delete; Ctrl-Z; B and Right. Writes DIR/web_frames.json and a
// picture of each model. Judges nothing: SwiftShader on a shared box is not
// a phone or a graphics card, so the report says these as this box's.
//
// --gate: and then judges the app's own work, the frame less its time in
// WebGL (never the page's wait on SwiftShader's drawing), against bars a
// release must keep: each press of the timeline's Next in its worst frame
// (--step-ms, 200), an orbit's drawn frames at their 95th percentile
// (--orbit-ms, 200), and select all in its worst frame (--select-ms, 400:
// a good build's read 114 to 190 ms here, one frame doing all the work of
// selecting 922 parts, and a bar it sits under by a tenth holds releases on
// the box's load, not on the app).
// The release's preview check (tools/release/preview_checks.sh, frames) on
// 75969-1, 925 parts. No check held a frame's cost: a feature that found its
// drag handles twice a second in every browser took each step of 75969-1's
// timeline from 18-75 ms of its own work to 5.7-6.7 s, and steps_flow, which
// checks what a step shows, passed (docs/CADTASK.md, section 6).
// --engine=webkit times them in WebKit instead.
//   node tools/web/cad_frames.mjs --url=URL/app --bypass=X --gate --arrive=300 \
//     --only=orbit,select_all,step --out=DIR vendor/omr/files/75969-1.mpd
//
// The drag act (bigdrag, --only=drag): a section of the model dragged as a
// person moves a roof. A box drawn right to left with Ctrl round the highest
// part a click finds (brickworksLayout.targets) takes what it touches; that
// part is pressed and moved past the slop; then --drag-moves moves (12) go
// across the view. Each is timed from the move until a fence after its frame
// passes: what a move takes to be seen, which in software GL is the frame's
// drawing. Then a steady drag for --drag-steady ms (6000), a move every 16 ms
// sent without waiting on the page, as a mouse sends them, until the last is
// drawn: steady_frame_ms is that time over the frames drawn meanwhile. Then
// it is let go and undone. --size=WxH gives the window
// (1400x900), and --drag-shot=NAME writes the view mid-drag as
// OUT/NAME.png.
//   node tools/web/cad_frames.mjs --url=URL --only=drag --size=1280x800 \
//     --drag-shot=drag_1280 --out=DIR models/corner_shop.ldr
import { clickStill, fenced, framesDrawn, launch, openColumnFor, openFromFile, typeInMenu } from "./browser.mjs";
import { devices } from "playwright";
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { basename, resolve } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).filter((a) => a.startsWith("--")).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const models = process.argv.slice(2).filter((a) => !a.startsWith("--")).map((m) => resolve(m));
const url = args.url || "http://127.0.0.1:8862/";
// A preview behind Vercel's protection: the bypass in the first address,
// which sets its cookie for the rest.
const bypass = args.bypass && args.bypass !== true ? args.bypass : (process.env.BW_BYPASS || "");
const first = bypass
  ? `${url}${url.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`
  : url;
const out = args.out || "shots/cad_frames";
mkdirSync(out, { recursive: true });
// --motions: Build, Motions… opened once each model is open, and left open
// through every act.
// --only=step,undo: those acts alone, each model opened first, written over
// the same acts of an earlier run's web_frames.json and the rest kept.
const only = args.only ? String(args.only).split(",") : null;
// The drag is asked for by name (--only=drag): the other acts' runs and the
// release's gate are as they were.
const wanted = (name) => (!only ? name !== "drag" : only.includes(name));
// "1280x800" as Playwright's viewport.
function size(words) {
  const [width, height] = String(words).split("x").map(Number);
  return { width, height };
}

// In the page before the engine starts: every engine frame timed, with the
// time it spent inside WebGL (progress_check.mjs's instrument, frames only).
function instrument() {
  const perf = { frames: [] };
  window.cadFrames = perf;
  const real = window.requestAnimationFrame.bind(window);
  let inside = false;
  let gl = 0;
  const timed = (callback) => (time) => {
    if (inside) { callback(time); return; }
    inside = true;
    gl = 0;
    const t0 = performance.now();
    try { callback(time); } finally {
      inside = false;
      perf.frames.push([t0, performance.now() - t0, gl]);
      if (perf.frames.length > 40000) perf.frames.splice(0, 20000);
    }
  };
  const context = WebGL2RenderingContext.prototype;
  for (const name of Object.getOwnPropertyNames(context)) {
    const d = Object.getOwnPropertyDescriptor(context, name);
    if (!d || typeof d.value !== "function" || name === "constructor") continue;
    const was = d.value;
    context[name] = function (...a) {
      const t0 = performance.now();
      try { return was.apply(this, a); } finally { gl += performance.now() - t0; }
    };
  }
  let inner = real;
  Object.defineProperty(window, "requestAnimationFrame", {
    configurable: true,
    get() { const at = inner; return (callback) => at(timed(callback)); },
    set(f) { inner = f; },
  });
}

// --engine=webkit: Playwright's WebKit, the engine of every iPhone and iPad
// browser; on the export without threads, each pool task runs in the frame
// that asks for it (nothreads, 2026-11-19).
// --iphone: WebKit as an iPhone 13 (390 x 844, touch, its user agent), as
// phonespeed_flow.mjs makes one: the engine without threads on a phone
// (paceweigh). Implies --engine=webkit.
const { defaultBrowserType: _b, viewport: _v, screen: _s, ...iphone } = devices["iPhone 13"];
const browser = await launch({ quiet: true, ...(args.engine === "webkit" || args.iphone ? { engine: "webkit" } : {}) });
const context = await browser.newContext(args.iphone
  ? { ...iphone, viewport: { width: 390, height: 844 } }
  : { viewport: size(args.size || "1400x900") });
await context.addInitScript(instrument);
const page = await context.newPage();
const choosers = [];
page.on("filechooser", (chooser) => choosers.push(chooser));
const errors = [];
page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
await page.goto(first, { waitUntil: "domcontentloaded", timeout: 180000 });

const state = () => page.evaluate(() => window.brickworksState || {});
const controls = () => page.evaluate(() => window.brickworksControls || {});
const now = () => page.evaluate(() => performance.now());
async function where(name, seconds = 400) {
  for (let n = 0; n < seconds * 2; n++) {
    const at = (await controls())[name];
    if (at) return at;
    // A control in a closed column: its rail opens it, as a person would.
    if (n % 10 === 2) await openColumnFor(page, name);
    await page.waitForTimeout(500);
  }
  throw new Error(`the app never showed "${name}"`);
}
async function until(test, seconds = 60) {
  let s = await state();
  for (let n = 0; n < seconds * 4 && !test(s); n++) {
    await page.waitForTimeout(250);
    s = await state();
  }
  return s;
}
// Quiet: nothing working and [span] ms of frames under 100 ms.
async function quiet(span = 2000, longest = 120000) {
  const end = Date.now() + longest;
  while (Date.now() < end) {
    await page.waitForTimeout(500);
    const ok = await page.evaluate((s) => {
      const t = performance.now();
      const recent = window.cadFrames.frames.filter(([t0]) => t0 >= t - s);
      const busy = Object.keys((window.brickworksState || {}).working || {}).length > 0;
      return !busy && t > s && recent.every(([, d]) => d < 100);
    }, span);
    if (ok) return true;
  }
  return false;
}
function stats(frames) {
  const whole = frames.map(([, d]) => d).sort((a, b) => a - b);
  const own = frames.map(([, d, g]) => d - g).sort((a, b) => a - b);
  const at = (list, q) => (list.length ? list[Math.min(list.length - 1, Math.ceil(list.length * q) - 1)] : 0);
  const r = (v) => Math.round(v * 10) / 10;
  // The frames that drew: an engine frame with nothing changed draws
  // nothing (IdleDraw) and costs a millisecond, and a median over those says
  // nothing about the ones a person sees.
  const drawn = frames.filter(([, , g]) => g > 1).map(([, d]) => d).sort((a, b) => a - b);
  // ...and their own work, less WebGL: a part swept in hand is a move a
  // drawn frame, so this is what a move costs the app, each in order too.
  const drawnOwn = frames.filter(([, , g]) => g > 1).map(([, d, g]) => d - g);
  const drawnOwnSorted = drawnOwn.slice().sort((a, b) => a - b);
  return { frames: frames.length, median_ms: r(at(whole, 0.5)), p95_ms: r(at(whole, 0.95)),
    max_ms: r(whole.length ? whole[whole.length - 1] : 0), own_median_ms: r(at(own, 0.5)),
    own_max_ms: r(own.length ? own[own.length - 1] : 0), drawn: drawn.length,
    drawn_median_ms: r(at(drawn, 0.5)), drawn_p95_ms: r(at(drawn, 0.95)),
    drawn_own_median_ms: r(at(drawnOwnSorted, 0.5)), drawn_own_p95_ms: r(at(drawnOwnSorted, 0.95)),
    drawn_own_each: drawnOwn.slice(0, 80).map(r) };
}
// The frames from [from] to now.
async function since(from) {
  return page.evaluate((a) => window.cadFrames.frames.filter(([t0]) => t0 >= a), from);
}
// The app's scripts in the frames from [engineFrom] (the engine's own clock,
// window.brickworksState.now) on: its frames whose own work, process_frame to
// drawing, was over 50 ms (Main._slow_frames), the worst of them in ms, and
// how many. Apart from the frame less its WebGL, which also holds the
// engine's own drawing work on the processor and, on a loaded box, the time
// the page waited for a core.
async function scripts(engineFrom) {
  await page.waitForTimeout(600);
  const s = await state();
  const slow = (s.slow || []).filter(([at]) => at >= engineFrom);
  // Every frame over 8 ms of its own work, where the build keeps them.
  const busy = (s.busy || []).filter(([at]) => at >= engineFrom);
  const most = Math.max(slow.reduce((m, [, ms]) => Math.max(m, ms), 0),
    busy.reduce((m, [, ms]) => Math.max(m, ms), 0));
  // ...and each of those frames' own work, in order.
  const each = busy.map(([, ms]) => ms);
  // The slowest frames' work by name (FrameLaps, Main._watch_own_frames):
  // which function held each, the rest of the frame unnamed.
  const laps = slow.slice().sort((a, b) => b[1] - a[1]).slice(0, 6).map(([, ms, , doing, named]) => {
    const parts = Object.entries(named || {}).sort((a, b) => b[1] - a[1]);
    const said = parts.reduce((sum, [, v]) => sum + v, 0);
    return { ms, doing: doing || "", laps: Object.fromEntries(parts.slice(0, 8)),
      unnamed_ms: Math.round(Math.max(0, ms - said)) };
  });
  return { scripts_max_ms: most, scripts_busy: busy.length, scripts_slow: slow.length,
    scripts_kept: Array.isArray(s.busy), told_most_ms: s.told_most_ms || 0,
    scripts_each: each.slice(0, 80), told_ms: s.told_ms || 0, slow_laps: laps };
}
// --iphone: File, Open by its keys (Ctrl+O) and From a file… pressed: the
// chooser it brings.
async function phoneOpen() {
  for (let n = 0; n < 3; n++) {
    choosers.length = 0;
    await page.focus("canvas").catch(() => {});
    await page.keyboard.press("Control+o");
    await framesDrawn(page, 6);
    await clickStill(page, "open_from_file", { shots: out, optional: true, seconds: 30 });
    for (let wait = 0; wait < 60 && choosers.length === 0; wait++) await page.waitForTimeout(500);
    if (choosers.length > 0) return choosers.shift();
    await page.keyboard.press("Escape");
    await framesDrawn(page, 3);
  }
  throw new Error("on the phone, Ctrl+O and From a file… brought no file chooser");
}
// How long the status bar's weighing took to answer for the model as it
// stands (window.brickworksState.weigh: [revision, changed at, revision said
// for, said at], engine ms; paceweigh): waited for up to [seconds]. Null on a
// build that does not tell it.
async function weighAnswer(seconds = 60) {
  for (let n = 0; n < seconds * 4; n++) {
    const w = (await state()).weigh;
    if (!Array.isArray(w)) return null;
    if (w[2] === w[0]) return { revision: w[0], weigh_ms: Math.max(0, w[3] - w[1]) };
    await page.waitForTimeout(250);
  }
  return { revision: -1, weigh_ms: -1 };
}
async function engineNow() {
  const s = await state();
  // The state is written twice a second: its clock, and the time since.
  return (s.now || 0) - 600;
}
async function act(name, doing, settle = 1500) {
  const engineFrom = await engineNow();
  const from = await now();
  await doing();
  await page.waitForTimeout(settle);
  const row = stats(await since(from));
  row.ms = Math.round((await now()) - from);
  Object.assign(row, await scripts(engineFrom));
  console.log(`  ${name}: ${JSON.stringify(row)}`);
  return row;
}
// An act that is done when the page's state says so ([done]), however long
// its frames take, and the frames from the press to then and a second on.
async function actUntil(name, doing, done, seconds = 300) {
  const engineFrom = await engineNow();
  const from = await now();
  await doing();
  const s = await until(done, seconds);
  await page.waitForTimeout(1000);
  const row = stats(await since(from));
  row.ms = Math.round((await now()) - from);
  row.done = done(s);
  Object.assign(row, await scripts(engineFrom));
  console.log(`  ${name}: ${JSON.stringify(row)}`);
  return row;
}

// The drag act (the header's): a section boxed, pressed and dragged across
// [view], each move timed to its frame drawn, let go and undone.
async function dragSection(view) {
  await page.evaluate(() => { window.brickworksAskLayout = true; });
  let layout = null;
  for (let n = 0; n < 120 && !layout; n++) {
    await page.waitForTimeout(500);
    layout = await page.evaluate(() => (window.brickworksAskLayout === false && window.brickworksLayout) || null);
  }
  const targets = (layout && layout.targets) || [];
  if (!targets.length) return { error: "no part a click finds" };
  // The highest on the page of the parts a click finds: the top of the model.
  const top = targets.slice().sort((a, b) => a.y - b.y)[0];
  const w = Number(args["drag-box"] || 50);
  await page.mouse.move(top.x + w, top.y - w / 2);
  await page.keyboard.down("Control");
  await page.mouse.down();
  await page.mouse.move(top.x - w, top.y + w / 2, { steps: 6 });
  await page.mouse.up();
  await page.keyboard.up("Control");
  const picked = await until((x) => (x.selected || 0) > 0, 120);
  const got = { at: [Math.round(top.x), Math.round(top.y)], selected: picked.selected || 0 };
  await quiet(2000, 120000);
  const history = ((await state()).history || [0])[0];
  const pressed = await now();
  await page.mouse.move(top.x, top.y);
  await page.mouse.down();
  await page.mouse.move(top.x + 8, top.y, { steps: 2 });
  const lifted = await until((x) => x.carrying === true, 120);
  got.carrying = lifted.carrying === true;
  got.said = String(lifted.said || "").slice(0, 100);
  await framesDrawn(page, 2);
  await fenced(page);
  got.pickup_ms = Math.round((await now()) - pressed);
  // Across the view and back, a stud or so a move, each move's frame drawn
  // before the next: the time it takes is what the move costs to be seen.
  const moves = Number(args["drag-moves"] || 12);
  const each = [];
  const engineFrom = await engineNow();
  const from = await now();
  for (let k = 1; k <= moves; k++) {
    const x = top.x + 8 + (view.x - top.x) * Math.min(1, k / 4) + 120 * Math.sin(k * 0.45);
    const y = top.y + (view.y - top.y) * Math.min(1, k / 4) + 40 * Math.sin(k * 0.3);
    const t0 = await now();
    await page.mouse.move(x, y);
    await framesDrawn(page, 2);
    await fenced(page);
    each.push(Math.round((await now()) - t0));
    if (k === Math.ceil(moves / 2) && args["drag-shot"]) {
      await page.screenshot({ path: `${out}/${args["drag-shot"]}.png` }).catch(() => {});
    }
  }
  // Whether the model was drawn as a picture under the hand (HandFreeze), and
  // how many times: null on a build without it.
  got.freeze = (await state()).freeze || null;
  const sorted = each.slice().sort((a, b) => a - b);
  got.move_ms = each;
  got.move_median_ms = sorted[Math.floor(sorted.length / 2)];
  got.move_p95_ms = sorted[Math.min(sorted.length - 1, Math.ceil(sorted.length * 0.95) - 1)];
  Object.assign(got, stats(await since(from)), await scripts(engineFrom));
  // Then a steady drag, as a hand moves a mouse: for --drag-steady ms (6000)
  // a move every 16 ms, sent as a mouse sends them, whether or not the page
  // has taken the last (each one awaited would hold the next until the page
  // is free, a move to every other frame), then until the last is drawn. Its
  // frame is that time over the frames drawn (WebGL called) meanwhile: what
  // a person dragging sees.
  const steadyFor = Number(args["drag-steady"] || 6000);
  const steadyFrom = await now();
  const sent = [];
  for (let t = 0; t < steadyFor; t += 16) {
    sent.push(page.mouse.move(view.x + 120 * Math.sin(t / 900), view.y + 30 * Math.sin(t / 1400)).catch(() => {}));
    await page.waitForTimeout(16);
  }
  await Promise.all(sent);
  await framesDrawn(page, 2);
  await fenced(page);
  got.steady_ms = Math.round((await now()) - steadyFrom);
  got.steady_moves = sent.length;
  const steadyDrawn = (await since(steadyFrom)).filter(([, , g]) => g > 1);
  got.steady_drawn = steadyDrawn.length;
  got.steady_frame_ms = Math.round(got.steady_ms / Math.max(1, got.steady_drawn));
  // ...and the time from each drawn frame to the next while the moves came:
  // how often the picture moved.
  const gaps = [];
  for (let k = 1; k < steadyDrawn.length; k++) {
    if (steadyDrawn[k][0] - steadyFrom <= steadyFor) gaps.push(steadyDrawn[k][0] - steadyDrawn[k - 1][0]);
  }
  gaps.sort((a, b) => a - b);
  got.steady_gap_median_ms = gaps.length ? Math.round(gaps[Math.floor(gaps.length / 2)]) : null;
  got.steady_gap_p95_ms = gaps.length ? Math.round(gaps[Math.min(gaps.length - 1, Math.ceil(gaps.length * 0.95) - 1)]) : null;
  got.freeze_after = (await state()).freeze || null;
  const letGo = await now();
  await page.mouse.up();
  await until((x) => x.carrying !== true, 120);
  await framesDrawn(page, 2);
  await fenced(page);
  got.drop_ms = Math.round((await now()) - letGo);
  got.put_down = (((await state()).history || [0])[0]) !== history;
  await quiet(2000, 120000);
  if (got.put_down) {
    await page.keyboard.press("Control+z");
    await until((x) => ((x.history || [0])[0]) === history, 120);
    await quiet(2000, 120000);
  }
  got.undone = (((await state()).history || [0])[0]) === history;
  await page.keyboard.press("Escape");
  return got;
}

await where("model_name");
await page.waitForTimeout(5000);
await quiet(3000, 180000);
const rows = [];
for (const model of models) {
  console.log(`frames: ${basename(model)}`);
  const row = { file: basename(model) };
  // File, Open, From a file: the file handed over is the press.
  // On a phone Open is behind the menu: Ctrl+O, then From a file…
  const chooser = args.iphone ? await phoneOpen() : await openFromFile(page, null, { choosers, shots: out });
  const before = (await state()).bricks || 0;
  const openEngineFrom = await engineNow();
  const opened = await now();
  await chooser.setFiles(model);
  const s = await until((x) => (x.bricks || 0) > 0 && (x.bricks || 0) !== before
    && Object.keys(x.working || {}).length === 0 && !x.playing, 600);
  const placed = await now();
  await quiet(3000, 300000);
  row.open = { ...stats(await since(opened)), placed: s.bricks, said: String(s.said || "").slice(0, 120),
    to_placed_ms: Math.round(placed - opened), to_quiet_ms: Math.round((await now()) - opened),
    ...(await scripts(openEngineFrom)) };
  // --arrive=SECONDS: the acts wait, up to that long, for the parts the
  // model needs that are fetched as it opens (ModelStore.awaited), so they
  // are measured on the whole model and not on one still arriving: each
  // arrival is the model changing, and with a part in hand that read every
  // connector of every part again.
  if (args.arrive) {
    const whole = await until((x) => (x.awaited || 0) === 0, Number(args.arrive));
    await quiet(3000, 300000);
    row.open.arrived = { bricks: whole.bricks, awaited: whole.awaited || 0,
      ms: Math.round((await now()) - opened) };
  }
  console.log(`  open: ${JSON.stringify(row.open)}`);
  // Keyboard focus on the model, not a field.
  await page.keyboard.press("Escape");
  const view = await where("view");
  await page.mouse.move(view.x, view.y);
  await page.waitForTimeout(1000);
  await quiet(2000, 60000);
  // --motions: Build, Motions… open over the model through every act, as
  // a person leaves it open while turning the view: its cost while open.
  if (args.motions) {
    const menu = await where("menu_build");
    await page.mouse.click(menu.x, menu.y);
    await page.waitForTimeout(800);
    await typeInMenu(page, "Motions");
    await page.waitForTimeout(400);
    await page.keyboard.press("Enter");
    let shown = false;
    for (let n = 0; n < 120 && !shown; n++) {
      shown = await page.evaluate(() => (window.brickworksMotions || {}).open === true);
      if (!shown) await page.waitForTimeout(500);
    }
    if (!shown) throw new Error("Build, Motions… never opened");
    row.motions_open = true;
    await page.mouse.move(view.x, view.y);
    await quiet(2000, 60000);
  }
  if (wanted("idle")) row.idle = await act("idle", async () => {}, 3000);
  // Turn the view: a right drag across the middle, as a person turns it.
  if (wanted("orbit")) {
    row.orbit = await act("orbit", async () => {
      await page.mouse.move(view.x - 150, view.y);
      await page.mouse.down({ button: "right" });
      await page.mouse.move(view.x + 150, view.y + 20, { steps: 40 });
      await page.mouse.up({ button: "right" });
    });
    await quiet(2000, 60000);
  }
  // A 2 x 4 brick in hand, swept across the model.
  if (wanted("place")) {
    await page.mouse.click((await where("part search")).x, (await where("part search")).y);
    await page.keyboard.press("Control+a");
    await page.keyboard.type("3001", { delay: 30 });
    // Listed first before its tile is pressed: a fixed wait under load
    // pressed the last search's (placing_flow, rel-m301).
    await until((x) => (x.found || [])[0] === "3001", 30);
    const first = await where("first part");
    await page.mouse.click(first.x, first.y);
    await until((x) => String(x.held || "") === "3001", 30);
    await page.mouse.move(view.x - 200, view.y);
    await page.waitForTimeout(1500);
    await quiet(2000, 60000);
    row.place = await act("place", async () => {
      await page.mouse.move(view.x + 200, view.y + 30, { steps: 40 });
    });
    row.place.ghost = (await state()).ghost !== null;
    await page.keyboard.press("Escape");
    await page.keyboard.press("Escape");
    await page.mouse.move(view.x, view.y);
    await quiet(2000, 60000);
  }
  if (wanted("drag")) {
    row.drag = await dragSection(view);
    console.log(`  drag: ${JSON.stringify(row.drag)}`);
    await page.mouse.move(view.x, view.y);
    await quiet(2000, 120000);
  }
  const all = (await state()).bricks;
  if (wanted("select_all")) {
    row.select_all = await actUntil("select_all", () => page.keyboard.press("Control+a"),
      (x) => (x.selected || 0) > 0);
    row.select_all.selected = (await state()).selected;
    await quiet(2000, 60000);
  }
  // Everything selected nudged a stud (D), then Ctrl-Z and Ctrl-Shift-Z: the
  // move's frames in a window of their own, its undo and redo until the
  // status bar says they were done.
  if (wanted("move") && (await state()).selected > 0) {
    row.move = await act("move", () => page.keyboard.press("d"), 4000);
    row.move.weigh = await weighAnswer();
    await quiet(2000, 120000);
    row.undo_move = await actUntil("undo_move", () => page.keyboard.press("Control+z"),
      (x) => /^Undid/.test(String(x.said || "")), 300);
    row.undo_move.weigh = await weighAnswer();
    await quiet(2000, 120000);
    row.redo_move = await actUntil("redo_move", () => page.keyboard.press("Control+Shift+z"),
      (x) => /^Redid/.test(String(x.said || "")), 300);
    row.redo_move.weigh = await weighAnswer();
    await quiet(2000, 60000);
    for (const name of ["move", "undo_move", "redo_move"]) {
      console.log(`  ${name} weigh: ${JSON.stringify(row[name].weigh)}`);
    }
  }
  if (wanted("delete")) {
    row.delete = await actUntil("delete", () => page.keyboard.press("Delete"),
      (x) => (x.bricks || 0) < all);
    row.delete.removed = all - (await state()).bricks;
    await quiet(2000, 60000);
  }
  if (wanted("undo")) {
    row.undo = await actUntil("undo", () => page.keyboard.press("Control+z"),
      (x) => x.bricks === all);
    row.undo.back = (await state()).bricks === all;
    await page.keyboard.press("Escape");
    await quiet(2000, 60000);
  }
  // The timeline, then a step at a time by its Next, as a person clicks it.
  if (wanted("step")) {
    const opening = await now();
    await page.keyboard.press("b");
    const t = await until((x) => x.timeline && x.timeline.at && Object.keys(x.working || {}).length === 0, 300);
    row.timeline_open_ms = Math.round((await now()) - opening);
    row.timeline = t.timeline || {};
    await quiet(2000, 60000);
    // Right, which Main steps the timeline with: does it?
    const atKey = ((await state()).timeline || {}).at || [];
    await page.keyboard.press("ArrowRight");
    const afterKey = (await until((x) => ((x.timeline || {}).at || [])[0] !== atKey[0], 20)).timeline || {};
    row.right_key_steps = (afterKey.at || [])[0] !== atKey[0];
    const steps = [];
    for (let k = 0; k < 5; k++) {
      const was = (((await state()).timeline || {}).at || [])[0];
      const next = await where("steps_next");
      steps.push(await actUntil(`step ${k + 1}`, () => page.mouse.click(next.x, next.y),
        (x) => ((x.timeline || {}).at || [])[0] !== was, 120));
    }
    const drawnTimes = steps.map((r) => r.max_ms);
    row.step = { frames: steps.reduce((a, r) => a + r.frames, 0),
      median_ms: drawnTimes.slice().sort((a, b) => a - b)[2], p95_ms: Math.max(...drawnTimes),
      max_ms: Math.max(...drawnTimes), own_max_ms: Math.max(...steps.map((r) => r.own_max_ms)),
      scripts_max_ms: Math.max(...steps.map((r) => r.scripts_max_ms)),
      own_median_ms: steps.map((r) => r.own_max_ms).sort((a, b) => a - b)[2],
      each: steps, at: ((await state()).timeline || {}).at };
  }
  await page.screenshot({ path: `${out}/web_${basename(model, ".mpd")}.png` }).catch(() => {});
  if (wanted("step")) await page.keyboard.press("b");
  await page.keyboard.press("Escape");
  await quiet(2000, 60000);
  rows.push(row);
  let merged = rows;
  if (only && existsSync(`${out}/web_frames.json`)) {
    // The acts measured now over the same acts of the earlier run.
    const earlier = JSON.parse(readFileSync(`${out}/web_frames.json`, "utf8")).models || [];
    merged = earlier.map((m) => ({ ...m, ...(rows.find((r) => r.file === m.file) || {}) }));
    for (const r of rows) if (!earlier.some((m) => m.file === r.file)) merged.push(r);
  }
  writeFileSync(`${out}/web_frames.json`, JSON.stringify({ url, models: merged, errors }, null, 1));
}
console.log(`frames: ${rows.length} models written to ${out}/web_frames.json`);
await browser.close();

// --gate: the app's own work held to its bars, each said, and the exit code.
if (args.gate) {
  const bar = (name, fallback) => Number(args[name] && args[name] !== true ? args[name] : fallback);
  const stepMs = bar("step-ms", 200);
  const orbitMs = bar("orbit-ms", 200);
  const selectMs = bar("select-ms", 400);
  let failed = 0;
  const say = (passed, line) => {
    console.log(`  ${passed ? "ok  " : "FAIL"}  ${line}`);
    if (!passed) failed += 1;
  };
  if (rows.length < models.length) say(false, `opened ${rows.length} of ${models.length} models`);
  for (const row of rows) {
    say((row.open || {}).placed > 0, `${row.file}: opened, ${(row.open || {}).placed || 0} parts`);
    if (wanted("orbit")) {
      const o = row.orbit || {};
      say(o.drawn > 0 && o.drawn_own_p95_ms <= orbitMs, `${row.file}: an orbit's drawn frames, `
        + `the app's own work at the 95th percentile ${o.drawn_own_p95_ms} ms of ${orbitMs} `
        + `(median ${o.drawn_own_median_ms}, worst ${o.own_max_ms}; ${o.drawn || 0} drawn)`);
    }
    if (wanted("select_all")) {
      const a = row.select_all || {};
      say(a.done && a.selected > 0 && a.own_max_ms <= selectMs, `${row.file}: select all `
        + `(${a.selected || 0} selected), its worst frame's own work ${a.own_max_ms} ms of ${selectMs}`);
    }
    if (wanted("step")) {
      const each = (row.step || {}).each || [];
      say(each.length === 5, `${row.file}: the timeline stepped by Next ${each.length} times of 5`);
      each.forEach((one, k) => say(one.done && one.own_max_ms <= stepMs,
        `${row.file}: Next #${k + 1}${one.done ? "" : " (did not step)"}, its worst frame's own `
        + `work ${one.own_max_ms} ms of ${stepMs} (the page's wait ${one.max_ms} ms)`));
    }
  }
  if (errors.length) say(false, `errors on the page: ${errors.slice(0, 3).join(" | ")}`);
  console.log(`frames: ${failed === 0 ? "every check passed" : `${failed} FAILED`}`);
  process.exit(failed === 0 ? 0 : 1);
}
