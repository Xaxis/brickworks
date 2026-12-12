// pfrev2: a fresh review of phonefeel2 (2026-11-30), after pfrev's F1-F3.
// The same attacks on any build (pre261/live beside the branch), each read
// from what the page and the browser's storage hold, not from the app's word.
//
// Playwright never hides a page and never loses a drawing by itself: hidden
// is made as pfrev_flow made it (frames held, document.hidden said), the
// drawing taken is WEBGL_lose_context, storage full is every put into the
// files' store refused, and slow storage is the engine's sync held for N ms
// after it has read what the browser holds (IDBIndex "timestamp"'s cursor,
// IDBFS.getRemoteSet), so the page's own reads of the store go on meanwhile.
//
//   node tools/web/pfrev2_flow.mjs --url=http://127.0.0.1:13431 --label=b --out=DIR \
//     [--configs=iphone,android] [--steps=same,slow,tabs,keys]
//
// Steps:
//   same   the model renamed and stored; then, storage full or slow, renamed
//          again to a name of the same length and the drawing taken at once:
//          what the screen says (and, each time it says kept, whether the
//          browser's storage holds the new name: false_kept), whether the
//          page reloads by itself, and the name that comes back (by the
//          screen's button where the page waits, phonefeel3: words_true is
//          "kept" said only of a name that came back). Beside it the same
//          with a name of another length (the page must wait and say so).
//   slow   a part deleted and the drawing taken with the engine's write held
//          9.0 s and 11.5 s: the words over time, a reload of its own only
//          once the write has landed, and the part kept.
//   tabs   two tabs of one browser lose their drawings, and every load after
//          loses it as soon as it has one: reloads of its own per tab in 60 s.
//   keys   (finger configs) a tap on the model's name and typing at once; an
//          IME word mid-way and another field tapped, or the keyboard put
//          away (Chromium); Save's name dialog cancelled with words in it:
//          the field's words, and what the page's elements hold after.
// Writes DIR/<label>-<config>.json and pictures; exits 0 when it ran.
import { devices } from "playwright";
import { askApp, launch, START_MS } from "./browser.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = String(args.url || "http://127.0.0.1:13431").replace(/\/$/, "");
const out = resolve(String(args.out || "shots/pfrev2"));
const label = String(args.label || "run");
const STEPS = String(args.steps || "same,slow,tabs,keys").split(",");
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
};
const configs = String(args.configs || "iphone,android").split(",");

// Installed before the engine starts: frames held / page hidden on asking,
// storage full on asking, the engine's sync held on asking, and every load
// counted in sessionStorage (a reload keeps it).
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
  window.pfrevFull = false;
  const put = IDBObjectStore.prototype.put;
  IDBObjectStore.prototype.put = function () {
    if (window.pfrevFull && this.name === "FILE_DATA") {
      window.pfrevRefused = (window.pfrevRefused || 0) + 1;
      throw new DOMException("The quota has been exceeded.", "QuotaExceededError");
    }
    return put.apply(this, arguments);
  };
  // Slow storage: the engine's sync (IDBFS.getRemoteSet's cursor over the
  // "timestamp" index, then reconcile's readwrite) held pfrev2SlowMs after
  // it has read the store. Nothing else reads that index.
  window.pfrev2SlowMs = 0;
  window.pfrev2Held = [];
  const okc = IDBIndex.prototype.openKeyCursor;
  IDBIndex.prototype.openKeyCursor = function () {
    const req = okc.apply(this, arguments);
    const delay = window.pfrev2SlowMs;
    if (!delay || this.name !== "timestamp") return req;
    let handler = null;
    req.addEventListener("success", (event) => {
      if (req.result) { if (handler) handler.call(req, event); return; }
      const at = Date.now();
      window.pfrev2Held.push({ at, until: at + delay });
      setTimeout(() => { if (handler) handler.call(req, { target: { result: null } }); }, delay);
    });
    Object.defineProperty(req, "onsuccess", { configurable: true, set(fn) { handler = fn; }, get() { return handler; } });
    return req;
  };
  window.pfrevLoads = (Number(sessionStorage.getItem("pfrevLoads") || 0) + 1);
  sessionStorage.setItem("pfrevLoads", String(window.pfrevLoads));
  window.pfrevAlerts = [];
  window.alert = (m) => { window.pfrevAlerts.push(String(m)); };
  // The words the drawing-taken screen showed, as they changed.
  window.pfrev2Said = [];
  addEventListener("DOMContentLoaded", () => {
    const note = document.getElementById("note");
    if (!note) return;
    new MutationObserver(() => {
      const t = note.textContent || "";
      const last = window.pfrev2Said[window.pfrev2Said.length - 1];
      if (!last || last.text !== t) window.pfrev2Said.push({ at: Date.now(), text: t });
    }).observe(note, { childList: true, characterData: true, subtree: true });
  });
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
  }), pattern.source).catch(() => ({}));
}
const tabOf = (page) => page.evaluate(() => window.brickworksTab || "").catch(() => "");
async function autosave(page, tab) {
  const t = tab || await tabOf(page);
  const all = await stored(page, new RegExp(`sessions/${t}/autosave\\.ldr$`));
  return Object.values(all)[0] || null;
}

const state = (page) => page.evaluate(() => {
  const s = window.brickworksState || {};
  return { bricks: s.bricks ?? null, selected: s.selected ?? null, history: s.history ?? null,
    title: (s.storage || {}).title ?? null, awaited: s.awaited ?? null,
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
      if (now === was - 1) return { was, now };
    }
  }
  return null;
}

async function open(browser, config, url, { context = null } = {}) {
  const ctx = context || await browser.newContext(config.context);
  if (!context) await ctx.addInitScript(GATE);
  const p = await ctx.newPage();
  p.on("dialog", (d) => { d.accept().catch(() => {}); });
  await p.goto(url, { waitUntil: "domcontentloaded", timeout: 180000 });
  const up = await studioUp(p);
  if (up && /[?&]model=/.test(url)) await p.evaluate(() => history.replaceState(null, "", "/app")).catch(() => {});
  return { context: ctx, page: p, up };
}

const LOSE = () => {
  const c = document.getElementById("canvas");
  const gl = c && (c.getContext("webgl2") || c.getContext("webgl"));
  const ext = gl && gl.getExtension("WEBGL_lose_context");
  if (!ext) return false;
  ext.loseContext();
  return true;
};
const screenNow = (page) => page.evaluate(() => ({
  note: (document.getElementById("note") || {}).textContent || "",
  button: (document.getElementById("again") || {}).textContent || null,
  said: window.brickworksDrawingSaid || null,
  unstored: typeof window.brickworksUnstored === "function" ? window.brickworksUnstored() : -1,
  loads: window.pfrevLoads, held: (window.pfrev2Held || []).length,
})).catch((e) => ({ error: String(e).split("\n")[0] }));

async function tapControl(page, config, name, wait = 1200) {
  const at = await page.evaluate((n) => (window.brickworksControls || {})[n] || null, name);
  if (!at) return null;
  if (config.finger) await page.touchscreen.tap(at.x, at.y); else await page.mouse.click(at.x, at.y);
  if (wait) await page.waitForTimeout(wait);
  return at;
}
async function nameFieldOf(page) {
  const names = await page.evaluate(() => Object.keys(window.brickworksControls || {})).catch(() => []);
  return ["model_name", "phone_model_name", "name"].find((n) => names.includes(n))
    || names.find((n) => /model_name|title/.test(n)) || null;
}
// A word of LENGTH letters from SEED, not WAS.
function wordOf(seed, length, was) {
  let w = "";
  while (w.length < length) w += seed;
  w = w.slice(0, length);
  return w === was ? w.split("").reverse().join("") : w;
}
async function rename(page, config, field, text) {
  await tapControl(page, config, field);
  await page.keyboard.type(text, { delay: 40 });
  await page.waitForTimeout(300);
  await page.keyboard.press("Enter");
  await page.waitForTimeout(600);
  return (await state(page)).title;
}
// Until the autosave in the browser's storage carries WORD and nothing is
// out: that stored copy (its time, size).
async function landed(page, tab, word, ms = 30000) {
  const until = Date.now() + ms;
  while (Date.now() < until) {
    const s = await state(page);
    const a = await autosave(page, tab);
    if (s.unstored === 0 && a && a.text.includes(word)) return { at: a.at, size: a.size, waited_ms: ms - (until - Date.now()) };
    await page.waitForTimeout(250);
  }
  return null;
}
// What the screen does for MS after the drawing was taken: each word it
// says, the button, and whether the page reloaded by itself. With [word]
// (phonefeel3): each time the screen comes to say the work is kept, whether
// the autosave in the browser's storage then holds it; false_kept counts
// the times it did not.
const KEPT = /Your work is kept/;
async function watchScreen(page, loadsBefore, ms, word = null) {
  const seen = [];
  const t0 = Date.now();
  let reloaded = false;
  let falseKept = 0;
  while (Date.now() - t0 < ms) {
    const s = await screenNow(page);
    if (s.loads && s.loads > loadsBefore) { reloaded = true; seen.push({ t: Date.now() - t0, reloaded: true }); break; }
    const last = seen[seen.length - 1];
    if (!last || last.said !== s.said || last.button !== s.button || last.unstored !== s.unstored) {
      const one = { t: Date.now() - t0, said: s.said, button: s.button, unstored: s.unstored };
      if (word && KEPT.test(s.said || "") && !(last && KEPT.test(last.said || ""))) {
        const a = await autosave(page);
        one.stored_holds_it = Boolean(a && a.text.includes(word));
        if (!one.stored_holds_it) falseKept += 1;
      }
      seen.push(one);
    }
    await page.waitForTimeout(200);
  }
  return { reloaded, reload_ms: reloaded ? seen[seen.length - 1].t : null, seen, false_kept: falseKept };
}
// The screen's button pressed, as the person would; true once the page
// has reloaded.
async function pressAgain(page, config, loadsBefore) {
  const at = await page.evaluate(() => {
    const b = document.getElementById("again");
    if (!b) return null;
    const box = b.getBoundingClientRect();
    return { x: box.x + box.width / 2, y: box.y + box.height / 2 };
  }).catch(() => null);
  if (!at) return false;
  if (config.finger) await page.touchscreen.tap(at.x, at.y); else await page.mouse.click(at.x, at.y);
  for (let n = 0; n < 40; n++) {
    await page.waitForTimeout(500);
    const loads = await page.evaluate(() => window.pfrevLoads).catch(() => null);
    if (loads && loads > loadsBefore) return true;
  }
  return false;
}

// -- same ------------------------------------------------------------------
// One attack: how = "full" | "slow"; same = the second name as long as the first.
async function sameOnce(browser, config, how, same) {
  const r = { how, same };
  const { context, page, up } = await open(browser, config, `${site}/app?model=${MODEL}`);
  if (!up) { await context.close().catch(() => {}); return { ...r, up: false }; }
  await deleteOne(page, config.finger);
  await page.waitForTimeout(3500);
  const tab = await tabOf(page);
  const field = await nameFieldOf(page);
  r.field = field;
  if (!field) { await context.close().catch(() => {}); return { ...r, error: "no name field" }; }
  const title0 = (await state(page)).title || "Untitled";
  const L = Math.max(4, title0.length);
  const first = wordOf("Pfrevone", L, title0);
  r.first_typed = first;
  r.first_title = await rename(page, config, field, first);
  const land = await landed(page, tab, first);
  r.first_landed = land;
  if (!land) { await shot(page, `same-${how}-${same}-nofirst`); await context.close().catch(() => {}); return r; }
  if (how === "full") await page.evaluate(() => { window.pfrevFull = true; });
  else await page.evaluate(() => { window.pfrev2SlowMs = 20000; });
  const second = same ? wordOf("Zwotwoxy", first.length, first) : wordOf("Zwotwoxy", first.length + 3, first);
  r.second_typed = second;
  r.second_title = await rename(page, config, field, second);
  const before = await state(page);
  r.before = before;
  r.lost = await page.evaluate(LOSE);
  const lostAt = Date.now();
  r.ms_since_first_written = lostAt - land.at;
  await page.waitForTimeout(150);
  r.right_after = await screenNow(page);
  // Slow storage lands its write at 20 s: watched past it (phonefeel3).
  r.screen = await watchScreen(page, before.loads, how === "slow" ? 25000 : 16000, second);
  await shot(page, `same-${how}-${same ? "samelen" : "difflen"}`);
  if (!r.screen.reloaded) {
    // Not reopened by itself (never while the store holds an older copy, reds9),
    // the reload is the person's: the words just before the press, then the
    // press, and the name that comes back beside what they said.
    r.after_said = await page.evaluate(() => window.pfrev2Said || []).catch(() => []);
    r.words_before_press = await screenNow(page);
    r.button_reloaded = await pressAgain(page, config, before.loads);
  }
  if (r.screen.reloaded || r.button_reloaded) {
    r.back = await studioUp(page);
    const s = await state(page);
    const a = await autosave(page);
    r.after = { title: s.title, bricks: s.bricks, stored_has_second: Boolean(a && a.text.includes(second)),
      stored_has_first: Boolean(a && a.text.includes(first)) };
    r.second_kept = s.title === second;
    // "Kept" said just before the press only of a name that came back.
    if (r.words_before_press) r.words_true = !KEPT.test(r.words_before_press.said || "") || r.second_kept;
  }
  await context.close().catch(() => {});
  return r;
}
async function stepSame(browser, config) {
  const rows = [];
  for (const [how, same] of [["full", true], ["slow", true], ["full", false]]) {
    rows.push(await sameOnce(browser, config, how, same));
    const x = rows[rows.length - 1];
    console.log(`  same ${how} ${same ? "same length" : "other length"}: ` + JSON.stringify({
      reloaded: x.screen && x.screen.reloaded, false_kept: x.screen && x.screen.false_kept,
      button: x.button_reloaded || false, kept: x.second_kept, words_true: x.words_true,
      ms: x.ms_since_first_written }));
  }
  return rows;
}

// -- slow ------------------------------------------------------------------
async function slowOnce(browser, config, delay) {
  const r = { delay };
  const { context, page, up } = await open(browser, config, `${site}/app?model=${MODEL}`);
  if (!up) { await context.close().catch(() => {}); return { ...r, up: false }; }
  await deleteOne(page, config.finger);
  await page.waitForTimeout(4000);
  const edit = await deleteOne(page, config.finger, 1);
  r.edit = edit;
  await page.evaluate((d) => { window.pfrev2SlowMs = d; }, delay);
  const before = await state(page);
  r.before = before;
  r.lost = await page.evaluate(LOSE);
  r.screen = await watchScreen(page, before.loads, delay + 9000);
  r.held = await page.evaluate(() => window.pfrev2Held || []).catch(() => null);
  await shot(page, `slow-${delay}`);
  if (!r.screen.reloaded) {
    const at = await page.evaluate(() => {
      const b = document.getElementById("again");
      if (!b) return null;
      const box = b.getBoundingClientRect();
      return { x: box.x + box.width / 2, y: box.y + box.height / 2 };
    }).catch(() => null);
    r.button_at = at;
    if (at) {
      if (config.finger) await page.touchscreen.tap(at.x, at.y); else await page.mouse.click(at.x, at.y);
      for (let n = 0; n < 40; n++) {
        await page.waitForTimeout(500);
        const loads = await page.evaluate(() => window.pfrevLoads).catch(() => null);
        if (loads && loads > before.loads) { r.button_reloaded = true; break; }
      }
    }
  }
  r.back = await studioUp(page);
  const s = await state(page);
  r.after = { bricks: s.bricks, title: s.title };
  r.kept = s.bricks === before.bricks;
  await context.close().catch(() => {});
  return r;
}
async function stepSlow(browser, config) {
  const rows = [];
  for (const d of [9000, 11500]) {
    rows.push(await slowOnce(browser, config, d));
    const x = rows[rows.length - 1];
    console.log(`  slow ${d}: ` + JSON.stringify({ reloaded: x.screen && x.screen.reloaded, at: x.screen && x.screen.reload_ms,
      button: x.button_reloaded || false, kept: x.kept }));
  }
  return rows;
}

// -- tabs ------------------------------------------------------------------
async function stepTabs(browser, config) {
  const context = await browser.newContext(config.context);
  await context.addInitScript(GATE);
  // Every load after the flag is set loses its drawing as soon as it has one.
  await context.addInitScript(() => {
    if (sessionStorage.getItem("pfrev2LoseAtBoot") !== "1") return;
    const tryLose = () => {
      const c = document.getElementById("canvas");
      let gl = null;
      try { gl = c && c.width > 0 && window.Engine && (c.getContext("webgl2")); } catch (e) {}
      if (!gl) { setTimeout(tryLose, 100); return; }
      const ext = gl.getExtension("WEBGL_lose_context");
      if (ext) { window.pfrev2LostAtBoot = Date.now(); ext.loseContext(); }
    };
    addEventListener("DOMContentLoaded", () => setTimeout(tryLose, 100));
  });
  const tabs = [];
  for (const name of ["A", "B"]) {
    const p = await context.newPage();
    p.on("dialog", (d) => { d.accept().catch(() => {}); });
    await p.goto(`${site}/app?model=${MODEL}`, { waitUntil: "domcontentloaded", timeout: 180000 });
    const up = await studioUp(p);
    if (up) await p.evaluate(() => history.replaceState(null, "", "/app")).catch(() => {});
    tabs.push({ name, page: p, up });
  }
  if (!tabs.every((t) => t.up)) { await context.close().catch(() => {}); return { up: tabs.map((t) => t.up) }; }
  for (const t of tabs) {
    t.loads0 = await t.page.evaluate(() => window.pfrevLoads);
    await t.page.evaluate(() => sessionStorage.setItem("pfrev2LoseAtBoot", "1"));
  }
  await Promise.all(tabs.map((t) => t.page.evaluate(LOSE)));
  const t0 = Date.now();
  while (Date.now() - t0 < 60000) {
    for (const t of tabs) {
      const n = await t.page.evaluate(() => window.pfrevLoads).catch(() => null);
      if (n) t.loads = n;
    }
    await tabs[0].page.waitForTimeout(1000);
  }
  const r = {};
  for (const t of tabs) {
    const s = await screenNow(t.page);
    r[t.name] = { reloads_in_60s: (t.loads || t.loads0) - t.loads0, said: s.said, button: s.button,
      lost_at_boot: await t.page.evaluate(() => window.pfrev2LostAtBoot || null).catch(() => null) };
    current = config.name;
    await shot(t.page, `tabs-${t.name}`);
    await t.page.evaluate(() => sessionStorage.removeItem("pfrev2LoseAtBoot")).catch(() => {});
  }
  await context.close().catch(() => {});
  return r;
}

// -- keys ------------------------------------------------------------------
const kb = (page) => page.evaluate(() => {
  const els = [...document.querySelectorAll(".keys-in")];
  return { elements: els.map((e) => ({ tag: e.tagName.toLowerCase(), type: e.type || "", value: e.value })),
    words_left: els.some((e) => e.value !== ""),
    active: document.activeElement ? document.activeElement.tagName.toLowerCase() : "" };
}).catch((e) => ({ error: String(e).split("\n")[0] }));
async function words(page) {
  return ((await askApp(page, "Words", { seconds: 15 })) || []).map(String);
}
async function stepKeys(browser, config) {
  const r = {};
  const { context, page, up } = await open(browser, config, `${site}/app?model=${MODEL}`);
  if (!up) return { up: false };
  await deleteOne(page, config.finger);
  await page.waitForTimeout(3500);
  const field = await nameFieldOf(page);
  r.field = field;
  const names = await page.evaluate(() => Object.keys(window.brickworksControls || {}));
  const search = names.find((n) => /search/.test(n)) || null;
  r.search = search;
  if (field) {
    // K1. A tap on the name and typing at once, as a quick thumb does: the
    // name the words typed, every letter.
    const s0 = await state(page);
    await tapControl(page, config, field, 0);
    await page.keyboard.type("Quicktyped", { delay: 30 });
    await page.waitForTimeout(2000);
    const mid = await state(page);
    await page.keyboard.press("Enter");
    await page.waitForTimeout(1500);
    const s1 = await state(page);
    r.k1_tap_and_type = { title_before: s0.title, title_typing: mid.title, title_after: s1.title,
      every_letter: s1.title === "Quicktyped", history_before: s0.history, history_after: s1.history, kb: await kb(page) };
    // K1b. The same with a pause after the tap (the app has shown the field).
    await tapControl(page, config, field, 1500);
    await page.keyboard.type("Slowtyped", { delay: 30 });
    await page.waitForTimeout(1500);
    await page.keyboard.press("Enter");
    await page.waitForTimeout(1500);
    const s2 = await state(page);
    r.k1b_tap_wait_type = { title_after: s2.title, every_letter: s2.title === "Slowtyped", history_after: s2.history };
  }
  if (field && config.engine === "chromium") {
    const cdp = await context.newCDPSession(page);
    // K2. An IME word mid-way in the name, then the parts' search tapped.
    if (search) {
      await tapControl(page, config, field);
      const t0 = (await state(page)).title;
      await page.keyboard.type("Ab", { delay: 40 });
      await cdp.send("Input.imeSetComposition", { text: "にほ", selectionStart: 2, selectionEnd: 2 }).catch((e) => { r.ime_error = e.message; });
      await page.waitForTimeout(500);
      const composing = await kb(page);
      const tMid = (await state(page)).title;
      await tapControl(page, config, search);
      const switched = await kb(page);
      await page.keyboard.type("2x4", { delay: 60 });
      await page.waitForTimeout(1500);
      const w = await words(page);
      r.k2_ime_then_field = { title_before: t0, title_composing: tMid, composing, switched,
        title_after: (await state(page)).title, kb_after: await kb(page),
        search_words: w.filter((x) => /2x4|にほ/.test(x)).slice(0, 8) };
      await page.keyboard.press("Escape");
      await page.waitForTimeout(800);
      await page.keyboard.press("Escape");
      await page.waitForTimeout(800);
    }
    // K3. An IME word mid-way, the keyboard put away (Done: the element blurred).
    await tapControl(page, config, field);
    await page.keyboard.type("Cd", { delay: 40 });
    await cdp.send("Input.imeSetComposition", { text: "かな", selectionStart: 2, selectionEnd: 2 }).catch((e) => { r.ime_error = e.message; });
    await page.waitForTimeout(500);
    const composing = await kb(page);
    const tMid = (await state(page)).title;
    await page.evaluate(() => { if (document.activeElement && document.activeElement !== document.body) document.activeElement.blur(); });
    await page.waitForTimeout(1500);
    r.k3_ime_then_done = { composing, title_composing: tMid, title_after: (await state(page)).title, kb_after: await kb(page) };
  }
  // K4. Save's name asked, words typed, the dialog cancelled.
  await key(page, "s", { ctrl: true });
  let asked = null;
  for (let n = 0; n < 40 && !asked; n++) {
    await page.waitForTimeout(250);
    asked = await page.evaluate(() => (window.brickworksControls || {}).save_name || null).catch(() => null);
  }
  r.k4_asked = Boolean(asked);
  if (asked) {
    await tapControl(page, config, "save_name");
    await page.keyboard.type("Hidden Words", { delay: 40 });
    await page.waitForTimeout(800);
    const typed = await kb(page);
    await tapControl(page, config, "save_name_cancel", 1800);
    r.k4_dialog_cancelled = { typed, after: await kb(page),
      dialog_gone: !(await page.evaluate(() => Boolean((window.brickworksControls || {}).save_name)).catch(() => true)) };
  }
  r.final_title = (await state(page)).title;
  await shot(page, "keys-end");
  await context.close().catch(() => {});
  return r;
}

const summary = { site, label, at: new Date().toISOString(), configs: {} };
for (const name of configs) {
  const config = { ...CONFIGS[name], name };
  current = name;
  const browser = await launch({ quiet: true, engine: config.engine });
  const result = { said: config.said };
  console.log(`${label} ${name}: ${config.said}`);
  try {
    if (STEPS.includes("same")) result.same = await stepSame(browser, config);
    if (STEPS.includes("slow")) result.slow = await stepSlow(browser, config);
    if (STEPS.includes("tabs")) { result.tabs = await stepTabs(browser, config); console.log("  tabs: " + JSON.stringify(result.tabs)); }
    if (STEPS.includes("keys") && config.finger) { result.keys = await stepKeys(browser, config); console.log("  keys: " + JSON.stringify(result.keys)); }
  } catch (e) {
    result.error = String(e && e.stack || e).split("\n").slice(0, 4).join(" | ");
    console.log(`  error: ${result.error}`);
  }
  await browser.close().catch(() => {});
  summary.configs[name] = result;
  writeFileSync(`${out}/${label}-${name}.json`, JSON.stringify(result, null, 1));
}
writeFileSync(`${out}/${label}.json`, JSON.stringify(summary, null, 1));
console.log(`wrote ${out}/${label}.json`);
