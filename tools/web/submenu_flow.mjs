// Every submenu of the menu bar, as a person's pointer meets it, in a
// browser: rested on its row, the submenu is drawn at once; it stays open
// while the pointer goes straight across and down into it, and while the
// pointer goes there on a slant over the rows below; and its third row is
// lit under the pointer. The owner, 2026-11-27: "the submenus like 'Import'
// or 'Open recent' are almost completely unresponsive ... they take forever
// to load and then flash away" (menufix).
//
//   node tools/web/submenu_flow.mjs --url=<preview>/app [--out=shots/submenu_web]
//        [--saves=50] [--only=Import,Open recent] [--bar-ms=0] [--label=live]
//
// At 1280 x 800, signed in as the checks' account (browser.mjs). --saves=N
// puts N saved models in the browser's storage before the app starts
// (IndexedDB /userfs, FILE_DATA: godot-web-idbfs-int8array), so Open recent
// has a person's full shelf to list. Everything is judged by what is drawn:
// the page's frames as Chromium hands them to the screen (a CDP screencast,
// each frame stamped when it was drawn: in software the page's own frame
// times say when a frame was handed over, not drawn), and pictures decoded
// in a page of their own so the app's thread does none of it. The main
// thread's long tasks (PerformanceObserver "longtask") say the longest
// frame while the submenu opened. --bar-ms=N fails a submenu drawn later
// than N ms after the pointer rested (0: measure only, as against a build
// from before). Writes a table (results.json, results.txt) and pictures in
// --out. It fails if a submenu never opens, closes on the way into it, or
// its third row is not lit when the pointer is on it.
import { caughtUp, controlsWith, launch, START_MS } from "./browser.mjs";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
// Always a preview's: it saves 50 models into the browser it drives.
if (!args.url || /\/\/(www\.)?brickworks\.diy\b/.test(String(args.url))) {
  console.log("submenu_flow: --url=<a preview>/app, never the live site");
  process.exit(2);
}
const url = String(args.url);
const out = args.out || "shots/submenu_web";
const saves = Number(args.saves || 0);
const barMs = Number(args["bar-ms"] || 0);
const label = args.label || "";
mkdirSync(out, { recursive: true });
const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..", "..");

// Each menu's rows in the order drawn in a browser (src/core/commands.gd
// MENUS since the menu plan, ac2852238: separators left out, the submenus'
// rows by their SUBMENU_WORDS; File's open_link and quit are the desktop's
// only), and the submenus to try: each with three rows or more, as the slant
// goes to a third row (Edges and studs has two). History is Edit's row now,
// Compare is Tools'.
const MENUS = {
  File: ["new", "new_window", "open", "Open recent", "save", "save_as", "versions", "Import", "Export",
    "instructions", "share", "close_tab", "Tabs"],
  Edit: ["undo", "redo", "history", "cut_parts", "copy", "paste", "duplicate", "delete", "select_all",
    "select_none", "Select by", "Show and hide", "clear"],
  View: ["Viewpoint", "fit_model", "fit_selection", "fit", "ortho", "Floor", "Edges and studs", "Cut away by",
    "xray", "Overlays", "Panels", "show_properties", "split_view", "Theme", "full_screen", "simple_mode"],
};
const SUBMENUS = [["File", "Open recent"], ["File", "Import"], ["File", "Export"], ["File", "Tabs"],
  ["Edit", "Select by"], ["Edit", "Show and hide"], ["View", "Viewpoint"], ["View", "Floor"],
  ["View", "Cut away by"], ["View", "Overlays"], ["View", "Panels"], ["View", "Theme"]];
const only = args.only ? String(args.only).split(",").map((s) => s.trim()) : null;
const tried = SUBMENUS.filter(([, row]) => !only || only.includes(row));

let failed = 0;
function check(what, ok) {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
  return ok;
}

async function until(page, test, seconds) {
  for (let n = 0; n < seconds * 2; n++) {
    if (await test()) return true;
    await page.waitForTimeout(500);
  }
  return false;
}

// A person's shelf of saved models, cycled from the models that ship.
function shelf(count) {
  const kinds = ["sports_car", "three_core_rocket", "station", "orrery", "corner_shop", "barn_owl"];
  const texts = kinds.map((name) => readFileSync(join(ROOT, "models", `${name}.ldr`), "utf8"));
  return Array.from({ length: count }, (_, n) => ({
    name: `Shelf model ${String(n + 1).padStart(2, "0")}`, text: texts[n % texts.length], ago: n * 60,
  }));
}

const browser = await launch({ quiet: true });
const page = await browser.newPage({ viewport: { width: 1280, height: 800 } });
const thrown = [];
page.on("pageerror", (error) => thrown.push(String(error)));
// The main thread's long tasks, by the clock the screencast stamps frames with.
await page.addInitScript(() => {
  window.menuLong = [];
  try {
    new PerformanceObserver((list) => {
      for (const e of list.getEntries()) window.menuLong.push([performance.timeOrigin + e.startTime, e.duration]);
    }).observe({ type: "longtask", buffered: true });
  } catch { /* no long tasks in this browser */ }
});
if (saves > 0) {
  await page.addInitScript((models) => {
    if (!location.pathname.startsWith("/app") || sessionStorage.getItem("menufixShelf")) return;
    sessionStorage.setItem("menufixShelf", "1");
    const base = "/userfs/godot/app_userdata/Brickworks";
    const request = indexedDB.open("/userfs", 21);
    request.onupgradeneeded = () => {
      const store = request.result.createObjectStore("FILE_DATA");
      store.createIndex("timestamp", "timestamp", { unique: false });
    };
    request.onsuccess = () => {
      const tx = request.result.transaction(["FILE_DATA"], "readwrite");
      const store = tx.objectStore("FILE_DATA");
      const now = Date.now();
      for (const dir of ["/userfs/godot", "/userfs/godot/app_userdata", base, `${base}/models`]) {
        store.put({ timestamp: new Date(now - 86400000), mode: 16895 }, dir);
      }
      for (const model of models) {
        const bytes = new TextEncoder().encode(model.text);
        store.put({ timestamp: new Date(now - model.ago * 1000), mode: 33206,
          contents: new Int8Array(bytes.buffer) }, `${base}/models/${model.name}.ldr`);
      }
      tx.oncomplete = () => { window.menufixShelved = models.length; };
    };
  }, shelf(saves));
}

// A page of its own, in a context of its own, where pictures are decoded and
// compared: none of it on the app's thread.
const labBrowser = await launch({ quiet: true, signedOut: true });
const lab = await labBrowser.newPage();
await lab.goto("about:blank");
await lab.evaluate(() => {
  const decode = async (b64, type) => {
    const bytes = Uint8Array.from(atob(b64), (c) => c.charCodeAt(0));
    const picture = await createImageBitmap(new Blob([bytes], { type }));
    const canvas = new OffscreenCanvas(picture.width, picture.height);
    const ctx = canvas.getContext("2d");
    ctx.drawImage(picture, 0, 0);
    return { w: picture.width, h: picture.height, data: ctx.getImageData(0, 0, picture.width, picture.height).data };
  };
  const at = (img, x, y) => (Math.round(y) * img.w + Math.round(x)) * 4;
  const gap = (a, b, i) => Math.abs(a.data[i] - b.data[i]) + Math.abs(a.data[i + 1] - b.data[i + 1])
    + Math.abs(a.data[i + 2] - b.data[i + 2]);
  const bright = (b, i) => 0.3 * b.data[i] + 0.59 * b.data[i + 1] + 0.11 * b.data[i + 2];
  // The panel a menu put on screen: the box of the lines and columns where
  // much changed between two pictures inside [area] (a tooltip or a lit row
  // beside it changes a few pixels a line, a panel a whole line).
  const panel = (a, b, area, limit = 24, gaps = 3) => {
    const x0 = Math.max(0, area.x); const x1 = Math.min(a.w, area.x + area.w);
    const y0 = Math.max(0, area.y); const y1 = Math.min(a.h, area.y + area.h);
    const lines = [];
    let count = 0;
    for (let y = y0; y < y1; y++) {
      let line = 0;
      for (let x = x0; x < x1; x++) if (gap(a, b, at(a, x, y)) > limit) line += 1;
      lines.push(line);
      count += line;
    }
    // The first run of such lines, unbroken but for a line or two: whatever
    // else changed further down (the view, a banner) is not the panel.
    let top = -1; let bottom = -1; let quiet = 0;
    for (const [n, line] of lines.entries()) {
      if (line >= 30) {
        if (top < 0) top = n;
        bottom = n;
        quiet = 0;
      } else if (top >= 0 && ++quiet > gaps) {
        break;
      }
    }
    if (top < 0) return { count };
    // Its columns, read in its lines alone.
    const columns = new Array(x1 - x0).fill(0);
    for (let y = y0 + top; y <= y0 + bottom; y++) {
      for (let x = x0; x < x1; x++) if (gap(a, b, at(a, x, y)) > limit) columns[x - x0] += 1;
    }
    let left = -1; let right = -1;
    // The first run of such columns, unbroken but for a few: a view that
    // changed beside the panel is not the panel (File's box took in the
    // view on menufix's preview, and its submenu was looked for past it).
    let still = 0;
    for (const [n, column] of columns.entries()) {
      if (column >= 12) {
        if (left < 0) left = n;
        right = n;
        still = 0;
      } else if (left >= 0 && ++still > 6) {
        break;
      }
    }
    return { x: x0 + left, y: y0 + top, w: right - left + 1, h: bottom - top + 1, count };
  };
  // The rows of words in a panel, each with whether it may be pressed (its
  // words in the menu's own colour, look.gd ROW_WORDS, not GREYED), and the
  // lit row: the lines filled with ROW_LIT, the look's lit row.
  // [floor]: the menu's own brightest word, for a submenu whose rows may all
  // be greyed (History with nothing to go back to, Show and hide with nothing
  // selected): judged only against itself, a lone grey row was its own
  // brightest, "enabled", and waited for to be lit (launchfix, rel-m385).
  const rowsOf = (b, box, floor = 0) => {
    const rows = [];
    let start = -1; let most = 0;
    for (let y = box.y; y <= box.y + box.h; y++) {
      let words = 0;
      for (let x = box.x + 8; x < box.x + Math.min(box.w * 0.6, 240); x++) {
        const value = bright(b, at(b, x, y));
        if (value > 130) { words += 1; most = Math.max(most, value); }
      }
      if (words > 0 && start < 0) { start = y; }
      if (words === 0 && start >= 0) {
        if (y - start >= 4) rows.push({ y0: start, y1: y - 1, most });
        start = -1; most = 0;
      }
    }
    // Greyed words are a good deal darker than the brightest row's: a fixed
    // limit (225) called every row of Import greyed, its words drawn at a
    // half pixel, and the "third row" its first, level with Import, so its
    // slant was no slant (menufix2).
    const brightest = rows.reduce((top, row) => Math.max(top, row.most), floor);
    for (const row of rows) row.enabled = row.most >= brightest - 20;
    // The lit row: the longest run of lines filled with a colour of their
    // own, not the panel's, as a person sees the row under the pointer lit.
    // It was the old look's ROW_LIT (33, 41, 56) exactly; the design
    // system's menus (BwMenu) light it with their own fill, (45, 49, 55) on
    // the panel's (34, 38, 44) in the dark (12-21), and no line matched.
    // A run, so a separator's one line is never part of it. Each line's fill
    // is its most common colour (its words and pictures are the few).
    const fillOf = (y) => {
      const seen = new Map();
      let top = null;
      for (let x = box.x; x < box.x + box.w; x++) {
        const i = at(b, x, y);
        const key = ((b.data[i] >> 2) << 12) | ((b.data[i + 1] >> 2) << 6) | (b.data[i + 2] >> 2);
        const n = (seen.get(key) || 0) + 1;
        seen.set(key, n);
        if (!top || n > top.n) top = { n, value: bright(b, i) };
      }
      return top || { n: 0, value: 0 };
    };
    // Only among its rows: the box a picture's difference gives reaches past
    // the panel (its shadow, and what lies under it), which is no row.
    const from = rows.length ? Math.max(box.y, rows[0].y0 - 12) : box.y;
    const to = rows.length ? Math.min(box.y + box.h, rows[rows.length - 1].y1 + 12) : box.y + box.h;
    const lines = [];
    for (let y = from; y <= to; y++) lines.push(fillOf(y));
    const panel = lines.map((l) => l.value).sort((p, q) => p - q)[Math.floor(lines.length / 2)];
    let best = null; let run = null;
    for (let y = from; y <= to + 1; y++) {
      const line = lines[y - from];
      const lit = line && Math.abs(line.value - panel) >= 4 ? line.n : 0;
      if (lit >= 40) {
        run = run || { y, h: 0 };
        run.h += 1;
      } else if (run) {
        if (run.h >= 8 && (!best || run.h > best.h)) best = run;
        run = null;
      }
    }
    return { rows, lit: best };
  };
  window.lab = {
    // How many pixels of [area] differ between two pictures.
    async changed(first, second, area) {
      const a = await decode(first, "image/png");
      const b = await decode(second, "image/png");
      let count = 0;
      for (let y = area.y; y < Math.min(a.h, area.y + area.h); y++) {
        for (let x = area.x; x < Math.min(a.w, area.x + area.w); x++) if (gap(a, b, at(a, x, y)) > 24) count += 1;
      }
      return count;
    },
    // The open menu: what its picture has that the closed one has not,
    // below its button, and its rows.
    async menu(closed, open, button) {
      const a = await decode(closed, "image/png");
      const b = await decode(open, "image/png");
      // A fine limit and room for the space between rows: the menu's dark
      // panel is the parts bin's own colour, so over the toolbar and the
      // bin's head only its words change, and the run broke at the first
      // gap between two rows (File and View, live, 2026-11-27).
      const box = panel(a, b, { x: button.x0 - 6, y: button.y1 + 1, w: 520, h: 800 }, 6, 14);
      if (box.w === undefined) return { box };
      return { box, ...rowsOf(b, box) };
    },
    // The submenu: the panel the picture with it has, right of the menu,
    // that the menu's own picture has not; its rows and its lit row.
    async submenu(base, now, menuBox, floor = 0) {
      const a = await decode(base, "image/png");
      const b = await decode(now, "image/png");
      const box = panel(a, b, { x: menuBox.x + menuBox.w + 1, y: 40, w: 460, h: 760 });
      if (box.w === undefined || box.w < 60 || box.h < 14) return { open: false, count: box.count };
      return { open: true, box, ...rowsOf(b, box, floor) };
    },
    // The first screencast frame in which the submenu's place is drawn as
    // it ends up (the last frame), when the frame before the pointer came to
    // rest was not.
    async firstDrawn(before, frames, last, place) {
      const a = await decode(before, "image/jpeg");
      const z = await decode(last, "image/jpeg");
      const apart = (p, q) => {
        let count = 0;
        for (let y = place.y; y < place.y + place.h; y++) {
          for (let x = place.x; x < place.x + place.w; x++) if (gap(p, q, at(p, x, y)) > 60) count += 1;
        }
        return count / (place.w * place.h);
      };
      if (apart(a, z) < 0.05) return { n: -1, why: "the place looked the same before" };
      for (const [n, frame] of frames.entries()) {
        if (apart(await decode(frame, "image/jpeg"), z) < 0.03) return { n };
      }
      return { n: -1, why: "never drawn as it ended" };
    },
  };
});

// The page's frames as drawn, kept while a submenu is being timed.
const cdp = await page.context().newCDPSession(page);
let keeping = null;
let lastFrame = null;
cdp.on("Page.screencastFrame", async ({ data, metadata, sessionId }) => {
  const frame = { at: metadata.timestamp * 1000, data };
  lastFrame = frame;
  if (keeping) keeping.push(frame);
  cdp.send("Page.screencastFrameAck", { sessionId }).catch(() => {});
});

await page.goto(url, { waitUntil: "domcontentloaded", timeout: 180000 });
const controls = () => page.evaluate(() => window.brickworksControls || {});
const state = () => page.evaluate(() => window.brickworksState || {});
const results = [];
if (check("the app comes up", await until(page, async () => Boolean((await controls()).menu_file), START_MS / 1000))) {
  await until(page, async () => { const now = await state(); return now.bricks > 0 && now.awaited === 0; }, 120);
  if (saves > 0) check(`${saves} saved models on the shelf before the app started`,
    (await page.evaluate(() => window.menufixShelved || 0)) === saves);
  await page.waitForTimeout(3000);
  await cdp.send("Page.startScreencast", { format: "jpeg", quality: 80, maxWidth: 1280, maxHeight: 800, everyNthFrame: 1 });
  const where = await controlsWith(page, ["menu_file", "menu_edit", "menu_view"], 30000);
  const shut = async () => {
    for (let n = 0; n < 3; n++) {
      await page.keyboard.press("Escape");
      await page.waitForTimeout(150);
    }
    await page.mouse.move(640, 22);
    await caughtUp(page);
  };
  const shot = async () => (await page.screenshot()).toString("base64");
  const geometry = {};
  // Each menu opened by a click on its title, and its rows found.
  const openMenu = async (title) => {
    const button = where[`menu_${title.toLowerCase()}`];
    const edges = { x0: button.x - button.w / 2, y1: button.y + button.h / 2 };
    if (!geometry[title]) {
      // Found by what changes as it opens: a notice the app shows at the
      // same moment (its storage warning, with 50 models saved) changes
      // more, so a count that is not the menu's is looked at again.
      let found = {};
      let open = null;
      for (let attempt = 0; attempt < 3; attempt++) {
        await shut();
        await page.waitForTimeout(attempt ? 1500 : 0);
        // The page at rest first: a view still settling (a model framed as
        // it loads) changed beside the menu and made its box the whole area
        // (Edit on menufix's preview, 2026-11-27).
        let closed = await shot();
        for (let n = 0; n < 20; n++) {
          await page.waitForTimeout(500);
          await caughtUp(page);
          const again = await shot();
          const moved = await lab.evaluate(([a, b]) => window.lab.changed(a, b, { x: 0, y: 0, w: 1280, h: 800 }),
            [closed, again]);
          closed = again;
          if (moved < 50) break;
        }
        await page.mouse.move(button.x, button.y);
        await page.mouse.click(button.x, button.y);
        await page.waitForTimeout(800);
        await caughtUp(page);
        open = await shot();
        found = await lab.evaluate(([a, b, e]) => window.lab.menu(a, b, e), [closed, open, edges]);
        if ((found.rows || []).length === MENUS[title].length) break;
      }
      writeFileSync(`${out}/${title}_menu.png`, Buffer.from(open, "base64"));
      check(`${title}: its menu has ${MENUS[title].length} rows (${(found.rows || []).length} found)`,
        (found.rows || []).length === MENUS[title].length);
      geometry[title] = { ...found, open };
    } else {
      // From every menu shut: the titles open on the pointer while a menu is
      // up (switch_on_hover), so with one left open the move opened this one
      // and the click shut it again (Open recent, rel-m385).
      await shut();
      await page.mouse.move(button.x, button.y);
      await page.mouse.click(button.x, button.y);
      await page.waitForTimeout(800);
      await caughtUp(page);
    }
    return { button, ...geometry[title] };
  };
  // The brightest words of [menu]'s own rows: the floor its submenus' rows
  // are judged greyed against (rowsOf).
  const menuFloor = (menu) => (menu.rows || []).reduce((top, row) => Math.max(top, row.most), 0);
  // Rest the pointer on a row (moved there from the menu's title, as a
  // person's hand comes down the menu) and time the submenu from then.
  const rest = async (title, row, menu) => {
    const index = MENUS[title].indexOf(row);
    const band = menu.rows[index];
    const at = { x: menu.box.x + 40, y: (band.y0 + band.y1) / 2 };
    keeping = [];
    await page.waitForTimeout(600);
    const before = lastFrame;
    const longFrom = Date.now();
    await page.mouse.move(at.x, at.y, { steps: 6 });
    const rested = Date.now();
    await page.waitForTimeout(6000);
    await caughtUp(page);
    const frames = keeping;
    keeping = null;
    const now = await shot();
    const sub = await lab.evaluate(([a, b, box, f]) => window.lab.submenu(a, b, box, f), [menu.open, now, menu.box, menuFloor(menu)]);
    let drawnMs = -1;
    if (sub.open && before && frames.length) {
      const place = { x: sub.box.x + 2, y: sub.box.y + 2, w: Math.min(160, sub.box.w - 4), h: Math.min(60, sub.box.h - 4) };
      const found = await lab.evaluate(([a, list, z, p]) => window.lab.firstDrawn(a, list, z, p),
        [before.data, frames.map((f) => f.data), frames[frames.length - 1].data, place]);
      if (found.n >= 0) drawnMs = Math.round(frames[found.n].at - rested);
      else console.log(`        (no frame timed: ${found.why}; ${frames.length} frames)`);
    }
    console.log(`        (menu ${JSON.stringify(menu.box)}; submenu ${JSON.stringify(sub.box || sub.count)}, `
      + `${(sub.rows || []).length} rows, enabled ${(sub.rows || []).filter((r) => r.enabled).length})`);
    const long = (await page.evaluate(() => window.menuLong || []))
      .filter(([start, ms]) => start + ms >= longFrom && start <= rested + Math.max(drawnMs, 0) + 50);
    const longest = long.reduce((most, [, ms]) => Math.max(most, ms), 0);
    return { at, sub, now, drawnMs, longest: Math.round(longest), frames: frames.length };
  };
  for (const [title, row] of tried) {
    console.log(`\n${title} › ${row}`);
    const result = { menu: title, row };
    results.push(result);
    let menu = await openMenu(title);
    if (!menu.rows || menu.rows.length !== MENUS[title].length) { await shut(); continue; }
    // Straight: across the row into the submenu, then down to its third row.
    let rested = await rest(title, row, menu);
    result.drawnMs = rested.drawnMs;
    result.longestMs = rested.longest;
    writeFileSync(`${out}/${title}_${row.replace(/ /g, "_")}_open.png`, Buffer.from(rested.now, "base64"));
    if (!check(`${row}: opens with the pointer rested on it (${rested.drawnMs} ms to drawn, longest task `
      + `${rested.longest} ms)`, rested.sub.open && (!barMs || (rested.drawnMs >= 0 && rested.drawnMs <= barMs)))) {
      result.open = false;
      await shut();
      continue;
    }
    result.open = true;
    const sub = rested.sub;
    // Its third row that may be pressed (a greyed row is never lit), or the
    // last of fewer; with none, the pointer only has to keep it open.
    const pressable = sub.rows.filter((r) => r.enabled);
    const third = pressable.length ? pressable[Math.min(2, pressable.length - 1)] : sub.rows[0];
    const target = { x: sub.box.x + 40, y: (third.y0 + third.y1) / 2 };
    for (let n = 1; n <= 8; n++) {
      await page.mouse.move(rested.at.x + (sub.box.x + 30 - rested.at.x) * n / 8, rested.at.y);
      await page.waitForTimeout(30);
    }
    for (let n = 1; n <= 4; n++) {
      await page.mouse.move(sub.box.x + 30 + (target.x - sub.box.x - 30) * n / 4,
        rested.at.y + (target.y - rested.at.y) * n / 4);
      await page.waitForTimeout(30);
    }
    await page.waitForTimeout(1500);
    await caughtUp(page);
    let now = await shot();
    let after = await lab.evaluate(([a, b, box, f]) => window.lab.submenu(a, b, box, f), [menu.open, now, menu.box, menuFloor(menu)]);
    writeFileSync(`${out}/${title}_${row.replace(/ /g, "_")}_straight.png`, Buffer.from(now, "base64"));
    const litThird = (found) => {
      console.log(`        (pointer at ${Math.round(target.x)}, ${Math.round(target.y)}; submenu `
        + `${found.open ? "open" : "shut"}, lit ${JSON.stringify(found.lit || null)})`);
      return Boolean(found.open && (!pressable.length || (found.lit
        && Math.abs(found.lit.y + found.lit.h / 2 - target.y) < found.lit.h / 2 + 2)));
    };
    result.straight = check(`${row}: stays open as the pointer goes straight across and down to its third row, `
      + "which is lit", litThird(after));
    // Slanted: from the row to the third row in one line, over the rows below,
    // its first move already past the row's edge, as a quick hand's moves or
    // a slow frame's reach the app gathered into one. The engine judges the
    // way into the submenu from where the pointer left its row; a submenu
    // that opened under a resting pointer and heard first a move off its row
    // took that place from a submenu opened before, and shut (menufix2).
    await shut();
    menu = await openMenu(title);
    rested = await rest(title, row, menu);
    if (rested.sub.open) {
      const index = MENUS[title].indexOf(row);
      const band = menu.rows[index];
      const rise = target.y - rested.at.y;
      let from = rested.at;
      if (Math.abs(rise) > 0.5) {
        const next = menu.rows[index + 1]; const before = menu.rows[index - 1];
        const edge = rise > 0 ? (next ? (band.y1 + next.y0) / 2 + 3 : band.y1 + 8)
          : (before ? (before.y1 + band.y0) / 2 - 3 : band.y0 - 8);
        const t = Math.min(1, Math.max(0, (edge - rested.at.y) / rise));
        from = { x: rested.at.x + (target.x - rested.at.x) * t, y: rested.at.y + rise * t };
        await page.mouse.move(from.x, from.y);
        await page.waitForTimeout(30);
      }
      for (let n = 1; n <= 6; n++) {
        await page.mouse.move(from.x + (target.x - from.x) * n / 6, from.y + (target.y - from.y) * n / 6);
        await page.waitForTimeout(30);
      }
      await page.waitForTimeout(1500);
      await caughtUp(page);
      now = await shot();
      after = await lab.evaluate(([a, b, box, f]) => window.lab.submenu(a, b, box, f), [menu.open, now, menu.box, menuFloor(menu)]);
      writeFileSync(`${out}/${title}_${row.replace(/ /g, "_")}_slant.png`, Buffer.from(now, "base64"));
    }
    result.slant = check(`${row}: stays open as the pointer goes on a slant to its third row, which is lit`,
      rested.sub.open && litThird(after));
    result.drawnMs2 = rested.drawnMs;
    result.longestMs2 = rested.longest;
    await shut();
  }
  // Open recent's row, pressed, opens its model.
  if (tried.some(([, row]) => row === "Open recent") && saves > 0) {
    const menu = await openMenu("File");
    const rested = menu.rows && menu.rows.length === MENUS.File.length
      ? await rest("File", "Open recent", menu) : { sub: { open: false } };
    // Its second row: the first is the model the app opened at the start.
    const before = await page.evaluate(() => document.title);
    if (rested.sub.open && rested.sub.rows.length > 1) {
      const first = rested.sub.rows[1];
      const target = { x: rested.sub.box.x + 40, y: (first.y0 + first.y1) / 2 };
      await page.mouse.move(target.x, rested.at.y, { steps: 6 });
      await page.mouse.move(target.x, target.y, { steps: 3 });
      await page.waitForTimeout(500);
      await page.mouse.click(target.x, target.y);
      const asked = await controlsWith(page, ["replace_discard"], 20000);
      if (asked.replace_discard) await page.mouse.click(asked.replace_discard.x, asked.replace_discard.y);
      // The page's title is the open model's name (Main._page_title).
      const named = await until(page, async () => (await page.evaluate(() => document.title)) !== before
        && (await state()).awaited === 0, 120);
      await caughtUp(page);
      writeFileSync(`${out}/open_recent_opened.png`, await page.screenshot());
      check(`Open recent's second row, clicked, opens its model ("${before}" then `
        + `"${await page.evaluate(() => document.title)}")`, named);
    } else {
      check("Open recent's second row, clicked, opens its model", false);
    }
  }
}
await cdp.send("Page.stopScreencast").catch(() => {});
const table = results.map((r) => `${label ? label + "  " : ""}${r.menu} › ${r.row}: drawn ${r.drawnMs ?? "-"} ms`
  + ` (again ${r.drawnMs2 ?? "-"}), longest task ${r.longestMs ?? "-"}/${r.longestMs2 ?? "-"} ms,`
  + ` straight ${r.straight ? "stays" : "CLOSED"}, slant ${r.slant ? "stays" : "CLOSED"}`).join("\n");
console.log(`\n${table}`);
writeFileSync(`${out}/results.json`, JSON.stringify({ url: url.split("?")[0], saves, label, results }, null, 2));
writeFileSync(`${out}/results.txt`, `${table}\n`);
check(`no script error thrown${thrown.length ? ": " + thrown.slice(0, 3).join(" | ") : ""}`, thrown.length === 0);
await labBrowser.close();
await browser.close();
console.log(failed ? `\nsubmenu flow: ${failed} checks failed` : "\nsubmenu flow: all checks passed");
process.exit(failed ? 1 : 0);
