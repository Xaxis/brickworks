// When Claude says a design is done, how long until the model is on the
// screen? Plays Claude's part over the connector in a real browser and times
// it, from submit_design's answer to the last brick drawn and the page idle.
//
//   set -a; . ./.env; set +a
//   node tools/web/arrival_check.mjs --dir=build/web          a local export, served here
//   BW_BYPASS=… node tools/web/arrival_check.mjs --url=<preview>/app
//
// The owner, 2026-10-11: "things are building but the rendering after Claude
// reports being done is EXTREMELY SLOW". Claude designs from claude.ai with
// the Brickworks tab out of view, says it is done, and only then does the
// model come up in the tab, slowly. So each case is run twice:
//
//   shown   the tab in view throughout;
//   hidden  out of view from before the check until --wait ms (5 s: Claude
//           writing its reply) after submit_design answers, then shown.
//
// and timed from the moment the tab is in view with the design built:
//
//   drawn   the first frame from which every frame asks WebGL to draw what
//           the last one does, to within 1%: every brick is on the screen;
//   idle    the end of the last frame with over 100 ms of the engine's own
//           work.
//
// Each frame is timed in the page, from the engine's frame callback, less
// the time spent inside WebGL calls: drawn in software (SwiftShader) a frame
// waits a second or more on the rasteriser there, which a graphics card does
// in milliseconds, and that is not the app's work. So this reads the same on
// a build from before the app timed itself. A tab out of view is made the
// way connector_flow.mjs makes it: document.hidden, and the browser's frames
// stopped, because a browser driven from here never hides a page itself, not
// even behind another tab. The designs are the owner's Falcon Heavy
// (src/dev/fixtures/falcon_heavy.json) and its lowest 300 and 2,000 parts.
// Every case is a fresh page, so no part is cached from the case before.
// --flow=submit submits with no check first, so every brick is new to it.
//
// Passes when every case is drawn within three frames of being in view, on
// no more than --budget ms (2,000) of the engine's own work, and the app
// never says the model is still going up (its build animation) once the
// tab is in view with the answer given. Costs nothing: no model is called.
import { launch, openColumnFor, START_MS, withJobs } from "./browser.mjs";
import { appendFileSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { spawn } from "node:child_process";
import { createServer } from "node:net";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const out = args.out || "shots/arrival";
mkdirSync(out, { recursive: true });
const budget = Number(args.budget || 2000);
const wait = Number(args.wait || 5000);
const quiet = Number(args.quiet || 3000);
const longest = Number(args.longest || 600000);
const sizes = String(args.sizes || "300,2000,4242").split(",").map(Number);
const modes = String(args.modes || "shown,hidden").split(",");
// "check": check_design and then submit_design of the same design, as a
// design ends; the check puts the model down and the submit keeps it.
// "submit": submit_design alone onto the bare baseplate, so every brick of it
// is new when it is built.
const flow = String(args.flow || "check");
const bypass = process.env.BW_BYPASS || "";

async function freePort() {
  return new Promise((done) => {
    const s = createServer();
    s.listen(0, "127.0.0.1", () => { const { port } = s.address(); s.close(() => done(port)); });
  });
}

let server = null;
let url = args.url;
if (!url) {
  const dir = args.dir || "build/web";
  const port = await freePort();
  server = spawn("node", ["tools/web/relay_server.mjs", String(port), `--static=${dir}`],
    { stdio: ["ignore", "pipe", "inherit"] });
  await new Promise((done) => server.stdout.once("data", done));
  url = `http://127.0.0.1:${port}/`;
}
const stop = (code) => { if (server) server.kill(); process.exit(code); };

// The Falcon's lowest [size] parts, the way they stand: a smaller design
// that is still the owner's, and still stands.
const falcon = JSON.parse(readFileSync(new URL("../../src/dev/fixtures/falcon_heavy.json", import.meta.url)));
function design(size) {
  const rows = falcon.bricks.map((row, n) => [row, n])
    .sort((a, b) => a[0][3] - b[0][3] || a[1] - b[1]).slice(0, size).map(([row]) => row);
  const bricks = rows.map(([part, color, x, y, z, face, rot]) =>
    (face === "up" ? { part, color, x, y, z, rot } : { part, color, x, y, z, face, rot }));
  return { name: `${falcon.name} (${bricks.length})`, description: "a large design", bricks };
}

// A frame that drew, cleared or copied into the window's own picture. One
// that drew only off screen leaves the window as it was: Render's set made
// ready once nobody has used the window for 3 s (StudioRender.warm_up) draws
// viewports eight pixels square, alone, the window's own drawing left out
// (since 2026-10-20). Counted as the model's frames, those few draws read as
// a model of 0 or 1 instances arriving after it, and failed m145's preview
// once and m146's four times of six (2026-10-22).
const inWindow = ([, , , , , , , window]) => window;

// In the page before anything else runs: every engine frame timed, with the
// instances it asked WebGL to draw; long tasks; and a gate on the browser's
// frames for a tab out of view.
function instrument() {
  const perf = { frames: [], longtasks: [], cur: null, changes: [], lastEach: "" };
  window.brickworksPerf = perf;
  new PerformanceObserver((list) => {
    for (const e of list.getEntries()) perf.longtasks.push([e.startTime, e.duration]);
  }).observe({ type: "longtask", buffered: true });
  const real = window.requestAnimationFrame.bind(window);
  const gate = { stopped: false, held: [] };
  window.brickworksTestFrames = gate;
  const browserFrame = (callback) => {
    if (gate.stopped) { gate.held.push(callback); return 0; }
    return real(callback);
  };
  // Whatever the page puts in place of requestAnimationFrame (the connector
  // does, to keep the app running out of view) is kept and called; what the
  // engine hands it is timed, once however many hands it passes through.
  const timed = (callback) => (time) => {
    if (perf.cur) { callback(time); return; }
    const frame = { t0: performance.now(), instances: 0, draws: 0, gl: 0, worst: 0, worstCall: "", each: [], window: false };
    perf.cur = frame;
    try { callback(time); } finally {
      perf.cur = null;
      const ms = performance.now() - frame.t0;
      // [start, length, the engine's own part of it, instances, draws, the
      // slowest WebGL call and how long it took, whether any of it reached
      // the window]
      perf.frames.push([frame.t0, ms, ms - frame.gl, frame.instances, frame.draws,
        frame.worstCall, frame.worst, frame.window]);
      // And, when what is drawn changed, each instanced draw's count: which
      // draws a change was in.
      const each = frame.each.join(",");
      if (each !== perf.lastEach) { perf.changes.push([frame.t0, each]); perf.lastEach = each; }
    }
  };
  let inner = browserFrame;
  Object.defineProperty(window, "requestAnimationFrame", {
    configurable: true,
    get() { const at = inner; return (callback) => at(timed(callback)); },
    set(f) { inner = f; },
  });
  // Time spent inside WebGL, taken off the frame to leave the engine's own
  // work. Drawn in software (SwiftShader), the page waits on the rasteriser
  // inside these calls for a second or more a frame however little the app
  // did; on a graphics card that is a few milliseconds.
  const gl = WebGL2RenderingContext.prototype;
  // Whether a call goes into the window's own picture rather than a
  // viewport's off screen (outline_check.mjs): asked of the WebGL the page
  // had before any of it was wrapped.
  const getParameter = gl.getParameter;
  const toWindow = (context) => getParameter.call(context, context.DRAW_FRAMEBUFFER_BINDING) === null;
  for (const name of Object.getOwnPropertyNames(gl)) {
    const d = Object.getOwnPropertyDescriptor(gl, name);
    if (!d || typeof d.value !== "function" || name === "constructor") continue;
    const was = d.value;
    const instanced = name === "drawElementsInstanced" || name === "drawArraysInstanced";
    const draw = instanced || name === "drawElements" || name === "drawArrays";
    const shows = draw || name === "clear" || name === "blitFramebuffer";
    gl[name] = function (...a) {
      const f = perf.cur;
      if (!f) return was.apply(this, a);
      if (draw) {
        f.draws += 1;
        if (instanced) { f.instances += a[a.length - 1]; f.each.push(a[a.length - 1]); }
      }
      const t0 = performance.now();
      try {
        if (shows && !f.window && toWindow(this)) f.window = true;
        return was.apply(this, a);
      } finally {
        const took = performance.now() - t0;
        f.gl += took;
        if (took > f.worst) { f.worst = took; f.worstCall = name; }
      }
    };
  }
}

async function runCase(size, mode) {
  const tag = `${size}_${mode}${flow === "submit" ? "_submit" : ""}`;
  const browser = await launch({ quiet: true });
  const context = await browser.newContext({ viewport: { width: 1280, height: 860 } });
  await context.grantPermissions(["clipboard-read", "clipboard-write"], { origin: new URL(url).origin });
  await context.addInitScript(instrument);
  const page = await context.newPage();
  const started = Date.now();
  writeFileSync(`${out}/${tag}.console.log`, "");
  page.on("console", (m) => appendFileSync(`${out}/${tag}.console.log`,
    `${((Date.now() - started) / 1000).toFixed(1)}s ${m.text()}\n`));
  const first = bypass
    ? `${url}${url.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`
    : url;
  await page.goto(first, { waitUntil: "domcontentloaded", timeout: 120000 });

  const controls = () => page.evaluate(() => window.brickworksControls || {});
  async function control(names, within = START_MS) {
    for (let tries = 0; tries < within / 500; tries++) {
      const shown = await controls();
      for (const name of names) if (shown[name]) return [name, shown[name]];
      // In a laptop's window the assistant's column starts folded, and a
      // first visit has no assistant until it is turned on. Asked again
      // every five seconds: asked once, three seconds in, it went before the
      // app had come up on a loaded machine, did nothing, and the assistant
      // never showed (rel-m232 on live, 300 shown and 4242 hidden).
      if (tries % 10 === 6) await openColumnFor(page, names[0]);
      await page.waitForTimeout(500);
    }
    await page.screenshot({ path: `${out}/${tag}_never_showed.png` }).catch(() => {});
    throw new Error(`the app never showed ${names.join(" or ")}`);
  }
  // Connected by a private address, which this script can call as Claude
  // would. A build since one-click connect (2026-10-11) folds it away under
  // "Private address", beside a Connect Claude whose address wants Claude's
  // sign-in; a build before it has only the one button, and that address is
  // the private one.
  await control(["connect_claude", "connector_private"]);
  const offered = await controls();
  const way = offered.connector_private ? "connector_private" : "connect_claude";
  await page.mouse.click(offered[way].x, offered[way].y);
  await page.waitForTimeout(3000);
  if (way === "connector_private") {
    const [, here] = await control(["claude_here"]);
    await page.mouse.click(here.x, here.y);
    await page.waitForTimeout(3000);
  }
  const [, copy] = await control(["connector_copy", "connector_private_copy"]);
  await page.mouse.click(copy.x, copy.y);
  await page.waitForTimeout(1500);
  const address = await page.evaluate(() => navigator.clipboard.readText());
  if (!address.includes("/api/mcp")) throw new Error(`no connector address: ${address.slice(0, 80)}`);
  const view = (await control(["view"]))[1];

  let sent = 0;
  async function claude(method, params) {
    sent += 1;
    const headers = { "content-type": "application/json", accept: "application/json, text/event-stream" };
    if (bypass) headers["x-vercel-protection-bypass"] = bypass;
    const answer = await fetch(address, {
      method: "POST", headers, body: JSON.stringify({ jsonrpc: "2.0", id: sent, method, params }),
    });
    return answer.json();
  }
  const said = (answer) => (answer.result?.content || []).map((c) => c.text || "").join(" ").replace(/\s+/g, " ");
  // A call still going after 20 s answers with a job (src/net/tool_jobs.gd),
  // as the Falcon's check did on a loaded machine, and the submit after it
  // was refused as the app being busy. Followed as a session follows it.
  const jobs = withJobs(claude, { waits: Math.ceil(longest / 10000) });
  const tool = (name, args) => jobs("tools/call", { name, arguments: args });
  await claude("initialize", { protocolVersion: "2025-06-18", capabilities: {}, clientInfo: { name: "arrival_check", version: "1" } });
  await claude("tools/list", {});

  const now = () => page.evaluate(() => performance.now());
  const frames = (from) => page.evaluate((from) => window.brickworksPerf.frames.filter(([t]) => t >= from), from);
  const seeing = (hidden) => page.evaluate((hidden) => {
    Object.defineProperty(document, "hidden", { value: hidden, configurable: true });
    Object.defineProperty(document, "visibilityState", { value: hidden ? "hidden" : "visible", configurable: true });
    const gate = window.brickworksTestFrames;
    gate.stopped = hidden;
    document.dispatchEvent(new Event("visibilitychange"));
    if (!hidden) gate.held.splice(0).forEach((f) => window.requestAnimationFrame(f));
  }, hidden);
  // Settled: for [quiet] ms and three frames at least, the instances drawn a
  // frame unchanged and no frame with over 100 ms of the engine's own work,
  // and no animation the app says is playing; by [until] at the latest.
  // Three frames because drawn in software on a loaded machine a frame can
  // take three seconds, and three seconds of frames was then never three of
  // them. A case waited past the moment, 90 s after the last call, when the
  // assistant panel closes Claude's card; what was drawn changed a little
  // then, and read as the model arriving.
  // A frame that puts nothing in the window shows what the last one did
  // (see inWindow): the app draws only when something changed (IdleDraw,
  // 2026-10-11), so a page standing still draws nothing at all, and that is
  // settled too.
  async function settle(from, until) {
    while (Date.now() < until) {
      await page.waitForTimeout(1000);
      const f = await frames(from);
      if (f.length < 3) continue;
      const end = f[f.length - 1][0];
      let recent = f.filter(([t]) => t >= end - quiet);
      if (recent.length < 3) recent = f.slice(-3);
      if (end - from < quiet || recent.length < 3) continue;
      const drew = recent.filter(inWindow);
      const same = drew.every(([, , , n]) => n === drew[0][3]);
      const calm = recent.every(([, , own]) => own <= 100);
      const playing = await page.evaluate(() => !!(window.brickworksState || {}).playing);
      if (same && calm && !playing) return true;
    }
    return false;
  }

  await settle(await now(), Date.now() + 120000);
  // Asked until the tab itself answers: a fresh page's connector can take a
  // while to be the one the relay hands work to, and until then every call
  // comes back from the relay as "not open" in no time at all.
  for (let tries = 0; ; tries++) {
    const cleared = said(await claude("tools/call", { name: "clear_model", arguments: {} }));
    if (/baseplate/i.test(cleared)) break;
    if (tries >= 24) throw new Error(`the tab never answered: ${cleared.slice(0, 60)}`);
    await page.waitForTimeout(5000);
  }
  await settle(await now(), Date.now() + 120000);

  const input = design(size);
  const checkedAt = await now();
  if (mode === "hidden") { await seeing(true); await page.waitForTimeout(1000); }
  let t = Date.now();
  const checked = flow === "check"
    ? await tool("check_design", input) : {};
  const checkMs = Date.now() - t;
  t = Date.now();
  const submitted = await tool("submit_design", input);
  const submitMs = Date.now() - t;
  const answeredAt = await now();
  // The moment of showing taken before the tab is shown: the frames it was
  // holding run as it is, and the first of them is the first in view.
  if (mode === "hidden") await page.waitForTimeout(wait);
  const shownAt = await now();
  const shownWall = Date.now();
  if (mode === "hidden") await seeing(false);

  // The page asked something every 250 ms: how long the answer takes is how
  // long the page would have ignored a person. Not a pointer moved over the
  // model, which moves the held part's ghost and so changes what is drawn.
  // What it asks: whether the app says the model is still going up (the
  // build animation, brickworksState.playing). In view that is a model not
  // yet what the answer said, however few frames a slow machine drew of it:
  // 2.5 s of going up was two frames here in software, 150 on a graphics
  // card, so counted in frames it passed one run in three (2026-10-13).
  let poking = true;
  let worstInput = 0;
  let goingUp = false;
  const poker = (async () => {
    let n = 0;
    while (poking) {
      n += 1;
      const t0 = Date.now();
      if (await page.evaluate(() => !!(window.brickworksState || {}).playing).catch(() => false)) goingUp = true;
      worstInput = Math.max(worstInput, Date.now() - t0);
      await new Promise((done) => setTimeout(done, 250));
    }
  })();
  const settled = await settle(shownAt, shownWall + longest);
  poking = false;
  await poker;

  const f = await frames(checkedAt);
  const after = f.filter(([t0]) => t0 >= shownAt);
  // What is on the screen: what the last frame that put anything in the
  // window drew. A frame that draws nothing leaves the last one's picture
  // up, and the app draws only what changed (IdleDraw), so a tab in view all
  // along may draw nothing more once shown: what it drew before is what is
  // on the screen.
  const drawing = after.filter(inWindow);
  const before = f.filter(([t0]) => t0 < shownAt).filter(inWindow);
  const onScreen = before.length ? before[before.length - 1] : null;
  const final = drawing.length ? drawing[drawing.length - 1][3] : (onScreen ? onScreen[3] : 0);
  // Drawn: the first frame in view from which every frame that draws draws
  // what the last does, to within 1%, at the moment the engine had asked
  // for it (its start and its own work, not the rasteriser's). Within 1%
  // because the ground is laid wider under a design that outgrew it once it
  // is built, which moves a few plates a frame or two later; a step of the
  // build animation is eight bricks, a hundred instances and more.
  const near = (n) => Math.abs(n - final) <= final * 0.01;
  let drawnAt = null;
  let drawnFrame = null;
  for (let n = drawing.length - 1; n >= 0 && near(drawing[n][3]); n--) {
    drawnAt = drawing[n];
    drawnFrame = n + 1;
  }
  // Counted in frames that drew: drawn in software a frame of a big model is
  // seconds of rasterising that a graphics card does in milliseconds, so the
  // milliseconds are this machine's; the frames and the work are the app's.
  // Frame 0 is on the screen already as the tab is shown.
  const already = onScreen && near(onScreen[3]) && (drawnFrame === 1 || drawing.length === 0);
  if (already) drawnFrame = 0;
  const drawnMs = already ? 0 : drawnAt ? Math.round(drawnAt[0] + drawnAt[2] - shownAt) : null;
  const upTo = already ? 0 : drawnAt ? after.indexOf(drawnAt) + 1 : 0;
  const ownToDrawn = already || drawnAt
    ? Math.round(after.slice(0, upTo).reduce((sum, [, , own]) => sum + own, 0)) : null;
  // Idle: the end of the last frame in view with over 100 ms of own work.
  let idleMs = drawnMs;
  for (const [t0, , own] of after) if (own > 100) idleMs = Math.max(idleMs, Math.round(t0 + own - shownAt));
  const between = f.filter(([t0]) => t0 >= answeredAt && t0 < shownAt);
  const worstOwn = Math.max(0, ...after.map(([, , own]) => own));
  const tasks = await page.evaluate(([a]) => window.brickworksPerf.longtasks.filter(([t]) => t >= a), [shownAt]);
  const worstTask = Math.max(0, ...tasks.map(([, d]) => d));
  const state = await page.evaluate(() => window.brickworksState || {});
  await page.screenshot({ path: `${out}/${tag}.png`, timeout: 120000 }).catch(() => {});
  const changes = await page.evaluate((a) => window.brickworksPerf.changes.filter(([t]) => t >= a), checkedAt);
  writeFileSync(`${out}/${tag}.frames.json`, JSON.stringify({ checkedAt, answeredAt, shownAt, frames: f, tasks, changes }));
  await browser.close();
  return {
    size, mode, bricks: state.bricks, checkMs, submitMs, settled,
    drawnMs, drawnFrame, ownToDrawn, idleMs, instances: final, worstOwn: Math.round(worstOwn), worstTask: Math.round(worstTask),
    worstInput, goingUp, waitFrames: between.length,
    waitWork: Math.round(between.reduce((s, [, , own]) => s + own, 0)),
    // A job's last answer says which job it was before what was done.
    checkSaid: said(checked).replace(/Job \d+ \(\w+\) is done, after \d+ s: /, "").slice(0, 60),
    submitSaid: said(submitted).replace(/Job \d+ \(\w+\) is done, after \d+ s: /, "").slice(0, 60),
  };
}

const rows = [];
let failures = 0;
console.log("     size mode     check   submit |  drawn  (frame, own work)    idle  own frame   task  input | bricks instances  frames before shown (own work)");
for (const size of sizes) {
  for (const mode of modes) {
    // A page whose connector never comes up is tried again, twice: the test
    // account is shared with every other check on the machine, and a page
    // that came up with "Sign in to Brickworks again to connect Claude" was
    // nothing to do with how fast a model arrives.
    let row;
    for (let attempt = 1; ; attempt++) {
      try {
        row = await runCase(size, mode);
      } catch (trouble) {
        row = { size, mode, error: trouble.message };
      }
      if (!row.error || !/never answered/.test(row.error) || attempt >= 3) break;
      console.log(`     ${String(size).padStart(4)} ${mode.padEnd(6)} the tab never answered the connector; a fresh page`);
    }
    rows.push(row);
    writeFileSync(`${out}/arrival.json`, JSON.stringify({ url, budget, wait, rows }, null, 1));
    if (row.error) {
      failures += 1;
      console.log(`FAIL ${String(size).padStart(4)} ${mode.padEnd(6)} ${row.error}`);
      continue;
    }
    // Built, all of it: a submit the tab never saw passed once, in no time,
    // with the old model still standing.
    // Then within three frames of being in view (the ground laid wider
    // under a design that outgrew it is the second), on the app's own work.
    // And never still going up once answered (see goingUp above).
    // Every answer through the relay now opens on the tab it acted on
    // (api/mcp.js header, since 2026-10-13): what was done comes after it.
    const said = String(row.submitSaid || "").replace(/^Tab \S+, “[^”]*”\.(?: [^\n]*?tabs lists them\.)?\s*/, "");
    const built = /^Built/.test(said) && row.bricks === size;
    const over = !built || !row.settled || row.drawnFrame === null || row.drawnFrame > 3
      || row.ownToDrawn > budget || row.goingUp;
    if (over) failures += 1;
    const s = (ms) => (ms === null ? "never" : `${(ms / 1000).toFixed(1)} s`);
    console.log(`${over ? "FAIL" : "ok  "} ${String(size).padStart(4)} ${mode.padEnd(6)} ${s(row.checkMs).padStart(7)} ${s(row.submitMs).padStart(8)} | ${(row.settled ? s(row.drawnMs) : `>${s(longest)}`).padStart(7)} ${(row.settled ? `(${row.drawnFrame}, ${row.ownToDrawn} ms)` : "").padEnd(16)} ${(row.settled ? s(row.idleMs) : "-").padStart(8)} ${String(row.worstOwn).padStart(7)} ms ${String(row.worstTask).padStart(6)} ${String(row.worstInput).padStart(6)} | ${String(row.bricks).padStart(6)} ${String(row.instances).padStart(9)}  ${row.waitFrames} (${s(row.waitWork)})  ${row.submitSaid.slice(0, 40)}${row.goingUp ? "  STILL GOING UP after the answer" : ""}`);
  }
}
console.log(failures
  ? `${failures} case(s) not on the screen within 3 frames and ${budget} ms of the app's work of being in view`
  : `every design was on the screen within 3 frames and ${budget} ms of the app's work of being in view`);
stop(failures ? 1 : 0);
