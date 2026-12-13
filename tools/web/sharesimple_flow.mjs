// Simple's Share and Ask the builders' box in real browsers (sharesimple,
// 2026-11-29, docs/APP_UX12.md unit 5; the studio's half, publishing and
// asking with every value compared, is src/dev/sharesimple_probe.gd):
//
//   BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/sharesimple_flow.mjs --url=<preview>/app --out=DIR
//
// At 1280 x 800 in Chromium by the mouse, at 390 x 664 in WebKit by a finger
// (an iPhone's Safari, three device pixels to the point) and at 820 x 1180
// in Chromium by a finger (a tablet), as the checks' test account: a set's
// own version opened in the studio (?new=1&library=omr-346-2, a set page's
// link, in a person's browser), Simple chosen by the top bar's switch
// (controls_simple, pressed where drawn), Simple's own Share pressed:
//
//   1. the panel is Simple's, with 5 controls or fewer besides More options
//      (the walk counted 14), every one on the screen;
//   2. More options: Ask the builders' box is empty, the step's question
//      its hint (window.brickworksShare.panel.ask.hint): "How should I build
//      this?" for the whole model as a set opens, "… step N?" on a step
//      (sharesimple_probe follows the steps for that one);
//   3. the box pressed at its left, middle and right, a question typed: the
//      app's box holds it whole, read before anything is sent (the walk read
//      it after Ask, when a sent question has emptied the box).
//
// Nothing is published or asked: the deployment's database is the live one.
// Pictures go to --out, <engine>_<size>_<n>_<what>.png. Prints "sharesimple:
// all ok", and exits 1 on any FAIL.
//
// What the page heard round the tap on Share goes to --out too, as
// <engine>_<size>_share_tap.json, and its gist to the log: where the tap
// went and the place the app told for Share at that moment, every telling
// of Share's place round it, the touches the page heard and on what, and
// the app's own log of its frames and the inputs it heard
// (window.brickworksWakeTrace, Wake). A tap on Share opened nothing in 3 of
// 14 runs at webkit_390 on a loaded box, and left no record of why (rel-m372).
import { caughtUpPicture, clickStill, framesDrawn, launch, START_MS } from "./browser.mjs";
import { fingersOf } from "./fingers.mjs";
import { mkdirSync, writeFileSync } from "node:fs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
if (!args.url) {
  console.error("sharesimple_flow: --url=<deployment>/app");
  process.exit(2);
}
const app = String(args.url).replace(/\/+$/, "").replace(/\/app$/, "") + "/app";
if (/^(?:www\.)?brickworks\.diy$/.test(new URL(app).host)) {
  console.error("sharesimple_flow: never on brickworks.diy");
  process.exit(2);
}
const bypass = String(args.bypass || process.env.BW_BYPASS || "");
const withBypass = (address) => bypass
  ? `${address}${address.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`
  : address;
const out = String(args.out || "shots/sharesimple");
mkdirSync(out, { recursive: true });
const TYPED = "Why does the tower lean to the left?";
const IPHONE = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) "
  + "Version/18.0 Mobile/15E148 Safari/604.1";
const WAYS = [
  { engine: "chromium", width: 1280, height: 800, ratio: 1, touch: false },
  { engine: "webkit", width: 390, height: 664, ratio: 3, touch: true, agent: IPHONE },
  { engine: "chromium", width: 820, height: 1180, ratio: 2, touch: true },
].filter((way) => !args.only || String(args.only).split(",").includes(`${way.engine}_${way.width}`));

let failed = 0;
const t0 = Date.now();
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  if (!ok) failed += 1;
  return ok;
};
const say = (what) => console.log(`  --    ${what}`);

// Kept by the page from its start: every touch, pointer and click it hears
// (in its capture phase, before the canvas's own listeners) with what it
// landed on, and each place the app tells for Share (a setter on
// brickworksControls, which the app sets whole at each telling). And the
// app's own log, which it keeps only when the page made it an array first.
function hearTheTap() {
  window.brickworksWakeTrace = [];
  const heard = { touches: [], tellings: [] };
  window.sharesimpleHeard = heard;
  const on = (target) => !target ? "" : `${String(target.tagName || "").toLowerCase()}`
    + `${target.id ? `#${target.id}` : ""}${typeof target.className === "string" && target.className
      ? `.${target.className.trim().split(/\s+/).join(".")}` : ""}`;
  for (const type of ["touchstart", "touchend", "touchcancel", "pointerdown", "pointerup", "mousedown",
    "mouseup", "click"]) {
    window.addEventListener(type, (e) => {
      const at = e.changedTouches && e.changedTouches.length ? e.changedTouches[0] : e;
      heard.touches.push({ t: Math.round(performance.now()), type, x: Math.round(at.clientX),
        y: Math.round(at.clientY), on: on(e.target), stamp: Math.round(e.timeStamp) });
    }, { capture: true, passive: true });
  }
  let told;
  Object.defineProperty(window, "brickworksControls", { configurable: true, enumerable: true,
    get: () => told,
    set: (value) => {
      told = value;
      const share = value && value.simple_share;
      heard.tellings.push({ t: Math.round(performance.now()),
        share: share ? [share.x, share.y, share.w, share.h] : null });
    } });
}

// The record of a tap on Share made from [page]'s log between [from] and
// [to] (the page's clock, ms): the tap, the tellings and touches round it,
// the app's frames and what it heard, and its gist in a line.
async function tapRecord(page, tapped, from, to, opened) {
  const got = await page.evaluate(() => ({ heard: window.sharesimpleHeard || { touches: [], tellings: [] },
    trace: window.brickworksWakeTrace || [], now: performance.now() })).catch(() => null);
  if (!got) return { gist: "the page did not answer", record: { tapped } };
  const near = (t) => t >= from - 5000 && t <= to + 1000;
  const tellings = got.heard.tellings.filter((one) => near(one.t));
  const touches = got.heard.touches.filter((one) => near(one.t));
  const trace = got.trace.filter((one) => near(one[0]))
    .map(([t, frame, drawn, what]) => ({ t: Math.round(t), frame, drawn, what }));
  const frames = trace.filter((one) => one.what === "frame");
  const gaps = frames.slice(1).map((one, n) => ({ at: frames[n].t, ms: one.t - frames[n].t }));
  const after = gaps.filter((one) => one.at >= tapped.t - 2000 && one.at <= tapped.t + 3000);
  const longest = after.reduce((most, one) => Math.max(most, one.ms), 0);
  const inputs = trace.filter((one) => /input/.test(one.what) && one.t >= tapped.t - 500);
  const said = trace.filter((one) => /^TRACE (moved|press at)/.test(one.what)
    && one.t >= tapped.t - 3000 && one.t <= tapped.t + 3000);
  // The place told at the tap: the last telling before it.
  const before = tellings.filter((one) => one.t <= tapped.t).pop() || null;
  const first = touches.find((one) => one.t >= tapped.t - 50 && /touchstart|mousedown|pointerdown/.test(one.type));
  const inside = (rect, x, y) => rect && Math.abs(rect[0] - x) <= rect[2] / 2 && Math.abs(rect[1] - y) <= rect[3] / 2;
  const movedAfter = tellings.filter((one) => one.t > tapped.t && one.share
    && (!before || !before.share || one.share[0] !== before.share[0] || one.share[1] !== before.share[1]));
  const gist = `Share tapped at ${tapped.x}, ${tapped.y}`
    + ` (told ${before && before.share ? `${before.share.join(", ")} at ${tapped.t - before.t} ms before` : "nowhere"});`
    + ` the page heard ${first ? `${first.type} at ${first.x}, ${first.y} on ${first.on || "nothing"},`
      + ` ${first.t - tapped.t} ms after` : "no touch"};`
    + ` the app heard ${inputs.length ? inputs.map((one) => `${one.what.replace(/^(all|again) input /, "")}`
      + ` (frame ${one.frame}, +${one.t - tapped.t} ms)`).slice(0, 4).join(", ") : "nothing"};`
    + ` longest frame round it ${longest} ms;`
    // What the app said of its own controls round the tap (SimpleLayer: a
    // move drawn, a press given to the control that stood there).
    + `${said.length ? ` the app said: ${said.map((one) => `${one.what.replace(/^TRACE /, "")}`
      + ` (${one.t - tapped.t >= 0 ? "+" : ""}${one.t - tapped.t} ms)`).join("; ")};` : ""}`
    + ` Share told elsewhere after: ${movedAfter.length ? movedAfter.slice(0, 2).map((one) =>
      `${one.share.join(", ")} at +${one.t - tapped.t} ms`).join("; ") : "no"};`
    + ` ${opened ? `opened +${opened - tapped.t} ms` : "opened nothing"}`
    + `${first && before && before.share && !inside(before.share, first.x, first.y) ? " (the touch was off Share's told place)" : ""}`;
  return { gist, record: { tapped, opened: opened ? opened - tapped.t : null, told: before, tellings, touches,
    trace, frameGaps: after } };
}

for (const way of WAYS) {
  const tag = `${way.engine}_${way.width}`;
  console.log(`\n${way.width} x ${way.height} in ${way.engine}, by ${way.touch ? "a finger" : "the mouse"}`);
  const browser = await launch({ engine: way.engine });
  try {
    const context = await browser.newContext({ viewport: { width: way.width, height: way.height },
      deviceScaleFactor: way.ratio, isMobile: way.touch, hasTouch: way.touch,
      ...(way.agent ? { userAgent: way.agent } : {}) });
    await context.addInitScript(hearTheTap);
    const page = await context.newPage();
    const errors = [];
    page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
    page.on("console", (m) => {
      if (/SCRIPT ERROR|Parse Error|USER ERROR/.test(m.text())) errors.push(m.text().slice(0, 300));
    });
    let shot = 0;
    const picture = async (what) => {
      shot += 1;
      await caughtUpPicture(page, { path: `${out}/${tag}_${String(shot).padStart(2, "0")}_${what}.png`, timeout: START_MS })
        .catch(() => {});
    };
    const read = (expression) => page.evaluate(expression).catch(() => null);
    const state = async () => (await read(() => window.brickworksState || {})) || {};
    const controls = async () => (await read(() => window.brickworksControls || {})) || {};
    const panel = async () => (await read(() => window.brickworksShare?.panel || {})) || {};
    const until = async (test, seconds = 30) => {
      for (let n = 0; n < seconds * 2; n++) {
        const now = await test();
        if (now) return now;
        await page.waitForTimeout(500);
      }
      return null;
    };
    const where = (name, seconds = 30) => until(async () => (await controls())[name] || null, seconds);
    const tapAt = async (at) => {
      if (way.touch) await page.touchscreen.tap(at.x, at.y);
      else await page.mouse.click(at.x, at.y);
      await page.waitForTimeout(700);
    };
    const press = async (name, seconds = 30) => Boolean(await clickStill(page, name,
      { find: (n) => where(n, seconds), optional: true, act: tapAt }));

    await page.goto(withBypass(`${app}?new=1&library=omr-346-2`), { waitUntil: "domcontentloaded", timeout: 120000 });
    const opened = await until(async () => ((await state()).bricks || 0) > 100 && (await state()), 240);
    check(`the set's own version in the studio (${opened ? opened.bricks : 0} parts)`, Boolean(opened));
    if (!opened) continue;
    await framesDrawn(page, 3);
    // Simple chosen as a person chooses it: the top bar's Simple | Full, Simple pressed where it is drawn
    // (AppHeader.controls_switch, named controls_simple on a desk and on a phone), never the page's own hook.
    // A phone's or a tablet's bar keeps the switch only where it leaves the name its room; otherwise Simple is
    // a tile of More (PhoneShell._share_top, _fill_tiles: phone_tile_simple_mode).
    let switched = await press("controls_simple", way.touch ? 15 : 60);
    if (!switched && way.touch && await press("phone_more", 30)) {
      // More comes up at its half stop with Simple's tile under the list's foot (told clipped): a finger drags the
      // list up by it first, on the list's own column, and taps it once the app tells it whole.
      const finger = fingersOf(page, way.engine === "chromium" ? await page.context().newCDPSession(page) : null);
      for (let n = 0; n < 4; n++) {
        const at = await where("phone_tile_simple_mode", 15);
        if (!at || !at.clipped || !at.list) break;
        const list = at.list;
        const from = { x: list.x, y: list.y + list.h * 0.3 };
        const by = Math.min(at.y + at.h / 2 - (list.y + list.h / 2) + 16, list.h * 0.6);
        await finger("touchStart", [from]);
        for (let k = 1; k <= 10; k++) {
          await finger("touchMove", [{ x: from.x, y: from.y - (by * k) / 10 }]);
          await page.waitForTimeout(40);
        }
        await page.waitForTimeout(400);
        await finger("touchEnd", []);
        await page.waitForTimeout(800);
      }
      switched = await press("phone_tile_simple_mode", 30);
    }
    const simple = await until(async () => (await state()).controls === "simple" && (await state()), 60);
    check(`Simple chosen by its switch on the top bar (pressed ${switched}), the model kept (${simple ? simple.bricks : 0} parts)`,
      switched && Boolean(simple && simple.bricks > 100));
    let tapped = null;
    const shareAt = await clickStill(page, "simple_share", { find: (n) => where(n, 60), optional: true,
      act: async (at) => {
        tapped = { x: at.x, y: at.y, w: at.w, h: at.h, t: Math.round(await page.evaluate(() => performance.now())) };
        await tapAt(at);
      } });
    if (!shareAt) {
      check("Simple's own Share is on the screen", false);
      continue;
    }
    let shownAt = 0;
    const shown = await until(async () => {
      const p = await panel();
      if (p.simple && (p.shown || []).length) {
        shownAt = Math.round(await page.evaluate(() => performance.now()).catch(() => 0));
        return p;
      }
      return null;
    }, 30);
    const tap = await tapRecord(page, tapped, tapped.t, tapped.t + 30000, shownAt);
    writeFileSync(`${out}/${tag}_share_tap.json`, JSON.stringify(tap.record, null, 1));
    say(tap.gist);
    const few = shown ? shown.shown : [];
    // The panel says its controls in the telling it shows them, and the page
    // is told a control's place only once it stood still since the telling
    // before (Main._page_places): read at once, every one was missing, at
    // 1280 as at 390, as often as the load let a telling pass (rel-m372).
    const all = (await until(async () => {
      const now = await controls();
      return few.every((name) => now[name]) && now.share_more ? now : null;
    }, 15)) || (await controls());
    await picture("simple_share");
    check(`Simple's Share: ${few.length} controls before More options (${few.join(", ")})`,
      Boolean(shown) && few.length > 0 && few.length <= 5 && Boolean(all.share_more));
    const off = few.filter((name) => {
      const at = all[name];
      return !at || at.x - at.w / 2 < -1 || at.y - at.h / 2 < -1 || at.x + at.w / 2 > way.width + 1
        || at.y + at.h / 2 > way.height + 1;
    });
    check(`every one on the screen${off.length ? ` (off: ${off.join(", ")})` : ""}`, off.length === 0);

    if (!(await press("share_more"))) {
      check("More options is there to press", false);
      continue;
    }
    const box = await where("share_question", 20);
    const asked = (await panel()).ask || {};
    await picture("more_options");
    check(`More options: the box empty ("${asked.question || ""}"), "${asked.hint || ""}" its hint`,
      Boolean(box) && (asked.question || "") === "" && /^How should I build (this|step \d+)\?$/.test(asked.hint || ""));
    if (!box) continue;
    // The box tapped where it shows, brought into sight first as a person
    // brings it (clickStill: a finger up the list on a phone, the wheel
    // elsewhere). Where a phone's screen is short, More options leaves Ask
    // the builders under the panel's foot, as the panel scrolls as one
    // (7524fe965), and a tap at the place told for it, past the screen's
    // edge, pressed nothing: the box held "" at 390 and 820 (rel-m372).
    const tapBox = (across) => clickStill(page, "share_question", { find: (n) => where(n, 10), optional: true,
      act: (at) => tapAt({ x: at.x - at.w / 2 + at.w * across, y: at.y }) });
    for (const across of [0.1, 0.5, 0.9]) {
      // Emptied as a person empties it: the caret to its end, and back.
      const before = (await panel()).ask?.question || "";
      if (before) {
        await tapBox(0.5);
        await page.keyboard.press("End");
        for (let n = 0; n < before.length + 2; n++) await page.keyboard.press("Backspace");
        await page.waitForTimeout(600);
      }
      await tapBox(across);
      await page.keyboard.type(TYPED, { delay: 50 });
      const held = await until(async () => {
        const q = (await panel()).ask?.question || "";
        return q === TYPED ? q : null;
      }, 10);
      const now = (await panel()).ask?.question || "";
      check(`${way.touch ? "tapped" : "clicked"} at ${Math.round(across * 100)}% across the box and typed: `
        + `the box holds "${now}"`, held === TYPED);
    }
    await picture("typed");
    await press("share_done", 10);
    check(`no script error on the page${errors.length ? `: ${errors.slice(0, 3).join(" | ")}` : ""}`,
      errors.length === 0);
    await context.close();
  } catch (error) {
    check(`the run at ${tag} went on to its end (${String(error).slice(0, 200)})`, false);
  } finally {
    await browser.close().catch(() => {});
  }
}
say(`pictures in ${out}`);
console.log(failed ? `\nsharesimple: ${failed} FAILED` : "\nsharesimple: all ok");
process.exit(failed ? 1 : 0);
