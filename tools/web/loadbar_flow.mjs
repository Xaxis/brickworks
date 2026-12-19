#!/usr/bin/env node
// The loading screen's counter as a person on a slow or far line reads it
// (loadbar, 2026-12-19; the owner's #425: on Starlink the count of parts
// "stayed at 0 the whole time and then the app just loaded").
//
// The studio's page (src/boot/shell.html) builds the mark in 189 parts as
// the app arrives, and counts them: "N of 189 parts". Each load here opens
// /app on a held line and reads that count against time, with what the
// engine's loader told the page (window.brickworksBar: each onProgress
// current, total, and where the total came from) and the engine's own files
// as they came (CDP), until the screen lifts. A load FAILs when its count
//   - never showed a part before the screen lifted (0, then done),
//   - went back, or
//   - read every part while the start was still under way.
//
//   node tools/web/loadbar_flow.mjs --url=http://127.0.0.1:17420 [--app=/app]
//       [--profiles=starlink,slow] [--cases=cold,warm,sw,starved] [--windows=desk,phone]
//       [--frames] [--label=after] [--out=DIR]
//
// --url is the origin of `tools/web/serve.py DIR PORT --compressed --cached
// --site web --app /b/<sha>/index.html` from a folder tools/web/place_build.py
// placed: served as the deployment serves it (brotli, /b/ and /e/ kept for
// good, the site's service worker at /sw.js). The cases: cold (a first
// visit), warm (the same browser again), sw (a first visit to the studio
// from a browser that has the site's service worker: a site page opened
// first, then the cache emptied), starved (a first visit whose mark's
// video comes only after the screen lifts, as over HTTP/2 a far line sends
// it behind the engine's 8 MB: the owner's 0 of 189 on Starlink, made
// sure of here, as Chromium's throttling shares a local line fairly). The
// lines are Chromium's own throttling, each load's delay drawn once within
// its jitter (set again mid-load, it let the files through). --frames pictures the
// screen at 25, 50 and 75% of the count on the slow phone's cold load.
import { chromium } from "playwright";
import { SOFTWARE } from "./browser.mjs";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const m = /^--([^=]+)(?:=(.*))?$/.exec(a);
  return m ? [m[1], m[2] === undefined ? true : m[2]] : [a, true];
}));
if (!args.url) {
  console.error("loadbar_flow: --url=http://127.0.0.1:PORT (a local serve.py --site; never the live site)");
  process.exit(2);
}
const ORIGIN = String(args.url).replace(/\/+$/, "");
const APP = String(args.app || "/app");
const OUT = args.out ? String(args.out) : "";
const LABEL = String(args.label || "run");
const LOAD_S = Number(args.timeout || 480);
if (OUT) mkdirSync(OUT, { recursive: true });

// Mbps down and up, the delay each way's sum in ms, and how far it wanders.
const LINES = {
  starlink: { down: 20, up: 3, rtt: 600, jitter: 150 },
  slow: { down: 2, up: 1, rtt: 400, jitter: 50 },
  cable: { down: 50, up: 10, rtt: 30, jitter: 5 },
};
const profiles = String(args.profiles || "starlink,slow").split(",");
const cases = String(args.cases || "cold,warm,sw,starved").split(",");
const windows = String(args.windows || "desk,phone").split(",");
for (const p of profiles) if (!LINES[p]) { console.error(`loadbar_flow: no line ${p}`); process.exit(2); }

const PHONE_UA = "Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36";
const WINDOW = {
  desk: { viewport: { width: 1280, height: 800 } },
  phone: { viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true, userAgent: PHONE_UA },
};

// The page's own record, from before its first script: the count, the
// video's state and the screen's, each time one changes.
function watch() {
  const rows = window.__barSamples = [];
  let last = "";
  let at = 0;
  const read = () => {
    const laid = document.getElementById("laid");
    if (!laid) return;
    const video = document.getElementById("mark");
    const boot = document.getElementById("boot");
    const note = document.getElementById("note");
    const now = Math.round(performance.now());
    const row = [now, Number(laid.textContent) || 0, video ? video.readyState : -1,
      video ? Math.round(video.currentTime * 24) : -1, video && !video.paused ? 1 : 0,
      boot && boot.classList.contains("done") ? 1 : 0, note ? note.textContent : ""];
    const key = [row[1], row[2], row[4], row[5], row[6]].join("|");
    if (key !== last || now - at > 1000) {
      last = key;
      at = now;
      rows.push(row);
    }
  };
  setInterval(read, 50);
  document.addEventListener("DOMContentLoaded", () => {
    const seen = new MutationObserver(read);
    const laid = document.getElementById("laid");
    const boot = document.getElementById("boot");
    if (laid) seen.observe(laid, { childList: true, characterData: true, subtree: true });
    if (boot) seen.observe(boot, { attributes: true });
    read();
  });
}

const within = (promise, ms) => Promise.race([promise, new Promise((resolve) => setTimeout(() => resolve(undefined), ms))]);

// Set once: setting the conditions again while files are coming let those
// files go at the box's own speed (a first try moved the delay every half
// second for jitter, and the engine's 8 MB came in a second at "20 Mbps").
// So a load's delay is drawn once, within its line's jitter.
async function hold(cdp, line) {
  const latency = Math.max(1, Math.round(line.rtt + (Math.random() * 2 - 1) * line.jitter));
  await cdp.send("Network.emulateNetworkConditions", {
    offline: false, latency, downloadThroughput: (line.down * 1e6) / 8, uploadThroughput: (line.up * 1e6) / 8,
  });
  return latency;
}

// One visit to the studio on [line]; what the count read, the loader said
// and the engine's files did, against the page's clock.
const watched = new WeakSet();
async function visit(context, line, tag, { frames = false, starve = false } = {}) {
  if (!watched.has(context)) {
    watched.add(context);
    await context.addInitScript(watch);
  }
  const page = await context.newPage();
  const cdp = await context.newCDPSession(page);
  await cdp.send("Network.enable");
  await cdp.send("Network.setBlockedURLs", { urls: ["*overlook.technology*"] });
  const latency = await hold(cdp, line);
  // starve: the mark's video held until the screen lifts, as a line that
  // sends one answer after another sends it behind the engine's files.
  const starved = [];
  if (starve) {
    await cdp.send("Fetch.enable", { patterns: [{ urlPattern: "*/img/boot/*.mp4*", requestStage: "Request" }] });
    cdp.on("Fetch.requestPaused", (e) => starved.push(e.requestId));
  }
  const files = new Map();
  let zero = 0;
  cdp.on("Network.requestWillBeSent", (e) => {
    if (!zero && e.type === "Document") zero = e.timestamp;
    const path = new URL(e.request.url).pathname;
    if (/\.(wasm|pck|mp4|bin)$/.test(path)) files.set(e.requestId, { path, start: e.timestamp, bytes: 0, end: 0, from: "" });
  });
  cdp.on("Network.responseReceived", (e) => {
    const f = files.get(e.requestId);
    if (f) f.from = e.response.fromDiskCache ? "cache" : e.response.fromServiceWorker ? "worker" : (e.response.headers["content-encoding"] || e.response.headers["Content-Encoding"] || "plain");
  });
  cdp.on("Network.dataReceived", (e) => { const f = files.get(e.requestId); if (f) f.bytes += e.dataLength; });
  cdp.on("Network.loadingFinished", (e) => { const f = files.get(e.requestId); if (f) f.end = e.timestamp; });
  const errors = [];
  page.on("pageerror", (e) => errors.push(String(e.message || e).slice(0, 200)));
  const t0 = Date.now();
  await page.goto(ORIGIN + APP, { waitUntil: "commit", timeout: 120000 });
  const shots = {};
  const marks = [25, 50, 75];
  let done = false;
  while (!done && Date.now() - t0 < LOAD_S * 1000) {
    const now = await within(page.evaluate(() => {
      const laid = document.getElementById("laid");
      const boot = document.getElementById("boot");
      return { laid: laid ? Number(laid.textContent) || 0 : 0, done: Boolean(boot && boot.classList.contains("done")) };
    }).catch(() => undefined), 5000);
    if (now) {
      done = now.done;
      if (frames) {
        for (const m of marks) {
          if (!shots[m] && now.laid >= (189 * m) / 100 && !now.done && OUT) {
            const file = join(OUT, `${LABEL}_${tag}_${m}.png`);
            await page.screenshot({ path: file, timeout: 15000 }).catch(() => {});
            shots[m] = { file, laid: now.laid, s: (Date.now() - t0) / 1000 };
          }
        }
      }
    }
    if (!done) await new Promise((resolve) => setTimeout(resolve, 200));
  }
  for (const id of starved) await cdp.send("Fetch.continueRequest", { requestId: id }).catch(() => {});
  // A moment for the record's last rows.
  await new Promise((resolve) => setTimeout(resolve, 1000));
  const got = await within(page.evaluate(() => ({
    rows: window.__barSamples || [],
    bar: window.brickworksBar ? { from: window.brickworksBar.from, total: window.brickworksBar.total, heard: window.brickworksBar.heard } : null,
    boot: window.brickworksBoot || {},
    sizes: (typeof GODOT_CONFIG === "object" && GODOT_CONFIG.fileSizes) || {},
  })).catch(() => null), 20000) || { rows: [], bar: null, boot: {}, sizes: {} };
  await page.close().catch(() => {});
  const net = [...files.values()].map((f) => ({ path: f.path, from: f.from, bytes: f.bytes,
    start: zero ? Math.round((f.start - zero) * 1000) : 0, end: zero && f.end ? Math.round((f.end - zero) * 1000) : 0 }));
  return { tag, latency, done, rows: got.rows, bar: got.bar, boot: got.boot, sizes: got.sizes, net, shots, errors };
}

// What a load's count did, judged.
function judge(run) {
  const said = [];
  const rows = run.rows;
  if (!rows.length) return ["the page's record is empty: nothing was read"];
  const up = rows.find((r) => r[5] === 1);
  const before = rows.filter((r) => r[5] !== 1);
  const total = 189;
  if (!run.done) said.push("the screen never lifted");
  if (!before.some((r) => r[1] > 0 && r[1] < total)) said.push("0, then done: the count showed no part before the screen lifted");
  let most = 0;
  for (const r of rows) {
    if (r[1] < most) { said.push(`went back: ${most} then ${r[1]} at ${(r[0] / 1000).toFixed(1)} s`); break; }
    most = Math.max(most, r[1]);
  }
  const full = before.find((r) => r[1] >= total);
  if (full) said.push(`every part counted at ${(full[0] / 1000).toFixed(1)} s, ${up ? ((up[0] - full[0]) / 1000).toFixed(1) + " s before the screen lifted" : "and the screen never lifted"}`);
  return said;
}

// The count against time: each change, at most [n] of them, evenly picked.
function line(run, n = 14) {
  const rows = [];
  let last = -1;
  for (const r of run.rows) {
    if (r[1] !== last || r[5] === 1) rows.push(r);
    last = r[1];
    if (r[5] === 1) break;
  }
  const picked = rows.length <= n ? rows : Array.from({ length: n }, (_, k) => rows[Math.round((k * (rows.length - 1)) / (n - 1))]);
  return picked.map((r) => `${(r[0] / 1000).toFixed(1)}s:${r[1]}${r[5] ? "(up)" : ""}`).join(" ");
}

const results = [];
let failed = 0;
for (const win of windows) {
  for (const profile of profiles) {
    const lineHeld = LINES[profile];
    const want = new Set(cases);
    const lifts = [];
    if (want.has("cold") || want.has("warm")) {
      const dir = mkdtempSync(join(tmpdir(), "loadbar-"));
      const context = await chromium.launchPersistentContext(dir, { args: SOFTWARE, ...WINDOW[win] });
      try {
        lifts.push(await visit(context, lineHeld, `${win}_${profile}_cold`, { frames: Boolean(args.frames) && win === "phone" && profile === "slow" }));
        if (want.has("warm")) lifts.push(await visit(context, lineHeld, `${win}_${profile}_warm`));
      } finally {
        await context.close().catch(() => {});
        rmSync(dir, { recursive: true, force: true });
      }
      if (!want.has("cold")) lifts.shift();
    }
    if (want.has("starved")) {
      const dir = mkdtempSync(join(tmpdir(), "loadbar-"));
      const context = await chromium.launchPersistentContext(dir, { args: SOFTWARE, ...WINDOW[win] });
      try {
        lifts.push(await visit(context, lineHeld, `${win}_${profile}_starved`, { starve: true }));
      } finally {
        await context.close().catch(() => {});
        rmSync(dir, { recursive: true, force: true });
      }
    }
    if (want.has("sw")) {
      const dir = mkdtempSync(join(tmpdir(), "loadbar-"));
      const context = await chromium.launchPersistentContext(dir, { args: SOFTWARE, ...WINDOW[win] });
      try {
        // A page of the site first, which registers its worker once loaded
        // (web/theme.js -> push.js); then the browser's cache emptied, so
        // the studio's files come over the line with the worker in place.
        const site = await context.newPage();
        await site.goto(ORIGIN + "/changelog", { waitUntil: "load", timeout: 120000 });
        const worker = await within(site.evaluate(async () => {
          if (!navigator.serviceWorker) return "none";
          const ready = await navigator.serviceWorker.ready;
          return ready && ready.active ? ready.active.state : "none";
        }), 30000);
        const cdp = await context.newCDPSession(site);
        await cdp.send("Network.enable");
        await cdp.send("Network.clearBrowserCache");
        await site.close();
        const run = await visit(context, lineHeld, `${win}_${profile}_sw`);
        run.worker = worker || "not ready in 30 s";
        lifts.push(run);
      } finally {
        await context.close().catch(() => {});
        rmSync(dir, { recursive: true, force: true });
      }
    }
    for (const run of lifts) {
      const said = judge(run);
      run.said = said;
      results.push(run);
      const engine = run.net.filter((f) => /\.(wasm|pck)$/.test(f.path) && !/data\.pck$/.test(f.path));
      const here = engine.length ? Math.max(...engine.map((f) => f.end)) : 0;
      const video = run.net.find((f) => f.path.endsWith(".mp4"));
      const heard = run.bar && run.bar.heard ? run.bar.heard : [];
      const lastHeard = heard.length ? heard[heard.length - 1] : null;
      console.log(`${said.length ? "FAIL" : "PASS"} ${LABEL} ${run.tag}: ${line(run)}`);
      console.log(`     engine's files here ${(here / 1000).toFixed(1)} s (${engine.map((f) => `${f.path.split("/").pop()} ${f.from}`).join(", ")}),`
        + ` the video ${video ? `${(video.start / 1000).toFixed(1)}-${(video.end / 1000).toFixed(1)} s ${video.from}` : "never asked"},`
        + ` total from ${run.bar ? run.bar.from || "?" : "(not told)"}${lastHeard ? `, last onProgress ${lastHeard[1]} of ${lastHeard[2]}` : ""}`
        + `${run.worker ? `, worker ${run.worker}` : ""}`);
      for (const s of said) console.log(`     ${s}`);
      if (said.length) failed += 1;
    }
  }
}
if (OUT) writeFileSync(join(OUT, `${LABEL}.json`), JSON.stringify(results, null, 1));
console.log(`loadbar_flow: ${results.length} loads, ${failed} FAIL`);
process.exit(failed ? 1 : 0);
