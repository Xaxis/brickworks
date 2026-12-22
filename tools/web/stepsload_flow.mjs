// Steps and the Booklet pressed by a person while a model's parts still
// arrive, in a real browser (stepsload, 2026-12-22).
//
//   python3 tools/web/serve.py build/web PORT --parts assets/generated/parts --delay 2500 --compressed
//   node tools/web/stepsload_flow.mjs --url=http://127.0.0.1:PORT/index.html --out=DIR
//     [--sizes=1440,390] [--rounds=5] [--what=steps,booklet]
//
// A model whose parts the web build does not carry comes in over the network
// a part at a time (ModelStore.awaited). Pressed then, the timeline was worked
// out of the parts there so far, "1 of 22 parts" of the Ice Cream Cart's 36,
// and each part landing called it off (bookletfix found it on the handed path,
// 00feb9891). Each round is a new visitor, signed out (none of its parts kept
// from a round before): it opens web/example/ice-cream-cart.mpd as a person
// opens a file (a desk's Open, Ctrl+O; a phone's More › Open › Open…), and
// the moment its first parts stand, with others still on their way, presses
// Steps (a desk's tool bar Timeline; a phone's More › Steps › Timeline) or the
// Booklet (the tool bar's Booklet; More › Booklet › Booklet tools). Fails
// unless the press was made with parts on their way, the timeline comes up
// counting every part of the model (its "of N parts" the parts standing, 36),
// the Booklet's panel is open with it at a desk (on a phone the timeline's
// More, the Booklet's rows in it), and no script error was said. What the working bar said while it
// waited ("Waiting for 14 parts…") is printed. Pictures in DIR.
import { clickStill, framesDrawn, launch, openFromFile } from "./browser.mjs";
import { mkdirSync } from "node:fs";
import path from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = args.url || "http://127.0.0.1:17760/index.html";
const out = path.resolve(args.out || "shots/stepsload");
const sizes = String(args.sizes || "1440,390").split(",").map(Number);
const rounds = Number(args.rounds || 5);
const whats = String(args.what || "steps,booklet").split(",");
const model = path.resolve(args.model || "web/example/ice-cream-cart.mpd");
const PARTS = Number(args.parts || 36);
mkdirSync(out, { recursive: true });

let failed = 0;
const check = (ok, what) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
  return ok;
};
const state = (page) => page.evaluate(() => window.brickworksState || {}).catch(() => ({}));
const controls = (page) => page.evaluate(() => window.brickworksControls || {}).catch(() => ({}));

/// The file opened as a person opens one: a desk's Ctrl+O (File's Open under
/// the frame, openFromFile), a phone's More › Open › Open…, then From a file.
async function open(page, phone, shots) {
  if (!phone) return openFromFile(page, model, { shots });
  const tap = (at) => page.touchscreen.tap(at.x, at.y);
  for (let n = 0; n < 3; n++) {
    page.choosers.length = 0;
    await clickStill(page, "phone_more", { seconds: 120, act: tap, after: 800, shots });
    await clickStill(page, "phone_tile_open", { seconds: 30, act: tap, after: 800, shots });
    await clickStill(page, "phone_row_open", { seconds: 30, act: tap, after: 800, shots });
    await clickStill(page, "open_from_file", { seconds: 30, act: tap, optional: true, shots });
    for (let wait = 0; wait < 60 && page.choosers.length === 0; wait++) await page.waitForTimeout(500);
    const chooser = page.choosers.shift();
    if (chooser) {
      await chooser.setFiles(model);
      return chooser;
    }
    await page.keyboard.press("Escape");
    await framesDrawn(page, 3);
  }
  throw new Error("More › Open › From a file brought no file chooser");
}

/// Steps or the Booklet pressed as a person presses it, at once. What the
/// app said the moment before the last press.
async function press(page, phone, what, shots) {
  let before = {};
  const last = (pressing) => async (at) => {
    before = await state(page);
    await pressing(at);
  };
  if (!phone) {
    await clickStill(page, what === "steps" ? "tool_timeline" : "booklet",
      { seconds: 30, shots, act: last((at) => page.mouse.click(at.x, at.y)) });
    return before;
  }
  const tap = (at) => page.touchscreen.tap(at.x, at.y);
  await clickStill(page, "phone_more", { seconds: 30, act: tap, after: 600, shots });
  await clickStill(page, what === "steps" ? "phone_tile_steps" : "phone_tile_booklet",
    { seconds: 30, act: tap, after: 600, shots });
  await clickStill(page, what === "steps" ? "phone_row_timeline" : "phone_row_booklet_tools",
    { seconds: 30, act: last(tap), shots });
  return before;
}

const browser = await launch({ signedOut: true, quiet: true });
try {
  for (const width of sizes) {
    const phone = width < 600;
    const view = phone ? { width, height: 844 } : { width, height: 900 };
    for (const what of whats) {
      for (let round = 1; round <= rounds; round++) {
        const label = `${width}-${what}-${round}`;
        console.log(`${what} pressed at once at ${width} (${round} of ${rounds})`);
        const context = await browser.newContext({ viewport: view, deviceScaleFactor: 1, isMobile: phone,
          hasTouch: phone, colorScheme: "light" });
        const page = await context.newPage();
        page.choosers = [];
        page.on("filechooser", (chooser) => page.choosers.push(chooser));
        const errors = [];
        page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
        page.on("console", (m) => {
          if (/SCRIPT ERROR|USER ERROR|Parse Error/.test(m.text())) errors.push(m.text().slice(0, 300));
        });
        try {
          await page.goto(url, { waitUntil: "domcontentloaded", timeout: 180000 });
          const ready = phone ? "phone_more" : "booklet";
          for (let n = 0; n < 600 && !(await controls(page))[ready]; n++) await page.waitForTimeout(500);
          // A first visit's welcome, where one comes, closed as a person closes it.
          const told = await controls(page);
          for (const close of ["welcome_close", "start_close"]) {
            if (told[close]) await clickStill(page, close, { seconds: 20, optional: true, after: 800 });
          }
          await page.waitForTimeout(Number(args.load || 8000));
          await open(page, phone, out);
          // The moment its first parts stand, the rest on their way.
          let now = {};
          for (let n = 0; n < 1200; n++) {
            now = await state(page);
            if ((now.bricks || 0) > 0) break;
            await page.waitForTimeout(100);
          }
          await page.waitForTimeout(300);
          const before = await press(page, phone, what, out);
          check((before.awaited || 0) > 0, `pressed with ${before.bricks} parts standing, ${before.awaited} on their way`);
          // The timeline up, and every part here.
          let up = {};
          const pressed = Date.now();
          for (let n = 0; n < 480; n++) {
            up = await state(page);
            const at = (up.timeline || {}).at;
            if (at && at[1] > 0 && up.awaited === 0) break;
            await page.waitForTimeout(500);
          }
          await page.waitForTimeout(2000);
          up = await state(page);
          const line = up.timeline || {};
          const at = line.at || [0, 0];
          check(at[1] === up.bricks && up.bricks === PARTS && up.awaited === 0,
            `the timeline counts the whole model: "${line.caption || "no timeline"}", ${at[0]} of ${at[1]} parts `
            + `with ${up.bricks} standing (${up.awaited} on their way), up ${((Date.now() - pressed) / 1000).toFixed(1)} s `
            + "after the press");
          if (what === "booklet") {
            // A phone's: the timeline's More, the Booklet's rows in it
            // (StepsBar.open_more; booklet_per_page, booklet_lay_out...).
            const rows = Object.keys(await controls(page)).filter((n) => n.startsWith("booklet_"));
            check(phone ? rows.length > 0 : line.booklet === true, phone
              ? `the timeline's More open on the Booklet's rows (${rows.join(", ") || "none"})`
              : `the Booklet's panel open beside it (${line.booklet})`);
          }
          const work = await page.evaluate(() => (window.brickworksWork || []).filter((w) => w.ended)
            .map((w) => `${w.what} (${Math.round(w.ms)} ms${w.cancelled ? ", cancelled" : ""})`)).catch(() => []);
          console.log(`  --    the working bar: ${work.join("; ") || "nothing"}`);
          if (round === 1) await page.screenshot({ path: path.join(out, `${label}.png`), timeout: 120000 }).catch(() => {});
        } catch (error) {
          check(false, String(error).split("\n")[0]);
          await page.screenshot({ path: path.join(out, `${label}-failed.png`), timeout: 120000 }).catch(() => {});
        }
        check(errors.length === 0, `no script errors (${errors.length})`);
        for (const e of errors.slice(0, 4)) console.log(`        ${e}`);
        await context.close().catch(() => {});
      }
    }
  }
} finally {
  await browser.close();
}
console.log(failed ? `${failed} FAIL` : "0 FAIL");
process.exit(failed ? 1 : 0);
