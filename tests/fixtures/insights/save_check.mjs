// A save in the studio, counted: web/tally.js run for real in node (this
// browser said yes), told what the studio tells the page at a person's save
// (ModelStore.SAVED_JS, given as the first argument) twice, and a write
// under models/ that is no save (the account's own download of a model, as
// the shell's brickworksWrote hears it, by the browser's path). Then the
// page is left, and its last beacon read. What tests/test_insights.py asks.
//
//   node tests/fixtures/insights/save_check.mjs '<the JS the studio evaluates>'
//
// Prints one JSON object: the beacons' save rows and first_save rows.
import { mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

const told = process.argv[2] || "";
const web = new URL("../../../web/", import.meta.url);
const handlers = [];
const sent = [];
globalThis.window = globalThis;
globalThis.location = new URL("https://brickworks.diy/app");
globalThis.document = { querySelector: () => null, documentElement: { lang: "en" }, referrer: "", visibilityState: "visible" };
const kept = new Map([["brickworks.counting", "yes"]]);
globalThis.localStorage = { getItem: (key) => kept.get(key) ?? null, setItem: (key, value) => kept.set(key, String(value)) };
const session = new Map();
globalThis.sessionStorage = { getItem: (key) => session.get(key) ?? null, setItem: (key, value) => session.set(key, String(value)) };
globalThis.screen = { width: 1280, height: 800 };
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
// The shell's own (src/boot/shell.html), which the studio calls for every
// file it writes: here it only listens.
globalThis.brickworksWrote = () => {};
globalThis.brickworksBoot = { ui: 1000 };
globalThis.brickworksState = { mode: "place" };

const here = mkdtempSync(join(tmpdir(), "saves-"));
writeFileSync(join(here, "counting.mjs"), readFileSync(new URL("counting.js", web), "utf8"));
writeFileSync(join(here, "tally.mjs"), readFileSync(new URL("tally.js", web), "utf8")
  .replaceAll('"/counting.js"', JSON.stringify(pathToFileURL(join(here, "counting.mjs")).href))
  .replaceAll('"/counting-ask.js"', '"data:text/javascript,export const ask = () => {}"'));
await import(pathToFileURL(join(here, "tally.mjs")).href);

// The account sends a model down: a write under models/, nobody's save.
globalThis.brickworksWrote("/userfs/godot/app_userdata/Brickworks/models/From the account.ldr", 120, "ab".repeat(32));
// Two saves, as JavaScriptBridge.eval runs what the studio says: in the page's own scope.
for (let i = 0; i < 2; i += 1) (0, eval)(told);
for (const [type, fn] of handlers) if (type === "pagehide") fn({});
const rows = sent.flatMap((body) => JSON.parse(body).e || []);
process.stdout.write(`${JSON.stringify({
  beacons: sent.length,
  saves: rows.filter((row) => row[1] === "save").map((row) => [row[2], row[3]]),
  first_saves: rows.filter((row) => row[1] === "milestone" && row[2] === "first_save").length,
  studio: rows.some((row) => row[1] === "view" && row[2] === "/app"),
})}\n`);
process.exit(0);
