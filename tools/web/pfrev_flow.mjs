// pfrev: an independent review of phonefeel (2026-11-30), the studio in a
// phone's browser writing the working model as the tab leaves view, reloading
// after the browser takes its drawing back, and a phone's keyboard through a
// hidden page input. Each attack runs the same way on pre261 and on the
// branch, so a finding is one the branch has and pre261 has not.
//
// Playwright never hides a page: hidden is made here as a phone has it, the
// page's frames stopped (requestAnimationFrame held) and document.hidden /
// visibilityState said with a visibilitychange. A tab thrown away is a reload
// (sessionStorage kept, as iOS reopens a discarded tab) or the page closed and
// a new one opened in the same browser (another tab: sessionStorage gone).
// The drawing taken back is WEBGL_lose_context.
//
//   node tools/web/pfrev_flow.mjs --url=http://127.0.0.1:13380 --label=a --out=DIR \
//     [--configs=iphone,android,desktop] [--steps=hide,drag,tabs,lost,loop,keys]
//
// Steps:
//   hide   a part deleted and the tab hidden at once; what the browser's storage
//          holds 1.5 s on (the autosave's parts), then the tab thrown away and
//          reopened: the edit kept or lost. Then many hides in a row with an
//          edit between each, and one with IndexedDB refusing every write
//          (storage full): what is kept, and that the page goes on.
//   drag   a part held by a finger (Chromium: CDP touches; WebKit: the mouse)
//          and moved, the tab hidden with it still held: the autosave's parts
//          read beside the model before the drag and after the drop.
//   tabs   two tabs of one browser on one saved model; one saves, the other
//          (an edit of its own pending) is hidden, then the other way round:
//          the saved file's bytes after each, and each tab's autosave.
//   lost   the drawing taken: the screen's words watched ("kept" once
//          stored, and since reds9 the page reopening the studio by itself
//          then, once a tab in five minutes; before, phonefeel3, it never
//          did), its Reload pressed if it did not, and what comes back
//          (parts, name, undo) beside what was there; the words in
//          en/de/fr/es; then, in the same tab, with the storage refusing
//          every write: never "kept", no reload of its own, Reload anyway,
//          and the words just before the press true of what the reload
//          brings back.
//   loop   the drawing taken again at every load for 90 s: how many
//          reloads (one: the page reopens the studio once, then waits on
//          the person's Reload).
//   keys   (finger configs) the keyboard: the model's name typed (one undo
//          step?), a field switched mid-word, paste, an IME word, the hidden
//          element's words once its field is gone; (desktop) typing exactly as
//          pre261.
// Writes DIR/<label>-<config>.json and pictures; exits 0 when it ran.
import { devices } from "playwright";
import { askApp, launch, START_MS } from "./browser.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = String(args.url || "http://127.0.0.1:13380").replace(/\/$/, "");
const out = resolve(String(args.out || "shots/pfrev"));
const label = String(args.label || "run");
const STEPS = String(args.steps || "hide,drag,tabs,lost,loop,keys").split(",");
const MODEL = String(args.model || "res://models/car.ldr");
mkdirSync(out, { recursive: true });

const without = ({ defaultBrowserType, ...rest }) => rest;
const CONFIGS = {
  iphone: { engine: "webkit", finger: true, said: "WebKit as an iPhone, 390 x 844",
    context: { ...without(devices["iPhone 13"]), viewport: { width: 390, height: 844 } } },
  android: { engine: "chromium", finger: true, said: "Chromium as an Android phone (Pixel 7)",
    context: without(devices["Pixel 7"]) },
  desktop: { engine: "chromium", finger: false, said: "Chromium on a desktop with a mouse, 1280 x 800",
    context: { viewport: { width: 1280, height: 800 } } },
  mac: { engine: "webkit", finger: false, said: "WebKit on a desktop with a mouse (Safari on a Mac), 1280 x 800",
    context: { viewport: { width: 1280, height: 800 } } },
};
const configs = String(args.configs || "iphone,android").split(",");

// Frames held and the page said hidden, as a phone's browser has a tab out of
// view; and back. Installed before the engine starts.
const GATE = () => {
  const raf = window.requestAnimationFrame.bind(window);
  const held = [];
  window.pfrevFrames = true;
  window.requestAnimationFrame = (cb) => {
    if (window.pfrevFrames) return raf(cb);
    held.push(cb);
    return 0;
  };
  window.pfrevHide = () => {
    window.pfrevFrames = false;
    Object.defineProperty(document, "hidden", { configurable: true, get: () => true });
    Object.defineProperty(document, "visibilityState", { configurable: true, get: () => "hidden" });
    document.dispatchEvent(new Event("visibilitychange"));
  };
  window.pfrevShow = () => {
    delete document.hidden;
    delete document.visibilityState;
    document.dispatchEvent(new Event("visibilitychange"));
    window.pfrevFrames = true;
    for (const cb of held.splice(0)) raf(cb);
  };
  // Storage full: every put into the files' store refused while set.
  window.pfrevFull = false;
  const put = IDBObjectStore.prototype.put;
  IDBObjectStore.prototype.put = function () {
    if (window.pfrevFull && this.name === "FILE_DATA") {
      window.pfrevRefused = (window.pfrevRefused || 0) + 1;
      throw new DOMException("The quota has been exceeded.", "QuotaExceededError");
    }
    return put.apply(this, arguments);
  };
  window.pfrevLoads = (Number(sessionStorage.getItem("pfrevLoads") || 0) + 1);
  sessionStorage.setItem("pfrevLoads", String(window.pfrevLoads));
  window.pfrevAlerts = [];
  const alert = window.alert;
  window.alert = (m) => { window.pfrevAlerts.push(String(m)); };
};

// Every file of user:// as the browser has stored it, whose key matches.
async function stored(page, pattern) {
  return page.evaluate((source) => new Promise((done) => {
    const re = new RegExp(source);
    const open = indexedDB.open("/userfs");
    open.onerror = () => done({});
    open.onsuccess = () => {
      const db = open.result;
      if (!db.objectStoreNames.contains("FILE_DATA")) { db.close(); done({}); return; }
      const tx = db.transaction("FILE_DATA", "readonly");
      const store = tx.objectStore("FILE_DATA");
      const found = {};
      const cursor = store.openCursor();
      cursor.onsuccess = () => {
        const c = cursor.result;
        if (!c) return;
        const key = String(c.key);
        const v = c.value;
        if (re.test(key) && v && v.contents) {
          const bytes = ArrayBuffer.isView(v.contents)
            ? new Uint8Array(v.contents.buffer, v.contents.byteOffset, v.contents.byteLength) : new Uint8Array(0);
          found[key] = { at: v.timestamp instanceof Date ? v.timestamp.getTime() : Number(v.timestamp || 0),
            size: bytes.length, text: new TextDecoder().decode(bytes) };
        }
        c.continue();
      };
      tx.oncomplete = () => { db.close(); done(found); };
      tx.onerror = () => { db.close(); done({}); };
    };
  }), pattern.source);
}

const tabOf = (page) => page.evaluate(() => window.brickworksTab || "").catch(() => "");
async function autosave(page, tab) {
  const t = tab || await tabOf(page);
  const all = await stored(page, new RegExp(`sessions/${t}/autosave\\.ldr$`));
  return Object.values(all)[0] || null;
}
// A file's placed parts: "colour x y z a..i file" of every type-1 line, in
// whichever FILE it is, sorted; and its FILE / name lines.
function parts(text) {
  if (!text) return null;
  const lines = text.replace(/\r/g, "").split("\n");
  const placed = [];
  let file = "";
  const files = [];
  for (const line of lines) {
    const t = line.trim();
    if (/^0 FILE /.test(t)) { file = t.slice(7); files.push(file); continue; }
    if (/^1 /.test(t)) placed.push(`${file}|${t.split(/\s+/).slice(1).join(" ")}`);
  }
  placed.sort();
  return { count: placed.length, placed, files, title: (lines.find((l) => /^0 !BRICKWORKS TITLE|^0 Name:|^0 /.test(l.trim())) || "").trim() };
}
function diff(a, b) {
  if (!a || !b) return { only_a: a ? a.count : 0, only_b: b ? b.count : 0 };
  const left = new Map();
  for (const p of a.placed) left.set(p, (left.get(p) || 0) + 1);
  const onlyB = [];
  for (const p of b.placed) {
    const n = left.get(p) || 0;
    if (n > 0) left.set(p, n - 1); else onlyB.push(p);
  }
  const onlyA = [];
  for (const [p, n] of left) for (let i = 0; i < n; i++) onlyA.push(p);
  return { only_a: onlyA.length, only_b: onlyB.length, a_lines: onlyA.slice(0, 4), b_lines: onlyB.slice(0, 4) };
}

const state = (page) => page.evaluate(() => {
  const s = window.brickworksState || {};
  return { bricks: s.bricks ?? null, held: s.held ?? null, carrying: s.carrying ?? null, selected: s.selected ?? null,
    history: s.history ?? null, editing: s.editing ?? null, title: (s.storage || {}).title ?? null,
    awaited: s.awaited ?? null, controls: s.controls ?? null,
    timeline: s.timeline ? { step: s.timeline.step ?? s.timeline.current ?? null, open: s.timeline.open ?? null } : null,
    unstored: typeof window.brickworksUnstored === "function" ? window.brickworksUnstored() : -1,
    loads: window.pfrevLoads, alerts: (window.pfrevAlerts || []).length };
}).catch((e) => ({ error: String(e).split("\n")[0] }));

async function studioUp(page, ms = START_MS) {
  const until = Date.now() + ms;
  while (Date.now() < until) {
    const up = await page.evaluate(() => {
      const boot = document.getElementById("boot");
      const c = document.getElementById("canvas");
      const gl = c && (c.getContext("webgl2") || c.getContext("webgl"));
      return Boolean(boot && boot.classList.contains("done") && Object.keys(window.brickworksControls || {}).length > 0
        && window.brickworksState && gl && !gl.isContextLost());
    }).catch(() => false);
    if (up) {
      for (let n = 0; n < 120; n++) {
        const s = await state(page);
        if (s.awaited === 0) break;
        await page.waitForTimeout(500);
      }
      return true;
    }
    await page.waitForTimeout(500);
  }
  return false;
}

let current = "";
async function shot(page, name) {
  await page.screenshot({ path: `${out}/${label}-${current}-${name}.png`, timeout: 60000 }).catch(() => {});
}
const key = (page, k, mods = {}) => page.evaluate(([k, mods]) => {
  const canvas = document.getElementById("canvas");
  const codes = { Delete: 46, Enter: 13, Escape: 27, s: 83, z: 90, y: 89 };
  for (const type of ["keydown", "keyup"]) {
    canvas.dispatchEvent(new KeyboardEvent(type, { key: k, code: k.length === 1 ? `Key${k.toUpperCase()}` : k,
      keyCode: codes[k] || 0, which: codes[k] || 0, ctrlKey: Boolean(mods.ctrl), shiftKey: Boolean(mods.shift), bubbles: true, cancelable: true }));
  }
}, [k, mods]);

// A part tapped and deleted (the phone's Delete in its bar, or the key).
async function deleteOne(page, finger, skip = 0) {
  const was = (await state(page)).bricks;
  const layout = await askApp(page, "Layout", { seconds: 15 });
  const targets = ((layout && layout.targets) || []).slice(skip, skip + 8);
  for (const target of targets) {
    if (finger) await page.touchscreen.tap(target.x, target.y);
    else await page.mouse.click(target.x, target.y);
    await page.waitForTimeout(900);
    if (((await state(page)).selected || 0) < 1) continue;
    const bar = await page.evaluate(() => (window.brickworksControls || {}).phone_delete || null);
    if (bar && finger) await page.touchscreen.tap(bar.x, bar.y);
    else await key(page, "Delete");
    for (let n = 0; n < 30; n++) {
      await page.waitForTimeout(150);
      const now = (await state(page)).bricks;
      if (now === was - 1) return { was, now, at: target };
    }
  }
  return null;
}

async function open(browser, config, url, { page = null, context = null } = {}) {
  const ctx = context || await browser.newContext(config.context);
  if (!context) await ctx.addInitScript(GATE);
  const p = page || await ctx.newPage();
  p.on("dialog", (d) => { d.accept().catch(() => {}); });
  await p.goto(url, { waitUntil: "domcontentloaded", timeout: 180000 });
  const up = await studioUp(p);
  // ?model= is the command line's --model, which opens that file at every
  // start: a reload would open it fresh in either build. The address put
  // back to /app, as a person's tab has it, so a reload restores the tab.
  if (up && /[?&]model=/.test(url)) await p.evaluate(() => history.replaceState(null, "", "/app")).catch(() => {});
  return { context: ctx, page: p, up };
}

async function reopen(page, how) {
  if (how === "reload") {
    await page.reload({ waitUntil: "domcontentloaded", timeout: 180000 });
  }
  const up = await studioUp(page);
  return up;
}

// -- hide ------------------------------------------------------------------
async function stepHide(browser, config) {
  const rows = [];
  const { context, page, up } = await open(browser, config, `${site}/app?model=${MODEL}`);
  if (!up) return { up: false };
  // Made the person's: one edit, settled and stored.
  const first = await deleteOne(page, config.finger);
  await page.waitForTimeout(4000);
  const tab = await tabOf(page);
  const base = parts((await autosave(page, tab) || {}).text);
  // 1. an edit and hidden at once.
  const edit = await deleteOne(page, config.finger, 1);
  const before = await state(page);
  await page.evaluate(() => window.pfrevHide());
  await page.waitForTimeout(1500);
  const hid = await autosave(page, tab);
  const hidParts = parts(hid && hid.text);
  const afterHide = await state(page);
  await shot(page, "hide-hidden");
  // thrown away: reloaded (iOS reopens a discarded tab with its sessionStorage).
  const back = await reopen(page, "reload");
  const reloaded = await state(page);
  rows.push({ attack: "edit then hidden at once, thrown away", first: Boolean(first), edit: Boolean(edit),
    bricks_before: before.bricks, unstored_after_hide: afterHide.unstored,
    autosave_parts_base: base && base.count, autosave_parts_at_hide: hidParts && hidParts.count,
    hide_vs_base: diff(base, hidParts), back, bricks_back: reloaded.bricks, title_back: reloaded.title,
    kept: reloaded.bricks === before.bricks });
  // 2. many hides in a row, an edit between each.
  const many = [];
  for (let n = 0; n < 4; n++) {
    await page.evaluate(() => window.pfrevShow());
    await page.waitForTimeout(400);
    const e = await deleteOne(page, config.finger, n % 3);
    await page.evaluate(() => window.pfrevHide());
    await page.waitForTimeout(250);
    many.push({ edit: Boolean(e), bricks: (await state(page)).bricks });
  }
  await page.waitForTimeout(2000);
  const manyStored = parts((await autosave(page, tab) || {}).text);
  const manyState = await state(page);
  await page.evaluate(() => window.pfrevShow());
  await page.waitForTimeout(1500);
  const manyBack = await reopen(page, "reload");
  const manyReloaded = await state(page);
  rows.push({ attack: "four edits, each hidden at once (250 ms apart), then thrown away", many,
    bricks_last: many[many.length - 1].bricks, autosave_parts: manyStored && manyStored.count,
    unstored: manyState.unstored, back: manyBack, bricks_back: manyReloaded.bricks,
    kept: manyReloaded.bricks === many[many.length - 1].bricks });
  // 3. storage full: every write into IndexedDB refused, an edit, hidden.
  await page.waitForTimeout(3500);
  const fullBase = (await state(page)).bricks;
  await page.evaluate(() => { window.pfrevFull = true; });
  const fe = await deleteOne(page, config.finger);
  await page.evaluate(() => window.pfrevHide());
  await page.waitForTimeout(1500);
  const fullHidden = await state(page);
  await page.evaluate(() => window.pfrevShow());
  await page.waitForTimeout(1500);
  const alive1 = await state(page);
  await page.evaluate(() => { window.pfrevFull = false; });
  // The chain ends: a later write lands.
  const fe2 = await deleteOne(page, config.finger);
  await page.evaluate(() => window.pfrevHide());
  await page.waitForTimeout(2500);
  const fullAfter = parts((await autosave(page, tab) || {}).text);
  const refused = await page.evaluate(() => window.pfrevRefused || 0);
  await page.evaluate(() => window.pfrevShow());
  await page.waitForTimeout(500);
  const fullNow = await state(page);
  rows.push({ attack: "storage full while hidden, then room again", base: fullBase, edit: Boolean(fe), edit2: Boolean(fe2),
    refused_puts: refused, unstored_full: fullHidden.unstored, page_alive: alive1.bricks != null,
    bricks_now: fullNow.bricks, autosave_parts_after: fullAfter && fullAfter.count, landed_after: Boolean(fullAfter) });
  await context.close().catch(() => {});
  return { rows };
}

// -- drag ------------------------------------------------------------------
async function stepDrag(browser, config) {
  const { context, page, up } = await open(browser, config, `${site}/app?model=${MODEL}`);
  if (!up) return { up: false };
  await deleteOne(page, config.finger);
  await page.waitForTimeout(4000);
  const tab = await tabOf(page);
  const base = parts((await autosave(page, tab) || {}).text);
  const layout = await askApp(page, "Layout", { seconds: 15 });
  const target = ((layout && layout.targets) || [])[2];
  if (!target) return { target: false };
  const cdp = config.engine === "chromium" && config.finger ? await context.newCDPSession(page) : null;
  const points = [];
  const down = async (x, y) => {
    if (cdp) await cdp.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x, y, id: 1 }] });
    else { await page.mouse.move(x, y); await page.mouse.down(); }
  };
  const move = async (x, y) => {
    if (cdp) await cdp.send("Input.dispatchTouchEvent", { type: "touchMove", touchPoints: [{ x, y, id: 1 }] });
    else await page.mouse.move(x, y, { steps: 3 });
  };
  const upTouch = async () => {
    if (cdp) await cdp.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
    else await page.mouse.up();
  };
  // Selected first (a tap), then held and moved: a part dragged.
  if (config.finger) await page.touchscreen.tap(target.x, target.y); else await page.mouse.click(target.x, target.y);
  await page.waitForTimeout(900);
  await down(target.x, target.y);
  await page.waitForTimeout(700);
  for (let n = 1; n <= 6; n++) {
    await move(target.x + n * 12, target.y - n * 6);
    await page.waitForTimeout(150);
    points.push(await state(page));
  }
  const mid = await state(page);
  // Still held: hidden (the person switches apps with the part in hand).
  const waitFirst = Number(args.dragwait || 0);
  if (waitFirst) await page.waitForTimeout(waitFirst);
  const preHide = parts((await autosave(page, tab) || {}).text);
  await page.evaluate(() => window.pfrevHide());
  await page.waitForTimeout(1500);
  const hid = parts((await autosave(page, tab) || {}).text);
  await shot(page, "drag-hidden");
  await page.evaluate(() => window.pfrevShow());
  await page.waitForTimeout(800);
  await upTouch();
  await page.waitForTimeout(4500);
  const dropped = parts((await autosave(page, tab) || {}).text);
  const end = await state(page);
  // And thrown away while hidden mid-drag: what a reopened tab holds.
  const r = {
    target, mid, points: points.map((p) => [p.bricks, p.carrying, p.held]),
    autosave_before_hide: preHide && preHide.count, autosave_at_hide: hid && hid.count,
    at_hide_vs_base: diff(base, hid), at_hide_vs_dropped: diff(dropped, hid), dropped_vs_base: diff(base, dropped),
    end,
  };
  // Half placed: a part line at hide that is in neither the model before the
  // drag nor the model after the drop.
  const inEither = new Set([...(base ? base.placed : []), ...(dropped ? dropped.placed : [])]);
  r.half_placed = hid ? hid.placed.filter((p) => !inEither.has(p)) : [];
  // Dropped in the middle: hidden mid-drag and the tab thrown away.
  await page.waitForTimeout(1000);
  const t2 = ((await askApp(page, "Layout", { seconds: 15 })) || {}).targets || [];
  const t = t2[3];
  if (t) {
    if (config.finger) await page.touchscreen.tap(t.x, t.y); else await page.mouse.click(t.x, t.y);
    await page.waitForTimeout(900);
    const settledBase = parts((await autosave(page, tab) || {}).text);
    await down(t.x, t.y);
    await page.waitForTimeout(700);
    for (let n = 1; n <= 6; n++) { await move(t.x - n * 12, t.y + n * 6); await page.waitForTimeout(150); }
    const mid2 = await state(page);
    await page.evaluate(() => window.pfrevHide());
    await page.waitForTimeout(1500);
    const hid2 = parts((await autosave(page, tab) || {}).text);
    if (cdp) await cdp.send("Input.dispatchTouchEvent", { type: "touchCancel", touchPoints: [] }).catch(() => {});
    else await page.mouse.up().catch(() => {});
    const back = await reopen(page, "reload");
    const again = await state(page);
    const reopened = parts((await autosave(page, tab) || {}).text);
    r.thrown_away = { mid: mid2, at_hide_vs_settled: diff(settledBase, hid2), back, bricks_back: again.bricks,
      reopened_vs_settled: diff(settledBase, reopened), half_placed_at_hide: hid2 ? hid2.placed.filter((p) => !(settledBase ? settledBase.placed : []).includes(p)) : [] };
  }
  await context.close().catch(() => {});
  return r;
}

// -- tabs ------------------------------------------------------------------
async function saveNamed(page, name) {
  // Save: Ctrl+S; a model with no file of its own asks a name (Save as).
  await key(page, "s", { ctrl: true });
  await page.waitForTimeout(1500);
  const asked = await page.evaluate(() => Object.keys(window.brickworksControls || {}));
  if (name) {
    await page.keyboard.press("Control+a").catch(() => {});
    await page.keyboard.type(name, { delay: 30 });
  }
  await key(page, "Enter");
  await page.waitForTimeout(2500);
  return asked.filter((n) => /save|name|file/i.test(n)).slice(0, 10);
}
async function stepTabs(browser, config) {
  const name = `pfrev${label}${config.engine[0]}${Date.now() % 100000}`;
  const one = await open(browser, config, `${site}/app?model=${MODEL}`);
  if (!one.up) return { up: false };
  await deleteOne(one.page, config.finger);
  await one.page.waitForTimeout(3000);
  const asked = await saveNamed(one.page, name);
  await one.page.waitForTimeout(3000);
  const modelRe = new RegExp(`models/${name}\\.ldr$`, "i");
  const savedAt = await stored(one.page, /\/models\/[^/]+\.ldr$/);
  const keyOf = Object.keys(savedAt).find((k) => modelRe.test(k)) || Object.keys(savedAt)[0] || "";
  const r = { name, asked, saved_files: Object.keys(savedAt).map((k) => k.split("/").pop()), saved_key: keyOf };
  // The second tab: the same browser, on the model saved last.
  const twoPage = await one.context.newPage();
  const two = await open(browser, config, `${site}/app`, { page: twoPage, context: one.context });
  r.two_up = two.up;
  r.two_title = (await state(two.page)).title;
  const tabOne = await tabOf(one.page);
  const tabTwo = await tabOf(two.page);
  r.tabs = [tabOne, tabTwo];
  // Each with an edit; one saves; the other hidden with its edit pending.
  const e2 = await deleteOne(two.page, config.finger, 2);
  const e1 = await deleteOne(one.page, config.finger, 4);
  await saveNamed(one.page, "");
  await one.page.waitForTimeout(3000);
  const fileAfterOneSaved = (await stored(one.page, modelRe))[keyOf];
  await two.page.evaluate(() => window.pfrevHide());
  await two.page.waitForTimeout(2000);
  const fileAfterTwoHid = (await stored(one.page, modelRe))[keyOf];
  const twoAuto = parts((await autosave(two.page, tabTwo) || {}).text);
  const oneAuto = parts((await autosave(one.page, tabOne) || {}).text);
  r.round1 = { e1: Boolean(e1), e2: Boolean(e2),
    file_same_after_two_hid: Boolean(fileAfterOneSaved && fileAfterTwoHid && fileAfterOneSaved.text === fileAfterTwoHid.text),
    file_parts: parts(fileAfterTwoHid && fileAfterTwoHid.text)?.count, one_autosave: oneAuto?.count, two_autosave: twoAuto?.count,
    two_bricks: (await state(two.page)).bricks, one_bricks: (await state(one.page)).bricks };
  // The other way round: two shown, saves (over a file saved elsewhere);
  // one, an edit pending, hidden.
  await two.page.evaluate(() => window.pfrevShow());
  await two.page.waitForTimeout(2500);
  r.round2_two_offer = await two.page.evaluate(() => Object.keys(window.brickworksControls || {}).filter((n) => /reload|elsewhere|offer/i.test(n)));
  const e1b = await deleteOne(one.page, config.finger, 1);
  await saveNamed(two.page, "");
  await two.page.waitForTimeout(3000);
  const fileAfterTwoSaved = (await stored(two.page, modelRe))[keyOf];
  await one.page.evaluate(() => window.pfrevHide());
  await one.page.waitForTimeout(2000);
  const fileAfterOneHid = (await stored(two.page, modelRe))[keyOf];
  r.round2 = { e1b: Boolean(e1b),
    two_save_wrote_over: Boolean(fileAfterTwoSaved && fileAfterOneSaved && fileAfterTwoSaved.text !== fileAfterOneSaved.text),
    file_same_after_one_hid: Boolean(fileAfterTwoSaved && fileAfterOneHid && fileAfterTwoSaved.text === fileAfterOneHid.text),
    file_parts: parts(fileAfterOneHid && fileAfterOneHid.text)?.count };
  // One thrown away (a new tab, its sessionStorage gone) and reopened.
  await one.page.close().catch(() => {});
  const three = await open(browser, config, `${site}/app`, { page: await one.context.newPage(), context: one.context });
  const s3 = await state(three.page);
  r.reopened_new_tab = { up: three.up, title: s3.title, bricks: s3.bricks, tab: await tabOf(three.page) };
  await one.context.close().catch(() => {});
  return r;
}

// -- lost ------------------------------------------------------------------
// What the drawing-taken screen may say (phonefeel3), read in each language.
// It says whether the latest changes are in the browser's storage; once they
// are, the page opens the studio again by itself, once a tab in five minutes
// (reds9), and otherwise the reload is the person's.
const KEPT_WORDS = "The browser took the studio's drawing back while it was away. Your work is kept.";
// Said in the moment the page opens the studio again by itself (reds9).
const OPENING_WORDS = "The browser took the studio's drawing back. Your work is kept: the studio is opening again.";
const KEPT = /Your work is kept/;
const LOST_WORDS = [
  KEPT_WORDS,
  OPENING_WORDS,
  "The browser took the studio's drawing back while it was away. Your latest changes are not in this browser's storage yet: reloading now would lose them.",
  "Reload",
  "Reload anyway",
];
// The screen as it is now: its words, its button, the page's count of
// writes not stored, and the loads so far (a reload of its own counted).
const lostScreen = (page) => page.evaluate(() => ({
  note: (document.getElementById("note") || {}).textContent || "",
  button: (document.getElementById("again") || {}).textContent || null,
  english: window.brickworksDrawingSaid || "",
  unstored: typeof window.brickworksUnstored === "function" ? window.brickworksUnstored() : -1,
  loads: window.pfrevLoads,
})).catch(() => null);
// The screen watched for [ms]: each change of words or button, and whether
// the page reloaded on its own (it never is to).
async function watchLost(page, ms, loads0) {
  const seen = [];
  const t0 = Date.now();
  let reloaded = false;
  while (Date.now() - t0 < ms) {
    await page.waitForTimeout(500);
    const s = await lostScreen(page);
    if (!s) continue;
    if (s.loads > loads0) { reloaded = true; break; }
    const last = seen[seen.length - 1];
    if (!last || last.english !== s.english || last.button !== s.button) {
      seen.push({ at_s: Math.round((Date.now() - t0) / 100) / 10, english: s.english, note: s.note, button: s.button, unstored: s.unstored });
    }
  }
  return { seen, reloaded_on_its_own: reloaded, last: seen[seen.length - 1] || null };
}
// The screen's button pressed, as the person would; then the page back.
async function pressAgain(page, config, loads0) {
  const at = await page.evaluate(() => {
    const b = document.getElementById("again");
    if (!b) return null;
    const box = b.getBoundingClientRect();
    return { x: box.x + box.width / 2, y: box.y + box.height / 2 };
  }).catch(() => null);
  if (!at) return { pressed: false };
  if (config.finger) await page.touchscreen.tap(at.x, at.y); else await page.mouse.click(at.x, at.y);
  let reloaded = false;
  for (let n = 0; n < 40; n++) {
    await page.waitForTimeout(500);
    const loads = await page.evaluate(() => window.pfrevLoads).catch(() => null);
    if (loads && loads > loads0) { reloaded = true; break; }
  }
  return { pressed: true, reloaded, back: reloaded ? await studioUp(page) : false };
}
const LOSE = () => {
  const c = document.getElementById("canvas");
  const gl = c && (c.getContext("webgl2") || c.getContext("webgl"));
  const ext = gl && gl.getExtension("WEBGL_lose_context");
  if (!ext) return false;
  ext.loseContext();
  return true;
};
async function stepLost(browser, config) {
  const r = {};
  const { context, page, up } = await open(browser, config, `${site}/app?model=${MODEL}`);
  if (!up) return { up: false };
  await deleteOne(page, config.finger);
  await deleteOne(page, config.finger, 1);
  // An edit settled, then one not (2.5 s calm not yet reached).
  await page.waitForTimeout(3500);
  await deleteOne(page, config.finger, 2);
  const before = await state(page);
  const beforeAuto = parts((await autosave(page) || {}).text);
  r.before = before;
  r.lost = await page.evaluate(LOSE);
  await page.waitForTimeout(400);
  r.note = await page.evaluate(() => (document.getElementById("note") || {}).textContent || "");
  await shot(page, "lost-note");
  // The words say the work is kept once it is in the browser's storage,
  // and the page then opens the studio again by itself (reds9).
  r.watched = await watchLost(page, 30000, before.loads);
  r.reloaded_on_its_own = r.watched.reloaded_on_its_own;
  r.said_kept = Boolean(r.watched.last && KEPT.test(r.watched.last.english) && r.watched.last.button === "Reload");
  await shot(page, "lost-offer");
  // Reload pressed, as the person would, where the page did not reopen.
  r.press = r.reloaded_on_its_own ? { pressed: false, reloaded: true, back: await studioUp(page) }
    : await pressAgain(page, config, before.loads);
  r.back = r.press.back;
  const after = await state(page);
  r.after = after;
  r.alerts = after.alerts;
  r.kept = after.bricks === before.bricks;
  r.title_kept = after.title === before.title;
  r.undo_kept = JSON.stringify(after.history) === JSON.stringify(before.history);
  r.autosave_before_vs_after = diff(beforeAuto, parts((await autosave(page) || {}).text));
  await shot(page, "lost-back");
  // The words, in each language: the loader's dictionary as served.
  r.words = {};
  for (const lang of ["en", "de", "fr", "es"]) {
    const p = await context.newPage();
    await p.route(/\.(wasm|pck)(\?|$)/, () => {});
    await p.goto(`${site}/app?lang=${lang}`, { waitUntil: "domcontentloaded", timeout: 120000 }).catch(() => {});
    await p.waitForTimeout(1500);
    r.words[lang] = await p.evaluate(() => {
      try { return loaderSays("The browser took the studio's drawing back while it was away. Your work is kept."); }
      catch (e) { return `(no loaderSays: ${e.message})`; }
    }).catch((e) => `(${e.message.split("\n")[0]})`);
    // Every sentence the drawing-taken screen may say, and its button's
    // words, as this language has them (the English back where it has none).
    r.words_all = r.words_all || {};
    r.words_all[lang] = await p.evaluate((keys) => {
      try { return keys.map((k) => loaderSays(k)); } catch (e) { return [`(no loaderSays: ${e.message})`]; }
    }, LOST_WORDS).catch((e) => [`(${e.message.split("\n")[0]})`]);
    await p.close().catch(() => {});
  }
  // Storage full: an edit that cannot be stored, then the drawing taken.
  // What the screen says, and what comes back.
  if (r.back) {
    await page.waitForTimeout(3500);
    const fullBefore = await state(page);
    await page.evaluate(() => { window.pfrevFull = true; });
    const e = await deleteOne(page, config.finger);
    await page.waitForTimeout(3500);
    const fullEdited = await state(page);
    await page.evaluate(LOSE);
    // The screen while the storage refuses: never a reload of its own, and
    // never "kept" (the edit is in no storage), with Reload anyway.
    const full = await watchLost(page, 12000, fullEdited.loads);
    await shot(page, "lost-full-offer");
    // The storage taking writes again: what the screen says then, and the
    // words just before the press, beside what the reload brings back.
    await page.evaluate(() => { window.pfrevFull = false; });
    const freed = await watchLost(page, 6000, fullEdited.loads);
    const beforePress = await lostScreen(page);
    const pressed = await pressAgain(page, config, fullEdited.loads);
    const s2 = await state(page);
    const saidKept = Boolean(beforePress && beforePress.english === KEPT_WORDS);
    const editKept = s2.bricks === fullEdited.bricks;
    r.full = { edit: Boolean(e), bricks_before: fullBefore.bricks, bricks_edited: fullEdited.bricks,
      unstored_when_lost: fullEdited.unstored, watched: full.seen, reloaded_on_its_own: full.reloaded_on_its_own || freed.reloaded_on_its_own,
      never_said_kept_while_full: full.seen.every((w) => w.english !== KEPT_WORDS),
      said_not_stored: Boolean(full.last && full.last.english !== KEPT_WORDS && full.last.button === "Reload anyway"),
      after_freed: freed.seen, words_before_press: beforePress, press: pressed,
      bricks_back: s2.bricks, edit_kept: editKept,
      // Kept said only of an edit the reload brought back.
      words_true: !saidKept || editKept };
  }
  await context.close().catch(() => {});
  return r;
}

// -- loop ------------------------------------------------------------------
async function stepLoop(browser, config) {
  const context = await browser.newContext(config.context);
  await context.addInitScript(GATE);
  // Every load loses its drawing 4 s after the canvas has one.
  await context.addInitScript(() => {
    const tryLose = () => {
      const c = document.getElementById("canvas");
      const gl = c && c.width > 0 && (c.getContext("webgl2") || c.getContext("webgl"));
      if (!gl || !window.Engine) { setTimeout(tryLose, 500); return; }
      setTimeout(() => {
        if (sessionStorage.getItem("pfrevLoseAll") !== "1") return;
        const ext = gl.getExtension("WEBGL_lose_context");
        if (ext) ext.loseContext();
      }, 4000);
    };
    addEventListener("DOMContentLoaded", () => setTimeout(tryLose, 500));
  });
  const page = await context.newPage();
  page.on("dialog", (d) => { d.accept().catch(() => {}); });
  await page.goto(`${site}/app?model=${MODEL}`, { waitUntil: "domcontentloaded", timeout: 180000 });
  const up = await studioUp(page);
  if (!up) return { up: false };
  const startLoads = await page.evaluate(() => window.pfrevLoads);
  await page.evaluate(() => sessionStorage.setItem("pfrevLoseAll", "1"));
  await page.evaluate(LOSE);
  const t0 = Date.now();
  let loads = startLoads;
  while (Date.now() - t0 < 90000) {
    await page.waitForTimeout(2000);
    const n = await page.evaluate(() => window.pfrevLoads).catch(() => null);
    if (n) loads = n;
  }
  const note = await page.evaluate(() => (document.getElementById("note") || {}).textContent || "").catch(() => "");
  const button_ = await page.evaluate(() => (document.getElementById("again") || {}).textContent || null).catch(() => null);
  await shot(page, "loop-90s");
  await page.evaluate(() => sessionStorage.removeItem("pfrevLoseAll")).catch(() => {});
  await context.close().catch(() => {});
  return { reloads_in_90s: loads - startLoads, note, button: button_ };
}

// -- keys ------------------------------------------------------------------
const kb = (page) => page.evaluate(() => {
  const els = [...document.querySelectorAll(".keys-in")];
  return { state: window.brickworksKeyboard ? window.brickworksKeyboard.state() : null,
    elements: els.map((e) => ({ tag: e.tagName.toLowerCase(), value: e.value, focused: document.activeElement === e })),
    active: document.activeElement ? document.activeElement.tagName.toLowerCase() + (document.activeElement.className ? "." + document.activeElement.className : "") : "" };
});
async function words(page) {
  return ((await askApp(page, "Words", { seconds: 15 })) || []).map(String);
}
async function tapControl(page, config, name) {
  const at = await page.evaluate((n) => (window.brickworksControls || {})[n] || null, name);
  if (!at) return null;
  if (config.finger) await page.touchscreen.tap(at.x, at.y); else await page.mouse.click(at.x, at.y);
  await page.waitForTimeout(1200);
  return at;
}
async function stepKeys(browser, config) {
  const r = {};
  const { context, page, up } = await open(browser, config, `${site}/app?model=${MODEL}`);
  if (!up) return { up: false };
  await deleteOne(page, config.finger);
  await page.waitForTimeout(3500);
  const names = await page.evaluate(() => Object.keys(window.brickworksControls || {}));
  r.fields = names.filter((n) => /name|search|find|ask|prompt|mail|title/i.test(n));
  const nameField = ["model_name", "phone_model_name", "name"].find((n) => names.includes(n)) || names.find((n) => /model_name|title/.test(n));
  r.name_field = nameField || null;
  // 1. the model's name typed: the title, one undo step.
  if (nameField) {
    const s0 = await state(page);
    await tapControl(page, config, nameField);
    r.k1_after_tap = await kb(page);
    await page.keyboard.type("Pfrev", { delay: 60 });
    await page.waitForTimeout(800);
    r.k1_typed = await kb(page);
    await page.keyboard.press("Enter");
    await page.waitForTimeout(1500);
    const s1 = await state(page);
    r.k1 = { title_before: s0.title, title_after: s1.title, history_before: s0.history, history_after: s1.history,
      after_enter: await kb(page) };
    // Undo once: the name back?
    await key(page, "z", { ctrl: true });
    await page.waitForTimeout(1200);
    const s2 = await state(page);
    r.k1.after_one_undo = { title: s2.title, history: s2.history };
    await key(page, "y", { ctrl: true });
    await page.waitForTimeout(1000);
    r.k1.after_redo = (await state(page)).title;
  }
  // 2. a field switched mid-word: the name, then the parts' search.
  const search = names.find((n) => /search/.test(n));
  r.search_field = search || null;
  if (nameField && search) {
    await tapControl(page, config, nameField);
    await page.keyboard.type("Ab", { delay: 60 });
    await page.waitForTimeout(400);
    const s0 = await state(page);
    await tapControl(page, config, search);
    r.k2_after_switch = await kb(page);
    await page.keyboard.type("2x4", { delay: 60 });
    await page.waitForTimeout(1500);
    const w = await words(page);
    r.k2 = { title_while: s0.title, title_now: (await state(page)).title, kb: await kb(page),
      words_with_2x4: w.filter((x) => /2x4/.test(x)).slice(0, 6), words_with_Ab: w.filter((x) => /Ab/.test(x)).slice(0, 6) };
    await page.keyboard.press("Escape");
    await page.waitForTimeout(800);
  }
  // 3. paste (an insertText, as the keyboard's paste puts words in) and an IME word.
  if (nameField) {
    await tapControl(page, config, nameField);
    await page.keyboard.insertText("Pasted Words");
    await page.waitForTimeout(1000);
    r.k3_paste = { kb: await kb(page), words: (await words(page)).filter((x) => /Pasted/.test(x)).slice(0, 4) };
    if (config.engine === "chromium") {
      const cdp = await context.newCDPSession(page);
      await cdp.send("Input.imeSetComposition", { text: "にほ", selectionStart: 2, selectionEnd: 2 }).catch((e) => { r.ime_error = e.message; });
      await page.waitForTimeout(400);
      r.k4_composing = await kb(page);
      await cdp.send("Input.insertText", { text: "日本" }).catch((e) => { r.ime_error = e.message; });
      await page.waitForTimeout(1000);
      r.k4_composed = { kb: await kb(page), words: (await words(page)).filter((x) => /日本|にほ/.test(x)).slice(0, 4) };
    }
    // 5. put away (Safari's Done: the element blurred): what it holds now.
    await page.evaluate(() => { if (document.activeElement && document.activeElement !== document.body) document.activeElement.blur(); });
    await page.waitForTimeout(1200);
    r.k5_done = { kb: await kb(page), title: (await state(page)).title };
    // A field tapped after: the old words in the element?
    if (search) {
      await tapControl(page, config, search);
      r.k5_next_field = await kb(page);
      await page.keyboard.press("Escape");
      await page.waitForTimeout(600);
    }
  }
  // 6. a field closed mid-word by a tap on the model.
  if (nameField) {
    await tapControl(page, config, nameField);
    await page.keyboard.type("Zz", { delay: 60 });
    const layout = await askApp(page, "Layout", { seconds: 15 });
    const t = ((layout && layout.targets) || [])[0];
    if (t) { if (config.finger) await page.touchscreen.tap(t.x, t.y); else await page.mouse.click(t.x, t.y); }
    await page.waitForTimeout(1500);
    r.k6_closed = { kb: await kb(page), title: (await state(page)).title };
  }
  // 7 (phonefeel2). The next field a box of lines, as the assistant's is:
  // the page's own show() with lines, played after words are typed in the
  // name, as WebKeyboard asks it. The single line's words must go.
  if (nameField && config.finger) {
    await tapControl(page, config, nameField);
    await page.keyboard.type("Qq", { delay: 60 });
    await page.waitForTimeout(600);
    const typed = await kb(page);
    await page.evaluate(() => window.brickworksKeyboard.show({ text: "", from: 0, to: 0, kind: "text", lines: true }));
    await page.waitForTimeout(300);
    r.k7_lines_next = { typed, after: await kb(page) };
    await page.evaluate(() => window.brickworksKeyboard.hide());
    await page.waitForTimeout(600);
    r.k7_lines_next.hidden = await kb(page);
    // 8. A secret field (an AI key's: the element a password one), its
    // keyboard put away with Done: the key must not stay in the page.
    await page.evaluate(() => window.brickworksKeyboard.show({ text: "sk-pfrev-secret", from: 15, to: 15, kind: "password", lines: false }));
    await page.waitForTimeout(300);
    const shown = await kb(page);
    const type = await page.evaluate(() => (document.querySelector("input.keys-in") || {}).type || "");
    await page.evaluate(() => { if (document.activeElement && document.activeElement !== document.body) document.activeElement.blur(); });
    await page.waitForTimeout(800);
    r.k8_secret_done = { shown, type, after: await kb(page) };
  }
  r.final_title = (await state(page)).title;
  await shot(page, "keys-end");
  await context.close().catch(() => {});
  return r;
}

// -- desk ------------------------------------------------------------------
// A desktop browser with a mouse: the model's name clicked and typed as a
// computer's keyboard types (keys to the canvas), one undo step; and Godot's
// own IME element (div.ime, contenteditable, focused while a field edits),
// through which a desktop browser's composed words (a dead key's é, a
// Japanese word) reach the studio: whether the page lets it be edited.
async function stepDesk(browser, config) {
  const r = {};
  const { context, page, up } = await open(browser, config, `${site}/app?model=${MODEL}`);
  if (!up) return { up: false };
  await deleteOne(page, false);
  await page.waitForTimeout(3500);
  const names = await page.evaluate(() => Object.keys(window.brickworksControls || {}));
  const nameField = ["model_name", "name"].find((n) => names.includes(n)) || names.find((n) => /model_name|title/.test(n));
  r.name_field = nameField || null;
  r.keyboard_wanted = await page.evaluate(() => Boolean(window.brickworksKeyboard && window.brickworksKeyboard.wanted()));
  if (nameField) {
    const s0 = await state(page);
    await tapControl(page, config, nameField);
    await page.keyboard.press("Control+a").catch(() => {});
    await page.keyboard.type("Pfrev", { delay: 60 });
    await page.waitForTimeout(600);
    r.active_while_typing = await page.evaluate(() => {
      const a = document.activeElement;
      return a ? `${a.tagName.toLowerCase()}${a.className ? "." + a.className : ""}` : "";
    });
    // Godot's IME element while the field edits.
    r.ime = await page.evaluate(() => {
      const ime = document.querySelector("div.ime");
      if (!ime) return null;
      const s = getComputedStyle(ime);
      const was = ime.innerHTML;
      ime.focus();
      const sel = getSelection();
      let inserted = false;
      try {
        const range = document.createRange();
        range.selectNodeContents(ime);
        range.collapse(false);
        sel.removeAllRanges();
        sel.addRange(range);
        inserted = document.execCommand("insertText", false, "é");
      } catch (e) {}
      const now = ime.innerHTML;
      ime.innerHTML = was;
      return { userSelect: s.webkitUserSelect || s.userSelect, display: s.display, editable: ime.isContentEditable,
        execInsert: inserted, took: now !== was, now: now.slice(0, 40), focused: document.activeElement === ime,
        ranges: sel.rangeCount };
    });
    await page.keyboard.press("Enter");
    await page.waitForTimeout(1500);
    const s1 = await state(page);
    r.typed = { title_before: s0.title, title_after: s1.title, history_before: s0.history, history_after: s1.history };
    if (config.engine === "chromium") {
      await tapControl(page, config, nameField);
      await page.keyboard.press("End").catch(() => {});
      const cdp = await context.newCDPSession(page);
      await cdp.send("Input.imeSetComposition", { text: "にほ", selectionStart: 2, selectionEnd: 2 }).catch((e) => { r.ime_error = e.message; });
      await page.waitForTimeout(300);
      await cdp.send("Input.insertText", { text: "日本" }).catch((e) => { r.ime_error = e.message; });
      await page.waitForTimeout(800);
      await page.keyboard.press("Enter");
      await page.waitForTimeout(1200);
      r.composed_title = (await state(page)).title;
    }
  }
  r.body_user_select = await page.evaluate(() => getComputedStyle(document.body).webkitUserSelect || getComputedStyle(document.body).userSelect);
  await shot(page, "desk");
  await context.close().catch(() => {});
  return r;
}

const summary = { site, label, at: new Date().toISOString(), configs: {} };
for (const name of configs) {
  const config = CONFIGS[name];
  current = name;
  console.log(`== ${label} ${name}: ${config.said}`);
  const browser = await launch({ quiet: true, engine: config.engine });
  const result = {};
  const run = async (step, fn) => {
    if (!STEPS.includes(step)) return;
    const t0 = Date.now();
    try {
      result[step] = await fn(browser, config);
    } catch (e) {
      result[step] = { error: e.message.split("\n")[0] };
    }
    console.log(`  ${step} (${Math.round((Date.now() - t0) / 1000)} s): ${JSON.stringify(result[step]).slice(0, 1500)}`);
    writeFileSync(`${out}/${label}-${name}.json`, JSON.stringify(result, null, 2));
  };
  await run("hide", stepHide);
  await run("drag", stepDrag);
  await run("tabs", stepTabs);
  await run("lost", stepLost);
  await run("loop", stepLoop);
  await run("keys", stepKeys);
  await run("desk", stepDesk);
  await browser.close().catch(() => {});
  summary.configs[name] = result;
}
writeFileSync(`${out}/${label}.json`, JSON.stringify(summary, null, 2));
console.log(`${label}: done`);
