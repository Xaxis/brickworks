// Does the whole app fit the page, at every screen density, with the model
// left clear?
//
//   node tools/web/fit_check.mjs --url=http://127.0.0.1:8743/index.html --out=shots/fit
//   node tools/web/fit_check.mjs --url=<preview>/app --quick --bypass=…   (what deploy.sh runs)
//   node tools/web/fit_check.mjs --url=… --phones   (360, 390 and 430 upright, and on its side)
//
// At two device pixels to the point the app laid out 800 units of
// interface where it needs about 1270: the toolbar ran off at "He…" and
// the assistant panel was off the page, on every Retina screen. This
// opens the app at desktop sizes at 1x, 2x and 3x, laptop windows and a
// phone both ways, and asks where the app's own controls are
// (window.brickworksControls, centres in CSS pixels): every one shown
// must be inside the page, the toolbar's last button included.
//
// And at each size, the model's part of the window is sampled: nothing
// but the view cube may be over it. The model tree and the properties
// floated over the model's top corners, so a click meant for a part
// landed on a panel, and at 1100 x 700 the panels left no room to build.
// A build that publishes its layout (window.brickworksLayout, asked for
// with window.brickworksAskLayout) says which points of a 12 x 8 grid over
// the model a click would not reach it at, and every panel's rectangle; a
// build from before says only where its controls' centres are, so the
// model's rectangle is worked out from the rails and the toolbar, and any
// control of the model tree, the properties or the sub-assembly banner
// with its centre inside it is a panel over the model. In a laptop's
// window the model must also keep 60% of the width, and on any desktop the
// studio's app bar, tool bar and status line keep the layout's 44, 40 and 28
// points (ZONES): a short window's were drawn smaller, its words under 12 px.
//
// A page whose app never came up is a failure of its own, said as one: "the
// app did not start in N s (load L)", after arrival_check's five minutes
// (START_MS; --start=<s> for fewer). A production deploy failed at load 80
// with nothing at all on the page at one size, reported as every control
// "not shown", on a build a rerun passed at every size. Up is the app
// publishing its controls; the layout checks after it are as strict as ever.
// --throttle=<n> slows each page's CPU n times (Chromium's
// Emulation.setCPUThrottlingRate), to see a slow start reported as one.
//
// Each size twice: as a first visit has it, building by hand with no
// assistant, and with the assistant turned on in Settings as a person who
// wants it does (turnAssistantOn), its column and its key field among the
// controls asked for. A build from before the setting has the assistant on
// from the start, and is checked once.
//
// A phone is opened as one, touch and all (Chromium's phone emulation), and
// gets the phone's layout (PhoneShell). It was opened with a mouse, which
// gave it the desktop drawn 0.54 of a pixel to the unit: a 9 x 15 mark and
// six-pixel words, Settings and the assistant's rail off the foot at
// 844 x 390 (phone, 2026-10-30). The phone's layout is now what any window a
// phone's size gets. There every target a finger has must be 44 points or
// more each way and on the screen, as the app itself counts them
// (window.brickworksAskPhone, Main._phone_audit), at first and with the
// assistant on.
import { askApp, launch, START_MS, turnAssistantOn } from "./browser.mjs";
import { mkdirSync } from "node:fs";
import { loadavg } from "node:os";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = args.url || "https://brickworks.diy/app";
const out = args.out || "shots/fit";
// A preview sits behind Vercel's login: the bypass goes in the first
// address only, which sets a cookie for that domain alone.
const first = args.bypass
  ? `${url}${url.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${args.bypass}&x-vercel-set-bypass-cookie=true`
  : url;
mkdirSync(out, { recursive: true });
const startWithin = args.start ? Number(args.start) * 1000 : START_MS;
const throttle = Number(args.throttle || 1);

// width, height, ratio, the controls that must be on the page there, and
// the least share of the page's width the model keeps (0: not asked).
//
// A window about 1350 points across or wider has room for both columns beside the
// model, which keeps half the width with both open (Main.BOTH_SHARE): turned
// on, the assistant's column opens beside the parts bin. Narrower, one column
// shows beside the model's 60%, and the assistant folds the bin to its rail.
// A first visit shows the parts bin and no assistant; with it on, the key
// field is asked for at every desktop size, and both rails. On a phone the panels are drawers and start
// closed. Phones were asked only for New and Save while the toolbar, a
// thousand units in one row, pushed Clear and the assistant's rail off the
// side of every phone: there the assistant could not be opened at all. In
// the phone's own layout its drawer's rail shows only while it is open, and
// turned on in Settings the assistant had no way in but More, View,
// Assistant until its button joined the top bar.
const BOTH = ["model_name", "new", "save", "clear", "key_field", "use_key"];
const ONE = ["model_name", "new", "save", "clear", "key_field", "use_key", "parts_rail",
  "assistant_rail"];
// A phone's own bars (PhoneShell): the mark, the name, Undo and Redo along
// the top, the parts and More, where every command is, along the foot; and
// the assistant's button once it is on. Where the top bar has no room for
// Redo (the assistant's button and Menu on it, at 390 points) Redo is in
// More's Edit alone (PhoneShell._share_top): missing from the bar it is
// taken as moved only when the app says More holds it (the phone's state,
// more_redo), never assumed. rel-m324 stopped on "phone_redo not shown".
const PHONE = ["app_menu", "phone_name", "phone_undo", "phone_redo", "phone_parts", "phone_more",
  "phone_assistant"];
// The assistant's, asked for only once it is on.
const ITS_OWN = ["key_field", "use_key", "assistant_rail", "phone_assistant"];
// What a finger needs, in points, and where a size is a phone's.
const FINGER = 44;
const isPhone = (width, height) => Math.min(width, height) < 600 && Math.max(width, height) < 1000;
// The least share of a phone's height the model keeps, between its bars
// and the notices strip: 54% on its side at first. The desktop drawn at
// 844 x 390 left it 128 px, the key strip over most of that (appux2,
// 2026-10-30).
const PHONE_TALL = 0.5;
const ALL = [
  [1600, 900, 1, BOTH, 0],
  [1920, 1080, 2, BOTH, 0],
  [1400, 900, 1, ONE, 0.5],
  [1400, 900, 2, ONE, 0.5],
  [1280, 800, 2, ONE, 0.6],
  [1440, 900, 2, ONE, 0.5],
  [1440, 900, 3, ONE, 0.5],
  [1280, 720, 1, ONE, 0.6],
  [1100, 700, 1, ONE, 0.6],
  [1100, 760, 2, ONE, 0.6],
  // Narrow desktop windows with a mouse (narrowfit): a laptop's half-screen
  // browser, a tablet's landscape with a mouse, a browser zoomed in. Every web
  // window under 1024 points was given the phone's 720-unit scale, and at
  // 933 x 600 the app bar and the tool bar ran off the right edge; nothing
  // here asked under 1100. The frame folds instead (src/ui/studio/folds.gd).
  [1024, 640, 1, ONE, 0.6],
  [933, 600, 2, ONE, 0.6],
  [800, 600, 1, ONE, 0.6],
  [390, 844, 3, PHONE, 0],
  // The narrowest phone in use (an older iPhone mini or SE at its zoom,
  // most small Androids) and a big one (ux15).
  [360, 780, 3, PHONE, 0],
  [430, 932, 3, PHONE, 0],
  [844, 390, 3, PHONE, 0],
  // A browser window as small as a phone on its side, with a mouse: the
  // window appux2 saw the desktop in. It gets the phone's layout too.
  [844, 390, 2, PHONE, 0, "mouse"],
];
// The frame's bars and their heights in points (docs/STUDIO_LAYOUT.md), by
// the names the layout publishes them: the app bar, the tool bar, the status
// line, each to a point. The tool bar 40 since toolbar (12-19), its tools 32
// squares; it was 56, a picture over a word.
const ZONES = [["menus", 44], ["tool_bar", 40], ["status", 28]];
// Names a build from before they were published says nothing of.
const RAILS = ["parts_rail", "assistant_rail"];
// The app bar's and the tool bar's controls by the names the frame publishes
// them (StudioFrame and ModelBar controls_by_name): each must be whole on a
// desktop's page.
const BAR_CONTROL = (name) => /^(tool_|studio_|picker_|doc_)/.test(name)
  || ["model_name", "account", "app_menu", "app_home", "bell", "new", "booklet", "mode_one", "keep_ask",
    "keep_ask_not_now"].includes(name);
// The controls of panels that must never be over the model, for a build
// that publishes only centres.
const PANEL_CONTROLS = ["outliner", "outliner_tree", "properties", "prop_x", "prop_y", "prop_z",
  "prop_turn", "assembly_done"];
// The deploy's: the density that broke, a laptop, and a phone.
// --phones: the phones alone, upright and on their side.
const CASES = args.quick
  ? ALL.filter(([w, h, r]) => (w === 1400 && r === 2) || (w === 1100 && h === 700) || w === 390
    || (w === 933 && r === 2))
  : args.phones ? ALL.filter(([, , , wanted]) => wanted === PHONE)
  : ALL;

const inside = (r, x, y) => x > r[0] && x < r[0] + r[2] && y > r[1] && y < r[1] + r[3];
// How much of b lies over a, ignoring a pixel's rounding along a shared edge.
const overlap = (a, b) => {
  const across = Math.min(a[0] + a[2], b[0] + b[2]) - Math.max(a[0], b[0]);
  const down = Math.min(a[1] + a[3], b[1] + b[3]) - Math.max(a[1], b[1]);
  return across > 2 && down > 2 ? across * down : 0;
};

// The layout as the build publishes it, or null from a build that does not.
// The app answers on its half-second publish, from the main thread: one
// still busy from a slow start answers late (a phone's start took 34 s at
// load 39, rel-m230's preview), so it is waited for by its tellings
// (askApp), and a build that never answers still fails.
async function layoutOf(page) {
  return askApp(page, "Layout", { seconds: 15 });
}

// The model's rectangle from the centres an older build publishes: from
// the parts rail to the assistant's, and from the toolbar down as far
// below the model's middle as the toolbar is above it. A little larger
// than the model's own, never smaller.
function viewFromCentres(where) {
  const view = where.view, left = where.parts_rail, right = where.assistant_rail;
  if (!view || !left || !right) return null;
  const tops = ["new", "open", "save"].map((n) => where[n] && where[n].y).filter(Number.isFinite);
  if (!tops.length) return null;
  const half = view.y - Math.max(...tops);
  return [left.x, view.y - half, right.x - left.x, half * 2];
}

// Wait for the app to come up and lay out its toolbar, until a deadline:
// the controls it publishes, or null if it never published any. A page busy
// starting can keep a question waiting, so none waits past the deadline.
async function started(page, until) {
  let where = null;
  while (Date.now() < until) {
    // A question left waiting is dropped with the page; a page that went
    // somewhere else meanwhile has nothing to say yet.
    const asked = page.evaluate(() => window.brickworksControls || null).catch(() => null);
    const now = await Promise.race([asked,
      new Promise((done) => setTimeout(() => done(undefined), Math.max(until - Date.now(), 0)))]);
    if (now === undefined) break;
    where = now || where;
    // Under the studio's frame the tool bar's Select says it is laid out:
    // it has no Save of its own, and every desktop size waited out the
    // whole START_MS (rel-m394's preview: "up in 300 s" at each).
    if (where && (where.save || where.studio_mode_select || where.phone_more)) break;
    await page.waitForTimeout(500);
  }
  return where;
}

const browser = await launch({ quiet: true });
let failed = 0;
let unstarted = 0;
for (const [width, height, ratio, wanted, share, pointer] of CASES) {
  const label = `${width}x${height}@${ratio}x${pointer === "mouse" ? " with a mouse" : ""}`;
  const phone = isPhone(width, height);
  const context = await browser.newContext({ viewport: { width, height }, deviceScaleFactor: ratio,
    ...(phone && pointer !== "mouse" ? { isMobile: true, hasTouch: true } : {}) });
  const page = await context.newPage();
  if (throttle > 1) {
    const cdp = await context.newCDPSession(page);
    await cdp.send("Emulation.setCPUThrottlingRate", { rate: throttle });
  }
  const opened = Date.now();
  let trouble = "";
  await page.goto(first, { waitUntil: "domcontentloaded", timeout: startWithin })
    .catch((error) => { trouble = `: ${error.message.split("\n")[0]}`; });
  const up = trouble ? null : await started(page, opened + startWithin);
  const waited = Math.round((Date.now() - opened) / 1000);
  if (!up) {
    await page.screenshot({ path: `${out}/${label}.png`, timeout: 30000 }).catch(() => {});
    failed++;
    unstarted++;
    console.log(`  FAIL  ${label}: the app did not start in ${waited} s (load ${loadavg()[0].toFixed(0)})${trouble}`);
    await context.close();
    continue;
  }
  await page.waitForTimeout(3000);
  const byHand = await page.evaluate(() => (window.brickworksState || {}).assistant === false);
  if (byHand) {
    if (!(await fits(page, label + " by hand", wanted.filter((n) => !ITS_OWN.includes(n)), share, width, height))) failed++;
    if (phone && !(await forAFinger(page, label + " by hand"))) failed++;
    if (!(await turnAssistantOn(page))) {
      console.log(`  FAIL  ${label}: the assistant could not be turned on in Settings`);
      failed++;
    }
  }
  if (!(await fits(page, byHand ? label + " with the assistant" : label, wanted, share, width, height))) failed++;
  if (phone && !(await forAFinger(page, byHand ? label + " with the assistant" : label))) failed++;
  console.log(`        ${label}: up in ${waited} s`);
  await context.close();
}
// A tool's panel open in the right column, at the narrowest desktop that has
// one: Simulate on the orrery, played, at 1024 x 768 (uxaudit10 #7: its table's
// Error, its speed and its hint ran past the window's right edge, the
// frame's measures taken only on each size's first screen). Not --quick or
// --phones: a full run's.
if (!args.quick && !args.phones) {
  const ok = await simulateFits(browser, 1024, 768);
  if (ok === null) unstarted++;
  if (!ok) failed++;
}
await browser.close();
// 2 when the only failures are sizes the app never started at.
const misfits = failed - unstarted;
const said = [misfits ? `${misfits} failed` : "", unstarted ? `the app did not start at ${unstarted} size(s)` : ""];
console.log(failed ? said.filter(Boolean).join("; ") : "the app fits the page at every size and density, the model clear");
process.exit(misfits ? 1 : unstarted ? 2 : 0);


// On a phone, every target a finger has at least FINGER points each way and
// on the screen, as the app counts them. True when both hold.
async function forAFinger(page, label) {
  const told = await askApp(page, "Phone");
  if (!told) {
    console.log(`  FAIL  ${label}: the phone's layout said nothing of its targets (window.brickworksAskPhone)`);
    return false;
  }
  const small = told.targets.filter((t) => t.box[2] < FINGER || t.box[3] < FINGER);
  const off = told.targets.filter((t) => t.off);
  const ok = told.targets.length > 0 && small.length === 0 && off.length === 0;
  const said = (list) => list.slice(0, 5).map((t) => `${t.name} ${t.box[2]}x${t.box[3]} at ${t.box[0]},${t.box[1]}`).join("; ");
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${label}: ${told.targets.length} targets for a finger, `
    + `${small.length ? `${small.length} under ${FINGER} points (${said(small)})` : `none under ${FINGER} points`}, `
    + `${off.length ? `${off.length} off the screen (${said(off)})` : "none off the screen"}`);
  return ok;
}


// Every control asked for inside the page, and nothing but the view cube
// over the model. True when both hold.
async function fits(page, label, wanted, share, width, height) {
  // A control is published once it has stayed where it is drawn for a
  // publish (Main._page_places), about a second after it appears: the key
  // field read 1.5 s after the assistant was turned on at load 49 was "not
  // shown" (2026-10-14). So wait, up to 10 s, for every one asked for, as
  // a person waits for a panel to open; where they are is judged as before.
  const read = () => page.evaluate(() => window.brickworksControls || {});
  let where = await read();
  for (let n = 0; n < 40 && wanted.some((name) => !where[name]); n++) {
    await page.waitForTimeout(250);
    where = await read();
  }
  const outside = [];
  const moved = [];
  // Up, but signed out: the sign-in screen is all there is.
  if (where.signin_email && !where.save) outside.push("the sign-in screen is up (is .env sourced?)");
  for (const name of wanted) {
    const at = where[name];
    if (!at) {
      // Clear is published from 2026-10-10; a build before that says nothing of it.
      if (name === "clear" && !("clear" in where)) continue;
      // Under the studio's frame (studioshell) Save is File's and Ctrl+S's, the
      // top bar's buttons Undo, Redo and Share: a build with its frame up
      // publishes the frame's tools as studio_* (ngint, 12-06).
      if (name === "save" && Object.keys(where).some((key) => key.startsWith("studio_"))) continue;
      // The rails are published from 2026-10-11, both or neither.
      if (RAILS.includes(name) && !RAILS.some((rail) => rail in where)) continue;
      if (name === "phone_redo" && isPhone(width, height)) {
        const told = await askApp(page, "Phone");
        const phone = (told && told.phone) || {};
        if (phone.more_redo === true && phone.redo_on_top === false) {
          moved.push("phone_redo in More's Edit");
          continue;
        }
        outside.push(`phone_redo not shown, nor in More (the app says more_redo ${phone.more_redo})`);
        continue;
      }
      outside.push(`${name} not shown`);
      continue;
    }
    if (at.x < 0 || at.x > width || at.y < 0 || at.y > height) outside.push(`${name} at ${at.x},${at.y}`);
  }
  // On a desktop, every control of the app bar and the tool bar whole on the
  // page, not only those asked for by name: at 933 x 600 Share, the bell,
  // Account and the tool bar's last four were off its right edge while every
  // name asked for was on it (narrowfit).
  if (!isPhone(width, height)) {
    for (const [name, at] of Object.entries(where)) {
      if (!BAR_CONTROL(name) || at.clipped || !Number.isFinite(at.w)) continue;
      if (at.x - at.w / 2 < -1 || at.x + at.w / 2 > width + 1 || at.y - at.h / 2 < -1 || at.y + at.h / 2 > height + 1) {
        outside.push(`${name} [${at.x - at.w / 2},${at.y - at.h / 2} ${at.w}x${at.h}] not whole on the page`);
      }
    }
  }

  // The model's part of the window, and what is over it.
  const over = [];
  const layout = await layoutOf(page);
  const view = layout ? layout.view : viewFromCentres(where);
  if (!view) {
    over.push("the model's part of the window is not published");
  } else {
    if (layout) {
      for (const point of layout.covered) over.push(`${point.by} at ${point.x},${point.y}`);
      for (const [name, rect] of Object.entries(layout.panels)) {
        if (name === "cube") continue;
        const area = overlap(rect, view);
        if (area > 0) over.push(`${name} [${rect}] over ${area} px² of the model`);
      }
    }
    // Both kinds of build: no control of a floating panel inside it.
    for (const name of PANEL_CONTROLS) {
      const at = where[name];
      if (at && inside(view, at.x, at.y)) over.push(`${name} at ${at.x},${at.y}`);
    }
    if (share > 0 && view[2] < width * share) {
      over.push(`the model keeps ${Math.round((100 * view[2]) / width)}% of the width, under ${share * 100}%`);
    }
    if (isPhone(width, height) && view[3] < height * PHONE_TALL) {
      over.push(`the model keeps ${Math.round((100 * view[3]) / height)}% of the height, under ${PHONE_TALL * 100}%`);
    }
  }
  // The studio's frame at the layout's heights in points, at every desktop
  // size (docs/STUDIO_LAYOUT.md): a window under 768 tall was drawn at 0.92,
  // the tool bar 51 and every word of 12 at 11 (shortscreen, 12-07).
  const zones = [];
  const heights = [];
  if (layout && layout.panels.tool_bar && !isPhone(width, height)) {
    for (const [name, tall] of ZONES) {
      const rect = layout.panels[name];
      heights.push(`${name} ${rect ? rect[3] : "none"}`);
      if (!rect || Math.abs(rect[3] - tall) > 1) zones.push(`${name} ${rect ? rect[3] : "not shown"}, not ${tall}`);
    }
  }
  // A large canvas drawn in software can take longer than a screenshot's
  // default wait; the picture is evidence, not the check.
  await page.screenshot({ path: `${out}/${label.split(" ").join("_")}.png`, timeout: 120000 }).catch(() => {});
  const inPage = outside.length === 0;
  const clear = over.length === 0;
  const asked = wanted.filter((name) => !moved.some((m) => m.startsWith(name + " ")));
  console.log(`  ${inPage ? "ok  " : "FAIL"}  ${label}: ${inPage ? `every control on the page (${asked.join(", ")}`
    + `${moved.length ? `; ${moved.join(", ")}` : ""})` : outside.join("; ")}`);
  const said = view ? `model [${view}]${layout ? `, ${layout.samples} points, columns ${layout.columns}` : " (from centres)"}` : "";
  const kept = view ? `, ${Math.round((100 * view[2]) / width)}% of the width`
    + `${isPhone(width, height) ? `, ${Math.round((100 * view[3]) / height)}% of the height` : ""}` : "";
  console.log(`  ${clear ? "ok  " : "FAIL"}  ${label}: ${clear ? `nothing over the model (${said}${kept})` : `${over.slice(0, 6).join("; ")}${over.length > 6 ? `; and ${over.length - 6} more` : ""} (${said})`}`);
  if (heights.length) {
    console.log(`  ${zones.length ? "FAIL" : "ok  "}  ${label}: ${zones.length ? `the bars are not the layout's: ${zones.join("; ")}`
      : `the bars at the layout's heights (${heights.join(", ")})`}`);
  }
  const pill = await keepPill(page, label, width, height, layout);
  return inPage && clear && zones.length === 0 && pill;
}

// A guest's one keep ask (KeepAsk), put up as it is asked (Main's
// brickworksAskKeep, a check's start only): a filled pill at least 28 px tall
// in the top bar, beside the model's name, whole on the page and over none of
// the model (uxaudit15 #1: it was a link in the status line's last 15 px, and
// on a phone the line's "Saved" covered it). Its fill read from the page's
// pixels: inside the pill against the bar's ground just above it. True when
// it holds; a build from before the pill says nothing and is passed by.
async function keepPill(page, label, width, height, layout) {
  const phone = isPhone(width, height);
  const name = phone ? "phone_keep_ask" : "keep_ask";
  await page.evaluate(() => { window.brickworksKeep = false; window.brickworksAskKeep = true; });
  // The app's answer first (it answers at its next telling), then the pill
  // among the controls: put up by the pass before, it is there already.
  let told = false;
  for (let n = 0; n < 40 && !told; n++) {
    await page.waitForTimeout(250);
    told = await page.evaluate(() => window.brickworksKeep === true);
  }
  let where = {};
  for (let n = 0; n < 40 && told; n++) {
    where = await page.evaluate(() => window.brickworksControls || {});
    if (where[name] && Number.isFinite(where[name].w)) break;
    await page.waitForTimeout(250);
  }
  if (!told) {
    console.log(`  --    ${label}: no keep ask to put up (a build from before the pill)`);
    return true;
  }
  const at = where[name];
  const wrong = [];
  if (!at || !Number.isFinite(at.w)) {
    wrong.push(`${name} not shown`);
  } else {
    const box = [at.x - at.w / 2, at.y - at.h / 2, at.w, at.h];
    if (at.h < 28) wrong.push(`${Math.round(at.h)} px tall, under 28`);
    if (box[0] < -1 || box[0] + box[2] > width + 1 || box[1] < -1) wrong.push(`not whole on the page [${box.map(Math.round)}]`);
    // In the top bar: the app bar's zone at a desk; on a phone above the
    // model, under the name.
    const top = layout && layout.panels && layout.panels.menus;
    if (!phone && top && (box[1] < top[1] - 1 || box[1] + box[3] > top[1] + top[3] + 1)) {
      wrong.push(`outside the app bar [${top}]`);
    }
    const fresh = await askApp(page, "Layout", { seconds: 15 });
    const view = fresh ? fresh.view : null;
    if (view && box[1] + box[3] > view[1] + 1) wrong.push(`over the model (its top ${view[1]})`);
    if (phone && where.phone_name && at.y < where.phone_name.y) wrong.push("above the model's name");
    // Filled: its ground (inside its top edge, past the round end) against
    // the bar's just above it.
    const shot = await page.screenshot({ clip: { x: Math.max(0, box[0]), y: Math.max(0, box[1] - 4),
      width: Math.min(box[2], width - Math.max(0, box[0])), height: box[3] + 4 }, timeout: 60000 }).catch(() => null);
    if (shot) {
      const pixels = await page.evaluate(async ({ data, inX, inY, outY }) => {
        const img = new Image();
        img.src = `data:image/png;base64,${data}`;
        await img.decode();
        const c = document.createElement("canvas");
        c.width = img.width; c.height = img.height;
        const g = c.getContext("2d");
        g.drawImage(img, 0, 0);
        const r = window.devicePixelRatio || 1;
        const read = (x, y) => Array.from(g.getImageData(Math.round(x * r), Math.round(y * r), 1, 1).data).slice(0, 3);
        return { inside: read(inX, inY), outside: read(inX, outY) };
      }, { data: shot.toString("base64"), inX: box[3] / 2 + 2, inY: 4 + 4, outY: 1 });
      const differs = Math.max(...pixels.inside.map((v, i) => Math.abs(v - pixels.outside[i])));
      if (differs < 8) wrong.push(`not filled: rgb(${pixels.inside}) inside, rgb(${pixels.outside}) on the bar [${box.map(Math.round)}]`);
      else at.fill = `rgb(${pixels.inside}) on rgb(${pixels.outside})`;
    }
  }
  const ok = wrong.length === 0;
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${label}: the keep ask ${ok ? `a filled pill in the top bar, `
    + `${Math.round(at.w)}x${Math.round(at.h)} px at ${Math.round(at.x - at.w / 2)},${Math.round(at.y - at.h / 2)} (${at.fill || "fill unread"})`
    : wrong.join("; ")}`);
  await page.screenshot({ path: `${out}/${label.split(" ").join("_")}_keep_ask.png`, timeout: 120000 }).catch(() => {});
  return ok;
}

// Simulate open on the orrery and played in a width x height window: every
// control of the panel inside the window (the layout's reach.simulate, the
// right edge of its furthest control). True when it holds, null when the app
// never came up.
async function simulateFits(browser, width, height) {
  const label = `${width}x${height}@1x Simulate on the orrery`;
  const context = await browser.newContext({ viewport: { width, height }, deviceScaleFactor: 1 });
  const page = await context.newPage();
  const opened = Date.now();
  const address = `${first}${first.includes("?") ? "&" : "?"}model=res://models/orrery.ldr`;
  let trouble = "";
  await page.goto(address, { waitUntil: "domcontentloaded", timeout: startWithin })
    .catch((error) => { trouble = `: ${error.message.split("\n")[0]}`; });
  const up = trouble ? null : await started(page, opened + startWithin);
  if (!up) {
    console.log(`  FAIL  ${label}: the app did not start${trouble}`);
    await context.close();
    return null;
  }
  // Every part in: the count the same for five seconds.
  let last = -1;
  let same = 0;
  for (let n = 0; n < 480 && same < 10; n++) {
    await page.waitForTimeout(500);
    const now = await page.evaluate(() => (window.brickworksState || {}).bricks || 0).catch(() => 0);
    same = now > 0 && now === last ? same + 1 : 0;
    last = now;
  }
  const sim = () => page.evaluate(() => window.brickworksSimulate || {}).catch(() => ({}));
  let read = {};
  for (let attempt = 0; attempt < 3 && !read.open; attempt++) {
    await page.mouse.move(width / 2, height / 2);
    await page.keyboard.press("Alt+U");
    for (let n = 0; n < 60 && !read.open; n++) {
      await page.waitForTimeout(500);
      read = await sim();
    }
  }
  if (!read.open) {
    console.log(`  FAIL  ${label}: Alt+U opened no Simulate on ${last} parts`);
    await page.screenshot({ path: `${out}/simulate_${width}.png`, timeout: 120000 }).catch(() => {});
    await context.close();
    return false;
  }
  for (let n = 0; n < 8 && !read.playing; n++) {
    const play = (await page.evaluate(() => window.brickworksControls || {}))["simulate_play"];
    if (play) await page.mouse.click(play.x, play.y);
    for (let wait = 0; wait < 10 && !read.playing; wait++) {
      await page.waitForTimeout(500);
      read = await sim();
    }
  }
  await page.waitForTimeout(3000);
  const layout = await layoutOf(page);
  const reach = layout && layout.reach ? layout.reach.simulate : undefined;
  await page.screenshot({ path: `${out}/simulate_${width}.png`, timeout: 120000 }).catch(() => {});
  const ok = Number.isFinite(reach) && reach <= width + 1 && Boolean(read.playing);
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${label}: ${read.playing ? "playing" : "NOT playing"}, its controls reach `
    + `${Number.isFinite(reach) ? reach : "(not published)"} of the window's ${width}`);
  await context.close();
  return ok;
}
