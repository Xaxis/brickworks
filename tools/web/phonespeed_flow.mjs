// How soon a phone's touch is answered, and how even the frames are while a
// finger moves, in two builds at the same moment (phonespeed, 2026-11-30;
// memory same-moment-pairs).
//
//   set -a; . ./.env; set +a
//   node tools/web/relay_server.mjs 13211 --static=A_EXPORT &
//   node tools/web/relay_server.mjs 13212 --static=B_EXPORT &
//   node tools/web/phonespeed_flow.mjs --a=http://127.0.0.1:13211/app --b=http://127.0.0.1:13212/app \
//     --device=iphone|iphone430|ipad|android [--model=car|owl|orthanc] [--pairs=3] [--cuts=dense,msaa|none]
//     [--acts=first,tap,orbit,turn2,drag,putback,paint] --out=DIR
//
// Each build in its own browser, both opened together and held to each other
// at every act (two same-moment pages), each signed in to a throwaway account
// minted for the run and deleted after it. The devices:
//
//   iphone     WebKit as an iPhone, 390 x 844 at 3x, touch
//   iphone430  WebKit as an iPhone Pro Max, 430 x 932 at 3x
//   ipad       WebKit as an iPad, 820 x 1180 at 2x
//   android    Chromium as an Android phone, 360 x 780 at 3x, its CPU held
//              to a quarter (CDP Emulation.setCPUThrottlingRate)
//
// What is timed, in the page (an init script before the engine starts):
//   - every engine frame (the requestAnimationFrame callback): its length,
//     its time inside WebGL calls and how many draw calls it made; a frame
//     that drew has a fence put in after it, and when the drawing passed it
//     is kept (in software, Chromium's GPU process and WebKit's llvmpipe draw
//     behind the page: memory brickworks-swiftshader-timing);
//   - every touch event as the page was handed it (a capturing listener on
//     the window, before the engine's own on the canvas).
// An act's answer is the first frame that drew after the touch that asks
// for it: a tap's lift (the part's outline), a drag's first move (the part
// or the view moving). Its latency is from the touch to that frame's fence;
// "frames" is how many engine frames ran before it (1: the next). While a
// finger moves, the frame time is the gap between fences of frames that drew.
//
// The acts, in order, on the model (the car of 61 parts, the barn owl of
// 1,032, or Orthanc):
//   first   the first tap on a part as soon as the studio is up, from the
//           page's start: open to working, and that tap to its answer
//   tap     six taps, a part then the ground, in turn
//   orbit   one finger on the ground, turned there and back twice
//   turn2   two fingers, turned there and back twice (phonetruth's turn)
//   drag    one finger on a part, carried 60 points down and let go, then
//           Undo (the toolbar's), three times
//   putback (asked for only) a part tapped, then a finger on it carried 40
//           points down and back up to where it stood and let go, three
//           times: the pick, the lift, the put back, each answer's frame and
//           every frame of it (liftframe2)
//   paint   (asked for only) a part tapped, Colour, a swatch: the swatch's
//           answer and every frame for a second after, then Undo, three
//           times (liftframe2)
//   look    (asked for only) pictures of each side at rest, with two
//           fingers held part-way through a turn, and at rest after it
//           (DIR/<tag>-pair<n>-<side>-rest|held|after.png)
// --cuts pins FrameBudget's cuts on both sides (window.brickworksLookAsk) for
// what a cut buys; "none" pins none, as a capable device draws.
// Writes DIR/<device>-<model>.json and prints medians and b/a per pair.
import { chromium, devices, webkit } from "playwright";
import { askApp, fenced, SOFTWARE, WEBKIT_SOFTWARE } from "./browser.mjs";
import { fingersOf } from "./fingers.mjs";
import { deleteAccount, mintSession, STORAGE_KEY } from "./session.mjs";
import { randomBytes } from "node:crypto";
import { mkdirSync, writeFileSync } from "node:fs";
import { loadavg } from "node:os";
import { join, resolve } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const out = resolve(String(args.out || "shots/phonespeed"));
mkdirSync(out, { recursive: true });
const device = String(args.device || "iphone");
const model = String(args.model || "car");
const pairs = Number(args.pairs || 3);
const settleS = Number(args["settle-s"] || 20);
const acts = new Set(String(args.acts || "first,tap,orbit,turn2,drag").split(","));
const cuts = args.cuts === undefined || args.cuts === true ? null
  : String(args.cuts) === "none" ? [] : String(args.cuts).split(",");
// --whole=a,b: those sides draw the 3D whole while a finger moves too
// (FrameBudget.lightens off), to time one build both ways at once.
const whole = new Set(args.whole && args.whole !== true ? String(args.whole).split(",") : []);
const tag = `${device}-${model}${cuts ? `-cuts_${cuts.join("+") || "none"}` : ""}${whole.size ? `-whole_${[...whole].join("+")}` : ""}`;
const PARTS = { car: 61, owl: 1032, orthanc: 10101 };
const MODELS = { car: "res://models/car.ldr", owl: "res://models/barn_owl.ldr", orthanc: "models/orthanc.ldr" };
const strip = ({ defaultBrowserType, viewport, screen, ...rest }) => rest;
const DEVICES = {
  iphone: { engine: "webkit", context: { ...strip(devices["iPhone 13"]), viewport: { width: 390, height: 844 } } },
  iphone430: { engine: "webkit", context: { ...strip(devices["iPhone 14 Pro Max"]), viewport: { width: 430, height: 932 } } },
  ipad: { engine: "webkit", context: { ...strip(devices["iPad Pro 11"]), viewport: { width: 820, height: 1180 }, deviceScaleFactor: 2 } },
  android: { engine: "chromium", cpu: 4, context: { ...strip(devices["Pixel 7"]), viewport: { width: 360, height: 780 }, deviceScaleFactor: 3 } },
};
const chosen = DEVICES[device];
if (!chosen) throw new Error(`no device ${device}: ${Object.keys(DEVICES).join(", ")}`);
const builds = [["a", String(args.a)], ["b", String(args.b)]].filter(([, u]) => u && u !== "undefined");
const t0 = Date.now();
const said = (line) => console.log(`${line}  [${Math.round((Date.now() - t0) / 1000)}s, load ${loadavg()[0].toFixed(0)}]`);

// In the page before the engine: every engine frame and touch timed.
function instrument() {
  try { localStorage.setItem("ov_ignore", "1"); } catch {}
  // calls: each WebGL call's count and ms inside engine frames, for where a
  // frame's WebGL time goes (a software GL draws in the call).
  // syncs: while watch is set, the first few calls a GPU process must answer
  // before the page goes on (Chromium waits there for every draw queued),
  // each with what the frame called just before it, to say which engine step
  // asks.
  const P = { frames: [], touches: [], calls: {}, started: performance.now(), watch: false, syncs: [] };
  const SYNCS = new Set(["checkFramebufferStatus", "getParameter", "readPixels", "getError",
    "getFramebufferAttachmentParameter", "getInternalformatParameter"]);
  const trail = [];
  window.phoneSpeed = P;
  const DRAWS = new Set(["drawArrays", "drawElements", "drawArraysInstanced", "drawElementsInstanced",
    "drawRangeElements", "clear", "blitFramebuffer"]);
  let inside = false;
  let gl = 0;
  let draws = 0;
  let context = null;
  const waiting = [];
  let polling = false;
  const poll = () => {
    polling = false;
    while (waiting.length) {
      const [sync, row] = waiting[0];
      if (context.getSyncParameter(sync, context.SYNC_STATUS) !== context.SIGNALED) break;
      context.deleteSync(sync);
      row[4] = performance.now();
      waiting.shift();
    }
    if (waiting.length && !polling) { polling = true; setTimeout(poll, 2); }
  };
  const proto = WebGL2RenderingContext.prototype;
  for (const name of Object.getOwnPropertyNames(proto)) {
    const d = Object.getOwnPropertyDescriptor(proto, name);
    if (!d || typeof d.value !== "function" || name === "constructor") continue;
    const was = d.value;
    const drawing = DRAWS.has(name);
    proto[name] = function (...a) {
      if (!inside) return was.apply(this, a);
      if (drawing) { draws += 1; context = this; }
      if (P.watch) {
        const said = `${name}(${a.slice(0, 3).map((x) => (typeof x === "number" ? `0x${x.toString(16)}` : typeof x)).join(",")})`;
        if (SYNCS.has(name) && P.syncs.length < 12) P.syncs.push({ call: said, before: trail.slice(-14) });
        trail.push(said);
        if (trail.length > 40) trail.splice(0, 20);
      }
      const began = performance.now();
      try { return was.apply(this, a); } finally {
        const took = performance.now() - began;
        gl += took;
        // A blit by its sizes, from and to: which full-screen copy it is.
        const key = name === "blitFramebuffer"
          ? `blit ${Math.abs(a[2] - a[0])}x${Math.abs(a[3] - a[1])}>${Math.abs(a[6] - a[4])}x${Math.abs(a[7] - a[5])}`
          : name;
        const c = P.calls[key] || (P.calls[key] = [0, 0]);
        c[0] += 1;
        c[1] += took;
      }
    };
  }
  const timed = (callback) => (time) => {
    if (inside) { callback(time); return; }
    inside = true;
    gl = 0;
    draws = 0;
    const began = performance.now();
    try { callback(time); } finally {
      inside = false;
      // [began, ms, ms in WebGL, draw calls, fence passed]
      const row = [began, performance.now() - began, gl, draws, null];
      P.frames.push(row);
      if (P.frames.length > 30000) P.frames.splice(0, 10000);
      if (draws > 0 && context) {
        waiting.push([context.fenceSync(context.SYNC_GPU_COMMANDS_COMPLETE, 0), row]);
        context.flush();
        if (!polling) { polling = true; setTimeout(poll, 2); }
      }
    }
  };
  const real = window.requestAnimationFrame.bind(window);
  let inner = real;
  Object.defineProperty(window, "requestAnimationFrame", {
    configurable: true,
    get() { const at = inner; return (callback) => at(timed(callback)); },
    set(f) { inner = f; },
  });
  for (const type of ["touchstart", "touchmove", "touchend", "touchcancel"]) {
    window.addEventListener(type, (e) => {
      P.touches.push([type, performance.now(), e.touches.length]);
      if (P.touches.length > 20000) P.touches.splice(0, 10000);
    }, { capture: true, passive: true });
  }
}

const q = (list, p) => {
  const s = list.filter(Number.isFinite).sort((x, y) => x - y);
  return s.length ? s[Math.min(s.length - 1, Math.floor(p * s.length))] : NaN;
};
const r1 = (n) => (Number.isFinite(n) ? Math.round(n * 10) / 10 : null);
const med = (l) => q(l, 0.5);

async function open(name, url) {
  const email = `delivered+bw-phonespeed-${name}-${randomBytes(4).toString("hex")}@resend.dev`;
  const session = await mintSession(email, { age: true });
  const browser = chosen.engine === "webkit"
    ? await webkit.launch({ env: { ...process.env, ...WEBKIT_SOFTWARE } })
    : await chromium.launch({ args: SOFTWARE });
  const context = await browser.newContext(chosen.context);
  await context.addInitScript(instrument);
  await context.addInitScript(([key, value]) => {
    try { if (!localStorage.getItem(key)) localStorage.setItem(key, value); } catch {}
  }, [STORAGE_KEY, JSON.stringify(session.kept)]);
  const page = await context.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
  page.on("console", (m) => { if (/SCRIPT ERROR|USER ERROR|Aborted/i.test(m.text())) errors.push(m.text().slice(0, 240)); });
  let cdp = null;
  if (chosen.engine === "chromium") {
    cdp = await context.newCDPSession(page);
    if (chosen.cpu > 1) await cdp.send("Emulation.setCPUThrottlingRate", { rate: chosen.cpu });
  }
  const target = `${url}${url.includes("?") ? "&" : "?"}model=${MODELS[model]}`;
  const opened = Date.now();
  await page.goto(target, { waitUntil: "commit", timeout: 180000 });
  return { name, url, email, browser, context, page, cdp, errors, opened, touch: fingersOf(page, cdp) };
}

const stateOf = (side) => side.page.evaluate(() => window.brickworksState || {}).catch(() => ({}));
const controlsOf = (side) => side.page.evaluate(() => window.brickworksControls || {}).catch(() => ({}));

async function until(side, test, seconds) {
  const end = Date.now() + seconds * 1000;
  for (;;) {
    const s = await stateOf(side);
    if (test(s)) return s;
    if (Date.now() > end) return s;
    await side.page.waitForTimeout(150);
  }
}

async function working(side, ms) {
  const end = Date.now() + ms;
  for (;;) {
    const s = await side.page.evaluate(() => {
      const st = window.brickworksState || {};
      const c = window.brickworksControls || {};
      return { bricks: st.bricks || 0, awaited: st.awaited ?? -1, phone: Boolean(c.phone_parts),
        mode: st.mode, controls: st.controls };
    }).catch(() => null);
    if (s && s.awaited === 0 && s.bricks >= PARTS[model]) return s;
    if (Date.now() > end) throw new Error(`${side.name}: not working within ${ms / 1000} s (${JSON.stringify(s)})`);
    await side.page.waitForTimeout(200);
  }
}

/// The page's frames and touches since [from] (page ms).
const since = (side, from) => side.page.evaluate((t) => ({
  frames: window.phoneSpeed.frames.filter((f) => f[0] >= t - 2000),
  touches: window.phoneSpeed.touches.filter((x) => x[1] >= t),
  now: performance.now(),
}), from);

const nowIn = (side) => side.page.evaluate(() => performance.now());

/// The answer to the touch of [type] (the [nth] of that type since [from]):
/// the first frame begun after it that drew, and its fence.
function answer(data, type, nth = 0) {
  const touch = data.touches.filter((x) => x[0] === type)[nth];
  if (!touch) return { why: `no ${type} reached the page` };
  const at = touch[1];
  const after = data.frames.filter((f) => f[0] >= at);
  const drew = after.findIndex((f) => f[3] > 0);
  if (drew < 0) return { why: `no frame drew after the ${type}`, frames_after: after.length };
  const f = after[drew];
  return { at, frames: drew + 1, handed_ms: r1(f[0] + f[1] - at), drawn_ms: f[4] === null ? null : r1(f[4] - at),
    frame_ms: r1(f[1]), own_ms: r1(f[1] - f[2]) };
}

/// The frames of a finger's move, from [from] to [to] (page ms): the gaps
/// between the fences of frames that drew, and each frame's own work.
function pace(data, from, to) {
  const inside = data.frames.filter((f) => f[0] >= from && f[0] <= to);
  const drawn = inside.filter((f) => f[3] > 0 && f[4] !== null);
  const gaps = [];
  for (let i = 1; i < drawn.length; i++) gaps.push(drawn[i][4] - drawn[i - 1][4]);
  const own = inside.map((f) => f[1] - f[2]);
  return { frames: inside.length, drew: drawn.length, gap_p50: r1(q(gaps, 0.5)), gap_p95: r1(q(gaps, 0.95)),
    gap_max: r1(q(gaps, 1)), own_p50: r1(q(own, 0.5)), own_p95: r1(q(own, 0.95)), own_max: r1(q(own, 1)),
    drawn_per_s: r1(drawn.length / Math.max(0.001, (to - from) / 1000)) };
}

async function layout(side) {
  const l = await askApp(side.page, "Layout", { seconds: 20, tellings: 40 });
  return l || {};
}

async function quiet(side) {
  await fenced(side.page, 600).catch(() => {});
  await side.page.waitForTimeout(800);
  await fenced(side.page, 600).catch(() => {});
}

async function tapAt(side, at) {
  await side.touch("touchStart", [at]);
  await side.page.waitForTimeout(60);
  await side.touch("touchEnd", []);
}

/// One finger (or two, [two]) down at [at], moved [dx], [dy] over [steps]
/// moves a frame apart, and lifted.
async function sweep(side, at, dx, dy, steps, two = false) {
  const points = (x, y) => (two ? [{ x: x - 30, y }, { x: x + 30, y }] : [{ x, y }]);
  await side.touch("touchStart", points(at.x, at.y));
  for (let i = 1; i <= steps; i++) {
    await side.touch("touchMove", points(at.x + (dx * i) / steps, at.y + (dy * i) / steps));
    await side.page.waitForTimeout(16);
  }
  await side.touch("touchEnd", []);
}

function places(side, l) {
  const view = l.view || [0, 0, 390, 600];
  const middle = { x: view[0] + view[2] / 2, y: view[1] + view[3] / 2 };
  const targets = (l.targets || []).filter((t) => t.x > view[0] + 20 && t.x < view[0] + view[2] - 20
    && t.y > view[1] + 20 && t.y < view[1] + view[3] - 20);
  targets.sort((x, y) => Math.hypot(x.x - middle.x, x.y - middle.y) - Math.hypot(y.x - middle.x, y.y - middle.y));
  const part = targets[0] || null;
  // The ground: the view's foot, off every part.
  const ground = { x: view[0] + view[2] * 0.5, y: view[1] + view[3] * 0.9 };
  return { view, middle, part, ground };
}

async function actFirst(side) {
  const s = await working(side, 20 * 60 * 1000);
  const up = Date.now() - side.opened;
  const l = await layout(side);
  const p = places(side, l);
  if (!p.part) return { up_ms: up, why: "no part on the screen to tap", state: s };
  const calls = await callsOf(side);
  const from = await nowIn(side);
  await tapAt(side, p.part);
  const t = await until(side, (st) => st.selected >= 1, 60);
  await fenced(side.page, 600).catch(() => {});
  const data = await since(side, from);
  return { up_ms: up, mode: s.mode, controls: s.controls, selected: t.selected, lift: answer(data, "touchend"),
    press: answer(data, "touchstart"), tapped_after_open_ms: Date.now() - side.opened,
    calls: callsBetween(calls, await callsOf(side), 8) };
}

async function actTaps(side, p) {
  const rows = [];
  for (let n = 0; n < 6; n++) {
    await quiet(side);
    const onPart = n % 2 === 0;
    const calls = await callsOf(side);
    const from = await nowIn(side);
    await tapAt(side, onPart ? p.part : p.ground);
    const t = await until(side, (st) => (onPart ? st.selected >= 1 : st.selected === 0), 30);
    await fenced(side.page, 600).catch(() => {});
    const data = await since(side, from);
    rows.push({ on: onPart ? "part" : "ground", selected: t.selected, ...answer(data, "touchend"),
      calls: callsBetween(calls, await callsOf(side), 5) });
  }
  return rows;
}

/// The WebGL calls made inside engine frames so far, and the ones taking
/// most time between two of these.
const callsOf = (side) => side.page.evaluate(() => JSON.parse(JSON.stringify(window.phoneSpeed.calls))).catch(() => ({}));
function callsBetween(before, after, top = 8) {
  return Object.entries(after).map(([name, [n, ms]]) => [name, n - ((before[name] || [0, 0])[0]), r1(ms - ((before[name] || [0, 0])[1]))])
    .filter(([, n]) => n > 0).sort((x, y) => y[2] - x[2]).slice(0, top);
}

async function actSweep(side, p, two) {
  const rows = [];
  const at = two ? p.middle : p.ground;
  const span = Math.min(120, p.view[2] * 0.3);
  for (let n = 0; n < 2; n++) {
    for (const dx of [span, -span]) {
      await quiet(side);
      const calls = await callsOf(side);
      const first = rows.length === 0;
      if (first) await side.page.evaluate(() => { window.phoneSpeed.syncs = []; window.phoneSpeed.watch = true; }).catch(() => {});
      const from = await nowIn(side);
      await sweep(side, { x: at.x - dx / 2, y: at.y }, dx, 0, 40, two);
      const to = await nowIn(side);
      const syncs = first ? await side.page.evaluate(() => { window.phoneSpeed.watch = false; return window.phoneSpeed.syncs; }).catch(() => null) : undefined;
      await fenced(side.page, 600).catch(() => {});
      const data = await since(side, from);
      rows.push({ start: answer(data, "touchmove"), pace: pace(data, from, to),
        calls: callsBetween(calls, await callsOf(side)), ...(syncs ? { syncs } : {}) });
    }
  }
  return rows;
}

async function actDrag(side, p) {
  const rows = [];
  for (let n = 0; n < 3; n++) {
    await quiet(side);
    const l = await layout(side);
    const part = places(side, l).part;
    if (!part) { rows.push({ why: "no part on the screen" }); continue; }
    const before = await stateOf(side);
    const depth = (before.history || [0])[0];
    const from = await nowIn(side);
    await sweep(side, part, 0, 60, 30);
    const to = await nowIn(side);
    const t = await until(side, (st) => (st.history || [0])[0] > depth && !st.carrying, 30);
    await fenced(side.page, 600).catch(() => {});
    const data = await since(side, from);
    rows.push({ carried: (t.history || [0])[0] === depth + 1, start: answer(data, "touchmove"), pace: pace(data, from, to),
      lift: answer(data, "touchend") });
    // Put back.
    const c = await controlsOf(side);
    if (c.phone_undo) {
      await tapAt(side, c.phone_undo);
      await until(side, (st) => (st.history || [0])[0] === depth, 20);
    }
  }
  return rows;
}

/// A part picked, lifted and put back where it stood, three times: tapped,
/// then a finger on it carried 40 points down and back and let go. The
/// pick's answer, the lift's (the first move), every frame of the carry, the
/// put back's answer and the second after it; nothing made a step.
async function actPutBack(side) {
  const rows = [];
  for (let n = 0; n < 3; n++) {
    await quiet(side);
    const part = places(side, await layout(side)).part;
    if (!part) { rows.push({ why: "no part on the screen" }); continue; }
    const before = await stateOf(side);
    const depth = (before.history || [0])[0];
    const from = await nowIn(side);
    await tapAt(side, part);
    const picked = await until(side, (st) => st.selected >= 1, 30);
    await fenced(side.page, 600).catch(() => {});
    const lifted = await nowIn(side);
    await side.touch("touchStart", [part]);
    for (let i = 1; i <= 40; i++) {
      const y = part.y + 40 * (i <= 20 ? i / 20 : (40 - i) / 20);
      await side.touch("touchMove", [{ x: part.x, y }]);
      await side.page.waitForTimeout(16);
    }
    await side.touch("touchEnd", []);
    const let_go = await nowIn(side);
    const t = await until(side, (st) => !st.carrying, 30);
    await side.page.waitForTimeout(1000);
    await fenced(side.page, 600).catch(() => {});
    const to = await nowIn(side);
    const data = await since(side, from);
    const after = { frames: data.frames, touches: data.touches.filter((x) => x[1] >= lifted) };
    rows.push({ selected: picked.selected, kept: (t.history || [0])[0] === depth,
      pick: answer(data, "touchend"), start: answer(after, "touchmove"), pace: pace(data, lifted, let_go),
      back: answer(after, "touchend"), after: pace(data, let_go, to), whole: pace(data, from, to) });
    if ((t.history || [0])[0] > depth) {
      const c = await controlsOf(side);
      if (c.phone_undo) { await tapAt(side, c.phone_undo); await until(side, (st) => (st.history || [0])[0] === depth, 20); }
    }
  }
  return rows;
}

/// A part painted, three times: tapped, Colour, a swatch (blue, or red on a
/// blue part). The swatch's answer and every frame for a second after, then
/// Undo.
async function actPaint(side) {
  const rows = [];
  for (let n = 0; n < 3; n++) {
    await quiet(side);
    const part = places(side, await layout(side)).part;
    if (!part) { rows.push({ why: "no part on the screen" }); continue; }
    await tapAt(side, part);
    const picked = await until(side, (st) => st.selected >= 1, 30);
    if (!(picked.selected >= 1)) { rows.push({ why: "the tap picked nothing" }); continue; }
    const depth = (picked.history || [0])[0];
    let c = await controlsOf(side);
    if (!c.phone_colour) { rows.push({ why: "no Colour on the screen" }); continue; }
    await tapAt(side, c.phone_colour);
    const name = (picked.selected_colours || []).includes(1) ? "phone_swatch_4" : "phone_swatch_1";
    let swatch = null;
    for (let k = 0; k < 40 && !swatch; k++) {
      c = await controlsOf(side);
      swatch = c[name] || null;
      if (!swatch) await side.page.waitForTimeout(250);
    }
    // Cut off by the sheet's foot (clipped, the list's part that shows told
    // beside it), its middle is no swatch: brought into sight by a finger
    // first, held still before it lifts so nothing glides, and only the tap
    // timed (tabpaint: the tablet's Blue lay ten rows under the foot).
    for (let k = 0; k < 8 && swatch && swatch.clipped && swatch.list; k++) {
      const list = swatch.list;
      const below = swatch.y > list.y;
      const by = below ? -Math.min(swatch.y + swatch.h / 2 - (list.y + list.h / 2) + 12, list.h * 0.6)
        : Math.min(list.y - list.h / 2 - (swatch.y - swatch.h / 2) + 12, list.h * 0.6);
      const from = { x: list.x, y: list.y + (below ? 0.25 : -0.25) * list.h };
      await side.touch("touchStart", [from]);
      for (let i = 1; i <= 10; i++) {
        await side.touch("touchMove", [{ x: from.x, y: from.y + (by * i) / 10 }]);
        await side.page.waitForTimeout(40);
      }
      await side.page.waitForTimeout(400);
      await side.touch("touchEnd", []);
      swatch = null;
      for (let t = 0; t < 20 && !swatch; t++) {
        await side.page.waitForTimeout(250);
        swatch = (await controlsOf(side))[name] || null;
      }
    }
    if (!swatch || swatch.clipped) { rows.push({ why: `no ${name} on the screen` }); continue; }
    await quiet(side);
    const from = await nowIn(side);
    await tapAt(side, swatch);
    const t = await until(side, (st) => (st.history || [0])[0] > depth, 30);
    await side.page.waitForTimeout(1000);
    await fenced(side.page, 600).catch(() => {});
    const to = await nowIn(side);
    const data = await since(side, from);
    rows.push({ painted: (t.history || [0])[0] === depth + 1, start: answer(data, "touchend"), pace: pace(data, from, to) });
    c = await controlsOf(side);
    if (c.phone_undo && (t.history || [0])[0] > depth) {
      await tapAt(side, c.phone_undo);
      await until(side, (st) => (st.history || [0])[0] === depth, 20);
    }
    // The next part's tap selects it in this one's place, as a person's does:
    // the dock has no Select (phone.png).
  }
  return rows;
}

/// Pictures: the view at rest, and with two fingers held part-way through a
/// turn (the 3D as it is drawn while a finger moves), then let go and at
/// rest again. DIR/<tag>-pair<n>-<side>-{rest,held,after}.png.
async function actLook(side, p, n) {
  const shot = async (what) => {
    const file = join(out, `${tag}-pair${n}-${side.name}-${what}.png`);
    await side.page.screenshot({ path: file, timeout: 120000 }).catch(() => {});
    return file;
  };
  await quiet(side);
  const rest = await shot("rest");
  const at = p.middle;
  const two = (x) => [{ x: x - 30, y: at.y }, { x: x + 30, y: at.y }];
  await side.touch("touchStart", two(at.x));
  for (let i = 1; i <= 6; i++) {
    await side.touch("touchMove", two(at.x + i * 4));
    await side.page.waitForTimeout(16);
  }
  await fenced(side.page, 600).catch(() => {});
  const s = await stateOf(side);
  const held = await shot("held");
  await side.touch("touchEnd", []);
  await quiet(side);
  await side.page.waitForTimeout(500);
  const after = await shot("after");
  const t = await until(side, (st) => st.look && !st.look.moving, 10);
  return { rest, held, after, held_look: s.look || null, after_look: t.look || null };
}

async function pin(side) {
  const ask = {};
  if (cuts !== null) ask.cuts = cuts;
  if (whole.has(side.name)) ask.lighten = false;
  if (!Object.keys(ask).length) return null;
  await side.page.evaluate((a) => { window.brickworksLookAsk = a; }, ask);
  const s = await until(side, (st) => st.look && (cuts === null || st.look.pinned)
    && (!whole.has(side.name) || st.look.lightens === false), 30);
  return s.look ? { cuts: s.look.cuts, lightens: s.look.lightens } : null;
}

/// How many times the 3D was drawn lighter while a finger moved, so far
/// (null: a build without it).
const lightened = async (side) => {
  // Told at rest within a few frames of the act's end.
  await side.page.waitForTimeout(700);
  const s = await until(side, (st) => Boolean(st.look), 5);
  return s.look && s.look.lightened !== undefined ? s.look.lightened : null;
};

const results = [];
for (let n = 1; n <= pairs; n++) {
  said(`pair ${n}: ${tag}`);
  const sides = await Promise.all(builds.map(([name, url]) => open(name, url)));
  const row = { pair: n, device, model, cuts, load: loadavg()[0], sides: {} };
  for (const s of sides) row.sides[s.name] = { url: s.url };
  try {
    if (acts.has("first")) {
      const firsts = await Promise.all(sides.map((s) => actFirst(s)));
      sides.forEach((s, i) => { row.sides[s.name].first = firsts[i]; });
      said(`  first: ${sides.map((s, i) => `${s.name} up ${Math.round(firsts[i].up_ms / 100) / 10} s, tap ${firsts[i].lift?.drawn_ms ?? firsts[i].why} ms`).join("; ")}`);
    } else {
      await Promise.all(sides.map((s) => working(s, 20 * 60 * 1000)));
    }
    await Promise.all(sides.map((s) => s.page.waitForTimeout(settleS * 1000)));
    await Promise.all(sides.map((s) => s.page.evaluate(() => { window.brickworksUseControls = "full"; })));
    await Promise.all(sides.map((s) => until(s, (st) => st.controls === "full", 20)));
    const pinned = await Promise.all(sides.map((s) => pin(s)));
    const selects = await Promise.all(sides.map((s) => select(s)));
    const ls = await Promise.all(sides.map((s) => layout(s)));
    const ps = sides.map((s, i) => places(s, ls[i]));
    sides.forEach((s, i) => { row.sides[s.name].pinned = pinned[i]; row.sides[s.name].select = selects[i]; });
    const run = async (name, fn) => {
      if (!acts.has(name)) return;
      const before = await Promise.all(sides.map((s) => lightened(s)));
      const got = await Promise.all(sides.map((s, i) => fn(s, ps[i])));
      const after = await Promise.all(sides.map((s) => lightened(s)));
      sides.forEach((s, i) => {
        row.sides[s.name][name] = got[i];
        row.sides[s.name][`${name}_lightened`] = after[i] === null ? null : after[i] - before[i];
      });
      said(`  ${name}: ${sides.map((s, i) => `${s.name} ${brief(name, got[i])}${after[i] === null ? "" : ` lighter ${after[i] - before[i]}x`}`).join("; ")}`);
    };
    await run("look", (s, p) => actLook(s, p, n));
    await run("tap", actTaps);
    await run("orbit", (s, p) => actSweep(s, p, false));
    await run("turn2", (s, p) => actSweep(s, p, true));
    await run("drag", actDrag);
    await run("putback", actPutBack);
    await run("paint", actPaint);
    const looks = await Promise.all(sides.map((s) => stateOf(s)));
    sides.forEach((s, i) => { row.sides[s.name].look = looks[i].look; row.sides[s.name].errors = s.errors; });
  } catch (trouble) {
    row.threw = String(trouble.stack || trouble).slice(0, 600);
    said(`  FAIL ${row.threw}`);
  }
  row.load_after = loadavg()[0];
  results.push(row);
  await Promise.all(sides.map((s) => s.browser.close().catch(() => {})));
  for (const s of sides) await deleteAccount(s.email).catch(() => {});
  writeFileSync(join(out, `${tag}.json`), JSON.stringify(results, null, 1));
}

function brief(name, rows) {
  if (!Array.isArray(rows)) return "";
  if (name === "tap") return `lift→drawn p50 ${r1(med(rows.map((r) => r.drawn_ms)))} ms (frames ${rows.map((r) => r.frames).join(",")})`;
  const starts = rows.map((r) => r.start?.drawn_ms);
  const gaps = rows.map((r) => r.pace?.gap_p50);
  const own = rows.map((r) => r.pace?.own_p95);
  return `start p50 ${r1(med(starts))} ms, gap p50 ${r1(med(gaps))} ms, own p95 ${r1(med(own))} ms`;
}

// Across pairs: each side's median, and b over a per pair.
const pick = {
  first_up_ms: (s) => s.first?.up_ms,
  first_tap_ms: (s) => s.first?.lift?.drawn_ms,
  tap_ms: (s) => med((s.tap || []).map((r) => r.drawn_ms)),
  tap_p95_ms: (s) => q((s.tap || []).map((r) => r.drawn_ms), 0.95),
  orbit_start_ms: (s) => med((s.orbit || []).map((r) => r.start?.drawn_ms)),
  orbit_gap_p50: (s) => med((s.orbit || []).map((r) => r.pace?.gap_p50)),
  orbit_gap_p95: (s) => med((s.orbit || []).map((r) => r.pace?.gap_p95)),
  orbit_own_p95: (s) => med((s.orbit || []).map((r) => r.pace?.own_p95)),
  turn2_start_ms: (s) => med((s.turn2 || []).map((r) => r.start?.drawn_ms)),
  turn2_gap_p50: (s) => med((s.turn2 || []).map((r) => r.pace?.gap_p50)),
  turn2_gap_p95: (s) => med((s.turn2 || []).map((r) => r.pace?.gap_p95)),
  drag_start_ms: (s) => med((s.drag || []).map((r) => r.start?.drawn_ms)),
  drag_gap_p50: (s) => med((s.drag || []).map((r) => r.pace?.gap_p50)),
  drag_gap_p95: (s) => med((s.drag || []).map((r) => r.pace?.gap_p95)),
  drag_own_p95: (s) => med((s.drag || []).map((r) => r.pace?.own_p95)),
  putback_pick_ms: (s) => med((s.putback || []).map((r) => r.pick?.drawn_ms)),
  putback_lift_ms: (s) => med((s.putback || []).map((r) => r.start?.drawn_ms)),
  putback_back_ms: (s) => med((s.putback || []).map((r) => r.back?.drawn_ms)),
  putback_gap_p95: (s) => med((s.putback || []).map((r) => r.pace?.gap_p95)),
  putback_own_max: (s) => q((s.putback || []).map((r) => r.whole?.own_max), 1),
  paint_ms: (s) => med((s.paint || []).map((r) => r.start?.drawn_ms)),
  paint_own_max: (s) => q((s.paint || []).map((r) => r.pace?.own_max), 1),
};
const summary = {};
for (const [key, f] of Object.entries(pick)) {
  const a = results.map((r) => (r.sides.a ? f(r.sides.a) : NaN));
  const b = results.map((r) => (r.sides.b ? f(r.sides.b) : NaN));
  const ratios = results.map((r, i) => (Number.isFinite(a[i]) && Number.isFinite(b[i]) && a[i] > 0 ? b[i] / a[i] : NaN));
  summary[key] = { a: a.map(r1), b: b.map(r1), b_over_a: ratios.map((x) => (Number.isFinite(x) ? Math.round(x * 100) / 100 : null)),
    median_ratio: Number.isFinite(med(ratios)) ? Math.round(med(ratios) * 100) / 100 : null };
  said(`${key}: a ${summary[key].a.join(" / ")}; b ${summary[key].b.join(" / ")}; b/a ${summary[key].b_over_a.join(", ")} (median ${summary[key].median_ratio})`);
}
writeFileSync(join(out, `${tag}.summary.json`), JSON.stringify(summary, null, 1));
process.exit(results.some((r) => r.threw) ? 1 : 0);
