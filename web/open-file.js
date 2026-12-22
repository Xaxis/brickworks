// Open your own model file in the studio from a page of the site (filepages,
// 2026-12-16): /open-io, /open-lxf, /open-ldraw and /linux, the pages for
// what a person searches with a model already in hand. Their drop zone
// ([data-open-file]) takes a file dropped on it, or anywhere on the page, or
// chosen with its button; the file is kept in this site's own IndexedDB
// under an id ("brickworks-handed", store "files": {name, file, at}) and
// the page goes on to the studio at /app?handed=<id>, in the page's
// language. The studio's loader reads it from there as the engine starts
// and opens it in a tab of its own, as a file double-clicked on the desktop
// (src/boot/shell.html, TabSession.handed_file, Main._open_given). Nothing
// is uploaded to open it, and no account is asked for: keeping it
// afterwards asks to sign in, as the studio's Save always does.
//
// Any model file the studio opens is taken on any of the pages, whichever
// the page is about: Studio's .io, LDD's .lxf (and its .lxfml), LDraw's
// .ldr and .mpd, and an LDraw model saved as .dat, opened as the .ldr it
// is. Anything else is refused in words, and so is an empty file.
//
// A page for one of the studio's tools (searchpages, 2026-12-17) names it
// on its zone (data-open-for), and its file goes to that tool:
// /mosaic-maker's picture to the mosaic's panel, /3d-to-bricks' 3D model to
// Brickify's, /instructions-maker's model opened with its booklet beside it,
// /parts-list's with its parts list (/app?handed=<id>&for=<tool>:
// TabSession.handed_tool, Main._open_handed). Each takes the kinds its tool
// reads, up to the size it reads in a browser.
//
// A visitor with no file of their own (makerpages, 2026-12-22): a page's
// "See it with an example" ([data-open-example], the example's address)
// hands the page's own example to the studio as a chosen file is handed.
// /instructions-maker's example is laid out on the page (web/maker-example.js).
//
// On a phone or a tablet the chooser is asked for any file: iOS greys out
// every file whose kind it does not know (a .io, an .ldr) when the input
// names only those, so nobody could choose one there. What was chosen is
// still read by its name below, and refused in words if it is no model.
//
// Each act is counted as the page's (web/tally.js PAGE_ACTS): a file chosen
// and the example asked for, by the tool's page ("maker.instructions_file").
//
// What a check reads (tools/web/open_file_flow.mjs): window.brickworksOpenFile,
// {state: "choose" | "keeping" | "refused" | "handed", file, id, error}.

import { appAt, say } from "/card.js";

/// The files the studio opens (TabSession.MODEL_FILES), and LDraw's .dat.
const MODEL = new Set(["io", "lxf", "lxfml", "ldr", "mpd", "dat"]);
/// The biggest file handed over: the biggest the studio opens
/// (ModelFilePicker.MAX_BYTES). Bigger, it would be copied into the
/// engine's memory only to be refused there.
const MOST_BYTES = 16 * 1024 * 1024;
/// A model's kinds, its size and its refusals (any page without a tool).
const MODELS = {
  kinds: MODEL, most: MOST_BYTES,
  not: (file) => say("{file} is not a model file. Choose a BrickLink Studio file (.io), a LEGO® Digital Designer file (.lxf), or an LDraw file (.ldr or .mpd).", { file }),
  big: (file) => say("{file} is too big: the studio opens model files up to 16 MB.", { file }),
};
/// Each tool a page may hand its file to (TabSession.HANDED_TOOLS): the
/// kinds it reads, the most it takes in a browser, and its refusals.
const TOOLS = {
  // PickImage's pictures, up to its MAX_BYTES.
  mosaic: {
    kinds: new Set(["png", "jpg", "jpeg", "webp", "bmp"]), most: 24 * 1024 * 1024,
    not: (file) => say("{file} is not a picture the studio reads. Choose a PNG, JPEG, WebP or BMP picture.", { file }),
    big: (file) => say("{file} is too big: the studio takes pictures up to 24 MB.", { file }),
  },
  // MeshFile.KINDS, up to its WEB_MAX_BYTES.
  brickify: {
    kinds: new Set(["obj", "stl", "gltf", "glb", "ply", "3mf", "vox", "fbx"]), most: 32 * 1024 * 1024,
    not: (file) => say("{file} is not a 3D model Brickify reads. Choose an OBJ, STL, PLY, 3MF, VOX, FBX, glTF or GLB file.", { file }),
    big: (file) => say("{file} is too big: in a browser Brickify takes 3D models up to 32 MB.", { file }),
  },
  steps: MODELS,
  parts: MODELS,
};
/// How long a file nobody opened stays in the store.
const KEPT_MS = 60 * 60 * 1000;
const DB = "brickworks-handed";
const STORE = "files";

/// Each tool's page as its acts name it (web/tally.js PAGE_ACTS): the pages
/// with no tool (/open-io, /open-lxf, /open-ldraw, /linux) are "open".
const PAGE_OF = { steps: "instructions", parts: "parts_list", mosaic: "mosaic", brickify: "brickify" };
/// The kinds a phone's chooser is never asked to hide: its pictures.
const PICTURES = /^(?:\.(?:png|jpe?g|webp|bmp)|image\/(?:png|jpeg|webp|bmp|\*))$/;

const state = window.brickworksOpenFile = { state: "choose", file: "", id: "", error: "" };

/// "maker.[act]" counted as this page's act (web/tally.js PAGE_ACTS). Said
/// as the page goes on ([leaving]) before the counter has loaded here, it
/// is carried in the tab to the next page's counter (the studio's), as a
/// model page's Make your own version is.
export function saidAct(act, leaving = false) {
  const name = `maker.${act}`;
  if (leaving && !window.brickworksTallying) {
    try { sessionStorage.setItem("brickworks.acts.carried", name); } catch { /* not counted */ }
    return;
  }
  (window.brickworksActs ||= []).push(name);
}

const zone = document.querySelector("[data-open-file]");
if (zone) start(zone);

function start(zone) {
  const input = zone.querySelector("[data-open-input]");
  const pick = zone.querySelector("[data-open-pick]");
  const said = zone.querySelector("[data-open-said]");
  const tell = (words, refused) => {
    said.textContent = words;
    said.hidden = !words;
    said.classList.toggle("refused", Boolean(refused));
  };
  // A touch screen's chooser shows every file (iOS greyed a .io out).
  const kinds = (input.getAttribute("accept") || "").split(",").map((kind) => kind.trim()).filter(Boolean);
  if (matchMedia("(pointer: coarse)").matches && kinds.some((kind) => !PICTURES.test(kind))) input.removeAttribute("accept");
  pick?.addEventListener("click", () => input.click());
  input.addEventListener("change", () => {
    if (input.files?.length) take(input.files[0], tell);
    input.value = "";
  });
  // The page's own example, handed as a chosen file is.
  const example = zone.querySelector("[data-open-example]");
  example?.addEventListener("click", async () => {
    if (state.state === "keeping" || state.state === "handed") return;
    const at = example.dataset.openExample;
    const name = at.split("/").pop();
    tell(say("Opening {file} in the studio…", { file: name }));
    try {
      const reply = await fetch(at);
      if (!reply.ok) throw new Error(`${reply.status}`);
      await take(new File([await reply.blob()], name), tell, "example");
    } catch (trouble) {
      state.state = "refused";
      state.error = String(trouble?.message || trouble);
      tell(say("The example could not be fetched. Try again, or choose a file of your own."), true);
    }
  });
  // A file dropped anywhere on the page is this one's, never the browser's
  // to open in place of the page.
  let over = 0;
  const lit = (on) => zone.classList.toggle("over", on);
  const files = (event) => [...(event.dataTransfer?.types || [])].includes("Files");
  addEventListener("dragenter", (event) => {
    if (!files(event)) return;
    event.preventDefault();
    over += 1;
    lit(true);
  });
  addEventListener("dragover", (event) => {
    if (!files(event)) return;
    event.preventDefault();
    event.dataTransfer.dropEffect = "copy";
  });
  addEventListener("dragleave", () => {
    over = Math.max(0, over - 1);
    if (!over) lit(false);
  });
  addEventListener("drop", (event) => {
    if (!files(event)) return;
    event.preventDefault();
    over = 0;
    lit(false);
    const file = event.dataTransfer.files?.[0];
    if (file) take(file, tell);
  });
  // Back from the studio (the page kept by the browser): ready for another.
  addEventListener("pageshow", (event) => {
    if (!event.persisted) return;
    Object.assign(state, { state: "choose", file: "", id: "", error: "" });
    zone.classList.remove("busy");
    pick?.removeAttribute("disabled");
    tell("");
  });
}

/// [file] kept and handed to the studio, the page going on there; [act]
/// what is counted when it is: a file chosen or dropped, or the example.
async function take(file, tell, act = "file") {
  if (state.state === "keeping" || state.state === "handed") return;
  const name = String(file.name || "");
  const ext = (name.match(/\.([^./\\]+)$/) || ["", ""])[1].toLowerCase();
  const zone = document.querySelector("[data-open-file]");
  const tool = zone.dataset.openFor || "";
  const takes = TOOLS[tool] || MODELS;
  state.file = name;
  state.error = "";
  if (!takes.kinds.has(ext)) {
    state.state = "refused";
    return tell(takes.not(name), true);
  }
  if (!file.size) {
    state.state = "refused";
    return tell(say("{file} is empty, or could not be read.", { file: name }), true);
  }
  if (file.size > takes.most) {
    state.state = "refused";
    return tell(takes.big(name), true);
  }
  state.state = "keeping";
  zone.classList.add("busy");
  zone.querySelector("[data-open-pick]")?.setAttribute("disabled", "");
  tell(say("Opening {file} in the studio…", { file: name }));
  try {
    const id = await keep(file, ext === "dat" ? `${name.slice(0, -4)}.ldr` : name);
    state.id = id;
    state.state = "handed";
    saidAct(`${PAGE_OF[tool] || "open"}_${act}`, true);
    location.assign(appAt(TOOLS[tool] ? `handed=${id}&for=${tool}` : `handed=${id}`));
  } catch (trouble) {
    state.state = "refused";
    state.error = String(trouble?.message || trouble);
    zone.classList.remove("busy");
    zone.querySelector("[data-open-pick]")?.removeAttribute("disabled");
    tell(say("This browser could not pass {file} to the studio. Open the studio and drop it on its window instead.", { file: name }), true);
  }
}

/// [file] kept under a new id, as [name]; the id. Files older than KEPT_MS
/// that nobody opened go as it is kept.
function keep(file, name) {
  const id = [...crypto.getRandomValues(new Uint8Array(12))].map((b) => b.toString(36).padStart(2, "0")).join("").slice(0, 20);
  return new Promise((resolve, reject) => {
    const opening = indexedDB.open(DB, 1);
    opening.onupgradeneeded = () => opening.result.createObjectStore(STORE);
    opening.onerror = () => reject(opening.error);
    opening.onblocked = () => reject(new Error("blocked"));
    opening.onsuccess = () => {
      const db = opening.result;
      const tx = db.transaction(STORE, "readwrite");
      const store = tx.objectStore(STORE);
      const old = Date.now() - KEPT_MS;
      store.openCursor().onsuccess = (event) => {
        const cursor = event.target.result;
        if (!cursor) return;
        if (!(Number(cursor.value?.at) > old)) cursor.delete();
        cursor.continue();
      };
      store.put({ name, file, at: Date.now() }, id);
      tx.oncomplete = () => { db.close(); resolve(id); };
      tx.onerror = () => { db.close(); reject(tx.error); };
      tx.onabort = () => { db.close(); reject(tx.error || new Error("aborted")); };
    };
  });
}
