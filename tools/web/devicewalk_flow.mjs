// The studio walked as a person walks it, on every phone and tablet (devicewalk, 2026-12-01).
// The owner (11-30): "I was just using the studio app in my browser on iphone and it is really
// clunky". Three units fixed what they measured (the browser taking the finger, touch answered
// before the draw, every size and orientation); this walks the whole studio after them and
// counts every clunk a person meets, with its picture.
//
//   set -a; . ./.env; set +a; export BW_BYPASS="$VERCEL_BYPASS"
//   node tools/web/relay_server.mjs 13520 --static=build/web &      (or a preview's /app)
//   node tools/web/devicewalk_flow.mjs --url=http://127.0.0.1:13520/app --out=DIR
//     [--devices=se,promax,ipad,ipadside,android] [--bar]
//
// Each device is a touch context (hasTouch, isMobile) in Chromium on SwiftShader, at its own
// size and ratio, with its browser's user agent, and a throwaway account of its own (minted
// for the run, deleted at its end). On each, in order, what a person does:
//   open     the studio on a set (?new=1&library=omr-106-1), then More › New: a blank model
//   Simple   a 2 x 4 from the tray put down three times, the tile let go, a wall tapped,
//            Turn, Undo, a hold on a wall for More like this and one of its family taken
//   Full     the header's Full, a part tapped, carried 50 points and let go, Turn, the parts
//            list searched ("2x4"), its first part put down
//   turned   the phone turned on its side and back
//   save     More › Save, a name typed, Enter
//   share    More › Share, not listed, Publish, the link read; the model's page opened
//   gallery  the gallery opened
//
// A clunk is counted at the step it is met, with the step's picture:
//   dead     a tap that does nothing, or the wrong thing (the state the act asks for never came)
//   small    a target under 44 points either way (the app's own audit, brickworksAskPhone; on
//            the site's pages, where a finger lands by elementFromPoint)
//   off      a target off the screen, or under another target of the same layer (their boxes
//            overlap by a quarter of the smaller)
//   keyboard the field typed in under the keyboard: the keyboard's height for the device told
//            to the app as the page's visual viewport tells it (window.brickworksKeyboardNow),
//            then the field's box read back
//   jump     a control that moves with no finger down (two reads of the page's control map a
//            second apart, once the step has settled)
//   slow     a touch whose answer took more than 100 ms of the page's own script: from the
//            touch's lift to the first frame that drew after it, every frame's time less its
//            time inside WebGL (phonespeed's measure: SwiftShader's drawing is not a phone's,
//            the script is)
// A clunk met again at a later step (the same kind and target) counts again: the ranking is by
// how often a person meets it. DIR/walk.json holds every step; DIR/clunks.json the table, by
// device and kind, and each clunk with its picture. --bar exits 1 when an act never came.
import { askApp, clickStill, framesDrawn, launch } from "./browser.mjs";
import { deleteAccount, mintSession, STORAGE_KEY } from "./session.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
import { loadavg } from "node:os";
import path from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...v] = a.replace(/^--/, "").split("=");
  return [k, v.join("=") || "1"];
}));
if (!args.url) {
  console.error("devicewalk_flow: --url=<build>/app");
  process.exit(2);
}
const app = String(args.url).replace(/\/+$/, "").replace(/\/app$/, "") + "/app";
const site = new URL(app).origin;
if (/^(?:www\.)?brickworks\.diy$/.test(new URL(app).host)) {
  console.error("devicewalk_flow: never on brickworks.diy");
  process.exit(2);
}
const bypass = String(args.bypass || process.env.BW_BYPASS || "");
const withBypass = (address) => bypass
  ? `${address}${address.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`
  : address;
const out = path.resolve(String(args.out || "shots/devicewalk"));
const SET = String(args.set || "omr-106-1");
mkdirSync(out, { recursive: true });

const IPHONE = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) "
  + "Version/18.0 Mobile/15E148 Safari/604.1";
const IPAD = "Mozilla/5.0 (iPad; CPU OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) "
  + "Version/18.0 Mobile/15E148 Safari/604.1";
const ANDROID = "Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) "
  + "Chrome/131.0.0.0 Mobile Safari/537.36";
// keyboard: the on-screen keyboard's height in points with its bar of suggestions, upright (and
// on its side): iOS 18's on an SE 260 (with the bar), a Pro Max 336, an iPad 11" 320 (408 on its
// side); Gboard on a 412-wide Android 300.
const DEVICES = {
  se: { name: "iPhone SE", width: 375, height: 667, ratio: 2, agent: IPHONE, keyboard: 260, side: 200 },
  promax: { name: "iPhone 15 Pro Max", width: 430, height: 932, ratio: 3, agent: IPHONE, keyboard: 336, side: 210 },
  ipad: { name: "iPad portrait", width: 820, height: 1180, ratio: 2, agent: IPAD, keyboard: 320, side: 408 },
  ipadside: { name: "iPad landscape", width: 1180, height: 820, ratio: 2, agent: IPAD, keyboard: 408, side: 320 },
  android: { name: "Android phone", width: 412, height: 915, ratio: 2.625, agent: ANDROID, keyboard: 300, side: 210 },
};
const chosen = String(args.devices || Object.keys(DEVICES).join(",")).split(",");
for (const d of chosen) if (!DEVICES[d]) { console.error(`no device ${d}: ${Object.keys(DEVICES).join(", ")}`); process.exit(2); }

const t0 = Date.now();
const log = [];
const clunks = [];
const missed = [];
let current = null;
const note = (text) => {
  console.log(`      ${text}  [${Math.round((Date.now() - t0) / 1000)}s, load ${loadavg()[0].toFixed(0)}]`);
  if (current) current.notes.push(text);
};

// -- the page's frames and touches, timed before the engine starts (phonespeed's measure) -------
function instrument() {
  const P = { frames: [], touches: [] };
  window.deviceWalk = P;
  const DRAWS = new Set(["drawArrays", "drawElements", "drawArraysInstanced", "drawElementsInstanced",
    "drawRangeElements", "clear", "blitFramebuffer"]);
  let inside = false;
  let gl = 0;
  let draws = 0;
  const proto = WebGL2RenderingContext.prototype;
  for (const name of Object.getOwnPropertyNames(proto)) {
    const d = Object.getOwnPropertyDescriptor(proto, name);
    if (!d || typeof d.value !== "function" || name === "constructor") continue;
    const was = d.value;
    const drawing = DRAWS.has(name);
    proto[name] = function (...a) {
      if (!inside) return was.apply(this, a);
      if (drawing) draws += 1;
      const began = performance.now();
      try { return was.apply(this, a); } finally { gl += performance.now() - began; }
    };
  }
  const timed = (callback) => (time) => {
    if (inside) { callback(time); return; }
    inside = true;
    gl = 0;
    draws = 0;
    const began = performance.now();
    try { callback(time); } finally {
      inside = false;
      // [began, ms, ms in WebGL, draw calls]
      P.frames.push([began, performance.now() - began, gl, draws]);
      if (P.frames.length > 20000) P.frames.splice(0, 10000);
    }
  };
  const real = window.requestAnimationFrame.bind(window);
  let inner = real;
  Object.defineProperty(window, "requestAnimationFrame", {
    configurable: true,
    get() { const at = inner; return (callback) => at(timed(callback)); },
    set(f) { inner = f; },
  });
  for (const type of ["touchstart", "touchend"]) {
    window.addEventListener(type, () => {
      P.touches.push([type, performance.now()]);
      if (P.touches.length > 5000) P.touches.splice(0, 2500);
    }, { capture: true, passive: true });
  }
}
const pageNow = (page) => page.evaluate(() => performance.now()).catch(() => 0);
/// The answer to the last touch's lift since [from]: the frames from the lift to the first that
/// drew, their script time (each frame's time less its WebGL), and how many frames that took.
async function answerSince(page, from) {
  const data = await page.evaluate((t) => ({
    frames: (window.deviceWalk?.frames || []).filter((f) => f[0] >= t - 50),
    touches: (window.deviceWalk?.touches || []).filter((x) => x[1] >= t),
  }), from).catch(() => null);
  if (!data) return null;
  const lifts = data.touches.filter((x) => x[0] === "touchend");
  if (!lifts.length) return { why: "no lift reached the page" };
  const at = lifts[0][1];
  const after = data.frames.filter((f) => f[0] >= at);
  const drew = after.findIndex((f) => f[3] > 0);
  if (drew < 0) return { why: "no frame drew after the lift", frames: after.length };
  const upto = after.slice(0, drew + 1);
  const script = upto.reduce((sum, f) => sum + Math.max(0, f[1] - f[2]), 0);
  return { frames: drew + 1, script_ms: Math.round(script), handed_ms: Math.round(upto[drew][0] + upto[drew][1] - at),
    worst_frame_script_ms: Math.round(Math.max(...upto.map((f) => f[1] - f[2]))) };
}

// -- reading the app ---------------------------------------------------------------------------
const state = async (page) => (await page.evaluate(() => window.brickworksState || {}).catch(() => ({}))) || {};
const controls = async (page) => (await page.evaluate(() => window.brickworksControls || {}).catch(() => ({}))) || {};
const phoneTold = (page) => askApp(page, "Phone", { seconds: 6, tellings: 8 }).catch(() => null);
const where = async (page, name, seconds = 20) => {
  for (let n = 0; n < seconds * 4; n++) {
    const at = (await controls(page))[name];
    if (at) return { ...at, name };
    await page.waitForTimeout(250);
  }
  return null;
};
const until = async (page, test, seconds = 20) => {
  for (let n = 0; n < seconds * 4; n++) {
    const s = await state(page);
    if (test(s)) return s;
    await page.waitForTimeout(250);
  }
  return state(page);
};
const depth = (s) => (s.history || [0])[0] || 0;
const said = (s) => String(s.said || "").slice(0, 110);

/// On a site page: every link, button and field under 44 points either way, by where a finger
/// lands (elementFromPoint walked out from its middle). A link in a paragraph's words is left
/// out (WCAG's inline exception).
async function siteTargets(page) {
  return page.evaluate(() => {
    const found = [];
    const takes = "a[href], button, input, select, textarea, [role=button], [role=tab], summary, label[for]";
    const mine = (el, at) => at && (at === el || el.contains(at));
    for (const el of document.querySelectorAll(takes)) {
      const box = el.getBoundingClientRect();
      if (box.width < 1 || box.height < 1) continue;
      const style = getComputedStyle(el);
      if (style.visibility === "hidden" || style.display === "none" || Number(style.opacity) === 0) continue;
      if (box.bottom < 0 || box.top > innerHeight || box.right < 0 || box.left > innerWidth) continue;
      if (el.tagName === "A" && style.display === "inline" && el.parentElement
        && /^(P|LI|SPAN|SMALL|EM|STRONG)$/.test(el.parentElement.tagName)
        && (el.parentElement.textContent || "").trim().length > (el.textContent || "").trim().length + 12) continue;
      const cx = box.left + box.width / 2;
      const cy = box.top + box.height / 2;
      if (!mine(el, document.elementFromPoint(cx, cy))) continue;
      const reach = (dx, dy) => {
        let n = 0;
        for (; n < 40; n++) {
          const x = cx + dx * (n + 1);
          const y = cy + dy * (n + 1);
          if (x < 0 || y < 0 || x > innerWidth || y > innerHeight) break;
          if (!mine(el, document.elementFromPoint(x, y))) break;
        }
        return n;
      };
      const w = reach(-1, 0) + reach(1, 0) + 1;
      const h = reach(0, -1) + reach(0, 1) + 1;
      if (Math.min(w, h) < 44) {
        found.push({ name: el.id || el.getAttribute("aria-label") || (el.textContent || "").trim().slice(0, 40) || el.tagName,
          w, h });
      }
    }
    const wide = document.documentElement.scrollWidth > innerWidth + 1;
    return { small: found, wide };
  }).catch(() => ({ small: [], wide: false }));
}

// -- a step: its picture, and every clunk on the screen ----------------------------------------
async function shot(D, page, slug, extra = {}) {
  const n = String(D.n++).padStart(2, "0");
  const dir = path.join(out, D.key);
  mkdirSync(dir, { recursive: true });
  const file = path.join(dir, `${n}_${slug}.png`);
  // The viewport only: a fullPage picture of a touch context draws mouse-only controls.
  await page.screenshot({ path: file, timeout: 120000 }).catch(() => {});
  const rel = path.relative(out, file);
  const inApp = page.url().includes("/app");
  const s = inApp ? await state(page) : {};
  const entry = { device: D.key, n, slug, file: rel, url: page.url().replace(site, "").replace(/x-vercel[^&]*&?/g, ""),
    mode: s.mode, layer: s.controls, bricks: s.bricks, selected: s.selected, carrying: s.carrying,
    history: s.history, said: s.said, title: s.title, notes: [], ...extra };
  current = entry;
  log.push(entry);
  const met = (kind, what, more = {}) => {
    clunks.push({ device: D.key, kind, what, step: `${n}_${slug}`, file: rel, ...more });
    entry.clunks = (entry.clunks || 0) + 1;
  };
  if (inApp) {
    const told = await phoneTold(page);
    if (told) {
      // What an open sheet covers whole is not a target a person sees: the sheet's panel takes the
      // finger. The walk read the bar's seven buttons as "under" More's rows on every open More
      // (30 of the SE's 41 clunks on its first run). A target found with no sheet open (D.base)
      // lying wholly inside an open sheet is the sheet's cover. The sheets: the phone's own
      // (phone_panel_*, the whole sheet; phone_sheet_* is its head), and any other panel that
      // came over what was there, as the box of its own targets (Simple's More like this).
      const all = (told.targets || []).filter((t) => t.box);
      const named = await controls(page);
      const sheets = Object.entries(named).filter(([k, at]) => k.startsWith("phone_panel_") && at && at.w > 0)
        .map(([, at]) => [at.x - at.w / 2, at.y - at.h / 2, at.w, at.h]);
      const inside = (box, outer, slack = 1) => box[0] >= outer[0] - slack && box[1] >= outer[1] - slack
        && box[0] + box[2] <= outer[0] + outer[2] + slack && box[1] + box[3] <= outer[1] + outer[3] + slack;
      const panels = {};
      for (const t of all) {
        if (D.base.has(t.name) || t.off) continue;
        const panel = String(t.name).split(" ")[0];
        const b = panels[panel] || (panels[panel] = [t.box[0], t.box[1], t.box[0] + t.box[2], t.box[1] + t.box[3]]);
        b[0] = Math.min(b[0], t.box[0]); b[1] = Math.min(b[1], t.box[1]);
        b[2] = Math.max(b[2], t.box[0] + t.box[2]); b[3] = Math.max(b[3], t.box[1] + t.box[3]);
      }
      const over = Object.values(panels).map((b) => [b[0], b[1], b[2] - b[0], b[3] - b[1]]);
      const before = new Set(D.base);
      const covered = (t) => before.has(t.name) && [...sheets, ...over].some((sheet) => inside(t.box, sheet, 8));
      if (!sheets.length && !told.phone?.sheet) for (const t of all) if (!covered(t)) D.base.add(t.name);
      const seen = all.filter((t) => !covered(t));
      for (const t of seen) {
        const label = `${t.name}${t.text ? ` "${t.text}"` : ""}${t.in ? ` in ${t.in}` : ""}`;
        if (t.off) met("off", `${label} off the screen`, { box: t.box });
        else if (Math.min(t.box[2], t.box[3]) < 44) met("small", `${label} ${t.box[2]}x${t.box[3]}`, { box: t.box });
      }
      // Under another: two targets of one layer whose boxes overlap by a quarter of the smaller.
      // Not a target wholly inside another, a chip's close on its chip: the finger on it takes it,
      // and the rest of the chip is the chip's (its size is "small"'s to judge). Within a point:
      // the Parts search's photo button, its child anchored to its right edge, read as "under"
      // the search 14 times on an iPad by a fraction of a point.
      // What of each its scrolls show (the audit's "seen", where they cut it): a list's last row
      // half under its own edge is not under what lies past that edge.
      const on = seen.filter((t) => !t.off && t.box[2] > 1 && t.box[3] > 1)
        .map((t) => (t.seen && t.seen[2] > 1 && t.seen[3] > 1 ? { ...t, box: t.seen } : t))
        .filter((t) => !t.seen || (t.seen[2] > 1 && t.seen[3] > 1));
      for (let i = 0; i < on.length; i++) {
        for (let j = i + 1; j < on.length; j++) {
          const a = on[i]; const b = on[j];
          if ((a.in || "") !== (b.in || "")) continue;
          if (inside(a.box, b.box) || inside(b.box, a.box)) continue;
          const w = Math.min(a.box[0] + a.box[2], b.box[0] + b.box[2]) - Math.max(a.box[0], b.box[0]);
          const h = Math.min(a.box[1] + a.box[3], b.box[1] + b.box[3]) - Math.max(a.box[1], b.box[1]);
          if (w <= 0 || h <= 0) continue;
          const least = Math.min(a.box[2] * a.box[3], b.box[2] * b.box[3]);
          if (w * h >= least * 0.25) met("off", `${a.name} under ${b.name}${a.in ? ` in ${a.in}` : ""}`, { box: a.box });
        }
      }
      entry.dialogs = told.dialogs || [];
      entry.screen = told.screen;
    } else entry.notes.push("the app did not answer its audit");
    // A control that moves with no finger down.
    const before = await controls(page);
    await page.waitForTimeout(1000);
    const after = await controls(page);
    for (const [name, at] of Object.entries(after)) {
      const was = before[name];
      if (!was || !at || typeof at.x !== "number") continue;
      if (Math.abs(was.x - at.x) > 4 || Math.abs(was.y - at.y) > 4) {
        met("jump", `${name} moved ${Math.round(at.x - was.x)},${Math.round(at.y - was.y)} with no finger down`);
      }
    }
  } else {
    const site2 = await siteTargets(page);
    for (const t of site2.small) met("small", `${t.name} ${t.w}x${t.h} (site)`);
    if (site2.wide) met("off", "the page is wider than the screen (site)");
  }
  if (extra.answer && extra.answer.script_ms > 100) {
    met("slow", `${slug}: ${extra.answer.script_ms} ms of script before its answer drew (${extra.answer.frames} frames)`);
  }
  console.log(`  ${D.key} ${n} ${slug}: mode ${s.mode || "-"} ${s.controls || ""} parts ${s.bricks ?? "-"} sel ${s.selected ?? "-"}`
    + ` undo ${JSON.stringify(s.history || [])} "${said(s)}"${entry.clunks ? `, ${entry.clunks} clunks` : ""}`
    + `${extra.answer ? `, answer ${JSON.stringify(extra.answer)}` : ""}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  writeFileSync(path.join(out, "walk.json"), JSON.stringify(log, null, 1));
  return entry;
}
/// An act that asked for something that never came: a dead or wrong tap, with its picture.
async function dead(D, page, slug, what) {
  const e = await shot(D, page, `${slug}_dead`);
  clunks.push({ device: D.key, kind: "dead", what, step: `${e.n}_${e.slug}`, file: e.file });
  missed.push(`${D.key}: ${what}`);
  note(`DEAD: ${what}`);
}

// -- fingers -----------------------------------------------------------------------------------
async function cdpOf(D, page) {
  return page.cdp || (page.cdp = await D.context.newCDPSession(page));
}
const touchEv = async (D, page, type, points) => (await cdpOf(D, page)).send("Input.dispatchTouchEvent", { type,
  touchPoints: points.map((p, i) => ({ x: p.x, y: p.y, id: i + 1, radiusX: 4, radiusY: 4, force: 1 })) });
/// A tap at [at], timed: the page's clock before it, for its answer.
async function tap(D, page, at) {
  const from = await pageNow(page);
  await page.touchscreen.tap(at.x, at.y);
  return from;
}
async function drag(D, page, a, b, steps = 12) {
  const from = await pageNow(page);
  await touchEv(D, page, "touchStart", [a]);
  for (let n = 1; n <= steps; n++) {
    await touchEv(D, page, "touchMove", [{ x: a.x + (b.x - a.x) * n / steps, y: a.y + (b.y - a.y) * n / steps }]);
    await page.waitForTimeout(40);
  }
  await page.waitForTimeout(250);
  await touchEv(D, page, "touchEnd", []);
  return from;
}
async function holdStill(D, page, at, ms = 1100) {
  await touchEv(D, page, "touchStart", [at]);
  await page.waitForTimeout(ms);
  await touchEv(D, page, "touchEnd", []);
}
/// A named control tapped once it has come to rest; the page's clock before the tap, or null.
async function press(D, page, name, seconds = 20) {
  let from = null;
  const at = await clickStill(page, name, { find: (n) => where(page, n, seconds), optional: true,
    act: async (p) => { from = await tap(D, page, p); } });
  return at ? (from ?? 0) : null;
}
const settle = async (page, ms = 900) => {
  await page.waitForTimeout(ms);
  await framesDrawn(page, 2, 20000).catch(() => {});
};
/// The keyboard up over a field just tapped: its height told as the page's visual viewport
/// tells it, the field's box read back from the app, then the keyboard down again.
async function keyboardOver(D, page, field, slug) {
  const height = page.viewportSize().width > page.viewportSize().height ? D.dev.side : D.dev.keyboard;
  await page.evaluate((h) => { window.brickworksKeyboardNow = h; }, height).catch(() => {});
  await page.waitForTimeout(1200);
  const told = await phoneTold(page);
  const now = (await controls(page))[field];
  const box = told?.typing?.length ? told.typing
    : now ? [now.x - now.w / 2, now.y - now.h / 2, now.w, now.h] : null;
  const top = page.viewportSize().height - height;
  const e = await shot(D, page, `${slug}_keyboard`, { keyboard: height, field: box });
  if (box && box[1] + box[3] > top + 1) {
    clunks.push({ device: D.key, kind: "keyboard", what: `${field} at ${Math.round(box[1])}-${Math.round(box[1] + box[3])} under a ${height} pt keyboard (from ${top})`,
      step: `${e.n}_${e.slug}`, file: e.file });
    note(`KEYBOARD: ${field} under the keyboard`);
  }
  await page.evaluate(() => { window.brickworksKeyboardNow = 0; }).catch(() => {});
}

// -- the walk ----------------------------------------------------------------------------------
const accounts = [];
async function person(browser, key) {
  const dev = DEVICES[key];
  const email = `delivered+bw-devicewalk-${key}-${randomBytes(4).toString("hex")}@resend.dev`;
  accounts.push(email);
  const session = await mintSession(email, { age: true, welcome: true });
  const context = await browser.newContext({ viewport: { width: dev.width, height: dev.height },
    deviceScaleFactor: dev.ratio, isMobile: true, hasTouch: true, userAgent: dev.agent });
  await context.addInitScript(instrument);
  await context.addInitScript(([k, kept]) => {
    try { if (!localStorage.getItem(k)) localStorage.setItem(k, kept); } catch (e) { /* none */ }
    try { Object.defineProperty(Navigator.prototype, "webdriver", { get: () => false }); } catch (e) { /* none */ }
  }, [STORAGE_KEY, JSON.stringify(session.kept)]);
  return { key, dev, context, n: 0, email, errors: [], base: new Set() };
}

async function appUp(page, seconds = 400) {
  const began = Date.now();
  if (!(await where(page, "app_header", seconds))) return null;
  await until(page, (s) => (s.awaited || 0) === 0 && s.mode, 180);
  await page.waitForFunction(() => document.getElementById("boot")?.classList.contains("done"), null,
    { timeout: 180000 }).catch(() => note("the loading screen still up after 180 s"));
  await settle(page, 400);
  return Date.now() - began;
}
/// Whatever the studio puts over the model on a first visit, put away as a person does.
async function firstScreen(D, page) {
  for (const name of ["start_close", "first_build_skip"]) {
    if (await where(page, name, 3)) { await press(D, page, name, 3); await settle(page, 600); }
  }
}
/// A row of More, as a finger reaches it (walk.mjs's moreRow, shortened): More, its first rows,
/// else each menu opened in turn until the row is there, the row tapped.
async function moreRow(D, page, row) {
  // Another sheet open over the bar (Parts left open after its part was not taken): its Done
  // first, as a person puts it away to reach More.
  for (const [name] of Object.entries(await controls(page))) {
    if (/^phone_sheet_.*_done$/.test(name) && name !== "phone_sheet_more_done") {
      await press(D, page, name, 2);
      await settle(page, 500);
    }
  }
  if (!(await where(page, "phone_sheet_more", 1))) await press(D, page, "phone_more", 8);
  if (!(await where(page, "phone_sheet_more", 8))) return null;
  const quick = await where(page, `phone_quick_${row}`, 3);
  if (quick) return tap(D, page, quick);
  const sections = Object.entries(await controls(page)).filter(([k]) => k.startsWith("phone_section_"))
    .sort((a, b) => a[1].y - b[1].y).map(([k]) => k);
  for (const s of sections) {
    if ((await controls(page))[`phone_row_${row}`]) break;
    const at = await where(page, s, 4);
    if (!at) continue;
    await tap(D, page, at);
    await page.waitForTimeout(800);
    if (await where(page, `phone_row_${row}`, 2)) break;
    const again = await where(page, s, 2);
    if (again) { await tap(D, page, again); await page.waitForTimeout(500); }
  }
  const at = await where(page, `phone_row_${row}`, 4);
  if (!at) return null;
  return tap(D, page, at);
}
const middle = async (page) => {
  const laid = await askApp(page, "Layout", { seconds: 6, tellings: 8 }).catch(() => null);
  if (laid?.centre) return { x: laid.centre.x, y: laid.centre.y };
  if (laid?.view) return { x: laid.view[0] + laid.view[2] / 2, y: laid.view[1] + laid.view[3] / 2 };
  const v = page.viewportSize();
  return { x: v.width / 2, y: v.height * 0.45 };
};
const partOnScreen = async (page, part = "") => {
  const laid = await askApp(page, "Layout", { seconds: 6, tellings: 8 }).catch(() => null);
  const targets = laid?.targets || [];
  return (part ? targets.find((t) => t.part === part) : null) || targets[0] || null;
};

async function walkDevice(browser, key) {
  const D = await person(browser, key);
  const page = await D.context.newPage();
  page.on("pageerror", (e) => D.errors.push(String(e).slice(0, 200)));
  console.log(`\n== ${key}: ${D.dev.name} ${D.dev.width}x${D.dev.height} at ${D.dev.ratio}x`);
  try {
    // open: the studio on a set.
    await page.goto(withBypass(`${app}?new=1&library=${SET}`), { waitUntil: "domcontentloaded", timeout: 180000 });
    const up = await appUp(page);
    if (up === null) { await dead(D, page, "open", "the studio never came up"); return; }
    await until(page, (s) => (s.bricks || 0) > 5, 120);
    await firstScreen(D, page);
    await settle(page, 2500);
    await shot(D, page, "set_open", { up_ms: up });
    if (((await state(page)).bricks || 0) < 5) await dead(D, page, "set_open", `the set ${SET} did not open`);
    // A blank model: More › New, as a person starts one.
    let from = await moreRow(D, page, "new");
    let s = await until(page, (now) => (now.bricks || 0) === 0, 20);
    if (from === null || (s.bricks || 0) !== 0) {
      await dead(D, page, "new", `More › New did not start a blank model (${s.bricks} parts)`);
      await page.goto(withBypass(`${app}?new=1`), { waitUntil: "domcontentloaded", timeout: 180000 });
      await appUp(page);
      await firstScreen(D, page);
    }
    await firstScreen(D, page);
    await settle(page, 1500);
    await shot(D, page, "blank", { answer: from ? await answerSince(page, from) : null });

    // Simple.
    if ((await state(page)).controls !== "simple") {
      // The header's Simple | Full where the bar has room for it, else Simple's tile in More, as a
      // person on a narrow phone finds it (PhoneShell._share_top).
      from = await press(D, page, "controls_simple", 4);
      if (from === null) from = await moreRow(D, page, "simple_mode");
      s = await until(page, (now) => now.controls === "simple", 10);
      if (s.controls !== "simple") await dead(D, page, "simple", "Simple never came");
      await settle(page, 1200);
      await shot(D, page, "simple", { answer: from ? await answerSince(page, from) : null });
    }
    await simpleWalk(D, page);

    // Full.
    from = await press(D, page, "controls_full", 10);
    s = await until(page, (now) => now.controls && now.controls !== "simple", 10);
    await settle(page, 1500);
    await shot(D, page, "full", { answer: from ? await answerSince(page, from) : null });
    if (!s.controls || s.controls === "simple") await dead(D, page, "full", "Full never came");
    await fullWalk(D, page);

    // Turned on its side and back.
    const v = page.viewportSize();
    await page.setViewportSize({ width: v.height, height: v.width });
    await settle(page, 4000);
    await shot(D, page, "turned_side");
    await page.setViewportSize(v);
    await settle(page, 4000);
    await shot(D, page, "turned_back");

    // Save, with a name.
    from = await moreRow(D, page, "save");
    const named = await where(page, "save_name", 15);
    if (from === null || !named) {
      await dead(D, page, "save", "More › Save asked no name");
    } else {
      await shot(D, page, "save_asks", { answer: await answerSince(page, from) });
      await tap(D, page, named);
      await page.waitForTimeout(600);
      await keyboardOver(D, page, "save_name", "save_name");
      // A phone's keyboard has no Control: Control+A typed an "A" before the name ("AWalk se").
      // A person clears the field with its delete key.
      for (let n = 0; n < 40; n++) await page.keyboard.press("Backspace");
      await page.keyboard.type(`Walk ${key}`, { delay: 40 });
      await page.keyboard.press("Enter");
      // The model's name is the state's storage.title (there is no top-level title).
      const titled = (now) => String(now.storage?.title ?? now.title ?? "");
      s = await until(page, (now) => titled(now).includes(`Walk ${key}`), 20);
      await settle(page, 1200);
      await shot(D, page, "saved");
      if (!titled(s).includes(`Walk ${key}`)) await dead(D, page, "saved", `Save did not take the name (title "${titled(s)}")`);
    }

    // Share: not listed, Publish, the link.
    from = await moreRow(D, page, "share");
    const publish = await where(page, "share_publish", 20);
    let link = "";
    if (from === null || !publish) {
      await dead(D, page, "share", "More › Share showed no Publish");
    } else {
      await settle(page, 800);
      await shot(D, page, "share_panel", { answer: await answerSince(page, from) });
      const listed = await page.evaluate(() => window.brickworksShare?.panel?.listed).catch(() => false);
      if (listed && (await where(page, "share_list", 3))) await press(D, page, "share_list", 3);
      await press(D, page, "share_publish", 5);
      const copy = await where(page, "share_copy_link", 120);
      link = String(await page.evaluate(() => window.brickworksShare?.panel?.url || "").catch(() => ""));
      await shot(D, page, "shared");
      if (!copy || !link) await dead(D, page, "shared", "Publish gave no link in 120 s");
      if (await where(page, "share_done", 3)) await press(D, page, "share_done", 3);
    }

    // The model's page, then the gallery.
    if (link) {
      const id = (link.match(/\/m\/([A-Za-z0-9]+)/) || [])[1];
      await page.goto(withBypass(`${site}/m/${id}`), { waitUntil: "domcontentloaded", timeout: 120000 });
      await page.waitForTimeout(4000);
      const h1 = await page.locator("h1").first().textContent({ timeout: 10000 }).catch(() => "");
      await shot(D, page, "model_page", { heading: h1 });
      if (!h1) await dead(D, page, "model_page", "the model's page showed no title");
    }
    await page.goto(withBypass(`${site}/gallery`), { waitUntil: "domcontentloaded", timeout: 120000 });
    await page.waitForTimeout(4000);
    await shot(D, page, "gallery");
  } catch (e) {
    note(`the walk on ${key} stopped: ${String(e).slice(0, 300)}`);
    await dead(D, page, "stopped", `the walk stopped: ${String(e).slice(0, 120)}`).catch(() => {});
  } finally {
    if (D.errors.length) note(`page errors: ${D.errors.slice(0, 3).join(" / ")}`);
    await D.context.close().catch(() => {});
  }
}

/// Simple: three 2 x 4s from the tray, the tile let go, a wall tapped, Turn, Undo, a hold for
/// More like this and one of its family taken.
async function simpleWalk(D, page) {
  let from = await press(D, page, "simple_brick_3001", 10);
  let s = await until(page, (now) => now.carrying || now.held, 6);
  await settle(page, 600);
  await shot(D, page, "tray_taken", { answer: from !== null ? await answerSince(page, from) : null });
  if (from === null || !(s.carrying || s.held)) {
    await dead(D, page, "tray_taken", "a tap on the tray's 2 x 4 put nothing in hand");
    return;
  }
  const mid = await middle(page);
  const step = D.dev.width < 600 ? 55 : 80;
  let put = 0;
  for (const [dx, dy] of [[0, 0], [step, 0], [-step, 0]]) {
    const before = (await state(page)).bricks || 0;
    const spot = { x: mid.x + dx, y: mid.y + dy };
    from = await tap(D, page, spot);
    s = await until(page, (now) => (now.bricks || 0) > before, 5);
    let answer = await answerSince(page, from);
    let taps = 1;
    if ((s.bricks || 0) <= before) {
      // Simple's first tap may show where it would go; the second puts it there.
      from = await tap(D, page, spot);
      s = await until(page, (now) => (now.bricks || 0) > before, 8);
      answer = await answerSince(page, from);
      taps = 2;
    }
    await settle(page, 500);
    await shot(D, page, `placed_${put + 1}`, { answer, taps });
    if ((s.bricks || 0) > before) put += 1;
    else await dead(D, page, `placed_${put + 1}`, `two taps on the plate put no brick down: "${said(s)}"`);
  }
  // The tile let go: a second tap on it.
  from = await press(D, page, "simple_brick_3001", 5);
  s = await until(page, (now) => !now.carrying, 6);
  if (s.carrying) await dead(D, page, "tray_let_go", "a second tap on the tray's tile kept the part in hand");
  // A wall tapped: selected.
  const wall = await partOnScreen(page, "3001");
  if (!wall) { await dead(D, page, "select", "no wall on the screen to tap"); return; }
  from = await tap(D, page, wall);
  s = await until(page, (now) => now.selected > 0, 8);
  await settle(page, 500);
  await shot(D, page, "simple_selected", { answer: await answerSince(page, from) });
  if (!(s.selected > 0)) await dead(D, page, "simple_selected", "a tap on a wall selected nothing");
  // Turn.
  let was = depth(s);
  from = await press(D, page, "simple_turn", 6);
  s = await until(page, (now) => depth(now) > was, 8);
  await settle(page, 500);
  await shot(D, page, "simple_turned", { answer: from !== null ? await answerSince(page, from) : null });
  if (from === null || depth(s) <= was) await dead(D, page, "simple_turned", `Turn did not turn the wall: "${said(s)}"`);
  // Undo.
  was = depth(s);
  from = await press(D, page, "simple_undo", 6);
  s = await until(page, (now) => depth(now) < was, 8);
  await settle(page, 500);
  await shot(D, page, "simple_undone", { answer: from !== null ? await answerSince(page, from) : null });
  if (from === null || depth(s) >= was) await dead(D, page, "simple_undone", "Undo undid nothing");
  // Swap: a hold on a wall brings More like this; one of its family taken.
  const wall2 = await partOnScreen(page, "3001");
  if (!wall2) return;
  await holdStill(D, page, wall2, 1100);
  const cells = async () => Object.entries(await controls(page)).filter(([k]) => k.startsWith("simple_more_part_"))
    .sort((a, b) => a[1].y - b[1].y || a[1].x - b[1].x);
  let found = [];
  for (let n = 0; n < 24 && !found.length; n++) { found = await cells(); if (!found.length) await page.waitForTimeout(250); }
  await settle(page, 600);
  await shot(D, page, "swap_sheet");
  if (!found.length) { await dead(D, page, "swap_sheet", "a hold on a wall brought no More like this"); return; }
  const other = found.find(([k]) => k.slice(17) !== "3001");
  if (!other) return;
  const before = await state(page);
  const count = (st, part) => (st.parts || []).filter((p) => String(p) === part).length;
  from = await tap(D, page, other[1]);
  s = await until(page, (now) => count(now, other[0].slice(17)) > count(before, other[0].slice(17)), 10);
  await settle(page, 600);
  await shot(D, page, "swapped", { answer: await answerSince(page, from) });
  if (count(s, other[0].slice(17)) <= count(before, other[0].slice(17))) {
    await dead(D, page, "swapped", `${other[0].slice(17)} tapped in More like this swapped nothing`);
  }
  const close = await where(page, "simple_more_close", 2);
  if (close) { await tap(D, page, close); await settle(page, 600); }
}

/// Full: a part tapped, carried 50 points and let go, Turn, the parts list searched and its
/// first part put down.
async function fullWalk(D, page) {
  if (await where(page, "phone_select", 2)) { await press(D, page, "phone_select", 3); await settle(page, 400); }
  const part = await partOnScreen(page);
  if (!part) { await dead(D, page, "full_select", "no part on the screen in Full"); return; }
  let from = await tap(D, page, part);
  let s = await until(page, (now) => now.selected > 0, 8);
  await settle(page, 500);
  await shot(D, page, "full_selected", { answer: await answerSince(page, from) });
  if (!(s.selected > 0)) await dead(D, page, "full_selected", "a tap on a part selected nothing in Full");
  // Moved: carried 50 points down and let go.
  let was = depth(s);
  const at = (await partOnScreen(page)) || part;
  from = await drag(D, page, { x: at.x, y: at.y }, { x: at.x, y: at.y + 50 });
  s = await until(page, (now) => depth(now) > was, 10);
  await settle(page, 800);
  await shot(D, page, "full_moved", { answer: await answerSince(page, from) });
  if (depth(s) <= was) await dead(D, page, "full_moved", `a part carried 50 points did not move: "${said(s)}"`);
  // Turn.
  if (!(s.selected > 0)) {
    const again = await partOnScreen(page);
    if (again) { await tap(D, page, again); await until(page, (now) => now.selected > 0, 6); }
  }
  was = depth(await state(page));
  from = await press(D, page, "phone_turn", 6);
  s = await until(page, (now) => depth(now) > was, 8);
  await settle(page, 500);
  await shot(D, page, "full_turned", { answer: from !== null ? await answerSince(page, from) : null });
  if (from === null || depth(s) <= was) await dead(D, page, "full_turned", `Turn did not turn the part: "${said(s)}"`);
  // The parts list searched.
  if (!(await where(page, "part search", 2))) {
    from = await press(D, page, "phone_parts", 6);
    await settle(page, 800);
    await shot(D, page, "parts_open", { answer: from !== null ? await answerSince(page, from) : null });
  }
  const box = await where(page, "part search", 15);
  if (!box) { await dead(D, page, "parts_search", "the parts list showed no search"); return; }
  await tap(D, page, box);
  await page.waitForTimeout(600);
  await keyboardOver(D, page, "part search", "parts_search");
  await page.keyboard.press("Control+A");
  await page.keyboard.type("2x4", { delay: 60 });
  let found = [];
  for (let n = 0, same = 0; n < 30 && same < 2; n++) {
    await page.waitForTimeout(1000);
    const now = (await state(page)).found || [];
    same = now.length && JSON.stringify(now) === JSON.stringify(found) ? same + 1 : 0;
    found = now;
  }
  await shot(D, page, "parts_found", { found: found.slice(0, 6) });
  if (!found.length) { await dead(D, page, "parts_found", "\"2x4\" found nothing"); return; }
  from = await press(D, page, "first part", 8);
  s = await until(page, (now) => now.mode === "place" && now.held, 10);
  await settle(page, 800);
  await shot(D, page, "part_taken", { answer: from !== null ? await answerSince(page, from) : null });
  if (from === null || s.mode !== "place") { await dead(D, page, "part_taken", "the first part found was not taken"); return; }
  const mid = await middle(page);
  const before = s.bricks || 0;
  let put = false;
  for (const [dx, dy] of [[0, 40], [40, 40], [-40, 40]]) {
    from = await tap(D, page, { x: mid.x + dx, y: mid.y + dy });
    s = await until(page, (now) => (now.bricks || 0) > before, 6);
    if ((s.bricks || 0) > before) { put = true; break; }
  }
  await settle(page, 600);
  await shot(D, page, "part_put", { answer: await answerSince(page, from) });
  if (!put) await dead(D, page, "part_put", `a tap on the model put the part found down nowhere: "${said(s)}"`);
  if (await where(page, "phone_select", 2)) await press(D, page, "phone_select", 3);
}

// -- the run -----------------------------------------------------------------------------------
const browser = await launch({ signedOut: true });
let code = 0;
try {
  for (const key of chosen) await walkDevice(browser, key);
} finally {
  await browser.close().catch(() => {});
  for (const email of accounts) await deleteAccount(email).catch((e) => console.log(`  (could not delete ${email}: ${e})`));
}
// The table: clunks by device and kind, and the ranking by how often each is met.
const kinds = ["dead", "small", "off", "keyboard", "jump", "slow"];
const table = {};
for (const key of chosen) table[key] = Object.fromEntries(kinds.map((k) => [k, 0]));
for (const c of clunks) table[c.device][c.kind] += 1;
const ranked = {};
for (const c of clunks) {
  const what = c.what.replace(/-?\d+(,-?\d+)? with no finger/, "with no finger").replace(/\d+ ms of script.*$/, "slow");
  const k = `${c.kind}: ${what}`;
  (ranked[k] = ranked[k] || { kind: c.kind, what, met: 0, devices: new Set(), first: c.file }).met += 1;
  ranked[k].devices.add(c.device);
}
const rank = Object.values(ranked).sort((a, b) => b.met - a.met).map((r) => ({ ...r, devices: [...r.devices] }));
writeFileSync(path.join(out, "clunks.json"), JSON.stringify({ url: app.replace(/x-vercel[^&]*/g, ""), table, rank, clunks, missed }, null, 1));
console.log("\nclunks by device (dead small off keyboard jump slow = total):");
for (const key of chosen) {
  const row = table[key];
  console.log(`  ${key.padEnd(9)} ${kinds.map((k) => String(row[k]).padStart(4)).join(" ")} = ${kinds.reduce((n, k) => n + row[k], 0)}`);
}
console.log("\nmost met:");
for (const r of rank.slice(0, 20)) console.log(`  ${String(r.met).padStart(3)}x  ${r.kind}: ${r.what} (${r.devices.join(",")}) ${r.first}`);
if (missed.length) {
  console.log(`\n${missed.length} acts never came:\n  ${missed.join("\n  ")}`);
  if (args.bar) code = 1;
}
console.log(`devicewalk: ${clunks.length} clunks, ${missed.length} dead acts, pictures in ${out}`);
process.exit(code);
