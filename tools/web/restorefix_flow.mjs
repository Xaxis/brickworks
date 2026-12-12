// A tab that dies just after a Save, in real Chromium (restorefix, gaterev G2).
//
//   set -a; . ./.env; set +a
//   node tools/web/relay_server.mjs 13550 --static=build/web &        # a local export
//   node tools/web/restorefix_flow.mjs --url=http://127.0.0.1:13550/app --out=DIR \
//     [--model=res://models/house.ldr] [--label=NAME]
//
// A page put out of view writes its autosave at once (Main._keep_on_leaving,
// phonefeel), so a hidden tab the browser throws away keeps its last edit.
// A tab that dies with no such event does not: its renderer crashed (out of
// memory, as iPhones did on big models until rel-m365) within the autosave's
// delay after a Save. Its next visit brought back the autosave, a few seconds
// older than the Save, bound to the saved file as if it were that save, and
// the first Save wrote the older work over it: the last edit gone, unasked.
//
//   1. A model opened from the address, named and saved.
//   2. A part deleted; its autosave reaches the browser's storage.
//   3. Another part deleted and Save pressed; the save reaches the browser's
//      storage and, before the autosave follows, the tab's renderer crashes
//      (CDP Page.crash: no visibilitychange, no beforeunload).
//   4. The site opened again in a new tab, which takes the dead tab's session
//      (its Web Lock went with it): what comes back is the save, with both
//      deletes (the newest of the save and the autosave).
//   5. Save pressed there: the saved file keeps both deletes, or is left as
//      it was and the person asked.
//
// Exits 1 when a check fails, and 2 when the case was not reached (the
// autosave landed before the crash, so nothing here was tested).
import { askApp, launch } from "./browser.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = String(args.url || "http://127.0.0.1:13550/app");
const out = resolve(String(args.out || "shots/restorefix"));
const label = String(args.label || "run");
const model = String(args.model || "res://models/house.ldr");
mkdirSync(out, { recursive: true });
const USER = "/userfs/godot/app_userdata/Brickworks";
const NAME = `Restore Flow ${label}`.replace(/[^A-Za-z0-9 ]/g, " ").slice(0, 40).trim();
const join = (base, query) => `${base}${base.includes("?") ? "&" : "?"}${query}`;
const wait = (ms) => new Promise((done) => setTimeout(done, ms));
const result = { label, url, model, name: NAME, checks: [] };
let failed = 0;
function check(what, ok, said = "") {
  result.checks.push({ what, ok, said });
  if (!ok) failed++;
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}${said ? ` (${said})` : ""}`);
  return ok;
}

const browser = await launch({ quiet: true });
const context = await browser.newContext({ viewport: { width: 1280, height: 800 } });
const problems = [];

async function state(page) {
  return page.evaluate(() => window.brickworksState || {}).catch(() => ({}));
}
async function controlAt(page, name, seconds = 400) {
  for (let n = 0; n < seconds * 2; n++) {
    const where = await page.evaluate((c) => (window.brickworksControls || {})[c], name).catch(() => null);
    if (where) return where;
    await page.waitForTimeout(500);
  }
  await page.screenshot({ path: `${out}/${label}-missing_${name}.png` }).catch(() => {});
  return null;
}
async function until(test, seconds, step = 500) {
  const by = Date.now() + seconds * 1000;
  while (Date.now() < by) {
    if (await test().catch(() => false)) return true;
    await wait(step);
  }
  return false;
}
async function press(page, name) {
  const where = await controlAt(page, name, 60);
  if (!where) return false;
  await page.mouse.click(where.x, where.y);
  return true;
}
async function rename(page, name) {
  const field = await controlAt(page, "model_name");
  await page.mouse.click(field.x, field.y);
  await page.keyboard.press("Control+A");
  await page.keyboard.type(name);
  await page.keyboard.press("Enter");
  await page.waitForTimeout(500);
  await page.keyboard.press("Escape");
  return until(async () => (await page.title()) === `${name} — Brickworks`, 30);
}
// A part clicked and deleted as a person does (brickworksLayout's targets).
async function deleteAPart(page) {
  const was = (await state(page)).bricks;
  const layout = await askApp(page, "Layout", { seconds: 15 });
  for (const target of (layout && layout.targets) || []) {
    await page.mouse.move(target.x, target.y, { steps: 3 });
    await page.waitForTimeout(300);
    await page.mouse.click(target.x, target.y);
    await page.waitForTimeout(700);
    if (((await state(page)).selected || 0) !== 1) continue;
    await page.keyboard.press("Delete");
    for (let n = 0; n < 30; n++) {
      await page.waitForTimeout(200);
      if ((await state(page)).bricks === was - 1) {
        await page.keyboard.press("Escape");
        return true;
      }
    }
  }
  return false;
}
// The text of one file in the site's storage, read by any page of the site.
async function storedText(page, key) {
  return page.evaluate((wanted) => new Promise((done) => {
    const opened = indexedDB.open("/userfs");
    opened.onerror = () => done("");
    opened.onsuccess = () => {
      const db = opened.result;
      if (!db.objectStoreNames.contains("FILE_DATA")) { db.close(); done(""); return; }
      const read = db.transaction("FILE_DATA", "readonly").objectStore("FILE_DATA").get(wanted);
      read.onsuccess = () => {
        db.close();
        const v = read.result && read.result.contents;
        done(v && ArrayBuffer.isView(v) ? new TextDecoder().decode(new Uint8Array(v.buffer, v.byteOffset, v.byteLength)) : "");
      };
      read.onerror = () => { db.close(); done(""); };
    };
  }), key).catch(() => "");
}
const partLines = (text) => text.split("\n").filter((l) => /^\s*1\s/.test(l)).length;
const unstored = (page) => page.evaluate(() => (window.brickworksUnstored ? window.brickworksUnstored() : 0)).catch(() => -1);
async function opened(address) {
  const page = await context.newPage();
  page.on("pageerror", (e) => problems.push(String(e).slice(0, 200)));
  page.on("dialog", (d) => d.accept().catch(() => {}));
  await page.goto(address, { waitUntil: "domcontentloaded", timeout: 180000 });
  return page;
}

try {
  // -- 1. a saved model --------------------------------------------------------
  console.log(`== ${label}: ${model} at ${url}`);
  const page = await opened(join(url, `model=${model}`));
  if (!(await controlAt(page, "model_name"))) {
    console.log("  FAIL  the app never came up");
    process.exit(1);
  }
  await until(async () => ((await state(page)).awaited ?? 1) === 0 && ((await state(page)).bricks || 0) > 2, 600);
  await page.waitForTimeout(5000);
  check(`named "${NAME}"`, await rename(page, NAME));
  const savedKey = `${USER}/models/${NAME}.ldr`;
  await press(page, "save");
  check("saved, in the browser's storage", await until(async () => partLines(await storedText(page, savedKey)) > 0, 300));
  const tab = await page.evaluate(() => window.brickworksTab || "").catch(() => "");
  const own = `${USER}/sessions/${tab}/autosave.ldr`;
  await until(async () => (await unstored(page)) === 0, 120);
  await page.waitForTimeout(4000);
  const a0 = await storedText(page, own);
  const s0 = await storedText(page, savedKey);

  // -- 2. an edit, its autosave stored -----------------------------------------
  check("a part deleted", await deleteAPart(page));
  const bricks1 = (await state(page)).bricks;
  check("its autosave reaches the browser's storage", await until(async () => {
    const now = await storedText(page, own);
    return now !== a0 && partLines(now) > 0 && (await unstored(page)) === 0;
  }, 300));
  await page.waitForTimeout(1000);
  const a1 = await storedText(page, own);

  // -- 3. another edit, Save, and the tab's renderer dies -----------------------
  check("another part deleted", await deleteAPart(page));
  const bricks2 = (await state(page)).bricks;
  const before = Date.now();
  await press(page, "save");
  const savedIn = await until(async () => {
    const now = await storedText(page, savedKey);
    return now !== s0 && partLines(now) > 0;
  }, 60, 100);
  const s2 = await storedText(page, savedKey);
  const cdp = await context.newCDPSession(page);
  // The renderer dies before it answers, and the call's promise never
  // settles: awaited, it held the flow until its outer timeout closed the
  // browser (restorefix4's web runs: crashed 7 s after Save, then 21 min
  // until "Target page, context or browser has been closed"). A few seconds
  // for the crash, then on.
  await Promise.race([cdp.send("Page.crash").catch(() => {}), wait(5000)]);
  console.log(`  the save stored ${savedIn ? `${Date.now() - before} ms after Save` : "never"}; the tab crashed`);
  await page.screenshot({ path: `${out}/${label}-crashed.png` }).catch(() => {});
  // What the dead tab left, read by another page of the site.
  const watcher = await context.newPage();
  await watcher.goto(new URL("/faq.html", url).href, { waitUntil: "domcontentloaded", timeout: 60000 }).catch(() => {});
  const aLeft = await storedText(watcher, own);
  const sLeft = await storedText(watcher, savedKey);
  result.left = { bricks1, bricks2, a1_parts: partLines(a1), a_left_parts: partLines(aLeft), s2_parts: partLines(s2), s_left_parts: partLines(sLeft) };
  console.log(`  left: autosave ${partLines(aLeft)} part lines (the first edit's ${partLines(a1)}), the save ${partLines(sLeft)}`);
  const reached = savedIn && aLeft === a1 && sLeft === s2 && partLines(s2) !== partLines(a1);
  result.reached = reached;
  if (!reached) {
    console.log("  NOT REACHED: the autosave followed the Save before the crash, or the save never stored; nothing tested");
  } else {
    check("the kill: the stored autosave is the first edit's, the stored save has both", true);

    // -- 4. the site again, in a new tab --------------------------------------
    await watcher.close().catch(() => {});
    const again = await opened(url);
    if (!(await controlAt(again, "model_name"))) {
      check("the studio came up again", false);
    } else {
      await until(async () => ((await state(again)).awaited ?? 1) === 0 && ((await state(again)).bricks || 0) > 0, 600);
      await again.waitForTimeout(6000);
      const back = await state(again);
      const title = await again.title();
      await again.screenshot({ path: `${out}/${label}-back.png` }).catch(() => {});
      console.log(`  back: ${back.bricks} parts as "${title}" (the first edit had ${bricks1}, the save ${bricks2})`);
      result.back = { bricks: back.bricks, title };
      check("what comes back is the save, with both edits (the newest)", back.bricks === bricks2 && title.startsWith(NAME), `${back.bricks} parts`);

      // -- 5. the first Save --------------------------------------------------
      await press(again, "save");
      await again.waitForTimeout(3000);
      await until(async () => (await unstored(again)) === 0, 120);
      await again.waitForTimeout(2000);
      const after = await storedText(again, savedKey);
      result.after_parts = partLines(after);
      check("the first Save keeps both edits in the file, or leaves it and asks",
        partLines(after) === partLines(s2), `${partLines(after)} part lines, the save had ${partLines(s2)}`);
    }
  }
} catch (e) {
  check(`ran (${String(e.message || e).split("\n")[0]})`, false);
} finally {
  result.problems = problems.slice(0, 10);
  writeFileSync(`${out}/${label}.json`, JSON.stringify(result, null, 2));
  await browser.close().catch(() => {});
}
console.log(`${label}: ${result.checks.length} checks, ${failed ? `${failed} FAILED` : "all passed"}${result.reached === false ? " (NOT REACHED)" : ""}`);
process.exit(failed ? 1 : result.reached === false ? 2 : 0);
