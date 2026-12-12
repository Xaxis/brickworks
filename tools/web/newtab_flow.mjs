// The tab strip's + and ×, pressed as a person presses them, in real Chromium.
//
//   tools/export.sh web
//   python3 tools/web/serve.py build/web 14551 --parts assets/generated/parts --delay 0 &
//   set -a; . ./.env; set +a
//   node tools/web/newtab_flow.mjs --url=http://127.0.0.1:14551/index.html --out=shots/newtab
//   BW_BYPASS=… node tools/web/newtab_flow.mjs --url=<a preview>/app --out=…
//
// The owner, 12-07: "the new tab and close tab features in the app dont work
// at all". Two causes, each walked here (tabfix):
//   - + on a tab nobody had touched (the first visit's model, an Untitled,
//     the very tab + had just made) was the bar's New: that tab emptied in
//     place, never a tab of its own. Twice + made one tab, never two.
//   - A browser that used rel-m396 or rel-m397 kept doc_tabs=false in its
//     settings file (ShellPrefs wrote every default), read back as a choice:
//     there + and × were New in place over the person's model.
//
// --sizes=1280x800,1440x900 (the default), each in a new signed-in profile,
// and then 1280 x 800 again as a returning visitor with that settings file.
// Every press is the pointer brought over the control the app says is drawn
// there (window.brickworksControls), then a click at its middle; never a menu
// or a key in its place. After each, the tabs the app holds and the one shown
// (window.brickworksState.tabs) and the model's parts:
//   1. + on the first model: two tabs, the new one an empty Untitled, shown,
//      beside the first; the first's model untouched when shown again.
//   2. + on the Untitled + made: three tabs, the newest shown.
//   3. × on the tab shown: two tabs, the one beside it shown.
//   4. × on another tab (not shown): that one closed, the shown one stays.
//   5. × on the last tab: one tab, an empty Untitled.
// Pictures of the strip after each press to --out. Exits 0 when every check
// passed, 1 otherwise.
import { launch, framesDrawn, START_MS } from "./browser.mjs";
import { mkdirSync } from "node:fs";
import { resolve, join } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = String(args.url || "http://127.0.0.1:14551/index.html");
const bypass = String(args.bypass || process.env.BW_BYPASS || "");
const first = bypass
  ? `${url}${url.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`
  : url;
const out = resolve(String(args.out || "shots/newtab"));
const SIZES = [...String(args.sizes || "1280x800,1440x900").split(","), "1280x800:kept"];
mkdirSync(out, { recursive: true });
// Where the engine keeps user:// in the browser's storage, and the settings
// file rel-m396 and rel-m397 left there.
const USER = "/userfs/godot/app_userdata/Brickworks";
const KEPT = "[shell]\n\ndoc_tabs=false\n";

let failed = 0;
const t0 = Date.now();
function check(what, ok) {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  if (!ok) failed += 1;
  return ok;
}

const browser = await launch({ quiet: true });
for (const spec of SIZES) {
  const [size, how] = spec.split(":");
  const kept = how === "kept";
  const [width, height] = size.split("x").map(Number);
  console.log(`\n== ${size}${kept ? ", a returning visitor whose settings say doc_tabs=false" : ""}`);
  const context = await browser.newContext({ viewport: { width, height } });
  const page = await context.newPage();
  const problems = [];
  page.on("pageerror", (e) => problems.push(String(e).slice(0, 200)));
  const controls = async () => (await page.evaluate(() => window.brickworksControls || {})) || {};
  const state = async () => (await page.evaluate(() => window.brickworksState || {})) || {};
  const tabs = async () => (await state()).tabs || {};
  const until = async (read, test, seconds = 60) => {
    for (let k = 0; k < seconds * 4; k++) {
      const now = await read();
      if (test(now)) return now;
      await page.waitForTimeout(250);
    }
    return null;
  };
  const where = (name, seconds = 30) => until(controls, (c) => c[name], seconds).then((c) => (c ? c[name] : null));
  let n = 0;
  const shot = async (stage) => {
    n += 1;
    const c = await controls();
    const foot = c.app_header ? Math.round(c.app_header.y + c.app_header.h / 2 + 30) : 80;
    await page.screenshot({ path: join(out, `${size}${kept ? "_kept" : ""}_${String(n).padStart(2, "0")}_${stage}.png`),
      clip: { x: 0, y: 0, width, height: Math.min(height, foot) } }).catch(() => {});
  };
  // The pointer over it (its hover drawn), then a click where it is drawn now.
  const press = async (name) => {
    const at = await where(name, 30);
    if (!at) throw new Error(`the app never showed ${name}`);
    await page.mouse.move(at.x - 20, at.y + 16);
    await page.mouse.move(at.x, at.y, { steps: 5 });
    await framesDrawn(page, 3);
    const still = (await controls())[name] || at;
    await page.mouse.click(still.x, still.y);
    await framesDrawn(page, 4);
  };
  // A close that asked (a model not saved): Don't save.
  const answered = async () => {
    if (await until(tabs, (t) => Boolean(t.asking), 3)) await press("close_discard");
  };
  const said = (t) => `${(t.titles || []).join(" | ")} (shown ${t.shown})`;
  // The strip's pixels as the page draws them now (the top bar's band).
  const stripNow = async () => {
    const c = await controls();
    const band = c.app_header ? Math.ceil(c.app_header.y + c.app_header.h / 2) : 48;
    return { png: await page.screenshot({ clip: { x: 0, y: 0, width, height: band } }), band };
  };
  // Each tab's words, read off [drawn] (stripNow) where the app says the tab
  // and its × stand: the lowest row of ink between the tab's start and its ×,
  // its words' foot (no tab title here has a descender). Every tab's on one
  // line with the tab shown's, within a pixel: the tab that gave the name
  // field to a new one drew its words 3 px low (tabfix, 12-07).
  const wordsLevel = async (drawn, when) => {
    // Where the tabs stand once the page is told the strip as it is now.
    const named = (t, re) => Object.keys(t).filter((k) => re.test(k)).length;
    const c = await until(controls, (t) => named(t, /^doc_tab(_\d+)?$/) >= 2
      && named(t, /^doc_tab(_\d+)?$/) === named(t, /^doc_close(_\d+)?$/), 10) || await controls();
    const tabsDrawn = Object.keys(c).filter((k) => /^doc_tab(_\d+)?$/.test(k) && c[k.replace("doc_tab", "doc_close")]);
    const spans = tabsDrawn.map((k) => {
      const tab = c[k];
      const close = c[k.replace("doc_tab", "doc_close")];
      // Rows inside the tab, short of its foot, where the tab shown draws
      // its accent's 2 px line.
      return { name: k, x0: Math.ceil(tab.x - tab.w / 2 + 6), x1: Math.floor(close.x - close.w / 2 - 2),
        y0: Math.max(0, Math.ceil(tab.y - tab.h / 2 + 2)), y1: Math.floor(tab.y + tab.h / 2 - 4) };
    }).filter((s) => s.x1 - s.x0 > 8 && s.y1 - s.y0 > 8);
    const reader = await context.newPage();
    const feet = await reader.evaluate(async ([data, spans, band]) => {
      const bitmap = await createImageBitmap(await (await fetch(`data:image/png;base64,${data}`)).blob());
      const canvas = new OffscreenCanvas(bitmap.width, bitmap.height);
      const g = canvas.getContext("2d");
      g.drawImage(bitmap, 0, 0);
      const scale = bitmap.height / band;
      const pixels = g.getImageData(0, 0, bitmap.width, bitmap.height).data;
      const luma = (x, y) => {
        const i = (y * bitmap.width + x) * 4;
        return 0.2126 * pixels[i] + 0.7152 * pixels[i + 1] + 0.0722 * pixels[i + 2];
      };
      return spans.map((s) => {
        const x0 = Math.round(s.x0 * scale);
        const x1 = Math.round(s.x1 * scale);
        const y0 = Math.round(s.y0 * scale);
        const y1 = Math.min(bitmap.height, Math.round(s.y1 * scale));
        const counts = new Array(256).fill(0);
        for (let y = y0; y < y1; y++) for (let x = x0; x < x1; x++) counts[Math.round(luma(x, y))] += 1;
        const ground = counts.indexOf(Math.max(...counts));
        let foot = -1;
        // Each row's ink in the words' first letters (U and n, 12 px), whose
        // rows two tabs both called Untitled share exactly when on one line.
        // From the word's first ink: the name field's words start further in
        // than a tab's own.
        const inked = (x, y) => Math.abs(luma(x, y) - ground) > 60;
        let start = x0;
        while (start < x1 && ![...Array(y1 - y0).keys()].some((k) => inked(start, y0 + k))) start += 1;
        const first = Math.min(x1, start + Math.round(12 * scale));
        const rows = [];
        for (let y = y0; y < y1; y++) {
          let ink = 0;
          let head = 0;
          for (let x = x0; x < x1; x++) {
            if (inked(x, y)) {
              ink += 1;
              if (x >= start && x < first) head += 1;
            }
          }
          if (ink >= 2) foot = y;
          rows[y] = head;
        }
        return { name: s.name, foot: foot < 0 ? null : foot / scale, rows, scale };
      });
    }, [drawn.png.toString("base64"), spans, drawn.band]);
    await reader.close();
    const shownFoot = (feet.find((f) => f.name === "doc_tab") || {}).foot;
    const off = feet.filter((f) => f.foot === null || shownFoot === undefined || shownFoot === null
      || Math.abs(f.foot - shownFoot) > 1);
    check(`${when}: every tab's words on the shown tab's line (${feet.map((f) => `${f.name} ${f.foot === null ? "-" : f.foot.toFixed(1)}`).join(", ")})`,
      feet.length >= 2 && off.length === 0);
    // The same word on two tabs (the shown Untitled 2 and an Untitled): its
    // letters' rows matched at every shift up to 4 px; on one line the best
    // is 0. A foot read from different words (Car's round C) is a pixel
    // apart on one line, so this is the exact one.
    const t = await tabs();
    const titleOf = (name) => (name === "doc_tab" ? (t.titles || [])[t.shown] : (t.titles || [])[Number(name.split("_")[2])]);
    const shown = feet.find((f) => f.name === "doc_tab");
    const twin = feet.find((f) => f.name !== "doc_tab" && /^Untitled/.test(titleOf(f.name) || ""));
    if (shown && twin && /^Untitled/.test(titleOf("doc_tab") || "")) {
      let best = null;
      for (let shift = -4 * shown.scale; shift <= 4 * shown.scale; shift++) {
        let miss = 0;
        for (let y = 0; y < shown.rows.length; y++) {
          miss += Math.abs((shown.rows[y] || 0) - (twin.rows[y + shift] || 0));
        }
        if (best === null || miss < best.miss) best = { shift, miss };
      }
      check(`${when}: "${titleOf("doc_tab")}" and "${titleOf(twin.name)}" stand on one line, to the pixel `
        + `(their letters' rows line up shifted ${best.shift / shown.scale} px)`, best.shift === 0);
    }
  };
  const up = async () => {
    await page.goto(first, { waitUntil: "domcontentloaded", timeout: 180000 });
    if (!(await until(controls, (c) => c.doc_new, START_MS / 1000))) throw new Error("the app never showed its tab strip");
    // Skip asks once (uxaudit9 #10): End guide ends it.
    for (const name of ["start_close", "first_build_skip", "first_build_end"]) {
      if (await where(name, 4)) await press(name);
    }
    await page.waitForTimeout(1500);
  };
  try {
    await up();
    if (kept) {
      // Off the app (a picture of the same origin), the file put where the
      // engine keeps user://, and the app loaded again over it.
      await page.goto(`${new URL(url).origin}/index.apple-touch-icon.png`, { waitUntil: "load", timeout: 60000 });
      const wrote = await page.evaluate(([path, text]) => new Promise((done) => {
        const req = indexedDB.open("/userfs");
        req.onerror = () => done("no /userfs");
        req.onsuccess = () => {
          const db = req.result;
          if (!db.objectStoreNames.contains("FILE_DATA")) { db.close(); done("no FILE_DATA"); return; }
          const tx = db.transaction("FILE_DATA", "readwrite");
          tx.objectStore("FILE_DATA").put({ timestamp: new Date(), mode: 33206,
            contents: new TextEncoder().encode(text) }, path);
          tx.oncomplete = () => { db.close(); done("written"); };
          tx.onerror = () => { db.close(); done(`failed: ${tx.error}`); };
        };
      }), [`${USER}/shell.cfg`, KEPT]);
      check(`the settings file rel-m396 and rel-m397 wrote (doc_tabs=false) is in the browser's storage: ${wrote}`,
        wrote === "written");
      await up();
    }
    await shot("start");
    const was = await tabs();
    const count = (was.titles || []).length;
    const firstTitle = (was.titles || [])[was.shown];
    const firstParts = (await state()).bricks;
    console.log(`        at the start: ${said(was)}, ${firstParts} parts`);
    // 1-2. + twice.
    for (let k = 1; k <= 2; k++) {
      await press("doc_new");
      // The strip as drawn on the frame right after the press.
      const drawn = await stripNow();
      const now = await until(tabs, (t) => (t.titles || []).length === count + k && t.shown === was.shown + k, 30);
      const parts = (await state()).bricks;
      // Numbered as an editor numbers new files: Untitled, then Untitled 2.
      const called = k === 1 ? "Untitled" : "Untitled 2";
      check(`+ (${k}): a tab of its own beside the one shown, shown, an empty ${called}: ${said(now || await tabs())}, ${parts} parts`,
        Boolean(now) && now.titles[now.shown] === called && parts === 0 && now.titles[was.shown] === firstTitle);
      await wordsLevel(drawn, `right after + (${k})`);
      await shot(`plus_${k}`);
    }
    // 3. × on the tab shown.
    await press("doc_close");
    await answered();
    let now = await until(tabs, (t) => (t.titles || []).length === count + 1, 30);
    check(`× on the tab shown closes it, the one beside it shown: ${said(now || await tabs())}`,
      Boolean(now) && now.shown === was.shown + 1);
    await shot("closed_shown");
    // The first model's tab pressed: as it was.
    await press(`doc_tab_${was.shown}`);
    const switched = await stripNow();
    const back = await until(state, (s) => (s.tabs || {}).shown === was.shown && s.bricks === firstParts, 30);
    await wordsLevel(switched, "right after a tab is pressed");
    check(`the first tab, pressed, has its model as it was: "${firstTitle}", ${(await state()).bricks} of ${firstParts} parts`,
      Boolean(back));
    // 4. × on another tab, not shown.
    const other = ((await tabs()).titles || []).findIndex((title, k) => k !== was.shown && title === "Untitled");
    await press(`doc_close_${other}`);
    await answered();
    now = await until(tabs, (t) => (t.titles || []).length === count, 30);
    check(`× on another tab closes that one, "${firstTitle}" still shown: ${said(now || await tabs())}`,
      Boolean(now) && now.titles[now.shown] === firstTitle);
    await shot("closed_other");
    // 5. × on the last tab.
    await press("doc_close");
    await answered();
    now = await until(tabs, (t) => (t.titles || []).length === 1 && t.titles[0] === "Untitled", 30);
    check(`× on the last tab leaves one empty Untitled tab: ${said(now || await tabs())}, ${(await state()).bricks} parts`,
      Boolean(now) && (await state()).bricks === 0);
    await shot("closed_last");
  } catch (trouble) {
    check(`the walk at ${spec} ran to its end: ${String(trouble.message || trouble).split("\n")[0]}`, false);
    await shot("stopped");
  }
  if (problems.length) console.log(`  page errors: ${problems.slice(0, 5).join(" | ")}`);
  await context.close();
}
await browser.close();
console.log(failed ? `\nnewtab_flow: ${failed} FAILED` : `\nnewtab_flow: every check passed; pictures in ${out}`);
process.exit(failed ? 1 : 0);
