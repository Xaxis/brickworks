// Two tabs, a reload, and each model back on its floor (uxfixW, uxaudit10 #3), in a real browser.
//
//   node tools/web/relay_server.mjs PORT --static=build/web &       # a local export
//   node tools/web/tabsfloor_flow.mjs --url=http://127.0.0.1:PORT/app --out=DIR
//   BW_BYPASS=… node tools/web/tabsfloor_flow.mjs --url=<a preview>/app --out=DIR
//
// uxaudit10 saw a stranger come back to the studio with two tabs (My first house, My build): both came back,
// and the house stood on a grey void, its model still saying "BASEPLATE 32 32 288". The floor was laid on open,
// New and the first show; a tab brought back at the start was read when it was first shown (Main._load_journal)
// and its floor never laid. Now Main._show_document lays it once the tab's work has landed, and the page state
// says whether what is laid is what the floor says (brickworksState.floor_laid, FloorLayer.is_stale).
//
// At 1280 x 800, signed out, nothing kept (a first visit's browser):
//   1. the first visit's model (the car, on a grid): its floor said and laid;
//   2. the strip's + : a second tab on a 32 x 32 baseplate, a Brick 2 x 4 put down on it from Parts; its plate
//      laid; then the car's tab shown again, so the baseplate's is the one brought back unseen;
//   3. the page reloaded: both tabs back, the car's shown, on its floor;
//   4. the brick's tab pressed: its model read from its kept work now (Main._load_journal), the brick back, and
//      the plate under it, not a grey void (before the fix: BASEPLATE said, 0 plates laid);
//   5. and back: the car again on its own floor.
// Pictures <nn>_<stage>.png in --out. Exits 0 when every check passed.
import { framesDrawn, launch, START_MS } from "./browser.mjs";
import { mkdirSync } from "node:fs";
import path from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = String(args.url || "http://127.0.0.1:16290").replace(/\/+$/, "").replace(/\/(app|index\.html)$/, "");
if (/(^|\.)brickworks\.diy$/i.test(new URL(site).hostname)) throw new Error("tabsfloor_flow: never against brickworks.diy");
const out = path.resolve(String(args.out || "shots/tabsfloor"));
mkdirSync(out, { recursive: true });
const bypass = String(args.bypass || process.env.BW_BYPASS || "");
const headers = bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};

let failed = 0;
const t0 = Date.now();
function check(what, ok, detail = "") {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}${!ok && detail ? `  (${detail})` : ""}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  if (!ok) failed += 1;
  return ok;
}

const browser = await launch({ quiet: true, signedOut: true });
const context = await browser.newContext({ viewport: { width: 1280, height: 800 }, extraHTTPHeaders: headers });
const page = await context.newPage();
page.on("pageerror", (e) => console.log(`  pageerror ${String(e).slice(0, 160)}`));
const controls = async () => (await page.evaluate(() => window.brickworksControls || {}).catch(() => ({}))) || {};
const state = async () => (await page.evaluate(() => window.brickworksState || {}).catch(() => ({}))) || {};
const until = async (read, test, seconds) => {
  const end = Date.now() + seconds * 1000;
  for (;;) {
    const now = await read();
    if (test(now)) return now;
    if (Date.now() > end) return null;
    await page.waitForTimeout(250);
  }
};
const where = (name, seconds = 30) => until(controls, (c) => c[name], seconds).then((c) => (c ? c[name] : null));
async function pressAt(at) {
  await page.mouse.move(at.x - 12, at.y + 10);
  await page.mouse.move(at.x, at.y, { steps: 4 });
  await framesDrawn(page, 2);
  await page.mouse.click(at.x, at.y);
  await framesDrawn(page, 3);
}
async function press(name, seconds = 30) {
  const at = await where(name, seconds);
  if (!at) throw new Error(`the app never showed ${name}`);
  await pressAt((await controls())[name] || at);
}
let n = 0;
async function shot(what) {
  n += 1;
  await framesDrawn(page, 3).catch(() => {});
  await page.screenshot({ path: path.join(out, `${String(n).padStart(2, "0")}_${what}.png`), timeout: 300000 }).catch(() => {});
}
const tabs = async () => (await state()).tabs || {};
// What it stands on: the floor the model says, and whether what is laid is that (a plate: scenery under it).
const floorOf = (s) => `${s.floor || "-"}, ${s.scenery ?? "-"} plates laid, laid ${s.floor_laid}`;
const onItsFloor = (s) => s.floor_laid === true && (!/^BASEPLATE/.test(String(s.floor || "")) || Number(s.scenery) > 0);

try {
  console.log("== a first visit's model, then a second tab with a brick in it");
  await page.goto(`${site}/app`, { waitUntil: "domcontentloaded", timeout: 180000 });
  const up = await until(state, (s) => (s.bricks || 0) > 0 && s.floor !== undefined, START_MS / 1000);
  check("the studio came up with a model", Boolean(up));
  await page.waitForTimeout(Number(args.load || 8000));
  let s = await until(state, onItsFloor, 30) || await state();
  check(`1. the first model on its floor (${floorOf(s)})`, onItsFloor(s));
  const firstTitle = ((await tabs()).titles || [])[0] || "";
  await shot("first_model");
  await press("doc_new", 60);
  const two = await until(tabs, (t) => (t.titles || []).length === 2 && t.shown === 1, 30);
  check(`2. + made a second tab and shows it (${(two || {}).titles})`, Boolean(two));
  s = await until(state, onItsFloor, 30) || await state();
  check(`2. the new tab on its floor (${floorOf(s)})`, onItsFloor(s) && /^BASEPLATE/.test(String(s.floor || "")));
  // A Brick 2 x 4 from Parts (found by its number in the search, as a person finds one off the first screen),
  // put down on the plate's middle.
  if (!(await controls()).parts_tile_3001) {
    await press("parts_search", 30);
    await page.keyboard.type("3001", { delay: 40 });
  }
  await press("parts_tile_3001", 30);
  const room = await page.evaluate(() => ({ w: innerWidth, h: innerHeight }));
  await pressAt({ x: Math.round(room.w * 0.6), y: Math.round(room.h * 0.55) });
  const built = await until(state, (now) => (now.bricks || 0) >= 1, 20);
  check(`2. a brick put down in it (${(built || {}).bricks} parts)`, Boolean(built));
  await page.keyboard.press("Escape");
  await shot("second_tab");
  await press("doc_tab_0", 30);
  await until(tabs, (t) => t.shown === 0, 30);
  check("2. the car's tab shown again", ((await tabs()).shown) === 0);

  console.log("== reloaded");
  // The tabs and their work are kept as they change: a moment for the last to be written.
  await page.waitForTimeout(5000);
  await page.reload({ waitUntil: "domcontentloaded", timeout: 180000 });
  const back = await until(tabs, (t) => (t.titles || []).length === 2, START_MS / 1000);
  check(`3. both tabs back (${(back || {}).titles}), tab ${(back || {}).shown} shown`, Boolean(back) && back.shown === 0);
  await page.waitForTimeout(Number(args.load || 8000));
  s = await until(state, onItsFloor, 30) || await state();
  check(`3. the car's tab shown on its floor (${floorOf(s)})`, onItsFloor(s));
  await shot("reloaded_shown");
  await press("doc_tab_1", 30);
  const switched = await until(tabs, (t) => t.shown === 1, 30);
  check(`4. the brick's tab pressed and shown ("${(switched || {}).titles?.[1]}")`, Boolean(switched));
  s = await until(state, (now) => (now.bricks || 0) >= 1 && onItsFloor(now), 60) || await state();
  check(`4. its model, read now, on its plate, not a grey void (${floorOf(s)}, ${s.bricks} parts)`,
    onItsFloor(s) && (s.bricks || 0) >= 1 && /^BASEPLATE/.test(String(s.floor || "")) && Number(s.scenery) > 0);
  await shot("brought_back_on_its_plate");
  await press("doc_tab_0", 30).catch(() => {});
  await until(tabs, (t) => t.shown === 0, 30);
  s = await until(state, onItsFloor, 30) || await state();
  check(`5. and back, on its own floor (${floorOf(s)}; the first was "${firstTitle}")`, onItsFloor(s));
  await shot("back");
} catch (trouble) {
  check(String(trouble.stack || trouble).split("\n").slice(0, 3).join(" | "), false);
} finally {
  await browser.close().catch(() => {});
}
console.log(`\ntabsfloor_flow: ${failed ? `${failed} FAIL` : "0 FAIL"} (pictures in ${out})`);
process.exit(failed ? 1 : 0);
