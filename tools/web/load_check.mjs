// How long a first visit to /app waits, and for how many bytes.
//
//   set -a; . ./.env; set +a
//   node tools/web/load_check.mjs --url=<origin>/app [--bypass=…]
//     --profiles=broadband,slow   the networks (below); broadband alone by default
//     --runs=3                    cold loads of each, and the median said
//     --warm                      and a warm load after each cold one
//     --max-bytes=MB --max-interactive=S   the gate, on broadband's cold medians
//     --pick=ID [--max-pick=S]    then ID taken from the bin at once, timed to
//                                 its ghost over the model (each load's held)
//     --assistant                 the assistant shown (/app?assistant=on), and
//                                 interactive when its panel is usable, not the bin
//     --watch=S                   then S seconds more, and the page's longest stall
//                                 in them said: a compile put after the start
//                                 (Later) holds the window a person sees
//     --out=DIR                   each run's files and timeline as JSON
//     --inspector-frames          the engine's frames left as the inspector has
//                                 them, where each file the engine does not find
//                                 costs 60x a person's (instrument)
//     --trace=DIR                 a Chrome trace of each load (V8's CPU profile,
//                                 its GC, wasm and compile events) to DIR/LABEL.json;
//                                 tools/web/trace_window.py says where a stretch
//                                 of the page's clock went
//     --ratio=N                   the desktop's window at N device pixels a CSS
//                                 pixel (a 2x screen); each load also says its
//                                 frames of 50 ms or more in the 10 s after its
//                                 first frame (--watch keeps the page that long)
//     --phone                     a phone's window, 390 x 844 at 3x, by touch: a
//                                 phone keeps the bin behind a button, so the load
//                                 is timed to its first frame, not to the bin
//     --ua=STRING                 the browser says it is STRING (navigator.userAgent
//                                 and the requests' header): Edge's, to time what
//                                 Edge's word alone changes (edgestart)
//     --after=URL                 each cold load a return after a release: its
//                                 profile visits URL (relative to --url: another
//                                 build of the same deployment) to its goal first,
//                                 so what the two builds share is in its cache
//     --from=PATH                 each cold load comes from the site's page PATH
//                                 (/ the home, /m/<id> a model's), as a person's
//                                 does: the page read --from-wait S (8), the
//                                 pointer brought from the window's foot to its
//                                 first link into the studio (--from-link, a CSS
//                                 selector; Start building on the home) and held
//                                 there --hover MS (1000), then clicked. Timed
//                                 from the click: what the page fetched ahead of
//                                 it (web/studio-ahead.js, its data-studio-ahead
//                                 at the click is said) counts. --url must be the
//                                 origin's /app (tools/web/serve.py --site, or a
//                                 deployment)
//     --shots                     with --out, the window as the studio first
//                                 answers, DIR/<label>.png
//
// Each load then says what the start waited for, file by file (the start's
// files): the engine's script, its wasm and its pack, which the engine
// cannot start without; the data pack (the catalogue, the models, LDraw's
// tables), which Main waits for after its compile; the rest of the parts,
// which nothing waits for; and the rest. For each, its bytes as sent, when
// it was asked and when it came, and what of the wait was its own: the
// engine's files to the engine's banner, the data pack's to Main's "data".
//
// A local export (tools/export.sh web), sent and cached as the deployment
// sends it: without --cached every file is no-store, and a warm load timed
// a second first visit.
//
//   tools/web/serve.py build/web 9240 --parts assets/generated/parts --delay 0 \
//       --accounts --compressed --cached
//   node tools/web/load_check.mjs --url=http://127.0.0.1:9240/index.html --runs=3 --warm
//
// A visit is a fresh browser profile, so nothing is cached, signed in as
// the tests are (browser.mjs): the app shows a person nothing but its
// sign-in until they are. A profile on disk, not the incognito context a
// flow gets: that keeps its cache in memory, which holds no file over a
// few megabytes, so a warm load there fetched the 21 MB pack again. The network is held to a profile by Chromium's
// own throttling (Network.emulateNetworkConditions):
//
//   broadband   20 Mbps down, 5 up, 40 ms round trip
//   slow         5 Mbps down, 1 up, 100 ms
//   none         not held: a local export's start alone
//
// Each load is timed from the page's request, in the page's clock:
//
//   started      the engine's startGame resolved (the shell's #boot done);
//   shown        that screen gone, as painted: its fade (0.66 s of frames)
//                ended and the frame after it drawn, which waits for
//                whatever the app does in that frame. Until then a person
//                sees the page's own screen, however many frames were drawn
//                under it;
//   first frame  the first frame drawn to the window once the app is
//                running (its first window.brickworksState);
//   bin drawn    the first frame drawn once the app has told the page the
//                parts the bin lists first (brickworksState.found): the bin
//                on the screen;
//   interactive  the parts bin usable as a flow finds it: its search and
//                first tile told to the page (window.brickworksControls),
//                which waits for them to stay put a publish (Main), and the
//                parts it lists first; with --assistant, the assistant's
//                panel usable (ChatPanel): its brief, or for someone with no
//                Claude to design with yet its Connect Claude or key field
//                (the bin is folded beside it at this width);
//   net          when the last byte of the build's own files (the engine's
//                script, wasm and pack) arrived;
//   main thread  its CPU before interactive (Chrome's own ThreadTime),
//                which the box's load stretches too, if less than the wall
//                clock: one build's was 5.7 s at load 18-31 and 9.2 s at
//                33-43 (webstart9, 2026-11-09), so two builds are compared
//                at the same moments (start_abba.mjs); and its long tasks
//                by the page's clock; all threads, the engine's and the wasm
//                compiler's too (ProcessTime). The wall clock past the
//                network and the main thread is mostly the drawing, done
//                here in software (SwiftShader) on a shared box;
//   bytes        what came over the wire before interactive, as sent
//                (compressed), headers and all.
//
// Every file is listed with its size as sent, its encoding and its cache
// header. With --max-bytes or --max-interactive it is a gate: exit 1 when
// broadband's cold median is over either.
import { chromium } from "playwright";
import { SOFTWARE, START_MS, withAssistant } from "./browser.mjs";
import { canSignIn, signInContext } from "./session.mjs";
import { closeSync, mkdirSync, mkdtempSync, openSync, rmSync, writeFileSync, writeSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
if (!args.url) {
  console.error("load_check: --url=<origin>/app is required");
  process.exit(2);
}
const bypass = args.bypass && args.bypass !== true ? String(args.bypass) : (process.env.BW_BYPASS || "");
const assistant = Boolean(args.assistant);
const asStart = (u) => `${u}${u.includes("?") ? "&" : "?"}start`;
const asked = assistant ? withAssistant(String(args.url)) : args.stranger ? asStart(String(args.url)) : String(args.url);
const bypassed = (u) => (bypass
  ? `${u}${u.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`
  : u);
const url = bypassed(asked);
// --after: the build visited before each cold load, as a person who came
// before a release comes back after it (tools/web/place_build.py).
const before = args.after && args.after !== true ? new URL(String(args.after), String(args.url)).href : "";
// --from: the page each cold load comes from, read, hovered and clicked.
const fromPath = args.from && args.from !== true ? String(args.from) : "";
const fromWaitMs = Number(args["from-wait"] ?? 8) * 1000;
const hoverMs = Number(args.hover ?? 1000);
const fromLink = args["from-link"] && args["from-link"] !== true ? String(args["from-link"])
  : 'a.cta.start[href^="/app"], .model-page a[href^="/app"], a[href^="/app"]';
if (fromPath && new URL(String(args.url)).pathname !== "/app") {
  console.error("load_check: --from needs --url=<origin>/app, where the page's link goes");
  process.exit(2);
}
const shots = Boolean(args.shots);
// fast4g and cable are the two lines a stranger's first visit is timed on
// (speed1, 2026-12-11): Chrome's Fast 4G and a home's cable.
const PROFILES = {
  broadband: { down: 20, up: 5, rtt: 40 },
  slow: { down: 5, up: 1, rtt: 100 },
  fast4g: { down: 9, up: 1.5, rtt: 150 },
  cable: { down: 50, up: 10, rtt: 20 },
  none: null,
};
// --stranger: a first visit as a stranger makes it since BUILD FIRST: not
// signed in, the studio opened as a person's own start, and timed to the
// first frame a first part can be taken in: the Welcome's doors told to the
// page (its x puts a brick in hand), at a desk and on a phone alike.
// Otherwise the release's gate, as it has always been timed: the studio on
// the example car with the bin usable and a part picked from it, which a
// signed-in start covers with Welcome back. It asks for that start by name,
// the quiet start a check of something else asks for (window.brickworksCheck,
// as tools/web/browser.mjs's launch({ quiet: true }); Main.quiet_check): the
// app reads navigator.webdriver no more (personmode, 12-12).
// --member: a returning member as a person makes it: signed in, no quiet
// start, /app as it is, and timed to Welcome back up (the studio's first
// screen for somebody signed in, StudioStart: brickworksState.studio_start
// shown), at a desk and on a phone alike. With --warm the second load is
// the same profile's return, its files from the browser's cache (speed7).
const stranger = Boolean(args.stranger);
const member = !stranger && Boolean(args.member);
const profiles = String(args.profiles || "broadband").split(",");
for (const p of profiles) if (!(p in PROFILES)) { console.error(`load_check: no profile ${p}`); process.exit(2); }
const runs = Number(args.runs || 3);
const warm = Boolean(args.warm);
const out = args.out ? String(args.out) : "";
if (out) mkdirSync(out, { recursive: true });
const maxBytes = args["max-bytes"] ? Number(args["max-bytes"]) * 1e6 : 0;
const maxInteractive = args["max-interactive"] ? Number(args["max-interactive"]) * 1000 : 0;
// --pick=ID: once the bin is usable, the part ID taken from it as a person
// quick off the mark would, and timed from the click until its ghost is over
// the model; --max-pick=S holds the longest of those.
const pickId = args.pick && args.pick !== true ? String(args.pick) : "";
const maxPick = args["max-pick"] ? Number(args["max-pick"]) * 1000 : 0;
// --watch=S: S seconds watched after interactive, by the page's own
// heartbeat (a timer every 50 ms, from before anything runs): a feature
// compiled once the window is up holds the page as long as its compile,
// which interactive alone never sees (lazystart c6, 2026-11-03).
const watchMs = args.watch && args.watch !== true ? Number(args.watch) * 1000 : 0;
const traceDir = args.trace && args.trace !== true ? String(args.trace) : "";
// The engine's frames as a person's browser runs them (instrument), unless
// --inspector-frames: as Playwright's inspector would have them, which is
// how every load before lazycompile (2026-11-05) was timed.
const asPerson = !args["inspector-frames"];
if (traceDir) mkdirSync(traceDir, { recursive: true });
// --phone: a phone's window; its load ends at the first frame (the goal).
const phone = Boolean(args.phone);
// --ratio=N: the desktop's window at N device pixels a CSS pixel (a 2x
// screen), the app's theme then smoothed at that density (startcost).
const ratio = args.ratio && args.ratio !== true ? Number(args.ratio) : 1;
const WINDOW = {
  ...(phone ? { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true }
    : { viewport: { width: 1280, height: 800 }, deviceScaleFactor: ratio }),
  ...(args.ua && args.ua !== true ? { userAgent: String(args.ua) } : {}),
};
// The seconds after the first frame whose long tasks (the page's frames of
// 50 ms or more) are said: how the first seconds feel once something shows.
const FIRST_SECONDS = 10;
const goal = (m) => (phone && !stranger && !member ? m?.firstFrame : m?.interactive);
const goalSaid = stranger ? "the Welcome" : member ? "Welcome back" : phone ? "first frame" : "interactive";
// What a trace records: the page's tasks and console stamps (the page's
// clock is found from load_check's own), V8's sampled CPU profile of every
// thread (the engine's workers too), its GC, the wasm compiler's tiers.
const TRACED = ["-*", "devtools.timeline", "disabled-by-default-devtools.timeline", "toplevel", "blink.user_timing",
  "blink.console", "v8", "v8.execute", "disabled-by-default-v8.cpu_profiler", "v8.wasm", "disabled-by-default-v8.wasm.detailed",
  "disabled-by-default-v8.gc", "disabled-by-default-v8.compile"];

// In the page before anything of its own runs: long tasks, when the engine
// started, and each frame drawn to the window (a draw, clear or blit with
// no framebuffer of the app's bound) once the app has told the page it runs.
function instrument([watching, asPerson]) {
  const at = { started: 0, shown: 0, running: 0, firstFrame: 0, listed: 0, binDrawn: 0, longtasks: [], said: [], stalls: [] };
  window.__load = at;
  // With --watch, the page's heartbeat: each gap of over 100 ms between its
  // 50 ms ticks, [when it began, how long], on the page's clock.
  let beat = performance.now();
  if (watching) setInterval(() => {
    const now = performance.now();
    if (now - beat > 150 && at.stalls.length < 400) at.stalls.push([Math.round(beat), Math.round(now - beat - 50)]);
    beat = now;
  }, 50);
  // The browser's own, before the app's connector steers the page's frames.
  const frame = window.requestAnimationFrame.bind(window);
  // Each engine frame run as a promise reaction, so that it costs here what
  // it costs a person. A page Playwright drives has the inspector's Runtime
  // on, and V8 then records the stack at every throw a task's own code
  // catches; emscripten's file system throws at every path it does not
  // find, and the engine looks for a script's .gd and .gd.import beside its
  // tokens each time compiled code names a global class. A miss cost about
  // 300 us in a frame here and 5 us in a person's browser, and the grab's
  // first use (1,112 misses) read 0.7-0.9 s for their 0.4-0.5 (lazycompile,
  // 2026-11-05). In a promise reaction V8 makes no message of a caught
  // throw: a miss there costs 7 us here. --inspector-frames leaves the
  // frames as they were.
  if (asPerson) {
    window.requestAnimationFrame = (callback) => frame((time) => {
      Promise.resolve(time).then(callback).catch((e) => setTimeout(() => { throw e; }));
    });
  }
  // What the engine says as it starts (its banner, the renderer), timed.
  for (const kind of ["log", "warn", "error"]) {
    const was = console[kind].bind(console);
    console[kind] = (...a) => {
      if (at.said.length < 30) at.said.push([Math.round(performance.now()), String(a[0]).slice(0, 100)]);
      return was(...a);
    };
  }
  // Each shader the page compiles and each program it links, and how long it waited on their answers
  // (startfast, 2026-12-30): Godot's GLES3 builds a program the first time a draw binds one, and the page's
  // thread waits for the GPU process at each status asked. A count the box's load cannot move.
  at.gl = { compiles: 0, links: 0, wait: 0 };
  try {
    const gl = WebGL2RenderingContext.prototype;
    for (const [name, count] of [["compileShader", "compiles"], ["linkProgram", "links"]]) {
      const real = gl[name];
      gl[name] = function (...a) { at.gl[count] += 1; return real.apply(this, a); };
    }
    for (const name of ["getShaderParameter", "getProgramParameter"]) {
      const real = gl[name];
      gl[name] = function (...a) {
        const t = performance.now();
        try { return real.apply(this, a); } finally { at.gl.wait += performance.now() - t; }
      };
    }
  } catch {}
  console.timeStamp(`load_check zero ${performance.now()}`);
  try {
    new PerformanceObserver((list) => {
      for (const e of list.getEntries()) at.longtasks.push([e.startTime, e.duration]);
    }).observe({ type: "longtask", buffered: true });
  } catch {}
  let state;
  Object.defineProperty(window, "brickworksState", {
    configurable: true,
    get() { return state; },
    set(v) {
      if (!at.running) at.running = performance.now();
      if (!at.listed && v && Array.isArray(v.found) && v.found.length) at.listed = performance.now();
      state = v;
    },
  });
  const watchBoot = () => {
    const boot = document.getElementById("boot");
    if (!boot) return false;
    new MutationObserver(() => {
      if (!at.started && boot.classList.contains("done")) at.started = performance.now();
    }).observe(boot, { attributes: true, attributeFilter: ["class"] });
    // Its own fade, not its bar's (whose ends bubble up to it). A frame's
    // callbacks, the app's among them, run before it is painted; a task
    // queued in one runs once it has been.
    boot.addEventListener("transitionend", (e) => {
      if (e.target === boot && !at.shown) frame(() => setTimeout(() => { at.shown ||= performance.now(); }));
    });
    return true;
  };
  if (!watchBoot()) document.addEventListener("DOMContentLoaded", watchBoot);
  const getContext = HTMLCanvasElement.prototype.getContext;
  HTMLCanvasElement.prototype.getContext = function (kind, ...rest) {
    const gl = getContext.call(this, kind, ...rest);
    if (!gl || !/webgl/.test(String(kind)) || gl.__loadHooked) return gl;
    gl.__loadHooked = true;
    let bound = null;
    const bind = gl.bindFramebuffer.bind(gl);
    gl.bindFramebuffer = (target, fb) => {
      if (target === gl.FRAMEBUFFER || target === gl.DRAW_FRAMEBUFFER) bound = fb;
      return bind(target, fb);
    };
    for (const name of ["drawArrays", "drawElements", "drawArraysInstanced", "drawElementsInstanced", "blitFramebuffer"]) {
      const call = gl[name] && gl[name].bind(gl);
      if (!call) continue;
      gl[name] = (...a) => {
        if (bound === null) {
          if (!at.firstFrame && at.running) at.firstFrame = performance.now();
          if (!at.binDrawn && at.listed) at.binDrawn = performance.now();
        }
        return call(...a);
      };
    }
    return gl;
  };
}

const median = (xs) => {
  const s = xs.filter((x) => Number.isFinite(x)).sort((a, b) => a - b);
  if (!s.length) return NaN;
  return s.length % 2 ? s[(s.length - 1) / 2] : (s[s.length / 2 - 1] + s[s.length / 2]) / 2;
};
const sec = (ms) => (Number.isFinite(ms) ? (ms / 1000).toFixed(1) : "-");
const mb = (b) => (b / 1e6).toFixed(2);

// The renderer's CPU so far, from Chrome's own counters: the page's main
// thread (ThreadTime) and the whole process (ProcessTime, the engine's
// threads and the wasm compiler's too), in ms.
async function cpuNow(cdp) {
  try {
    const { metrics } = await cdp.send("Performance.getMetrics");
    const m = Object.fromEntries(metrics.map(({ name, value }) => [name, value]));
    return { main: (m.ThreadTime || 0) * 1000, all: (m.ProcessTime || 0) * 1000, tasks: (m.TaskDuration || 0) * 1000 };
  } catch {
    return { main: NaN, all: NaN, tasks: NaN };
  }
}

// The part [id] typed into the bin's search and its first tile clicked, as
// placing_flow.mjs takes one, the pointer then over the middle of the window
// (the model): ms on the page's clock from the click until the app holds it
// with its ghost drawn, which needs its geometry, and whether that was
// fetched from the store on its own.
async function pickFirst(page, id) {
  const now = () => page.evaluate(() => performance.now());
  const read = () => page.evaluate(() => ({ c: window.brickworksControls || {}, s: window.brickworksState || {} }));
  let { c } = await read();
  if (!c["part search"]) return { ms: NaN, why: "no part search" };
  await page.mouse.click(c["part search"].x, c["part search"].y);
  await page.keyboard.press("Control+a");
  await page.keyboard.type(id, { delay: 30 });
  for (let n = 0; n < 200; n++) {
    const { s } = await read();
    if (Array.isArray(s.found) && s.found[0] === id) break;
    await page.waitForTimeout(100);
  }
  // The tile is told once it has stayed put a publish.
  await page.waitForTimeout(1200);
  ({ c } = await read());
  if (!c["first part"]) return { ms: NaN, why: "no first part" };
  const view = page.viewportSize();
  const t0 = await now();
  await page.mouse.click(c["first part"].x, c["first part"].y);
  await page.mouse.move(Math.round(view.width / 2), Math.round(view.height / 2), { steps: 4 });
  for (let n = 0; n < 300; n++) {
    const got = await page.evaluate((want) => {
      const s = window.brickworksState || {};
      return String(s.held || "") === want && Array.isArray(s.ghost_pose) ? performance.now() : 0;
    }, id);
    if (got) return { ms: got - t0, at: t0 };
    await page.waitForTimeout(50);
  }
  return { ms: NaN, at: t0, why: "never held with a ghost" };
}

// The trace begun before the load ended and written to [path], with the
// page's own marks beside it ([extra], as DIR/LABEL.marks.json), streamed:
// a load's trace is a few hundred MB.
async function saveTrace(cdp, path, extra) {
  const complete = new Promise((resolve) => cdp.once("Tracing.tracingComplete", resolve));
  await cdp.send("Tracing.end");
  const { stream } = await complete;
  const out = openSync(path, "w");
  for (;;) {
    const { data, eof, base64Encoded } = await cdp.send("IO.read", { handle: stream, size: 1 << 22 });
    if (data) writeSync(out, base64Encoded ? Buffer.from(data, "base64") : data);
    if (eof) break;
  }
  closeSync(out);
  await cdp.send("IO.close", { handle: stream }).catch(() => {});
  writeFileSync(path.replace(/\.json$/, ".marks.json"), JSON.stringify(extra));
  console.log(`    trace: ${path}`);
}

// One load of [url] in [context]: what came and when, and the marks.
async function load(context, profile, label, at = url) {
  const page = await context.newPage();
  const cdp = await context.newCDPSession(page);
  await cdp.send("Network.enable");
  // The visit counter kept out (a check is not a visit) by blocking it, not
  // by answering it as the flows do (browser.mjs quietCounter): a route
  // turns the browser's cache off for the whole context.
  await cdp.send("Network.setBlockedURLs", { urls: ["*overlook.technology*"] });
  await cdp.send("Performance.enable", { timeDomain: "threadTicks" }).catch(() => {});
  const p = PROFILES[profile];
  if (p) {
    await cdp.send("Network.emulateNetworkConditions", {
      offline: false, latency: p.rtt,
      downloadThroughput: (p.down * 1e6) / 8, uploadThroughput: (p.up * 1e6) / 8,
    });
  }
  const requests = new Map();
  let zero = 0;
  // --from: the page come from's own requests are not the studio's; counted
  // again from the studio's document, after the click.
  let clicking = false;
  cdp.on("Network.requestWillBeSent", (e) => {
    if (clicking && e.type !== "Document") return;
    if (clicking) clicking = false;
    if (!zero && e.type === "Document") zero = e.timestamp;
    if (!requests.has(e.requestId)) requests.set(e.requestId, { url: e.request.url, start: e.timestamp, chunks: [] });
  });
  cdp.on("Network.responseReceived", (e) => {
    const r = requests.get(e.requestId);
    if (!r) return;
    const h = Object.fromEntries(Object.entries(e.response.headers || {}).map(([k, v]) => [k.toLowerCase(), v]));
    Object.assign(r, { status: e.response.status, encoding: h["content-encoding"] || "", cache: h["cache-control"] || "",
      type: h["content-type"] || "", cached: Boolean(e.response.fromDiskCache || e.response.fromPrefetchCache || e.response.fromServiceWorker),
      headers: e.response.encodedDataLength || 0 });
  });
  cdp.on("Network.dataReceived", (e) => {
    const r = requests.get(e.requestId);
    if (r) r.chunks.push([e.timestamp, e.encodedDataLength || 0]);
  });
  cdp.on("Network.loadingFinished", (e) => {
    const r = requests.get(e.requestId);
    if (r) Object.assign(r, { end: e.timestamp, bytes: e.encodedDataLength || 0 });
  });
  cdp.on("Network.loadingFailed", (e) => {
    const r = requests.get(e.requestId);
    if (r) Object.assign(r, { end: e.timestamp, failed: e.errorText || "failed", bytes: 0 });
  });
  // A worker's requests (the later parts, src/boot/shell.html) are not the
  // page's in Chrome's own protocol; Playwright reports them with the page's.
  const seen = [];
  page.on("requestfinished", (request) => {
    seen.push(Promise.all([request.sizes(), request.response()]).then(([sizes, response]) => ({
      url: request.url(), timing: request.timing(), headers: response ? response.headers() : {},
      bytes: sizes.responseBodySize + sizes.responseHeadersSize })).catch(() => null));
  });
  await page.addInitScript(instrument, [watchMs > 0, asPerson]);
  const errors = [];
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
  if (traceDir) {
    await cdp.send("Tracing.start", { transferMode: "ReturnAsStream", streamFormat: "json",
      traceConfig: { recordMode: "recordAsMuchAsPossible", includedCategories: TRACED } });
  }
  // --from: a cold load comes from a page of the site, by its link.
  let came = null;
  if (fromPath && label.startsWith("cold")) {
    const page0 = bypassed(new URL(fromPath, at).href);
    await page.goto(page0, { waitUntil: "load", timeout: 120000 });
    await page.waitForTimeout(fromWaitMs);
    const link = page.locator(fromLink).locator("visible=true").first();
    const box = await link.boundingBox({ timeout: 10000 });
    const view = page.viewportSize();
    const x = Math.round(box.x + box.width / 2);
    const y = Math.round(box.y + box.height / 2);
    await page.mouse.move(Math.round(view.width / 2), view.height - 10);
    await page.mouse.move(x, y, { steps: 12 });
    await page.waitForTimeout(hoverMs);
    const ahead = await page.evaluate(() => ({ state: document.documentElement.dataset.studioAhead || "",
      by: document.documentElement.dataset.studioAheadBy || "" })).catch(() => ({}));
    came = { from: page0.replace(/[?].*$/, ""), href: await link.getAttribute("href"), waited_ms: fromWaitMs, hover_ms: hoverMs, ahead };
    requests.clear();
    zero = 0;
    clicking = true;
    const where = new URL(at).pathname;
    await Promise.all([page.waitForURL((u) => u.pathname === where, { waitUntil: "commit", timeout: 120000 }), page.mouse.click(x, y)]);
  } else {
    await page.goto(at, { waitUntil: "commit", timeout: 120000 });
  }
  // Counted from the page's own process, which the navigation may have
  // changed: what it had spent as it began.
  const cpu0 = await cpuNow(cdp);
  let marks = null;
  let cpu1 = null;
  const deadline = Date.now() + START_MS;
  for (;;) {
    const now = await page.evaluate(() => {
      const c = window.brickworksControls || {};
      const s = window.brickworksState || {};
      return { at: { ...window.__load, boot: window.brickworksBoot || {}, later: window.brickworksLater || null,
        packs: window.brickworksPacks || null }, bin: Boolean(c["part search"] && c["first part"]),
        panel: ["brief", "connect_claude", "key_field"].some((name) => c[name]),
        welcome: Boolean(c.welcome_close),
        back: Boolean(s.studio_start && s.studio_start.shown),
        found: Array.isArray(s.found) ? s.found.length : 0, now: performance.now() };
    }).catch(() => null);
    if (now && stranger && now.welcome) { marks = { ...now.at, interactive: now.now }; cpu1 = await cpuNow(cdp); break; }
    if (now && member && now.back) { marks = { ...now.at, interactive: now.now }; cpu1 = await cpuNow(cdp); break; }
    if (member) { if (Date.now() > deadline) { marks = now ? { ...now.at, interactive: NaN } : null; break; } await page.waitForTimeout(100); continue; }
    if (now && phone && !stranger && now.at.firstFrame) { marks = { ...now.at, interactive: NaN }; cpu1 = await cpuNow(cdp); break; }
    if (now && !phone && !stranger && (assistant ? now.panel : now.bin && now.found > 0)) { marks = { ...now.at, interactive: now.now }; cpu1 = await cpuNow(cdp); break; }
    if (Date.now() > deadline) { marks = now ? { ...now.at, interactive: NaN } : null; break; }
    await page.waitForTimeout(100);
  }
  if (shots && out && marks) await page.screenshot({ path: join(out, `${label.replace(/\s+/g, "_")}.png`) }).catch(() => {});
  const navStart = await page.evaluate(() => performance.timeOrigin).catch(() => 0);
  const cpu = cpu1 ? cpu1.main - cpu0.main : NaN;
  const picked = pickId && Number.isFinite(marks?.interactive) ? await pickFirst(page, pickId).catch((e) => ({ ms: NaN, why: String(e).slice(0, 120) })) : null;
  // The page's own screen can come off after the window is usable (it lets
  // clicks through as it fades): waited for after the pick, not before it.
  if (marks && !marks.shown) {
    marks.shown = await page.waitForFunction(() => window.__load.shown, null, { polling: 100, timeout: 15000 })
      .then((shown) => shown.jsonValue()).catch(() => NaN);
  }
  // --watch: the seconds after it, and the page's stalls in them.
  let watched = null;
  if (watchMs && Number.isFinite(marks?.interactive)) {
    const left = marks.interactive + watchMs - (await page.evaluate(() => performance.now()).catch(() => 0));
    if (left > 0) await page.waitForTimeout(left);
    const stalls = await page.evaluate(() => window.__load.stalls).catch(() => []);
    // Those begun after it: the start's own last long task ends where it does.
    const after = stalls.filter(([t]) => t >= marks.interactive - 50 && t <= marks.interactive + watchMs);
    const worst = after.reduce((w, s) => (s[1] > w[1] ? s : w), [NaN, 0]);
    watched = { seconds: watchMs / 1000, worst: worst[1], at: worst[0], stalls: after };
    // The long tasks to now: the marks hold those to interactive only.
    marks.longtasks = await page.evaluate(() => window.__load.longtasks).catch(() => marks.longtasks);
  }
  // What the app loaded on first use (Later), by then: when and how long.
  const loaded = await page.evaluate(() => window.brickworksLoaded || null).catch(() => null);
  if (traceDir) {
    const { said = [], stalls = [] } = await page.evaluate(() => window.__load).catch(() => ({}));
    await saveTrace(cdp, join(traceDir, `${label.replace(/\s+/g, "_")}.json`),
      { label, marks: { ...marks, said, stalls, longtasks: undefined }, loaded });
  }
  const cpuAll = cpu1 ? cpu1.all - cpu0.all : NaN;
  // What came and ran before the load's goal: interactive, or a phone's first frame.
  const until = Number.isFinite(goal(marks)) ? goal(marks) : Infinity;
  const busy = (marks?.longtasks || []).filter(([t]) => t <= until).reduce((n, [, d]) => n + d, 0);
  // Request times to the page's clock: the document's request is its zero
  // within a few ms (the navigation's own start).
  const rel = (t) => (t - zero) * 1000;
  const files = [...requests.values()].filter((r) => !r.url.startsWith("data:")).map((r) => ({
    path: r.url.replace(/^https?:\/\/[^/]+/, "").replace(/[?#].*$/, ""), host: (r.url.match(/^https?:\/\/([^/]+)/) || [])[1] || "",
    status: r.status || 0, encoding: r.encoding || "", cache: r.cache || "", cached: Boolean(r.cached), type: r.type || "",
    bytes: Math.max(r.bytes || 0, r.chunks.reduce((n, [, b]) => n + b, 0)), start: rel(r.start), end: r.end ? rel(r.end) : NaN,
    before: r.chunks.filter(([t]) => rel(t) <= until).reduce((n, [, b]) => n + b, 0)
      + (r.end && rel(r.end) <= until ? (r.headers || 0) : 0),
    failed: r.failed || "",
  }));
  // What came by a worker: on the page's clock from the timings' epoch.
  for (const one of await Promise.all(seen)) {
    if (!one || requests.size === 0 || [...requests.values()].some((r) => r.url === one.url)) continue;
    const begun = one.timing.startTime - navStart;
    const end = begun + Math.max(0, one.timing.responseEnd);
    files.push({ path: one.url.replace(/^https?:\/\/[^/]+/, "").replace(/[?#].*$/, ""), host: (one.url.match(/^https?:\/\/([^/]+)/) || [])[1] || "",
      status: 200, encoding: one.headers["content-encoding"] || "", cache: one.headers["cache-control"] || "",
      cached: false, type: one.headers["content-type"] || "", bytes: one.bytes, start: begun, end,
      before: end <= until ? one.bytes : 0, failed: "", worker: true });
  }
  const build = files.filter((f) => /\/index\.(wasm|pck|js)$/.test(f.path) || /\.pck$/.test(f.path));
  const ends = build.filter((f) => f.end <= until).map((f) => f.end);
  const net = ends.length ? Math.max(...ends) : NaN;
  const bytes = files.reduce((n, f) => n + f.before, 0);
  // The long tasks in the first FIRST_SECONDS after the first frame (as far
  // as the page was watched: --watch keeps it open past interactive).
  const ten = Number.isFinite(marks?.firstFrame) && marks.firstFrame > 0
    ? (marks.longtasks || []).filter(([t]) => t >= marks.firstFrame && t < marks.firstFrame + FIRST_SECONDS * 1000) : [];
  const longest = ten.reduce((a, b) => (b[1] > a[1] ? b : a), [NaN, 0]);
  const firstTen = { seconds: FIRST_SECONDS, count: ten.length, longest: Math.round(longest[1]), at: Math.round(longest[0]),
    each: ten.map(([t, d]) => [Math.round(t), Math.round(d)]) };
  if (marks) delete marks.longtasks;
  if (picked && picked.at) {
    // A part of the pick fetched alone from the store, after the click.
    picked.fetched = files.filter((f) => f.path.endsWith(".lbm") && f.start >= picked.at).length;
  }
  const start = startAccount(files, marks, until);
  // How the page says the start went, as the counter names it (shell.html
  // startHow, studio_ui_<files>_<engine>_<drawn>): set once the studio is up,
  // so here, after the pick and the watch; a build before it has none.
  const how = Number.isFinite(goal(marks)) ? await page.waitForFunction(() => window.brickworksEngine
    && window.brickworksEngine.start, null, { polling: 100, timeout: 5000 }).then((h) => h.jsonValue()).catch(() => null) : null;
  const run = { label, profile, phone, ratio, marks, net, cpu, cpuAll, busy, bytes, start, files, errors: errors.slice(0, 5), navStart, picked, loaded, watched, firstTen, came, how };
  await page.close().catch(() => {});
  return run;
}

// What the start waited for, file by file, of what came before the load's
// goal ([until]): each kind's bytes as sent, from its first ask to its last
// byte, and whether it came from the browser's cache. The engine starts once
// its script, wasm and pack are all here (its banner after); Main waits for
// the data pack after its compile ("data" against "ready"); nothing waits
// for the rest of the parts, which are written in when they come; nor, on a
// person's plain start, for the code that comes after the start
// (index.code.bin, speed1), which a link that opens something waits for.
// A visitor in German, French or Spanish waits for that language's words
// (index.de.bin...) with the engine's files, which an English one never
// fetches (speed3).
const KINDS = [
  ["engine", /\/index\.(js|wasm|pck)$/], ["data", /\/index\.data\.pck$/], ["code", /\/index\.code\.bin$/],
  ["parts", /\/index\.parts\.bin$/], ["words", /\/index\.[a-z]{2}\.bin$/],
];
function startAccount(files, marks, until) {
  const kind = (f) => (KINDS.find(([, re]) => re.test(f.path)) || ["rest"])[0];
  // Bytes come in chunks the protocol counts, or for a small file only in
  // its end's count.
  const got = (f) => (f.end <= until ? Math.max(f.before, f.bytes) : f.before);
  const account = {};
  for (const name of [...KINDS.map(([k]) => k), "rest"]) {
    // Not the engine's threads' own loads of its script, which never answer
    // here (no status, no end): eight of them, from the page's memory.
    const these = files.filter((f) => kind(f) === name && f.start <= until && (f.status || Number.isFinite(f.end)));
    const ends = these.map((f) => f.end).filter(Number.isFinite);
    account[name] = {
      bytes: these.reduce((n, f) => n + got(f), 0), files: these.length,
      from: these.length ? Math.min(...these.map((f) => f.start)) : NaN, to: ends.length ? Math.max(...ends) : NaN,
      cached: these.length > 0 && these.every((f) => f.cached || (f.worker && !f.bytes)),
      each: Object.fromEntries(these.filter(() => name !== "rest").map((f) => [f.path.replace(/^.*\//, ""), got(f)])),
    };
  }
  const m = marks || {};
  const b = m.boot || {};
  account.banner = ((m.said || []).find(([, line]) => /^Godot Engine/.test(line)) || [NaN])[0];
  account.data.handed = m.packs?.data?.came ?? NaN;
  account.data.waited = Number.isFinite(b.ready) ? (b.data ?? b.ready) - b.ready : NaN;
  account.parts.written = m.later?.written ?? NaN;
  account.code.written = m.packs?.code?.written ?? NaN;
  return account;
}

function sayStart(run) {
  const a = run.start;
  if (!a) return;
  const span = (k) => `${a[k].cached ? "from the cache " : ""}${sec(a[k].from)}-${sec(a[k].to)} s`;
  const each = Object.entries(a.engine.each).sort((x, y) => y[1] - x[1]).map(([f, n]) => `${f.replace(/^index\./, "")} ${mb(n)}`).join(", ");
  console.log(`    what the start waited for: the engine's files ${mb(a.engine.bytes)} MB (${each}) ${span("engine")}, its banner ${sec(a.banner)} s; `
    + `the data pack ${mb(a.data.bytes)} MB ${span("data")}, handed to the page ${sec(a.data.handed)} s, Main waited ${sec(a.data.waited)} s for it; `
    + `the code after the start ${mb(a.code.bytes)} MB ${span("code")}, written ${sec(a.code.written)} s; `
    + `the rest of the parts ${mb(a.parts.bytes)} MB ${span("parts")}, written ${sec(a.parts.written)} s, waited for by nothing; `
    + (a.words.files ? `a language's words ${mb(a.words.bytes)} MB ${span("words")}; ` : "")
    + `the rest ${mb(a.rest.bytes)} MB in ${a.rest.files} files`);
}

// When the engine's own start was done: its last line before it loads the
// main scene (the build's configuration, after the renderer's). From there
// to Main's "compiled" is the scripts' compile alone, about 0.37 s a
// megabyte of the first screen's source on the box (webstart2, 2026-11-05).
function engineUp(m) {
  return ((m.said || []).find(([, line]) => /^Build configuration/.test(line)) || [NaN])[0];
}

function sayRun(run) {
  const m = run.marks || {};
  const b = m.boot || {};
  const banner = (m.said || []).find(([, line]) => /^Godot Engine/.test(line));
  console.log(`  ${run.label}: interactive ${sec(m.interactive)} s (bin drawn ${sec(m.binDrawn)} s), first frame ${sec(m.firstFrame)} s, `
    + `shown ${sec(m.shown)} s, started ${sec(m.started)} s, net ${sec(run.net)} s, main thread ${sec(run.cpu)} s on a CPU (${sec(run.busy)} s in long tasks; `
    + `${sec(run.cpuAll)} s all threads), ${mb(run.bytes)} MB before ${goalSaid}`
    + (run.how ? `, counted as studio_ui_${run.how.files}_${run.how.engine}_${run.how.drawn}` : "")
    + (run.errors.length ? ` (page errors: ${run.errors.join(" | ")})` : ""));
  if (run.came) {
    console.log(`    came from ${run.came.from}: read ${sec(run.came.waited_ms)} s, its ${run.came.href} held ${run.came.hover_ms} ms, then clicked;`
      + ` the studio ahead at the click: ${run.came.ahead.state || "none"}${run.came.ahead.by ? ` (by ${run.came.ahead.by})` : ""}; every time above from the click`);
  }
  sayStart(run);
  if (run.firstTen) {
    console.log(`    the ${run.firstTen.seconds} s after the first frame: ${run.firstTen.count} frames of 50 ms or more, the longest `
      + `${run.firstTen.longest} ms${run.firstTen.count ? ` at ${sec(run.firstTen.at)} s` : ""}`);
  }
  if (run.picked) {
    console.log(`    first pick of ${pickId}: in hand with its ghost ${Number.isFinite(run.picked.ms) ? `${Math.round(run.picked.ms)} ms` : `never (${run.picked.why})`}`
      + ` after the click, ${run.picked.fetched ?? 0} part file${run.picked.fetched === 1 ? "" : "s"} fetched for it alone`);
  }
  if (run.watched) {
    console.log(`    the ${run.watched.seconds} s after interactive: the page's longest stall ${run.watched.worst} ms`
      + (run.watched.worst ? ` at ${sec(run.watched.at)} s` : "") + `, ${run.watched.stalls.length} over 100 ms`);
  }
  // A feature the start loaded (Later, src/later.gd), or one loaded under
  // the first pick: each is a compile on the main thread.
  const firstUse = Object.entries(run.loaded || {}).sort((x, y) => x[1][0] - y[1][0]);
  if (run.loaded) {
    const when = (t) => (t <= m.interactive ? "before interactive" : run.picked?.at && t <= run.picked.at + (run.picked.ms || 0) ? "before the pick was in hand" : "after");
    console.log(`    loaded on first use: ${firstUse.length ? firstUse.map(([name, [t, ms]]) => `${name} at ${sec(t)} s (${ms} ms, ${when(t)})`).join(", ") : "none"}`);
  }
  // Where the wait after the download went: the engine's start, then the
  // app's own (Main._boot_mark).
  if (args.laps) {
    const laps = Object.entries(b).sort((x, y) => x[1] - y[1]);
    console.log(`    laps: ${laps.map(([k, v], n) => `${k} ${sec(v)}${n ? ` (+${((v - laps[n - 1][1]) / 1000).toFixed(2)})` : ""}`).join(", ")}`);
  }
  if (b.ready) {
    // The data pack's wait (WebPacks): from Main._ready to its mount, after
    // which the catalogue is read. A build that was not split has none.
    const data = b.data ?? b.ready;
    const engine = engineUp(m);
    console.log(`    the start: engine banner ${sec(banner ? banner[0] : NaN)} s, its own start done ${sec(engine)} s, `
      + `${b.compiled ? `scripts compiled ${sec(b.compiled)} s, ` : ""}app ready ${sec(b.ready)} s, `
      + `data +${sec(data - b.ready)} s, catalogue +${sec(b.catalogue - data)} s, interface +${sec(b.ui - b.catalogue)} s, `
      + `model +${sec(b.model - b.ui)} s, then interactive +${sec(m.interactive - b.model)} s`);
  }
  if (m.later && m.later.asked) {
    console.log(`    the rest of the parts: asked ${sec(m.later.asked)} s, came ${sec(m.later.came)} s, written ${sec(m.later.began)} to ${sec(m.later.written)} s`);
  }
  const data = m.packs && m.packs.data;
  if (data) {
    console.log(`    data pack: asked ${sec(data.asked)} s, came ${sec(data.came)} s, written ${sec(data.written)} s`
      + (data.handed ? `, handed in ${data.handed}` : "")
      + (Number.isFinite(data.waited) ? ` (the start waited ${Math.round(data.waited)} ms for it)` : "")
      + (data.failed ? ` (${data.failed})` : ""));
  }
}

function sayFiles(run) {
  const rows = run.files.filter((f) => f.bytes > 0 || f.cached).sort((a, b) => b.bytes - a.bytes);
  console.log(`  files of ${run.label}, largest first (as sent):`);
  for (const f of rows.slice(0, 24)) {
    console.log(`    ${mb(f.bytes).padStart(7)} MB  ${(f.encoding || "-").padEnd(4)} ${String(f.status).padEnd(3)} `
      + `${sec(f.start).padStart(5)}-${sec(f.end).padEnd(5)} s  ${f.cached ? "cache " : ""}${f.worker ? "(a worker's) " : ""}${f.host === new URL(args.url).host ? "" : f.host}${f.path}`
      + `  [${f.cache || "no cache-control"}]`);
  }
  const rest = rows.slice(24);
  if (rest.length) console.log(`    ${mb(rest.reduce((n, f) => n + f.bytes, 0)).padStart(7)} MB in ${rest.length} more`);
}

// A browser of its own for each cold load, on a profile of its own on
// disk, signed in as a returning visitor; its warm load after in the same.
async function visitor() {
  const dir = mkdtempSync(join(tmpdir(), "load_check-"));
  // The bucket itself, not this machine's copy of it (storage_mirror.mjs): a
  // first visit's parts come from there, and are part of what is timed.
  const context = await chromium.launchPersistentContext(dir, { args: SOFTWARE, ...WINDOW, realStore: true });
  if (!stranger && !member) await context.addInitScript(() => { window.brickworksCheck = "quiet"; });
  if (member) console.log("  (a returning member: signed in, the studio as a person's own start, timed to Welcome back)");
  if (stranger) console.log("  (a stranger: not signed in, the studio as a person's own start)");
  else if (canSignIn()) await signInContext(context).catch((e) => console.log(`  (could not sign in: ${e.message})`));
  else console.log("  (not signed in: no Supabase keys in the environment, so the app shows its sign-in screen)");
  return { context, done: async () => { await context.close().catch(() => {}); rmSync(dir, { recursive: true, force: true }); } };
}

const results = [];
let failed = false;
for (const profile of profiles) {
  const held = PROFILES[profile] ? `${PROFILES[profile].down} Mbps, ${PROFILES[profile].rtt} ms` : "not held";
  console.log(`load_check: ${asked}, ${profile} (${held}), ${phone ? "a phone's window, " : ""}${runs} cold${warm ? " and warm" : ""}`
    + `${before ? `, each cold load after a visit to ${before}` : ""}`);
  for (let n = 1; n <= runs; n++) {
    const { context, done } = await visitor();
    try {
      if (before) {
        const first = await load(context, profile, `before ${n}`, bypassed(before));
        const reached = goal(first.marks);
        console.log(`  before ${n}: ${Number.isFinite(reached) ? `${goalSaid} ${sec(reached)} s` : `never ${goalSaid}`}, ${mb(first.bytes)} MB`);
      }
      const cold = await load(context, profile, `cold ${n}`);
      results.push(cold);
      sayRun(cold);
      if (n === 1) sayFiles(cold);
      if (warm) {
        const again = await load(context, profile, `warm ${n}`);
        results.push(again);
        sayRun(again);
        if (n === 1) sayFiles(again);
      }
    } catch (trouble) {
      console.log(`  run ${n} FAILED: ${String(trouble.message || trouble).slice(0, 300)}`);
      failed = true;
    } finally {
      await done();
    }
  }
}

console.log(`\nload_check: medians (s; MB before ${goalSaid})`);
const summary = {};
for (const profile of profiles) {
  for (const kind of warm ? ["cold", "warm"] : ["cold"]) {
    const these = results.filter((r) => r.profile === profile && r.label.startsWith(kind));
    if (!these.length) continue;
    const row = {
      interactive: median(these.map((r) => r.marks?.interactive)),
      firstFrame: median(these.map((r) => r.marks?.firstFrame)),
      binDrawn: median(these.map((r) => r.marks?.binDrawn)),
      started: median(these.map((r) => r.marks?.started)),
      shown: median(these.map((r) => r.marks?.shown)),
      net: median(these.map((r) => r.net)),
      cpu: median(these.map((r) => r.cpu)),
      busy: median(these.map((r) => r.busy)),
      cpuAll: median(these.map((r) => r.cpuAll)),
      bytes: median(these.map((r) => r.bytes)),
      pick: pickId ? Math.max(...these.map((r) => r.picked?.ms ?? NaN)) : NaN,
      runs: these.length,
      // The shaders before the goal (instrument's at.gl): programs linked, shaders compiled, ms waited.
      gl: { links: median(these.map((r) => r.marks?.gl?.links)), compiles: median(these.map((r) => r.marks?.gl?.compiles)),
        wait: median(these.map((r) => r.marks?.gl?.wait)) },
    };
    // What the start waited for (startAccount), as medians.
    const of = (f) => median(these.map((r) => (r.start ? f(r.start) : NaN)));
    row.start = {
      engine: { bytes: of((a) => a.engine.bytes), from: of((a) => a.engine.from), to: of((a) => a.engine.to) }, banner: of((a) => a.banner),
      data: { bytes: of((a) => a.data.bytes), from: of((a) => a.data.from), to: of((a) => a.data.to), handed: of((a) => a.data.handed), waited: of((a) => a.data.waited) },
      parts: { bytes: of((a) => a.parts.bytes), from: of((a) => a.parts.from), to: of((a) => a.parts.to), written: of((a) => a.parts.written) },
      rest: { bytes: of((a) => a.rest.bytes) },
    };
    // The start's parts, after the bytes (Main._boot_mark): the engine to
    // its banner, the scripts to Main._ready (of which the engine's own
    // start, to its last line, and the compile, every script at once, from
    // there to Main's "compiled" in a build that marks it), the
    // wait for the data pack
    // (none where the pack is whole), the catalogue, the interface and the
    // model, and then the first frames until the bin is usable.
    const part = (f) => median(these.map((r) => {
      const m = r.marks || {};
      const b = m.boot || {};
      const banner = ((m.said || []).find(([, line]) => /^Godot Engine/.test(line)) || [NaN])[0];
      return f(m, b, banner);
    }));
    row.split = {
      banner: part((m, b, banner) => banner), scripts: part((m, b, banner) => b.ready - banner),
      engine: part((m, b, banner) => engineUp(m) - banner),
      compile: part((m) => (m.boot || {}).compiled - engineUp(m)),
      data: part((m, b) => (b.data ?? b.ready) - b.ready),
      catalogue: part((m, b) => b.catalogue - (b.data ?? b.ready)), interface: part((m, b) => b.ui - b.catalogue),
      model: part((m, b) => b.model - b.ui), frames: part((m, b) => m.interactive - b.model),
    };
    summary[`${profile} ${kind}`] = row;
    console.log(`  ${`${profile} ${kind}`.padEnd(15)} interactive ${sec(row.interactive).padStart(5)}  bin drawn ${sec(row.binDrawn).padStart(5)}  first frame ${sec(row.firstFrame).padStart(5)}  `
      + `${pickId ? `pick ${Number.isFinite(row.pick) ? `${Math.round(row.pick)} ms` : "-"} (longest)  ` : ""}`
      + `shown ${sec(row.shown).padStart(5)}  started ${sec(row.started).padStart(5)}  net ${sec(row.net).padStart(5)}  main ${sec(row.cpu).padStart(5)} (long ${sec(row.busy)}, all ${sec(row.cpuAll)})  ${mb(row.bytes).padStart(6)} MB  (${row.runs} runs)`);
    const sp = row.split;
    if (Number.isFinite(sp.scripts)) {
      console.log(`  ${"".padEnd(15)} the start: banner at ${sec(sp.banner)}, scripts +${sec(sp.scripts)}`
        + `${Number.isFinite(sp.compile) ? ` (the engine's own +${sec(sp.engine)}, the compile +${sec(sp.compile)})` : ""}, data +${sec(sp.data)}, catalogue +${sec(sp.catalogue)}, `
        + `interface +${sec(sp.interface)}, model +${sec(sp.model)}, first frames +${sec(sp.frames)}`);
    }
    if (Number.isFinite(row.gl.links)) {
      console.log(`  ${"".padEnd(15)} shaders before ${goalSaid}: ${row.gl.links} programs linked (${row.gl.compiles} shaders), `
        + `${Math.round(row.gl.wait)} ms waited on their answers`);
    }
  }
}
if (out) writeFileSync(`${out}/load.json`, JSON.stringify({ url: args.url, summary, results }, null, 1));

// A release judges these lines by turns with brickworks.diy (tools/release/timing_judge.py):
// each "<figure> <unit> ..., ceiling <bar> <unit>" a measure, each cold's pick a sample of one.
// Keep that form when rewording them, or the judge has nothing to compare.
const gate = summary["broadband cold"];
if (maxBytes || maxInteractive) {
  if (!gate) { console.log("FAIL no broadband cold run to judge"); failed = true; } else {
    if (maxBytes) {
      const ok = gate.bytes <= maxBytes;
      console.log(`${ok ? "ok  " : "FAIL"} ${mb(gate.bytes)} MB before interactive, ceiling ${mb(maxBytes)} MB`);
      failed ||= !ok;
    }
    if (maxInteractive) {
      const ok = gate.interactive <= maxInteractive;
      console.log(`${ok ? "ok  " : "FAIL"} interactive at ${sec(gate.interactive)} s, ceiling ${sec(maxInteractive)} s`);
      failed ||= !ok;
    }
  }
}
if (maxPick) {
  for (const r of results) {
    const ms = r.picked?.ms;
    const ok = Number.isFinite(ms) && ms <= maxPick;
    console.log(`${ok ? "ok  " : "FAIL"} ${r.profile} ${r.label}: ${pickId} in hand ${Number.isFinite(ms) ? `${Math.round(ms)} ms` : "never"} after its click, ceiling ${Math.round(maxPick)} ms`);
    failed ||= !ok;
  }
}
for (const r of results) if (!Number.isFinite(goal(r.marks))) { console.log(`FAIL ${r.profile} ${r.label} never became ${phone ? "drawn" : "interactive"}`); failed = true; }
console.log(failed ? "load_check: FAIL" : "load_check: ok");
process.exit(failed ? 1 : 0);
