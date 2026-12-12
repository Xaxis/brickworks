// Play in a shared model's view, in a real browser: a set's steering turned
// by its steering wheel, by the mouse on a laptop's window and by a finger
// on a phone, and put back with Reset.
//
//   tools/export.sh web
//   python3 tools/web/serve.py build/web 8771 --parts assets/generated/parts --delay 0 \
//       --share Pl4yFl0w01=vendor/omr/files/8808-1.mpd &
//   node tools/web/play_flow.mjs --url=http://127.0.0.1:8771 --out=shots/play_web
//   set -a; . ./.env; set +a
//   BW_BYPASS=… node tools/web/play_flow.mjs --url=<preview> --publish --out=DIR
//
// The model is 8808-1 (vendor/omr/files, 93 parts): a racer whose steering
// wheel turns a pinion in its track rod's rack, the front wheels on their
// arms. Locally serve.py --share plays its link; --publish publishes it to
// that deployment from a throwaway probe account (a Resend test address, so
// a test model, which only a list asked with tests shows), saying what
// moves as the app would, and takes it down and deletes the account at the
// end. On a deployment only the API's routes are used, with the bypass.
//
// In Chromium on SwiftShader, at each size (a laptop's window, 1280 x 800,
// by the mouse; a phone, 390 x 844 at three device pixels to the point,
// touch, by a finger):
//
//   1. /m/<id> goes on to the viewer; once its joints are read it says what
//      moves and how ("Moves: steering", "Drag a part that moves"; on the
//      phone, "Touch a part that moves and drag it"), inside the page.
//   2. The steering wheel taken where the app says it shows (its handle,
//      window.brickworksGrab, which the page asks for with
//      window.brickworksGrabAsk) and turned round its column in small steps:
//      the steering turns 10 degrees or more, the view does not.
//   3. Let go: Reset is offered, and the link's model is as it was (asked
//      for again: the same text).
//   4. Reset tapped: the steering is back where it was built, Reset gone.
//
// The app's own work in each drag frame (GrabDrag: following the pointer,
// drawing, weighing) is its time on a CPU, from Chrome's trace (tdur): the
// engine frame begun after each move of the pointer, with the move's own
// handlers. Their average, all but the dearest (the frame it takes hold
// in, once a drag: 157 to 289 ms on the phone), is held under --work ms
// (36). On the phone each counts --slow times (4), as on a mid-range phone
// that much slower than this box. The drag itself runs at the box's speed:
// CDP's Emulation.setCPUThrottlingRate slows a thread by spinning it for as
// long as the clock says, so on a busy box a slowed frame's CPU time grows
// with the load as its clock does (m158's and m159's middle drag frames,
// slowed, 36 to 53 ms at load 25 to 46; at the box's speed, counted 4
// times, 29 to 35 at load 15 to 35). The bar: their averages were 22.6 to
// 28.9 ms in twelve runs at load 14 to 35, and 36 is a quarter over the
// most, so a drag that does 5 ms more on this box, 20 on the phone, fails
// from any of them; m159 with 5 ms more in each drag frame by its clock
// failed at 39.6 and 39.8, and with 20 ms more at 86 and 87. The old bar,
// 33 ms on the app's own figure by the page's clock, held m147 and m159 at
// load 35 to 40, m159 faster than m158 when the two were played side by
// side (bench/results/release-out/m159_play_ab.txt). That figure and the
// page's frame gaps, mostly SwiftShader drawing, are said beside it, not
// judged.
// --trace-drag keeps each drag's trace, <size>_drag_trace.json in --out.
// With --publish the gallery is asked too: its list, asked with tests and
// Technic or mechanism, finds the model with "steering" on its card, once
// supabase/play.sql is applied there (before, that is said and not judged).
//
// Then the gallery's page itself (web/gallery.html and gallery.js from this
// checkout, the list's answer played in the browser): a card says what
// moves ("Moves: steering"; "Moves: doors"), one with nothing says nothing,
// and ticking Technic or mechanism asks the list with technic=1.
//
// Then a model with motions of its own (docs/MOTIONS.md): 1484-1 with
// tests/fixtures/motions/1484-1.motions written into it, "Open the gates"
// and "Open the mailbox". With --publish it is published too, from the same
// account (to a deployment, or to tools/web/relay_server.mjs's local relay);
// locally, serve.py --share M0ti0nsFl1=FILE serves the file that
// --write-house=FILE writes, and --house=M0ti0nsFl1 names it; --no-house
// leaves it out (a build from before motions, its drag timed beside this
// one's). At each size:
//
//   5. Its link's pill says "Play its motions" with a button each, inside
//      the page and clear of the view cube; on the phone a fingertip tall.
//   6. Each button pressed (clicked, or tapped on the phone with the CPU
//      slowed --slow times): it plays, each of its joints turns 80° or more
//      (window.brickworksShare.motion, what the app played), and it stays
//      lit; what the press cost the app is said.
//   7. The gates' button pressed again: they play backwards, back to 0°.
//   8. Reset: nothing lit, Reset gone; the link's text unchanged.
//   9. Its link that opens playing (APP_UX5 playlink), /m/<id>?motion=open-
//      the-gates: on to the viewer with it, the gates played over and over
//      after at most 2 s of the app's own work from the model shown (3 s on
//      a phone; the app's own phases, "parts" to "moving", its frames less
//      their WebGL and its two workers'; the clock said, not judged), their
//      frame there and back; pressed, back and stopped.
//      ?motion=wings opens still and says so.
//
// And its page, /m/<id>: what it does in its facts, "Moves: open the
// gates, open the mailbox" once supabase/motions.sql is applied there, or
// today's words ("Moves: doors") before, at 390 and 1280, light and dark.
// A card with motions says them ("Moves: open the dome, extend the
// telescope, open the back wall panels and 1 more").
//
// Pictures in --out: <size>_1_ready.png, _2_turned.png, _3_let_go.png,
// _4_reset.png, <size>_5_gallery.png; <size>_6_motions.png,
// _7_played.png, _8_motions_reset.png, <size>_<light|dark>_9_page.png;
// <size>_10_playing.png and <size>_11_missing.png.
import { appFromModelPage, launch } from "./browser.mjs";
import { deleteAccount, mintSession } from "./session.mjs";
import { createHash, randomBytes } from "node:crypto";
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { TYPES } from "./static_server.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "../..");
const site = String(args.url || "http://127.0.0.1:8771").replace(/\/$/, "");
const out = String(args.out || "shots/play_web");
const bypass = String(args.bypass || process.env.BW_BYPASS || "");
const workLimit = Number(args.work || 36);
const slow = Number(args.slow || 4);
const SIZES = {
  laptop: { viewport: { width: 1280, height: 800 }, deviceScaleFactor: 1 },
  phone: { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true },
};
const wanted = String(args.sizes || "laptop,phone").split(",");
mkdirSync(out, { recursive: true });
const headers = bypass ? { "x-vercel-protection-bypass": bypass } : {};

let failed = 0;
const t0 = Date.now();
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  if (!ok) failed += 1;
  return ok;
};
const say = (what) => console.log(`  --    ${what}`);
const errors = [];
const sha = (text) => createHash("sha256").update(String(text)).digest("hex");

async function until(page, test, what, seconds = 300, arg = null) {
  const end = Date.now() + seconds * 1000;
  for (;;) {
    const value = await page.evaluate(test, arg).catch(() => null);
    if (value) return value;
    if (Date.now() > end) throw new Error(`${what}: not within ${seconds} s`);
    await page.waitForTimeout(500);
  }
}
const share = (page) => page.evaluate(() => window.brickworksShare || {});
const play = async (page) => ((await share(page)).view || {}).play || {};
const grab = (page) => page.evaluate(() => window.brickworksGrab || {});
const controls = (page) => page.evaluate(() => window.brickworksControls || {});
/// The pill's right edge [right] clear of the view cube by 20 px where the
/// cube is shown. A phone's viewer shows none since b10609d04 (2026-11-23):
/// two fingers turn and pinch the model there, as in the studio, so on a
/// [finger] the pill is clear of nothing; with a mouse the cube must show.
function clearOfCube(placed, right, finger) {
  const cube = Object.entries(placed).filter(([name]) => name.startsWith("cube_")).map(([, at]) => at.x);
  if (!cube.length) return { ok: finger, said: finger ? "none on a phone, as since b10609d04" : "no cube" };
  return { ok: right < Math.min(...cube) - 20, said: `from ${Math.min(...cube)}` };
}
const yaw = async (page) => Number(((await page.evaluate(() => window.brickworksState || {})).view || {}).yaw || 0);
const shot = (page, name) => page.screenshot({ path: path.join(out, name), timeout: 180000 })
  .then(() => console.log(`        picture: ${path.join(out, name)}`))
  .catch((trouble) => say(`no picture ${name}: ${String(trouble).split("\n")[0]}`));

// The page's frames, timed by requestAnimationFrame from now until read.
async function startGaps(page) {
  await page.evaluate(() => {
    window.__gaps = [];
    window.__gapsOn = true;
    let last = performance.now();
    const playFlowTick = (now) => {
      window.__gaps.push(now - last);
      last = now;
      if (window.__gapsOn) requestAnimationFrame(playFlowTick);
    };
    requestAnimationFrame(playFlowTick);
  });
}
async function readGaps(page) {
  return page.evaluate(() => {
    window.__gapsOn = false;
    const gaps = window.__gaps.slice(1);
    const total = gaps.reduce((a, b) => a + b, 0);
    gaps.sort((a, b) => a - b);
    return { frames: gaps.length, mean: Math.round(total / Math.max(gaps.length, 1)),
      median: Math.round(gaps[Math.floor(gaps.length / 2)] || 0), worst: Math.round(gaps[gaps.length - 1] || 0) };
  });
}

// The drag's frames, timed on a CPU: Chrome's trace says how long each
// callback ran on the page's thread (tdur), which the box's load does not
// stretch. The page's clock, which the app's own figures are read by,
// counts the time the thread waited for a core too. The page stamps the
// trace where the drag begins and ends.
const MOVES = new Set(["touchmove", "pointermove", "mousemove"]);
async function traceStart(page) {
  try {
    await browser.startTracing(page, { categories: ["devtools.timeline"] });
  } catch {
    return null;
  }
  return page.evaluate(() => {
    const t = performance.now();
    console.timeStamp(`play drag ${t}`);
    return t;
  });
}
// Each drag frame, as [ms on a CPU, ms by the page's clock]: the first
// engine frame begun after a move of the pointer, with the move's handlers
// before it (the app is handed the move there, and works on it in the
// frame), or null where nothing was traced. [file] keeps the trace.
async function traceEnd(page, mark, file) {
  if (mark === null) return null;
  let events;
  try {
    await page.evaluate((m) => console.timeStamp(`play let go ${m}`), mark);
    const raw = await browser.stopTracing();
    if (file) writeFileSync(file, raw);
    events = JSON.parse(raw.toString()).traceEvents;
  } catch {
    return null;
  }
  const stamp = (words) => events.find((e) => e.name === "TimeStamp" && e.args?.data?.message === `${words} ${mark}`);
  const from = stamp("play drag");
  const to = stamp("play let go");
  if (!from || !to) return null;
  const own = events.filter((e) => e.ph === "X" && e.pid === from.pid && e.tid === from.tid
    && e.ts >= from.ts && e.ts <= to.ts && e.tdur !== undefined);
  // The flow's own frame counter (startGaps) is a frame callback too.
  const counter = own.filter((e) => e.name === "FunctionCall" && e.args?.data?.functionName === "playFlowTick");
  const frames = own.filter((e) => e.name === "FireAnimationFrame"
    && !counter.some((c) => c.ts >= e.ts && c.ts <= e.ts + e.dur)).sort((a, b) => a.ts - b.ts);
  const moves = own.filter((e) => e.name === "EventDispatch" && MOVES.has(e.args?.data?.type));
  const drag = new Map();
  for (const move of moves) {
    const next = frames.findIndex((e) => e.ts >= move.ts + move.dur);
    if (next < 0) continue;
    const [cpu, ms] = drag.get(next) || [frames[next].tdur / 1000, frames[next].dur / 1000];
    drag.set(next, [cpu + move.tdur / 1000, ms + move.dur / 1000]);
  }
  return [...drag.keys()].sort((a, b) => a - b).map((n) => drag.get(n));
}

// Points round the handle's joint line on the page, from the handle, by
// [degrees] in [steps]: a turn of the wheel as a hand draws it.
function arc(handle, degrees, steps) {
  const cx = Number(handle.pivot_x ?? handle.x);
  const cy = Number(handle.pivot_y ?? handle.y);
  let dx = handle.x - cx;
  let dy = handle.y - cy;
  // A handle on the line itself: round a point a little beside it.
  if (Math.hypot(dx, dy) < 12) { dx = 0; dy = -30; }
  // Round from where it was taken, at its own distance from the line: a
  // first move out from the line reads as a slide along it (an axle in a
  // round hole does both). A small wheel, a phone's few points across, is
  // turned further for the same sweep of the hand.
  const reach = Math.hypot(dx, dy);
  if (reach < 30) degrees *= Math.min(30 / reach, 2.4);
  const points = [];
  for (let n = 1; n <= steps; n += 1) {
    const a = (degrees * Math.PI / 180) * n / steps;
    points.push({ x: cx + dx * Math.cos(a) - dy * Math.sin(a), y: cy + dx * Math.sin(a) + dy * Math.cos(a) });
  }
  return points;
}

// The gallery's page from this checkout, its list played: what a card says
// of what moves, at [size].
const WEB = path.join(root, "web");
async function galleryCards(size, shape) {
  const context = await browser.newContext({ ...shape });
  const page = await context.newPage();
  const asked = [];
  const card = (id, name, moves, technic = false) => ({ id, name, author: "Play Flow", parts: 93, views: 3,
    likes: 1, remixes: 0, builds: 2, technic, tested: false, moves, url: `/m/${id}`, image: null, thumb: null });
  const models = [card("Pl4yCard01", "Play racer", ["steering"]), card("Pl4yCard02", "Play house", ["doors"]),
    card("Pl4yCard03", "Play hut", []),
    { ...card("Pl4yCard04", "Play observatory", ["turntable"]),
      motions: ["Open the dome", "Extend the telescope", "Open the back wall panels", "Turn the dome"] }];
  await context.route("**/*", async (route) => {
    const url = new URL(route.request().url());
    if (url.origin !== new URL(site).origin) return route.abort();
    if (url.pathname === "/api/share") {
      const op = url.searchParams.get("op");
      asked.push(url.search);
      if (op === "list") {
        const technic = url.searchParams.get("technic") === "1";
        const shown = technic ? models.filter((m) => m.technic || m.moves.some((w) => w !== "doors")) : models;
        return route.fulfill({ status: 200, contentType: "application/json", body: JSON.stringify({
          models: shown, more: false, page: 1, kinds: [], sizes: [], sorts: [{ id: "newest", label: "Newest" }] }) });
      }
      if (op === "shelves") {
        return route.fulfill({ status: 200, contentType: "application/json",
          body: JSON.stringify({ pick: null, small: { models: [], more: false } }) });
      }
    }
    if (url.pathname.startsWith("/api/")) {
      return route.fulfill({ status: 404, contentType: "application/json", body: "{}" });
    }
    const file = path.join(WEB, url.pathname === "/gallery" ? "gallery.html" : url.pathname.slice(1));
    if (!file.startsWith(WEB) || !existsSync(file)) return route.fulfill({ status: 404, body: "" });
    return route.fulfill({ status: 200, contentType: TYPES[path.extname(file)] || "application/octet-stream",
      body: readFileSync(file) });
  });
  await page.goto(`${site}/gallery`, { waitUntil: "domcontentloaded", timeout: 60000 });
  await page.waitForSelector('.model[data-id="Pl4yCard03"]', { timeout: 30000 });
  const said = await page.evaluate(() => Object.fromEntries([...document.querySelectorAll(".model")].map((a) =>
    [a.dataset.id, (a.querySelector("small.moves") || {}).textContent || ""])));
  check(`${size}: the racer's card says "${said.Pl4yCard01}", the house's "${said.Pl4yCard02}", the hut's nothing`,
    said.Pl4yCard01 === "Moves: steering" && said.Pl4yCard02 === "Moves: doors" && said.Pl4yCard03 === "");
  check(`${size}: a card with motions of its own says them: "${said.Pl4yCard04}"`,
    said.Pl4yCard04 === "Moves: open the dome, extend the telescope, open the back wall panels and 1 more");
  const box = await page.evaluate(() => {
    const line = document.querySelector('.model[data-id="Pl4yCard01"] small.moves');
    const r = line ? line.getBoundingClientRect() : null;
    return r ? { x: r.x, y: r.y, w: r.width, h: r.height, page: document.documentElement.clientWidth } : null;
  });
  check(`${size}: it shows inside the page (${box ? `${Math.round(box.x)}, ${Math.round(box.y)}, ${Math.round(box.w)} wide` : "not shown"})`,
    Boolean(box) && box.w > 0 && box.x >= 0 && box.x + box.w <= box.page + 1);
  await page.evaluate(() => document.querySelector('.model[data-id="Pl4yCard01"]').scrollIntoView({ block: "center" }));
  await page.waitForTimeout(400);
  await shot(page, `${size}_5_gallery.png`);
  // Dark, on the card with motions of its own.
  await page.emulateMedia({ colorScheme: "dark" });
  await page.evaluate(() => document.querySelector('.model[data-id="Pl4yCard04"]').scrollIntoView({ block: "center" }));
  await page.waitForTimeout(300);
  await shot(page, `${size}_5_gallery_dark.png`);
  await page.emulateMedia({ colorScheme: "light" });
  // Technic or mechanism, ticked as a person ticks it.
  await page.evaluate(() => { const d = document.querySelector("details.filters, .filters details"); if (d) d.open = true; });
  await page.locator("#technic").check({ force: true });
  await page.waitForTimeout(1500);
  const technicAsked = asked.some((q) => /op=list/.test(q) && /technic=1/.test(q));
  const shown = await page.evaluate(() => [...document.querySelectorAll(".model")].map((a) => a.dataset.id));
  check(`${size}: Technic or mechanism asks the list with technic=1, and shows ${shown.join(", ")}`,
    technicAsked && shown.includes("Pl4yCard01") && !shown.includes("Pl4yCard02"));
  await context.close();
}

// --- the house's motions ------------------------------------------------------

// The house's link at [size]: a button for each of its motions, each played
// and one taken back, and Reset.
async function houseLink(size, shape) {
  const finger = Boolean(shape.hasTouch);
  const { width, height } = shape.viewport;
  console.log(`\nthe house's motions, ${size}, ${finger ? "a finger" : "the mouse"}`);
  const context = await browser.newContext({ ...shape, extraHTTPHeaders: headers });
  const page = await context.newPage();
  page.on("pageerror", (e) => errors.push(`${size} house: ${String(e).slice(0, 200)}`));
  page.on("console", (m) => {
    if (/SCRIPT ERROR|Parse Error|USER ERROR/.test(m.text())) errors.push(`${size} house: ${m.text().slice(0, 300)}`);
  });
  const cdp = finger ? await context.newCDPSession(page) : null;
  const served = sha(await fetch(`${site}/api/share?id=${houseId}`, { headers }).then((r) => r.json())
    .then((body) => body.model || "").catch(() => ""));
  await page.goto(`${site}/m/${houseId}`, { waitUntil: "domcontentloaded", timeout: 180000 });
  await appFromModelPage(page, { finger });
  await until(page, () => ((window.brickworksShare || {}).view || {}).state === "ready", "the house opened", 600);
  const ready = await until(page, () => {
    const p = ((window.brickworksShare || {}).view || {}).play || {};
    return p.ready && p.shown && (p.motions || []).length ? p : null;
  }, "its motions said", Number(args.ready || 300));
  check(`its motions, a button each: ${JSON.stringify(ready.motions)}`,
    JSON.stringify(ready.motions) === JSON.stringify(["Open the gates", "Open the mailbox"]));
  check(`the pill says "${ready.title}" / "${ready.says}"`, ready.title === "Play its motions"
    && (finger ? /^Tap one to play it/ : /^Press one to play it/).test(ready.says));
  const placed = await until(page, () => {
    const c = window.brickworksControls || {};
    return c.view_motion_1 && c.view_motion_2 && c.view_play ? c : null;
  }, "the buttons on the page", 30);
  const inside = (at) => at && at.x >= 0 && at.x <= width && at.y >= 0 && at.y <= height;
  const buttons = [placed.view_motion_1, placed.view_motion_2];
  check(`the buttons are inside the page (${buttons.map((b) => `${Math.round(b.x)}, ${Math.round(b.y)}, ${Math.round(b.h)} tall`).join("; ")})`,
    buttons.every(inside) && (!finger || buttons.every((b) => b.h >= 30)));
  const right = placed.view_play.x + placed.view_play.w / 2;
  const clear = clearOfCube(placed, right, finger);
  check(`the pill (to ${Math.round(right)}) is clear of the view cube (${clear.said})`, clear.ok);
  await page.waitForTimeout(1200);
  await shot(page, `${size}_6_motions.png`);
  const press = async (at) => (finger ? page.touchscreen.tap(at.x, at.y) : page.mouse.click(at.x, at.y));
  const played = (name, out) => until(page, ([n, o]) => {
    const s = window.brickworksShare || {};
    const p = (s.view || {}).play || {};
    const lit = (p.motions_out || []).includes(n);
    return lit === o && (s.motion || {}).name === n && !/^Playing|^Putting/.test(p.says) ? { p, m: s.motion } : null;
  }, `${name} played`, 60, [name, out]).catch(() => null);
  for (const [n, name] of [[1, "Open the gates"], [2, "Open the mailbox"]]) {
    if (finger && slow > 1) await cdp.send("Emulation.setCPUThrottlingRate", { rate: slow });
    await press((await controls(page))[`view_motion_${n}`]);
    const done = await played(name, true);
    if (finger && slow > 1) await cdp.send("Emulation.setCPUThrottlingRate", { rate: 1 });
    const joints = done ? done.m.joints || [] : [];
    check(`"${name}" played: ${joints.map((j) => `${j[0]} ${j[1]}° to ${j[2]}°`).join(", ") || "nothing"}; lit; "${done ? done.p.says : ""}"`,
      Boolean(done) && joints.length > 0 && joints.every((j) => Math.abs(j[2] - j[1]) >= 80) && !done.m.stopped
      && /Press it again to put it back/.test(done.p.says));
    if (done) say(`the press worked out ${done.m.frames} frames in ${done.m.ms} ms of the app's own time over ${done.m.slices} frames, the longest slice ${done.m.longest_ms} ms${finger && slow > 1 ? `, the CPU slowed ${slow} times` : ""}, after waiting ${done.m.waited_ms} ms for the grab and the parts' shapes; of what a slice cannot cut, taking hold of its joints ${done.m.hold_ms} ms, a frame ${done.m.frame_ms} ms, keeping it ${done.m.keep_ms} ms (said, not judged)`);
  }
  await page.waitForTimeout(600);
  await shot(page, `${size}_7_played.png`);
  await press((await controls(page)).view_motion_1);
  const back = await played("Open the gates", false);
  const joints = back ? back.m.joints || [] : [];
  check(`pressed again, the gates play backwards: ${joints.map((j) => `${j[1]}° to ${j[2]}°`).join(", ")}; "${back ? back.p.says : ""}"`,
    Boolean(back) && back.m.backwards && joints.length === 2 && joints.every((j) => Math.abs(j[2]) < 1)
    && JSON.stringify(back.p.motions_out) === JSON.stringify(["Open the mailbox"]));
  const reset = (await controls(page)).view_reset;
  check(`Reset is offered, inside the page (${reset ? `${Math.round(reset.x)}, ${Math.round(reset.y)}` : "not found"})`, inside(reset));
  if (reset) await press(reset);
  const home = await until(page, () => {
    const p = ((window.brickworksShare || {}).view || {}).play || {};
    return !p.played && !p.reset && !(p.motions_out || []).length ? p : null;
  }, "put back", 60).catch(() => null);
  check(`Reset: nothing lit, Reset gone: "${home ? home.says : "not put back"}"`, Boolean(home));
  check("the store writes nothing", (await share(page)).read_only === true);
  const now = sha(await fetch(`${site}/api/share?id=${houseId}`, { headers }).then((r) => r.json())
    .then((body) => body.model || "").catch(() => ""));
  check("the link's model is as it was (asked for again: the same text)", now === served && served !== sha(""));
  await page.waitForTimeout(600);
  await shot(page, `${size}_8_motions_reset.png`);
  await context.close();
}

// Every engine frame timed in the page from its start: [start, ms, ms of it
// inside WebGL] (as library_tab_flow.mjs and cad_frames.mjs time them).
const timeFrames = () => {
  const frames = [];
  window.__viewFrames = frames;
  const real = window.requestAnimationFrame.bind(window);
  let inside = false;
  let gl = 0;
  const timed = (callback) => (time) => {
    if (inside) { callback(time); return; }
    inside = true;
    gl = 0;
    const t0 = performance.now();
    try { callback(time); } finally {
      inside = false;
      frames.push([t0, performance.now() - t0, gl]);
      if (frames.length > 40000) frames.splice(0, 20000);
    }
  };
  const context = WebGL2RenderingContext.prototype;
  for (const name of Object.getOwnPropertyNames(context)) {
    const d = Object.getOwnPropertyDescriptor(context, name);
    if (!d || typeof d.value !== "function" || name === "constructor") continue;
    const was = d.value;
    context[name] = function (...a) {
      const t0 = performance.now();
      try { return was.apply(this, a); } finally { gl += performance.now() - t0; }
    };
  }
  let inner = real;
  Object.defineProperty(window, "requestAnimationFrame", {
    configurable: true,
    get() { const at = inner; return (callback) => at(timed(callback)); },
    set(f) { inner = f; },
  });
};
// The bars on the app's own work from the model shown to the gates moving,
// ms: APP_UX5 #10's 2 s on a laptop and 3 s on a phone.
const OPEN_WORK = { laptop: Number(args["open-work"] || 2000), phone: Number(args["open-work-phone"] || 3000) };
// The app's own work from the model shown ("parts") to the gates moving, by
// the page's clock at each (the phases' "page", main._view_frame): the
// frames' own work between, less their time in WebGL (the frame "parts" came
// in, from it on: its drawing is after its processing; the frame "moving"
// came in, up to it), and the workers': the joints read (reading.ms) and the
// gates worked out (motion.ms). Null where the build does not say when.
async function ownWork(page, phases, motion) {
  const at = phases.page || {};
  const from = Number(at.parts);
  const to = Number(at.moving);
  if (!Number.isFinite(from) || !Number.isFinite(to)) return null;
  const span = await page.evaluate(([a, b]) => {
    let own = 0;
    let n = 0;
    for (const [t0, d, g] of window.__viewFrames || []) {
      const end = t0 + d;
      if (end <= a || t0 >= b) continue;
      n += 1;
      if (t0 < a && end > b) own += b - a;
      else if (t0 < a) own += Math.max(0, end - a - g);
      else if (end > b) own += b - t0;
      else own += d - g;
    }
    return { own, n };
  }, [from, to]);
  const read = Number((phases.reading || {}).ms) || 0;
  const worked = motion.off_frame ? Number(motion.ms) || 0 : 0;
  return { page: span.own, frames: span.n, read, motion: worked, total: span.own + read + worked };
}

// The house's link that opens playing (APP_UX5 playlink): /m/<id>?motion=
// open-the-gates, as the share panel's Opens writes it, goes on to the viewer
// with it (web/share-page.js on a deployment, serve.py's redirect locally),
// which plays the gates over and over after at most 2 s of the app's own
// work from the model shown (3 s on a phone), their frame going there and
// back; pressed, they go back and stop. And a name the house has no motion
// of opens it still, saying so.
async function housePlaying(size, shape) {
  const finger = Boolean(shape.hasTouch);
  console.log(`\nthe house's link that opens playing, ${size}`);
  const context = await browser.newContext({ ...shape, extraHTTPHeaders: headers });
  await context.addInitScript(timeFrames);
  const page = await context.newPage();
  page.on("pageerror", (e) => errors.push(`${size} playing: ${String(e).slice(0, 200)}`));
  await page.goto(`${site}/m/${houseId}?motion=open-the-gates`, { waitUntil: "domcontentloaded", timeout: 180000 });
  await page.waitForURL(/[?&]view=.*[?&]motion=open-the-gates/, { timeout: 60000 }).catch(() => {});
  check(`the link went on to the viewer with its motion: ${page.url().replace(site, "")}`,
    /[?&]view=/.test(page.url()) && /[?&]motion=open-the-gates/.test(page.url()));
  const playing = await until(page, () => {
    const s = window.brickworksShare || {};
    return s.looping ? s : null;
  }, "the gates playing", 600).catch(() => null);
  const phases = playing ? playing.opened || {} : {};
  const after = Number(phases.moving) - Number(phases.parts);
  const steps = ["parts", "registered", "read", "pressed", "moving"].map((k) => `${k} ${phases[k]}`).join(", ");
  const work = playing ? await ownWork(page, phases, playing.motion || {}) : null;
  // What the app itself did from the model shown to the gates moving, held
  // under APP_UX5 #10's 2 s on a laptop and 3 s on a phone, at this box's
  // speed as those bars were set: the page's own work in the frames between,
  // less what they spent in WebGL (as cad_frames --gate judges frames), and
  // the two workers' (the joints read, then the gates worked out), summed
  // though they run beside the page. Two frames are the least it waits, and
  // on this box each is drawn in software, 0.4 to 4.3 s by the clock at load
  // 25 to 66, which no laptop or phone with a graphics card pays: by the
  // clock, brickworks.diy itself missed the laptop's 2 s in 3 of 4 rounds at
  // load 30-62 (kinefast, 2026-11-13), and a local export 4 of 6 at load
  // 49-75 (2303 to 3956 ms) where its own work was 804 to 1755; with 1200 ms
  // of work added in the page between, 2034 to 2162, where the clock passed
  // one at 1930 (webfaults, 2026-11-14). The clock is said beside it, not
  // judged, except on a build from before the page's clock was stamped
  // (brickworks.diy until then), which is judged by the clock as it was.
  const bar = OPEN_WORK[finger ? "phone" : "laptop"];
  const counted = work ? work.total : after;
  check(`it opens playing "${playing ? playing.looping : ""}", ${work ? `the app's own work ${Math.round(counted)}` : after} ms`
    + ` after the model is shown, under ${bar} (${work ? `page ${Math.round(work.page)} ms in `
    + `${work.frames} frames, the joints read ${work.read} ms, the gates worked out ${work.motion} ms` : "judged by the clock: this build does not stamp the page's clock"}; `
    + `by the clock ${after} ms: ${steps}; shapes here ${JSON.stringify(phases.shapes_here)}; frames ${JSON.stringify(phases.frames)})`,
  Boolean(playing) && playing.looping === "Open the gates" && after >= 0 && counted <= bar);
  // Its frame, read twice a second for 6 s: it changes, and comes back.
  const seen = [];
  for (let n = 0; n < 12; n += 1) {
    await page.waitForTimeout(500);
    seen.push(Number((await share(page)).looping_at));
  }
  const most = Math.max(...seen);
  const turned = seen.some((at, n) => n > 0 && at < seen[n - 1] - 0.5) && seen.some((at, n) => n > 0 && at > seen[n - 1] + 0.5);
  check(`its frame goes there and back, over and over: ${seen.map((at) => at.toFixed(1)).join(", ")}`,
    most > 5 && turned && new Set(seen).size >= 6);
  const said = await play(page);
  check(`its button lit, and the pill says how to stop it: "${said.says}"`, (said.motions_out || []).includes("Open the gates")
    && (finger ? /over and over\. Tap it to stop\.$/ : /over and over\. Press it to stop\.$/).test(said.says));
  await shot(page, `${size}_10_playing.png`);
  const button = (await controls(page)).view_motion_1;
  if (button) await (finger ? page.touchscreen.tap(button.x, button.y) : page.mouse.click(button.x, button.y));
  const home = await until(page, () => {
    const s = window.brickworksShare || {};
    const p = (s.view || {}).play || {};
    return !s.looping && !(p.motions_out || []).length && !p.played && !/^Putting/.test(p.says) ? p : null;
  }, "put back", 60).catch(() => null);
  check(`pressed, it goes back and stops, nothing lit: "${home ? home.says : "still playing"}"`, Boolean(home));
  await context.close();

  const still = await browser.newContext({ ...shape, extraHTTPHeaders: headers });
  const other = await still.newPage();
  other.on("pageerror", (e) => errors.push(`${size} still: ${String(e).slice(0, 200)}`));
  await other.goto(`${site}/m/${houseId}?motion=wings`, { waitUntil: "domcontentloaded", timeout: 180000 });
  const missing = await until(other, () => {
    const p = (((window.brickworksShare || {}).view || {}).play) || {};
    return p.shown && p.missing ? p : null;
  }, "the missing motion said", 600).catch(() => null);
  await other.waitForTimeout(3000);
  const later = await share(other);
  check(`?motion=wings opens still and says so: "${missing ? missing.says : ""}"`, Boolean(missing)
    && /^There is no motion called “wings” in this model, so it opened still\./.test(missing.says)
    && !later.looping && !(((later.view || {}).play || {}).motions_out || []).length);
  await shot(other, `${size}_11_missing.png`);
  await still.close();
}

// The house's own page, /m/<id>: what it does, in its facts, at both sizes,
// light and dark.
async function housePage() {
  const kept = Array.isArray(housePublished.motions) && housePublished.motions.length > 0;
  const wantedWords = kept ? "Moves: open the gates, open the mailbox" : "Moves: doors";
  if (!kept) say("its motions were not kept: supabase/motions.sql is not applied here, so its page says today's words");
  for (const size of wanted) {
    for (const scheme of ["light", "dark"]) {
      const context = await browser.newContext({ ...SIZES[size], colorScheme: scheme, extraHTTPHeaders: headers });
      const page = await context.newPage();
      await page.goto(`${site}/m/${houseId}`, { waitUntil: "load", timeout: 120000 });
      const facts = await page.$$eval(".facts li", (items) => items.map((li) => li.textContent.trim())).catch(() => []);
      const box = await page.evaluate(() => {
        const li = [...document.querySelectorAll(".facts li")].find((one) => one.textContent.startsWith("Moves: "));
        const r = li ? li.getBoundingClientRect() : null;
        return r ? { x: r.x, w: r.width, page: document.documentElement.clientWidth } : null;
      });
      check(`${size}, ${scheme}: its page says what it does: ${JSON.stringify(facts)}`, facts.includes(wantedWords)
        && Boolean(box) && box.x >= 0 && box.x + box.w <= box.page + 1);
      await page.evaluate(() => document.querySelector(".facts")?.scrollIntoView({ block: "center" }));
      await shot(page, `${size}_${scheme}_9_page.png`);
      await context.close();
    }
  }
}

// --- the link ----------------------------------------------------------------

const MODEL = path.join(root, "vendor/omr/files/8808-1.mpd");
// The house, its motions written into the head of its main model as the app
// writes them (Motions.written_into): before its first part.
const HOUSE = path.join(root, "vendor/omr/files/1484-1.mpd");
const HOUSE_MOTIONS = readFileSync(path.join(root, "tests/fixtures/motions/1484-1.motions"), "utf8").trim().split("\n");
function houseText() {
  const lines = readFileSync(HOUSE, "utf8").split("\n");
  const at = lines.findIndex((line, n) => n > 0 && /^(1 |0 FILE|0 STEP|0 ROTSTEP|\s*$)/i.test(line.trim() || " "));
  return [...lines.slice(0, at), ...HOUSE_MOTIONS, ...lines.slice(at)].join("\n");
}
if (args["write-house"]) {
  writeFileSync(String(args["write-house"]), houseText());
  console.log(`wrote 1484-1 with its ${HOUSE_MOTIONS.length} motion lines to ${args["write-house"]}`);
  process.exit(0);
}
let houseId = args.house ? String(args.house) : "";
let housePublished = null;
let id = String(args.id || "Pl4yFl0w01");
let probe = "";
let token = "";
let published = null;
if (args.publish) {
  probe = `delivered+bw-play-${randomBytes(4).toString("hex")}@resend.dev`;
  token = (await mintSession(probe)).access_token;
  const reply = await fetch(`${site}/api/share`, {
    method: "POST",
    headers: { ...headers, "content-type": "application/json", authorization: `Bearer ${token}` },
    // What the app sends for this set (src/dev/share_play_probe.gd, 7).
    body: JSON.stringify({ name: `Play flow racer ${randomBytes(3).toString("hex")}`,
      model: readFileSync(MODEL, "utf8"), listed: true, moves: ["steering"] }),
  });
  published = await reply.json().catch(() => ({}));
  if (!published.id) throw new Error(`publishing 8808-1: ${reply.status} ${published.error || ""}`);
  id = published.id;
  console.log(`published 8808-1 as ${id} (${published.parts} parts), moves kept: ${JSON.stringify(published.moves)}`);
  // The house, its motions in its text; what moves as the app finds it.
  // --no-house leaves it out (a build from before motions, timed beside).
}
if (args.publish && !args["no-house"]) {
  const again = await fetch(`${site}/api/share`, {
    method: "POST",
    headers: { ...headers, "content-type": "application/json", authorization: `Bearer ${token}` },
    body: JSON.stringify({ name: `Play flow house ${randomBytes(3).toString("hex")}`, model: houseText(),
      listed: true, moves: ["doors"] }),
  });
  housePublished = await again.json().catch(() => ({}));
  if (!housePublished.id) throw new Error(`publishing the house: ${again.status} ${housePublished.error || ""}`);
  houseId = housePublished.id;
  console.log(`published the house as ${houseId}, motions kept: ${JSON.stringify(housePublished.motions)}`);
}
const fetched = async () => {
  const reply = await fetch(`${site}/api/share?id=${id}`, { headers });
  const body = await reply.json().catch(() => ({}));
  return sha(body.model || "");
};
const served = await fetched();

const browser = await launch({ quiet: true, signedOut: true });
try {
  for (const size of wanted) {
    const shape = SIZES[size];
    if (!shape) throw new Error(`no size ${size}`);
    const finger = Boolean(shape.hasTouch);
    const { width, height } = shape.viewport;
    console.log(`\n${size}, ${width} x ${height} at ${shape.deviceScaleFactor}x, ${finger ? "a finger" : "the mouse"}`);
    const context = await browser.newContext({ ...shape, extraHTTPHeaders: headers });
    const page = await context.newPage();
    await page.addInitScript(() => { window.brickworksGrabAsk = true; });
    page.on("pageerror", (e) => errors.push(`${size}: ${String(e).slice(0, 200)}`));
    page.on("console", (m) => {
      if (/SCRIPT ERROR|Parse Error|USER ERROR/.test(m.text())) errors.push(`${size}: ${m.text().slice(0, 300)}`);
    });
    const cdp = finger ? await context.newCDPSession(page) : null;
    const touch = async (type, at) => cdp.send("Input.dispatchTouchEvent", { type,
      touchPoints: at ? [{ x: at.x, y: at.y, id: 1, radiusX: 4, radiusY: 4, force: 1 }] : [] });

    // 1. The link, as somebody follows it.
    await page.goto(`${site}/m/${id}`, { waitUntil: "domcontentloaded", timeout: 180000 });
    // On a deployment the link is the model's own page, whose picture turns
    // it in 3D, and Open in the app there opens the viewer (appFromModelPage);
    // m87's preview waited 600 s on the page for an app that was never
    // opened. The local relay (relay_server.mjs --static) sends /app?view= on
    // to /?view=.
    await appFromModelPage(page, { finger });
    await until(page, () => ((window.brickworksShare || {}).view || {}).state === "ready", "the shared model opened", 600);
    const ready = await until(page, () => {
      const p = ((window.brickworksShare || {}).view || {}).play || {};
      return p.ready && p.shown ? p : null;
    }, "what moves said", Number(args.ready || 300));
    check(`the viewer says what moves: "${ready.title}" / "${ready.says}"`,
      String(ready.title).startsWith("Moves: ") && (ready.moves || []).includes("steering"));
    check(`and how, ${finger ? "with a finger" : "with the mouse"}: "${ready.says}"`,
      finger ? /^Touch a part that moves/.test(ready.says) : /^Drag a part that moves/.test(ready.says));
    const read = await grab(page);
    say(`its joints read in ${read.ready_ms} ms ${read.ready_off_thread ? "on a worker" : "on the page's thread"}: ${read.bodies}`);
    // Placed on the page once it has stood still for two of its tellings.
    const pill = await until(page, () => (window.brickworksControls || {}).view_play || null,
      "the pill on the page", 30).catch(() => null);
    check(`the words are inside the page (${pill ? `${pill.x}, ${pill.y}` : "not found"})`,
      Boolean(pill) && pill.x >= 0 && pill.x <= width && pill.y >= 0 && pill.y <= height);
    await page.waitForTimeout(1500);
    await shot(page, `${size}_1_ready.png`);

    // 2. The steering wheel, where the app says it shows.
    const handle = (await until(page, () => {
      const g = window.brickworksGrab || {};
      return (g.handles || []).find((h) => h.play === "steering") || null;
    }, "the steering wheel's handle", 120));
    say(`the steering wheel's handle at ${handle.x}, ${handle.y}, its column at ${handle.pivot_x}, ${handle.pivot_y} (#${handle.id} ${handle.part})`);
    const yawBefore = await yaw(page);
    const points = arc(handle, finger ? -50 : 50, 12);
    await startGaps(page);
    let most = 0;
    if (!finger) {
      await page.mouse.move(handle.x, handle.y, { steps: 2 });
      await page.waitForTimeout(300);
    }
    const mark = await traceStart(page);
    if (finger) {
      await touch("touchStart", handle);
      await page.waitForTimeout(120);
      for (const at of points) {
        await touch("touchMove", at);
        await page.waitForTimeout(90);
        most = Math.max(most, Math.abs(Number((await grab(page)).angle) || 0));
      }
    } else {
      await page.mouse.down();
      for (const at of points) {
        await page.mouse.move(at.x, at.y);
        await page.waitForTimeout(90);
        most = Math.max(most, Math.abs(Number((await grab(page)).angle) || 0));
      }
    }
    await page.waitForTimeout(800);
    const traced = await traceEnd(page, mark, args["trace-drag"] ? path.join(out, `${size}_drag_trace.json`) : "");
    const mid = await grab(page);
    const midPlay = await play(page);
    if (finger) {
      const taken = (await share(page)).finger;
      check(`the finger was taken as the steering's, not the view's: "${taken}"`, taken === "part");
    }
    most = Math.max(most, Math.abs(Number(mid.angle) || 0));
    check(`the steering turned ${most.toFixed(1)}° on its column: ${mid.what || mid.said}`,
      mid.grabbing === true && most >= 10);
    check(`the pill says what is turning: "${midPlay.says}"`, Boolean(midPlay.says) && midPlay.says !== ready.says);
    check(`the view did not turn with it (yaw ${yawBefore.toFixed(2)} → ${(await yaw(page)).toFixed(2)})`,
      Math.abs((await yaw(page)) - yawBefore) < 0.01);
    await shot(page, `${size}_2_turned.png`);
    if (finger) await touch("touchEnd", null);
    else await page.mouse.up();
    const gaps = await readGaps(page);
    const after = await until(page, () => {
      const g = window.brickworksGrab || {};
      return !g.grabbing && !g.swinging ? g : null;
    }, "let go", 60);
    say(`drag frames, at the box's own speed: the app's own work ${after.mean_ms} ms a frame on average, ${after.worst_ms} ms at worst, `
      + `over ${after.frames}; the page's frames ${gaps.median} ms median, ${gaps.mean} mean, ${gaps.worst} worst `
      + `(${gaps.frames} frames); its worst following ${after.worst_follow_ms} ms (${after.worst_follow_said}), `
      + `weighing ${after.worst_weigh_ms} ms; checking its way while the finger rested ${after.worst_pause_ms} ms `
      + `at worst, and let go ${after.worst_settle_ms} ms (by the page's clock: said, not judged)`);
    // Judged: the drag frames on a CPU, on average, all but the dearest:
    // the frame it takes hold in, which is once a drag. On the phone each
    // is counted [slow] times, as on a phone that much slower.
    const times = finger ? slow : 1;
    const frames = (traced || []).map(([cpu, ms]) => [cpu * times, ms * times]).sort((a, b) => a[0] - b[0]);
    const rest = frames.slice(0, -1);
    const mean = (n) => rest.reduce((sum, frame) => sum + frame[n], 0) / Math.max(rest.length, 1);
    const round = (ms) => Math.round(ms * 10) / 10;
    if (frames.length) {
      say(`drag frames on a CPU${times > 1 ? `, each counted ${times} times` : ""}: ${round(mean(0))} ms on average `
        + `over ${rest.length}, the dearest apart, ${round(frames[frames.length - 1][0])} ms (by the page's clock `
        + `${round(mean(1))} on average; ${JSON.stringify(traced.map(([cpu]) => round(cpu * times)))})`);
    }
    check(`the app's own work in a drag frame, on a CPU${times > 1 ? ` ${times} times slower` : ""}, stays under `
      + `${workLimit} ms on average (${rest.length ? `${round(mean(0))} ms` : "the drag was not traced"})`,
      rest.length > 0 && mean(0) < workLimit);

    // 3. Let go: kept for this visit, nothing written.
    const kept = await until(page, () => {
      const p = ((window.brickworksShare || {}).view || {}).play || {};
      return p.played && p.reset ? p : null;
    }, "Reset offered", 60).catch(() => null);
    check(`let go, Reset is offered (${kept ? kept.says : "not offered"})`, Boolean(kept));
    check("the store writes nothing", (await share(page)).read_only === true);
    await page.waitForTimeout(800);
    await shot(page, `${size}_3_let_go.png`);
    check("the link's model is as it was (asked for again: the same text)", (await fetched()) === served);

    // 4. Reset.
    const reset = await until(page, () => (window.brickworksControls || {}).view_reset || null,
      "Reset on the page", 30).catch(() => null);
    check(`Reset is inside the page (${reset ? `${reset.x}, ${reset.y}` : "not found"})`,
      Boolean(reset) && reset.x >= 0 && reset.x <= width && reset.y >= 0 && reset.y <= height);
    // The pill at its widest, Reset in it, clear of the view cube.
    const placed = await controls(page);
    const wide = placed.view_play;
    const pillRight = wide ? wide.x + wide.w / 2 : Infinity;
    const clear = clearOfCube(placed, pillRight, finger);
    check(`the pill (to ${Math.round(pillRight)}) is clear of the view cube (${clear.said})`, Boolean(wide) && clear.ok);
    if (reset) {
      if (finger) await page.touchscreen.tap(reset.x, reset.y);
      else await page.mouse.click(reset.x, reset.y);
    }
    const back = await until(page, () => {
      const p = ((window.brickworksShare || {}).view || {}).play || {};
      return !p.played && !p.reset ? p : null;
    }, "put back", 60).catch(() => null);
    check(`Reset puts it back as it was built: "${back ? back.says : "not put back"}"`, Boolean(back));
    await page.waitForTimeout(800);
    await shot(page, `${size}_4_reset.png`);
    await context.close();
  }

  // The house, with motions of its own.
  if (houseId) {
    for (const size of wanted) await houseLink(size, SIZES[size]);
    for (const size of wanted) await housePlaying(size, SIZES[size]);
    if (housePublished) await housePage();
  } else {
    say("no house with motions served (--publish, or --house with serve.py), so its buttons are not tried");
  }
  // The gallery's page, its list played.
  for (const size of wanted) await galleryCards(size, SIZES[size]);
  // The gallery, on a deployment: its card says what moves, and Technic or
  // mechanism finds it.
  if (published) {
    if (published.moves === null || published.moves === undefined) {
      say("what moves was not kept: supabase/play.sql is not applied here, so the gallery is not asked");
    } else {
      check(`what moves was kept with it: ${JSON.stringify(published.moves)}`,
        JSON.stringify(published.moves) === JSON.stringify(["steering"]));
      const list = await fetch(`${site}/api/share?op=list&tests=1&technic=1&q=${encodeURIComponent("Play flow racer")}`,
        { headers }).then((r) => r.json()).catch(() => ({}));
      const card = (list.models || []).find((one) => one.id === id);
      check(`Technic or mechanism finds it, its card saying ${JSON.stringify(card ? card.moves : null)}`,
        Boolean(card) && (card.moves || []).includes("steering"));
    }
  }
  check(`no script errors (${errors.length})`, errors.length === 0);
  for (const e of errors.slice(0, 5)) console.log(`        ${e}`);
} catch (trouble) {
  check(`the flow ran: ${String(trouble.stack || trouble).split("\n").slice(0, 3).join(" | ")}`, false);
} finally {
  await browser.close();
  if (probe) {
    for (const one of [id, houseId].filter(Boolean)) {
      await fetch(`${site}/api/share?op=unpublish&id=${one}`, { method: "POST",
        headers: { ...headers, authorization: `Bearer ${token}` } }).catch(() => {});
    }
    check(`the probe account deleted, and its link with it (${probe})`, await deleteAccount(probe));
  }
}
writeFileSync(path.join(out, "play.json"), JSON.stringify({ failed }, null, 1));
console.log(failed ? `\n${failed} FAILED`
  : "\na shared model's steering turns by its wheel, by mouse and by finger, its motions play by their buttons, "
    + "and Reset puts it back");
process.exit(failed ? 1 : 0);
