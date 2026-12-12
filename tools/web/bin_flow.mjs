// The parts bin's two additions in a real browser: the Techniques tab, and a
// part found from a photo by Brickognize.
//
//   tools/export.sh web
//   python3 tools/web/serve.py build/web 9063 --parts assets/generated/parts --delay 0 &
//   node tools/web/bin_flow.mjs --url=http://127.0.0.1:9063/ --out=shots/bin_web
//   node tools/web/bin_flow.mjs --url=<preview>/app --bypass=… --out=DIR
//
// At 1280 x 860, by the mouse:
//   1. Techniques, under the parts browser's More… (on a phone the same,
//      the Parts sheet's More… chip and then Techniques, one tap each): its
//      tiles come, the first screenful read.
//   2. Found by typing it: its row first and in sight, no part above it;
//      clicked there, the construction in hand, whole (brickworksState
//      carrying); a click on the baseplate puts it down, 17 more parts; one
//      Ctrl-Z takes all 17 back.
//   3. The camera in the search field: first it says the photo goes to
//      Brickognize, a third party; "Choose a photo" brings up the page's own
//      file chooser; tests/fixtures/photos/3039.jpg, a blue slope (drawn by
//      the app's own renderer, src/dev/photo_search_probe.gd), goes to
//      Brickognize, live, and Slope 45 2 x 2, 3039, comes first in the bin,
//      in blue, the photo's colour, not the red in hand (walk256 S3).
//   4. 3008, 3001, 3039 and 3069b typed: the part itself is the first tile, its
//      prints and stickers folded under it behind a count (search242); the
//      count pressed opens them after it, and pressed again folds them.
//   5. 3001 typed and its tile clicked: Red's swatch says in how many sets
//      it comes in red, as the deployment's /sets/colours_NN.json counts
//      them, and any swatch in sight that says "rare in this colour" names a
//      count of three or fewer (rarity). By the mouse only.
// At 390 x 844, by a finger, as phone_flow.mjs has a phone: the parts sheet,
// Techniques there (More…, Techniques) and the window found by typing and
// tapped as at 1280, the sheet
// going with the pick, a tap on the model putting it down and Undo taking it
// back; the folding, and the camera again with the same photo.
//
// Brickognize answers from the internet, so this needs it up; its failures
// are proved with it stood in for (src/dev/photo_search_stub_probe.gd).
// Pictures of each step go to --out, at both sizes.
import { askApp, clickStill, launch } from "./browser.mjs";
import { mkdirSync } from "node:fs";
import { resolve } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = String(args.url || "http://127.0.0.1:9063/");
const bypass = String(args.bypass || process.env.BW_BYPASS || "");
const first = bypass
  ? `${url}${url.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`
  : url;
const out = resolve(String(args.out || "shots/bin_web"));
const photo = resolve("tests/fixtures/photos/3039.jpg");
mkdirSync(out, { recursive: true });

let failures = 0;
const t0 = Date.now();
const check = (line, passed) => {
  console.log(`  ${passed ? "ok  " : "FAIL"}  ${line}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  if (!passed) failures += 1;
  return passed;
};

const browser = await launch({ quiet: true });

for (const phone of [false, true]) {
  const width = phone ? 390 : 1280;
  const height = phone ? 844 : 860;
  console.log(`\n${width} x ${height}${phone ? " at 3x, by a finger" : ", by the mouse"}`);
  const context = await browser.newContext(phone
    ? { viewport: { width, height }, deviceScaleFactor: 3, isMobile: true, hasTouch: true }
    : { viewport: { width, height } });
  const page = await context.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
  page.on("console", (m) => {
    if (/SCRIPT ERROR|Parse Error|USER ERROR/.test(m.text())) errors.push(m.text().slice(0, 300));
  });
  const choosers = [];
  page.on("filechooser", (chooser) => choosers.push(chooser));
  const state = async () => (await page.evaluate(() => window.brickworksState || {})) || {};
  const controls = async () => (await page.evaluate(() => window.brickworksControls || {})) || {};
  const until = async (test, seconds = 30) => {
    for (let n = 0; n < seconds * 4; n++) {
      const s = await state();
      if (test(s)) return s;
      await page.waitForTimeout(250);
    }
    return state();
  };
  const where = async (name, seconds = 30) => {
    for (let n = 0; n < seconds * 4; n++) {
      const at = (await controls())[name];
      if (at) return at;
      await page.waitForTimeout(250);
    }
    return null;
  };
  const hit = async (at) => {
    if (phone) await page.touchscreen.tap(at.x, at.y);
    else await page.mouse.click(at.x, at.y);
    await page.waitForTimeout(600);
  };
  const press = async (name, seconds = 30) => check(`"${name}" is on the screen`,
    await clickStill(page, name, { find: (n) => where(n, seconds), optional: true, act: hit }));
  const picture = (what) => page.screenshot({ path: `${out}/${width}_${what}.png`, timeout: 120000 })
    .catch((e) => console.log(`  --    no picture ${what}: ${String(e).split("\n")[0]}`));

  await page.goto(first, { waitUntil: "domcontentloaded", timeout: 120000 });
  // The mark at the bar's left: the studio's frame has no Open on a toolbar (rel-m385).
  check("the app came up", Boolean(await where(phone ? "phone_parts" : "app_home", 400)));
  await page.waitForTimeout(Number(args.load || 8000));
  let centre = { x: width / 2, y: height / 2 };
  if (!phone) {
    // A new model, the sample's parts out of the way (placing_flow.mjs).
    await press("new");
    for (let n = 0; n < 10 && (await state()).bricks > 0; n++) {
      await page.keyboard.press("Enter");
      await page.waitForTimeout(1500);
    }
    const view = ((await askApp(page, "Layout")) || {}).view;
    if (view) centre = { x: view[0] + view[2] / 2, y: view[1] + view[3] / 2 };
  }
  if (phone) await press("phone_parts");

  // 1. Techniques: the parts browser's, under its More… (dockfill), on a desk
  // and in a phone's Parts sheet alike, as a person reaches it: More…, then
  // Techniques (phonelook2: the phone's old chip of its own was gone).
  await press("parts_more_kinds", 60);
  await press("techniques", 60);
  // The bin made a row for each of the ninety, "window in a wall" among them
  // wherever it was; the browser's grid makes tiles only for those in sight
  // (virtualised), so its first screenful of constructions is what is read
  // here, and the window is found by typing (2), as a person finds it.
  const tiles = async () => Object.keys(await controls()).filter((k) => k.startsWith("technique "));
  let row = await where("technique window in a wall", 2);
  if (!row) {
    for (let n = 0; n < 240 && (await tiles()).length === 0; n++) await page.waitForTimeout(250);
    row = (await tiles()).length > 0 ? (await controls())[(await tiles())[0]] : null;
  }
  check(`Techniques lists its constructions as tiles (${(await tiles()).slice(0, 3).join(", ")})`, Boolean(row));
  // Their pictures are drawn in a frame or two each; a software renderer
  // takes a while over the first screenful.
  await page.waitForTimeout(phone ? 15000 : 10000);
  await picture("1_techniques");

  // 2. Held whole, put down, and undone: found by typing, as a person finds
  // one of ninety (the search narrows the Techniques). What they see is
  // read, not only what the app lists: on the live site from rel-m267 the
  // window's row was listed, but 2,600 px down under the last search's parts,
  // and the click meant for it reached nothing (bintech, 2026-11-08). On a
  // phone the sheet goes with the pick, as it does for a part, and a tap on
  // the model puts it down.
  if (row) {
    const before = (await state()).bricks;
    await press("part search");
    await page.keyboard.type("window in a wall", { delay: 40 });
    // The list narrowed, as a person waits for it: a fixed wait under load
    // read the list before it answered (placing_flow, rel-m301).
    await until((now) => (now.tile_names || [])[0] === "Window in a wall", 30);
    const narrowed = await where("technique window in a wall", 30);
    const listed = (await state()).tile_names || [];
    const seen = Boolean(narrowed) && !narrowed.clipped
      && narrowed.y - narrowed.h / 2 >= 0 && narrowed.y + narrowed.h / 2 <= height;
    check(`typing narrows them to the window, its row first and in sight (${listed.slice(0, 3).join(", ")}`
      + `${narrowed ? `; its row at ${narrowed.y} of ${height}${narrowed.clipped ? ", cut off" : ""}` : ""})`,
      seen && listed[0] === "Window in a wall" && !(await controls())["technique round tower"]);
    await page.waitForTimeout(4000);
    if (seen) await hit(narrowed);
    const held = await until((s) => s.carrying === true, 60);
    check("choosing it holds it whole", held.carrying === true);
    let down = { bricks: before };
    if (phone) {
      const sheet = ((await askApp(page, "Phone")) || {}).phone || {};
      check(`the sheet went with the pick, the model in sight (${sheet.sheet || "none"})`, !sheet.sheet);
      // The line over the model: what was picked, for a few seconds, then
      // where it goes; never the part last taken, as it was ("Tap to put
      // Brick 2 x 4 down" holding the window).
      await page.waitForTimeout(5000);
      const later = ((await askApp(page, "Phone")) || {}).phone || {};
      check(`the line over the model names it, then says where it goes ("${sheet.hint || ""}", then "${later.hint || ""}")`,
        /window in a wall|^Tap where it goes/i.test(String(sheet.hint || ""))
        && String(later.hint || "").startsWith("Tap where it goes"));
      await picture("2_held");
      // A tap on the model: on the car's roof or the baseplate beside it,
      // wherever the window can stand first.
      const middle = { x: width / 2, y: height * 0.45 };
      for (const [dx, dy] of [[0, 0], [0, -60], [-80, 40], [80, 40], [0, 120], [-100, -40], [100, -40]]) {
        if (!held.carrying) break;
        await page.touchscreen.tap(middle.x + dx, middle.y + dy);
        down = await until((s) => s.bricks > before, 8);
        if (down.bricks > before) break;
      }
      down = await until((s) => s.bricks === before + 17, 30);
      check(`a tap puts it down: ${down.bricks - before} parts more (17)`, down.bricks === before + 17);
    } else {
      const spot = centre;
      for (let n = 0; n < 6; n++) {
        await page.mouse.move(spot.x + n * 3, spot.y, { steps: 2 });
        await page.waitForTimeout(400);
      }
      await page.waitForTimeout(2000);
      await picture("2_held");
      await page.mouse.click(spot.x + 15, spot.y);
      down = await until((s) => s.bricks === before + 17, 60);
      check(`a click puts it down: ${down.bricks - before} parts more (17)`, down.bricks === before + 17);
    }
    await page.waitForTimeout(3000);
    await picture("3_down");
    if (phone) await press("phone_undo");
    else await page.keyboard.press("Control+z");
    const undone = await until((s) => s.bricks === before, 30);
    check(`one ${phone ? "Undo" : "Ctrl-Z"} takes it all back (${undone.bricks} of ${before})`, undone.bricks === before);
    if (phone) {
      // Holding nothing, and the parts sheet up again for what follows: the
      // dock's Delete puts back what is in hand, as the line over the model
      // says (no Select on the dock, phone.png).
      const now = await state();
      if (now.mode === "place" || now.carrying) await press("phone_delete");
      await press("phone_parts");
    }
  }

  // 4. Prints and stickers folded under their part, opened by its count.
  await press("all parts", 30);
  for (const number of ["3008", "3001", "3039", "3069b"]) {
    const box = await where("part search");
    if (!box) break;
    await hit(box);
    await page.keyboard.press("Control+a");
    await page.waitForTimeout(150);
    await page.keyboard.type(number, { delay: 40 });
    const s = await until((now) => (now.found || [])[0] === number, 30);
    const found = s.found || [];
    const fold = await where("first fold", 10);
    check(`${number}: the part itself leads, its prints folded behind a count (${found.slice(0, 4).join(", ")})`,
      found[0] === number && Boolean(fold) && !found.slice(1).some((id) => id.startsWith(number) && /[pd]/.test(id.slice(number.length))));
    await page.waitForTimeout(phone ? 6000 : 3000);
    await picture(`6_${number}_folded`);
    if (!fold) continue;
    await hit(fold);
    const opened = await until((now) => (now.found || []).slice(1).some((id) => id.startsWith(number) && /[pd]/.test(id.slice(number.length))), 20);
    check(`${number}: the count opens them after it (${(opened.found || []).slice(0, 4).join(", ")})`,
      (opened.found || [])[0] === number && (opened.found || []).slice(1).some((id) => id.startsWith(number)));
    await page.waitForTimeout(phone ? 6000 : 3000);
    await picture(`7_${number}_open`);
    const again = await where("first fold", 10);
    if (again) await hit(again);
    const closed = await until((now) => !(now.found || []).slice(1).some((id) => id.startsWith(number) && /[pd]/.test(id.slice(number.length))), 20);
    check(`${number}: and folds them again`, (closed.found || [])[0] === number);
  }

  // 3. A part from a photo. On a phone the Parts sheet up, opened only if it
  // is not: it stands on the dock (phonelook2), so Parts is in reach with
  // the sheet up, and a second press puts it away, as a person's would.
  if (phone && !(await where("phone_sheet_parts", 2))) {
    await press("phone_parts");
  }
  await press("photo search");
  const told = await where("photo choose", 30);
  check("the camera first says where the photo goes, and asks for one", Boolean(told));
  await page.waitForTimeout(1500);
  await picture("4_told");
  if (told) {
    choosers.length = 0;
    await hit(told);
    for (let n = 0; n < 40 && choosers.length === 0; n++) await page.waitForTimeout(250);
    if (check("\"Choose a photo\" brings up the page's file chooser", choosers.length > 0)) {
      const held = (await state()).colour;
      await choosers.shift().setFiles(photo);
      const s = await until((now) => (now.found || [])[0] === "3039", 90);
      check(`Brickognize names it, and Slope 45 2 x 2 comes first (${(s.found || []).slice(0, 3).join(", ")})`,
        (s.found || [])[0] === "3039");
      const blue = await until((now) => now.colour === 1, 10);
      check(`in the photo's colour, blue, not the colour in hand (${held} then ${blue.colour})`,
        blue.colour === 1 && held !== 1);
      await page.waitForTimeout(phone ? 8000 : 5000);
      await picture("5_found");
    }
  }
  // 5. In how many sets the part in hand comes in a colour, on its swatch's
  // tooltip, and "rare in this colour" in three or fewer (rarity): the
  // part's colours file, fetched from the deployment's /sets/ when it is
  // first in hand, said as the page reads the file itself. By the mouse
  // only: a finger's layout puts every tooltip away.
  if (!phone) {
    const box = await where("part search");
    if (box) {
      await hit(box);
      await page.keyboard.press("Control+a");
      await page.waitForTimeout(150);
      await page.keyboard.type("3001", { delay: 40 });
      await until((now) => (now.found || [])[0] === "3001", 30);
      const tile = await where("first part", 10);
      if (tile) await hit(tile);
      const held = await until((now) => now.held === "3001", 20);
      let h = 0;
      for (const byte of new TextEncoder().encode("3001")) h = (h * 31 + byte) % 1000003;
      const file = new URL(`/sets/colours_${String(h % 64).padStart(2, "0")}.json`, page.url()).href;
      const row = (await page.evaluate(async (at) => {
        const answer = await fetch(at);
        return answer.ok ? (await answer.json()).parts["3001"] || [] : [];
      }, file).catch(() => [])) || [];
      const sets = new Map();
      for (let n = 0; n + 1 < row.length; n += 2) sets.set(row[n], row[n + 1]);
      const red = sets.get(4) || 0;
      const line = `3001 comes in it, in ${red.toLocaleString("en-US")} sets`;
      let words = [];
      for (let n = 0; n < 10; n++) {
        words = ((await askApp(page, "Words")) || []).flatMap((w) => String(w).split("\n"));
        if (words.includes(line)) break;
        await page.waitForTimeout(1500);
      }
      const rare = words.filter((w) => /^3001 comes in it, in \d+ sets?: rare in this colour$/.test(w));
      check(`3001 in hand (${held.held}); Red's swatch says "${line}" (${red} in ${file.split("/").pop()}), `
        + `and ${rare.length} swatches in sight say rare`, held.held === "3001" && red > 3 && words.includes(line)
        && rare.every((w) => Number(w.match(/in (\d+) set/)[1]) <= 3));
      await page.keyboard.press("Escape");
      await page.waitForTimeout(600);
    }
  }
  check(`no script error reached the console${errors.length ? `: ${errors.slice(0, 2).join(" | ")}` : ""}`,
    errors.length === 0);
  await context.close();
}

await browser.close();
console.log(failures === 0
  ? "\nbin: Techniques held whole and put down, and a photo's part found, on a desktop and a phone"
  : `\nbin: ${failures} FAILED`);
process.exit(failures === 0 ? 0 : 1);
