// phonefeel4_store_check.mjs SHELL [case ...] : pfrev3's store check
// (branch pfrev3, 91a196a6a, tools/web/pfrev3_store_check.mjs) with the
// app's half that phonefeel4 adds played too: the app puts a reader of its
// own files on the page (src/main.gd, _PAGE_READS_FILES:
// window.brickworksFileHeld), and the page asks it whether a write it waits on
// is still the tab's to store. NO_APP_READER=1 plays an app without it (a
// build before phonefeel4). Two cases more: a write told after the engine
// read its list of files, whose sync deletes the stored copy, is not said
// stored (told_after_the_list); and a file put back to the bytes the store
// holds is (back_to_stored_bytes).
//
// phonefeel5 (pfrev4 F2): a Save this tab holds back because a newer build
// is live is never replaced by another tab's save of it, nor removed by
// another tab's delete, and closing still asks (held_back_then_saved_elsewhere,
// held_back_then_deleted_elsewhere). APP_READER_NAME plays the reader under
// another page name (brickworksHolds for 9d26242ee's shell).
//
// pfrev3's words follow.
//
// pfrev3_store_check.mjs SHELL [case ...] : the page's whole storage script
// (src/boot/shell.html, from `const unstored = new Map();` to the tab's
// "used" clock: the watch, beforeunload, the IndexedDB put/delete/get
// overrides, pull and the newer-build hold) and its drawing-lost handler,
// run as written for one or two tabs over ONE IndexedDB (fake-indexeddb)
// laid out as Emscripten's IDBFS lays it out, with each tab's engine played
// here: its own MEMFS (path -> bytes, mtime), copyToFS, and a sync that is
// IDBFS.syncfs's (local mtimes read first, the remote set read, then every
// file whose time differs put and every file gone deleted, through the
// page's overrides, in one readwrite transaction).
//   FAKE_INDEXEDDB=/path/to/node_modules/fake-indexeddb/auto/index.mjs \
//     node tools/web/pfrev3_store_check.mjs src/boot/shell.html [case ...]
// Pure node, no browser. Each case prints what the page says and what the
// store and the tab hold, byte for byte, and a verdict; exit 1 on any FAIL.
//
// pfrev3 (2026-11-30), the third review of the phone-feel line (phonefeel3,
// f61ef87fc): "stored" by the bytes' hash is right for a write that lands,
// but a told write whose path is gone before the watch saw it land (Undo
// of a delete, a rename) is never stored, and the drawing-lost screen then
// says for the rest of the page's life that a reload would lose work the
// store holds byte for byte; and a tab whose landed save another tab wrote
// over in the next second never copies that save in (pull skips any path
// still unstored), so its next Save goes over it unasked.
import { readFileSync } from "node:fs";
import { createHash, webcrypto } from "node:crypto";
await import(process.env.FAKE_INDEXEDDB || "fake-indexeddb/auto");

const shellPath = process.argv[2];
const only = process.argv.slice(3);
const shell = readFileSync(shellPath, "utf8");
const from = shell.indexOf("const unstored = new Map();");
const to = shell.indexOf("// When the person last used this tab");
if (from < 0 || to < from) { console.log("storage code not found"); process.exit(2); }
const storeCode = shell.slice(from, to);
// The drawing-lost handler, from its own declarations to its end (none in
// builds before the phone-feel line: live's page has Godot's alert).
const lostMarks = ["const STORE_WAIT_MS = 10000;", "let lost = false;\n\twindow.addEventListener(\"webglcontextlost\""];
const lostFrom = Math.min(...lostMarks.map((m) => shell.indexOf(m)).filter((i) => i >= 0));
const lostCode = Number.isFinite(lostFrom)
  ? shell.slice(lostFrom, shell.indexOf("}, true);", shell.indexOf('window.addEventListener("webglcontextlost"', lostFrom)) + "}, true);".length)
  : null;

const USER = "/userfs/godot/app_userdata/Brickworks";
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const utf8 = (text) => new TextEncoder().encode(text);
const hex = (bytes) => createHash("sha256").update(Buffer.from(bytes)).digest("hex");
const RealProto = {
  get: IDBObjectStore.prototype.get, put: IDBObjectStore.prototype.put,
  delete: IDBObjectStore.prototype.delete, count: IDBObjectStore.prototype.count,
};
let clock = Date.now();
const now = () => { clock = Math.max(Date.now(), clock + 1); return clock; };

function openDb() {
  return new Promise((done, fail) => {
    const open = indexedDB.open("/userfs", 21);
    open.onupgradeneeded = () => {
      const store = open.result.createObjectStore("FILE_DATA");
      store.createIndex("timestamp", "timestamp", { unique: false });
    };
    open.onsuccess = () => done(open.result);
    open.onerror = () => fail(open.error);
  });
}
// What the store holds: path -> text.
async function storeNow() {
  const db = await openDb();
  const out = new Map();
  await new Promise((done) => {
    const tx = db.transaction("FILE_DATA", "readonly");
    const req = tx.objectStore("FILE_DATA").openCursor();
    req.onsuccess = () => {
      const c = req.result;
      if (!c) return;
      const v = c.value;
      if (v && v.contents) out.set(String(c.key), new TextDecoder().decode(new Uint8Array(v.contents.buffer, v.contents.byteOffset, v.contents.byteLength)));
      c.continue();
    };
    tx.oncomplete = done;
  });
  db.close();
  return out;
}
async function seed(files) {
  const db = await openDb();
  await new Promise((done) => {
    const tx = db.transaction("FILE_DATA", "readwrite");
    for (const [path, text] of files) {
      const u = utf8(text);
      RealProto.put.call(tx.objectStore("FILE_DATA"), { timestamp: new Date(now()), mode: 33206, contents: new Int8Array(u.buffer) }, path);
    }
    tx.oncomplete = done;
  });
  db.close();
}

// One tab: the page's storage script and lost handler, and its engine.
class Tab {
  constructor(id) {
    this.id = id;
    this.files = new Map(); // MEMFS: path -> { bytes, mtime }
    this.shim = { prototype: { ...RealProto } };
    this.listeners = {};
    this.reloads = 0;
    const tab = this;
    // The page's crypto, its digest swappable (a slow hash, for a case).
    this.digest = (alg, data) => webcrypto.subtle.digest(alg, data);
    this.crypto = { subtle: { digest: (alg, data) => tab.digest(alg, data) }, getRandomValues: (a) => webcrypto.getRandomValues(a) };
    this.win = {
      brickworksTab: id, BroadcastChannel, crypto: this.crypto,
      addEventListener(kind, fn) { (tab.listeners[kind] = tab.listeners[kind] || []).push(fn); },
    };
    // The app's reader of its own files, put on the page from the engine's
    // scope as src/main.gd's _PAGE_READS_FILES puts it: FS.stat (no file:
    // null), then FS.readFile where the length is the one asked about.
    if (process.env.NO_APP_READER !== "1") {
      this.win[process.env.APP_READER_NAME || "brickworksFileHeld"] = (path, size) => {
        const f = tab.files.get(String(path));
        if (!f) return null;
        return f.bytes.length === size ? f.bytes.slice() : true;
      };
    }
    this.doc = {
      visibilityState: "visible", hidden: false,
      addEventListener(kind, fn) { (tab.listeners["doc:" + kind] = tab.listeners["doc:" + kind] || []).push(fn); },
    };
    this.engine = {
      // Engine.copyToFS: FS.writeFile, so the file's time is now.
      copyToFS(path, buffer) { tab.files.set(path, { bytes: new Uint8Array(buffer).slice(), mtime: now() }); },
    };
    const params = ["window", "document", "indexedDB", "IDBObjectStore", "IDBKeyRange", "BroadcastChannel", "engine",
      "GODOT_CONFIG", "location", "fetch", "navigator", "localStorage", "crypto", "setInterval"];
    const accessor = "\n;return { start: function () { started = true; }, unstored: unstored, writing: writing,"
      + " freeze: function () { newer = 'newer'; frozenAt = Date.now(); }, held: heldBack };";
    this.api = new Function(...params, storeCode + accessor)(
      this.win, this.doc, indexedDB, this.shim, IDBKeyRange, BroadcastChannel, this.engine,
      { executable: "/b/abc/index" }, { href: "http://127.0.0.1/b/abc/index.html", reload() {} },
      () => Promise.resolve({ ok: false }), { userAgent: "node" }, { getItem() { return null; }, setItem() {} },
      this.crypto, () => 0);
    if (lostCode) {
      this.note = { textContent: "", classList: { remove() {}, add() {} }, after(b) { tab.button = b; } };
      const doc = {
        visibilityState: "visible",
        getElementById: (name) => (name === "note" ? this.note : name === "boot" ? { classList: { remove() {} } } : null),
        createElement: () => ({ addEventListener(k, f) { this["on" + k] = f; }, textContent: "" }),
        addEventListener: () => {},
      };
      this.canvas = {};
      const session = { getItem() { return null; }, setItem() {} };
      new Function("window", "document", "canvas", "loaderSays", "bootTips", "bootWall", "sessionStorage", "location", lostCode)(
        this.win, doc, this.canvas, (w) => w, { stop() {} }, { hold() {} }, session, { reload() { tab.reloads++; } });
    }
  }
  // The engine reading what is stored as the page starts (IDBFS populate):
  // in a readwrite transaction, through the page's get.
  async populate() {
    const db = await openDb();
    await new Promise((done) => {
      const tx = db.transaction("FILE_DATA", "readwrite");
      const store = tx.objectStore("FILE_DATA");
      const keys = store.getAllKeys();
      keys.onsuccess = () => {
        for (const key of keys.result) {
          const r = this.shim.prototype.get.call(store, key);
          r.onsuccess = () => {
            const e = r.result;
            if (e && e.contents) this.files.set(String(key), { bytes: new Uint8Array(e.contents.buffer.slice(0)), mtime: e.timestamp.getTime() });
          };
        }
      };
      tx.oncomplete = done;
    });
    db.close();
    this.api.start();
  }
  // A file the app wrote, told to the page as ModelStore._tell_page_wrote
  // tells it (its length and its bytes' SHA-256).
  write(path, text, tell = true) {
    const bytes = utf8(text);
    this.files.set(path, { bytes, mtime: now() });
    if (tell) this.win.brickworksWrote(path, bytes.length, hex(bytes));
  }
  remove(path) { this.files.delete(path); }
  text(path) { const f = this.files.get(path); return f ? new TextDecoder().decode(f.bytes) : null; }
  // IDBFS.syncfs(false): getLocalSet (now), getRemoteSet (a read), reconcile.
  // [between]: what the app does after the list was read and before the
  // reconcile (phonefeel4: a write told then).
  async sync(between = null) {
    const local = new Map(Array.from(this.files, ([p, f]) => [p, f.mtime]));
    const db = await openDb();
    const remote = await new Promise((done) => {
      const out = new Map();
      const tx = db.transaction("FILE_DATA", "readonly");
      const req = tx.objectStore("FILE_DATA").index("timestamp").openKeyCursor();
      req.onsuccess = () => {
        const c = req.result;
        if (!c) return;
        out.set(String(c.primaryKey), c.key.getTime());
        c.continue();
      };
      tx.oncomplete = () => done(out);
    });
    if (between) await between();
    const create = Array.from(local.keys()).filter((p) => remote.get(p) !== local.get(p)).sort();
    const gone = Array.from(remote.keys()).filter((p) => !local.has(p)).sort().reverse();
    await new Promise((done) => {
      const tx = db.transaction("FILE_DATA", "readwrite");
      const store = tx.objectStore("FILE_DATA");
      for (const p of create) {
        const f = this.files.get(p);
        if (!f) continue;
        this.shim.prototype.put.call(store, { timestamp: new Date(f.mtime), mode: 33206, contents: new Int8Array(f.bytes.slice().buffer) }, p);
      }
      for (const p of gone) this.shim.prototype.delete.call(store, p);
      tx.oncomplete = done;
      tx.onerror = done;
      tx.onabort = done;
    });
    db.close();
  }
  lose() {
    for (const fn of this.listeners.webglcontextlost || []) {
      fn({ target: this.canvas, preventDefault() {}, stopImmediatePropagation() {} });
    }
  }
  said() { return this.win.brickworksDrawingSaid || ""; }
  unstored() { return this.win.brickworksUnstored(); }
  // Whether every file this tab holds is in the store, byte for byte.
  async allStored() {
    const held = await storeNow();
    for (const [p] of this.files) if (held.get(p) !== this.text(p)) return false;
    return true;
  }
}

async function clear() {
  const db = await openDb();
  await new Promise((done) => {
    const tx = db.transaction("FILE_DATA", "readwrite");
    tx.objectStore("FILE_DATA").clear();
    tx.oncomplete = done;
  });
  db.close();
}

const rows = [];
function report(name, ok, detail) {
  rows.push({ name, ok });
  console.log(`${ok ? "ok  " : "FAIL"} ${name}: ${JSON.stringify(detail)}`);
}
const KEPT = /Your work is kept/;
const model = (title, x, colour = 4) => `0 ${title}\n0 Name: ${title}.ldr\n1 ${colour} ${x} 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n`;
const SAVE = (name) => `${USER}/saves/${name}.ldr`;
const AUTO = (tab) => `${USER}/sessions/${tab}/autosave.ldr`;

const cases = {
  // F1: a saved model deleted, and Undo pressed before the page's watch saw
  // the copy kept for Undo land (it reads once at the tell, then every
  // second). put_back removes that copy: its told write is never stored.
  async undo_delete() {
    const a = new Tab("aaaa");
    await a.populate();
    a.write(AUTO("aaaa"), model("Car", 20));
    a.write(SAVE("Car"), model("Car", 20));
    await a.sync();
    await wait(1500);
    const before = a.unstored();
    // Delete: the copy kept for Undo written (told), the saved file removed.
    const kept = `${USER}/sessions/aaaa/deleted/${Date.now()}-Car.ldr`;
    a.write(kept, model("Car", 20));
    a.remove(SAVE("Car"));
    await wait(16);
    await a.sync();
    // Undo 300 ms later: the saved model written again (told), the copy removed.
    await wait(300);
    a.write(SAVE("Car"), model("Car", 20));
    a.remove(kept);
    await wait(16);
    await a.sync();
    await wait(4000);
    const stuck = a.unstored();
    const every = await a.allStored();
    const lostWords = { said: "", button: "" };
    if (lostCode) {
      a.lose();
      await wait(12500);
      lostWords.said = a.said();
      lostWords.button = a.button ? a.button.textContent : "";
    }
    const falseUnstored = every && stuck > 0;
    report("F1 delete then Undo within 0.3 s: the page says unstored for good though the store holds every byte",
      !falseUnstored && (!lostCode || KEPT.test(lostWords.said)),
      { unstored_before: before, unstored_4s_after: stuck, store_holds_every_file_the_tab_holds: every,
        drawing_lost_words_12s_later: lostWords.said, button: lostWords.button, reloads_of_its_own: a.reloads,
        beforeunload_asks: a.unstored() > 0 });
  },
  // F1b: Save, then a rename before the next sync (the app's syncs go one
  // after another, so a Save and a rename a moment apart share one): the
  // Save's told write is never in the store, and the engine no longer holds it.
  async rename_after_save() {
    const a = new Tab("bbbb");
    await a.populate();
    a.write(AUTO("bbbb"), model("Car", 20));
    a.write(SAVE("Car"), model("Car", 20));
    await a.sync();
    await wait(1500);
    a.write(SAVE("Car"), model("Car", 40)); // Save, a brick moved one stud
    // rename_saved: the new name written (told), the old file removed.
    a.write(SAVE("Van"), model("Van", 40));
    a.remove(SAVE("Car"));
    await wait(16);
    await a.sync();
    await wait(4000);
    const stuck = a.unstored();
    const every = await a.allStored();
    let said = "";
    if (lostCode) { a.lose(); await wait(1500); said = a.said(); }
    report("F1b Save then rename within 0.2 s: unstored for good though every byte is stored",
      !(every && stuck > 0) && (!lostCode || KEPT.test(said)),
      { unstored_4s_after: stuck, store_holds_every_file_the_tab_holds: every, drawing_lost_words: said });
  },
  // F2: two tabs of one model save it within a second, A's landing first and
  // B's over it before A's watch read again. A never copies B's save in.
  async two_tabs_overwritten() {
    await seed([[SAVE("Boat"), model("Boat", 20)]]);
    const a = new Tab("cccc");
    const b = new Tab("dddd");
    await a.populate();
    await b.populate();
    a.write(SAVE("Boat"), model("Boat", 20, 1)); // colour 4 -> 1, same length
    b.write(SAVE("Boat"), model("Boat", 40)); // x 20 -> 40, same length
    await wait(16);
    await a.sync();
    await wait(100);
    await b.sync();
    await wait(4000);
    const store = (await storeNow()).get(SAVE("Boat"));
    const aHolds = a.text(SAVE("Boat"));
    const aChanges = JSON.parse(a.win.brickworksTakeChanges());
    const heard = aChanges.some((c) => c.path === SAVE("Boat"));
    const unstoredThen = a.unstored();
    const storedThen = a.win.brickworksStored(SAVE("Boat"));
    // A's next Save. The app's check of the file (ModelStore.saved_elsewhere,
    // _saved_over_elsewhere) reads A's own MEMFS: changed by a copy in, it
    // asks first and writes nothing; never changed, A writes over B's save.
    let after = "A's app asks first (saved elsewhere): nothing written";
    if (!heard) {
      a.write(SAVE("Boat"), model("Boat", 20, 2));
      await wait(16);
      await a.sync();
      await wait(1500);
      after = (await storeNow()).get(SAVE("Boat")) === model("Boat", 40) ? "kept" : "written over unasked";
    }
    report("F2 two tabs save one model a moment apart: the overwritten tab hears of the other's save",
      heard,
      { store_holds_b: store === model("Boat", 40), a_engine_holds: aHolds === model("Boat", 40) ? "B's save" : "its own",
        a_told_the_app_of_b: heard, a_unstored_4s_after: unstoredThen, a_says_boat_stored: storedThen,
        b_save_at_a_next_save: after });
  },
  // F2b (the branch's aim, shown for balance): A's write still in its MEMFS
  // only (a hidden tab draws no frame, so no sync) when B's save of the same
  // model lands and is told; A comes back 130 s later and syncs.
  async two_tabs_hidden_pending() {
    await seed([[SAVE("Tug"), model("Tug", 20)]]);
    const a = new Tab("eeee");
    const b = new Tab("ffff");
    await a.populate();
    await b.populate();
    a.write(SAVE("Tug"), model("Tug", 20, 1));
    // pre261's pull skips a path this tab wrote for 2 min: played as 2 min gone.
    const realNow = Date.now;
    const skew = 130000;
    Date.now = () => realNow() + skew;
    b.write(SAVE("Tug"), model("Tug", 40));
    await wait(16);
    await b.sync();
    await wait(1500);
    const aHolds = a.text(SAVE("Tug"));
    Date.now = realNow;
    report("F2b a hidden tab's own write on its way is not replaced by another tab's copy",
      aHolds === model("Tug", 20, 1), { a_engine_holds: aHolds === model("Tug", 20, 1) ? "its own edit" : "B's copy (its edit gone)" });
  },
  // A write in flight while the watch hashes: the hash slowed to 400 ms, a
  // newer write told while the older one's bytes are hashed.
  async newer_while_hashing() {
    const a = new Tab("gggg");
    await a.populate();
    a.digest = (alg, data) => wait(400).then(() => webcrypto.subtle.digest(alg, data));
    a.write(AUTO("gggg"), model("Car", 20));
    await wait(16);
    await a.sync();
    await wait(1100); // the watch has read it and is hashing
    a.write(AUTO("gggg"), model("Car", 40)); // told, not landed
    await wait(2500);
    const said = a.win.brickworksStored(AUTO("gggg"));
    const store = (await storeNow()).get(AUTO("gggg"));
    report("a newer write told while the older is hashed is not said stored",
      !(said && store !== model("Car", 40)), { says_stored: said, store_holds_newer: store === model("Car", 40) });
  },
  // phonefeel4: why the page never drops a write on the engine's delete.
  // Car saved and stored, then deleted; the engine reads its list of files
  // (no Car), the app saves Car again (told) before the engine's reconcile,
  // and the reconcile deletes the stored Car. The new Car is in no storage.
  async told_after_the_list() {
    const a = new Tab("hhhh");
    await a.populate();
    a.write(SAVE("Car"), model("Car", 20));
    await a.sync();
    await wait(1500);
    a.remove(SAVE("Car"));
    await a.sync(async () => { a.write(SAVE("Car"), model("Car", 40)); });
    await wait(2500);
    const store = (await storeNow()).get(SAVE("Car"));
    const said = a.win.brickworksStored(SAVE("Car"));
    // The engine's next sync lands it.
    await a.sync();
    await wait(1500);
    const landed = a.win.brickworksStored(SAVE("Car"));
    const every = await a.allStored();
    report("a write told after the engine read its list, its stored copy deleted, is not said stored",
      !said && store === undefined && landed && every,
      { store_holds_car: store !== undefined, says_stored: said, says_stored_once_synced: landed, store_holds_every_file: every });
  },
  // A told write that is not stored, then the file put back to the bytes the
  // store holds before the engine synced: nothing of this tab's is unstored.
  async back_to_stored_bytes() {
    const a = new Tab("iiii");
    await a.populate();
    a.write(SAVE("Car"), model("Car", 20));
    await a.sync();
    await wait(1500);
    a.write(SAVE("Car"), model("Car", 40)); // told, never synced
    a.write(SAVE("Car"), model("Car", 20), false); // the stored bytes again, untold
    await wait(2500);
    const said = a.win.brickworksStored(SAVE("Car"));
    const every = await a.allStored();
    report("a file holding the very bytes the store holds is said stored",
      !(every && !said), { says_stored: said, store_holds_every_file: every, unstored: a.unstored() });
  },
  // pfrev4 F2: a newer build is live, so this tab's Save is held back (in no
  // storage at all), and another tab saves the same model.
  async held_back_then_saved_elsewhere() {
    await seed([[SAVE("Ship"), model("Ship", 20)]]);
    const a = new Tab("jjjj");
    const b = new Tab("kkkk");
    await a.populate();
    await b.populate();
    a.api.freeze();
    a.write(SAVE("Ship"), model("Ship", 20, 1));
    await wait(16);
    await a.sync();
    const held = a.api.held.has(SAVE("Ship"));
    b.write(SAVE("Ship"), model("Ship", 40));
    await wait(16);
    await b.sync();
    await wait(1500);
    const told = JSON.parse(a.win.brickworksTakeChanges()).filter((c) => c.path === SAVE("Ship"));
    const kept = a.text(SAVE("Ship")) === model("Ship", 20, 1);
    report("a held-back Save is not replaced by another tab's save of it, closing still asks, and the app is told",
      held && kept && a.unstored() > 0 && told.length === 1 && !told[0].gone,
      { held_back: held, a_engine_holds: kept ? "its own edit" : a.text(SAVE("Ship")) === model("Ship", 40) ? "B's save" : "something else",
        beforeunload_asks: a.unstored() > 0, a_app_told: told });
  },
  // Its sibling: the other tab deletes the model instead. The app removes a
  // file the page says is gone (main._watch_other_tabs), which took the
  // held-back edit with it, and with no file there nothing was waited on.
  async held_back_then_deleted_elsewhere() {
    await seed([[SAVE("Mill"), model("Mill", 20)]]);
    const a = new Tab("llll");
    const b = new Tab("mmmm");
    await a.populate();
    await b.populate();
    a.api.freeze();
    a.write(SAVE("Mill"), model("Mill", 20, 1));
    await wait(16);
    await a.sync();
    b.remove(SAVE("Mill"));
    await wait(16);
    await b.sync();
    await wait(1500);
    const storeHas = (await storeNow()).has(SAVE("Mill"));
    const told = JSON.parse(a.win.brickworksTakeChanges()).filter((c) => c.path === SAVE("Mill"));
    // The app, as main._watch_other_tabs does: a file told gone is removed.
    for (const c of told) if (c.gone) a.remove(c.path);
    await wait(1500);
    const kept = a.text(SAVE("Mill")) === model("Mill", 20, 1);
    report("a held-back Save is not removed by another tab's delete of it, and closing still asks",
      !storeHas && kept && a.unstored() > 0 && told.length === 1,
      { b_deleted_it_from_the_store: !storeHas, a_engine_holds: kept ? "its own edit" : "nothing", beforeunload_asks: a.unstored() > 0, a_app_told: told });
  },
};

const names = only.length ? only : Object.keys(cases);
for (const name of names) {
  await clear();
  try { await cases[name](); } catch (e) { report(name, false, { error: String(e && e.stack || e) }); }
}
const failed = rows.filter((r) => !r.ok).length;
console.log(`${shellPath}: ${failed} of ${rows.length} cases fail`);
process.exit(failed ? 1 : 0);
