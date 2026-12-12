// Does a big design keep the page alive? Drives one in a real browser and
// times the page while it happens.
//
//   set -a; . ./.env; set +a
//   node tools/web/freeze_check.mjs --dir=build/web            a local export, served here
//   BW_BYPASS=… node tools/web/freeze_check.mjs --url=<preview>/app
//
// The owner asked the assistant for a Falcon Heavy on the web app and it
// "damn near froze my computer". The design is in
// src/dev/fixtures/falcon_heavy.json: the 4,252 parts it came to, read off
// their tab. This plays Claude's part over the connector, as claude.ai does
// (connector_flow.mjs has how), and makes the calls a design makes with it —
// check it, submit it, read it back, look at it, edit it, review it — and
// for each one measures, in the page:
//
//   - long tasks (PerformanceObserver "longtask"): the main thread busy over
//     50 ms, with nothing else able to run, input included;
//   - the longest gap between frames, which is how long the canvas froze;
//   - how long a mouse move over the canvas took to be handled, every 250 ms
//     while the call runs: that is the page being unresponsive, as a person
//     feels it;
//   - the bricks, batches and triangles BrickWorld reports, and the memory:
//     the engine's WebAssembly heap and the JavaScript heap.
//
// --calls=FILE replays a design's calls instead ([{name, input}], as
// pulled from a Claude Code session log).
//
// --watch (with .env's SUPABASE_URL and SUPABASE_SECRET_KEY): the tab's
// word to the relay (relay_tabs.seen_at), read every half second. The page
// says it is alive every ten seconds from its main thread, and the relay
// takes a tab silent 45 s for one that has stopped: a frame held that long
// is a tab Claude is told is gone. The Charger's design (bigedit,
// 2026-11-06) held the page's thread for its shapes. Said: the longest the
// tab went without a word, how old its word was as each answer came back,
// and what each job said it was doing when asked. Fails on a silence of
// --silence ms (15000) or more, or an answer saying the tab has closed or
// has not answered.
// --hide: out of view for the calls, as a browser puts a tab out of view
// (document.hidden, its frames stopped), once the connector is on: the app
// then runs on the frames its page makes (ClaudeConnector._watch_the_page).
//
// Passes when no frame of the app's own work is over --budget ms (default
// 500) and every call is answered. 500 because the browser here is niced,
// shares 24 cores with several projects and draws in software, and runs
// the same scripts four to eight times slower than the desktop app, whose
// own probe (src/dev/freeze_probe.gd) holds 200 ms on a GPU and measures
// 130 at most. Tighten it with --budget on a quiet machine. A build from before the app timed its
// own frames is judged by its longest task instead (--task-budget, 10 s). The app's own work is timed by the app,
// from a frame's start to its drawing (Main._watch_own_frames), because a
// browser here draws in software, on SwiftShader: an idle page's every frame
// is a long task of half a second or more, so long tasks and input delay are
// printed, against the idle page's, and judged by eye. Costs nothing: no
// model is called.
import { clickStill, controlsWith, launch, openColumnFor, withJobs } from "./browser.mjs";
import { appendFileSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { createHash } from "node:crypto";
import { spawn } from "node:child_process";
import { createServer } from "node:net";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const out = args.out || "shots/freeze";
mkdirSync(out, { recursive: true });
const budget = Number(args.budget || 500);
// For a build from before the app timed its own frames, which has nothing
// else to be judged by: the longest task, drawing and all.
const taskBudget = Number(args["task-budget"] || 10000);
const bypass = process.env.BW_BYPASS || "";
const silenceBudget = Number(args.silence || 15000);

// A port nobody is using, for a local export.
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

function falconCalls() {
  const design = JSON.parse(readFileSync(new URL("../../src/dev/fixtures/falcon_heavy.json", import.meta.url)));
  const bricks = design.bricks.map(([part, color, x, y, z, face, rot]) =>
    (face === "up" ? { part, color, x, y, z, rot } : { part, color, x, y, z, face, rot }));
  const input = { name: design.name, description: "a large design", bricks };
  return [
    { name: "clear_model", input: {} },
    { name: "check_design", input },
    { name: "submit_design", input },
    { name: "look_at_model", input: {} },
    { name: "view_model", input: { from: "corner" } },
    // Recolour the first brick look_at_model listed: a one-brick change.
    { name: "edit_model", input: { recolor: [{ bricks: ["first listed"], color: 4 }] } },
    { name: "review_model", input: {} },
    // And submitted onto a bare baseplate with nothing checked first, so all
    // 4,242 parts go up in the build animation.
    { name: "clear_model", input: {} },
    { name: "submit_design", input },
  ];
}
const calls = args.calls ? JSON.parse(readFileSync(args.calls)) : falconCalls();

const browser = await launch({ quiet: true });
const context = await browser.newContext({ viewport: { width: 1280, height: 860 } });
await context.grantPermissions(["clipboard-read", "clipboard-write"], { origin: new URL(url).origin });
// What the page does, recorded in the page, from before the engine starts.
await context.addInitScript(() => {
  const perf = { longtasks: [], gaps: [], frames: 0, mems: [] };
  window.brickworksPerf = perf;
  new PerformanceObserver((list) => {
    for (const e of list.getEntries()) perf.longtasks.push([e.startTime, e.duration]);
  }).observe({ type: "longtask", buffered: true });
  let last = 0;
  const tick = (t) => {
    if (last && t - last > 50) perf.gaps.push([last, t - last]);
    last = t;
    perf.frames += 1;
    requestAnimationFrame(tick);
  };
  requestAnimationFrame(tick);
  // The engine's heap is a WebAssembly.Memory; keep hold of it to read its size.
  const Real = WebAssembly.Memory;
  const Kept = function (descriptor) { const m = new Real(descriptor); perf.mems.push(m); return m; };
  Kept.prototype = Real.prototype;
  WebAssembly.Memory = Kept;
});
// Out of view as a browser puts a tab out of view: its frames held
// (hidden_start_flow.mjs has why this way).
await context.addInitScript(() => {
  const real = window.requestAnimationFrame.bind(window);
  const frames = { stopped: false, held: [] };
  window.brickworksTestFrames = frames;
  window.requestAnimationFrame = (callback) => {
    if (frames.stopped) { frames.held.push(callback); return 0; }
    return real(callback);
  };
  window.__see = (hidden) => {
    Object.defineProperty(document, "hidden", { value: hidden, configurable: true });
    Object.defineProperty(document, "visibilityState", { value: hidden ? "hidden" : "visible", configurable: true });
    frames.stopped = hidden;
    document.dispatchEvent(new Event("visibilitychange"));
    if (!hidden) frames.held.splice(0).forEach((f) => window.requestAnimationFrame(f));
  };
});
const page = await context.newPage();
// What the app printed, with when: its own account of where the time went.
// Written as it comes, so a run that is cut off still leaves it.
const started = Date.now();
writeFileSync(`${out}/console.log`, "");
page.on("console", (m) => appendFileSync(`${out}/console.log`,
  `${((Date.now() - started) / 1000).toFixed(1)}s ${m.text()}\n`));
const first = bypass
  ? `${url}${url.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`
  : url;
await page.goto(first, { waitUntil: "domcontentloaded", timeout: 120000 });

async function control(name, minutes = 5) {
  for (let tries = 0; tries < minutes * 120; tries++) {
    const where = await page.evaluate((n) => (window.brickworksControls || {})[n], name);
    if (where) return where;
    await page.waitForTimeout(500);
  }
  await page.screenshot({ path: `${out}/never_showed_${name}.png` }).catch(() => {});
  throw new Error(`the app never showed "${name}"; see ${out}/never_showed_${name}.png`);
}
const click = (name) => clickStill(page, name, { find: control });

// The private address, which this script can call as Claude would: folded
// away under "Private address" since one-click connect (2026-10-11), whose
// own address wants Claude's sign-in. A build before that has only the one
// button, and its address is the private one.
await control("view");
// In a laptop's window the assistant's column starts folded.
await openColumnFor(page, "connector_private");
// Waited for: a control is told to the page only once it has stayed where it
// is drawn (Main._page_places), a second or so after its column opens.
if ((await controlsWith(page, ["connector_private"])).connector_private) {
  await click("connector_private");
  await page.waitForTimeout(1500);
  await click("claude_here");
  await page.waitForTimeout(3000);
  await click("connector_private_copy");
} else {
  await click("connect_claude");
  await page.waitForTimeout(3000);
  await click("connector_copy");
}
await page.waitForTimeout(1500);
const address = await page.evaluate(() => navigator.clipboard.readText());
if (!address.includes("/api/mcp")) {
  console.log(`FAIL  no connector address on the clipboard: ${address.slice(0, 80)}`);
  await browser.close();
  stop(1);
}
const view = await control("view");

// The tab's word to the relay, as the relay reads it (stateOf).
const watch = { seen: [], longest: 0, at: "", reads: 0, failed: 0 };
let watching = null;
async function seenAt() {
  const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
  const key = process.env.SUPABASE_SECRET_KEY || "";
  const channel = createHash("sha256").update(new URL(address).searchParams.get("t") || "").digest("hex");
  try {
    const rows = await (await fetch(`${base}/rest/v1/relay_tabs?channel=eq.${channel}&select=seen_at`,
      { headers: { apikey: key, authorization: `Bearer ${key}` } })).json();
    watch.reads += 1;
    return rows[0] && rows[0].seen_at ? Date.parse(rows[0].seen_at) : null;
  } catch {
    watch.failed += 1;
    return null;
  }
}
if (args.watch) {
  if (!process.env.SUPABASE_URL || !process.env.SUPABASE_SECRET_KEY) {
    console.log("FAIL  --watch needs SUPABASE_URL and SUPABASE_SECRET_KEY (set -a; . ./.env; set +a)");
    await browser.close();
    stop(1);
  }
  watching = setInterval(async () => {
    const seen = await seenAt();
    if (seen === null) return;
    const last = watch.seen[watch.seen.length - 1];
    if (last === undefined || seen !== last) watch.seen.push(seen);
    const quiet = Date.now() - seen;
    if (quiet > watch.longest) { watch.longest = quiet; watch.at = `${((Date.now() - started) / 1000).toFixed(0)} s in`; }
  }, 500);
}

let sent = 0;
// Calls as a session makes them: a job followed to its answer, and a call
// turned away while one runs made again after it.
const claude = withJobs(send);
// Per call: what each asking of its job said it was doing, and how old the
// tab's last word was as each answer came back (--watch).
let heard = { progress: [], ages: [] };
async function send(method, params) {
  const answer = await sent_(method, params);
  const text = (answer?.result?.content || []).map((c) => c.text || "").join(" ");
  const going = /is still going, (\d+) s in[^:]*: (.*?) Call job/s.exec(text);
  if (going) heard.progress.push(`${going[1]} s: ${going[2].trim().slice(0, 80)}`);
  if (watching && method === "tools/call") {
    const seen = await seenAt();
    if (seen !== null) heard.ages.push(Math.round((Date.now() - seen) / 100) / 10);
  }
  return answer;
}
async function sent_(method, params) {
  sent += 1;
  const headers = { "content-type": "application/json", accept: "application/json, text/event-stream" };
  if (bypass) headers["x-vercel-protection-bypass"] = bypass;
  const answer = await fetch(address, {
    method: "POST", headers,
    body: JSON.stringify({ jsonrpc: "2.0", id: sent, method, params }),
  });
  return answer.json();
}
await claude("initialize", { protocolVersion: "2025-06-18", capabilities: {}, clientInfo: { name: "freeze_check", version: "1" } });
await claude("tools/list", {});

const now = () => page.evaluate(() => performance.now());
// How the page is doing, read in one go.
const state = () => page.evaluate(() => {
  const s = window.brickworksState || {};
  const p = window.brickworksPerf;
  const wasm = p.mems.reduce((a, m) => a + m.buffer.byteLength, 0);
  const js = performance.memory ? performance.memory.usedJSHeapSize : 0;
  return { bricks: s.bricks, batches: s.batches, triangles: s.triangles, wasm, js,
    frames: p.frames, now: s.now || 0, slow: s.slow || [], playing: !!s.playing };
});
// The app's own slow frames since engine tick [from]: its work, not drawing,
// and apart from it the longest wait for a picture to be read back.
const own = (slow, from) => {
  const since = slow.filter(([t]) => t >= from);
  const worst = since.reduce((a, b) => (b[1] > (a ? a[1] : -1) ? b : a), null);
  return { ownLongest: worst ? worst[1] : 0, ownSlow: since.length,
    pictureWait: Math.max(0, ...since.map(([, , gpu]) => gpu || 0)),
    ownDoing: worst ? String(worst[3] || "") : "" };
};
const window_ = (from, to) => page.evaluate(([a, b]) => {
  const p = window.brickworksPerf;
  const tasks = p.longtasks.filter(([t]) => t >= a && t <= b);
  const gaps = p.gaps.filter(([t]) => t >= a && t <= b);
  const sorted = tasks.map(([, d]) => d).sort((x, y) => x - y);
  return {
    longest: Math.max(0, ...sorted),
    busy: sorted.reduce((s, d) => s + d, 0),
    count: tasks.length,
    median: sorted.length ? sorted[sorted.length >> 1] : 0,
    frozen: Math.max(0, ...gaps.map(([, d]) => d)),
    span: b - a,
  };
}, [from, to]);

// A person's pointer over the model, moved every 250 ms while a call runs:
// how long each move takes to be handled is how long the page ignored them.
let poking = false;
let worstInput = 0;
async function poke() {
  let n = 0;
  while (poking) {
    n += 1;
    const t0 = Date.now();
    await page.mouse.move(view.x + (n % 2 ? 40 : -40), view.y + 30).catch(() => {});
    worstInput = Math.max(worstInput, Date.now() - t0);
    await new Promise((done) => setTimeout(done, 250));
  }
}

// Quiet: no build animation playing and three seconds without a slow frame
// of the app's own. Up to two minutes. Not "no long task": drawn in
// software, an idle page's every frame is one.
async function settle() {
  const start = Date.now();
  while (Date.now() - start < 120000) {
    await page.waitForTimeout(1000);
    const s = await state();
    const recent = s.slow.filter(([t]) => t >= s.now - 3000);
    if (!s.playing && recent.length === 0 && Date.now() - start > 3000) return;
  }
}

const rows = [];
let firstListed = 0;
let failures = 0;
await settle();
const before = await state();
console.log(`page up: ${before.bricks} bricks, wasm ${(before.wasm / 1048576).toFixed(0)} MB, js ${(before.js / 1048576).toFixed(0)} MB`);
// What the page costs doing nothing, to read the rest against.
const idleFrom = await now();
const idleFrames = before.frames;
await page.waitForTimeout(10000);
const idle = await window_(idleFrom, await now());
const idleRate = ((await state()).frames - idleFrames) / (idle.span / 1000);
console.log(`idle: ${idleRate.toFixed(1)} frames a second, ${idle.count} long tasks in ${(idle.span / 1000).toFixed(0)} s, the longest ${idle.longest.toFixed(0)} ms, median ${idle.median.toFixed(0)} ms`);
if (args.hide) {
  await page.evaluate(() => window.__see(true));
  console.log("out of view from here: the page's own frames only");
}
console.log("     call              took  own frame  picture   longest task  busy (of)        frozen  input  | bricks batches triangles  wasm MB js MB");
for (const call of calls) {
  if (call.name === "save_model") continue;
  const engineFrom = (await state()).now;
  const from = await now();
  const t0 = Date.now();
  worstInput = 0;
  poking = !args.hide;
  const poking_ = poke();
  heard = { progress: [], ages: [] };
  const input = JSON.parse(JSON.stringify(call.input).replace('"first listed"', String(firstListed)));
  const answer = await claude("tools/call", { name: call.name, arguments: input });
  const took = Date.now() - t0;
  await settle();
  poking = false;
  await poking_;
  const to = await now();
  const w = await window_(from, to);
  const s = await state();
  const text = (answer.result?.content || []).map((c) => c.text || "").join(" ").replace(/\s+/g, " ");
  const listed = /#(\d+)\s/.exec(text);
  if (call.name === "look_at_model" && listed) firstListed = Number(listed[1]);
  const mine = own(s.slow, engineFrom);
  delete s.slow;
  const row = { call: call.name, took, ...mine, ...w, input: worstInput, ...s, said: text.slice(0, 70),
    progress: heard.progress, ages: heard.ages };
  rows.push(row);
  const unanswered = /did not answer|is not open|not connected|has closed|not answered for|No Brickworks tab/i.test(text);
  const timed = s.now > 0;
  const over = (timed ? mine.ownLongest > budget : w.longest > taskBudget) || unanswered;
  if (over) failures += 1;
  if (mine.ownDoing) console.log(`       (its longest own frame was during: ${mine.ownDoing.slice(0, 80)})`);
  if (heard.progress.length) console.log(`       its job said: ${heard.progress.join(" | ")}`);
  if (watching) console.log(`       the tab's word as each answer came: ${heard.ages.join(", ")} s old`);
  console.log(`${over ? "FAIL" : "ok  "} ${call.name.padEnd(14)} ${String(took).padStart(6)} ms ${String(mine.ownLongest).padStart(6)} ms ${String(mine.pictureWait).padStart(6)} ms ${w.longest.toFixed(0).padStart(7)} ms ${w.busy.toFixed(0).padStart(7)} (${(w.span / 1000).toFixed(0).padStart(3)} s) ${w.frozen.toFixed(0).padStart(7)} ${String(worstInput).padStart(6)}  | ${String(s.bricks).padStart(6)} ${String(s.batches ?? "?").padStart(7)} ${String(s.triangles ?? "?").padStart(9)} ${(s.wasm / 1048576).toFixed(0).padStart(7)} ${(s.js / 1048576).toFixed(0).padStart(5)}  ${text.slice(0, 50)}`);
}
if (watching) {
  clearInterval(watching);
  const silent = watch.longest >= silenceBudget;
  if (silent) failures += 1;
  console.log(`${silent ? "FAIL" : "ok  "} the tab's longest silence to the relay was ${(watch.longest / 1000).toFixed(1)} s`
    + ` (${watch.at}; ${watch.seen.length} words in ${watch.reads} reads), budget ${(silenceBudget / 1000).toFixed(0)} s;`
    + ` the relay takes 45 s for gone`);
}
await page.screenshot({ path: `${out}/after.png`, timeout: 120000 }).catch(() => {});
writeFileSync(`${out}/freeze.json`, JSON.stringify({ url, budget, idle, idleRate, hidden: Boolean(args.hide),
  watch: watching ? { longest_ms: watch.longest, at: watch.at, words: watch.seen.length } : null, rows }, null, 1));
await browser.close();
const longest = Math.max(...rows.map((r) => r.ownLongest));
const task = Math.max(...rows.map((r) => r.longest));
const slowest = Math.max(...rows.map((r) => r.input));
const timed = rows.some((r) => r.now > 0);
const judged = timed
  ? `the app's longest frame was ${longest} ms (budget ${budget})`
  : `this build does not time its own frames, so by the longest task: ${task.toFixed(0)} ms (budget ${taskBudget})`;
console.log(failures
  ? `${failures} call(s) over budget or unanswered: ${judged}; the longest task ${task.toFixed(0)} ms and the slowest input ${slowest} ms, against ${idle.longest.toFixed(0)} ms idle`
  : `the page stayed alive: ${judged}; the longest task ${task.toFixed(0)} ms and the slowest input ${slowest} ms, against ${idle.longest.toFixed(0)} ms idle`);
stop(failures ? 1 : 0);
