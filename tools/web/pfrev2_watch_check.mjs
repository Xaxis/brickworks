// pfrev2_watch_check.mjs SHELL : the page's own watch of the browser's
// storage (brickworksWrote / brickworksStored / brickworksUnstored,
// src/boot/shell.html) run as written, over an IndexedDB (fake-indexeddb)
// laid out as Emscripten's IDBFS lays it out: does it say a write has
// landed while the store holds an older copy of the file?
//   FAKE_INDEXEDDB=/path/to/node_modules/fake-indexeddb/auto/index.mjs \
//     node tools/web/pfrev2_watch_check.mjs src/boot/shell.html
// Pure node, no browser (fake-indexeddb is not in tools/web's packages:
// name any copy of it). Every write is told as the app tells it: its
// length and its bytes' SHA-256 (a page before phonefeel3 takes only the
// length). Exit 1 on any false "stored".
//
// pfrev2 (2026-11-30) found a page that matched a file by its length and a
// 10 s window: a copy of the same length written a few seconds before read
// as the newer write (3 of these 5). Stored is now the bytes' own hash.
import { readFileSync } from "node:fs";
import { createHash } from "node:crypto";
await import(process.env.FAKE_INDEXEDDB || "fake-indexeddb/auto");

const shell = readFileSync(process.argv[2], "utf8");
const from = shell.indexOf("const unstored = new Map();");
const endMark = 'window.addEventListener("beforeunload", function (event) {';
const end = shell.indexOf("});", shell.indexOf(endMark)) + 3;
if (from < 0 || end < from) { console.log("watch code not found"); process.exit(2); }
const code = shell.slice(from, end);

globalThis.window = globalThis;
const listeners = {};
globalThis.addEventListener = (k, f) => { (listeners[k] = listeners[k] || []).push(f); };
// The page's watch, verbatim, in a scope with `writing` as the page has it.
new Function("writing", "indexedDB", code)(new Map(), indexedDB);

const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const PATH = "/userfs/sessions/tab1/autosave.ldr";
function bytes(text) {
  const u = new TextEncoder().encode(text);
  return new Int8Array(u.buffer, u.byteOffset, u.byteLength);
}
const sha = (text) => createHash("sha256").update(Buffer.from(text, "utf8")).digest("hex");
const wrote = (text) => window.brickworksWrote(PATH, bytes(text).length, sha(text));
async function db() {
  return new Promise((done) => {
    const open = indexedDB.open("/userfs", 21);
    open.onupgradeneeded = () => {
      const store = open.result.createObjectStore("FILE_DATA");
      store.createIndex("timestamp", "timestamp", { unique: false });
    };
    open.onsuccess = () => done(open.result);
  });
}
async function land(text, at) {
  const d = await db();
  await new Promise((done) => {
    const tx = d.transaction("FILE_DATA", "readwrite");
    tx.objectStore("FILE_DATA").put({ timestamp: new Date(at), mode: 33206, contents: bytes(text) }, PATH);
    tx.oncomplete = done;
  });
  d.close();
}
async function storedText() {
  const d = await db();
  const v = await new Promise((done) => {
    const tx = d.transaction("FILE_DATA", "readonly");
    const r = tx.objectStore("FILE_DATA").get(PATH);
    r.onsuccess = () => done(r.result);
  });
  d.close();
  return v ? new TextDecoder().decode(new Uint8Array(v.contents.buffer, v.contents.byteOffset, v.contents.byteLength)) : null;
}
const model = (title, x) => `0 ${title}\n0 Name: ${title}.ldr\n1 4 ${x} 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n`;

const rows = [];
async function attack(name, first, second, gapMs) {
  // The first write lands (the engine's sync put it in the store), written
  // gapMs before the second is told (1.5 s from now).
  const t1 = Date.now() + 1500 - gapMs;
  await land(first, t1);
  wrote(first);
  await wait(1500);
  const firstStored = window.brickworksStored(PATH);
  // The second write is made (the app tells the page) but never lands:
  // the store is full, or the engine's sync is held. The store keeps the first.
  wrote(second);
  await wait(1500);
  const said = window.brickworksStored(PATH);
  // Then it lands: said stored now.
  await land(second, Date.now());
  await wait(1500);
  const saidLanded = window.brickworksStored(PATH);
  const out = { attack: name, first_bytes: bytes(first).length, second_bytes: bytes(second).length,
    first_written_ms_before_second: gapMs, first_stored: firstStored,
    page_says_second_stored_before_it_lands: said, page_says_stored_once_landed: saidLanded,
    verdict: said ? "FALSE: says stored, store holds the older copy"
      : saidLanded && firstStored ? "true" : "FALSE: a landed write never said stored" };
  rows.push(out);
  console.log(JSON.stringify(out));
  // Clear for the next attack.
  await land("", Date.now() - 60000);
  wrote("");
  await wait(1500);
}
await attack("same length, renamed 3 s after the last landed write", model("Pfrevone", 20), model("Zwotwoxy", 20), 3000);
await attack("same length, a brick moved one stud (20 -> 40) 3 s after", model("Car", 20), model("Car", 40), 3000);
await attack("same length, 9 s after", model("Car", 20), model("Car", 40), 9000);
await attack("same length, 11 s after", model("Car", 20), model("Car", 40), 11000);
await attack("other length, 3 s after", model("Car", 20), model("Car", 140), 3000);
const wrong = rows.filter((r) => r.verdict !== "true").length;
console.log(`false 'stored' or never stored: ${wrong} of ${rows.length}`);
process.exit(wrong ? 1 : 0);
