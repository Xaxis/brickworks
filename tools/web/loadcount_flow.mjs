#!/usr/bin/env node
// The loading page's count, held to the work it stands for (loadcount,
// 2026-12-25; the owner: "it will say something like loading 22 of 189
// parts... and then it just hangs on like 22 and then just loads").
//
// Each visit opens the studio on a held line and keeps, on the page's own
// clock: every change of what a person reads under the mark (the count's
// number and its words, the note under it), the mark's video frame, each
// stretch the page's thread was held (Long Tasks, and gaps between the
// page's animation frames), the bytes of the start's files as they came
// (CDP), the start's marks (window.brickworksBoot), and the share the page
// worked out (window.brickworksCount, where the page keeps it; otherwise
// worked out here as pre-loadcount pages did). With --film the window is
// filmed and a picture taken from it every half second (contact sheets).
//
// A visit FAILs when, before the studio is up:
//   - nothing a person reads changed for over --still ms (1500) while the
//     start worked: its bytes came, a mark was reached or the page's thread
//     was held (a count that stands still while the start works);
//   - the count went back, or read every part before the studio was up;
//   - the count did not reach every part as the studio came up;
//   - the mark stood whole before the studio was up (the last step's parts
//     came down, or the turn began, before it), or the turn never began
//     after it;
//   - the hold's line (a phone's first start) was said on a laptop or a
//     later start, or, with --film, was not in sight in the film through the
//     hold it was written for.
//
//   node tools/web/loadcount_flow.mjs --url=http://127.0.0.1:17420 [--app=/app]
//       [--windows=laptop,phone] [--cases=cold,warm] [--engines=threads,nothreads]
//       [--film] [--still=1500] [--label=after] [--out=DIR]
//   node tools/web/loadcount_flow.mjs --judge=DIR/LABEL.json [--out=DIR2]
//       judges a run's saved visits again, its films where they were kept, with no browser
//
// --url is the origin of `tools/web/serve.py STATIC PORT --compressed --cached
// --site web --app /b/<sha>/index.html` on a folder tools/web/place_build.py
// placed (with the export's web-nothreads beside it): the deployment's
// layout. nothreads runs through a proxy here that takes the page's
// isolation headers off, so the page starts the engine without threads, as
// a page that cannot share memory does (src/boot/shell.html brickworksEngine).
// The laptop is 1280 x 800 on Starlink's line (20 Mbps, 600 ms); the phone
// 390 x 844 at 2x, touch, an Android phone's agent, its page held to a
// quarter of this box's speed (CDP Emulation.setCPUThrottlingRate 4) on a
// slow line (2 Mbps, 400 ms), as loadbar_flow's. Cold is a fresh profile's
// first visit; warm the same profile again. One browser at a time: run it
// under ~/.claude/claude-core/bin/heavy.
import { chromium } from "playwright";
import { SOFTWARE } from "./browser.mjs";
import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import http from "node:http";
import { loadavg, tmpdir } from "node:os";
import { join } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const m = /^--([^=]+)(?:=(.*))?$/.exec(a);
  return m ? [m[1], m[2] === undefined ? true : m[2]] : [a, true];
}));
if (!args.judge && (!args.url || /brickworks\.diy/.test(String(args.url)))) {
  console.error("loadcount_flow: --url=http://127.0.0.1:PORT (a local serve.py --site; never the live site)");
  process.exit(2);
}
const ORIGIN = String(args.url).replace(/\/+$/, "");
const APP = String(args.app || "/app");
const OUT = args.out ? String(args.out) : "";
const LABEL = String(args.label || "run");
const LOAD_S = Number(args.timeout || 400);
const STILL_MS = Number(args.still || 1500);
const FILM = Boolean(args.film);
if (OUT) mkdirSync(OUT, { recursive: true });

const LINES = {
  starlink: { down: 20, up: 3, rtt: 600 },
  slow: { down: 2, up: 1, rtt: 400 },
};
const PHONE_UA = "Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36";
const WINDOWS = {
  laptop: { context: { viewport: { width: 1280, height: 800 } }, line: "starlink", cpu: 1 },
  phone: { context: { viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true, userAgent: PHONE_UA },
    line: "slow", cpu: 4 },
};
const windows = String(args.windows || "laptop,phone").split(",");
const cases = String(args.cases || "cold,warm").split(",");
const engines = String(args.engines || "threads,nothreads").split(",");
for (const w of windows) if (!WINDOWS[w]) { console.error(`loadcount_flow: no window ${w}`); process.exit(2); }

// The mark as the page's MARK line has it (tools/site/boot_mark.py).
const MARK = { starts: [1, 17, 33, 49, 65, 81, 97, 113, 129, 145, 161, 177, 193, 209],
  ends: [13, 29, 45, 61, 77, 93, 109, 125, 141, 157, 173, 189, 205, 221],
  down: [14, 27, 41, 55, 68, 81, 101, 115, 127, 141, 155, 169, 181, 189], turn: [225, 321], parts: 189 };

// The page's own record, from before its first script.
function watch() {
  const rec = window.__count = { rows: [], holds: [], long: [], frames: 0, eta: [] };
  let last = "";
  let etaSaid = "";
  let at = 0;
  const text = (id) => { const el = document.getElementById(id); return el ? el.textContent.replace(/\s+/g, " ").trim() : ""; };
  const read = () => {
    const laid = document.getElementById("laid");
    if (!laid) return;
    const video = document.getElementById("mark");
    const boot = document.getElementById("boot");
    const count = laid.closest(".count");
    const now = performance.now();
    // Seen: not hidden and not faded out (the count rests through the engine's start).
    const look = count ? getComputedStyle(count) : null;
    const shown = look ? look.visibility !== "hidden" && Number(look.opacity) > 0.5 : false;
    const note = document.getElementById("note");
    const row = [Math.round(now), Number(laid.textContent) || 0, count ? count.textContent.replace(/\s+/g, " ").trim() : "",
      text("note"), boot && boot.classList.contains("done") ? 1 : 0,
      // The frame shown: the page's own reading where it has one (its
      // video rests before each step since loadcount), else its time.
      video ? (typeof bootWall !== "undefined" && bootWall.frame ? bootWall.frame() : Math.round(video.currentTime * 24)) : -1,
      video && !video.paused ? 1 : 0, video ? video.readyState : -1,
      shown ? 1 : 0, window.brickworksCount ? Number(window.brickworksCount.share.toFixed(4)) : -1,
      note && note.classList.contains("working") ? 1 : 0,
      // When the count, in sight, is half faded out by itself (the page's
      // compositor animation through a held step, loadcount2), or 0.
      window.brickworksCount && window.brickworksCount.fadesAt ? window.brickworksCount.fadesAt : 0,
      // Put to rest (faded out in 240 ms, the compositor's) before a hold
      // the page knows is coming: the engine's start (54d5346ac).
      count && count.classList.contains("resting") ? 1 : 0,
      // The step being laid in a loop over the resting video, a compositor
      // animation that goes on through a held stretch (phonehold), 0 for none.
      typeof bootWall !== "undefined" && bootWall.laying ? bootWall.laying() : 0,
      // The still, where there is no video, breathing through a held stretch.
      document.querySelector("#mark-still.breathing:not([hidden])") ? 1 : 0];
    const key = [row[1], row[2], row[3], row[4], row[6], row[8], row[10], row[11], row[12], row[13], row[14]].join("|");
    if (key !== last || now - at > 250) {
      last = key;
      at = now;
      rec.rows.push(row);
    }
    // The line under the note (a phone's time to go, then the hold's line):
    // its words and its box each time they change, for the film to be read
    // where it stands (judge).
    const eta = document.getElementById("eta");
    const said = eta && !eta.hidden ? text("eta") : "";
    if (said !== etaSaid) {
      etaSaid = said;
      const box = eta ? eta.getBoundingClientRect() : { x: 0, y: 0, width: 0, height: 0 };
      rec.eta.push([Math.round(now), said, Math.round(box.x), Math.round(box.y), Math.round(box.width), Math.round(box.height)]);
    }
  };
  setInterval(read, 50);
  // The page's animation frames: a gap between two is a stretch its thread
  // was held (or the tab hidden: a driven tab never is).
  let prev = 0;
  const tick = (t) => {
    rec.frames += 1;
    if (prev && t - prev > 100) rec.holds.push([Math.round(prev), Math.round(t)]);
    prev = t;
    requestAnimationFrame(tick);
  };
  requestAnimationFrame(tick);
  try {
    new PerformanceObserver((list) => {
      for (const e of list.getEntries()) rec.long.push([Math.round(e.startTime), Math.round(e.startTime + e.duration)]);
    }).observe({ type: "longtask", buffered: true });
  } catch (e) {}
  document.addEventListener("DOMContentLoaded", () => {
    const seen = new MutationObserver(read);
    for (const id of ["laid", "note", "boot", "eta"]) {
      const el = document.getElementById(id);
      if (el) seen.observe(el, { childList: true, characterData: true, subtree: true, attributes: id !== "laid" });
    }
    const count = document.querySelector(".count");
    if (count) seen.observe(count, { childList: true, characterData: true, subtree: true, attributes: true });
    read();
  });
}

const within = (promise, ms) => Promise.race([promise, new Promise((resolve) => setTimeout(() => resolve(undefined), ms))]);

// The page's isolation taken off, for the engine without threads.
function isolationOff(target) {
  const up = new URL(target);
  const server = http.createServer((req, res) => {
    const headers = { ...req.headers, host: up.host };
    const ask = http.request({ host: up.hostname, port: up.port, path: req.url, method: req.method, headers }, (answer) => {
      const said = { ...answer.headers };
      delete said["cross-origin-opener-policy"];
      delete said["cross-origin-embedder-policy"];
      res.writeHead(answer.statusCode || 502, said);
      answer.pipe(res);
    });
    ask.on("error", () => res.destroy());
    req.pipe(ask);
  });
  return new Promise((resolve) => server.listen(0, "127.0.0.1", () => resolve(server)));
}

async function visit(context, origin, win, tag, filmDir) {
  const spec = WINDOWS[win];
  const line = LINES[spec.line];
  const page = await context.newPage();
  const filmFrom = Date.now();
  const cdp = await context.newCDPSession(page);
  await cdp.send("Network.enable");
  await cdp.send("Network.setBlockedURLs", { urls: ["*overlook.technology*"] });
  await cdp.send("Network.emulateNetworkConditions", {
    offline: false, latency: line.rtt, downloadThroughput: (line.down * 1e6) / 8, uploadThroughput: (line.up * 1e6) / 8,
  });
  if (spec.cpu > 1) await cdp.send("Emulation.setCPUThrottlingRate", { rate: spec.cpu });
  const files = new Map();
  const bytes = [];
  let zero = 0;
  cdp.on("Network.requestWillBeSent", (e) => {
    if (!zero && e.type === "Document") zero = e.timestamp;
    const path = new URL(e.request.url).pathname;
    if (/\.(wasm|pck|mp4|bin|js)$/.test(path)) files.set(e.requestId, { path, start: e.timestamp, bytes: 0, end: 0, from: "" });
  });
  cdp.on("Network.responseReceived", (e) => {
    const f = files.get(e.requestId);
    if (f) f.from = e.response.fromDiskCache ? "cache" : e.response.fromServiceWorker ? "worker" : "net";
  });
  cdp.on("Network.dataReceived", (e) => {
    const f = files.get(e.requestId);
    if (!f) return;
    f.bytes += e.dataLength;
    // The files the start waits for: the engine's wasm and pack, the
    // catalogue's pack (not the rest of the parts, the late code or a
    // language, which nothing waits for).
    if (/\.(wasm|pck)$/.test(f.path) && zero) bytes.push([Math.round((e.timestamp - zero) * 1000), e.dataLength]);
  });
  cdp.on("Network.loadingFinished", (e) => { const f = files.get(e.requestId); if (f) f.end = e.timestamp; });
  const errors = [];
  page.on("pageerror", (e) => errors.push(String(e.message || e).slice(0, 200)));
  // The engine's own errors (a script's, or the engine's), as its console says them.
  const engineErrors = [];
  page.on("console", (m) => {
    const text = m.text();
    if (/SCRIPT ERROR|USER ERROR|^ERROR:|Parse Error/.test(text) && engineErrors.length < 40) engineErrors.push(text.slice(0, 300));
  });
  const load = loadavg()[0];
  const t0 = Date.now();
  await page.goto(origin + APP, { waitUntil: "commit", timeout: 120000 });
  let done = false;
  while (!done && Date.now() - t0 < LOAD_S * 1000) {
    const now = await within(page.evaluate(() => {
      const boot = document.getElementById("boot");
      return { done: Boolean(boot && boot.classList.contains("done")) };
    }).catch(() => undefined), 5000);
    if (now) done = now.done;
    if (!done) await new Promise((resolve) => setTimeout(resolve, 250));
  }
  // The fade and the turn's start after it, then the record.
  await new Promise((resolve) => setTimeout(resolve, 2500));
  const got = await within(page.evaluate(() => ({
    rec: window.__count || { rows: [], holds: [], long: [] },
    boot: window.brickworksBoot || {},
    bar: window.brickworksBar ? { from: window.brickworksBar.from, total: window.brickworksBar.total, heard: window.brickworksBar.heard } : null,
    told: window.brickworksCount ? { steps: window.brickworksCount.steps || null, said: window.brickworksCount.said || [] } : null,
    engine: window.brickworksEngine ? { threads: window.brickworksEngine.threads } : null,
    // The hold's line, where the page said one (eta.hold, phonehold).
    hold: window.brickworksEta && window.brickworksEta.hold
      ? { said: window.brickworksEta.hold, at: window.brickworksEta.holdAt } : null,
    origin: performance.timeOrigin,
  })).catch(() => null), 30000) || { rec: { rows: [], holds: [], long: [] }, boot: {}, bar: null, told: null, engine: null, hold: null, origin: 0 };
  const video = page.video ? page.video() : null;
  await page.close().catch(() => {});
  let film = "";
  if (video && filmDir) {
    try { film = await video.path(); } catch (e) { film = ""; }
  }
  const net = [...files.values()].map((f) => ({ path: f.path, from: f.from, bytes: f.bytes,
    start: zero ? Math.round((f.start - zero) * 1000) : 0, end: zero && f.end ? Math.round((f.end - zero) * 1000) : 0 }));
  return { tag, win, load, done, rows: got.rec.rows, holds: got.rec.holds, long: got.rec.long, boot: got.boot, bar: got.bar,
    told: got.told, engine: got.engine, net, bytes, errors, engineErrors, film, filmOffset: got.origin ? got.origin - filmFrom : 0,
    eta: got.rec.eta || [], hold: got.hold || null };
}

// The share as a page before loadcount worked it out (src/boot/shell.html
// startShare then): the engine's files 0.7 as their bytes came, then the
// start's marks.
function oldShare(run, t) {
  let share = 0;
  for (const h of (run.bar && run.bar.heard) || []) if (h[0] <= t && h[2] > 0) share = Math.max(share, 0.7 * Math.min(1, h[1] / h[2]));
  const steps = [["compiled", 0.8], ["ready", 0.85], ["data", 0.9], ["catalogue", 0.94], ["ui", 0.97]];
  for (const [mark, at] of steps) if (run.boot[mark] && run.boot[mark] <= t) share = Math.max(share, at);
  return share;
}

function judge(run) {
  const said = [];
  const rows = run.rows;
  if (!rows.length) return { said: ["the page's record is empty"], up: 0, still: [] };
  const upRow = rows.find((r) => r[4] === 1);
  const up = upRow ? upRow[0] : 0;
  if (!run.done || !up) said.push("the studio never came up");
  const before = rows.filter((r) => !up || r[0] < up);
  // What a person reads: the number, the count's words (shown or not), the note.
  const changes = [];
  let key = "";
  for (const r of before) {
    const k = [r[1], r[8] ? r[2] : "", r[3]].join("|");
    if (k !== key) { changes.push(r[0]); key = k; }
  }
  if (up) changes.push(up);
  const still = [];
  const firstRead = before.length ? before[0][0] : 0;
  for (let i = 1; i < changes.length; i++) {
    const a = changes[i - 1];
    const b = changes[i];
    if (b - a <= STILL_MS || a < firstRead) continue;
    const held = run.long.filter((l) => l[1] > a && l[0] < b).reduce((s, l) => s + Math.min(b, l[1]) - Math.max(a, l[0]), 0)
      + 0;
    const gaps = run.holds.filter((h) => h[1] > a && h[0] < b).reduce((s, h) => s + Math.min(b, h[1]) - Math.max(a, h[0]), 0);
    const came = run.bytes.filter((x) => x[0] > a && x[0] < b).reduce((s, x) => s + x[1], 0);
    const marks = Object.entries(run.boot).filter(([, t]) => typeof t === "number" && t > a && t < b).map(([m]) => m);
    const worked = held > 0 || gaps > 0 || came > 0 || marks.length > 0;
    // A held stretch is let through only when no count stood visible in it and
    // the words moved through it: the count faded out and the note breathing
    // (its working class), said as the stretch began. A visible count standing
    // still over STILL_MS fails, held or not (the lead's bar, 12-26).
    const at = before.filter((r) => r[0] <= a + 1).pop();
    // The rows inside it, not the change that ends it.
    const inside = before.filter((r) => r[0] >= a && r[0] < b);
    // A count in sight as the stretch begins stays in sight until it fades
    // by itself (its fadesAt: an animation the compositor runs with the
    // page's thread held, which no row inside a held step can see; the
    // films show it), or until its rest's 240 ms fade is over, or to the
    // stretch's end.
    let seenTo = at && at[8] === 1 ? (at[11] > a ? Math.min(b, at[11]) : b) : a;
    if (at && at[8] === 1 && at[12] === 1) seenTo = Math.min(seenTo, a + 300);
    const countSeen = seenTo - a > STILL_MS || inside.some((r) => r[8] === 1 && r[0] > seenTo + 1);
    const announced = Boolean(at && at[10] === 1 && at[3]) && !countSeen;
    still.push({ from: a, to: b, ms: b - a, held: Math.max(held, gaps), came, marks, worked, announced, countSeen,
      seenMs: seenTo - a, words: at ? at[3] : "" });
  }
  for (const s of still) {
    if (s.worked && !s.announced) {
      said.push(`still ${(s.ms / 1000).toFixed(1)} s from ${(s.from / 1000).toFixed(1)} s while the start worked${s.countSeen ? `, the count in sight ${(s.seenMs / 1000).toFixed(1)} s of it` : ""}`
        + ` (thread held ${(s.held / 1000).toFixed(1)} s, ${(s.came / 1e6).toFixed(2)} MB came${s.marks.length ? `, marks ${s.marks.join(" ")}` : ""})`);
    }
  }
  let most = 0;
  for (const r of rows) {
    if (r[1] < most) { said.push(`went back: ${most} then ${r[1]} at ${(r[0] / 1000).toFixed(1)} s`); break; }
    most = Math.max(most, r[1]);
  }
  const full = before.find((r) => r[1] >= MARK.parts);
  if (full) said.push(`every part counted at ${(full[0] / 1000).toFixed(1)} s, before the studio was up`);
  if (up && Math.max(...rows.map((r) => r[1])) < MARK.parts) said.push("the count never reached every part");
  // The mark: never whole before the studio is up; the last step and the
  // turn after it.
  const video = before.filter((r) => r[7] >= 2);
  const wholeAt = video.find((r) => r[5] >= MARK.ends[MARK.ends.length - 1]);
  if (wholeAt) said.push(`the mark stood whole at ${(wholeAt[0] / 1000).toFixed(1)} s, before the studio was up`);
  const after = rows.filter((r) => up && r[0] >= up && r[7] >= 2);
  if (up && video.length && !after.some((r) => r[5] >= MARK.turn[0])) said.push("the turn never began after the studio came up");
  // The mark moves through every held stretch over --still ms (phonehold): as
  // it began, the video was playing, or the next step was being laid over it
  // in a loop, or the still was breathing. Each is drawn by the compositor
  // with the page's thread held; a row inside the stretch can see none of it,
  // so the films are the picture of it. pre261's video rested through the
  // engine's whole start (16-55 s on a phone), nothing on it moving.
  const marked = [];
  for (const l of run.long) {
    if (l[1] - l[0] <= STILL_MS || (up && l[0] >= up)) continue;
    const at = rows.filter((r) => r[0] <= l[0] + 1).pop();
    const moving = Boolean(at && (at[6] === 1 || at[13] > 0 || at[14] === 1));
    marked.push({ from: l[0], ms: l[1] - l[0], moving, how: !at ? "" : at[6] === 1 ? "playing" : at[13] > 0 ? `laying step ${at[13]}` : at[14] === 1 ? "breathing" : "still" });
    if (!moving) said.push(`the mark stood still through a held stretch of ${((l[1] - l[0]) / 1000).toFixed(1)} s from ${(l[0] / 1000).toFixed(1)} s`);
  }
  return { said, up, still, marked, held: holdLine(run, said) };
}

// The hold's line (src/boot/shell.html eta.hold): said only on a phone's first
// start, and in sight through the hold it was written for, from HOLD_SAY_MS in,
// which only the film can show (the page's thread is held). phonehold's page
// wrote it, but the count's rest had begun its fade a frame before, which kept
// the line's fade-in off the compositor: it came in 25 s late, after the
// engine's start (phonehold2). Read where the page's record says its box was,
// half way between its fade-in and the hold's end.
const HOLD_SAY_MS = 5000;
function holdLine(run, said) {
  const hold = run.hold;
  if (!hold) return null;
  if (run.win !== "phone") said.push(`the hold's line was said on a ${run.win}: "${hold.said}"`);
  if (run.kind === "warm") said.push(`the hold's line was said on a start after the first: "${hold.said}"`);
  const task = run.long.find((l) => l[0] >= hold.at - 50 && l[0] - hold.at < 2000);
  if (!run.film || !existsSync(run.film) || !task || task[1] - hold.at < HOLD_SAY_MS + 4000) return { said: hold.said };
  // Its box as the page wrote it, at the hold (later steps may say it again, longer: hold.said is the last).
  const box = run.eta.filter((e) => e[0] >= hold.at - 50 && e[0] <= task[0] + 1 && e[1] && e[4] > 0).pop();
  if (!box) {
    said.push(`the hold's line was never written where the page's record could see it: "${hold.said}"`);
    return { said: hold.said };
  }
  const at = (hold.at + HOLD_SAY_MS + 1000 + task[1]) / 2;
  const [, , x, y, w, h] = box;
  const got = spawnSync("ffmpeg", ["-loglevel", "error", "-ss", String(Math.max(0, (at + run.filmOffset) / 1000)), "-i", run.film,
    "-frames:v", "1", "-vf", `crop=${w}:${h}:${x}:${y},format=gray`, "-f", "rawvideo", "-"], { maxBuffer: 1 << 24 });
  const pixels = got.stdout || Buffer.alloc(0);
  if (pixels.length !== w * h) return { said: hold.said, unread: true };
  const sorted = Uint8Array.from(pixels).sort();
  const ground = sorted[sorted.length >> 1];
  let ink = 0;
  for (const v of pixels) if (Math.abs(v - ground) > 60) ink += 1;
  const share = ink / pixels.length;
  const into = (at - task[0]) / 1000;
  if (share < 0.015) said.push(`the hold's line was not in sight ${into.toFixed(1)} s into the ${((task[1] - task[0]) / 1000).toFixed(1)} s hold (ink ${(share * 100).toFixed(1)}%): "${hold.said}"`);
  return { said: hold.said, into, ink: share };
}

// The count against time, its words when they change, and each hold.
function timeline(run, share) {
  const out = [];
  let key = "";
  for (const r of run.rows) {
    const k = [r[1], r[8] ? r[2] : "", r[3], r[4]].join("|");
    if (k === key) continue;
    key = k;
    out.push(`${(r[0] / 1000).toFixed(2).padStart(7)} s  count ${String(r[1]).padStart(3)}${r[8] ? "" : " (hidden)"}  share ${share(r[0]).toFixed(3)}  frame ${String(r[5]).padStart(3)}${r[6] ? " playing" : " paused "}  ${r[4] ? "UP " : ""}"${r[8] ? r[2] : ""}" / "${r[3]}"`);
  }
  for (const h of run.long.filter((l) => l[1] - l[0] >= 200)) out.push(`${(h[0] / 1000).toFixed(2).padStart(7)} s  HELD ${((h[1] - h[0]) / 1000).toFixed(2)} s (long task)`);
  for (const [mark, t] of Object.entries(run.boot)) if (typeof t === "number") out.push(`${(t / 1000).toFixed(2).padStart(7)} s  mark ${mark}`);
  return out.sort((a, b) => parseFloat(a) - parseFloat(b));
}

// Every half second of the film, to its end (the visit closes 2.5 s after
// the studio is up). The film's frames come as the compositor makes them and
// can run seconds behind the page's clock under load: read them by what
// they show (the count, the words), not by their time.
function sheets(run, up, dir) {
  if (!run.film || !existsSync(run.film)) return [];
  const end = 3600;
  const from = 0;
  const frames = join(dir, `${run.tag}_frames`);
  rmSync(frames, { recursive: true, force: true });
  mkdirSync(frames, { recursive: true });
  const w = run.win === "phone" ? 195 : 320;
  spawnSync("ffmpeg", ["-loglevel", "error", "-y", "-ss", String(from), "-to", String(end), "-i", run.film,
    "-vf", `fps=2,scale=${w}:-1`, join(frames, "f%04d.png")]);
  const sheet = join(dir, `${run.tag}_sheet.png`);
  spawnSync("ffmpeg", ["-loglevel", "error", "-y", "-framerate", "2", "-i", join(frames, "f%04d.png"),
    "-vf", `tile=${run.win === "phone" ? 10 : 6}x8:padding=2:color=gray`, join(dir, `${run.tag}_sheet%02d.png`)]);
  return [sheet];
}

const results = args.judge ? JSON.parse(readFileSync(String(args.judge), "utf8")) : [];
let failed = 0;
const proxies = {};
for (const engine of args.judge ? [] : engines) {
  let origin = ORIGIN;
  if (engine === "nothreads") {
    proxies.nothreads = proxies.nothreads || await isolationOff(ORIGIN);
    origin = `http://127.0.0.1:${proxies.nothreads.address().port}`;
  }
  for (const win of windows) {
    const dir = mkdtempSync(join(tmpdir(), "loadcount-"));
    const filmDir = FILM && OUT ? join(OUT, "film") : "";
    if (filmDir) mkdirSync(filmDir, { recursive: true });
    const context = await chromium.launchPersistentContext(dir, { args: SOFTWARE, ...WINDOWS[win].context,
      ...(filmDir ? { recordVideo: { dir: filmDir, size: WINDOWS[win].context.viewport } } : {}) });
    await context.addInitScript(watch);
    try {
      for (const kind of ["cold", "warm"]) {
        if (kind === "warm" && !cases.includes("warm")) break;
        const run = await visit(context, origin, win, `${LABEL}_${engine}_${win}_${kind}`, filmDir);
        run.engineAsked = engine;
        run.kind = kind;
        if (kind === "cold" && !cases.includes("cold")) continue;
        results.push(run);
      }
    } finally {
      await context.close().catch(() => {});
      rmSync(dir, { recursive: true, force: true });
    }
  }
}
for (const p of Object.values(proxies)) p.close();

for (const run of results) {
  const verdict = judge(run);
  run.said = verdict.said;
  run.up = verdict.up;
  run.still = verdict.still;
  run.marked = verdict.marked;
  run.held = verdict.held || null;
  const told = run.rows.some((r) => r[9] >= 0);
  const share = (t) => {
    if (!told) return oldShare(run, t);
    let s = 0;
    for (const r of run.rows) if (r[0] <= t && r[9] >= 0) s = r[9];
    return s;
  };
  const lines = timeline(run, share);
  const longest = run.still.length ? Math.max(...run.still.map((s) => s.ms)) : 0;
  const heldMs = run.long.filter((l) => !run.up || l[0] < run.up).reduce((s, l) => s + l[1] - l[0], 0);
  const heldMost = run.long.filter((l) => !run.up || l[0] < run.up).reduce((m, l) => Math.max(m, l[1] - l[0]), 0);
  console.log(`${run.said.length ? "FAIL" : "PASS"} ${run.tag}: up ${(run.up / 1000).toFixed(1)} s (ui ${((run.boot.ui || 0) / 1000).toFixed(1)} s),`
    + ` threads ${run.engine ? run.engine.threads : "?"}, load ${run.load.toFixed(0)}, longest still ${(longest / 1000).toFixed(1)} s,`
    + ` thread held ${(heldMs / 1000).toFixed(1)} s in long tasks (longest ${(heldMost / 1000).toFixed(1)} s)`);
  for (const s of run.said) console.log(`     ${s}`);
  for (const s of run.still.filter((x) => x.announced)) console.log(`     held ${(s.ms / 1000).toFixed(1)} s from ${(s.from / 1000).toFixed(1)} s, the count in sight ${(Math.max(0, s.seenMs) / 1000).toFixed(1)} s of it, said: "${s.words}"`);
  for (const m of run.marked.filter((x) => x.moving)) console.log(`     the mark through ${(m.ms / 1000).toFixed(1)} s held from ${(m.from / 1000).toFixed(1)} s: ${m.how}`);
  if (run.held && run.held.ink >= 0.015) console.log(`     the hold's line in sight ${run.held.into.toFixed(1)} s into its hold (the film, ink ${(run.held.ink * 100).toFixed(1)}%): "${run.held.said}"`);
  else if (run.held) console.log(`     the hold's line said: "${run.held.said}"${run.held.unread ? " (its film frame unread)" : ""}`);
  if (run.engineErrors.length) console.log(`     the engine's console: ${run.engineErrors.length} errors, first: ${run.engineErrors[0]}`);
  if (run.said.length) failed += 1;
  if (OUT) {
    writeFileSync(join(OUT, `${run.tag}.timeline.txt`), lines.join("\n") + "\n");
    run.sheets = FILM ? sheets(run, run.up, join(OUT, "film")) : [];
  }
}
if (OUT) writeFileSync(join(OUT, `${LABEL}.json`), JSON.stringify(results, null, 1));
console.log(`loadcount_flow: ${results.length} visits, ${failed} FAIL`);
process.exit(failed ? 1 : 0);
