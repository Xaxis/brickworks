// One visit a page, however the tab keeps its storage (funnel, 2026-12-10):
// web/tally.js run for real in node (this browser said yes) on the studio's
// page, three beacons sent (each when the tab is hidden, with a save
// between), and the visit id each carried. With storage that keeps
// (sessionStorage as a browser has it) and with storage that throws at
// every touch, as Safari's at Block All Cookies: one iPad's two studio
// sessions were counted as 64 visits of 15 s on 12-10, a new visit at each
// beacon. What tests/test_insights.py asks.
//
//   node tests/fixtures/insights/visit_check.mjs keeps|throws
//
// Prints one JSON object: the beacons and their distinct visit ids.
import { mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

const how = process.argv[2] === "throws" ? "throws" : "keeps";
const web = new URL("../../../web/", import.meta.url);
const handlers = [];
const sent = [];
globalThis.window = globalThis;
globalThis.location = new URL("https://brickworks.diy/app");
globalThis.document = { querySelector: () => null, documentElement: { lang: "en" }, referrer: "", visibilityState: "visible" };
const kept = new Map([["brickworks.counting", "yes"]]);
globalThis.localStorage = { getItem: (key) => kept.get(key) ?? null, setItem: (key, value) => kept.set(key, String(value)) };
const session = new Map();
const refuse = () => {
  throw new Error("SecurityError: The operation is insecure.");
};
globalThis.sessionStorage = how === "throws" ? { getItem: refuse, setItem: refuse }
  : { getItem: (key) => session.get(key) ?? null, setItem: (key, value) => session.set(key, String(value)) };
globalThis.screen = { width: 1024, height: 768 };
globalThis.addEventListener = (type, fn) => handlers.push([type, fn]);
globalThis.dispatchEvent = (event) => {
  for (const [type, fn] of handlers) if (type === event.type) fn(event);
  return true;
};
globalThis.setInterval = () => 0;
globalThis.setTimeout = () => 0;
globalThis.requestAnimationFrame = () => 0;
globalThis.fetch = (url, init) => {
  sent.push(String(init?.body || ""));
  return Promise.resolve({ ok: true, status: 204 });
};
globalThis.brickworksWrote = () => {};
globalThis.brickworksBoot = { ui: 1000 };
globalThis.brickworksState = { mode: "select" };

const here = mkdtempSync(join(tmpdir(), "visit-"));
writeFileSync(join(here, "counting.mjs"), readFileSync(new URL("counting.js", web), "utf8"));
writeFileSync(join(here, "tally.mjs"), readFileSync(new URL("tally.js", web), "utf8")
  .replaceAll('"/counting.js"', JSON.stringify(pathToFileURL(join(here, "counting.mjs")).href))
  .replaceAll('"/counting-ask.js"', '"data:text/javascript,export const ask = () => {}"'));
await import(pathToFileURL(join(here, "tally.mjs")).href);

// Hidden three times, something done before each, as a person switches tabs.
for (let i = 0; i < 3; i += 1) {
  globalThis.dispatchEvent(new Event("brickworks:saved"));
  globalThis.document.visibilityState = "hidden";
  globalThis.dispatchEvent(new Event("visibilitychange"));
  globalThis.document.visibilityState = "visible";
  globalThis.dispatchEvent(new Event("visibilitychange"));
}
const ids = sent.map((body) => JSON.parse(body).v);
process.stdout.write(`${JSON.stringify({ how, beacons: sent.length, visits: [...new Set(ids)].length,
  firsts: sent.filter((body) => JSON.parse(body).first).length })}\n`);
process.exit(0);
