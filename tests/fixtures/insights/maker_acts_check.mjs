// A tool page's acts, counted (makerpages): web/tally.js run for real in node (this browser said yes) on the page
// [href]. [carried] waits in the tab's sessionStorage, as a page that went on before its counter loaded leaves it;
// [early] were pushed to window.brickworksActs before the counter loaded, [later] after (each as JS the page or
// the studio runs: src/account/account.gd tell_act, web/open-file.js saidAct). Then the page is left.
//
//   node tests/fixtures/insights/maker_acts_check.mjs '{"href": "...", "carried": "...", "early": [...], "later": [...]}'
//
// Prints one JSON object: each beacon row's surface, kind and name for the acts, and what is left carried.
import { mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

const given = JSON.parse(process.argv[2] || "{}");
const web = new URL("../../../web/", import.meta.url);
const handlers = [];
const sent = [];
const studio = /\/app(?:\?|$)/.test(given.href);
globalThis.window = globalThis;
globalThis.location = new URL(given.href);
globalThis.document = { querySelector: () => null, documentElement: { lang: "en" }, referrer: "", visibilityState: "visible" };
const stored = new Map([["brickworks.counting", "yes"]]);
globalThis.localStorage = { getItem: (key) => stored.get(key) ?? null, setItem: (key, value) => stored.set(key, String(value)) };
const session = new Map(given.carried ? [["brickworks.acts.carried", given.carried]] : []);
globalThis.sessionStorage = { getItem: (key) => session.get(key) ?? null, setItem: (key, value) => session.set(key, String(value)),
  removeItem: (key) => session.delete(key) };
globalThis.screen = { width: 390, height: 844 };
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
if (studio) {
  globalThis.brickworksWrote = () => {};
  globalThis.brickworksBoot = { ui: 1000 };
  globalThis.brickworksState = { mode: "select" };
  globalThis.brickworksAccount = { state: "signed_out" };
}

for (const said of given.early || []) (0, eval)(said);
const here = mkdtempSync(join(tmpdir(), "makeracts-"));
writeFileSync(join(here, "counting.mjs"), readFileSync(new URL("counting.js", web), "utf8"));
writeFileSync(join(here, "tally.mjs"), readFileSync(new URL("tally.js", web), "utf8")
  .replaceAll('"/counting.js"', JSON.stringify(pathToFileURL(join(here, "counting.mjs")).href))
  .replaceAll('"/counting-ask.js"', '"data:text/javascript,export const ask = () => {}"'));
await import(pathToFileURL(join(here, "tally.mjs")).href);
for (const said of given.later || []) (0, eval)(said);
for (const [type, fn] of handlers) if (type === "pagehide") fn({});
const rows = sent.flatMap((body) => JSON.parse(body).e || []);
process.stdout.write(`${JSON.stringify({
  acts: rows.filter((row) => row[1] === "act").map((row) => `${row[0]}:${row[2]}:${row[3]}`).sort(),
  carried: session.get("brickworks.acts.carried") ?? null,
})}\n`);
process.exit(0);
