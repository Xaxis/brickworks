// A sign-in and a sign-up made in the studio, counted: web/tally.js run for
// real in node (this browser said yes) on the studio's page, told what the
// studio evaluates on the page when a session is handed out there and when a
// new account answers its age question (src/account/account.gd tell_page,
// given as the arguments). Then the page is left, and its last beacon read.
// What tests/test_insights.py asks (loop1: 37 accounts made in 28 days, most
// at the studio's door, and 5 visits counted as signing in).
//
//   node tests/fixtures/insights/signin_check.mjs '<signed-in JS>' '<signed-up JS>'
//
// Prints one JSON object: the beacons' act rows and the studio's view.
import { mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

const [signedIn = "", signedUp = ""] = process.argv.slice(2);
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
globalThis.brickworksState = { mode: "place" };
globalThis.brickworksAccount = { state: "signed_out" };

const here = mkdtempSync(join(tmpdir(), "signin-"));
writeFileSync(join(here, "counting.mjs"), readFileSync(new URL("counting.js", web), "utf8"));
writeFileSync(join(here, "tally.mjs"), readFileSync(new URL("tally.js", web), "utf8")
  .replaceAll('"/counting.js"', JSON.stringify(pathToFileURL(join(here, "counting.mjs")).href))
  .replaceAll('"/counting-ask.js"', '"data:text/javascript,export const ask = () => {}"'));
await import(pathToFileURL(join(here, "tally.mjs")).href);

// As JavaScriptBridge.eval runs what the studio says: in the page's own scope.
globalThis.brickworksAccount = { state: "signed_in" };
(0, eval)(signedIn);
(0, eval)(signedUp);
for (const [type, fn] of handlers) if (type === "pagehide") fn({});
const rows = sent.flatMap((body) => JSON.parse(body).e || []);
process.stdout.write(`${JSON.stringify({
  beacons: sent.length,
  acts: rows.filter((row) => row[1] === "act").map((row) => row[2]).sort(),
  studio: rows.some((row) => row[1] === "view" && row[2] === "/app"),
})}\n`);
process.exit(0);
