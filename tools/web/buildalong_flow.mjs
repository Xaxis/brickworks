// Build along in a browser (buildalong, APP_UX12 unit 7): Build it reads each
// step aloud through the browser's own speech, ticks a part off when its
// picture is tapped, lights the next, and turns to the next step on a tap on
// the model. On a phone in WebKit, the engine of every iPhone browser, by a
// finger (390 x 844), and on a desk in Chromium by the mouse (1280 x 800).
//
//   python3 tools/web/serve.py build/web 8761 --parts assets/generated/parts --delay 0 \
//       --share Bu1ld3462a=vendor/omr/files/346-2.mpd --share Bu1ld66571=vendor/omr/files/6657-1.mpd ...
//   node tools/web/buildalong_flow.mjs --url=http://127.0.0.1:8761 --out=shots/buildalong_web
//
// --ids=A,B,... names the links (the five above by default: 346-2, 6657-1,
// 6660-1, 8808-1 and 31031-1 as serve.py --share plays them); --sizes=phone,desk.
// Nothing is said out loud on this box: the page's speechSynthesis.speak is
// watched, and where the browser has none (or no voice) the words are still
// asked for. For each link and size:
//
//   1. Build it: the speaker (build_sound) is offered and on; the cover says
//      nothing.
//   2. Start: step 1's words asked of the browser within 300 ms of the
//      finger or the button lifting (window.brickworksSpoken, timed against
//      the page's own pointerup), with the step's number first and in
//      "en-US"; speechSynthesis.speak called with them; the card's tick list
//      is the step's lots, none ticked; lot 0 lit.
//   3. The first part's picture tapped: ticked off, and the next lit.
//   4. A tap on the model: step 2, its words within 300 ms.
//   5. The speaker tapped off: kept ("0" in localStorage); a tap on the model
//      turns to step 3 with nothing said; on again, Next says step 4.
// And once, in German (<app>?view=<id>&lang=de): Start's words begin
// "Schritt 1" and are asked in "de-DE".
//
// Pictures in --out: <size>_<id>_ticked.png and _quiet.png.
import { clickStill, launch } from "./browser.mjs";
import { mkdirSync } from "node:fs";
import path from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = String(args.url || "http://127.0.0.1:8761").replace(/\/$/, "");
// The app's address: /app on a deployment, /index.html from serve.py.
const app = String(args.app || (/127\.0\.0\.1|localhost/.test(site) ? "/index.html" : "/app"));
const ids = String(args.ids || "Bu1ld3462a,Bu1ld66571,Bu1ld66601,Bu1ld88081,Bu1ld31031").split(",");
const out = args.out || "shots/buildalong_web";
const WITHIN_MS = 300;
const SIZES = {
  phone: { engine: "webkit", finger: true,
    context: { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true } },
  desk: { engine: "chromium", finger: false, context: { viewport: { width: 1280, height: 800 } } },
};
const wanted = String(args.sizes || "phone,desk").split(",");
mkdirSync(out, { recursive: true });

let failed = 0;
const delays = [];
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
  return ok;
};

// Every lift of a finger or a button, and every speak() the page makes, timed
// by the page's own clock; a speech of its own where the browser has none, so
// the app's ask is still seen (and said so).
function watch() {
  window.__lifts = [];
  const lifted = () => window.__lifts.push(performance.now());
  window.addEventListener("pointerup", lifted, true);
  window.addEventListener("touchend", lifted, true);
  window.__speaks = [];
  window.__ownSpeech = typeof speechSynthesis === "undefined" || typeof SpeechSynthesisUtterance === "undefined";
  if (window.__ownSpeech) {
    window.SpeechSynthesisUtterance = function (text) { this.text = text; this.lang = ""; };
    window.speechSynthesis = { speak() {}, cancel() {}, getVoices() { return []; } };
  }
  const speak = speechSynthesis.speak.bind(speechSynthesis);
  speechSynthesis.speak = (line) => {
    if (line && line.text) window.__speaks.push({ at: performance.now(), text: line.text, lang: line.lang });
    return speak(line);
  };
}

const build = (page) => page.evaluate(() => (window.brickworksShare || {}).build || {});
const along = async (page) => (await build(page)).along || {};

async function until(page, test, what, seconds = 300, arg = null) {
  const end = Date.now() + seconds * 1000;
  for (;;) {
    const value = await page.evaluate(test, arg).catch(() => null);
    if (value) return value;
    if (Date.now() > end) throw new Error(`${what}: not within ${seconds} s`);
    await page.waitForTimeout(250);
  }
}

function press(page, size, at) {
  return SIZES[size].finger ? page.touchscreen.tap(at.x, at.y) : page.mouse.click(at.x, at.y);
}

const tap = (page, size, name) => clickStill(page, name, { seconds: 60, act: (at) => press(page, size, at) });

// A spot on the model: the middle of the view between the step player's top
// bar and its card (a control is told by its middle, and its size).
async function onModel(page) {
  const bar = await page.evaluate(() => window.brickworksControls || {});
  const top = bar.build_close ? bar.build_close.y + bar.build_close.h / 2 + 30 : 150;
  const bottom = bar.build_lot_0 ? bar.build_lot_0.y - bar.build_lot_0.h / 2 - 20 : 500;
  const width = page.viewportSize().width;
  return { x: Math.round(width / 2), y: Math.round(top + (bottom - top) * 0.45) };
}

// What was said for [page] after [before] entries of window.brickworksSpoken,
// with how long after the last lift it was asked for, ms.
async function saidFor(page, step, before) {
  return until(page, ({ step: s, before: b }) => {
    const spoken = window.brickworksSpoken || [];
    for (let n = spoken.length - 1; n >= 0 && n >= b; n -= 1) {
      if (spoken[n].step === s) {
        const lifts = window.__lifts.filter((t) => t <= spoken[n].asked);
        const lift = lifts.length ? lifts[lifts.length - 1] : -1;
        const speak = window.__speaks.find((one) => one.at >= spoken[n].asked && one.text === spoken[n].text);
        return { ...spoken[n], delay: lift < 0 ? -1 : Math.round(spoken[n].asked - lift),
          spoke: speak ? Math.round(speak.at - lift) : -1 };
      }
    }
    return null;
  }, `step ${step}'s words`, 10, { step, before }).catch(() => ({}));
}

// The step player at [step] within [seconds] (a page told late on a slow box).
const pageIs = (page, step, seconds = 20) => until(page, (s) => ((window.brickworksShare || {}).build || {}).page === s,
  `step ${step}`, seconds, step).then(() => true).catch(() => false);

const spokenCount = (page) => page.evaluate(() => (window.brickworksSpoken || []).length);

function wordsOk(said, step, what, lang = "en-US", first = "Step") {
  if (said.delay >= 0) delays.push(said.delay);
  return check(`${what}: asked ${said.delay} ms after the lift, speak() at ${said.spoke} ms: "${said.text}" (${said.lang}`
    + `${said.voice ? `, ${said.voice}` : ""}${said.started > 0 ? `, began at ${Math.round(said.started - said.asked)} ms` : ""})`,
  said.delay >= 0 && said.delay <= WITHIN_MS && said.spoke >= 0 && said.spoke <= WITHIN_MS
    && String(said.text || "").startsWith(`${first} ${step} `) && said.lang === lang);
}

async function open(browser, size, address) {
  const context = await browser.newContext(SIZES[size].context);
  await context.addInitScript(watch);
  const page = await context.newPage();
  page.on("pageerror", (e) => check(`no page error (${String(e).slice(0, 160)})`, false));
  await page.goto(address, { waitUntil: "domcontentloaded", timeout: 180000 });
  await until(page, () => ((window.brickworksShare || {}).view || {}).state === "ready", "the shared model", 600);
  await tap(page, size, "view_build");
  await until(page, () => ((window.brickworksShare || {}).build || {}).open === true, "the step player", 60);
  await page.waitForTimeout(1500);
  return { context, page };
}

async function oneLink(browser, size, id) {
  console.log(`\n== ${size}, ${id}`);
  const { context, page } = await open(browser, size, `${site}${app}?view=${id}`);
  try {
    if (await page.evaluate(() => window.__ownSpeech)) console.log("  --    this browser has no speech: the page's stand-in hears the app's asks");
    // The page is told what is on it twice a second at most: waited for.
    const bar = await until(page, () => ((window.brickworksControls || {}).build_sound ? window.brickworksControls : null),
      "the speaker on the bar", 20).catch(() => ({}));
    let now = await along(page);
    check(`1. the speaker offered and on (${now.sound_offered}, ${now.sound}), ${bar.build_sound ? `${bar.build_sound.w} x ${bar.build_sound.h}` : "not on the bar"}`,
      now.sound_offered === true && now.sound === true && Boolean(bar.build_sound)
      && bar.build_sound.w >= 44 && bar.build_sound.h >= 44);
    check("   the cover says nothing", (await spokenCount(page)) === 0);

    let before = await spokenCount(page);
    await tap(page, size, "build_next");
    wordsOk(await saidFor(page, 1, before), 1, "2. Start");
    await pageIs(page, 1);
    now = await along(page);
    const lots = (await build(page)).lots;
    check(`   the tick list is the step's ${lots} lots, none ticked; lot ${now.lit} lit`,
      Array.isArray(now.ticks) && now.ticks.length === lots && now.ticks.every((t) => !t.ticked) && now.lit === 0);

    await tap(page, size, "build_lot_0");
    now = await until(page, () => {
      const told = ((window.brickworksShare || {}).build || {}).along || {};
      return (told.ticks || []).length && told.ticks[0].ticked ? told : null;
    }, "the first part ticked", 20).catch(() => now);
    check(`3. the first part's picture tapped: ticked off, lit ${now.lit}`,
      now.ticks[0].ticked === true && now.lit === (now.ticks.length > 1 ? 1 : -1));
    await page.screenshot({ path: path.join(out, `${size}_${id}_ticked.png`) }).catch(() => {});

    before = await spokenCount(page);
    await press(page, size, await onModel(page));
    const said = await saidFor(page, 2, before);
    check(`4. a tap on the model: step 2`, await pageIs(page, 2));
    wordsOk(said, 2, "   step 2");

    await tap(page, size, "build_sound");
    const off = await until(page, () => ((((window.brickworksShare || {}).build || {}).along || {}).sound === false),
      "the speaker off", 20).then(() => true).catch(() => false);
    const kept = await page.evaluate(() => localStorage.getItem("brickworks.build.voice"));
    check(`5. the speaker tapped off: off, kept "${kept}"`, off && kept === "0");
    before = await spokenCount(page);
    const speaks = await page.evaluate(() => window.__speaks.length);
    await press(page, size, await onModel(page));
    const turned = await pageIs(page, 3);
    await page.waitForTimeout(1000);
    check(`   a tap on the model: step ${(await build(page)).page}, nothing said`,
      turned && (await spokenCount(page)) === before
      && (await page.evaluate(() => window.__speaks.length)) === speaks);
    await page.screenshot({ path: path.join(out, `${size}_${id}_quiet.png`) }).catch(() => {});
    await tap(page, size, "build_sound");
    await page.waitForTimeout(500);
    before = await spokenCount(page);
    await tap(page, size, "build_next");
    wordsOk(await saidFor(page, 4, before), 4, "   on again, Next");
  } catch (trouble) {
    check(`${id} at ${size}: ${String(trouble).split("\n")[0]}`, false);
  } finally {
    await context.close();
  }
}

async function german(browser, size, id) {
  console.log(`\n== ${size}, ${id}, in German`);
  const { context, page } = await open(browser, size, `${site}${app}?view=${id}&lang=de`);
  try {
    const before = await spokenCount(page);
    await tap(page, size, "build_next");
    wordsOk(await saidFor(page, 1, before), 1, "Start", "de-DE", "Schritt");
  } catch (trouble) {
    check(`German at ${size}: ${String(trouble).split("\n")[0]}`, false);
  } finally {
    await context.close();
  }
}

for (const size of wanted) {
  const browser = await launch({ quiet: true, signedOut: true, engine: SIZES[size].engine });
  try {
    for (const id of ids) await oneLink(browser, size, id);
    await german(browser, size, ids[0]);
  } finally {
    await browser.close();
  }
}
delays.sort((a, b) => a - b);
console.log(`\nwords after a lift: ${delays.length} presses, [${delays.join(", ")}] ms (most ${delays[delays.length - 1]}, bar ${WITHIN_MS})`);
console.log(failed ? `\nbuildalong_flow: ${failed} failed` : "\nbuildalong_flow: all passed");
process.exit(failed ? 1 : 0);
