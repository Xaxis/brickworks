// Decorated parts in a real browser, as a person adds them by hand: a picture
// from a file printed on a 2 x 2 tile, a sticker stuck across two 1 x 4
// tiles, the plain white 2 x 2 swapped for a printed version the LEGO Group
// made of it (Build > Change parts > Printed versions…), the model taken out as a
// BrickLink Studio .io and brought back in a browser that has never seen it,
// and a Studio file's own print, sticker and Part Designer decal opened.
//
//   node --env-file=.env tools/web/decor_flow.mjs --url=https://<a preview>/app --out=shots/decor_web   (VERCEL_BYPASS, or BW_BYPASS, gets past the preview's login)
//   node tools/web/decor_flow.mjs --url=http://127.0.0.1:8147/index.html --out=…   (a local export)
//
// Opens tests/fixtures/prints/scene.ldr through Open… > From a file; Print…
// with "or print on" 3068b and a photograph through Add a picture… (the
// page's own file input), covered, saved and clicked down; Build > Make > Put
// a sticker on…, a click on the two tiles, filled and saved; a click on the white tile,
// Build > Change parts > Printed versions…, the first print chosen; File > Export >
// BrickLink Studio model (.io), read with Python's zipfile (CustomParts/
// holds the sticker and the print with PE_TEX lines, model.ldr the same as
// TEXMAP); then in a second, empty browser that .io and
// tests/fixtures/studio/decor_2025.io opened. It fails if a control never
// appears, a part is not made or swapped, the .io does not carry ours in
// Studio's form, a model does not come back with its decorated parts
// (window.brickworksState.custom and .parts), or a script error reaches the
// console.
import { clickStill, exportFromFile, launch, menuPath, openColumnFor, openFromFile } from "./browser.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { resolve } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = args.url || "http://127.0.0.1:8147/index.html";
const bypass = process.env.BW_BYPASS || process.env.VERCEL_BYPASS || "";
const first = bypass
  ? `${url}${url.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`
  : url;
const out = resolve(args.out || "shots/decor_web");
mkdirSync(out, { recursive: true });
const photo = args.photo || "/usr/share/backgrounds/Monument_valley_by_orbitelambda.jpg";
const scene = resolve("tests/fixtures/prints/scene.ldr");
const studioFile = resolve("tests/fixtures/studio/decor_2025.io");

const browser = await launch({ quiet: true });
const errors = [];
const said = [];
const t0 = Date.now();
const ok = (passed, line) => {
  const text = `  ${passed ? "ok  " : "FAIL"}  ${line}  [${Math.round((Date.now() - t0) / 1000)}s]`;
  said.push(text);
  console.log(text);
  return passed;
};

async function pageFor(name) {
  const page = await browser.newPage({ viewport: { width: 1400, height: 900 }, acceptDownloads: true });
  // One listener from the start: Playwright catches a file picker only while
  // something listens (studio_flow.mjs says why at length).
  page.choosers = [];
  page.on("filechooser", (chooser) => page.choosers.push(chooser));
  page.on("pageerror", (e) => errors.push(`${name}: ${String(e).slice(0, 200)}`));
  page.on("console", (m) => {
    if (/SCRIPT ERROR|USER ERROR|Parse Error|shader compil/i.test(m.text())) {
      errors.push(`${name}: ${m.text().slice(0, 300)}`);
    }
  });
  return page;
}

function tools(page) {
  const controls = () => page.evaluate(() => window.brickworksControls || {});
  const state = () => page.evaluate(() => window.brickworksState || {});
  async function shot(name) {
    try {
      await page.screenshot({ path: `${out}/${name}`, timeout: 120000 });
    } catch (e) {
      console.log(`  --    no picture ${name}: ${String(e).split("\n")[0]}`);
    }
  }
  async function until(test, seconds, what) {
    for (let n = 0; n < seconds * 2; n++) {
      if (await test()) return true;
      if (n % 10 === 9) await openColumnFor(page, what);
      await page.waitForTimeout(500);
    }
    await shot(`never_${what.replace(/\W+/g, "_")}.png`);
    return false;
  }
  async function where(name, seconds = 120) {
    if (!(await until(async () => Boolean((await controls())[name]), seconds, name))) {
      throw new Error(`the app never showed "${name}"`);
    }
    return (await controls())[name];
  }
  function click(name, seconds = 120) {
    return clickStill(page, name, { find: (n) => where(n, seconds), after: 1500 });
  }
  // A press that opens a file picker, answered with a file; pressed again
  // when no picker came, since the app reads a click a frame or more late.
  async function picked(press, file, what) {
    for (let n = 0; n < 3; n++) {
      page.choosers.length = 0;
      await press(n);
      for (let wait = 0; wait < 60 && page.choosers.length === 0; wait++) {
        await page.waitForTimeout(500);
      }
      const picker = page.choosers.shift();
      if (picker) {
        await picker.setFiles(file);
        return;
      }
      await shot(`no_picker_${what}_${n}.png`);
      await page.waitForTimeout(3000);
    }
    throw new Error(`no file picker came up for ${what}`);
  }
  async function choose(name, file) {
    await picked(() => clickStill(page, name, { find: where }), file, name);
  }
  const open = (file) => openFromFile(page, file, { shots: out });
  async function type(name, words) {
    await click(name);
    await page.keyboard.press("Control+A");
    await page.keyboard.type(words, { delay: 40 });
    await page.keyboard.press("Enter");
    await page.waitForTimeout(1000);
  }
  const custom = async () => (await state()).custom || [];
  const parts = async () => (await state()).parts || [];
  // Where the model's middle is drawn (brickworksLayout.centre). The model
  // is framed in the whole of its room, the notices strip's rows over its
  // top included, so the middle of "view", the room under the strip, lies
  // half a strip below it: with the challenge's line under Show the
  // assistant, a click there for the two tiles put the sticker on the
  // floor beside them (livereds373).
  async function room() {
    await page.evaluate(() => { window.brickworksLayout = null; window.brickworksAskLayout = true; });
    let layout = null;
    await until(async () => Boolean(layout = await page.evaluate(() => window.brickworksLayout || null)), 20, "layout");
    if (layout && layout.centre) return layout.centre;
    return where("view");
  }
  // A part of a colour found as a person finds it, by looking and pointing:
  // points round the room's middle, nearest first, each clicked with Select
  // until it selects one part of that colour; the selection put away again.
  // Up to `most` such points on different parts.
  const AROUND = [];
  for (let dx = -200; dx <= 200; dx += 40) for (let dy = -120; dy <= 120; dy += 30) AROUND.push([dx, dy]);
  AROUND.sort((a, b) => Math.hypot(...a) - Math.hypot(...b));
  async function pointAt(colour, most = 1) {
    const middle = await room();
    const found = [];
    for (const [dx, dy] of AROUND) {
      const at = { x: middle.x + dx, y: middle.y + dy };
      await page.mouse.click(at.x, at.y);
      await page.waitForTimeout(900);
      const s = await state();
      const part = (s.selection || [])[0];
      if (s.selected === 1 && (s.selected_colours || [])[0] === colour && !found.some((f) => f.part === part)) {
        found.push({ ...at, part });
        if (found.length >= most) break;
      }
    }
    await page.keyboard.press("Escape");
    await page.waitForTimeout(800);
    console.log(`  (colour ${colour} found at ${found.map((f) => `${Math.round(f.x)},${Math.round(f.y)}`).join("; ") || "no point"}; the room's middle ${Math.round(middle.x)},${Math.round(middle.y)})`);
    return found;
  }
  return { controls, state, shot, until, where, click, choose, open, type, custom, parts, pointAt };
}

const page = await pageFor("first");
const $ = tools(page);
await page.goto(first, { waitUntil: "domcontentloaded", timeout: 180000 });
// The mark at the bar's left: the studio's frame has no Open on a toolbar (rel-m385).
ok(await $.until(async () => Boolean((await $.controls()).app_home), 400, "app"), "the app came up");
await page.waitForTimeout(Number(args.load || 15000));

await $.open(scene);
ok(await $.until(async () => (await $.state()).bricks === 4 && (await $.parts()).includes("3037"), 120, "scene"),
  `the scene opened through Open… > From a file: ${(await $.state()).bricks} parts`);
await page.waitForTimeout(8000);

// 1. A picture from a file, printed on a 2 x 2 tile and clicked down.
// Build › Make › Print on a part…: the parts dock of the studio's frame has
// no Print button, and the old bin that told "print part" is hidden.
await menuPath(page, "menu_build", ["Make", "Print"], { shots: out });
await $.type("print_other", "3068b");
await $.click("print_on_it");
await $.until(async () => Boolean((await $.controls()).print_area_top), 120, "tile top");
await $.choose("print_add_picture", photo);
ok(await $.until(async () => Boolean((await $.controls()).print_fill), 60, "picture panel"),
  "a photograph from a file on the computer, through Add a picture…");
await $.click("print_fill");
await $.type("print_name", "Valley");
let before = await $.custom();
await $.click("print_save");
ok(await $.until(async () => (await $.custom()).some((id) => /^bw-3068b-p/.test(id) && !before.includes(id)),
  120, "print saved"), `printed and saved: ${(await $.custom()).filter((id) => /^bw-3068b-p/.test(id))}`);
const count = () => page.evaluate(() => window.brickworksBricks || 0);
let bricks = await count();
for (const [x, y] of [[480, 790], [620, 800], [360, 780], [760, 810]]) {
  await page.mouse.move(x - 20, y - 20);
  await page.waitForTimeout(1200);
  await page.mouse.move(x, y);
  await page.waitForTimeout(4000);
  await page.mouse.click(x, y);
  await page.waitForTimeout(3000);
  if ((await count()) > bricks) break;
}
ok((await count()) > bricks, `the printed tile clicked down in the model: ${bricks} parts, then ${await count()}`);
await page.keyboard.press("Escape");
await page.waitForTimeout(2000);
await $.shot("1_printed.png");

// 2. A sticker across the two 1 x 4 tiles in the middle of the model: the
// two red tiles found where they are drawn, the sticker put half way between
// the points found on each (the seam), or on the one found.
const tiles = await $.pointAt(4, 2);
// The plain white 2 x 2 for step 3, found now: once the sticker is on the
// tiles it is a white part too, and a click there picks it.
const whiteFound = await $.pointAt(15);
const viewWas = await $.where("view");
// Build › Make › Put a sticker on…, which asks for a face as the sheet's New
// sticker… does: the old bin's Stickers… that opened the sheet is hidden
// under the studio's frame (the flow stopped at "never showed stickers").
await menuPath(page, "menu_build", ["Make", "Put"], { shots: out });
const view = await $.where("view");
const seam = tiles.length >= 2 ? { x: (tiles[0].x + tiles[1].x) / 2, y: (tiles[0].y + tiles[1].y) / 2 }
  : tiles.length === 1 ? tiles[0] : view;
// The view moved by Stickers… (a column opened): the point moves with it.
seam.x += view.x - viewWas.x;
seam.y += view.y - viewWas.y;
await page.mouse.click(seam.x, seam.y);
await page.waitForTimeout(2000);
const canvas = await $.where("print_canvas");
await $.click("print_tool_fill");
await $.click("print_ink_1");
await page.mouse.click(canvas.x, canvas.y);
await page.waitForTimeout(1000);
await $.type("print_name", "Blue Street");
before = await $.custom();
await $.click("print_save");
ok(await $.until(async () => (await $.custom()).some((id) => /^bw-st-/.test(id) && !before.includes(id)),
  120, "sticker saved"), "a sticker drawn, saved and stuck on the two tiles");
await page.waitForTimeout(4000);
await $.shot("2_sticker.png");

// 3. A tile swapped for a printed version: the plain white 2 x 2 to the left
// of the two tiles the sticker covers (a click on those picks the sticker),
// then Build > Change parts > Printed versions…. Where it is drawn is where the scene's
// view puts it; a few points round there, the first that picks a part with
// versions. A window under 1600 across shows one column beside the model,
// and with the parts open the selection gets a short card under the bin
// (Inspector.compact, 2026-10-30), its versions down the right in
// Properties: so Properties is opened by its rail, as a person does, and
// the view, narrower or wider for it, is read again before each click.
await page.keyboard.press("Escape");
await page.waitForTimeout(1500);
let picked = false;
// The white tile where it was found before the sticker, then points round the view's
// middle (each read again, as the column opened moves it).
const viewNow = await $.where("view");
const white = whiteFound.map((w) => ({ x: w.x + viewNow.x - viewWas.x, y: w.y + viewNow.y - viewWas.y }));
for (const aim of [...white, ...[[-206, 50], [-196, 44], [-216, 56], [-190, 60], [-226, 40], [-206, 30],
  [-60, 40], [60, 20], [-120, 60]]]) {
  const at = Array.isArray(aim) ? await $.where("view") : null;
  await page.mouse.click(at ? at.x + aim[0] : aim.x, at ? at.y + aim[1] : aim.y);
  await page.waitForTimeout(2500);
  if ((await $.state()).selected !== 1) continue;
  // Build › Change parts › Printed versions…: the studio's frame's
  // Properties has no Printed versions…, the old Inspector's prop_versions
  // is hidden (the flow stopped at "never showed prop_versions", stale4),
  // and the row does nothing unless the part picked was printed.
  await menuPath(page, "menu_build", ["Change", "Printed"], { shots: out });
  if (await $.until(async () => Boolean((await $.controls()).version_1), 20, "versions")) {
    picked = true;
    break;
  }
  await page.keyboard.press("Escape");
  await page.waitForTimeout(1000);
}
ok(picked, "a click on a tile picks it, and Build › Change parts › Printed versions… offers its prints");
const versionsBefore = new Set(await $.parts());
ok(await $.until(async () => Boolean((await $.controls()).version_1), 120, "versions"),
  "Printed versions… shows the prints the LEGO Group made of it");
await page.waitForTimeout(6000);
await $.shot("3_versions.png");
await $.click("version_1");
ok(await $.until(async () => (await $.parts()).some((id) => /^3068b[pd]/.test(id) && !versionsBefore.has(id)),
  120, "swapped"), `swapped where it stands for ${(await $.parts()).filter((id) => /^3068b[pd]/.test(id))}`);
await page.waitForTimeout(4000);
await $.shot("4_swapped.png");

// 4. Out as a Studio file, ours carried in Studio's form.
const download = await exportFromFile(page, "BrickLink Studio model", { shots: out });
ok(Boolean(download), `File > Export > BrickLink Studio model downloads ${download ? download.suggestedFilename() : "nothing"}`);
const exported = `${out}/decorated.io`;
let members = {};
if (download) {
  await download.saveAs(exported);
  try {
    members = JSON.parse(execFileSync("python3", ["-I", "-c", `
import json, sys, zipfile
z = zipfile.ZipFile(sys.argv[1])
assert z.testzip() is None
ldr = z.read("model.ldr").decode("utf-8")
custom = {n: z.read(n).decode("utf-8") for n in z.namelist() if n.startswith("CustomParts/")}
print(json.dumps({"names": z.namelist(), "texmap": ldr.count("!TEXMAP START"),
                  "data": ldr.count("0 !DATA "),
                  "custom": {n: [t.count("PE_TEX_INFO"), t.count("PE_TEX_PATH"), "!TEXMAP" in t]
                             for n, t in custom.items()}}))
`, exported], { encoding: "utf8" }));
  } catch (e) {
    members = { error: String(e.stderr || e).slice(0, 300) };
  }
}
const carried = members.custom || {};
const studioForm = Object.entries(carried).filter(([, c]) => c[0] >= 1 && c[1] >= 1 && !c[2]).map(([n]) => n);
ok(studioForm.some((n) => /bw-st-/.test(n)) && studioForm.some((n) => /bw-3068b-p/.test(n)),
  `its CustomParts/ carry the sticker and the print with Studio's PE_TEX lines: ${JSON.stringify(carried)}`);
ok(members.texmap >= 2 && members.data >= 2,
  `and its model.ldr the same as LDraw has them: ${members.texmap} TEXMAP blocks, ${members.data} pictures as !DATA`);
await page.close();

// 5. Brought back in a browser that has never seen any of it, and a Studio
// file's own print, sticker and Part Designer decal opened.
const fresh = await pageFor("second");
const $$ = tools(fresh);
await fresh.goto(first, { waitUntil: "domcontentloaded", timeout: 180000 });
ok(await $$.until(async () => Boolean((await $$.controls()).app_home), 400, "app again"),
  "a second browser, with nothing kept, came up");
await fresh.waitForTimeout(Number(args.load || 15000));
if (download) {
  await $$.open(exported);
  ok(await $$.until(async () => {
    const made = await $$.custom();
    const now = await $$.parts();
    return made.some((id) => /^bw-st-/.test(id)) && made.some((id) => /^bw-3068b-p/.test(id))
      && now.some((id) => /^3068b[pd]/.test(id));
  }, 240, "io reopened"), `the .io opens with its print, its sticker and the printed version: [${await $$.custom()}]`);
  await fresh.waitForTimeout(8000);
  await $$.shot("5_reopened.png");
}
await $$.open(studioFile);
ok(await $$.until(async () => {
  const made = await $$.custom();
  return ["bl_3068pb9001", "bl_2431pb9002", "m1a2b3c4_2025408_170000"].every((id) => made.includes(id));
}, 240, "studio file"), `a Studio file's print, sticker and Part Designer decal open: [${(await $$.custom()).filter((id) => !/^bw-/.test(id))}]`);
await fresh.waitForTimeout(8000);
await $$.shot("6_studio_file.png");
await browser.close();

for (const line of errors.slice(0, 8)) console.log(`  error: ${line}`);
const failed = said.filter((l) => l.includes("FAIL")).length + errors.length;
writeFileSync(`${out}/result.txt`, said.join("\n") + "\n");
console.log(failed
  ? `decor flow: ${failed} problem(s); screenshots in ${out}`
  : `decor flow: a picture printed from a file, a sticker stuck on, a tile swapped for a printed version, a .io out and in, and a Studio file's decorations, in the browser; screenshots in ${out}`);
process.exit(failed ? 1 : 0);
