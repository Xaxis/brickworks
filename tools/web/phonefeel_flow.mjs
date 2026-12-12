// Does the browser take a phone's gestures from the studio (phonefeel,
// 2026-11-30)? The owner used the studio in Safari on an iPhone and found it
// "really clunky". Every gesture a person makes on the studio must be the
// studio's: a pinch turns into the model's zoom, not the page's; a finger
// held picks a part, not words of the page or Safari's callout; a tap in a
// field brings the on-screen keyboard up. Here each is counted, as a clunk a
// person meets, on the page the studio is served in:
//
//   surface   every point of a 9 x 15 grid over the screen, as the loading
//             screen stands and as the studio stands: what the browser would
//             do with a finger there. A pinch or a double tap zooms the page
//             where nothing on the way up from the element under the finger
//             forbids it (touch-action), no handler cancels it (the canvas's
//             own, Godot's, cancels every touch; the shell's guard on
//             WebKit's gesture events) and the viewport lets the page grow;
//             a finger held selects words where they can be selected, and
//             shows Safari's callout where -webkit-touch-callout allows it.
//   gestures  on Chromium as an Android phone, the browser's own gestures
//             made by CDP (Input.synthesizePinchGesture, a tap twice, a
//             finger held a second): the page's zoom, the words selected and
//             the context menus that followed, on the loading screen and on
//             the studio
//   keyboard  a tap in the parts' search, as a person brings a phone's
//             keyboard up: whether an element the browser types in has the
//             focus afterwards, and whether it took it inside the tap's own
//             touchend, which is when Safari brings the keyboard up for a
//             focus a script asks for (anything later, and no keyboard
//             comes); then the words typed reach the search (on a phone's
//             first screen, with no search shown, the model's name)
//   left      a part deleted, then the tab out of view with no frame drawn
//             after (as a hidden page has it) and a second on thrown away
//             and opened again, as a phone's browser does to a tab in the
//             background: the edit kept, or lost
//   turned    the phone turned round and back (390 x 844 <-> 844 x 390): the
//             time until the studio has laid itself out for the new shape
//   away      the studio's drawing taken by the browser while the tab was
//             away (WEBGL_lose_context, as iOS does to a tab in the
//             background): a raw alert() and a dead screen, or the studio
//             back with the model
//
//   node tools/web/phonefeel_flow.mjs --url=http://127.0.0.1:13200/app --out=DIR \
//     [--configs=android,iphone] [--steps=surface,gestures,keyboard,left,turned,away] [--label=NAME]
//
// Served by tools/web/relay_server.mjs --static=EXPORT (signed in through
// browser.mjs, as every flow is). Writes DIR/<label>-<config>.json and a
// picture of each step, DIR/<label>-<config>-<step>.png (the viewport, never
// a full page: fullpage-shot-drops-touch). Exits 0 when every config ran
// (the clunks are the finding, not a failure), 1 when the studio never came
// up; with --bar, 1 too when any clunk was counted.
import { devices } from "playwright";
import { askApp, launch, START_MS } from "./browser.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = String(args.url || "http://127.0.0.1:13200/app");
const out = resolve(String(args.out || "shots/phonefeel"));
const label = String(args.label || "run");
const STEPS = String(args.steps || "surface,gestures,keyboard,left,turned,away").split(",");
const BAR = Boolean(args.bar);
mkdirSync(out, { recursive: true });

const without = ({ defaultBrowserType, ...rest }) => rest;
const CONFIGS = {
  android: { engine: "chromium", said: "Chromium as an Android phone, 360 x 780 at 3x",
    context: { viewport: { width: 360, height: 780 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true,
      userAgent: devices["Pixel 7"].userAgent } },
  iphone: { engine: "webkit", said: "WebKit as an iPhone 13 (Safari's window)", context: without(devices["iPhone 13"]) },
};
const configs = String(args.configs || "android,iphone").split(",");
for (const name of configs) {
  if (!CONFIGS[name]) {
    console.log(`no config is named ${name}; there are ${Object.keys(CONFIGS).join(", ")}`);
    process.exit(1);
  }
}

// What the browser would do with a finger at each point of a grid, read in
// the page. A point's element is the one a touch there lands on.
function surface(grid) {
  const [cols, rows] = grid;
  const style = (e) => getComputedStyle(e);
  const guard = Boolean(window.brickworksGestureGuard);
  const viewport = (document.querySelector('meta[name="viewport"]') || {}).content || "";
  const fixedScale = /maximum-scale\s*=\s*1(\.0*)?\b/.test(viewport) || /user-scalable\s*=\s*(no|0)\b/.test(viewport);
  // Godot's canvas cancels every touch that starts on it (touchstart's
  // preventDefault, library_godot_input.js), so nothing of the browser's
  // follows a finger put down there.
  const canvas = document.getElementById("canvas");
  const cancels = (e) => e === canvas && window.Engine !== undefined && canvas.width > 0;
  function allowed(el) {
    // touch-action as WebKit works it out (Style::Adjuster's
    // computeEffectiveTouchActions, after Pointer Events 3, 9.1): from the
    // root down to the element, the values intersected, begun again at auto
    // at every element whose overflow may scroll (overflow auto or scroll,
    // whether or not it overflows now). Chromium keeps a zoom forbidden
    // across such an element, so WebKit's is the one that lets more through.
    const chain = [];
    for (let e = el; e; e = e.parentElement) chain.unshift(e);
    let pinch = true, dtap = true;
    for (const e of chain) {
      const s = style(e);
      if (/(auto|scroll)/.test(s.overflowX + " " + s.overflowY) && e !== document.documentElement && e !== document.body) {
        pinch = true; dtap = true;
      }
      const v = s.touchAction || "auto";
      if (v === "none") { pinch = false; dtap = false; }
      else if (v === "manipulation") dtap = false;
      else if (v !== "auto") { dtap = false; if (!/pinch-zoom/.test(v)) pinch = false; }
    }
    return { pinch, dtap };
  }
  function selectable(el) {
    for (let e = el; e; e = e.parentElement) {
      const s = style(e);
      const v = s.webkitUserSelect || s.userSelect || "auto";
      if (v === "none") return false;
      if (v === "text" || v === "all") break;
    }
    if (el instanceof HTMLCanvasElement || el instanceof HTMLVideoElement || el instanceof HTMLImageElement) return false;
    return (el.innerText || el.textContent || "").trim().length > 0;
  }
  function callout(el) {
    // Safari's callout: a link's, an image's or a video's (Save, Copy,
    // Share…), and the words' (Copy, Look Up…) where they can be selected.
    const s = style(el);
    if (s.webkitTouchCallout === "none") return false;
    if (el.closest("a[href]") || el instanceof HTMLImageElement || el instanceof HTMLVideoElement) return true;
    return selectable(el);
  }
  const found = { points: 0, zoom: 0, dtap: 0, select: 0, callout: 0, taken: 0, by: {} };
  for (let c = 0; c < cols; c++) {
    for (let r = 0; r < rows; r++) {
      const x = Math.round((c + 0.5) * innerWidth / cols);
      const y = Math.round((r + 0.5) * innerHeight / rows);
      const el = document.elementFromPoint(x, y);
      if (!el) continue;
      found.points++;
      const name = el.id ? `#${el.id}` : `${el.tagName.toLowerCase()}${el.className && typeof el.className === "string" ? "." + el.className.split(" ")[0] : ""}`;
      const what = [];
      if (!cancels(el)) {
        const a = allowed(el);
        if (a.pinch && !guard && !fixedScale) { found.zoom++; what.push("pinch"); }
        if (a.dtap && !guard) { found.dtap++; what.push("double tap"); }
        if (selectable(el)) { found.select++; what.push("select"); }
        if (callout(el)) { found.callout++; what.push("callout"); }
      }
      if (what.length) {
        found.taken++;
        const key = `${name}: ${what.join(", ")}`;
        found.by[key] = (found.by[key] || 0) + 1;
      }
    }
  }
  return found;
}

const loadavg = async () => (await import("node:os")).loadavg()[0].toFixed(0);

async function studioUp(page, ms = START_MS) {
  const until = Date.now() + ms;
  while (Date.now() < until) {
    const up = await page.evaluate(() => {
      const boot = document.getElementById("boot");
      const controls = window.brickworksControls || {};
      return Boolean(boot && boot.classList.contains("done") && Object.keys(controls).length > 0);
    }).catch(() => false);
    if (up) return true;
    await page.waitForTimeout(500);
  }
  return false;
}

let current = "";
async function shot(page, name) {
  await page.screenshot({ path: `${out}/${label}-${current}-${name}.png`, timeout: 60000 }).catch((e) => console.log(`  (no picture ${name}: ${e.message.split("\n")[0]})`));
}

// The page's own record of what the browser did: page zoom, the words
// selected, the context menus and the focus, kept from the start.
const RECORD = () => {
  const r = window.brickworksFeel = { contextmenus: 0, menusLetThrough: 0, selects: 0, focus: [], inTouchEnd: false };
  addEventListener("contextmenu", (e) => { r.contextmenus++; setTimeout(() => { if (!e.defaultPrevented) r.menusLetThrough++; }); }, true);
  document.addEventListener("selectstart", () => { r.selects++; }, true);
  addEventListener("touchend", () => { r.inTouchEnd = true; setTimeout(() => { r.inTouchEnd = false; }); }, true);
  addEventListener("focusin", (e) => {
    const t = e.target;
    r.focus.push({ tag: t.tagName, type: t.type || "", editable: t.matches && t.matches("input,textarea,[contenteditable]"),
      inTouchEnd: r.inTouchEnd, at: Math.round(performance.now()) });
  }, true);
};

const state = (page) => page.evaluate(() => ({
  scale: window.visualViewport ? Math.round(visualViewport.scale * 1000) / 1000 : 1,
  offset: window.visualViewport ? [Math.round(visualViewport.offsetLeft), Math.round(visualViewport.offsetTop)] : [0, 0],
  scroll: [Math.round(scrollX), Math.round(scrollY)],
  selected: String(getSelection && getSelection()).length,
  contextmenus: window.brickworksFeel.contextmenus,
  menusLetThrough: window.brickworksFeel.menusLetThrough,
  selects: window.brickworksFeel.selects,
}));

async function cdpGestures(page, cdp, where, at) {
  const rows = [];
  const reset = async () => {
    await cdp.send("Emulation.resetPageScaleFactor").catch(() => {});
    await page.evaluate(() => { getSelection().removeAllRanges(); scrollTo(0, 0); });
    await page.waitForTimeout(300);
  };
  await reset();
  const was = await state(page);
  // Two fingers spreading, the browser's own pinch.
  await cdp.send("Input.synthesizePinchGesture", { x: at.x, y: at.y, scaleFactor: 2.0, relativeSpeed: 600, gestureSourceType: "touch" });
  await page.waitForTimeout(600);
  let now = await state(page);
  rows.push({ where, gesture: "pinch", taken: now.scale > was.scale * 1.01, said: `page zoom ${was.scale} -> ${now.scale}` });
  await shot(page, `${where}-pinch`);
  await reset();
  // A tap twice, as Safari zooms on.
  await cdp.send("Input.synthesizeTapGesture", { x: at.x, y: at.y, duration: 40, tapCount: 2, gestureSourceType: "touch" });
  await page.waitForTimeout(800);
  now = await state(page);
  rows.push({ where, gesture: "double tap", taken: now.scale > was.scale * 1.01, said: `page zoom ${was.scale} -> ${now.scale}` });
  await reset();
  // A finger held a second.
  const before = await state(page);
  await cdp.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x: at.x, y: at.y, id: 1, radiusX: 4, radiusY: 4, force: 1 }] });
  await page.waitForTimeout(1100);
  const held = await state(page);
  await cdp.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
  await page.waitForTimeout(600);
  now = await state(page);
  const menus = now.menusLetThrough - before.menusLetThrough;
  const selected = Math.max(held.selected, now.selected);
  rows.push({ where, gesture: "held", taken: menus > 0 || selected > 0,
    said: `${selected} characters selected, ${menus} context menus let through (${now.contextmenus - before.contextmenus} asked)` });
  await shot(page, `${where}-held`);
  await reset();
  // A finger pulled down from the top, as pull to refresh and the rubber band
  // start, and across from the left edge, as a swipe back does.
  for (const [gesture, from, dx, dy] of [["pull down", { x: at.x, y: 60 }, 0, 400], ["from the edge", { x: 3, y: at.y }, -300, 0]]) {
    const b = await state(page);
    const navigations = await page.evaluate(() => history.length);
    await cdp.send("Input.synthesizeScrollGesture", { x: from.x, y: from.y, xDistance: dx, yDistance: dy, speed: 1200, gestureSourceType: "touch", preventFling: true });
    await page.waitForTimeout(600);
    const a = await state(page);
    const moved = a.scroll[0] !== b.scroll[0] || a.scroll[1] !== b.scroll[1] || a.offset[0] !== b.offset[0] || a.offset[1] !== b.offset[1];
    rows.push({ where, gesture, taken: moved || (await page.evaluate(() => history.length)) !== navigations,
      said: `scroll ${b.scroll} -> ${a.scroll}, visual offset ${b.offset} -> ${a.offset}` });
    await reset();
  }
  return rows;
}

// The parts' search, or any field the studio says is on the screen, tapped.
async function keyboard(page, cdp) {
  const names = await page.evaluate(() => Object.keys(window.brickworksControls || {}));
  // The parts' search where it shows; on a phone's first screen, the
  // model's name in the header.
  const field = ["search", "bin_search", "parts_search", "simple_search"].find((n) => names.includes(n))
    || names.find((n) => /search/.test(n)) || ["model_name"].find((n) => names.includes(n));
  if (!field) return { field: null, said: `no field on the screen (controls: ${names.slice(0, 40).join(", ")})`, clunk: 1 };
  const at = (await page.evaluate((n) => window.brickworksControls[n], field));
  const before = await page.evaluate(() => window.brickworksFeel.focus.length);
  await page.touchscreen.tap(at.x, at.y);
  await page.waitForTimeout(1500);
  const after = await page.evaluate(() => {
    const a = document.activeElement;
    return { tag: a ? a.tagName : "", editable: Boolean(a && a.matches("input,textarea,[contenteditable]")),
      focus: window.brickworksFeel.focus };
  });
  const focused = after.focus.slice(before);
  const keyed = focused.find((f) => f.editable);
  const inGesture = Boolean(keyed && keyed.inTouchEnd);
  // What the page's element holds after the tap: the field's words and
  // selection as the studio told them (the model's name selects all its
  // words on a tap, model_bar.gd's select_all_on_focus, so a new name
  // typed replaces the old one, as it does with a computer's keyboard).
  const tapped = await page.evaluate(() => (window.brickworksKeyboard ? window.brickworksKeyboard.state() : null));
  const selectsAll = field === "model_name";
  await shot(page, "keyboard-tapped");
  // The words, typed as a phone's keyboard types them into what has focus.
  // (On a build without an element to type in, the keys reach the canvas,
  // which a desktop's keyboard types into and a phone has none to type
  // with: there the words arriving prove nothing.)
  // A field's words before, so what is typed is told from what was there
  // (a search's words "2x4" once typed; the model's name "Car", all
  // selected by the tap, "2x4").
  const had = new Set(((await askApp(page, "Words", { seconds: 15 })) || []).map(String));
  await page.keyboard.type("2x4", { delay: 60 });
  await page.waitForTimeout(1500);
  const words = (await askApp(page, "Words", { seconds: 15 })) || [];
  const typed = words.map(String).filter((w) => w.includes("2x4") && !had.has(w));
  // A field that selected its words on the tap has them replaced.
  const reached = selectsAll ? typed.includes("2x4") : typed.length > 0;
  await shot(page, "keyboard-typed");
  // Put away, as Safari's Done does: the element let go.
  await page.evaluate(() => { if (document.activeElement && document.activeElement !== document.body) document.activeElement.blur(); });
  await page.waitForTimeout(800);
  const gone = await page.evaluate(() => (window.brickworksKeyboard ? window.brickworksKeyboard.state() : null));
  // What the page took the device for: the page's element to type in is
  // used only where a finger is the pointer (as on a phone, an iPad with no
  // trackpad), so a browser that says otherwise never runs it.
  const pointer = await page.evaluate(() => ({
    coarse: matchMedia("(pointer: coarse)").matches,
    anyFine: matchMedia("(any-pointer: fine)").matches,
    wanted: Boolean(window.brickworksKeyboard && window.brickworksKeyboard.wanted()),
  }));
  const asTyped = typed.length ? `reads "${typed[0]}" in ${field}` : `is not in ${field}`;
  return { field, at, active: after.tag, editable: after.editable, inGesture, focused, tapped, selectsAll, reached, typed, gone, pointer,
    said: after.editable
      ? `a ${after.tag.toLowerCase()} has the focus, taken ${inGesture ? "inside" : "after"} the tap's touchend; "2x4" typed ${asTyped}`
        + (selectsAll && !reached && typed.length ? " (the name's words, selected by the tap, were not replaced)" : "")
      : `the ${after.tag.toLowerCase() || "page"} has the focus: no element a phone types in, so no keyboard comes up`,
    clunk: after.editable && inGesture && reached ? 0 : 1 };
}

// A part tapped and deleted, as a person edits: brickworksLayout's targets
// say where parts are. The bricks before and after, or null when none went.
async function deleteOne(page) {
  const bricks = () => page.evaluate(() => (window.brickworksState || {}).bricks ?? null);
  const selected = () => page.evaluate(() => (window.brickworksState || {}).selected ?? 0);
  const was = await bricks();
  const layout = await askApp(page, "Layout", { seconds: 15 });
  for (const target of ((layout && layout.targets) || []).slice(0, 6)) {
    await page.touchscreen.tap(target.x, target.y);
    await page.waitForTimeout(900);
    if ((await selected()) < 1) continue;
    // A phone's Delete in its bar, as a person deletes there; the key
    // where there is no such bar.
    const bar = await page.evaluate(() => (window.brickworksControls || {}).phone_delete || null);
    if (bar) await page.touchscreen.tap(bar.x, bar.y);
    else await page.evaluate(() => {
      const canvas = document.getElementById("canvas");
      for (const type of ["keydown", "keyup"]) canvas.dispatchEvent(new KeyboardEvent(type, { key: "Delete", code: "Delete", keyCode: 46, bubbles: true }));
    });
    for (let n = 0; n < 20; n++) {
      await page.waitForTimeout(150);
      const now = await bricks();
      if (now === was - 1) return { was, now };
    }
  }
  return null;
}

// Out of view a moment after an edit, as a person switching apps is, then
// the tab taken away and opened again, as iOS does to a tab in the
// background (its sessionStorage kept, so the same tab's model). The page
// is told it is hidden as the browser tells it (document.hidden and
// visibilitychange), half a second goes, and it is reloaded: a hidden page
// draws no frames, so an autosave waiting for its 2.5 s of calm is not
// written by then, here or on a phone.
async function left(page) {
  const edit = await deleteOne(page);
  if (!edit) return { made: false, said: "no part could be tapped and deleted to leave with", clunk: 0 };
  // Out of view as a phone has it: the page told it is hidden, and no frame
  // drawn after (a hidden page gets none, so nothing the engine leaves to
  // its next frame happens: it writes its files to the browser's storage
  // there). A second on, as a phone's browser lets a hidden page's timers
  // and storage finish before it may throw the tab away, the tab is thrown
  // away and opened again.
  await page.evaluate(() => {
    window.requestAnimationFrame = () => 0;
    Object.defineProperty(document, "hidden", { configurable: true, get: () => true });
    Object.defineProperty(document, "visibilityState", { configurable: true, get: () => "hidden" });
    document.dispatchEvent(new Event("visibilitychange"));
  });
  await page.waitForTimeout(1000);
  const unstored = await page.evaluate(() => (window.brickworksUnstored ? window.brickworksUnstored() : -1));
  // The page's "leave this page?" (unstored writes) answered Leave, as a
  // discarded tab never asks.
  const leave = (d) => { d.accept().catch(() => {}); };
  page.on("dialog", leave);
  await page.reload({ waitUntil: "domcontentloaded", timeout: 120000 });
  page.off("dialog", leave);
  const back = await studioUp(page);
  for (let n = 0; n < 60; n++) {
    if (((await page.evaluate(() => (window.brickworksState || {}).awaited ?? 1).catch(() => 1))) === 0) break;
    await page.waitForTimeout(500);
  }
  const bricks = await page.evaluate(() => (window.brickworksState || {}).bricks ?? null).catch(() => null);
  await shot(page, "left-back");
  const kept = bricks === edit.now;
  return { made: true, ...edit, unstored_at_leaving: unstored, back, bricks,
    said: `a part deleted (${edit.was} -> ${edit.now}), out of view 1 s with no frame drawn, the tab thrown away and opened again: ${bricks} parts (${kept ? "the edit kept" : "the edit lost"})`,
    clunk: back && kept ? 0 : 1 };
}

async function turned(page, context) {
  const size = page.viewportSize();
  const rows = [];
  for (const [w, h] of [[size.height, size.width], [size.width, size.height]]) {
    const was = await page.evaluate(() => JSON.stringify(window.brickworksControls || {}));
    const t0 = Date.now();
    await page.setViewportSize({ width: w, height: h });
    let laid = -1;
    for (let n = 0; n < 120; n++) {
      const now = await page.evaluate(([cw, ch]) => {
        const c = document.getElementById("canvas");
        return { canvas: c ? [Math.round(c.getBoundingClientRect().width), Math.round(c.getBoundingClientRect().height)] : [0, 0],
          told: JSON.stringify(window.brickworksControls || {}) };
      }, [w, h]);
      if (now.canvas[0] === w && now.canvas[1] === h && now.told !== was) { laid = Date.now() - t0; break; }
      await page.waitForTimeout(100);
    }
    await shot(page, `turned-${w}x${h}`);
    rows.push({ size: `${w}x${h}`, laid_ms: laid });
  }
  return rows;
}

async function away(page) {
  const dialogs = [];
  // An alert is counted; the page's own "leave this page?" before a reload
  // is answered Leave, as a person whose studio is coming back would.
  const onDialog = (d) => {
    if (d.type() === "beforeunload") { d.accept().catch(() => {}); return; }
    dialogs.push(d.message());
    d.dismiss().catch(() => {});
  };
  page.on("dialog", onDialog);
  const was = await page.evaluate(() => (window.brickworksState || {}).bricks ?? null).catch(() => null);
  const lost = await page.evaluate(() => {
    const c = document.getElementById("canvas");
    const gl = c && (c.getContext("webgl2") || c.getContext("webgl"));
    const ext = gl && gl.getExtension("WEBGL_lose_context");
    if (!ext) return false;
    ext.loseContext();
    return true;
  });
  if (!lost) { page.off("dialog", onDialog); return { lost: false, said: "the canvas has no WEBGL_lose_context to take its drawing away" }; }
  await page.waitForTimeout(3000);
  await shot(page, "away-lost");
  // Back: the studio up again, drawing (a canvas whose context is not lost),
  // with the model as it was, within the start's time. A studio whose
  // drawing is lost still says it is up (its controls told, the loading
  // screen gone), so that alone is not back.
  const t0 = Date.now();
  let back = false;
  while (Date.now() - t0 < 180000) {
    const now = await page.evaluate(() => {
      const c = document.getElementById("canvas");
      const gl = c && c.getContext("webgl2");
      const boot = document.getElementById("boot");
      return Boolean(gl && !gl.isContextLost() && boot && boot.classList.contains("done")
        && Object.keys(window.brickworksControls || {}).length > 0);
    }).catch(() => false);
    if (now) { back = true; break; }
    await page.waitForTimeout(500);
  }
  for (let n = 0; back && n < 60; n++) {
    if (((await page.evaluate(() => (window.brickworksState || {}).awaited ?? 1).catch(() => 1))) === 0) break;
    await page.waitForTimeout(500);
  }
  const bricks = await page.evaluate(() => (window.brickworksState || {}).bricks ?? null).catch(() => null);
  await shot(page, "away-back");
  page.off("dialog", onDialog);
  const kept = bricks === was;
  return { lost, dialogs, back, back_s: back ? Math.round((Date.now() - t0) / 100) / 10 : null, was, bricks,
    said: `${dialogs.length ? `alert "${dialogs[0]}"` : "no alert"}; ${back ? `the studio came back drawing, ${bricks} parts of ${was}` : "the studio never drew again"}`,
    clunk: (dialogs.length ? 1 : 0) + (back && kept ? 0 : 1) };
}

const summary = { url, label, at: new Date().toISOString(), configs: {} };
let failed = false;
let clunks = 0;
for (const name of configs) {
  const config = CONFIGS[name];
  current = name;
  console.log(`== ${label} ${name}: ${config.said} (load ${await loadavg()})`);
  const browser = await launch({ quiet: true, engine: config.engine });
  const context = await browser.newContext(config.context);
  await context.addInitScript(RECORD);
  const page = await context.newPage();
  const cdp = config.engine === "chromium" ? await context.newCDPSession(page) : null;
  const result = { said: config.said, rows: [], surface: {} };
  // The loading screen held while it is measured, as a phone's first visit
  // stands on it for most of a minute: the engine's files kept back until
  // then. A return visit with the engine cached is on it for a second, and
  // measured then it was the studio coming up behind it.
  let release = () => {};
  const held = new Promise((done) => { release = done; });
  const engineFile = /\.(wasm|pck)(\?|$)/;
  await page.route(engineFile, async (route) => { await held; await route.continue().catch(() => {}); });
  try {
    await page.goto(url, { waitUntil: "domcontentloaded", timeout: 120000 });
    await page.waitForSelector("#boot", { timeout: 60000 });
    await page.waitForTimeout(1500);
    if (STEPS.includes("surface")) {
      result.surface.boot = await page.evaluate(surface, [9, 15]);
      await shot(page, "boot");
    }
    if (cdp && STEPS.includes("gestures")) {
      result.rows.push(...await cdpGestures(page, cdp, "boot", { x: 180, y: 360 }));
    }
    release();
    await page.unroute(engineFile).catch(() => {});
    const up = await studioUp(page);
    if (!up) {
      console.log("  FAIL  the studio never came up");
      failed = true;
      await shot(page, "never-up");
      continue;
    }
    await page.waitForTimeout(3000);
    if (STEPS.includes("surface")) {
      result.surface.studio = await page.evaluate(surface, [9, 15]);
      await shot(page, "studio");
    }
    if (cdp && STEPS.includes("gestures")) {
      const vp = page.viewportSize();
      result.rows.push(...await cdpGestures(page, cdp, "studio", { x: Math.round(vp.width / 2), y: Math.round(vp.height * 0.4) }));
    }
    if (STEPS.includes("keyboard")) result.keyboard = await keyboard(page, cdp);
    if (STEPS.includes("left")) result.left = await left(page);
    if (STEPS.includes("turned")) result.turned = await turned(page, context);
    if (STEPS.includes("away")) result.away = await away(page);
  } catch (e) {
    console.log(`  FAIL  ${name} could not run: ${e.message.split("\n")[0]}`);
    failed = true;
  } finally {
    await browser.close().catch(() => {});
  }
  // The clunks: each point of the screen the browser takes, each gesture it
  // took, the keyboard that never came, the alert and the dead screen.
  const counted = {};
  for (const [where, s] of Object.entries(result.surface)) {
    counted[`${where}: points the browser takes (of ${s.points})`] = s.taken;
    console.log(`  ${where}: ${s.taken} of ${s.points} points taken by the browser (pinch ${s.zoom}, double tap ${s.dtap}, select ${s.select}, callout ${s.callout})`);
    for (const [k, v] of Object.entries(s.by)) console.log(`        ${v} x ${k}`);
  }
  for (const row of result.rows) {
    counted[`${row.where}: ${row.gesture}`] = row.taken ? 1 : 0;
    console.log(`  ${row.taken ? "TAKEN" : "ok   "} ${row.where} ${row.gesture}: ${row.said}`);
  }
  if (result.keyboard) {
    counted["keyboard: a tap in the search"] = result.keyboard.clunk;
    console.log(`  ${result.keyboard.clunk ? "CLUNK" : "ok   "} keyboard (${result.keyboard.field}): ${result.keyboard.said}`);
  }
  if (result.left) {
    counted["left: an edit, then out of view and reloaded"] = result.left.clunk;
    console.log(`  ${result.left.clunk ? "CLUNK" : "ok   "} left: ${result.left.said}`);
  }
  if (result.turned) for (const t of result.turned) console.log(`  turned to ${t.size}: laid out in ${t.laid_ms < 0 ? "never (12 s)" : `${t.laid_ms} ms`}`);
  if (result.away) {
    counted["away: drawing taken"] = result.away.clunk || 0;
    console.log(`  ${result.away.clunk ? "CLUNK" : "ok   "} away: ${result.away.said}${result.away.back_s != null ? ` in ${result.away.back_s} s` : ""}`);
  }
  result.counted = counted;
  result.clunks = Object.values(counted).reduce((a, b) => a + b, 0);
  clunks += result.clunks;
  console.log(`  ${name}: ${result.clunks} clunks`);
  summary.configs[name] = result;
  writeFileSync(`${out}/${label}-${name}.json`, JSON.stringify(result, null, 2));
}
writeFileSync(`${out}/${label}.json`, JSON.stringify(summary, null, 2));
console.log(`${label}: ${clunks} clunks in all`);
process.exit(failed || (BAR && clunks > 0) ? 1 : 0);
