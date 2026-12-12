// rfrev: a tab that dies while the browser's storage is slow, just after a Save
// (a review of restorefix, gaterev G2), in real Chromium.
//
//   set -a; . ./.env; set +a
//   node tools/web/relay_server.mjs 13620 --static=build/web &        # a local export
//   node tools/web/rfrev_flow.mjs --url=http://127.0.0.1:13620/app --out=DIR [--slow=4000]
//
// user:// is IndexedDB, and the engine copies it there with Emscripten's IDBFS:
// it lists the files that changed (by time) at once, then reads the stored list
// (a cursor over every key, one event each), and only then reads each listed
// file's bytes as they are at that moment and stores them in one transaction.
// A file written between the list and the store is stored with the next copy if
// it was not on the list; one that was is stored as it is by then. Save writes
// the model's file and autosave_file.json (its note, "saved"); the autosave
// that follows writes autosave.ldr and autosave_file.json (no note, "known" the
// save's bytes). Landing in that gap, the newer record is stored with the Save,
// and the autosave it describes is not: a tab that dies before the next copy
// leaves the older autosave beside a record that calls the saved file its own.
//
// The gap is made wide here (--slow ms on the end of the stored list's cursor,
// as on a phone with many files stored) so that it is met every run:
//   1. A model opened from the address, named and saved; a part deleted, its
//      autosave stored.
//   2. Storage slowed; another part deleted, and Save pressed half a second
//      later: the autosave follows two seconds after, inside the copy's gap.
//   3. When storage holds the save, a record with no note, and still the first
//      edit's autosave, the tab's renderer crashes (CDP Page.crash).
//   4. The site again in a new tab (the dead tab's session): what comes back,
//      whether the person is asked, and what the first Save writes.
// Exits 1 when the save's last edit is lost unasked, 2 when the state was not
// reached, 0 otherwise.
import { askApp, launch } from "./browser.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = String(args.url || "http://127.0.0.1:13620/app");
const out = resolve(String(args.out || "shots/rfrev"));
const label = String(args.label || "run");
const model = String(args.model || "res://models/house.ldr");
const slow = Number(args.slow || 4000);
mkdirSync(out, { recursive: true });
const USER = "/userfs/godot/app_userdata/Brickworks";
const NAME = `Rfrev Flow ${label}`.replace(/[^A-Za-z0-9 ]/g, " ").slice(0, 40).trim();
const join = (base, query) => `${base}${base.includes("?") ? "&" : "?"}${query}`;
const wait = (ms) => new Promise((done) => setTimeout(done, ms));
const result = { label, url, model, name: NAME, slow, checks: [], log: [] };
let failed = 0;
function check(what, ok, said = "") {
  result.checks.push({ what, ok, said });
  if (!ok) failed++;
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}${said ? ` (${said})` : ""}`);
  return ok;
}
function say(line) {
  result.log.push(line);
  console.log(`  ${line}`);
}

const browser = await launch({ quiet: true });
const context = await browser.newContext({ viewport: { width: 1280, height: 800 } });
// The end of the engine's read of the stored list held back by window.__rfSlow
// ms: the gap between its list of changed files and its read of their bytes.
await context.addInitScript(() => {
  const open = IDBIndex.prototype.openKeyCursor;
  IDBIndex.prototype.openKeyCursor = function (...rest) {
    const request = open.apply(this, rest);
    let held = 0;
    try {
      held = this.name === "timestamp" && this.objectStore.name === "FILE_DATA" ? Number(window.__rfSlow || 0) : 0;
    } catch (e) { held = 0; }
    if (!held) return request;
    let handler = null;
    Object.defineProperty(request, "onsuccess", { configurable: true, get() { return handler; }, set(fn) { handler = fn; } });
    request.addEventListener("success", (event) => {
      if (!handler) return;
      if (request.result) { handler.call(request, event); return; }
      window.__rfHeld = (window.__rfHeld || 0) + 1;
      setTimeout(() => handler.call(request, event), held);
    });
    return request;
  };
});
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
      await page.waitForTimeout(100);
      if ((await state(page)).bricks === was - 1) {
        await page.keyboard.press("Escape");
        return true;
      }
    }
  }
  return false;
}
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
function record(text) {
  try { return JSON.parse(text); } catch (e) { return null; }
}

let reached = false;
try {
  // -- 1. a saved model, an edit, its autosave stored ---------------------------
  console.log(`== ${label}: ${model} at ${url}, storage slowed ${slow} ms`);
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
  const note = `${USER}/sessions/${tab}/autosave_file.json`;
  await until(async () => (await unstored(page)) === 0, 120);
  await page.waitForTimeout(4000);
  const s0 = await storedText(page, savedKey);
  const a0 = await storedText(page, own);
  check("a part deleted", await deleteAPart(page));
  const bricks1 = (await state(page)).bricks;
  check("its autosave reaches the browser's storage", await until(async () => {
    const now = await storedText(page, own);
    return now !== a0 && partLines(now) > 0 && (await unstored(page)) === 0;
  }, 300));
  await page.waitForTimeout(1500);
  const a1 = await storedText(page, own);
  say(`stored: autosave ${partLines(a1)} part lines, record ${await storedText(page, note)}`);

  // -- 2. storage slowed; an edit, Save half a second later ----------------------
  await page.evaluate((ms) => { window.__rfSlow = ms; window.__rfHeld = 0; }, slow);
  check("another part deleted", await deleteAPart(page));
  const bricks2 = (await state(page)).bricks;
  const t0 = Date.now();
  await page.waitForTimeout(500);
  await press(page, "save");
  say(`Save pressed ${Date.now() - t0} ms after the edit (the autosave follows at 2500)`);

  // -- 3. the save stored with a record of no note, the autosave not yet ----------
  let seen = "";
  reached = await until(async () => {
    const x = await storedText(page, savedKey);
    const r = record(await storedText(page, note));
    const a = await storedText(page, own);
    const now = `+${Date.now() - t0} ms: save ${partLines(x)}, autosave ${partLines(a)}, record ${JSON.stringify(r)}`;
    if (now !== seen) { seen = now; say(now); }
    return x !== s0 && partLines(x) > 0 && r && !("saved" in r) && a === a1;
  }, 40, 50);
  const x2 = await storedText(page, savedKey);
  const r2 = await storedText(page, note);
  if (reached) {
    const cdp = await context.newCDPSession(page);
    // Page.crash's reply never comes (the renderer dies first): not awaited
    // past a few seconds, or the flow hangs to its outer timeout (restorefix5).
    await Promise.race([cdp.send("Page.crash").catch(() => {}), wait(5000)]);
    say(`crashed at +${Date.now() - t0} ms; cursor ends held ${await page.evaluate(() => window.__rfHeld).catch(() => "?")}`);
  }
  const watcher = await opened(new URL("/faq.html", url).href).catch(() => null);
  const aLeft = watcher ? await storedText(watcher, own) : "";
  const xLeft = watcher ? await storedText(watcher, savedKey) : "";
  const rLeft = watcher ? await storedText(watcher, note) : "";
  if (watcher) await watcher.close().catch(() => {});
  result.left = { bricks1, bricks2, a1: partLines(a1), a_left: partLines(aLeft), x2: partLines(x2), x_left: partLines(xLeft), record: rLeft, record_at_crash: r2 };
  say(`left in storage: autosave ${partLines(aLeft)} part lines (the first edit's ${partLines(a1)}), the save ${partLines(xLeft)}, record ${rLeft}`);
  if (!reached || aLeft !== a1 || xLeft !== x2) {
    reached = false;
    console.log("  NOT REACHED: the state never stood still in storage at the crash");
  } else {
    // -- 4. the site again, in a new tab ----------------------------------------
    const again = await opened(url);
    if (!(await controlAt(again, "model_name"))) {
      check("the studio came up again", false);
    } else {
      await until(async () => ((await state(again)).awaited ?? 1) === 0 && ((await state(again)).bricks || 0) > 0, 600);
      await again.waitForTimeout(6000);
      const back = await state(again);
      const title = await again.title();
      const asked = Boolean(await controlAt(again, "reload_model", 4));
      await again.screenshot({ path: `${out}/${label}-back.png` }).catch(() => {});
      say(`back: ${back.bricks} parts as "${title}" (the first edit had ${bricks1}, the save ${bricks2}); asked ${asked}`);
      result.back = { bricks: back.bricks, title, asked };
      check("what comes back is the save, the newest (or the person is asked)", back.bricks === bricks2 || asked, `${back.bricks} parts`);
      await press(again, "save");
      await again.waitForTimeout(3000);
      await until(async () => (await unstored(again)) === 0, 120);
      await again.waitForTimeout(2000);
      const after = await storedText(again, savedKey);
      result.after_parts = partLines(after);
      check("the first Save keeps the save's last edit in the file, or leaves it and asks",
        partLines(after) === partLines(x2), `${partLines(after)} part lines, the save had ${partLines(x2)}`);
    }
  }
} catch (e) {
  check(`ran (${String(e.message || e).split("\n")[0]})`, false);
} finally {
  result.reached = reached;
  result.problems = problems.slice(0, 10);
  writeFileSync(`${out}/${label}.json`, JSON.stringify(result, null, 2));
  await browser.close().catch(() => {});
}
console.log(`${label}: ${result.checks.length} checks, ${failed ? `${failed} FAILED` : "all passed"}${reached ? "" : " (NOT REACHED)"}`);
process.exit(failed ? 1 : reached ? 0 : 2);
