// A model's or a set's steps on a page of their own (pagesteps, APP_UX14
// rank 2): /m/<id>/steps and /library/<id>/steps (api/_steps_page.js).
//
// The page carries the model packed for the 3D view and the step each of
// its parts is put down in (#steps-data). This draws the model as it stands
// at the step in the model page's own 3D view (web/viewer3d.js, given
// steps: the parts after it hidden, its own outlined), lists the parts the
// step adds with their pictures (web/part-pictures.js) and counts, and goes
// from step to step with Back and Next, the step bar, the keys (the arrows,
// space, Home and End, wherever the focus is not in the 3D view or a field)
// and a swipe across the parts. The step is in the link (?step=12), kept on
// this device for the next visit as the studio keeps a builder's place, and
// in Build it in the studio, which opens the studio at that step (a shared
// model's steps are the studio's own). Print makes a page a step: the model
// at each step and the parts it adds.
//
// What a check reads (tools/web/pagesteps_flow.mjs): window.brickworksSteps.

const say = (words, values = {}) => (globalThis.brickworksLang ? globalThis.brickworksLang.say(words) : words)
  .replace(/\{(\w+)\}/g, (all, name) => (name in values ? String(values[name]) : all));
const locale = () => globalThis.brickworksLang?.locale || document.documentElement.lang || "en";
const number = (n) => Number(n).toLocaleString(locale());

const data = JSON.parse(document.getElementById("steps-data")?.textContent || "null");
const body = document.body;
const shell = document.querySelector(".steps-3d");
const els = {
  n: document.querySelector("[data-step-n]"),
  prev: document.querySelector("[data-prev]"),
  next: document.querySelector("[data-next]"),
  range: document.querySelector("[data-range]"),
  parts: document.querySelector("[data-parts]"),
  fresh: document.querySelector("[data-new]"),
  build: document.querySelector("[data-build]"),
  print: document.querySelector("[data-print]"),
  pages: document.querySelector("[data-print-pages]"),
  side: document.querySelector(".steps-side"),
};
// Where this device was in it, kept as the studio keeps a builder's place.
const KEY = data ? `bw-steps:${data.kind}:${data.id}` : "";
const total = data ? Math.max(1, Number(data.steps) || 1) : 1;
const at = data ? Int32Array.from(data.at) : new Int32Array(0);
const check = window.brickworksSteps = { step: 0, total, times: [], parts: [], ready: false, errors: [] };

/// The step to open at: the link's, else this device's, else the first.
function firstStep() {
  const asked = Number(body.dataset.asked) || 0;
  if (asked) return asked;
  let kept = 0;
  try { kept = Number(localStorage.getItem(KEY)) || 0; } catch { kept = 0; }
  return kept >= 1 && kept <= total ? kept : 1;
}

// Each brick's mesh and colour, read from the packed scene's columns
// (tools/viewer/scene.js): what the step's parts list is made from.
let bricks = null;
async function bricksOf() {
  if (bricks) return bricks;
  const scene = data.scene;
  const raw = atob(scene.bricks);
  const bytes = new Uint8Array(raw.length);
  for (let i = 0; i < raw.length; i++) bytes[i] = raw.charCodeAt(i);
  const stream = new Blob([bytes]).stream().pipeThrough(new DecompressionStream("deflate"));
  const flat = new DataView(await new Response(stream).arrayBuffer());
  const n = scene.count;
  const mesh = new Uint16Array(n);
  const colour = new Uint16Array(n);
  for (let i = 0; i < n; i++) {
    mesh[i] = flat.getUint16(n * 4 + i * 2, true);
    colour[i] = flat.getUint16(n * 6 + i * 2, true);
  }
  bricks = { mesh, colour };
  return bricks;
}

/// The parts step [n] adds, by kind and colour, the most first.
function newParts(n) {
  if (!bricks) return [];
  const counts = new Map();
  for (let i = 0; i < at.length; i++) {
    if (at[i] !== n) continue;
    const key = bricks.mesh[i] * 65536 + bricks.colour[i];
    counts.set(key, (counts.get(key) || 0) + 1);
  }
  return [...counts].map(([key, count]) => ({ mesh: Math.floor(key / 65536), colour: key % 65536, count }))
    .sort((a, b) => b.count - a.count || a.mesh - b.mesh || a.colour - b.colour);
}

// The parts' pictures, drawn from the geometry the 3D view fetches.
let pictures = null;
const picturesReady = import("/part-pictures.js").then((made) => {
  const colours = Object.fromEntries(data.scene.colours.map((c) => [c[0], c[2]]));
  pictures = made.partPictures(data.scene.root, colours) || null;
}).catch(() => { pictures = null; });

/// One row of the step's parts: its picture, how many, its name and colour.
function partRow(lot) {
  const mesh = data.scene.meshes[lot.mesh] || [];
  const colour = data.scene.colours[lot.colour] || [];
  const item = document.createElement("li");
  item.className = "steps-part";
  const pic = document.createElement("span");
  pic.className = "pic";
  pic.style.setProperty("--swatch", `#${/^[0-9a-f]{6}$/i.test(String(colour[2])) ? colour[2] : "999999"}`);
  pic.setAttribute("aria-hidden", "true");
  const count = document.createElement("b");
  count.className = "steps-count";
  count.textContent = `${number(lot.count)}×`;
  const words = document.createElement("span");
  words.className = "steps-name";
  const name = document.createElement("span");
  name.textContent = String(mesh[2] || mesh[0] || say("A part"));
  const tint = document.createElement("small");
  tint.textContent = String(colour[1] || "");
  words.append(name, tint);
  item.append(pic, count, words);
  const lotFor = { mesh: String(mesh[1] || ""), colour: Number(colour[0]), hex: String(colour[2] || ""), part: String(mesh[0] || "") };
  picturesReady.then(() => {
    if (pictures && lotFor.mesh) pictures.want(pic, lotFor);
    else pic.dataset.picture = "none";
  });
  return item;
}

function drawParts(n) {
  const lots = newParts(n);
  check.parts = lots.map((lot) => ({ part: String(data.scene.meshes[lot.mesh]?.[0] || ""), colour: Number(data.scene.colours[lot.colour]?.[0]),
    count: lot.count }));
  const pieces = lots.reduce((sum, lot) => sum + lot.count, 0);
  els.fresh.textContent = pieces ? say("This step adds {n}:", { n: `${number(pieces)} ${say(pieces === 1 ? "part" : "parts")}` })
    : say("Nothing new to put on in this step.");
  els.parts.replaceChildren(...lots.map(partRow));
}

// ---------------------------------------------------------------------------
// The step shown, everywhere it is said.

let step = 0;
let view = null;
function go(n, how = "") {
  const next = Math.max(1, Math.min(total, Math.round(Number(n) || 1)));
  if (next === step && how !== "first") return;
  const started = performance.now();
  step = next;
  check.step = step;
  body.dataset.step = String(step);
  els.n.textContent = number(step);
  els.range.value = String(step);
  els.range.setAttribute("aria-valuetext", say("Step {n} of {steps}", { n: number(step), steps: number(total) }));
  els.prev.disabled = step <= 1;
  els.next.disabled = step >= total;
  if (data.kind === "model") {
    const to = `${data.app}${data.app.includes("?") ? "&" : "?"}step=${step}`;
    // Where it goes waits in data-app until a person points at it (web/theme.js).
    if (els.build.hasAttribute("data-app")) els.build.dataset.app = to;
    else els.build.href = to;
  }
  if (view) {
    view.toStep(step);
    keepStepPage();
  }
  if (bricks) drawParts(step);
  // The link says the step, and this device keeps it.
  const url = new URL(location.href);
  if (step === 1) url.searchParams.delete("step");
  else url.searchParams.set("step", String(step));
  history.replaceState(history.state, "", url);
  try { localStorage.setItem(KEY, String(step)); } catch { /* kept nowhere */ }
  if (how) check.times.push({ how, step, ms: Math.round(performance.now() - started) });
}

// ---------------------------------------------------------------------------
// The ways from step to step.

els.prev.addEventListener("click", () => go(step - 1, "button"));
els.next.addEventListener("click", () => go(step + 1, "button"));
els.range.addEventListener("input", () => go(Number(els.range.value), "bar"));

// The keys, wherever the focus is not where they mean something else: a
// field, the step bar (its own arrows), the 3D view (its arrows turn it), a
// button or a link (space presses it).
document.addEventListener("keydown", (event) => {
  if (event.defaultPrevented || event.altKey || event.ctrlKey || event.metaKey) return;
  const on = event.target instanceof Element ? event.target : null;
  if (on && on.closest("input, textarea, select, [contenteditable], .view3d .stage, dialog")) return;
  const pressable = on && on.closest("button, a, summary");
  const keys = {
    ArrowRight: () => go(step + 1, "key"), ArrowLeft: () => go(step - 1, "key"),
    PageDown: () => go(step + 1, "key"), PageUp: () => go(step - 1, "key"),
    Home: () => go(1, "key"), End: () => go(total, "key"),
    " ": pressable ? null : () => go(event.shiftKey ? step - 1 : step + 1, "key"),
  };
  const run = keys[event.key];
  if (!run) return;
  event.preventDefault();
  run();
});

// A swipe across the parts and the bar: left for the next step, right for
// the one before. Up and down stay the page's.
for (const area of [els.side, document.querySelector(".steps-bar")]) {
  if (!area) continue;
  let from = null;
  area.addEventListener("pointerdown", (event) => {
    if (event.pointerType === "mouse" || (event.target instanceof Element && event.target.closest("input"))) return;
    from = { x: event.clientX, y: event.clientY, t: performance.now() };
  }, { passive: true });
  area.addEventListener("pointerup", (event) => {
    if (!from) return;
    const dx = event.clientX - from.x;
    const dy = event.clientY - from.y;
    const quick = performance.now() - from.t < 800;
    from = null;
    if (quick && Math.abs(dx) > 48 && Math.abs(dx) > Math.abs(dy) * 1.5) go(dx < 0 ? step + 1 : step - 1, "swipe");
  });
  area.addEventListener("pointercancel", () => { from = null; });
}

// ---------------------------------------------------------------------------
// Print: a page a step, the model at it and the parts it adds.

const waitFor = (ready, most = 20000) => new Promise((done) => {
  const until = performance.now() + most;
  const look = () => (ready() || performance.now() > until ? done() : setTimeout(look, 50));
  look();
});
let printing = false;
// The booklet's pictures are blobs the page made (blob:), as its policy
// allows pictures (api/share.js pageCsp: img-src 'self' blob:; a data:
// address is refused, and printed as its words); let go when it is made
// again.
let made = [];
const urlOf = (blob) => {
  if (!blob) return "";
  const url = URL.createObjectURL(blob);
  made.push(url);
  return url;
};
const forget = () => {
  made.forEach((url) => URL.revokeObjectURL(url));
  made = [];
  partPics.clear();
};
// Each part's picture once for the whole booklet, by part and colour.
const partPics = new Map();
function partPicture(lot) {
  const mesh = data.scene.meshes[lot.mesh] || [];
  const colour = data.scene.colours[lot.colour] || [];
  const key = `${mesh[1]}:${colour[0]}`;
  if (!partPics.has(key)) {
    partPics.set(key, picturesReady.then(() => (pictures && pictures.pictureOf
      ? pictures.pictureOf({ mesh: String(mesh[1] || ""), colour: Number(colour[0]), hex: String(colour[2] || ""), part: String(mesh[0] || "") })
      : null)).then(urlOf, () => ""));
  }
  return partPics.get(key);
}
/// A picture of [url] said in [words], decoded before it is printed; "" for
/// none is no picture at all.
async function pictureEl(className, url, words) {
  const picture = document.createElement("img");
  picture.className = className;
  picture.alt = words;
  if (!url) return null;
  picture.src = url;
  await picture.decode().catch(() => check.errors.push(`print picture: ${words}`));
  return picture;
}
/// The model at step [s], drawn now, as a blob: address.
/// [plain]: without its new parts outlined (the cover).
async function stepPicture(s, plain = false) {
  view.toStep(s);
  await waitFor(() => view.ready());
  return urlOf(await view.snapshot(plain));
}
/// The booklet's cover: the model built, its name, its steps and parts.
async function coverPage() {
  const page = document.createElement("article");
  page.className = "booklet-page booklet-cover";
  const name = document.createElement("h1");
  name.textContent = data.name;
  const said = document.createElement("p");
  said.className = "booklet-said";
  said.textContent = `${say("Instructions")} · ${number(total)} ${say(total === 1 ? "step" : "steps")} · ${number(data.scene.count)} ${say(data.scene.count === 1 ? "part" : "parts")}`;
  const picture = await pictureEl("booklet-model", await stepPicture(total, true), data.name);
  page.append(name, said, ...(picture ? [picture] : []));
  return page;
}
/// Step [s]'s page, as a set's booklet lays one: its number, the parts it
/// adds in a box (each part's picture and how many), and the model at it.
async function stepPage(s) {
  const page = document.createElement("article");
  page.className = "booklet-page";
  const head = document.createElement("header");
  head.className = "booklet-head";
  const n = document.createElement("h2");
  n.className = "booklet-n";
  n.textContent = number(s);
  n.setAttribute("aria-label", say("Step {n} of {steps}", { n: number(s), steps: number(total) }));
  const box = document.createElement("ul");
  box.className = "booklet-callout";
  for (const lot of newParts(s)) {
    const mesh = data.scene.meshes[lot.mesh] || [];
    const colour = data.scene.colours[lot.colour] || [];
    const words = `${mesh[2] || mesh[0] || ""}, ${colour[1] || ""}`;
    const item = document.createElement("li");
    const picture = await pictureEl("booklet-part", await partPicture(lot), words);
    if (picture) item.append(picture);
    else {
      // No picture to be had (no WebGL, a part with no geometry): its
      // colour and its name in its place.
      const swatch = document.createElement("span");
      swatch.className = "booklet-swatch";
      swatch.style.background = `#${/^[0-9a-f]{6}$/i.test(String(colour[2])) ? colour[2] : "999999"}`;
      const name = document.createElement("small");
      name.textContent = words;
      item.append(swatch, name);
    }
    const count = document.createElement("b");
    count.textContent = `${number(lot.count)}×`;
    item.append(count);
    box.append(item);
  }
  head.append(n, box);
  const picture = await pictureEl("booklet-model", await stepPicture(s), say("The model at step {n}", { n: number(s) }));
  const foot = document.createElement("footer");
  foot.className = "booklet-foot";
  foot.textContent = `${data.name} · ${say("Step {n} of {steps}", { n: number(s), steps: number(total) })}`;
  page.append(head, ...(picture ? [picture] : []), foot);
  return page;
}
async function preparePrint() {
  if (!view) return;
  const was = step;
  forget();
  const pages = [await coverPage()];
  for (let s = 1; s <= total; s++) {
    els.print.textContent = say("Making page {n} of {pages}…", { n: number(s), pages: number(total) });
    pages.push(await stepPage(s));
    // A frame back to the page now and then, so it goes on answering.
    if (s % 8 === 0) await new Promise((done) => requestAnimationFrame(() => done()));
  }
  els.pages.replaceChildren(...pages);
  view.toStep(was);
  els.print.textContent = say("Print");
}
els.print.addEventListener("click", async () => {
  if (printing) return;
  printing = true;
  els.print.disabled = true;
  try {
    await preparePrint();
    window.print();
  } finally {
    els.print.disabled = false;
    printing = false;
  }
});
// The browser's own Print (Ctrl+P) without the button prints at once, with
// no time to draw a page: this step's page is kept made, a moment after
// each step shows, for it.
let keptFor = 0;
let keeping = 0;
function keepStepPage() {
  clearTimeout(keeping);
  keeping = setTimeout(async () => {
    if (printing || !view || !view.ready() || keptFor === step) return;
    const s = step;
    forget();
    const page = await stepPage(s);
    view.toStep(step);
    if (printing || s !== step) return;
    keptFor = s;
    els.pages.replaceChildren(page);
  }, 600);
}
window.addEventListener("afterprint", () => { keptFor = 0; keepStepPage(); });

// ---------------------------------------------------------------------------

// The phone's bar is fixed at the foot of the screen: the page ends its
// height below its last control (site.css .steps-page, --steps-bar-h).
const bar = document.querySelector(".steps-bar");
if (bar && "ResizeObserver" in window) {
  new ResizeObserver(() => document.documentElement.style.setProperty("--steps-bar-h", `${Math.ceil(bar.getBoundingClientRect().height)}px`))
    .observe(bar);
}

async function start() {
  if (!data) return;
  step = 0;
  go(firstStep(), "first");
  const first = step;
  bricksOf().then(() => drawParts(step)).catch((trouble) => check.errors.push(String(trouble)));
  try {
    const made = await import("/viewer3d.js");
    view = made.open3d(shell, { sceneData: data.scene, scene: "", name: data.name, app: data.app, how: "key", look: "app",
      steps: { at: data.at, step: first }, timings: { asked: Math.round(performance.now()) } });
    if (step !== first) view.toStep(step);
    // This step's printed page, made as soon as its parts are in.
    waitFor(() => view.ready(), 120000).then(keepStepPage);
    // The focus stays where the page put it, not in the view.
    if (document.activeElement === shell.querySelector(".stage")) shell.querySelector(".stage").blur();
    check.ready = true;
  } catch (trouble) {
    check.errors.push(String(trouble));
    shell.dataset.state = "failed";
    const said = shell.querySelector(".view3d-said");
    if (said) said.textContent = say("The 3D view could not load. The steps’ parts are still listed here.");
  }
}
start();
