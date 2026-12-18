// The window's tabs in a real browser (documents step 5, docedit7): three
// models opened, one moved, a changed one closed three ways, and the page
// reloaded to find every tab back, at 1280 x 800, 1024 x 768 and a phone's
// 390 x 844 (no strip there: the ⌄ beside the name opens a sheet of them).
//
//   tools/export.sh web
//   python3 tools/web/serve.py build/web 14551 --parts assets/generated/parts --delay 0 &
//   set -a; . ./.env; set +a
//   node tools/web/doctabs_flow.mjs --url=http://127.0.0.1:14551/index.html --out=shots/doctabs
//   BW_BYPASS=… node tools/web/doctabs_flow.mjs --url=<preview>/app --out=DIR
//
// --sizes=1280x800,1024x768,390x844 (the default). Each size, in a context of
// its own (a new browser profile), signed in as browser.mjs signs a flow in.
// Every control is pressed where the app says it is drawn, the pointer
// brought over it first (a phone: tapped once it stands still):
//
//   0. The strip's + twice, from the first visit's model and from the
//      Untitled + made: each a new empty tab beside the one shown, shown, the
//      first model untouched; × on the tab shown, × on another, × on the
//      last (one Untitled left). A phone: the sheet's New and × after 1.
//      Before tabfix (12-07) + on an untouched model emptied it in place.
//   1. Open… > From a file three times (Tabs A, Tabs B, Tabs C): three tabs, in
//      the order opened, the last shown (the first visit's untouched model is
//      replaced in place).
//   2. B shown and saved (Ctrl+S): its file's SHA-256, as the app reads it
//      (window.brickworksState.tabs.files), is what the next answers are
//      judged by. A part of B clicked and deleted: B's dot.
//   3. B closed three ways, each answer proven by its file's bytes:
//      its × and Cancel (open, the file as it was); A shown, the middle
//      button on B's tab and Don't save (closed, the file as it was);
//      Reopen closed tab (Alt+Shift+T in a browser) brings B back changed;
//      Close tab (Alt+Shift+W) and Save (closed, the file changed). On a
//      phone: the sheet's × each time.
//   4. The first tab dragged past the last: the order the app holds changes,
//      the tab shown stays.
//   5. Each tab turned by the arrow keys a different amount, the page reloaded:
//      the same tabs in the same order, the same one shown, and each tab's
//      camera where it was when shown again.
//   6. At a desk: A saved, another tab shown, A renamed "Robin's tower" in
//      File › Open's Rename or delete: A's tab is called so, with no dot; A
//      deleted there: its tab has the dot (uxaudit15 #8).
//
// A picture of each stage to --out (<size>_<nn>_<stage>.png). Exits 0 when
// every check passed, 1 otherwise.
import { askApp, clickStill, launch, openFromFile, framesDrawn, START_MS } from "./browser.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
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
const out = resolve(String(args.out || "shots/doctabs"));
const SIZES = String(args.sizes || "1280x800,1024x768,390x844").split(",");
mkdirSync(out, { recursive: true });

const MODEL = (name, colour) => [`0 ${name}`, `0 Name: ${name.toLowerCase().replace(/ /g, "_")}.ldr`,
  "0 Author: doctabs_flow",
  `1 ${colour} 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat`, `1 ${colour} 0 -48 0 1 0 0 0 1 0 0 0 1 3001.dat`,
  `1 ${colour} 0 -72 0 1 0 0 0 1 0 0 0 1 3001.dat`, `1 14 0 -96 0 1 0 0 0 1 0 0 0 1 3003.dat`, ""].join("\n");
const FILES = {};
for (const [name, colour] of [["Tabs A", 4], ["Tabs B", 1], ["Tabs C", 2]]) {
  FILES[name] = join(out, `${name.toLowerCase().replace(/ /g, "_")}.ldr`);
  writeFileSync(FILES[name], MODEL(name, colour));
}

let failed = 0;
const t0 = Date.now();
function check(what, ok) {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  if (!ok) failed += 1;
  return ok;
}

const browser = await launch({ quiet: true });
for (const size of SIZES) {
  const [width, height] = size.split("x").map(Number);
  const phone = width < 600;
  console.log(`\n== ${size}${phone ? " (a phone)" : ""}`);
  const context = await browser.newContext({ viewport: { width, height }, deviceScaleFactor: phone ? 3 : 1,
    ...(phone ? { isMobile: true, hasTouch: true } : {}) });
  const page = await context.newPage();
  page.choosers = [];
  page.on("filechooser", (chooser) => page.choosers.push(chooser));
  await page.addInitScript(() => { window.brickworksTabFiles = true; });
  let n = 0;
  const shot = async (stage) => {
    n += 1;
    const file = join(out, `${size}_${String(n).padStart(2, "0")}_${stage}.png`);
    await page.screenshot({ path: file, timeout: 180000 }).catch((e) => console.log(`  --    no picture: ${e}`));
  };
  const controls = async () => (await page.evaluate(() => window.brickworksControls || {})) || {};
  const tabs = async () => ((await page.evaluate(() => window.brickworksState || {})) || {}).tabs || {};
  const until = async (read, test, seconds = 60) => {
    for (let k = 0; k < seconds * 4; k++) {
      const now = await read();
      if (test(now)) return now;
      await page.waitForTimeout(250);
    }
    return null;
  };
  const where = (name, seconds = 30) => until(controls, (c) => c[name], seconds).then((c) => (c ? c[name] : null));
  const press = async (name, seconds = 30, button = "left") => {
    const at = await where(name, seconds);
    if (!at) {
      await shot(`never_${name}`);
      throw new Error(`the app never showed ${name}`);
    }
    // A phone's controls rise in sheets: tapped once they stand still.
    if (phone && button === "left") {
      await clickStill(page, name, { seconds, act: (still) => page.touchscreen.tap(still.x, still.y) });
    } else {
      // The pointer brought over it first, as a person's comes (its hover
      // drawn), then pressed where the app says it is drawn now.
      await page.mouse.move(at.x - 12, at.y + 10);
      await page.mouse.move(at.x, at.y, { steps: 4 });
      await framesDrawn(page, 2);
      const still = (await controls())[name] || at;
      await page.mouse.click(still.x, still.y, { button });
    }
    await framesDrawn(page, 3);
    return at;
  };
  const state = async () => (await page.evaluate(() => window.brickworksState || {})) || {};
  const titlesOf = (t) => (t && t.titles ? t.titles.join(", ") : "none");
  // A × that asked (a model not saved): Don't save, as the walk wants it gone.
  const closeAnswered = async () => {
    if (await until(tabs, (t) => Boolean(t.asking), 3)) await press("close_discard", 20);
  };
  const up = async () => {
    await page.goto(first, { waitUntil: "domcontentloaded", timeout: 180000 });
    // A phone's ⌄ shows only with a second model open: its name first.
    const there = await until(controls, (c) => c[phone ? "phone_name" : "doc_new"], START_MS / 1000);
    if (!there) throw new Error("the app never came up with its tabs");
    // Skip asks once (uxaudit9 #10): End guide ends it.
    for (const name of ["start_close", "first_build_skip", "first_build_end"]) {
      if (await where(name, 4)) await press(name, 5);
    }
    await page.waitForTimeout(1500);
  };
  // On a phone the sheet of the open models: up, its row [k] pressed by [what].
  const sheet = async () => {
    if (!(await controls()).tab_sheet_0) await press("phone_tabs");
    await where("tab_sheet_0", 20);
  };
  const show = async (title) => {
    const now = await tabs();
    const k = (now.titles || []).indexOf(title);
    if (k < 0 || k === now.shown) return k;
    if (phone) {
      // Once the sheet has come to rest: it rises over a moment, and a tap at
      // where a row was told mid-rise met the dim beside it.
      await sheet();
      await clickStill(page, `tab_sheet_${k}`, { seconds: 20, act: (at) => page.touchscreen.tap(at.x, at.y) });
      await framesDrawn(page, 3);
    } else {
      // Off the strip where it has no room (1280 with History's chevron):
      // from the list at its end, ⌄, every open model in order, as a person
      // picks it there.
      const name = k === now.shown ? "doc_tab" : `doc_tab_${k}`;
      const c = await until(controls, (t) => t[name] || t.doc_more, 10) || {};
      if (c[name] || !c.doc_more) {
        await press(name);
      } else {
        await press("doc_more");
        for (let n = 0; n <= k; n++) await page.keyboard.press("ArrowDown");
        await page.keyboard.press("Enter");
        await framesDrawn(page, 3);
      }
    }
    await until(tabs, (t) => t.shown === k, 30);
    return k;
  };
  const closeOf = async (title) => {
    const now = await tabs();
    const k = (now.titles || []).indexOf(title);
    if (phone) {
      await sheet();
      return `tab_sheet_close_${k}`;
    }
    return k === now.shown ? "doc_close" : `doc_close_${k}`;
  };
  // Open… by its key (Ctrl+O), then From a file at the head of its dialog of
  // cards (OpenDialog, uxaudit3 #5), as openFromFile does under the studio's
  // frame: at 1024 the menus are folded and no Open is told, where
  // openFromFile looks for one.
  const chooseFile = async () => {
    for (let n = 0; n < 3; n++) {
      page.choosers.length = 0;
      await page.focus("canvas").catch(() => {});
      await page.keyboard.press("Control+o");
      await framesDrawn(page, 6);
      await clickStill(page, "open_from_file", { optional: true, seconds: 20 });
      for (let wait = 0; wait < 60 && page.choosers.length === 0; wait++) await page.waitForTimeout(500);
      const chooser = page.choosers.shift();
      if (chooser) return chooser;
      await page.keyboard.press("Escape");
      await framesDrawn(page, 3);
    }
    return openFromFile(page, null, { shots: out });
  };
  const opened = async (title, file) => {
    const chooser = await chooseFile();
    await chooser.setFiles(file);
    return until(tabs, (t) => (t.titles || []).includes(title) && t.titles[t.shown] === title, 120);
  };
  const fileSha = async () => {
    const now = await tabs();
    const key = Object.keys(now.files || {}).find((f) => /tabs.b/i.test(f));
    return key ? now.files[key] : "";
  };
  try {
    await up();
    await shot("start");
    // 0. The strip's + and × pressed where they are drawn, by the pointer,
    //    never a menu or a key in their place (tabfix, 12-07; a phone's sheet
    //    after step 1, its ⌄ there only with a second model). Each + opens an
    //    empty Untitled tab of its own beside the one shown and shows it,
    //    whatever that one holds: the first visit's model, then the Untitled +
    //    itself made. A × closes the tab it is on; the last leaves an Untitled.
    if (!phone) {
      const was = await tabs();
      const count = (was.titles || []).length;
      const first = (was.titles || [])[was.shown];
      const firstParts = (await state()).bricks;
      for (let k = 1; k <= 2; k++) {
        await press("doc_new");
        const now = await until(tabs, (t) => (t.titles || []).length === count + k && t.shown === was.shown + k, 30);
        const parts = (await state()).bricks;
        check(`+ (${k}) opens a tab of its own beside the one shown, and shows it: ${titlesOf(now || await tabs())}, `
          + `shown ${now ? now.shown : "-"}, ${parts} parts`,
          Boolean(now) && now.titles[now.shown] === (k === 1 ? "Untitled" : "Untitled 2") && parts === 0
          && now.titles[was.shown] === first);
        await shot(`plus_${k}`);
      }
      // × on another tab, the first Untitled, not shown, where the strip has
      // room to draw it (at 1024 the others are in ⌄; × on the one shown then).
      const other = was.shown + 1;
      if ((await controls())[`doc_close_${other}`]) {
        await press(`doc_close_${other}`);
        await closeAnswered();
        const now = await until(tabs, (t) => (t.titles || []).length === count + 1, 30);
        check(`× on another tab closes that one, the one shown stays: ${titlesOf(now || await tabs())}, `
          + `shown ${now ? now.shown : "-"}`, Boolean(now) && now.shown === was.shown + 1 && now.titles[now.shown] === "Untitled 2");
      } else {
        console.log(`  --    the other tabs are in ⌄ at ${size}: × on the one shown instead`);
        await press("doc_close");
        await closeAnswered();
        const now = await until(tabs, (t) => (t.titles || []).length === count + 1, 30);
        check(`× on the tab shown closes it: ${titlesOf(now || await tabs())}`, Boolean(now));
      }
      await shot("closed_other");
      // × on the tab shown: the first model's tab shown, its model as it was.
      await press("doc_close");
      await closeAnswered();
      let now = await until(tabs, (t) => (t.titles || []).length === count && t.titles[t.shown] === first, 30);
      const back = await until(state, (s) => s.bricks === firstParts, 30);
      check(`× on the tab shown closes it, ${first} shown beside it, its model as it was: ${titlesOf(now || await tabs())}, `
        + `${(await state()).bricks} of ${firstParts} parts`, Boolean(now) && Boolean(back));
      await shot("closed_shown");
      // × on the last tab: one empty Untitled tab is left.
      await press("doc_close");
      await closeAnswered();
      now = await until(tabs, (t) => (t.titles || []).length === 1 && t.titles[0] === "Untitled", 30);
      check(`× on the last tab leaves one empty Untitled tab: ${titlesOf(now || await tabs())}, `
        + `${(await state()).bricks} parts`, Boolean(now) && (await state()).bricks === 0);
      await shot("last_closed");
    }
    // 1. Three models opened.
    for (const title of ["Tabs A", "Tabs B", "Tabs C"]) {
      check(`${title} opened in a tab of its own, shown`, Boolean(await opened(title, FILES[title])));
    }
    let now = await tabs();
    check(`three tabs in the order opened (${(now.titles || []).join(", ")})`,
      JSON.stringify(now.titles) === JSON.stringify(["Tabs A", "Tabs B", "Tabs C"]));
    await shot("three");
    // The bar with three tabs: one line, every control the app tells inside the
    // page, nothing of it over the model (fit_check's rules, at this moment).
    {
      const c = await controls();
      const off = Object.entries(c).filter(([, at]) => at && typeof at.x === "number"
        && (at.x < 0 || at.y < 0 || at.x > width || at.y > height)).map(([name]) => name);
      check(`with three tabs every control the app tells is inside the page (${off.join(", ") || "all"})`,
        off.length === 0);
      const header = c.app_header;
      check(`the top bar one line high with three tabs (${header ? header.h : "?"} px)`,
        Boolean(header) && header.h <= (phone ? 64 : 48));
      const view = c.view;
      check(`the model's view starts under the bar (${view ? view.y - view.h / 2 : "?"} >= ${header ? header.y + header.h / 2 : "?"})`,
        Boolean(view) && Boolean(header) && view.y - view.h / 2 >= header.y + header.h / 2 - 1);
    }
    if (phone) {
      await sheet();
      await shot("sheet");
      check("the sheet lists the three, each with its ×, and New", Boolean((await controls()).tab_sheet_2
        && (await controls()).tab_sheet_close_2 && (await controls()).tab_sheet_new));
      // Its New model tapped: an empty Untitled tab of its own beside C, shown
      // (tabfix: it was the bar's New, in place over an untouched model).
      const was = await tabs();
      await press("tab_sheet_new");
      let now = await until(tabs, (t) => (t.titles || []).length === 4 && t.titles[t.shown] === "Untitled", 30);
      check(`the sheet's New model: a tab of its own, shown (${titlesOf(now || await tabs())}), `
        + `${(await state()).bricks} parts`, Boolean(now) && now.shown === was.shown + 1 && (await state()).bricks === 0);
      await shot("sheet_new");
      // Its × on that new tab: closed, C shown again.
      await until(controls, (c) => !c.tab_sheet_0, 10);
      await sheet();
      await press(`tab_sheet_close_${(await tabs()).shown}`);
      await closeAnswered();
      now = await until(tabs, (t) => (t.titles || []).length === 3, 30);
      check(`the sheet's × on it: closed (${titlesOf(now || await tabs())})`,
        Boolean(now) && JSON.stringify(now.titles) === JSON.stringify(["Tabs A", "Tabs B", "Tabs C"]));
      await page.keyboard.press("Escape");
      await framesDrawn(page, 6);
      // Gone, not going: a sheet still sliding away told its rows, and the
      // next show() took it for open and tapped a row that went with it.
      await until(controls, (c) => !c.tab_sheet_0, 10);
    }
    // 2. B shown, saved, changed.
    await show("Tabs B");
    await page.focus("canvas").catch(() => {});
    await page.keyboard.press("Control+s");
    const saved = await until(fileSha, (s) => Boolean(s), 60);
    check(`B saved: its file ${String(saved).slice(0, 12)}`, Boolean(saved));
    // The first save in a browser that would not agree to keep the models
    // warns once over the model (StorageOffer), and its Got it holds the keys:
    // read and put away, as a person does, before B is changed (docedit8: at
    // 390 the Delete went to it, B stayed clean and its × closed it unasked).
    await until(controls, (c) => Boolean(c.storage_got_it), 3);
    if ((await controls()).storage_got_it) {
      await press("storage_got_it", 5);
      await until(controls, (c) => !c.storage_got_it, 10);
    }
    const view = (await controls()).view;
    if (phone) {
      // As a person on a phone: a part on the screen tapped, then the dock's
      // Delete. The view's middle tapped and the keyboard's Delete changed
      // nothing at 390 (docedit8): a phone has no Delete key, and the
      // middle can be the gap between parts.
      const targets = ((await askApp(page, "Layout")) || {}).targets || [];
      const part = targets[0] || view;
      if (part) await page.touchscreen.tap(part.x, part.y);
      const picked = await until(async () => (await page.evaluate(() => window.brickworksState || {})) || {},
        (s) => s.selected >= 1, 10);
      check(`a tap on a part of B selects it (${picked ? picked.selected : 0} selected)`, Boolean(picked));
      await press("phone_delete");
    } else {
      if (view) await page.mouse.click(view.x, view.y);
      await framesDrawn(page, 4);
      await page.keyboard.press("Delete");
    }
    now = await until(tabs, (t) => t.dirty && t.dirty[t.shown], 30);
    if (!now) {
      // Nothing under the middle: every part selected and one colour key's worth of change.
      await page.keyboard.press("Control+a");
      await page.keyboard.press("Delete");
      now = await until(tabs, (t) => t.dirty && t.dirty[t.shown], 30);
    }
    check("B changed: its dot", Boolean(now));
    // 3a. × and Cancel.
    await press(await closeOf("Tabs B"));
    await press("close_cancel", 30);
    now = await tabs();
    check(`× then Cancel: B open (${(now.titles || []).join(", ")}), its file as it was`,
      (now.titles || []).includes("Tabs B") && (await fileSha()) === saved);
    await shot("cancelled");
    // 3b. Another tab shown; the middle button on B's tab (a phone: its ×), Don't save.
    await show("Tabs A");
    if (phone) {
      await press(await closeOf("Tabs B"));
    } else {
      const k = (await tabs()).titles.indexOf("Tabs B");
      // Where the strip has no room for B's tab (1024, B in ⌄), nothing of it
      // to press with the middle button: B shown from ⌄ and its own ×.
      if ((await until(controls, (c) => c[`doc_tab_${k}`] || c.doc_more, 10) || {})[`doc_tab_${k}`]) {
        await press(`doc_tab_${k}`, 30, "middle");
      } else {
        await show("Tabs B");
        await press("doc_close");
      }
    }
    const asking = await until(tabs, (t) => Boolean(t.asking), 30);
    check(`the close asked over B, shown (${asking ? asking.asking : "nothing asked"})`,
      Boolean(asking) && asking.titles[asking.shown] === "Tabs B");
    await shot("asked");
    await press("close_discard", 30);
    now = await until(tabs, (t) => !(t.titles || []).includes("Tabs B"), 30);
    check(`Don't save: B closed (${now ? now.titles.join(", ") : "still open"}), its file as it was`,
      Boolean(now) && (await fileSha()) === saved);
    // 3c. Reopen closed tab, then Close tab and Save.
    console.log(`        closed tabs kept: ${JSON.stringify((await tabs()).closed)}`);
    if (phone) {
      // A phone has no keys: the command found by More's Search, as a person
      // finds one there.
      // More up once the sheet B's close left has gone (a tap while it
      // still slid away met its dim, and More never rose).
      for (let n = 0; n < 3 && !(await where("phone_sheet_more", 3)); n++) {
        await until(controls, (c) => !c.tab_sheet_0, 10);
        await framesDrawn(page, 6);
        await press("phone_more");
      }
      await press("phone_quick_palette");
      await framesDrawn(page, 6);
      await page.keyboard.type("reopen closed", { delay: 40 });
      await framesDrawn(page, 6);
      await page.keyboard.press("Enter");
    } else {
      await page.focus("canvas").catch(() => {});
      await page.keyboard.press("Alt+Shift+T");
    }
    await page.waitForTimeout(1500);
    console.log(`        said after Reopen closed tab: ${((await page.evaluate(() => window.brickworksState || {})) || {}).said}`);
    now = await until(tabs, (t) => (t.titles || []).includes("Tabs B") && t.titles[t.shown] === "Tabs B", 60);
    check(`Reopen closed tab: B back, shown, still changed (${now ? now.titles.join(", ") : "not back"})`,
      Boolean(now) && now.dirty[now.shown]);
    // Close tab: on a phone B's × in the sheet of open models.
    if (phone) await press(await closeOf("Tabs B"));
    else await page.keyboard.press("Alt+Shift+W");
    await press("close_save", 30);
    now = await until(tabs, (t) => !(t.titles || []).includes("Tabs B"), 60);
    const after = await until(fileSha, (s) => s && s !== saved, 30);
    check(`Close tab then Save: B closed, its file changed (${String(saved).slice(0, 12)} -> ${String(after).slice(0, 12)})`,
      Boolean(now) && Boolean(after));
    await shot("closed");
    // 4. A third tab again, and the first moved past the last.
    check("B opened again for a third tab", Boolean(await opened("Tabs B", FILES["Tabs B"])));
    now = await tabs();
    const order = now.titles.slice();
    const shownTitle = now.titles[now.shown];
    // The tab dragged and the one it is let go past (a phone's: the first and last rows).
    let moved = order[0];
    let past = order[order.length - 1];
    if (phone) {
      await sheet();
      const from = await where("tab_sheet_0");
      const to = await where(`tab_sheet_${order.length - 1}`);
      await page.mouse.move(from.x, from.y);
      await page.mouse.down();
      for (let k = 1; k <= 12; k++) await page.mouse.move(from.x, from.y + ((to.y + to.h / 3 - from.y) * k) / 12);
      await page.mouse.up();
      await framesDrawn(page, 6);
      await page.keyboard.press("Escape");
      await until(controls, (c) => !c.tab_sheet_0, 10);
    } else {
      // The tab shown (a press on another shows it first, and the strip is
      // laid again under the pointer) dragged by its name onto the near half
      // of the first tab drawn (where the bar is narrow, the rest are in ⌄).
      const c = await until(controls, (t) => t.doc_tab, 20) || {};
      const drawn = order.map((_, k) => k).filter((k) => k !== now.shown && c[`doc_tab_${k}`]);
      const from = c.doc_tab;
      const to = drawn.length ? c[`doc_tab_${drawn[0]}`] : null;
      if (from && to) {
        moved = shownTitle;
        past = order[drawn[0]];
        await page.mouse.move(from.x, from.y);
        await page.mouse.down();
        for (let k = 1; k <= 12; k++) await page.mouse.move(from.x + ((to.x - to.w / 3 - from.x) * k) / 12, from.y);
        await page.mouse.up();
      } else {
        console.log(`  --    no other tab drawn to drag onto (${Object.keys(c).filter((n) => n.startsWith("doc_")).join(", ")})`);
      }
    }
    now = await until(tabs, (t) => t.titles && (phone ? t.titles.indexOf(moved) > t.titles.indexOf(past)
      : t.titles.indexOf(moved) < t.titles.indexOf(past)), 20);
    check(`a tab dragged along the strip moves there (${order.join(", ")} -> ${now ? now.titles.join(", ") : "unmoved"}), `
      + "the one shown still shown", Boolean(now) && now.titles[now.shown] === shownTitle);
    await shot("moved");
    // 5. Each tab turned its own way, then the page reloaded.
    now = await tabs();
    for (let k = 0; k < now.titles.length; k++) {
      await show(now.titles[k]);
      await page.focus("canvas").catch(() => {});
      await page.keyboard.press("Escape");
      for (let turn = 0; turn < 2 + 2 * k; turn++) await page.keyboard.press("ArrowLeft");
      await page.waitForTimeout(1200);
    }
    await show(now.titles[1]);
    await page.waitForTimeout(4500);
    const before = await tabs();
    const cameras = [];
    for (let k = 0; k < before.titles.length; k++) {
      await show(before.titles[k]);
      await page.waitForTimeout(1500);
      cameras.push((await tabs()).cameras[k]);
    }
    await show(before.titles[1]);
    await page.waitForTimeout(4500);
    await page.reload({ waitUntil: "domcontentloaded", timeout: 180000 });
    await until(controls, (c) => c[phone ? "phone_name" : "doc_new"], START_MS / 1000);
    now = await until(tabs, (t) => (t.titles || []).length === before.titles.length, 60);
    await shot("reloaded");
    check(`reloaded: the same tabs in the same order (${now ? now.titles.join(", ") : "none"})`,
      Boolean(now) && JSON.stringify(now.titles) === JSON.stringify(before.titles));
    check(`the same one shown (${now ? now.titles[now.shown] : "-"})`, Boolean(now) && now.shown === 1);
    for (let k = 0; now && k < before.titles.length; k++) {
      await show(before.titles[k]);
      await page.waitForTimeout(2000);
      const camera = (await tabs()).cameras[k] || {};
      const was = cameras[k] || {};
      check(`${before.titles[k]}'s camera where it was (yaw ${Number(camera.yaw).toFixed(3)} / ${Number(was.yaw).toFixed(3)}, `
        + `distance ${Math.round(camera.distance)} / ${Math.round(was.distance)})`,
        Math.abs(Number(camera.yaw) - Number(was.yaw)) < 0.03 && Math.abs(Number(camera.distance) - Number(was.distance)) < 3);
    }
    await shot("back");
    // 6. A saved model open in a tab not shown, renamed in File › Open's Rename
    //    or delete from the tab shown: its tab is called by the new name, a name
    //    with an apostrophe, and has no dot; deleted there, its tab has the dot
    //    (uxaudit15 #8: "My build ●" stayed after "My build" was renamed and
    //    deleted, and Rename refused "Robin's tower"). At a desk: a phone opens
    //    Rename or delete from More.
    if (!phone) {
      const RENAMED = "Robin's tower";
      await show("Tabs A");
      await page.focus("canvas").catch(() => {});
      await page.keyboard.press("Control+s");
      const savedA = await until(tabs, (t) => Object.keys(t.files || {}).some((f) => /tabs a\.ldr$/i.test(f)), 60);
      check(`A saved (${savedA ? Object.keys(savedA.files).join(", ") : "no file"})`, Boolean(savedA));
      const other = ((await tabs()).titles || []).find((t) => t !== "Tabs A");
      await show(other);
      const openManage = async () => {
        await page.focus("canvas").catch(() => {});
        await page.keyboard.press("Control+o");
        await framesDrawn(page, 6);
        await clickStill(page, "open_manage", { seconds: 20 });
        return until(state, (s) => s.saved_models && s.saved_models.open === true, 20);
      };
      const rowOf = async (name) => (((await state()).saved_models || {}).rows || []).indexOf(name) + 1;
      check(`from ${other}: File › Open, Rename or delete…`, Boolean(await openManage()));
      const row = await rowOf("Tabs A");
      check(`...lists Tabs A (row ${row})`, row > 0);
      await press(`saved_rename_${row}`);
      const field = await where("saved_rename_name", 20);
      if (field) {
        await page.mouse.click(field.x, field.y);
        await page.keyboard.press("Control+A");
        await page.keyboard.type(RENAMED);
        await page.keyboard.press("Enter");
      }
      const renamed = await until(state, (s) => ((s.saved_models || {}).rows || []).includes(RENAMED), 30);
      await shot("renamed");
      check(`...Rename takes “${RENAMED}”: ${renamed ? renamed.saved_models.rows.join(", ") : "refused"}`
        + ` (${renamed ? "" : ((await state()).saved_models || {}).asking || ""})`, Boolean(renamed));
      await press("saved_close");
      const followed = await until(tabs, (t) => (t.titles || []).includes(RENAMED) && !(t.titles || []).includes("Tabs A"), 20);
      const at = followed ? followed.titles.indexOf(RENAMED) : -1;
      check(`...the tab not shown is called “${RENAMED}” now, with no dot: ${titlesOf(followed || await tabs())}`,
        Boolean(followed) && followed.dirty[at] === false && followed.shown !== at);
      check(`from ${other} again: Rename or delete…`, Boolean(await openManage()));
      await press(`saved_delete_${await rowOf(RENAMED)}`);
      await press("saved_delete_ok", 20);
      await until(state, (s) => !(((s.saved_models || {}).rows || []).includes(RENAMED)), 20);
      await press("saved_close");
      const lost = await until(tabs, (t) => t.dirty && t.dirty[(t.titles || []).indexOf(RENAMED)] === true, 20);
      await shot("deleted");
      check(`...deleted there: its tab has the dot, saved nowhere now: ${titlesOf(lost || await tabs())}`
        + ` (dirty ${JSON.stringify((lost || await tabs()).dirty)})`, Boolean(lost));
    }
  } catch (e) {
    check(`the walk at ${size} ran to its end: ${String(e).split("\n")[0]}`, false);
    await shot("stopped");
  }
  await context.close();
}
await browser.close();
console.log(failed ? `doctabs_flow: ${failed} FAILED` : "doctabs_flow: every check passed");
process.exit(failed ? 1 : 0);
