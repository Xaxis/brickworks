// pfrev2_drawing_check.mjs SHELL [case ...] : the page's drawing-lost
// handler and its storage watch (src/boot/shell.html), both run as written,
// over an IndexedDB (fake-indexeddb) laid out as Emscripten's IDBFS lays it
// out. The engine's part is played as it is in the app: brickworksKeepNow
// writes the pending model (ModelStore.write_now -> _tell_page_wrote ->
// brickworksWrote, with its length and its bytes' SHA-256) and starts the
// engine's sync, which lands the file after LAND ms, or never (storage
// full).
//   FAKE_INDEXEDDB=/path/to/node_modules/fake-indexeddb/auto/index.mjs \
//     node tools/web/pfrev2_drawing_check.mjs src/boot/shell.html [case ...]
// Pure node, no browser (fake-indexeddb is not in tools/web's packages:
// name any copy of it).
//
// Each case, watched every 50 ms: whether the page reloaded on its own, and
// whether its words were true at every moment: "Your work is kept" only
// while the store holds the latest model, and the words back to kept once
// it lands. Exit 1 on any case that fails. Before phonefeel3 the page
// reloaded by itself once its watch said stored, and the watch took an
// older copy of the same length for the newer one: a one-stud move lost
// within a second, so pfrev2 made the reload the person's. Since reds9
// (2026-12-10) the page reloads by itself again, on the byte-exact watch:
// once, at the moment the store holds the latest model and the page is in
// view, never while it holds an older copy (lost_by_reload), never again in
// the same tab within five minutes (the drawing taken at every load), and
// never in a tab whose sessionStorage cannot count it. Each case says
// whether it is to reload (reopen).
import { readFileSync } from "node:fs";
import { createHash } from "node:crypto";
await import(process.env.FAKE_INDEXEDDB || "fake-indexeddb/auto");

const shell = readFileSync(process.argv[2], "utf8");
function cut(fromMarks, endMark, endAfter) {
	const from = Math.min(...fromMarks.map((m) => shell.indexOf(m)).filter((i) => i >= 0));
	const at = shell.indexOf(endMark, from);
	const end = shell.indexOf(endAfter, at) + endAfter.length;
	if (!Number.isFinite(from) || at < 0 || end < at) throw new Error("not found: " + fromMarks[0]);
	return shell.slice(from, end);
}
const watchCode = cut(["const unstored = new Map();"],
	'window.addEventListener("beforeunload", function (event) {', "});");
// From the handler's own declarations (before phonefeel3 its timings and
// reload counting; since reds9 its reopen key and gap) to its end.
const lostCode = cut(["const STORE_WAIT_MS = 10000;", "const REOPEN_KEY =", "let lost = false;\n\twindow.addEventListener(\"webglcontextlost\""],
	'window.addEventListener("webglcontextlost"', "}, true);");

const PATH = "/userfs/sessions/tab1/autosave.ldr";
const KEPT = /Your work is kept/;
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
function bytes(text) {
	const u = new TextEncoder().encode(text);
	return new Int8Array(u.buffer, u.byteOffset, u.byteLength);
}
const sha = (text) => createHash("sha256").update(Buffer.from(text, "utf8")).digest("hex");
async function db(name) {
	return new Promise((done) => {
		const open = indexedDB.open(name, 21);
		open.onupgradeneeded = () => {
			const store = open.result.createObjectStore("FILE_DATA");
			store.createIndex("timestamp", "timestamp", { unique: false });
		};
		open.onsuccess = () => done(open.result);
	});
}
async function land(name, text, at) {
	const d = await db(name);
	await new Promise((done) => {
		const tx = d.transaction("FILE_DATA", "readwrite");
		tx.objectStore("FILE_DATA").put({ timestamp: new Date(at), mode: 33206, contents: bytes(text) }, PATH);
		tx.oncomplete = done;
	});
	d.close();
}
async function storedText(name) {
	const d = await db(name);
	const v = await new Promise((done) => {
		const tx = d.transaction("FILE_DATA", "readonly");
		const r = tx.objectStore("FILE_DATA").get(PATH);
		r.onsuccess = () => done(r.result);
	});
	d.close();
	return v ? new TextDecoder().decode(new Uint8Array(v.contents.buffer, v.contents.byteOffset, v.contents.byteLength)) : null;
}
const model = (title, x) => `0 ${title}\n0 Name: ${title}.ldr\n1 4 ${x} 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n`;

// One page: its own window, document, IndexedDB name (one origin's /userfs
// is shared by a site's tabs, but each case here is its own origin).
function page(idbName, session, t0) {
	const said = [];
	const reloads = [];
	const listeners = {};
	const win = {
		crypto: globalThis.crypto,
		addEventListener(kind, fn) { (listeners[kind] = listeners[kind] || []).push(fn); },
	};
	const note = {
		textContent: "", classList: { remove() {} },
		after(el) { win.button = el; },
	};
	const doc = {
		visibilityState: "visible",
		getElementById(id) { return id === "note" ? note : id === "boot" ? { classList: { remove() {} } } : null; },
		createElement() { return { addEventListener(k, f) { this["on" + k] = f; } }; },
		addEventListener() {},
	};
	const canvas = {};
	const loaderSays = (english) => english;
	const bootTips = { stop() {} };
	const bootWall = { hold() {} };
	const location = { reload() { reloads.push(Date.now() - t0); } };
	const idb = { open: (_n) => indexedDB.open(idbName, 21) };
	new Function("window", "indexedDB", "writing", "crypto", watchCode)(win, idb, new Map(), globalThis.crypto);
	new Function("window", "document", "canvas", "loaderSays", "bootTips", "bootWall", "sessionStorage", "location", lostCode)(
		win, doc, canvas, loaderSays, bootTips, bootWall, session, location);
	// Every word the page puts in its note, in order.
	Object.defineProperty(win, "brickworksDrawingSaid", { set(v) { said.push([Date.now() - t0, v]); }, get() { return said.length ? said[said.length - 1][1] : ""; } });
	return {
		win, doc, said, reloads,
		lose() { for (const fn of listeners.webglcontextlost || []) fn({ target: canvas, preventDefault() {}, stopImmediatePropagation() {} }); },
	};
}
function sessionStore() {
	const m = new Map();
	return { getItem: (k) => (m.has(k) ? m.get(k) : null), setItem: (k, v) => m.set(k, String(v)) };
}

// A case: the last landed write (FIRST, landed GAP ms before the loss), then
// the pending edit (SECOND) written by brickworksKeepNow at the loss, its
// sync landing after LAND ms (null: never, the storage full).
// REOPEN: whether the page is to reload by itself (once, with the store
// holding the latest). HIDDEN: the page out of view for that many ms from
// the loss (a phone's tab in the background), reloading only once shown.
async function run(name, { first, second, gap, land: landMs, watchFor = 14000, session = sessionStore(), reopen, hidden = 0 }) {
	const idbName = "/userfs-" + name.replace(/\W+/g, "-");
	const t0 = Date.now();
	await land(idbName, first, t0 - gap);
	const p = page(idbName, session, t0);
	if (hidden) {
		p.doc.visibilityState = "hidden";
		setTimeout(() => { p.doc.visibilityState = "visible"; }, hidden + 300);
	}
	p.win.brickworksWrote(PATH, bytes(first).length, sha(first)); // the first write, told when it was made
	await wait(300);
	let landedAt = null;
	p.win.brickworksKeepNow = function () {
		p.win.brickworksWrote(PATH, bytes(second).length, sha(second));
		if (landMs !== null) setTimeout(() => { landedAt = Date.now() - t0; land(idbName, second, Date.now()); }, landMs);
	};
	p.lose();
	const end = Date.now() + watchFor;
	const atReload = [];
	const falseKept = [];
	while (Date.now() < end) {
		if (p.reloads.length > atReload.length) atReload.push((await storedText(idbName)) === second);
		const words = p.win.brickworksDrawingSaid || "";
		if (KEPT.test(words) && (await storedText(idbName)) !== second) falseKept.push(Date.now() - t0);
		await wait(50);
	}
	const last = p.win.brickworksDrawingSaid || "";
	const button = p.win.button ? p.win.button.textContent || "" : "";
	const landed = landMs !== null;
	// Landed: kept and Reload by the end; never landed: not kept, Reload anyway.
	const endTrue = landed ? KEPT.test(last) && button === "Reload" : !KEPT.test(last) && button === "Reload anyway";
	const out = {
		case: name, first_bytes: bytes(first).length, second_bytes: bytes(second).length, gap_ms: gap,
		land_ms: landMs, landed_at_ms: landedAt,
		reloaded_on_its_own_at_ms: p.reloads, store_held_latest_at_reload: atReload,
		said: p.said.map(([t, w]) => `${t} ms: ${w}`), button,
		kept_said_while_not_stored_at_ms: falseKept.slice(0, 3), false_kept_moments: falseKept.length,
		lost_by_reload: atReload.some((held) => !held), words_at_end_true: endTrue,
		reopen_wanted: Boolean(reopen), hidden_ms: hidden,
	};
	// Reopened: once, with the store holding the latest, and not before the
	// page was in view; else never.
	const reloadsTrue = reopen
		? p.reloads.length === 1 && !out.lost_by_reload && (!hidden || p.reloads[0] >= hidden)
		: p.reloads.length === 0;
	out.verdict = reloadsTrue && falseKept.length === 0 && endTrue ? "true" : "FAIL";
	console.log(JSON.stringify(out, null, 1));
	return out;
}

const want = process.argv.slice(3);
const cases = {
	same_full: { first: model("Pfrevone", 20), second: model("Zwotwoxy", 20), gap: 4000, land: null, reopen: false },
	same_slow20: { first: model("Car", 20), second: model("Car", 40), gap: 4000, land: 20000, watchFor: 24000, reopen: true },
	same_ok2s: { first: model("Car", 20), second: model("Car", 40), gap: 4000, land: 2000, reopen: true },
	other_full: { first: model("Car", 20), second: model("Car", 140), gap: 4000, land: null, reopen: false },
	other_land9000: { first: model("Car", 20), second: model("Car", 140), gap: 4000, land: 9000, reopen: true },
	other_land11500: { first: model("Car", 20), second: model("Car", 140), gap: 4000, land: 11500, reopen: true },
	same_gap12s_slow: { first: model("Car", 20), second: model("Car", 40), gap: 12000, land: 20000, watchFor: 24000, reopen: true },
	// Stored at once, but the page out of view for 4 s (a phone's tab in the
	// background): reopened only once it is shown.
	hidden_4s: { first: model("Car", 20), second: model("Car", 140), gap: 4000, land: 500, watchFor: 7000, hidden: 4000, reopen: true },
};
// The drawing taken at every load in one tab (sessionStorage kept across its
// reloads): the first loss reopens the studio, the next within five minutes
// waits on the person's Reload; and a tab whose sessionStorage cannot be
// written, which never reopens by itself (nothing could count its reloads).
const tab = sessionStore();
cases.f3_load1 = { first: model("Car", 20), second: model("Car", 140), gap: 4000, land: 500, watchFor: 3000, session: tab, reopen: true };
cases.f3_load2 = { first: model("Car", 20), second: model("Car", 160), gap: 4000, land: 500, watchFor: 3000, session: tab, reopen: false };
cases.f3_no_session = { first: model("Car", 20), second: model("Car", 140), gap: 4000, land: 500, watchFor: 3000, reopen: false,
	session: { getItem() { throw new Error("SecurityError"); }, setItem() { throw new Error("SecurityError"); } } };
const rows = [];
for (const [name, c] of Object.entries(cases)) {
	if (want.length && !want.includes(name)) continue;
	rows.push(await run(name, c));
}
console.log("SUMMARY");
for (const r of rows) {
	console.log(`${r.verdict === "true" ? "ok  " : "FAIL"} ${r.case}: reloads ${JSON.stringify(r.reloaded_on_its_own_at_ms)} lost_by_reload ${r.lost_by_reload}`
		+ ` false-kept moments ${r.false_kept_moments} button "${r.button}" last words: ${r.said[r.said.length - 1] || ""}`);
}
const failed = rows.filter((r) => r.verdict !== "true").length;
console.log(`${failed} of ${rows.length} cases fail`);
process.exit(failed ? 1 : 0);
