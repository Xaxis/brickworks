// The ten-minute house in the browser (wallroof, 12-10; bench/results/
// beatall-2026-12-10/AHEAD.md change 3), as a person does it, every act
// counted. At 1280 x 800 by the mouse: the tool bar's Wall, one Shift-drag
// across the plate for a 16 x 12 room two storeys high, a click low on its
// front wall for a door and four higher for windows, the tool bar's Roof and a
// click on the wall: the bar is 10 actions or fewer and 3 minutes or less.
// On a phone (--phone, 390 x 844 at 3x, touch) by the finger: More, Tools and
// Wall tool; two drags, each round a corner, the second closing the room
// where the first began (a finger has no Shift); five taps; More, Tools, Roof
// tool and a tap: the bar is 15 or fewer. Each act is read back off the app
// (brickworksState.house: walls, openings, roofs, parts, why not). The first
// room is no taller in bricks than its shorter side in studs, and the line and
// the panel after it say windows and a door (uxaudit9 #5). Then, at a desk, a
// stranger's first room of 10 x 8 (7 bricks, one bay a side): a door low on
// it, and a click higher up on the door keeps it and says why no window goes
// over it, where it took the door out (uxaudit10 #5).
//
//   python3 tools/web/serve.py build/web PORT &
//   node --env-file=.env tools/web/house_flow.mjs --url=http://127.0.0.1:PORT/index.html --out=DIR [--phone]
//
// Where the pointer goes is asked of the app (window.brickworksAskHouse): the
// middle of a plate cell, and a stud and course on the face of the wall most
// facing the eye, in the page's pixels; the canvas has no cells to find.
// A picture after each act goes to --out.
import { askApp, caughtUpPicture, launch } from "./browser.mjs";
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
const PHONE = Boolean(args.phone);
const W = PHONE ? 390 : 1280;
const H = PHONE ? 844 : 800;
const MOST = PHONE ? 15 : 10;
mkdirSync(out, { recursive: true });

const browser = await launch({ quiet: true });
const context = await browser.newContext(PHONE
  ? { viewport: { width: W, height: H }, deviceScaleFactor: 3, isMobile: true, hasTouch: true }
  : { viewport: { width: W, height: H } });
const page = await context.newPage();
const cdp = PHONE ? await context.newCDPSession(page) : null;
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
const controls = async () => (await page.evaluate(() => window.brickworksControls || {})) || {};
async function where(name, seconds = 240) {
  for (let n = 0; n < seconds * 2; n++) {
    const at = (await controls())[name];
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
  await caughtUpPicture(page, { path: `${out}/${W}_${String(shot).padStart(2, "0")}_${name}.png` }).catch(() => {});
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

// The page's controls once one matching [pattern] is there, or after [seconds]:
// a control is told to the page only while it is drawn (Main._page_places).
async function panelNamed(pattern, seconds) {
  let named = await controls();
  for (let n = 0; n < seconds * 2 && !Object.keys(named).some((k) => pattern.test(k)); n++) {
    await page.waitForTimeout(500);
    named = await controls();
  }
  return named;
}

let actions = 0;
let began = 0;
// A press, by the mouse or a fingertip.
async function tap(at) {
  if (PHONE) await page.touchscreen.tap(at.x ?? at[0], at.y ?? at[1]);
  else await page.mouse.click(at.x ?? at[0], at.y ?? at[1]);
  actions += 1;
  await page.waitForTimeout(PHONE ? 450 : 250);
}
// A drag through [points] ([x, y] each), the button or the finger held.
async function drag(points, shift = false) {
  const steps = [];
  for (let i = 1; i < points.length; i++) {
    for (let n = 1; n <= 10; n++) {
      steps.push([points[i - 1][0] + (points[i][0] - points[i - 1][0]) * n / 10,
        points[i - 1][1] + (points[i][1] - points[i - 1][1]) * n / 10]);
    }
  }
  if (PHONE) {
    const touch = (type, at) => cdp.send("Input.dispatchTouchEvent", { type,
      touchPoints: at ? [{ x: at[0], y: at[1], id: 1, radiusX: 4, radiusY: 4, force: 1 }] : [] });
    await touch("touchStart", points[0]);
    for (const at of steps) {
      await touch("touchMove", at);
      await page.waitForTimeout(40);
    }
    await touch("touchEnd", null);
  } else {
    await page.mouse.move(points[0][0], points[0][1]);
    if (shift) await page.keyboard.down("Shift");
    await page.mouse.down();
    for (const at of steps) {
      await page.mouse.move(at[0], at[1]);
      await page.waitForTimeout(40);
    }
    await page.mouse.up();
    if (shift) await page.keyboard.up("Shift");
  }
  actions += 1;
  await page.waitForTimeout(300);
}
// One act's end: the tools not busy and the house as [test] says.
async function acted(test, seconds = 120) {
  return until((s) => !(s.house || {}).busy && test(s.house || {}, s), seconds);
}
// A tool chosen as a person chooses it: the tool bar's button, or on a phone
// More, its Tools and the tool's row.
async function chooseTool(command) {
  if (!PHONE) {
    await tap(await where(`tool_${command}`, 60));
    return;
  }
  await tap(await where("phone_more", 60));
  await tap(await where("phone_tile_tools", 30));
  await tap(await where(`phone_row_${command}`, 30));
  // A sheet still over the model is one more tap to put away.
  const named = await controls();
  if (named.phone_sheet_more_done) await tap(named.phone_sheet_more_done);
}
// New's question answered as clearing the model (placing_flow's); a phone's New
// is More, Open's row. Not counted: the bar starts at a blank studio.
async function blank() {
  if (PHONE) {
    const more = await where("phone_more", 60);
    await page.touchscreen.tap(more.x, more.y);
    await page.waitForTimeout(600);
    const open = await where("phone_tile_open", 30);
    await page.touchscreen.tap(open.x, open.y);
    await page.waitForTimeout(600);
    const fresh = await where("phone_row_new", 30);
    await page.touchscreen.tap(fresh.x, fresh.y);
  } else {
    const fresh = await where("new");
    await page.mouse.click(fresh.x, fresh.y);
  }
  await page.waitForTimeout(1500);
  for (let n = 0; n < 40 && (await state()).bricks > 0; n++) {
    const shown = await controls();
    if (shown.new_discard) {
      if (PHONE) await page.touchscreen.tap(shown.new_discard.x, shown.new_discard.y);
      else await page.mouse.click(shown.new_discard.x, shown.new_discard.y);
      await page.waitForTimeout(1500);
    } else {
      await page.waitForTimeout(500);
    }
  }
}

try {
  await page.goto(first, { waitUntil: "domcontentloaded", timeout: 180000 });
  await where(PHONE ? "phone_more" : "model_name", Number(args.wait || 400));
  await page.waitForTimeout(8000);
  await blank();
  await askApp(page, "Layout");
  log(`a blank studio at ${W} x ${H}${PHONE ? ", a phone" : ""}: ${(await state()).bricks} parts`);
  await picture("blank");

  began = Date.now();
  log("\n1. the Wall tool");
  await chooseTool("mode_wall");
  let s = await until((now) => (now.house || {}).tool === "wall", 20);
  check(`Wall is on (${actions} actions)`, (s.house || {}).tool === "wall", JSON.stringify(s.house));
  // Its panel in sight, as a person needs it: the looks, the height and the
  // words on how to draw. At a desk it went into the right column, which never
  // opened for it (uxaudit8 #2: Main._tool_column_shown left the house panel
  // out), so the state above said "wall" while nothing on screen did.
  if (!PHONE) {
    const named = await panelNamed(/^wall_look_/, 20);
    check("the Wall panel is in sight: its looks, its height and how to draw",
      Object.keys(named).some((k) => /^wall_look_/.test(k)) && Boolean(named.wall_height),
      `controls of the house panel shown: ${Object.keys(named).filter((k) => /^(wall|roof|house)_/.test(k)).join(" ") || "none"}`);
  }
  await picture("wall_tool");

  log("\n2. a room 16 x 12 across the plate");
  const plate = await spots({ cells: [[-8, -6], [7, -6], [7, 5], [-8, 5]] });
  const [a, b, c, d] = plate.cells;
  if (PHONE) {
    // Round one corner and on to the opposite one; then on round the other
    // two, back to where it began.
    await drag([a, b, c]);
    s = await acted((h) => h.walls >= 1);
    check(`an L was laid: ${(s.house || {}).parts} parts`, (s.house || {}).walls === 1, JSON.stringify(s.house));
    await picture("l_wall");
    await drag([c, d, a]);
  } else {
    await drag([a, c], true);
  }
  // A room: the newest wall closed on itself (its part count is its style's).
  s = await acted((h) => h.walls >= 1 && h.closed);
  check(`a room was laid: ${(s.house || {}).parts} parts (${actions} actions)`,
    (s.house || {}).walls === 1 && (s.house || {}).closed === true, JSON.stringify(s.house));
  // A house, not a tower (uxaudit9 #5): a first room every stranger drew came up 11 bricks high whatever its
  // footprint. No taller in bricks than its shorter side in studs; and the line after it says the next act.
  {
    const h = s.house || {};
    const across = h.across || [];
    const shorter = across.length === 2 ? Math.min(across[0], across[1]) : 0;
    check(`the first room is ${h.high} bricks high on ${across.join(" x ")} studs: no taller than its shorter side`,
      h.high > 0 && shorter > 0 && h.high <= shorter, JSON.stringify(h));
    check(`the line after it says the next act: windows and a door ("${h.said || ""}")`,
      /window/i.test(h.said || "") && /door/i.test(h.said || "")
        && /window/i.test(h.told || "") && /door/i.test(h.told || ""), JSON.stringify({ said: h.said, told: h.told }));
  }
  await picture("room");

  log("\n3. a door and four windows, a press each");
  const front = await spots({ faces: [] });
  const posts = front.posts || [];
  const middles = posts.slice(0, -1).map((p, i) => Math.floor((p + posts[i + 1]) / 2));
  check(`the front wall's bays: posts at ${posts.join(", ")}`, middles.length >= 3, JSON.stringify(front));
  const asks = [[middles[1], 1, "door"], [middles[0], 4, "window"], [middles[2], 4, "window"],
    [middles[0], 8, "window"], [middles[2], 8, "window"]];
  for (const [along, course, kind] of asks) {
    const before = (await house()).openings || 0;
    const face = (await spots({ faces: [[along, course]] })).faces[0];
    await tap(face);
    s = await acted((h) => (h.openings || 0) > before || String(h.refused || "").length > 0, 60);
    check(`a ${kind} at stud ${along}, course ${course}: ${(s.house || {}).openings} openings`,
      ((s.house || {}).openings || 0) === before + 1, (s.house || {}).refused || JSON.stringify(s.house));
    await picture(`${kind}_${along}_${course}`);
  }

  log("\n4. the Roof tool, and a press on the wall");
  await chooseTool("mode_roof");
  s = await until((now) => (now.house || {}).tool === "roof", 20);
  check("Roof is on", (s.house || {}).tool === "roof", JSON.stringify(s.house));
  if (!PHONE) {
    const named = await panelNamed(/^roof_look_/, 20);
    check("the Roof panel is in sight: its tiles and its pitch",
      Object.keys(named).some((k) => /^roof_look_/.test(k)) && Object.keys(named).some((k) => /^roof_pitch_/.test(k)),
      `controls of the house panel shown: ${Object.keys(named).filter((k) => /^(wall|roof|house)_/.test(k)).join(" ") || "none"}`);
  }
  const top = (await spots({ faces: [[middles[1], 10]] })).faces[0];
  await tap(top);
  s = await acted((h) => (h.roofs || 0) >= 1 || String(h.refused || "").length > 0, 120);
  check(`a roof was laid: ${(s.house || {}).parts} parts in the house`, (s.house || {}).roofs === 1,
    (s.house || {}).refused || JSON.stringify(s.house));
  const seconds = (Date.now() - began) / 1000;
  await picture("roof");

  log("\n5. the bar");
  check(`a 16 x 12 two-storey house, a door, 4 windows and a roof in ${actions} actions (${MOST} or fewer)`,
    actions <= MOST && (s.house || {}).openings === 5 && (s.house || {}).roofs === 1);
  // The phone's bar is its actions (the brief's); its time, in software GL
  // at 3x, is said.
  if (PHONE) log(`  ${seconds.toFixed(1)} s by the finger, in software GL on this box`);
  else check(`in ${seconds.toFixed(1)} s (3 minutes or less), in software GL on this box`, seconds <= 180);

  // A stranger's first room, 10 x 8 and 7 bricks high: one bay a side, so its door fills the bay. The window the
  // panel offers there, a click higher up, landed on the door and took it out (uxaudit10 #5). Now the door stays
  // and the line says why no window goes over it; a click low on the door takes it out, said so. Not counted in
  // the bar above.
  if (!PHONE) {
    log("\n6. a first room of 10 x 8: a door, then a click higher up on it");
    await blank();
    await chooseTool("mode_wall");
    await until((now) => (now.house || {}).tool === "wall", 20);
    const small = await spots({ cells: [[-5, -4], [4, 3]] });
    await drag([small.cells[0], small.cells[1]], true);
    s = await acted((h) => h.walls >= 1 && h.closed);
    check(`a first room of ${((s.house || {}).across || []).join(" x ")}, ${(s.house || {}).high} bricks high`,
      (s.house || {}).closed === true && (s.house || {}).high === 7, JSON.stringify(s.house));
    const one = await spots({ faces: [] });
    const bay = (one.posts || []).length >= 2 ? Math.floor((one.posts[0] + one.posts[1]) / 2) : 4;
    await tap((await spots({ faces: [[bay, 1]] })).faces[0]);
    s = await acted((h) => (h.openings || 0) >= 1 || String(h.refused || "").length > 0, 60);
    check(`a click low on its front: a door (${(s.house || {}).openings} openings)`, (s.house || {}).openings === 1,
      (s.house || {}).refused || JSON.stringify(s.house));
    await picture("first_room_door");
    await tap((await spots({ faces: [[bay, 4]] })).faces[0]);
    s = await acted((h) => (h.openings || 0) !== 1 || String(h.refused || "").length > 0, 60);
    check(`a click higher up on the door keeps it, saying why no window ("${(s.house || {}).refused || ""}")`,
      (s.house || {}).openings === 1 && /over the door/.test((s.house || {}).refused || ""), JSON.stringify(s.house));
    await picture("first_room_window_on_door");
    // The refusal above is still on the state until this click is taken: wait on the house or its line changing.
    const saidBefore = (s.house || {}).said || "";
    await tap((await spots({ faces: [[bay, 1]] })).faces[0]);
    s = await acted((h) => (h.openings || 0) !== 1 || (h.said || "") !== saidBefore, 60);
    check(`a click low on the door takes it out, said so ("${(s.house || {}).said || ""}")`,
      (s.house || {}).openings === 0 && /^Took out a door/.test((s.house || {}).said || ""), JSON.stringify(s.house));
  }
  check("no page errors", errors.length === 0, errors.join("\n        "));
} catch (error) {
  check(`the flow ran to its end: ${error.message}`, false);
  await picture("stopped");
}

writeFileSync(`${out}/house_flow_${W}.json`, JSON.stringify({ when: new Date().toISOString(), url, phone: PHONE,
  actions, seconds: began ? (Date.now() - began) / 1000 : null, results, errors }, null, 2));
log(`\nhouse_flow: ${results.length - failed} PASS, ${failed} FAIL (${actions} actions)`);
await browser.close();
process.exit(failed ? 1 : 0);
