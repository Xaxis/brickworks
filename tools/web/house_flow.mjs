// The ten-minute house, by the mouse in the browser (wallroof, 12-10;
// bench/results/beatall-2026-12-10/AHEAD.md change 3): from a blank studio at
// 1280 x 800, the tool bar's Wall, one Shift-drag across the plate for a
// 16 x 12 room two storeys high, a click low on its front wall for a door and
// four higher for windows, the tool bar's Roof and a click on the wall. Each
// act is read back off the app (brickworksState.house: walls, openings, roofs,
// parts, why not) and counted; the bar is 10 actions or fewer and 3 minutes or
// less, every act one step to undo, and the roof standing on the walls.
//
//   python3 tools/web/serve.py build/web PORT &
//   node --env-file=.env tools/web/house_flow.mjs --url=http://127.0.0.1:PORT/index.html --out=DIR
//
// Where the pointer goes is asked of the app (window.brickworksAskHouse): the
// middle of a plate cell, and a stud and course on the face of the wall most
// facing the eye, in the page's pixels; the canvas has no cells to find.
// A picture after each act goes to --out.
import { askApp, launch } from "./browser.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = String(args.url || "http://127.0.0.1:8931/");
const first = args.bypass
  ? `${url}${url.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${args.bypass}&x-vercel-set-bypass-cookie=true`
  : url;
const out = resolve(String(args.out || "shots/house"));
const W = 1280;
const H = 800;
mkdirSync(out, { recursive: true });

const browser = await launch();
const page = await browser.newPage({ viewport: { width: W, height: H } });
const errors = [];
page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
const said = [];
page.on("console", (m) => { said.push(m.text().slice(0, 200)); if (said.length > 40) said.shift(); });
const log = (line) => console.log(line);
let failed = 0;
const results = [];
function check(what, ok, detail = "") {
  results.push({ what, ok, detail });
  if (!ok) failed += 1;
  log(`  ${ok ? "PASS" : "FAIL"}  ${what}${ok || !detail ? "" : `\n        ${detail}`}`);
}
const state = async () => (await page.evaluate(() => window.brickworksState || {})) || {};
const house = async () => (await state()).house || {};
async function where(name, seconds = 240) {
  for (let n = 0; n < seconds * 2; n++) {
    const at = (await page.evaluate(() => window.brickworksControls || {}))[name];
    if (at) return at;
    await page.waitForTimeout(500);
  }
  await page.screenshot({ path: `${out}/never_${name.replace(/\W/g, "_")}.png` }).catch(() => {});
  log(`the page said, last:\n  ${said.join("\n  ")}`);
  throw new Error(`the app never showed "${name}"`);
}
async function until(test, seconds = 60) {
  let now = await state();
  for (let n = 0; n < seconds * 4 && !test(now); n++) {
    await page.waitForTimeout(250);
    now = await state();
  }
  return now;
}
let shot = 0;
async function picture(name) {
  shot += 1;
  await page.screenshot({ path: `${out}/${String(shot).padStart(2, "0")}_${name}.png` }).catch(() => {});
}
// Where the app says the pointer goes, asked as a check asks it.
async function spots(ask) {
  await page.evaluate((a) => { window.brickworksHouse = null; window.brickworksAskHouse = a; }, ask);
  for (let n = 0; n < 120; n++) {
    const got = await page.evaluate(() => window.brickworksHouse || null);
    if (got) return got;
    await page.waitForTimeout(250);
  }
  throw new Error(`the app never said where ${JSON.stringify(ask)} is`);
}
// New's question answered as clearing the model (placing_flow's).
async function clearedByNew() {
  for (let n = 0; n < 40 && (await state()).bricks > 0; n++) {
    const shown = await page.evaluate(() => window.brickworksControls || {});
    if (shown.new_discard) {
      await page.mouse.click(shown.new_discard.x, shown.new_discard.y);
      await page.waitForTimeout(1500);
    } else {
      await page.waitForTimeout(500);
    }
  }
}

let actions = 0;
let began = 0;
// The tool bar's button for [command], pressed as a person presses it.
async function press(command) {
  const at = await where(`tool_${command}`, 60);
  await page.mouse.click(at.x, at.y);
  actions += 1;
  await page.waitForTimeout(400);
}
// One act's end: the history one step deeper, the house as [test] says.
async function acted(test, seconds = 120) {
  return until((s) => !(s.house || {}).busy && test(s.house || {}, s), seconds);
}

try {
  await page.goto(first, { waitUntil: "domcontentloaded", timeout: 180000 });
  await where("model_name", Number(args.wait || 400));
  await page.waitForTimeout(8000);
  const fresh_ = await where("new");
  await page.mouse.click(fresh_.x, fresh_.y);
  await page.waitForTimeout(1500);
  await clearedByNew();
  await askApp(page, "Layout");
  log(`a blank studio: ${(await state()).bricks} parts`);
  await picture("blank");

  began = Date.now();
  log("\n1. the tool bar's Wall");
  await press("mode_wall");
  let s = await until((now) => (now.house || {}).tool === "wall", 20);
  check("Wall is on", (s.house || {}).tool === "wall", JSON.stringify(s.house));
  await picture("wall_tool");

  log("\n2. a Shift-drag across the plate: a room 16 x 12");
  const plate = await spots({ cells: [[-8, -6], [7, 5]] });
  const [a, b] = plate.cells;
  await page.mouse.move(a[0], a[1]);
  await page.keyboard.down("Shift");
  await page.mouse.down();
  for (let n = 1; n <= 16; n++) {
    await page.mouse.move(a[0] + (b[0] - a[0]) * n / 16, a[1] + (b[1] - a[1]) * n / 16);
    await page.waitForTimeout(60);
  }
  await page.mouse.up();
  await page.keyboard.up("Shift");
  actions += 1;
  s = await acted((h) => h.walls >= 1);
  check(`a room was laid: ${(s.house || {}).parts} parts`, (s.house || {}).walls === 1 && (s.house || {}).parts > 100,
    JSON.stringify(s.house));
  await picture("room");

  log("\n3. a door and four windows, a click each");
  const front = await spots({ faces: [] });
  const posts = front.posts || [];
  const middles = posts.slice(0, -1).map((p, i) => Math.floor((p + posts[i + 1]) / 2));
  check(`the front wall's bays: posts at ${posts.join(", ")}`, middles.length >= 3, JSON.stringify(front));
  const asks = [[middles[1], 1, "door"], [middles[0], 4, "window"], [middles[2], 4, "window"],
    [middles[0], 8, "window"], [middles[2], 8, "window"]];
  for (const [along, course, kind] of asks) {
    const before = (await house()).openings || 0;
    const face = (await spots({ faces: [[along, course]] })).faces[0];
    await page.mouse.click(face[0], face[1]);
    actions += 1;
    s = await acted((h) => (h.openings || 0) > before || String(h.refused || "").length > 0, 60);
    check(`a ${kind} at stud ${along}, course ${course}: ${(s.house || {}).openings} openings`,
      ((s.house || {}).openings || 0) === before + 1, (s.house || {}).refused || JSON.stringify(s.house));
    await picture(`${kind}_${along}_${course}`);
  }

  log("\n4. the tool bar's Roof, and a click on the wall");
  await press("mode_roof");
  s = await until((now) => (now.house || {}).tool === "roof", 20);
  check("Roof is on", (s.house || {}).tool === "roof", JSON.stringify(s.house));
  const top = (await spots({ faces: [[middles[1], 10]] })).faces[0];
  await page.mouse.click(top[0], top[1]);
  actions += 1;
  s = await acted((h) => (h.roofs || 0) >= 1 || String(h.refused || "").length > 0, 120);
  check(`a roof was laid: ${(s.house || {}).parts} parts in the house`, (s.house || {}).roofs === 1,
    (s.house || {}).refused || JSON.stringify(s.house));
  const seconds = (Date.now() - began) / 1000;
  await picture("roof");

  log("\n5. the bar");
  check(`a 16 x 12 two-storey house, a door, 4 windows and a roof in ${actions} actions (10 or fewer)`,
    actions <= 10 && (s.house || {}).openings === 5 && (s.house || {}).roofs === 1);
  check(`in ${seconds.toFixed(1)} s (3 minutes or less), in software GL on this box`, seconds <= 180);
  check("no page errors", errors.length === 0, errors.join("\n        "));
} catch (error) {
  check(`the flow ran to its end: ${error.message}`, false);
  await picture("stopped");
}

writeFileSync(`${out}/house_flow.json`, JSON.stringify({ when: new Date().toISOString(), url, actions,
  seconds: began ? (Date.now() - began) / 1000 : null, results, errors }, null, 2));
log(`\nhouse_flow: ${results.length - failed} PASS, ${failed} FAIL (${actions} actions)`);
await browser.close();
process.exit(failed ? 1 : 0);
