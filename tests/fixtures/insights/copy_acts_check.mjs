// A link's copy in the studio, counted step by step (loop2): web/tally.js run for real in node (this browser
// said yes) on the studio's page. The copy is made before the counter has loaded (the studio's first seconds),
// so its act waits in window.brickworksActs; Make your own version was pressed on the model's page before that
// page's counter loaded, so it is carried in the tab's sessionStorage. Then the change, the keep (twice, as the
// studio keeps at each pause), a made-up name and the share, each as the studio evaluates it on the page
// (src/account/account.gd tell_act, given as the arguments: opened, changed, kept, shared). Then the page is left.
//
//   node tests/fixtures/insights/copy_acts_check.mjs '<opened JS>' '<changed JS>' '<kept JS>' '<shared JS>'
//
// Prints one JSON object: each beacon row's surface, kind and name for the acts, and what is left carried.
import { mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

const [opened = "", changed = "", kept = "", shared = ""] = process.argv.slice(2);
const web = new URL("../../../web/", import.meta.url);
const handlers = [];
const sent = [];
globalThis.window = globalThis;
globalThis.location = new URL("https://brickworks.diy/app?copy=AbCdEfGhIj");
globalThis.document = { querySelector: () => null, documentElement: { lang: "en" }, referrer: "", visibilityState: "visible" };
const stored = new Map([["brickworks.counting", "yes"]]);
globalThis.localStorage = { getItem: (key) => stored.get(key) ?? null, setItem: (key, value) => stored.set(key, String(value)) };
const session = new Map([["brickworks.acts.carried", "model.make_own"]]);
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
globalThis.fetch = (url, init) => {
  sent.push(String(init?.body || ""));
  return Promise.resolve({ ok: true, status: 204 });
};
globalThis.brickworksWrote = () => {};
globalThis.brickworksBoot = { ui: 1000 };
globalThis.brickworksState = { mode: "select" };
globalThis.brickworksAccount = { state: "signed_out" };

// As JavaScriptBridge.eval runs what the studio says: in the page's own scope, the copy made before the counter.
(0, eval)(opened);
const here = mkdtempSync(join(tmpdir(), "copyacts-"));
writeFileSync(join(here, "counting.mjs"), readFileSync(new URL("counting.js", web), "utf8"));
writeFileSync(join(here, "tally.mjs"), readFileSync(new URL("tally.js", web), "utf8")
  .replaceAll('"/counting.js"', JSON.stringify(pathToFileURL(join(here, "counting.mjs")).href))
  .replaceAll('"/counting-ask.js"', '"data:text/javascript,export const ask = () => {}"'));
await import(pathToFileURL(join(here, "tally.mjs")).href);
(0, eval)(changed);
(0, eval)(kept);
(0, eval)(kept);
(0, eval)("(window.brickworksActs = window.brickworksActs || []).push(\"studio.made_up\")");
(0, eval)(shared);
for (const [type, fn] of handlers) if (type === "pagehide") fn({});
const rows = sent.flatMap((body) => JSON.parse(body).e || []);
process.stdout.write(`${JSON.stringify({
  acts: rows.filter((row) => row[1] === "act").map((row) => `${row[0]}:${row[2]}:${row[3]}`).sort(),
  carried: session.get("brickworks.acts.carried") ?? null,
})}\n`);
process.exit(0);
