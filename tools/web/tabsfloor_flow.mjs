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
//   1. the first visit's model on its plate: its floor said and laid (scenery plates under it);
//   2. the strip's + : a second tab, shown; its floor laid;
//   3. the page reloaded: both tabs back, the one shown (the second) on its floor laid;
//   4. the first tab pressed: its model, read from its kept work now (a tab brought back), on its floor laid
//      (the plate under it, not a void: before the fix its floor said BASEPLATE and no plate was laid);
//   5. and back: the first again on its own.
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

const browser = await launch({ signedOut: true });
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
  console.log("== a first visit's model, then a second tab with a part in it");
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
  check(`2. the new tab on its floor (${floorOf(s)})`, onItsFloor(s));
  await shot("second_tab");

  console.log("== reloaded");
  // The tabs and their work are kept as they change: a moment for the last to be written.
  await page.waitForTimeout(4000);
  await page.reload({ waitUntil: "domcontentloaded", timeout: 180000 });
  const back = await until(tabs, (t) => (t.titles || []).length === 2, START_MS / 1000);
  check(`3. both tabs back (${(back || {}).titles}), tab ${(back || {}).shown} shown`, Boolean(back));
  await page.waitForTimeout(Number(args.load || 8000));
  s = await until(state, onItsFloor, 30) || await state();
  check(`3. the tab shown on its floor (${floorOf(s)})`, onItsFloor(s));
  await shot("reloaded_shown");
  const other = back && back.shown === 1 ? 0 : 1;
  await press(other === 0 ? "doc_tab_0" : "doc_tab_1", 30).catch(async () => press("doc_tab", 30));
  const switched = await until(tabs, (t) => t.shown === other, 30);
  check(`4. the other tab pressed and shown ("${(switched || {}).titles?.[other]}")`, Boolean(switched));
  s = await until(state, (now) => (other !== 0 || (now.bricks || 0) > 0) && onItsFloor(now), 60) || await state();
  check(`4. its model, read now, on its floor: the plate under it, not a void (${floorOf(s)}, ${s.bricks} parts)`,
    onItsFloor(s) && (other !== 0 || (s.bricks || 0) > 0));
  await shot("other_tab_on_its_floor");
  await press(other === 0 ? "doc_tab_1" : "doc_tab_0", 30).catch(() => {});
  await until(tabs, (t) => t.shown !== other, 30);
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
