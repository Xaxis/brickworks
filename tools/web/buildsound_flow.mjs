// Building heard and felt in a browser (buildsound): a web export starts with
// no AudioContext at all, makes one at the person's first press, and the
// sounds FeelAudio made in the engine play on the page from then on; on a
// phone the page buzzes (navigator.vibrate).
//
//   set -a; . ./.env; set +a
//   tools/export.sh web
//   node tools/web/relay_server.mjs 14341 --static=build/web &
//   node tools/web/buildsound_flow.mjs --url=http://127.0.0.1:14341/index.html --out=DIR
//
// Why: the owner, 12-06, asked for "an appealing audio tactile addition"
// to building. A browser refuses an AudioContext started before anyone has
// clicked (the console's AbortErrors that made project.godot drop the
// engine's audio driver, 2026-09-20), so the engine keeps its dummy driver
// in a browser and the page plays the bank (FeelAudio.PAGE_PLAYER,
// window.bwFeel), its AudioContext made at the first press.
//
// At 1280 x 800, signed in with the run's own account:
// - the studio up, window.bwFeel there, and no AudioContext made, nor any
//   console line about one refused;
// - the bank handed to the page before any press (35 sounds);
// - the first press (a click on the floor): an AudioContext, running, every
//   sound made into a buffer;
// - Settings (,), Sound and touch: on…, Lifting a part pressed off and on:
//   the lift played on the page, and the page's output not silence (an
//   AnalyserNode on what reaches the speakers);
// - a part taken (Q) and clicked down on the model: a snap or a refusal
//   played;
// - no script error reaches the console.
// At 390 x 844, a phone (touch, mobile): the first tap makes the context;
// Settings' Parts snapping on tapped off and on plays a snap and buzzes a
// light tap (navigator.vibrate, stood in for). Pictures in --out.
import { clickStill, controlsWith, launch } from "./browser.mjs";
import { mkdirSync } from "node:fs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = args.url || "http://127.0.0.1:14341/index.html";
// On a preview, its protection let through as noai_flow does.
const bypass = args.bypass || process.env.BW_BYPASS || "";
const first = bypass
  ? `${url}${url.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`
  : url;
const out = args.out || "shots/buildsound_web";
mkdirSync(out, { recursive: true });

const t0 = Date.now();
let failed = 0;
const ok = (passed, line) => {
  console.log(`  ${passed ? "ok  " : "FAIL"}  ${line}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  if (!passed) failed += 1;
  return passed;
};

// Before the page's own code: every AudioContext made is counted, every
// buzz asked of the device kept, and whatever reaches the speakers is also
// led into an AnalyserNode the flow reads.
const watch = () => {
  window.__contexts = [];
  for (const name of ["AudioContext", "webkitAudioContext"]) {
    const Made = window[name];
    if (!Made) continue;
    window[name] = class extends Made {
      constructor(...how) {
        super(...how);
        window.__contexts.push({ at: performance.now(), active: navigator.userActivation?.hasBeenActive ?? null });
      }
    };
  }
  window.__buzz = [];
  try {
    Object.defineProperty(navigator, "vibrate", { configurable: true,
      value: (pattern) => { window.__buzz.push(pattern); return true; } });
  } catch {}
  const connect = AudioNode.prototype.connect;
  AudioNode.prototype.connect = function (target, ...rest) {
    const made = connect.call(this, target, ...rest);
    if (typeof AudioDestinationNode !== "undefined" && target instanceof AudioDestinationNode) {
      const ctx = this.context;
      if (!ctx.__tap) {
        ctx.__tap = ctx.createAnalyser();
        ctx.__tap.fftSize = 2048;
      }
      connect.call(this, ctx.__tap);
    }
    return made;
  };
};

// The loudest sample reaching the speakers over [ms].
const heard = (page, ms = 400) => page.evaluate((ms) => new Promise((done) => {
  const tap = window.bwFeel && window.bwFeel.ctx && window.bwFeel.ctx.__tap;
  if (!tap) return done(0);
  const data = new Float32Array(tap.fftSize);
  let peak = 0;
  const until = performance.now() + ms;
  const look = () => {
    tap.getFloatTimeDomainData(data);
    for (const v of data) peak = Math.max(peak, Math.abs(v));
    if (performance.now() < until) setTimeout(look, 15);
    else done(peak);
  };
  look();
}), ms);

// bwFeel.play wrapped, to know what was played.
const listen = (page) => page.evaluate(() => {
  const feel = window.bwFeel;
  if (feel.__listened) return;
  feel.__listened = true;
  feel.names = [];
  const play = feel.play;
  feel.play = function (name, rate, gain) {
    const played = play.call(this, name, rate, gain);
    feel.names.push([name, played]);
    return played;
  };
});
const names = (page) => page.evaluate(() => window.bwFeel.names.slice());

const browser = await launch({ quiet: true, ownAccount: true });
const errors = [];
const refusedContext = [];

async function open(viewport, phone) {
  const context = await browser.newContext({ viewport, ...(phone ? { isMobile: true, hasTouch: true,
    deviceScaleFactor: 2 } : {}) });
  await context.addInitScript(watch);
  const page = await context.newPage();
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
  page.on("console", (m) => {
    const text = m.text();
    if (/SCRIPT ERROR|USER ERROR|Parse Error/i.test(text)) errors.push(text.slice(0, 300));
    if (/AudioContext was not allowed|AbortError/i.test(text)) refusedContext.push(text.slice(0, 200));
  });
  await page.goto(first, { waitUntil: "domcontentloaded" });
  const up = await page.waitForFunction(() => window.bwFeel && window.brickworksControls
    && Object.keys(window.brickworksControls).length > 5, null, { timeout: 300000 }).then(() => true, () => false);
  return { context, page, up };
}

console.log("\nat 1280 x 800");
{
  const { context, page, up } = await open({ width: 1280, height: 800 }, false);
  ok(up, "the studio is up, window.bwFeel on the page");
  const before = await page.evaluate(() => ({ made: window.__contexts.length, ctx: Boolean(window.bwFeel.ctx) }));
  ok(before.made === 0 && !before.ctx, `no AudioContext before the first press (${before.made})`);
  const handed = await page.waitForFunction(() => Object.keys(window.bwFeel.wanted).length >= 35, null,
    { timeout: 120000 }).then(() => true, () => false);
  ok(handed, `the bank handed to the page before any press (${await page.evaluate(() => Object.keys(window.bwFeel.wanted).length)})`);
  await page.screenshot({ path: `${out}/before_press_1280.png` });
  // The first press: on the floor, beside the model.
  await page.mouse.click(1080, 660);
  const running = await page.waitForFunction(() => window.bwFeel.ctx && window.bwFeel.ctx.state === "running"
    && Object.keys(window.bwFeel.made).length >= 35, null, { timeout: 15000 }).then(() => true, () => false);
  const after = await page.evaluate(() => ({ made: window.__contexts.length, active: window.__contexts[0]?.active,
    state: window.bwFeel.ctx && window.bwFeel.ctx.state, buffers: Object.keys(window.bwFeel.made).length }));
  ok(running && after.made === 1, `the first press: one AudioContext (${after.made}), ${after.state}, ${after.buffers} sounds made into buffers`);
  await listen(page);
  await page.keyboard.press(",");
  await clickStill(page, "sound_settings", { seconds: 30, shots: out, after: 800 });
  await controlsWith(page, ["sound_lift"], 15000);
  await clickStill(page, "sound_lift", { seconds: 20, shots: out, after: 600 });
  const quiet = await names(page);
  await clickStill(page, "sound_lift", { seconds: 20, shots: out });
  const peak = await heard(page, 500);
  const lifted = (await names(page)).slice(quiet.length);
  ok(lifted.some(([name, played]) => name.startsWith("lift_") && played === 1),
    `Lifting a part off, then on: it plays on the page (${JSON.stringify(lifted)})`);
  ok(peak > 0.005, `...and what reaches the speakers is not silence (peak ${peak.toFixed(3)})`);
  await page.screenshot({ path: `${out}/sound_1280.png` });
  await clickStill(page, "settings_done", { seconds: 20, after: 600 });
  // A part in hand (Q, the last one) clicked down onto the model.
  const was = (await names(page)).length;
  await page.keyboard.press("q");
  await page.waitForTimeout(800);
  await page.mouse.move(880, 420);
  await page.waitForTimeout(600);
  await page.mouse.click(880, 420);
  await page.waitForTimeout(800);
  const put = (await names(page)).slice(was);
  ok(put.some(([name, played]) => /^(seat_|refuse_)/.test(name) && played === 1),
    `a part clicked down onto the model: its snap or its refusal plays (${JSON.stringify(put)})`);
  await page.keyboard.press("Escape");
  await context.close();
}

console.log("\nat 390 x 844, a phone");
{
  const { context, page, up } = await open({ width: 390, height: 844 }, true);
  ok(up, "the studio is up on a phone");
  const before = await page.evaluate(() => window.__contexts.length);
  ok(before === 0, `no AudioContext before the first tap (${before})`);
  await page.touchscreen.tap(300, 560);
  const running = await page.waitForFunction(() => window.bwFeel.ctx && window.bwFeel.ctx.state === "running",
    null, { timeout: 15000 }).then(() => true, () => false);
  ok(running, "the first tap: an AudioContext, running");
  await listen(page);
  await page.keyboard.press(",");
  const tap = (at) => page.touchscreen.tap(at.x, at.y);
  const shown = await clickStill(page, "sound_settings", { seconds: 30, shots: out, act: tap, after: 800,
    optional: true });
  if (ok(Boolean(shown), "Settings' Sound and touch link, tapped")) {
    await controlsWith(page, ["sound_snap"], 15000);
    await clickStill(page, "sound_snap", { seconds: 20, act: tap, after: 600 });
    await page.evaluate(() => { window.__buzz.length = 0; });
    const quiet = await names(page);
    await clickStill(page, "sound_snap", { seconds: 20, act: tap, after: 600 });
    const snapped = (await names(page)).slice(quiet.length);
    const buzz = await page.evaluate(() => window.__buzz.slice());
    ok(snapped.some(([name, played]) => name.startsWith("seat_") && played === 1),
      `Parts snapping on, tapped off and on: a snap plays (${JSON.stringify(snapped)})`);
    ok(buzz.length === 1 && JSON.stringify(buzz[0]) === "[12]", `...and the phone buzzes a light tap (${JSON.stringify(buzz)})`);
    await page.screenshot({ path: `${out}/sound_390.png` });
  }
  await context.close();
}

ok(refusedContext.length === 0, `no AudioContext refused in the console${refusedContext.length ? ": " + refusedContext[0] : ""}`);
ok(errors.length === 0, `no script error reached the console${errors.length ? ": " + errors.slice(0, 3).join(" | ") : ""}`);
await browser.close();
console.log(`\nbuildsound_flow: ${failed ? `${failed} FAILED` : "all passed"}`);
process.exit(failed ? 1 : 0);
