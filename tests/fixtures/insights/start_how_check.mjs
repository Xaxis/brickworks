// How a studio start went, named and counted (edgestart, 2026-12-31): src/boot/shell.html's own startHow run
// in node over a page's Resource Timing entries and the engine's GL context as given, its answer put where
// the shell puts it (window.brickworksEngine.start), then web/tally.js run for real as the studio (this
// browser said yes) and the page left; the beacons' load rows read, and what the server keeps of them
// (api/_analytics.js eventsOf with the names the code names).
//
//   node tests/fixtures/insights/start_how_check.mjs '{"entries": {"wasm": [transferSize, encodedBodySize],
//     "pck": [...]}, "renderer": "ANGLE (...)" | null, "debugInfo": true, "threads": true, "start": {...}}'
//
// "start", when given, is put there instead of startHow's answer (a page's own words, as anybody can send).
// Prints one JSON object: {start, rows: [[surface, kind, name, n, ms, ok]...], kept, refused, asked}.
import { mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

const given = JSON.parse(process.argv[2] || "{}");
const root = new URL("../../../", import.meta.url);
const shell = readFileSync(new URL("src/boot/shell.html", root), "utf8");
// The shell's two functions, as written.
const body = (name) => {
  const at = shell.indexOf(`\tfunction ${name}(`);
  if (at < 0) throw new Error(`shell.html has no ${name}`);
  const end = shell.indexOf("\n\t}\n", at);
  return shell.slice(at, end + 3);
};
const PAGE = "https://brickworks.diy";
const WASM = "/e/0123456789abcdef/index.wasm";
const PACK = "/b/abcdef012/index.pck";
const entries = {};
for (const [file, at] of [["wasm", WASM], ["pck", PACK]]) {
  const sizes = given.entries?.[file];
  if (sizes) entries[`${PAGE}${at}`] = [{ transferSize: sizes[0], encodedBodySize: sizes[1] }];
}
// Chromium and WebKit say "WebKit WebGL" for RENDERER and name it through the extension; Firefox names it
// there ("plain") and calls the extension deprecated. "asked" keeps which extensions were asked for.
const asked = [];
const gl = given.renderer === null ? null : {
  RENDERER: 0x1f01,
  getExtension: (name) => {
    asked.push(name);
    return name === "WEBGL_debug_renderer_info" && given.debugInfo !== false ? { UNMASKED_RENDERER_WEBGL: 0x9246 } : null;
  },
  getParameter: (which) => (which === 0x9246 ? given.renderer : given.plain || "WebKit WebGL"),
};
const stubs = {
  chosen: { wasm: `${PAGE}${WASM}`, threads: given.threads !== false },
  GODOT_CONFIG: { executable: "/b/abcdef012/index", canvas: { getContext: (kind) => (kind === "webgl2" ? gl : null) } },
  performance: { getEntriesByName: (href) => entries[href] || [] },
  location: { href: `${PAGE}/app` },
};
const startHow = new Function(...Object.keys(stubs), `${body("fromTheCache")}\n${body("startHow")}\nreturn startHow();`)(
  ...Object.values(stubs));

const handlers = [];
const sent = [];
globalThis.window = globalThis;
globalThis.location = new URL(`${PAGE}/app`);
globalThis.document = { querySelector: () => null, documentElement: { lang: "en" }, referrer: "", visibilityState: "visible" };
const stored = new Map([["brickworks.counting", "yes"]]);
globalThis.localStorage = { getItem: (key) => stored.get(key) ?? null, setItem: (key, value) => stored.set(key, String(value)) };
const session = new Map();
globalThis.sessionStorage = { getItem: (key) => session.get(key) ?? null, setItem: (key, value) => session.set(key, String(value)),
  removeItem: (key) => session.delete(key) };
globalThis.screen = { width: 1280, height: 800 };
globalThis.addEventListener = (type, fn) => handlers.push([type, fn]);
globalThis.dispatchEvent = (event) => {
  for (const [type, fn] of handlers) if (type === event.type) fn(event);
  return true;
};
globalThis.Event = class { constructor(type) { this.type = type; } };
globalThis.setInterval = () => 0;
globalThis.setTimeout = () => 0;
globalThis.requestAnimationFrame = () => 0;
globalThis.history = { pushState() {}, replaceState() {} };
globalThis.fetch = (url, init) => {
  sent.push(String(init?.body || ""));
  return Promise.resolve({ ok: true, status: 204 });
};
globalThis.brickworksWrote = () => {};
globalThis.brickworksBoot = { compiled: 2800, made: 2850, ready: 2875, catalogue: 3156, ui: 4493.4 };
globalThis.brickworksEngine = { threads: given.threads !== false, start: given.start ?? startHow };
globalThis.brickworksState = { mode: "select" };
globalThis.brickworksAccount = { state: "signed_out" };

const here = mkdtempSync(join(tmpdir(), "starthow-"));
const web = new URL("web/", root);
writeFileSync(join(here, "counting.mjs"), readFileSync(new URL("counting.js", web), "utf8"));
writeFileSync(join(here, "tally.mjs"), readFileSync(new URL("tally.js", web), "utf8")
  .replaceAll('"/counting.js"', JSON.stringify(pathToFileURL(join(here, "counting.mjs")).href))
  .replaceAll('"/counting-ask.js"', '"data:text/javascript,export const ask = () => {}"'));
await import(pathToFileURL(join(here, "tally.mjs")).href);
for (const [type, fn] of handlers) if (type === "pagehide") fn({});
const events = sent.flatMap((text) => JSON.parse(text).e || []);
const analytics = await import(new URL("api/_analytics.js", root).href);
const sets = await analytics.namesKnown();
const rows = events.filter((row) => row[1] === "load" && /^studio_ui/.test(row[2]));
// Names the code never makes, and the studio's on the site's surface: never kept.
const refused = analytics.eventsOf([["studio", "load", "studio_ui_hot_threads_gpu", 1, 10, null],
  ["studio", "load", "studio_ui_warm_threads_gpu_mb", 1, 10, null], ["studio", "load", "studio_ui_warm_gpu", 1, 10, null],
  ["site", "load", "studio_ui_warm_threads_gpu", 1, 10, null]], sets);
process.stdout.write(`${JSON.stringify({ start: startHow, rows, kept: analytics.eventsOf(rows, sets), refused, asked })}\n`);
process.exit(0);
