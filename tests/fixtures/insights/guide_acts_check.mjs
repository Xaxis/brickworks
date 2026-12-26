// The first build's guide, counted (guidecount): web/tally.js run for real in node as the studio (this browser said
// yes), given the acts the guide told (src/ui/first_build.gd FirstBuild._tell: [name, n, ms] each, as its `told`
// keeps them), each pushed to window.brickworksActs as the guide pushes it on the web, [early] before the counter
// loaded and [later] after. Then the page is left, and the beacons it sent are read: their act rows, and what the
// server keeps of them (api/_analytics.js eventsOf with the names the code names).
//
//   node tests/fixtures/insights/guide_acts_check.mjs '{"early": [[name, n, ms]...], "later": [[name, n, ms]...]}'
//   node tests/fixtures/insights/guide_acts_check.mjs @FILE     the same JSON in a file (Godot's OS.execute takes the
//                                                               quotes out of an argument)
//
// Prints one JSON object: {rows: [[surface, kind, name, n, ms, ok]...] the beacons' act rows in order, kept: those
// the server keeps, beacons: how many were sent}.
import { mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

const asked = process.argv[2] || "{}";
const given = JSON.parse(asked.startsWith("@") ? readFileSync(asked.slice(1), "utf8") : asked);
const web = new URL("../../../web/", import.meta.url);
const handlers = [];
const sent = [];
globalThis.window = globalThis;
globalThis.location = new URL("https://brickworks.diy/app");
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
globalThis.brickworksBoot = { ui: 1000 };
globalThis.brickworksState = { mode: "select" };
globalThis.brickworksAccount = { state: "signed_out" };

// As FirstBuild._tell pushes each on the web: JSON.stringify({name, n, ms}).
const push = ([name, n, ms]) => (0, eval)(`(window.brickworksActs = window.brickworksActs || []).push(${JSON.stringify({ name, n, ms })})`);
for (const one of given.early || []) push(one);
const here = mkdtempSync(join(tmpdir(), "guideacts-"));
writeFileSync(join(here, "counting.mjs"), readFileSync(new URL("counting.js", web), "utf8"));
writeFileSync(join(here, "tally.mjs"), readFileSync(new URL("tally.js", web), "utf8")
  .replaceAll('"/counting.js"', JSON.stringify(pathToFileURL(join(here, "counting.mjs")).href))
  .replaceAll('"/counting-ask.js"', '"data:text/javascript,export const ask = () => {}"'));
await import(pathToFileURL(join(here, "tally.mjs")).href);
for (const one of given.later || []) push(one);
for (const [type, fn] of handlers) if (type === "pagehide") fn({});
const events = sent.flatMap((body) => JSON.parse(body).e || []);
const analytics = await import(new URL("../../../api/_analytics.js", import.meta.url).href);
const sets = await analytics.namesKnown();
const rows = events.filter((row) => row[1] === "act");
process.stdout.write(`${JSON.stringify({ rows, kept: analytics.eventsOf(rows, sets), beacons: sent.length })}\n`);
process.exit(0);
