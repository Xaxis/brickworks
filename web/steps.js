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
  if (data.kind === "model") els.build.href = `${data.app}${data.app.includes("?") ? "&" : "?"}step=${step}`;
  if (view) view.toStep(step);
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
async function preparePrint(only = 0) {
  if (!view) return;
  const was = step;
  const pages = [];
  const first = only || 1;
  const last = only || total;
  for (let s = first; s <= last; s++) {
    els.print.textContent = say("Making page {n} of {pages}…", { n: number(s - first + 1), pages: number(last - first + 1) });
    view.toStep(s);
    await waitFor(() => view.ready());
    const page = document.createElement("article");
    page.className = "steps-page-print";
    const title = document.createElement("h2");
    title.textContent = say("Step {n} of {steps}", { n: number(s), steps: number(total) });
    const picture = document.createElement("img");
    picture.alt = say("The model at step {n}", { n: number(s) });
    picture.src = view.snapshot();
    // Decoded before the page is printed: a data address decodes late, and
    // the print preview drew the pictures' words in their place.
    await picture.decode().catch(() => check.errors.push(`print picture ${s}`));
    const list = document.createElement("ul");
    list.className = "steps-parts";
    for (const lot of newParts(s)) {
      const mesh = data.scene.meshes[lot.mesh] || [];
      const colour = data.scene.colours[lot.colour] || [];
      const row = document.createElement("li");
      row.textContent = `${number(lot.count)}× ${mesh[2] || mesh[0] || ""}, ${colour[1] || ""}`;
      list.append(row);
    }
    page.append(title, picture, list);
    pages.push(page);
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
// The browser's own Print (Ctrl+P) without the button: this step's page.
window.addEventListener("beforeprint", () => {
  if (printing || !view || els.pages.childElementCount) return;
  const page = document.createElement("article");
  page.className = "steps-page-print";
  const title = document.createElement("h2");
  title.textContent = say("Step {n} of {steps}", { n: number(step), steps: number(total) });
  const picture = document.createElement("img");
  picture.alt = say("The model at step {n}", { n: number(step) });
  picture.src = view.snapshot();
  page.append(title, picture, els.parts.cloneNode(true));
  els.pages.replaceChildren(page);
});
window.addEventListener("afterprint", () => { if (!printing) els.pages.replaceChildren(); });

// ---------------------------------------------------------------------------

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
