// The app on a phone, built for a finger: a small house built by touch alone
// at 390 x 844, 430 x 932 and 844 x 390, at three device pixels to the point, with
// touch events (Chromium's phone emulation), in SwiftShader.
//
//   tools/export.sh web
//   set -a; . ./.env; set +a
//   node tools/web/relay_server.mjs 8811 --static=build/web &
//   node tools/web/phone_flow.mjs --url=http://127.0.0.1:8811/app --out=shots/phone
//   BW_BYPASS=… node tools/web/phone_flow.mjs --url=<preview>/app --out=DIR
//
// A local export behind the relay, as a deployment serves it (read-only is enough), never serve.py: its
// /api/account says the deployment has no accounts, and the app then takes the checks' kept session for
// a sign-out. The start is a guest's first visit and step 14's Welcome back is put away under the flow
// (phonepolish, 12-18: searchpages' reds at 390 and 430). Step 0 says so when the start is not signed in.
//
// At each size, and held sideways at 844 x 390 (walk180's P1: the desktop
// shrunk, 14-point buttons, 9-point swatches, a drawer over half the model,
// "right-click" and "Shift-drag"; phone, 2026-10-30: on its side no part
// could be picked):
//
//   0. A person's start at plain /app, signed in as the checks' account:
//      Welcome back over a bare baseplate, put away by a tap on its x.
//   1. The phone layout is on (window.brickworksControls names its row);
//      Fit clear of the toast over the model, where the notices strip was (walk256 T2: it sat
//      over "Show the assistant").
//   2. More: the menus' names, File to Help, their commands folded under
//      them (walk256 T2: every command at once, one long list); File
//      tapped opens it, and New: a model of its own.
//   3. Parts: the sheet comes up at its half stop, two whole rows of parts
//      and the colours' line, standing on the row of tools, the model above
//      it; its handle swiped up takes the whole screen, and down again half. On a
//      phone on its side (844 x 390) it comes up whole: half was its head
//      and not one part (PhoneShell.HALF_LEAST).
//   4. Searched for a 2 x 4 brick, its tile tapped: in hand, the sheet gone.
//      A 1 x 2 brick, which has its prints folded under it: a tap on its
//      picture takes it, and only its "+N", a fingertip, opens them
//      (walk256 T1: the first tap opened them).
//   5. Six of them tapped down on the baseplate.
//   6. A door searched for and tapped down; a roof slope likewise.
//   7. Select, then a brick tapped: selected. Colour: big swatches, the
//      colour in hand in sight as they open; blue, tapped where it shows,
//      paints it (the part's colour read from the page).
//   8. Undo: the paint undone.
//   9. Two fingers dragged across the model turn the view; spread, they zoom,
//      in the room the sheets leave the model.
//  10. A finger held on a part, where it is drawn now: its actions, the
//      desktop's right-click menu.
//  11. More: every menu's commands.
//  12. The Wall tool from More: its panel's looks, height and words (uxaudit9 #2).
//  13. My collection from More: a sheet, one control to a line (uxaudit10 #10).
//  14. Welcome back (a new visit to /app, the house kept here): a sheet, its title beside
//      a 44-point x, New model and Open… at its foot (uxaudit10 #10).
//
// At every one of those the app is asked (window.brickworksAskPhone) for
// every target a finger has on the screen and every line of text, in points:
// no target under 44 on either side, no text under 12, nothing off the
// screen. Pictures of each go to --out, <size>_<n>_<what>.png, to look at.
import { answerStart, askApp, caughtUpPicture, clickStill, launch, reachByFinger, START_MS } from "./browser.mjs";
import { canSignIn } from "./session.mjs";
import { mkdirSync } from "node:fs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = String(args.url || "http://127.0.0.1:8811/");
const bypass = String(args.bypass || process.env.BW_BYPASS || "");
const first = bypass
  ? `${url}${url.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`
  : url;
const out = String(args.out || "shots/phone");
const SIZES = String(args.sizes || "390x844,430x932,844x390").split(",");
mkdirSync(out, { recursive: true });

let failed = 0;
const t0 = Date.now();
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  if (!ok) failed += 1;
  return ok;
};
const say = (what) => console.log(`  --    ${what}`);

// A person's browser, signed in as the checks' shared account (browser.mjs launch()), at a plain /app: the
// start a returning builder meets on their phone, Welcome back over a bare baseplate, put away by its x as a
// finger puts it away, and the late code arriving whenever it does (personflows, 12-12).
const browser = await launch();
try {
  for (const size of SIZES) {
    const [width, height] = size.split("x").map(Number);
    console.log(`\n${width} x ${height} at 3x, by a finger`);
    const context = await browser.newContext({ viewport: { width, height }, deviceScaleFactor: 3,
      isMobile: true, hasTouch: true });
    const page = await context.newPage();
    const errors = [];
    page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
    page.on("console", (m) => {
      if (/SCRIPT ERROR|Parse Error|USER ERROR/.test(m.text())) errors.push(m.text().slice(0, 300));
    });
    const cdp = await context.newCDPSession(page);
    let shot = 0;
    // A picture waits for a frame, drawn in software: one of a page just up
    // took over 30 s at load 40 and held rel-m236. It is not judged, so it
    // has as long as a page has to come up. And it waits for the drawing to
    // catch up: Welcome back's was the studio from before its sheet (reds22).
    const picture = async (what) => {
      shot += 1;
      await caughtUpPicture(page, { path: `${out}/${width}_${String(shot).padStart(2, "0")}_${what}.png`,
        timeout: START_MS });
    };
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
    const tap = async (at) => { await page.touchscreen.tap(at.x, at.y); await page.waitForTimeout(450); };
    const press = async (name) => {
      if (await clickStill(page, name, { find: where, optional: true, act: tap })) return true;
      check(`"${name}" is on the screen`, false);
      return false;
    };
    const touch = (type, points) => cdp.send("Input.dispatchTouchEvent", { type,
      touchPoints: points.map((p, i) => ({ x: p.x, y: p.y, id: i + 1, radiusX: 4, radiusY: 4, force: 1 })) });
    // One finger dragged from a to b in steps, held [still] ms where it ends
    // before it lifts, as a person stops a list where they want it (lifted
    // moving, a list glides on).
    const drag = async (a, b, steps = 10, still = 0) => {
      await touch("touchStart", [a]);
      for (let n = 1; n <= steps; n++) {
        await touch("touchMove", [{ x: a.x + (b.x - a.x) * n / steps, y: a.y + (b.y - a.y) * n / steps }]);
        await page.waitForTimeout(40);
      }
      if (still > 0) await page.waitForTimeout(still);
      await touch("touchEnd", []);
      await page.waitForTimeout(500);
    };
    // A target in a sheet below the screen's foot, brought into sight by a
    // finger's drag as a person scrolls (a phone on its side shows four rows
    // of the colours: blue, under the foot, was tapped where it could not be
    // seen), and read again once it stands still (Main._page_places). Or
    // cut off by the list it is in, as the app says (clipped, the list's
    // part that shows): on its side More ends at the status line, and
    // File's New stood half under the list's foot, its middle on that line,
    // where a tap met the line and no New was made (rel-m408). Dragged on
    // the list itself, toward it; told no list, down the target's own
    // column: on its side the screen's middle is the model beside the sheet,
    // and a swatch whole at the foot was "reached" by a drag on the model
    // that put Colour away (sideways). Whole on the screen and not cut off
    // is in sight: nothing dragged.
    // Each drag measured from where it stands once the list has come to rest, however long a loaded box takes
    // (browser.mjs reachByFinger: tablet_flow's Dark Blue, rel-m472, rel-m490, rel-m492).
    const reach = (name, seconds = 5) => reachByFinger(page, name, { look: where, drag, foot: height, seconds, say });
    // Whole on the screen and not cut off by its list: where a finger can
    // see what it taps.
    const inSight = (at) => Boolean(at) && !at.clipped && at.y - at.h / 2 >= 0
      && at.y + at.h / 2 <= height && at.x - at.w / 2 >= 0 && at.x + at.w / 2 <= width;
    // What a finger has and what is said, asked of the app, and judged.
    const audit = async (what) => {
      await page.waitForTimeout(700);
      const told = await askApp(page, "Phone");
      await picture(what);
      if (!check(`${what}: the app said what is on the screen`, Boolean(told))) return null;
      const small = told.targets.filter((t) => t.box[2] < 44 || t.box[3] < 44);
      const tiny = told.texts.filter((t) => t.px < 12);
      const off = told.targets.concat(told.texts).filter((t) => t.off);
      check(`${what}: ${told.targets.length} targets, none under 44 points`
        + (small.length ? ` (${small.slice(0, 4).map((t) => `${t.name} ${t.box[2]}x${t.box[3]}`).join("; ")})` : ""),
        small.length === 0 && told.targets.length > 0);
      check(`${what}: ${told.texts.length} lines of text, none under 12 points`
        + (tiny.length ? ` (${tiny.slice(0, 4).map((t) => `"${t.text}" ${t.px}`).join("; ")})` : ""),
        tiny.length === 0);
      check(`${what}: nothing off the screen`
        + (off.length ? ` (${off.slice(0, 4).map((t) => `${t.name} at ${t.box}`).join("; ")})` : ""),
        off.length === 0);
      // No notice over the model past 15% of the screen (uxaudit11 #10, loopfixC): the storage warning stood
      // seven lines and three buttons over half a phone on a return, and under every sheet opened after it.
      const strip = Number(((await state()).storage || {}).strip || 0);
      check(`${what}: no notice over the model past 15% of the screen (${Math.round(strip * 100)}%)`, strip <= 0.15);
      return told;
    };
    const sheet = async () => ((await page.evaluate(() => window.brickworksPhone)) || {}).phone || {};
    const sheetNow = async () => ((await askApp(page, "Phone")) || {}).phone || {};
    // A row of More: its feature's tile tapped first, as a finger opens it
    // (More is a grid of the app's features, uxfixI), back to the grid first
    // from another feature's sheet. The page is told, while More shows its
    // grid, the tile each command is under (PhoneShell.state's more_map).
    const moreRow = async (row) => {
      let at = (await controls())[`phone_row_${row}`];
      if (at) return (await reach(`phone_row_${row}`)) || at;
      if ((await sheetNow()).more) {
        const back = await reach("phone_sheet_more_back", 15);
        if (back) await tap(back);
        for (let n = 0; n < 60 && (await sheetNow()).more; n++) await page.waitForTimeout(250);
      }
      let map = {};
      for (let n = 0; n < 40 && !Object.keys(map).length; n++) {
        map = (await sheetNow()).more_map || {};
        if (!Object.keys(map).length) await page.waitForTimeout(250);
      }
      const tile = map[row];
      if (!tile) return null;
      const box = await reach(`phone_tile_${tile}`, 15);
      if (!box) return null;
      await tap(box);
      // Told within a second or two: the page hears twice a second.
      for (let n = 0; n < 60 && !at; n++) {
        await page.waitForTimeout(250);
        at = (await controls())[`phone_row_${row}`];
      }
      return at ? (await reach(`phone_row_${row}`)) || at : null;
    };
    const layout = () => askApp(page, "Layout");
    const take = async (query) => {
      await press("phone_parts");
      const box = await where("part search");
      if (!box) return false;
      await tap(box);
      await page.keyboard.press("Control+a");
      await page.waitForTimeout(150);
      await page.keyboard.type(query, { delay: 40 });
      // The part listed first before its tile is tapped: a fixed wait under
      // load tapped the last search's (placing_flow, rel-m301).
      await until((now) => (now.found || [])[0] === query, 30);
      const tile = await where("first part", 20);
      if (!tile) return false;
      const found = (await state()).found || [];
      await tap(tile);
      const s = await until((now) => now.mode === "place" && String(now.held || "") === String(found[0] || ""), 20);
      return s.mode === "place" ? String(s.held) : "";
    };
    // A tap on the model that put a part down, near a point: a step aside
    // if the first spot takes nothing (a part already there).
    const putDown = async (at) => {
      const before = (await state()).bricks || 0;
      for (const [dx, dy] of [[0, 0], [14, 0], [0, 14], [-14, 0], [0, -14], [28, 10]]) {
        await tap({ x: at.x + dx, y: at.y + dy });
        const s = await until((now) => (now.bricks || 0) > before, 6);
        if ((s.bricks || 0) > before) return true;
      }
      return false;
    };

    // A new visit (step 14) is a new tab's: nothing of this tab's session, which brings its own model back.
    await context.addInitScript(() => {
      try { if (window.name === "bw-new-visit") { sessionStorage.clear(); window.name = ""; } } catch {}
    });
    // 0. The start a person meets at /app: Welcome back signed in (the first visit's Welcome signed out), put
    // away by its x, tapped where it is drawn.
    await page.goto(first, { waitUntil: "domcontentloaded", timeout: 180000 });
    const met = await answerStart(page, "close", { act: tap });
    check(`the start met at /app (${met.met === "back" ? "Welcome back" : met.met === "welcome" ? "the first visit's Welcome"
      : "none"}), put away by a tap on its x`, Boolean(met.met) && met.done);
    // Signed in as the flow is (see its header): anything else here is how it was run, not the app.
    if (canSignIn()) {
      const who = (await page.evaluate(() => (window.brickworksAccount || {}).state).catch(() => "")) || "unknown";
      const how = who === "not_needed"
        ? ": this deployment has no accounts, as serve.py has; run the flow behind tools/web/relay_server.mjs --static=build/web"
        : "";
      check(`the start is signed in as the checks' account (${who}${how})`, who === "signed_in");
    }
    // 1. The phone layout.
    const row = await where("phone_parts", 300);
    if (!check("the phone layout is on: its row along the foot", Boolean(row))) {
      await picture("never");
      await context.close();
      continue;
    }
    await until((s) => (s.awaited || 0) === 0 && s.mode, 120);
    await audit("ready");
    // What was just said is a toast that fades (BwToast, questions), where the
    // notices strip stood: Fit is held clear of the newest one up, the hint a
    // first visit shows.
    const panels = ((await layout()) || {}).panels || {};
    const strip = panels.toast || panels.notices;
    // Fit is on the top bar on a tablet and a phone on its side (uxfixA);
    // on a phone held upright it is More's first tile, nothing over the model
    // (phone.png, studio3), and is looked for there (step 2).
    const fitBox = await where("phone_fit", 5);
    if (!fitBox) console.log("  --    no Fit on the bar: an upright phone's is More's first tile");
    if (strip && fitBox) {
      const fitTop = fitBox.y - fitBox.h / 2;
      const apart = fitTop >= strip[1] + strip[3] || fitBox.y + fitBox.h / 2 <= strip[1]
        || fitBox.x + fitBox.w / 2 <= strip[0] || fitBox.x - fitBox.w / 2 >= strip[0] + strip[2];
      check(`Fit (${Math.round(fitTop)} to ${Math.round(fitTop + fitBox.h)}) clear of the toast `
        + `(${strip[1]} to ${strip[1] + strip[3]})`, apart);
    } else if (fitBox) {
      console.log("  --    no toast up as the layout settled: nothing for Fit to stand clear of");
    }

    // 2. A model of its own.
    await press("phone_more");
    check("More: a sheet of the app's features", (await sheetNow()).sheet === "More");
    if (!fitBox) check("More: Fit among its tiles, where an upright phone keeps it", Boolean(await where("phone_quick_fit", 10)));
    // Each name told once it stands still (Main._page_places): looked for
    // up to 15 s, not read once as the sheet comes up. A grid of tiles
    // (uxfixI), no menu tree and none of its rows.
    let named = await controls();
    let tiles = [];
    for (let n = 0; n < 60; n++) {
      named = await controls();
      tiles = ["open", "steps", "booklet", "render", "parts_list", "collection", "together", "edit", "help"]
        .filter((m) => named[`phone_tile_${m}`]);
      if (tiles.length === 9) break;
      await page.waitForTimeout(250);
    }
    const menuRows = Object.keys(named).filter((k) => k.startsWith("phone_row_") || k.startsWith("phone_section_"));
    check(`More: the features' tiles, ${tiles.length} of 9 looked for, no menu tree (${menuRows.length} rows shown)`,
      tiles.length === 9 && menuRows.length === 0);
    await audit("more");
    if (named.phone_tile_open) {
      await tap((await reach("phone_tile_open")) || named.phone_tile_open);
      // Told the rows within a second or two: the page hears twice a second.
      let filed = 0;
      for (let n = 0; n < 20 && filed === 0; n++) {
        await page.waitForTimeout(250);
        named = await controls();
        filed = Object.keys(named).filter((k) => k.startsWith("phone_row_")).length;
      }
      check(`Open tapped: its own sheet in More's place (${filed} rows), a way back to the grid`,
        filed >= 4 && !named.phone_row_undo && Boolean(named.phone_row_new) && Boolean(named.phone_sheet_more_back));
      await audit("more_file");
    }
    const newRow = await moreRow("new");
    if (check("More has File's New", Boolean(newRow))) {
      await tap(newRow);
      const discard = await where("new_discard", 3);
      if (discard) await tap(discard);
    }
    let s = await until((now) => now.bricks === 0, 20);
    check(`New: an empty model (${s.bricks} parts)`, s.bricks === 0);

    // 3. The parts sheet, and its handle.
    await press("phone_parts");
    let phone = await sheetNow();
    // On its side a phone's parts are a panel beside the model, the rest of
    // the model shown (PhoneShell.side, phonesizes): coming up from the
    // foot they were the whole screen, half being their head alone.
    const halves = height * 0.5 >= 300;
    const sideways = width > height;
    check(`Parts: ${sideways ? "a panel beside the model, on its side," : "a sheet half the screen high"} (${phone.sheet} ${phone.sheet_state})`,
      phone.sheet === "Parts" && phone.sheet_state === (sideways ? "side" : "half"));
    const handle = await where("phone_sheet_parts");
    if (sideways && handle) {
      check(`and the model beside it, past its edge (panel's right ${handle.x + handle.w / 2} of ${width})`,
        handle.x + handle.w / 2 < width * 0.6);
    }
    if (!halves) await audit(sideways ? "parts_side" : "parts_full");
    if (handle && halves) {
      // Its half stop is two whole rows of parts and the colours' line under
      // them, standing on the row of tools (phone.png, phonelook2): the
      // model shows above it, if less than half the screen.
      const dock = await where("phone_parts");
      check(`the model shows above it (sheet's top at ${handle.y - handle.h / 2} of ${height}), the tools under it`,
        handle.y - handle.h / 2 > height * 0.15 && Boolean(dock) && dock.y - dock.h / 2 >= handle.y - handle.h / 2);
      await audit("parts_half");
      await drag({ x: handle.x, y: handle.y }, { x: handle.x, y: 120 }, 8);
      phone = await sheetNow();
      check(`its handle swiped up: the whole screen (${phone.sheet_state})`, phone.sheet_state === "full");
      await audit("parts_full");
      const top = await where("phone_sheet_parts");
      await drag({ x: top.x, y: top.y }, { x: top.x, y: height * 0.5 }, 8);
      phone = await sheetNow();
      check(`and down: half again (${phone.sheet_state})`, phone.sheet_state === "half");
    }
    await press("phone_parts");

    // 4. A 2 x 4 brick, by searching.
    let held = await take("3004");
    check(`searched "3004", a part with prints folded under it, and tapped its tile: in hand (${held})`,
      held === "3004");
    // Its picture, where a person taps a part, not the tile's middle: let
    // go of it first, by the dock's Delete as the line says (the dock has
    // no Select, phone.png), and the sheet opened again on the same search.
    await press("phone_delete");
    s = await until((now) => now.mode === "select" && !now.carrying, 5);
    check(`Delete with a part in hand puts it back: nothing in hand (${s.mode}), nothing taken off`,
      s.mode === "select");
    await press("phone_parts");
    const tile = await where("first part", 20);
    let fold = await where("first fold", 5);
    const folded = (await state()).found || [];
    check(`its "+N" a fingertip (${fold ? `${fold.w} x ${fold.h}` : "none"}), the prints folded (${folded.slice(0, 3).join(", ")})`,
      Boolean(fold) && fold.w >= 44 && fold.h >= 44 && !String(folded[1] || "").startsWith("3004p"));
    if (tile) await tap({ x: tile.x, y: tile.y - tile.h / 2 + tile.h * 0.4 });
    s = await until((now) => now.mode === "place" && now.held === "3004", 10);
    check(`a tap on its picture takes it (${s.mode}, ${s.held}) and opens nothing (${(s.found || []).slice(0, 3).join(", ")})`,
      s.mode === "place" && s.held === "3004" && !String((s.found || [])[1] || "").startsWith("3004p"));
    if (!(await sheetNow()).sheet) await press("phone_parts");
    fold = await where("first fold", 10);
    if (fold) await tap(fold);
    s = await until((now) => String((now.found || [])[1] || "").startsWith("3004p"), 10);
    check(`its "+N" tapped opens the prints (${(s.found || []).slice(0, 3).join(", ")})`,
      String((s.found || [])[1] || "").startsWith("3004p"));
    await audit("prints_open");
    fold = await where("first fold", 10);
    if (fold) await tap(fold);
    s = await until((now) => !String((now.found || [])[1] || "").startsWith("3004p"), 10);
    check("and again folds them", !String((s.found || [])[1] || "").startsWith("3004p"));
    if ((await sheetNow()).sheet) await press("phone_parts");
    held = await take("3001");
    check(`searched "3001" and tapped its tile: in hand (${held})`, held === "3001");
    phone = await sheetNow();
    check(`the sheet went with the pick (${phone.sheet || "none"})`, !phone.sheet);
    await audit("in_hand");

    // 5. Six bricks, on the baseplate's middle, framed by Fit: over the model,
    // or More's tile on a phone held upright.
    if (fitBox) await press("phone_fit");
    else {
      await press("phone_more");
      await press("phone_quick_fit");
      if ((await sheetNow()).sheet) await press("phone_more");
    }
    await page.waitForTimeout(1500);
    const laid = await layout();
    const middle = laid && laid.centre ? { x: laid.centre.x, y: laid.centre.y } : { x: width / 2, y: height / 2 };
    say(`the baseplate's middle at ${Math.round(middle.x)}, ${Math.round(middle.y)}`);
    const spots = [[-50, -20], [0, -20], [50, -20], [-50, 25], [0, 25], [50, 25]];
    let down = 0;
    for (const [dx, dy] of spots) {
      if (await putDown({ x: middle.x + dx, y: middle.y + dy })) down += 1;
    }
    s = await state();
    check(`six bricks tapped down (${down} of 6, ${s.bricks} on the baseplate)`, down === 6);
    await audit("six_bricks");

    // 6. A door and a roof.
    held = await take("60596");
    check(`a door frame tapped down (${held})`, held === "60596" && await putDown({ x: middle.x + 100, y: middle.y }));
    held = await take("3039");
    check(`a roof slope tapped down (${held})`, held === "3039" && await putDown({ x: middle.x, y: middle.y - 20 }));
    s = await state();
    check(`the house: ${s.bricks} parts (${(s.parts || []).join(", ")})`, s.bricks >= 8);
    await audit("house");

    // 7. Recolour one: what is in hand put back (Delete, as the line says),
    // a tap on a brick, Colour, blue.
    const parts = s.bricks;
    if (s.mode === "place" || s.carrying) await press("phone_delete");
    s = await until((now) => now.mode === "select" && !now.carrying, 5);
    check(`Delete: nothing in hand (${s.mode}), no part taken off (${s.bricks} of ${parts})`,
      s.mode === "select" && s.bricks === parts);
    const targets = ((await layout()) || {}).targets || [];
    const brick = targets.find((t) => t.part === "3001") || targets[0];
    if (check(`a part on the screen to tap (${targets.length} found)`, Boolean(brick))) {
      await tap({ x: brick.x, y: brick.y });
      s = await until((now) => now.selected === 1, 6);
      check(`tapped: it is selected (${s.selected})`, s.selected === 1);
      const own = (s.selected_colours || [])[0];
      await press("phone_colour");
      phone = await sheetNow();
      check(`Colour: the swatch sheet (${phone.sheet})`, phone.sheet === "Colour");
      // It opens on the colour in hand, the common ones round it
      // (ColourPicker.common): on its side, three swatches across, it
      // opened at Solid's greys, the part's red a row under the foot and
      // Blue sixteen (rel-m413).
      const inHand = await where(`phone_swatch_${own}`, 5);
      check(`it opens with the colour in hand in sight (${own}: ${inHand
        ? `at ${inHand.x}, ${inHand.y}${inHand.clipped ? ", cut off by its list" : ""}` : "none"})`, inSight(inHand));
      // Blue, brought into sight by a finger if the list cuts it off, and
      // tapped only where it shows: given up on under the foot, it was
      // tapped off the screen, nothing painted, and Undo took the roof back
      // instead (rel-m413).
      const blue = await reach("phone_swatch_1");
      await audit("colours");
      if (check(`a blue swatch in sight to tap (${blue ? `at ${blue.x}, ${blue.y}${blue.clipped ? ", cut off by its list" : ""}` : "none"})`,
        inSight(blue))) {
        const was = await page.evaluate(() => window.brickworksPhone && window.brickworksPhone.phone);
        await tap(blue);
        const painted = await until((now) => (now.selected_colours || []).includes(1), 6);
        check(`blue tapped: the selected brick is blue (${JSON.stringify(painted.selected_colours)})`,
          (painted.selected_colours || []).includes(1));
        void was;
      }
      // 8. Undo.
      await press("phone_undo");
      s = await until((now) => !(now.selected_colours || []).includes(1), 6);
      check(`Undo: the paint undone (${JSON.stringify(s.selected_colours)})`,
        !(s.selected_colours || []).includes(1));
      await audit("undone");

      // 10. A finger held on it: its actions.
      // Held as a person holds: still, until something comes (a drawn frame
      // on SwiftShader under load can take longer than the hold itself),
      // where the part is drawn now: a sheet beside the model on its side
      // gives the model the room beside it, and the part moves with it
      // (held where it had been, the finger met the baseplate, rel-m413).
      // Under the studio's frame the ring of its actions comes up under the
      // finger (the radial menu, 12-06), its More the part's whole sheet as
      // the right-click menu has it (Main._radial_more).
      await page.waitForTimeout(1500);
      const again = (((await layout()) || {}).targets || []).find((t) => t.brick === brick.brick) || brick;
      await touch("touchStart", [{ x: again.x, y: again.y }]);
      let ring = [];
      const theirs = (sheet) => Boolean(sheet) && !["Parts", "Colour", "More"].includes(sheet);
      for (let n = 0; n < 8; n++) {
        await page.waitForTimeout(500);
        ring = Object.keys(await controls()).filter((k) => k.startsWith("ring_"));
        if (ring.length || theirs((await sheetNow()).sheet)) break;
      }
      await touch("touchEnd", []);
      await page.waitForTimeout(600);
      check(`a finger held on a part: the ring of its actions (${ring.join(", ")})`,
        ring.includes("ring_more") && ring.length >= 6);
      const more = ring.includes("ring_more") ? await where("ring_more", 5) : null;
      if (more) {
        await tap(more);
        for (let n = 0; n < 8 && !theirs((await sheetNow()).sheet); n++) await page.waitForTimeout(500);
      }
      phone = await sheetNow();
      check(`...its More: the part's actions (${phone.sheet})`, Boolean(phone.sheet)
        && !["Parts", "Colour", "More"].includes(phone.sheet));
      const actions = await audit("held");
      const rows = (actions ? actions.targets : []).filter((t) => /row_/.test(t.name)).length;
      check(`with the right-click menu's rows (${rows})`, rows >= 6);
      const done = await where(`phone_sheet_${String(phone.sheet || "").toLowerCase().replace(/ /g, "_")}_done`, 3);
      if (done) await tap(done);
      s = await state();
      check(`and nothing was taken off by the hold (${s.bricks} parts)`, s.bricks >= 8);
    }

    // 9. Two fingers turn the view and spread to zoom, on the model: in the
    // middle of the room the sheets leave it now, as the app says it (the
    // whole view's middle, read with Parts up, stood at a sheet's edge).
    await page.waitForTimeout(1000);
    const room = ((await askApp(page, "Phone")) || {}).room || [0, 0, width, height];
    const before = (await state()).view || {};
    const c = { x: room[0] + room[2] / 2, y: room[1] + room[3] / 2 };
    say(`the model's room ${room.join(", ")}: two fingers at ${Math.round(c.x)}, ${Math.round(c.y)}`);
    await touch("touchStart", [{ x: c.x - 40, y: c.y }, { x: c.x + 40, y: c.y }]);
    for (let n = 1; n <= 10; n++) {
      await touch("touchMove", [{ x: c.x - 40 + n * 12, y: c.y }, { x: c.x + 40 + n * 12, y: c.y }]);
      await page.waitForTimeout(40);
    }
    await touch("touchEnd", []);
    await page.waitForTimeout(800);
    const turned = (await state()).view || {};
    check(`two fingers across: the view turned (yaw ${before.yaw?.toFixed?.(2)} to ${turned.yaw?.toFixed?.(2)})`,
      Math.abs((turned.yaw || 0) - (before.yaw || 0)) > 0.15);
    await touch("touchStart", [{ x: c.x - 30, y: c.y }, { x: c.x + 30, y: c.y }]);
    for (let n = 1; n <= 10; n++) {
      await touch("touchMove", [{ x: c.x - 30 - n * 8, y: c.y }, { x: c.x + 30 + n * 8, y: c.y }]);
      await page.waitForTimeout(40);
    }
    await touch("touchEnd", []);
    await page.waitForTimeout(800);
    const zoomed = (await state()).view || {};
    check(`spread: it zoomed in (distance ${Math.round(turned.distance)} to ${Math.round(zoomed.distance)})`,
      zoomed.distance < turned.distance * 0.9);
    s = await state();
    check(`and no part was put down or taken off by the fingers (${s.bricks})`, s.bricks >= 8);
    await audit("turned");

    // 12. The Wall tool by More, as a phone opens it: its panel at a finger's size (uxaudit9 #2: its sheet
    // came up half the screen high with the desk's Brick / Timber frame / Stone and height stepper in it,
    // their words a third of the phone's and its - and + a fingertip's width).
    // More opened first, as a person does: moreRow finds a row from More's grid, and after the fingers
    // above no sheet is up, so it found none ("More holds the Wall tool (none)" at every size).
    if (!(await sheetNow()).more) await press("phone_more");
    for (let n = 0; n < 20 && !(await sheetNow()).more; n++) await page.waitForTimeout(250);
    const wallRow = await moreRow("mode_wall");
    if (check(`More holds the Wall tool (${wallRow ? "phone_row_mode_wall" : "none"})`, Boolean(wallRow))) {
      await tap(wallRow);
      const more = (await controls()).phone_sheet_more_done;
      if (more) await tap(more);
      const walled = await until((now) => (now.house || {}).tool === "wall", 15);
      check(`Wall is on (${((walled || {}).house || {}).tool || "no tool"})`, ((walled || {}).house || {}).tool === "wall");
      await audit("wall_tool");
    }

    // 13. My collection from More: the design system's sheet, its fields one to a line and every target a
    // finger's (uxaudit10 #10: the desk's row wrapped where it fell, Add small at the left).
    if (!(await sheetNow()).more) await press("phone_more");
    for (let n = 0; n < 20 && !(await sheetNow()).more; n++) await page.waitForTimeout(250);
    const collectionRow = await moreRow("collection");
    if (check(`More holds My collection (${collectionRow ? "phone_row_collection" : "none"})`, Boolean(collectionRow))) {
      await tap(collectionRow);
      const more = (await controls()).phone_sheet_more_done;
      if (more) await tap(more);
      const typed = await where("collection_sets", 20);
      check(`My collection is up (${typed ? "its set field in sight" : "no set field"})`, Boolean(typed));
      await audit("collection");
    }

    // 14. Welcome back, as a returning builder's start shows it on their phone (signed in as the checks'
    // shared account, a new visit to plain /app with the house kept here): a sheet with its title beside a
    // finger's x, New model and Open… at its foot (uxaudit10 #10: the buttons and an 8-point x over its own
    // title). Signed out with nothing kept here a start is the first visit's card.
    // A new visit, as a new tab is (its session empty), not this tab's reload: the tab's own model coming
    // back put the start away again.
    check(`this machine can sign a check in for Welcome back (.env sourced)`, canSignIn());
    await page.evaluate(() => { window.name = "bw-new-visit"; });
    await page.goto(first, { waitUntil: "domcontentloaded", timeout: 180000 });
    const back = await until((now) => Boolean((now.studio_start || {}).shown), 180);
    // Not up: what the start was waiting on, as the app says it (Main._maybe_start waits for the
    // account and its models' look, CloudModels.looked): rel-m460 and rel-m466 said only its title.
    const start = back.studio_start || {};
    const why = start.shown ? "" : `; ${start.made ? "made, not up" : "never made"}: the start `
      + `${start.decided ? "decided" : "not decided"}, the account ${(await page.evaluate(() =>
        (window.brickworksAccount || {}).state).catch(() => "")) || "unknown"}, the models' look "${(back.cloud || {}).state ?? "?"}"`;
    if (check(`Welcome back is up for a returning visitor (${(back.studio_start || {}).title || "not shown"}${why})`,
      Boolean((back.studio_start || {}).shown))) {
      // Its controls once the app has told them (Main._page_places), not 3 s after it said the sheet was up: at
      // load 160 neither its x nor New model had been told by then (personflows, 12-12).
      await where("start_close", 60);
      await where("start_new", 10);
      const here = await controls();
      const close = here.start_close;
      const made = here.start_new;
      check(`Welcome back: its x a finger's (${close ? `${close.w}x${close.h}` : "none"}) at the head, above New model `
        + `(${made ? `at ${made.y}` : "none"})`, Boolean(close) && close.w >= 44 && close.h >= 44
        && Boolean(made) && made.y > close.y);
      // Its own targets and words, as audit() judges a screen's: the bar behind its scrim is the
      // studio's, judged at the other steps.
      const told = await askApp(page, "Phone");
      await picture("welcome_back");
      const still = Boolean(((await state()).studio_start || {}).shown);
      const mine = (told ? told.targets : []).filter((t) => String(t.name).startsWith("StudioStart"));
      const words = (told ? told.texts : []).filter((t) => String(t.name).startsWith("StudioStart"));
      const small = mine.filter((t) => t.box[2] < 44 || t.box[3] < 44);
      const tiny = words.filter((t) => t.px < 12);
      const off = mine.concat(words).filter((t) => t.off);
      check(`welcome_back: still up as it is judged`, still);
      check(`welcome_back: ${mine.length} targets, none under 44 points`
        + (small.length ? ` (${small.slice(0, 4).map((t) => `${t.name} ${t.box[2]}x${t.box[3]}`).join("; ")})` : ""),
        mine.length > 0 && small.length === 0);
      check(`welcome_back: ${words.length} lines of text, none under 12 points`
        + (tiny.length ? ` (${tiny.slice(0, 4).map((t) => `"${t.text}" ${t.px}`).join("; ")})` : ""), tiny.length === 0);
      check(`welcome_back: nothing of it off the screen`
        + (off.length ? ` (${off.slice(0, 4).map((t) => `${t.name} at ${t.box}`).join("; ")})` : ""), off.length === 0);
      // In front, as a finger finds it: its x tapped puts it away. Laid out under something else, the
      // app still says it is up and its controls are named, so the tap is the proof.
      if (close) await tap(close);
      const gone = await until((now) => !(now.studio_start || {}).shown, 15);
      check(`welcome_back: a tap on its x puts it away (${(gone.studio_start || {}).shown ? "still up" : "gone"})`,
        Boolean(close) && !(gone.studio_start || {}).shown);
      // The studio it leaves, signed in, judged as every other step's screen: the top bar's Share stood 3
      // points past a 390 screen's edge signed in only (uxfixY's run; reds21), where every step before it
      // was a guest's.
      if (!(gone.studio_start || {}).shown) await audit("signed_in");
    }

    check(`no script errors (${errors.length}${errors.length ? `: ${errors[0]}` : ""})`, errors.length === 0);
    await context.close();
  }
} finally {
  await browser.close();
}
console.log(failed ? `\n${failed} checks failed` : "\nthe app on a phone builds a house by a finger alone");
process.exit(failed ? 1 : 0);
