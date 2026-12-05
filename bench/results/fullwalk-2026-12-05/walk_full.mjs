// walk_full.mjs (fullwalk, 2026-12-05): a newcomer who knows LEGO but not this app walks Full mode
// at 1280 x 800 (mouse and keys) and 1180 x 820 (a tablet on its side, by finger), through four
// tasks, with a picture at every step:
//   house  a small house from an empty plate: parts found, laid, a new step, a roof, a wall
//          painted, turned
//   set    a real set opened from the in-app library, one part's colour changed, one brick swapped
//   book   its building instructions made and exported
//   share  it shared
// Built on appwalk3's walk.mjs (11-30), whose acts it keeps.
//
//   set -a; . ./.env; set +a
//   node walk_full.mjs --url=http://127.0.0.1:PORT/app --out=DIR [--sizes=1280,1180] [--tasks=house,set,book,share]
//
// Served by tools/web/relay_server.mjs --static=<export>. Each size has its own throwaway account
// (password grant, deleted at the end). Writes DIR/<size>/<task>_<nn>_<step>.png, DIR/walk.json
// (every step's state, the named controls out of sight, the controls under 44 on touch, notes)
// and DIR/tasks.json (per task: seconds, presses, missteps).
import { askApp, clickStill, framesDrawn, launch, typeInMenu } from "../../../tools/web/browser.mjs";
import { deleteAccount, mintSession, STORAGE_KEY } from "../../../tools/web/session.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
import { inflateSync } from "node:zlib";
import path from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...v] = a.replace(/^--/, "").split("=");
  return [k, v.join("=") || "1"];
}));
const app = String(args.url);
const site = new URL(app).origin;
const out = path.resolve(String(args.out));
const sizes = String(args.sizes || "1280,1180").split(",").map(Number);
const tasks = String(args.tasks || "house,set,book,share").split(",");
const SET = String(args.set || "346");
mkdirSync(out, { recursive: true });

const log = [];
const taskLog = [];
const accounts = [];
let current = null;
let task = null;
const note = (text) => {
  console.log(`      ${text}`);
  if (current) current.notes.push(text);
};
/// A misstep: a press that did nothing a person expected, a word they would not know, a control
/// out of sight, a wait with no answer. Counted against the task, with the picture it is in.
const misstep = (kind, text) => {
  const line = `MISSTEP ${kind}: ${text}`;
  note(line);
  if (task) task.missteps.push({ kind, text, picture: current?.file || "" });
};

const CONTEXTS = {
  1280: { viewport: { width: 1280, height: 800 }, deviceScaleFactor: 1 },
  1180: { viewport: { width: 1180, height: 820 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true },
};

async function person(browser, size) {
  const touch = Boolean(CONTEXTS[size].hasTouch);
  const email = `delivered+bw-fullwalk-${size}-${randomBytes(4).toString("hex")}@resend.dev`;
  accounts.push(email);
  const session = await mintSession(email, { age: true, welcome: true });
  const context = await browser.newContext({ ...CONTEXTS[size], acceptDownloads: true });
  await context.addInitScript(([k, kept]) => {
    try { if (!localStorage.getItem(k)) localStorage.setItem(k, kept); } catch (e) { /* none */ }
    try { Object.defineProperty(Navigator.prototype, "webdriver", { get: () => false }); } catch (e) { /* none */ }
  }, [STORAGE_KEY, JSON.stringify(session.kept)]);
  const W = { size, touch, context, n: 0, errors: [], email, acts: 0, page: null };
  W.open = async () => {
    const page = await context.newPage();
    page.choosers = [];
    page.on("filechooser", (c) => page.choosers.push(c));
    page.on("pageerror", (e) => W.errors.push(String(e).slice(0, 200)));
    page.on("console", (m) => {
      if (/SCRIPT ERROR|USER ERROR/.test(m.text())) W.errors.push(m.text().slice(0, 300));
    });
    return page;
  };
  return W;
}

// -- what a step records -----------------------------------------------------------------------

const state = async (page) => (await page.evaluate(() => window.brickworksState || {}).catch(() => ({}))) || {};
const controls = async (page) => (await page.evaluate(() => window.brickworksControls || {}).catch(() => ({}))) || {};
const phoneTold = async (page) => askApp(page, "Phone", { seconds: 6, tellings: 8 }).catch(() => null);

async function shot(W, page, slug) {
  const n = String(W.n++).padStart(2, "0");
  const dir = path.join(out, String(W.size));
  mkdirSync(dir, { recursive: true });
  const file = path.join(dir, `${task?.name || "x"}_${n}_${slug}.png`);
  await page.screenshot({ path: file, timeout: 120000 }).catch(() => {});
  const s = await state(page);
  const named = await controls(page);
  const vp = CONTEXTS[W.size].viewport;
  const offscreen = Object.entries(named).filter(([, at]) => at && (at.x < 0 || at.y < 0 || at.x > vp.width || at.y > vp.height))
    .map(([k]) => k);
  let small = [];
  let dialogs = [];
  if (W.touch) {
    const told = await phoneTold(page);
    if (told) {
      small = (told.targets || []).filter((t) => !t.off && t.box && Math.min(t.box[2], t.box[3]) < 44)
        .map((t) => ({ name: t.name, text: t.text || "", w: t.box[2], h: t.box[3], in: t.in || "" }));
      dialogs = told.dialogs || [];
    }
  }
  const entry = {
    task: task?.name, size: W.size, n, slug, file: path.relative(out, file), url: page.url().replace(site, ""),
    mode: s.mode, layer: s.controls, bricks: s.bricks, selected: s.selected, carrying: s.carrying,
    history: s.history, said: s.said, title: s.title, held: s.held, editing: s.editing, timeline: s.timeline,
    controls: Object.keys(named).sort(), offscreen, small, dialogs, notes: [], errors: W.errors.splice(0),
  };
  current = entry;
  log.push(entry);
  console.log(`  ${W.size} ${entry.task} ${n} ${slug}: mode ${s.mode} ${s.controls || ""} parts ${s.bricks} sel ${s.selected}`
    + ` carry ${s.carrying} undo ${JSON.stringify(s.history)} "${String(s.said || "").slice(0, 110)}"`
    + `${small.length ? `, ${small.length} under 44: ${small.slice(0, 4).map((t) => `${t.name} ${t.w}x${t.h}`).join("; ")}` : ""}`
    + `${dialogs.length ? `, dialogs ${JSON.stringify(dialogs)}` : ""}`
    + `${entry.errors.length ? `, ERRORS ${entry.errors.join(" / ").slice(0, 200)}` : ""}`);
  writeFileSync(path.join(out, "walk.json"), JSON.stringify(log, null, 1));
  return entry;
}

function begin(W, name) {
  task = { name, size: W.size, began: Date.now(), acts0: W.acts, missteps: [], said: [] };
  return task;
}
async function end(W, page) {
  const s = await state(page);
  const done = { task: task.name, size: W.size, seconds: Math.round((Date.now() - task.began) / 1000),
    presses: W.acts - task.acts0, missteps: task.missteps, said: [...new Set(task.said)] };
  taskLog.push(done);
  console.log(`  == ${W.size} ${task.name}: ${done.seconds} s, ${done.presses} presses, ${done.missteps.length} missteps`
    + ` (${done.missteps.map((m) => m.kind).join(", ")}), ${s.bricks} parts`);
  writeFileSync(path.join(out, "tasks.json"), JSON.stringify(taskLog, null, 1));
}

// -- acts ---------------------------------------------------------------------------------------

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
/// What a person sees change after a press: the mode, the selection, what is in hand, the undo,
/// what the status line says, the title, a sub-model entered, the named controls shown.
const sign = (s, named) => JSON.stringify([s.mode, s.selected, s.carrying, s.held, s.history, s.said, s.title,
  s.editing, s.controls, s.bricks, JSON.stringify(s.timeline || null), Object.keys(named).sort().join(",")]);
const tapAt = async (page, at) => { await page.touchscreen.tap(at.x, at.y); await page.waitForTimeout(600); };
const clickAt = async (page, at) => { await page.mouse.click(at.x, at.y); await page.waitForTimeout(400); };
const hit = (W, page, at) => (W.touch ? tapAt(page, at) : clickAt(page, at));
/// A named control pressed once it has come to rest: a tap on touch, a click otherwise. A press
/// that leaves everything a person sees as it was (after [settle] ms) is a misstep.
async function press(W, page, name, { seconds = 20, expect = true, settle = 2500, why = "" } = {}) {
  const before = sign(await state(page), await controls(page));
  const at = await clickStill(page, name, { find: (n) => where(page, n, seconds), optional: true,
    act: (p) => hit(W, page, p) });
  if (!at) return false;
  W.acts += 1;
  if (expect) {
    const began = Date.now();
    let changed = false;
    while (Date.now() - began < settle) {
      if (sign(await state(page), await controls(page)) !== before) { changed = true; break; }
      await page.waitForTimeout(100);
    }
    const ms = Date.now() - began;
    if (!changed) misstep("did-nothing", `${name}${why ? ` (${why})` : ""} pressed: nothing a person sees changed in ${settle} ms`);
    else if (ms > 1500) note(`${name}: the first change came ${ms} ms after the press`);
  }
  return true;
}
async function key(W, page, keys) {
  await page.keyboard.press(keys);
  W.acts += 1;
  await page.waitForTimeout(500);
}
async function typed(page, text) {
  await page.keyboard.type(text, { delay: 50 });
  await page.waitForTimeout(500);
}
async function cdpOf(W, page) {
  return page.cdp || (page.cdp = await W.context.newCDPSession(page));
}
async function holdStill(W, page, at, ms = 1100) {
  if (W.touch) {
    const cdp = await cdpOf(W, page);
    await cdp.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x: at.x, y: at.y, id: 1, radiusX: 4, radiusY: 4, force: 1 }] });
    await page.waitForTimeout(ms);
    await cdp.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
  } else {
    await page.mouse.move(at.x, at.y);
    await page.mouse.down();
    await page.waitForTimeout(ms);
    await page.mouse.up();
  }
  W.acts += 1;
  await page.waitForTimeout(900);
}
async function appUp(page, seconds = 300) {
  const began = Date.now();
  const header = await where(page, "app_header", seconds);
  if (!header) return null;
  await until(page, (s) => (s.awaited || 0) === 0 && s.mode, 120);
  await page.waitForFunction(() => document.getElementById("boot")?.classList.contains("done"), null,
    { timeout: 120000 }).catch(() => note("the loading screen still up after 120 s"));
  await page.waitForTimeout(400);
  await framesDrawn(page, 3).catch(() => {});
  return Date.now() - began;
}
/// A row of More on touch, as a finger reaches it (appwalk3's): More, its first rows, then each
/// menu in turn until the row is there, dragged into sight, tapped. Taps counted.
async function moreRow(W, page, row) {
  let taps = 0;
  if (!(await where(page, "phone_sheet_more", 1))) {
    if (!(await press(W, page, "phone_more", { expect: false }))) { misstep("out-of-sight", "no More on the screen"); return false; }
    taps += 1;
  }
  const head = await where(page, "phone_sheet_more", 8);
  const panel = await where(page, "phone_panel_more", 8);
  const quick = await where(page, `phone_quick_${row}`, 3);
  if (quick) {
    await tapAt(page, quick);
    W.acts += 1;
    note(`${row}: More's first rows, ${taps + 1} taps`);
    return true;
  }
  const sections = Object.entries(await controls(page)).filter(([k]) => k.startsWith("phone_section_"))
    .sort((a, b) => a[1].y - b[1].y).map(([k]) => k);
  let menu = "";
  let looked = 0;
  for (const s of sections) {
    if ((await controls(page))[`phone_row_${row}`]) break;
    const at = await where(page, s, 5);
    if (!at) continue;
    await tapAt(page, at);
    looked += 1;
    await page.waitForTimeout(800);
    if (await where(page, `phone_row_${row}`, 2)) { menu = s.slice("phone_section_".length); taps += 1; break; }
    const again = await where(page, s, 3);
    if (again) { await tapAt(page, again); await page.waitForTimeout(600); }
  }
  if (looked > 1) misstep("hunt", `"${row}" found under More's ${menu || "?"} after opening ${looked} of its menus`);
  for (let n = 0; n < 14; n++) {
    const at = await where(page, `phone_row_${row}`, 4);
    if (!at) break;
    const top = head ? head.y + head.h / 2 + 6 : 0;
    const bottom = panel ? panel.y + panel.h / 2 - 6 : 10000;
    if (at.y - at.h / 2 >= top && at.y + at.h / 2 <= bottom) {
      await tapAt(page, at);
      W.acts += taps + 1;
      note(`${row}: More, ${menu || "its menu"}, ${n ? `${n} drags, ` : ""}the row: ${taps + 1 + n} taps`);
      return true;
    }
    const span = (bottom - top) * 0.6;
    const by = at.y < top ? Math.min(top - at.y + 40, span) : -Math.min(at.y - bottom + 40, span);
    const from = by > 0 ? top + 12 : bottom - 12;
    await drag(W, page, { x: panel.x, y: from }, { x: panel.x, y: from + by }, 12);
  }
  misstep("out-of-sight", `More has no "${row}" a finger reaches`);
  return false;
}
async function drag(W, page, a, b, steps = 15, hold = 300) {
  if (W.touch) {
    const cdp = await cdpOf(W, page);
    const touchEv = (type, points) => cdp.send("Input.dispatchTouchEvent", { type,
      touchPoints: points.map((p, i) => ({ x: p.x, y: p.y, id: i + 1, radiusX: 4, radiusY: 4, force: 1 })) });
    await touchEv("touchStart", [a]);
    for (let n = 1; n <= steps; n++) {
      await touchEv("touchMove", [{ x: a.x + (b.x - a.x) * n / steps, y: a.y + (b.y - a.y) * n / steps }]);
      await page.waitForTimeout(40);
    }
    await page.waitForTimeout(hold);
    await touchEv("touchEnd", []);
  } else {
    await page.mouse.move(a.x, a.y);
    await page.mouse.down();
    for (let n = 1; n <= steps; n++) {
      await page.mouse.move(a.x + (b.x - a.x) * n / steps, a.y + (b.y - a.y) * n / steps);
      await page.waitForTimeout(40);
    }
    await page.waitForTimeout(hold);
    await page.mouse.up();
  }
  W.acts += 1;
  await page.waitForTimeout(800);
}
async function moreAway(W, page) {
  if (W.touch && (await where(page, "phone_sheet_more", 1))) {
    const done = await where(page, "phone_sheet_more_done", 2);
    if (done) { await tapAt(page, done); W.acts += 1; await page.waitForTimeout(800); }
    return true;
  }
  return false;
}
async function layout(page) {
  return askApp(page, "Layout", { seconds: 6, tellings: 8 }).catch(() => null);
}
async function middle(W, page) {
  const laid = await layout(page);
  if (laid?.view) return { x: laid.view[0] + laid.view[2] / 2, y: laid.view[1] + laid.view[3] / 2 };
  const view = (await controls(page)).view;
  return view ? { x: view.x, y: view.y } : { x: W.size / 2, y: 400 };
}
async function partOnScreen(page, part = "", nth = 0) {
  const targets = (await layout(page))?.targets || [];
  const of = part ? targets.filter((t) => [].concat(part).includes(t.part)) : targets;
  return of[nth] || of[0] || (part ? null : targets[0]) || null;
}
/// Parts searched for in the bin and the first tile taken into hand, as a person does: the
/// Parts panel opened first on touch, the search box pressed, the words typed.
async function take(W, page, words) {
  if (W.touch && !(await where(page, "part search", 2))) await press(W, page, "phone_parts", { why: "the parts panel" });
  const box = await where(page, "part search", 20);
  if (!box) { misstep("out-of-sight", "no part search"); return ""; }
  await hit(W, page, box);
  W.acts += 1;
  await page.keyboard.press("Control+A");
  await typed(page, words);
  let found = [];
  for (let n = 0, same = 0; n < 30 && same < 2; n++) {
    await page.waitForTimeout(1000);
    const now = (await state(page)).found || [];
    same = now.length && JSON.stringify(now) === JSON.stringify(found) ? same + 1 : 0;
    found = now;
  }
  note(`"${words}" found ${found.length}: ${found.slice(0, 6).join(", ")}`);
  await shot(W, page, `found_${words.replace(/\W+/g, "_")}`);
  if (!(await press(W, page, "first part"))) return "";
  const s = await until(page, (now) => now.mode === "place" && now.held, 20);
  return s.mode === "place" ? String(s.held) : "";
}
/// The part in hand put down at [at] or a step aside: true when the count went up.
async function putDown(W, page, at) {
  const before = (await state(page)).bricks || 0;
  let tries = 0;
  for (const [dx, dy] of [[0, 0], [16, 0], [0, 16], [-16, 0], [0, -16]]) {
    await hit(W, page, { x: at.x + dx, y: at.y + dy });
    W.acts += 1;
    tries += 1;
    let s = await until(page, (now) => (now.bricks || 0) > before, 4);
    if ((s.bricks || 0) <= before && W.touch) {
      // A tablet's first tap may show where it goes; a second puts it down.
      await hit(W, page, { x: at.x + dx, y: at.y + dy });
      W.acts += 1;
      s = await until(page, (now) => (now.bricks || 0) > before, 5);
    }
    if ((s.bricks || 0) > before) {
      if (tries > 1) misstep("did-nothing", `a press to put the part down put nothing down ${tries - 1} time(s): "${String(s.said || "").slice(0, 120)}"`);
      return true;
    }
  }
  const s = await state(page);
  misstep("did-nothing", `5 presses on the plate put nothing down: "${String(s.said || "").slice(0, 140)}"`);
  return false;
}

// -- a tiny PNG reader, to find a colour's swatch on the palette by its colour ------------------

function readPng(buf) {
  let at = 8;
  let width = 0;
  let height = 0;
  let channels = 4;
  const idat = [];
  while (at < buf.length) {
    const len = buf.readUInt32BE(at);
    const type = buf.toString("ascii", at + 4, at + 8);
    const data = buf.subarray(at + 8, at + 8 + len);
    if (type === "IHDR") {
      width = data.readUInt32BE(0);
      height = data.readUInt32BE(4);
      channels = { 2: 3, 6: 4, 0: 1, 4: 2 }[data[9]] || 4;
    } else if (type === "IDAT") idat.push(data);
    at += 12 + len;
  }
  const raw = inflateSync(Buffer.concat(idat));
  const stride = width * channels;
  const px = Buffer.alloc(height * stride);
  for (let y = 0; y < height; y++) {
    const f = raw[y * (stride + 1)];
    for (let x = 0; x < stride; x++) {
      const v = raw[y * (stride + 1) + 1 + x];
      const a = x >= channels ? px[y * stride + x - channels] : 0;
      const b = y > 0 ? px[(y - 1) * stride + x] : 0;
      const c = x >= channels && y > 0 ? px[(y - 1) * stride + x - channels] : 0;
      let p = 0;
      if (f === 1) p = a; else if (f === 2) p = b; else if (f === 3) p = (a + b) >> 1;
      else if (f === 4) {
        const q = a + b - c;
        const pa = Math.abs(q - a);
        const pb = Math.abs(q - b);
        const pc = Math.abs(q - c);
        p = pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
      }
      px[y * stride + x] = (v + p) & 255;
    }
  }
  return { width, height, channels, px };
}
/// The middle of the largest patch on the palette within [tol] of [rgb], in CSS pixels.
async function swatchAt(page, palette, rgb, tol = 30) {
  if (!palette?.w) return null;
  const clip = { x: Math.max(0, palette.x - palette.w / 2), y: Math.max(0, palette.y - palette.h / 2), width: palette.w, height: palette.h };
  const buf = await page.screenshot({ clip }).catch(() => null);
  if (!buf) return null;
  const img = readPng(buf);
  const scale = img.width / clip.width;
  let n = 0;
  let sx = 0;
  let sy = 0;
  // The first patch found reading down the rows: its pixels' middle.
  let first = null;
  for (let y = 0; y < img.height; y += 2) {
    for (let x = 0; x < img.width; x += 2) {
      const i = (y * img.width + x) * img.channels;
      const d = Math.abs(img.px[i] - rgb[0]) + Math.abs(img.px[i + 1] - rgb[1]) + Math.abs(img.px[i + 2] - rgb[2]);
      if (d < tol) {
        if (!first) first = { x, y };
        if (Math.abs(x - first.x) < 14 * scale && Math.abs(y - first.y) < 14 * scale) { n++; sx += x; sy += y; }
      }
    }
  }
  if (n < 6) return null;
  return { x: clip.x + sx / n / scale, y: clip.y + sy / n / scale };
}
const COLOURS = { 1: { name: "Blue", rgb: [0, 85, 191] }, 4: { name: "Red", rgb: [201, 26, 9] }, 14: { name: "Yellow", rgb: [242, 205, 55] } };
/// The selection painted [code]: on touch the colour sheet's swatch; with a mouse its swatch on
/// the palette, found by its colour, else its name typed in the palette's find box.
async function recolour(W, page, code) {
  const { name, rgb } = COLOURS[code];
  const was = await state(page);
  if (W.touch) {
    await press(W, page, "phone_colour", { why: "the colour sheet" });
    await page.waitForTimeout(1200);
    await shot(W, page, "colour_sheet");
    const swatch = await where(page, `phone_swatch_${code}`, 10);
    if (swatch) { await tapAt(page, swatch); W.acts += 1; } else misstep("out-of-sight", `no ${name} swatch on the colour sheet`);
    await page.waitForTimeout(1200);
    const done = await where(page, "phone_sheet_colour_done", 2);
    if (done) { await tapAt(page, done); W.acts += 1; }
  } else {
    const palette = await where(page, "palette", 5);
    const at = await swatchAt(page, palette, rgb);
    if (at) {
      await clickAt(page, at);
      W.acts += 1;
    } else {
      misstep("out-of-sight", `no ${name} swatch seen on the palette: its name typed in the find box`);
      const box = await where(page, "colour find", 10);
      if (!box) return;
      await clickAt(page, box);
      await page.keyboard.press("Control+A");
      await typed(page, name);
      await key(W, page, "Enter");
      W.acts += 1;
    }
  }
  const now = await until(page, (s) => JSON.stringify(s.history) !== JSON.stringify(was.history), 6);
  const painted = JSON.stringify(now.history) !== JSON.stringify(was.history);
  note(`painted ${name}: colours ${JSON.stringify(was.selected_colours)} to ${JSON.stringify(now.selected_colours)}, undo ${JSON.stringify(was.history)} to ${JSON.stringify(now.history)}, "${String(now.said || "").slice(0, 120)}"`);
  if (!painted) misstep("did-nothing", `${name} chosen with ${was.selected} selected: nothing painted (colour in hand ${now.colour})`);
  return painted;
}
function heard(s) {
  if (task && s?.said) task.said.push(String(s.said));
}
/// Every few hundred ms what the status line says, kept for the task's words.
async function listen(page, ms) {
  const end = Date.now() + ms;
  while (Date.now() < end) {
    heard(await state(page));
    await page.waitForTimeout(400);
  }
}
/// A Full menu's row, as a mouse reaches it: the menu opened, the row's first letters typed
/// (where the person reads down to it), Enter. [path] is the rows on the way, a submenu each.
async function menuRow(W, page, menu, rows) {
  if (!(await press(W, page, `menu_${menu.toLowerCase()}`, { expect: false }))) {
    misstep("out-of-sight", `no ${menu} menu`);
    return false;
  }
  await page.waitForTimeout(600);
  for (let n = 0; n < rows.length; n++) {
    await typeInMenu(page, rows[n]);
    await framesDrawn(page, 2).catch(() => {});
    await page.waitForTimeout(400);
    if (n < rows.length - 1) {
      await page.keyboard.press("ArrowRight");
      await framesDrawn(page, 2).catch(() => {});
      await page.waitForTimeout(500);
    }
    W.acts += 1;
  }
  await shot(W, page, `menu_${rows.join("_").replace(/\W+/g, "_")}`);
  await page.keyboard.press("Enter");
  await page.waitForTimeout(1500);
  return true;
}

// -- the four tasks -----------------------------------------------------------------------------

async function house(W, page) {
  begin(W, "house");
  await page.goto(app, { waitUntil: "domcontentloaded", timeout: 120000 });
  const up = await appUp(page);
  note(`the studio's first controls ${up === null ? "never" : `after ${Math.round(up / 1000)} s`}`);
  await shot(W, page, "studio_first");
  task.began = Date.now();
  W.acts = task.acts0 = 0;
  const named = await controls(page);
  note(`first screen offers: ${Object.keys(named).filter((k) => /^(start_|first_|controls_)/.test(k)).join(", ")}`);
  // An empty plate: the first screen's New if it has one, else close it and New.
  if (named.start_new) await press(W, page, "start_new", { why: "an empty model" });
  else {
    if (named.start_close) await press(W, page, "start_close");
    if (W.touch) await moreRow(W, page, "new"); else await press(W, page, "new");
  }
  await page.waitForTimeout(2000);
  for (const offer of ["new_discard", "first_build_skip", "first_close"]) {
    if ((await controls(page))[offer]) { note(`${offer} came up`); await press(W, page, offer); }
  }
  let s = await state(page);
  if (s.controls === "simple") {
    note("the empty model opened in Simple: Full by the header");
    await press(W, page, "controls_full");
    await page.waitForTimeout(2000);
    s = await state(page);
  }
  note(`empty model: ${s.controls}, ${s.bricks} parts, "${s.title}"`);
  await shot(W, page, "empty_model");
  // Walls: a 2 x 4 found by its name, put down four times round the plate's middle.
  const held = await take(W, page, "brick 2 x 4");
  note(`in hand: ${held || "nothing"}`);
  await shot(W, page, "part_in_hand");
  const mid = await middle(W, page);
  let put = 0;
  for (const [dx, dy] of [[0, 0], [60, 0], [-60, 0], [0, 40]]) {
    if (await putDown(W, page, { x: mid.x + dx, y: mid.y + dy })) put++;
  }
  note(`put down ${put} of 4`);
  await shot(W, page, "walls_put");
  if (W.touch) await press(W, page, "phone_select", { why: "back to Select" }); else await key(W, page, "Escape");
  await page.waitForTimeout(800);
  // A new step, for the roof: the steps shown, then New step.
  const before = await state(page);
  let steps = Object.keys(await controls(page)).filter((k) => /^steps_/.test(k));
  if (!steps.includes("steps_new")) {
    if (W.touch) await moreRow(W, page, "timeline");
    else if (!(await press(W, page, "tool_timeline", { seconds: 3 }))) misstep("out-of-sight", "no Steps on the toolbar");
    await page.waitForTimeout(1500);
    steps = Object.keys(await controls(page)).filter((k) => /^steps_/.test(k));
  }
  note(`step controls: ${steps.join(", ") || "none"}; timeline ${JSON.stringify(before.timeline || null)}`);
  await shot(W, page, "steps_shown");
  if (steps.includes("steps_new")) {
    await press(W, page, "steps_new", { why: "a new step for the roof" });
    await page.waitForTimeout(1200);
    const t = await state(page);
    note(`after New step: timeline ${JSON.stringify(t.timeline || null)}, "${String(t.said || "").slice(0, 120)}"`);
    heard(t);
    await shot(W, page, "new_step");
  } else misstep("out-of-sight", "no New step among the step controls");
  // A roof: "roof" in the parts search, the first part put on a wall.
  const roof = await take(W, page, "roof");
  note(`roof in hand: ${roof || "nothing"}`);
  const wall = await partOnScreen(page, "3001");
  if (roof && wall) {
    const ok = await putDown(W, page, { x: wall.x, y: wall.y - 6 });
    note(`roof: ${ok ? "put on a wall" : "not put down"}`);
  }
  await shot(W, page, "roof_put");
  if (W.touch) await press(W, page, "phone_select", { why: "back to Select" }); else await key(W, page, "Escape");
  await page.waitForTimeout(800);
  // A wall painted red, then turned.
  const one = await partOnScreen(page, "3001");
  if (!one) { misstep("did-nothing", "no wall on the screen to select"); return end(W, page); }
  await hit(W, page, one);
  W.acts += 1;
  s = await until(page, (st) => st.selected > 0, 8);
  heard(s);
  if (!s.selected) misstep("did-nothing", `a ${W.touch ? "tap" : "click"} on a wall selected nothing`);
  await shot(W, page, "wall_selected");
  await recolour(W, page, 4);
  await shot(W, page, "wall_painted");
  const was = await state(page);
  if (W.touch) await press(W, page, "phone_turn", { why: "turn the wall" }); else await key(W, page, "r");
  const t = await until(page, (st) => JSON.stringify(st.history) !== JSON.stringify(was.history), 6);
  heard(t);
  note(`turned: undo ${JSON.stringify(was.history)} to ${JSON.stringify(t.history)}, "${String(t.said || "").slice(0, 120)}", mode ${t.mode}, carrying ${t.carrying}`);
  if (JSON.stringify(t.history) === JSON.stringify(was.history)) misstep("did-nothing", `Turn on a selected wall changed nothing: "${String(t.said || "").slice(0, 140)}"`);
  await shot(W, page, "wall_turned");
  await listen(page, 1200);
  await end(W, page);
}

async function setTask(W, page) {
  begin(W, "set");
  // The library from Full: File › Library on a desktop, More's Library on touch.
  if (W.touch) await moreRow(W, page, "library");
  else await menuRow(W, page, "File", ["Library"]);
  const search = await where(page, "library_search", 15);
  await shot(W, page, "library");
  if (!search) { misstep("out-of-sight", "the library did not open"); return end(W, page); }
  await hit(W, page, search);
  W.acts += 1;
  await typed(page, SET);
  await page.keyboard.press("Enter");
  await page.waitForTimeout(3000);
  await shot(W, page, "library_found");
  const opened = W.context.waitForEvent("page", { timeout: 20000 }).catch(() => null);
  if (!(await press(W, page, "library_open_first", { expect: false }))) { misstep("out-of-sight", `no set found for "${SET}"`); return end(W, page); }
  let tab = await opened;
  if (tab) {
    note("the set opened in a new browser tab; the house stays in the first");
    page = tab;
    W.page = tab;
    tab.on("pageerror", (e) => W.errors.push(String(e).slice(0, 200)));
    await appUp(tab);
  }
  const s0 = await until(page, (s) => (s.bricks || 0) > 30, 180);
  await page.waitForTimeout(3000);
  for (const offer of ["start_close", "first_build_skip", "first_close"]) {
    if ((await controls(page))[offer]) { note(`${offer} came up over the set`); await press(W, page, offer); }
  }
  let s = await state(page);
  if (s.controls === "simple") {
    note("the set opened in Simple: Full by the header");
    await press(W, page, "controls_full");
    await page.waitForTimeout(2000);
    s = await state(page);
  }
  note(`set open: "${s.title}", ${s.bricks} parts, ${s.controls}, editing "${s.editing}"`);
  await shot(W, page, "set_open");
  // One part's colour: a brick clicked, painted blue.
  const bricks = ["3001", "3004", "3010", "3003", "3622", "3009", "3005", "3002"];
  let part = await partOnScreen(page, bricks) || await partOnScreen(page);
  if (!part) { misstep("did-nothing", "no part on the screen"); return end(W, page); }
  await hit(W, page, part);
  W.acts += 1;
  s = await until(page, (st) => st.selected > 0, 8);
  heard(s);
  note(`a ${W.touch ? "tap" : "click"} on a ${part.part}: ${s.selected} selected, editing "${s.editing}", "${String(s.said || "").slice(0, 120)}"`);
  if (s.selected > 1) misstep("surprise", `a ${W.touch ? "tap" : "click"} on one ${part.part} selected ${s.selected} parts`);
  if (!s.selected) misstep("did-nothing", `a ${W.touch ? "tap" : "click"} on a ${part.part} selected nothing`);
  await shot(W, page, "part_selected");
  await recolour(W, page, 1);
  await shot(W, page, "part_painted");
  // One brick swapped: another brick clicked, then the replacement found and put in its place.
  part = await partOnScreen(page, bricks, 1) || part;
  await hit(W, page, part);
  W.acts += 1;
  s = await until(page, (st) => st.selected > 0, 8);
  const countOf = (st, id) => (st.parts || []).filter((p) => String(p) === id).length;
  const was = await state(page);
  note(`to swap: a ${part.part} selected (${s.selected})`);
  await shot(W, page, "swap_selected");
  // Where a newcomer looks for a swap: the part's own menu (a right click, or a finger held on
  // it), its Replace row. Then, if the app lists parts to choose from, one that is not the same
  // part chosen. A swap to a part never chosen is a surprise; the task is then done the way the
  // docs say (LDCad's double-click in the bin), and counted.
  const tiles = async () => Object.entries(await controls(page)).filter(([k]) => /^tile picture \d+$/.test(k))
    .sort((a, b) => a[1].y - b[1].y || a[1].x - b[1].x);
  const tilesBefore = JSON.stringify((await tiles()).map(([, at]) => [at.x, at.y]));
  const foundBefore = JSON.stringify((await state(page)).found || []);
  if (W.touch) {
    await holdStill(W, page, part, 1100);
    const rows = Object.keys(await controls(page)).filter((k) => k.startsWith("phone_row_"));
    note(`a hold on the ${part.part}: rows ${rows.join(", ") || "none"}`);
    await shot(W, page, "swap_hold");
    if (rows.includes("phone_row_replace")) await press(W, page, "phone_row_replace", { expect: false });
    else misstep("hunt", `a hold on a brick offers no Replace (${rows.slice(0, 10).join(", ")})`);
  } else {
    await page.mouse.click(part.x, part.y, { button: "right" });
    W.acts += 1;
    await page.waitForTimeout(1200);
    await shot(W, page, "swap_right_click");
    await typeInMenu(page, "Replace");
    await framesDrawn(page, 2).catch(() => {});
    await page.waitForTimeout(400);
    await page.keyboard.press("Enter");
    W.acts += 1;
  }
  await page.waitForTimeout(2500);
  let mid2 = await state(page);
  heard(mid2);
  note(`Replace chosen: ${part.part} ${countOf(was, part.part)} to ${countOf(mid2, part.part)}, undo ${JSON.stringify(was.history)} to ${JSON.stringify(mid2.history)}, mode ${mid2.mode}, "${String(mid2.said || "").slice(0, 160)}"`);
  await shot(W, page, "swap_replace_chosen");
  if (JSON.stringify(mid2.history) !== JSON.stringify(was.history)) {
    const now = (mid2.parts || []).filter((p) => !(was.parts || []).includes(p));
    misstep("surprise", `Replace swapped the ${part.part} at once for a part never chosen (${now.join(", ") || "the same part"}): "${String(mid2.said || "").slice(0, 120)}"`);
    // Undone, and done as the docs say: a double-click in the bin on the part wanted.
    if (W.touch) await press(W, page, "phone_undo", { expect: false }); else await key(W, page, "Control+z");
    await page.waitForTimeout(1500);
    await hit(W, page, part);
    W.acts += 1;
    await until(page, (st) => st.selected > 0, 8);
    if (W.touch && !(await where(page, "part search", 2))) await press(W, page, "phone_parts", { expect: false });
    const box = await where(page, "part search", 10);
    if (box) {
      await hit(W, page, box);
      W.acts += 1;
      await page.keyboard.press("Control+A");
      await typed(page, "brick 2 x 2");
      await page.waitForTimeout(3000);
      const tile = await where(page, "first part", 10);
      if (tile) {
        if (W.touch) { await tapAt(page, tile); await tapAt(page, tile); } else await page.mouse.dblclick(tile.x, tile.y);
        W.acts += 1;
        await page.waitForTimeout(2500);
      }
    }
  } else {
    // Parts offered to choose from: the first that is not the part itself.
    const offered = await tiles();
    const listed = (await state(page)).found || [];
    const changed = JSON.stringify(offered.map(([, at]) => [at.x, at.y])) !== tilesBefore || JSON.stringify(listed) !== foundBefore;
    note(`after Replace: ${offered.length} tiles in sight, list ${changed ? "changed" : "unchanged"}: ${listed.slice(0, 8).join(", ")}`);
    if (!offered.length) misstep("did-nothing", "Replace offered no parts to choose from");
    else {
      const n = listed.findIndex((p) => String(p).split(":")[0] !== part.part);
      const pick = offered[n >= 0 && n < offered.length ? n : Math.min(1, offered.length - 1)];
      note(`chose tile ${pick[0]} (${listed[n] || "?"})`);
      await hit(W, page, pick[1]);
      W.acts += 1;
      await page.waitForTimeout(2500);
    }
  }
  const after = await until(page, (st) => JSON.stringify(st.history) !== JSON.stringify(mid2.history) || JSON.stringify(st.history) !== JSON.stringify(was.history), 8);
  heard(after);
  const swapped = countOf(after, part.part) < countOf(was, part.part);
  note(`swap: ${part.part} ${countOf(was, part.part)} to ${countOf(after, part.part)}, undo ${JSON.stringify(was.history)} to ${JSON.stringify(after.history)}, mode ${after.mode}, carrying ${after.carrying}, "${String(after.said || "").slice(0, 140)}"`);
  if (!swapped) misstep("did-nothing", `the ${part.part} was not swapped`);
  await shot(W, page, "swapped");
  if (after.carrying || after.mode === "place") {
    if (W.touch) await press(W, page, "phone_select", { expect: false }); else await key(W, page, "Escape");
  }
  await listen(page, 1200);
  await end(W, page);
}

async function book(W, page) {
  begin(W, "book");
  page = W.page || page;
  const tabOpened = W.context.waitForEvent("page", { timeout: 90000 }).catch(() => null);
  if (W.touch) await moreRow(W, page, "instructions");
  else if (!(await press(W, page, "instructions", { seconds: 4, expect: false }))) await menuRow(W, page, "File", ["Export", "Instructions"]);
  await page.waitForTimeout(1500);
  const said = await state(page);
  heard(said);
  note(`Instructions pressed: "${String(said.said || "").slice(0, 140)}"`);
  await shot(W, page, "instructions_pressed");
  await listen(page, 3000);
  const named = Object.keys(await controls(page)).filter((k) => /^booklet_|^steps_booklet/.test(k));
  if (named.length) note(`booklet controls in the app: ${named.join(", ")}`);
  const tab = await tabOpened;
  if (!tab) { misstep("did-nothing", "Instructions opened no booklet in 90 s"); await shot(W, page, "no_booklet"); return end(W, page); }
  const startedTab = Date.now();
  let pages = 0;
  for (let n = 0; n < 600 && !pages; n++) {
    pages = await tab.evaluate(() => document.querySelectorAll("section.page.steps").length).catch(() => 0);
    if (!pages) await tab.waitForTimeout(1000);
  }
  note(`the booklet's tab: its first page of steps after ${Math.round((Date.now() - startedTab) / 1000)} s`);
  for (let n = 0; n < 300; n++) {
    const whole = await tab.evaluate(() => Boolean(document.getElementById("save-pdf") && !document.getElementById("save-pdf").hidden
      && document.querySelector("section.page.parts"))).catch(() => false);
    if (whole) break;
    await tab.waitForTimeout(1000);
  }
  await tab.screenshot({ path: path.join(out, String(W.size), `book_${String(W.n++).padStart(2, "0")}_booklet_tab.png`) }).catch(() => {});
  const download = W.context.waitForEvent("download", { timeout: 300000 }).catch(() => null);
  const savePdf = tab.locator("#save-pdf");
  if (await savePdf.count()) {
    W.touch ? await savePdf.tap().catch(() => savePdf.click()) : await savePdf.click();
    W.acts += 1;
    const got = await download;
    note(`booklet: ${got ? got.suggestedFilename() : "no download in 300 s"}, ${Math.round((Date.now() - startedTab) / 1000)} s from the tab`);
    if (!got) misstep("did-nothing", "Save as PDF gave no file in 300 s");
  } else misstep("out-of-sight", "the booklet has no Save as PDF");
  await tab.close().catch(() => {});
  await page.bringToFront();
  await shot(W, page, "exported");
  await end(W, page);
}

async function share(W, page) {
  begin(W, "share");
  page = W.page || page;
  if (W.touch) await moreRow(W, page, "share");
  else if (!(await press(W, page, "tool_share", { seconds: 5, expect: false }))) await menuRow(W, page, "File", ["Share"]);
  const panel = await where(page, "share_publish", 20);
  await page.waitForTimeout(800);
  const shown = (await page.evaluate(() => window.brickworksShare?.panel?.shown || []).catch(() => [])) || [];
  note(`the share panel shows ${shown.length} controls: ${shown.slice(0, 20).join(", ")}`);
  await shot(W, page, "share_panel");
  if (!panel) { misstep("out-of-sight", "no Publish in the share panel"); return end(W, page); }
  await press(W, page, "share_publish", { why: "Publish" });
  const link = await where(page, "share_copy_link", 120);
  const s = await state(page);
  heard(s);
  note(`published: ${link ? "a link to copy" : "no link in 120 s"}; "${String(s.said || "").slice(0, 140)}"`);
  await shot(W, page, "shared");
  if (!link) {
    const now = Object.keys(await controls(page)).filter((k) => k.startsWith("share_"));
    misstep("did-nothing", `Publish gave no link in 120 s (share controls: ${now.join(", ")})`);
  } else await press(W, page, "share_copy_link", { expect: false });
  const done = await where(page, "share_done", 3);
  if (done) await press(W, page, "share_done", { expect: false }); else await key(W, page, "Escape");
  await page.waitForTimeout(1000);
  await shot(W, page, "share_closed");
  // Unpublished again, so the walk's model leaves nothing public behind.
  await end(W, page);
}

async function walkSize(browser, size) {
  const W = await person(browser, size);
  let page = await W.open();
  W.page = page;
  try {
    for (const name of tasks) {
      try {
        await ({ house, set: setTask, book, share }[name])(W, W.page || page);
      } catch (e) {
        note(`${name} at ${size} stopped: ${String(e).slice(0, 300)}`);
        await shot(W, W.page || page, "stopped").catch(() => {});
        if (task) await end(W, W.page || page).catch(() => {});
      }
    }
  } finally {
    await W.context.close().catch(() => {});
  }
}

const browser = await launch({ signedOut: true });
try {
  for (const size of sizes) await walkSize(browser, size);
} finally {
  await browser.close().catch(() => {});
  for (const email of accounts) {
    await deleteAccount(email).then(() => console.log(`  (deleted ${email})`), (e) => console.log(`  (not deleted ${email}: ${e})`));
  }
  writeFileSync(path.join(out, "walk.json"), JSON.stringify(log, null, 1));
  writeFileSync(path.join(out, "tasks.json"), JSON.stringify(taskLog, null, 1));
}
