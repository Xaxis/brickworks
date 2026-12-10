// drawing_back: the studio's drawing taken back by the browser (WebGL's
// context lost) and the studio opening again by itself, the model kept
// (reds9, 2026-12-10). A test browser's GPU process dies now and then under
// load (SwiftShader: rel-m420 and rel-m424's placing lost theirs to a core
// in libvk_swiftshader), iOS takes a background tab's drawing, and before
// reds9 the page then sat on its words and a Reload button. Godot's renderer
// cannot make its GL objects again in a context handed back, so the page
// reloads once the browser's storage holds the latest model byte for byte
// and the page is in view, and the studio opens that model (src/boot/shell.html,
// webglcontextlost). Once a tab in five minutes: a drawing taken again soon
// after waits on the person's Reload, so a device that takes it at every
// load never loops.
//
//   python3 tools/web/serve.py build/web 15780 &
//   node --env-file=.env tools/web/drawing_back_flow.mjs --url=http://127.0.0.1:15780 \
//       [--bypass=TOKEN] --out=bench/results/<unit>/drawing_back
//
// 1. The car opened (?model=, then the address put back to /app as a
//    person's tab has it), a part deleted and settled, another deleted just
//    before the loss (not yet written by the autosave): the model as the
//    person left it, and its picture.
// 2. WEBGL_lose_context's loseContext(): the words said ("kept", then
//    "opening again"), the page reloading by itself within 60 s with no
//    button pressed, the studio up again with a live context, frames drawn
//    and the model's view not one flat colour; the same parts (the
//    autosave's placed lines, the state's count) and the same name.
// 3. Taken again in the same tab: no reload of its own for 20 s, "kept"
//    with Reload; Reload pressed: back, the same parts.
// Prints ok/FAIL per check; exit 1 on any FAIL.
import { askApp, framesDrawn, launch, START_MS } from "./browser.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = String(args.url || "http://127.0.0.1:15780").replace(/\/(app|index\.html)?$/, "");
const out = resolve(String(args.out || "shots/drawing_back"));
const MODEL = String(args.model || "res://models/car.ldr");
mkdirSync(out, { recursive: true });
const bypass = args.bypass
  ? `&x-vercel-protection-bypass=${args.bypass}&x-vercel-set-bypass-cookie=true` : "";

const checks = [];
function check(ok, line) {
  checks.push({ ok: Boolean(ok), line });
  console.log(`${ok ? "ok  " : "FAIL"} ${line}`);
}

// Loads counted across reloads in the tab (sessionStorage), and the page's
// alerts kept rather than shown.
const COUNT = () => {
  try {
    window.backLoads = Number(sessionStorage.getItem("backLoads") || 0) + 1;
    sessionStorage.setItem("backLoads", String(window.backLoads));
  } catch (e) {}
  window.backAlerts = [];
  window.alert = (m) => { window.backAlerts.push(String(m)); };
};
const LOSE = () => {
  const c = document.getElementById("canvas");
  const gl = c && (c.getContext("webgl2") || c.getContext("webgl"));
  const ext = gl && gl.getExtension("WEBGL_lose_context");
  if (!ext) return false;
  ext.loseContext();
  return true;
};

const state = (page) => page.evaluate(() => {
  const s = window.brickworksState || {};
  return { bricks: s.bricks ?? null, selected: s.selected ?? null, title: (s.storage || {}).title ?? null,
    awaited: s.awaited ?? null, loads: window.backLoads ?? null, alerts: (window.backAlerts || []).length,
    unstored: typeof window.brickworksUnstored === "function" ? window.brickworksUnstored() : -1,
    tab: window.brickworksTab || "" };
}).catch((e) => ({ error: String(e).split("\n")[0] }));

async function studioUp(page, ms = START_MS) {
  const until = Date.now() + ms;
  while (Date.now() < until) {
    const up = await page.evaluate(() => {
      const boot = document.getElementById("boot");
      const c = document.getElementById("canvas");
      const gl = c && (c.getContext("webgl2") || c.getContext("webgl"));
      return Boolean(boot && boot.classList.contains("done") && Object.keys(window.brickworksControls || {}).length > 0
        && window.brickworksState && gl && !gl.isContextLost());
    }).catch(() => false);
    if (up) {
      for (let n = 0; n < 120; n++) {
        if ((await state(page)).awaited === 0) break;
        await page.waitForTimeout(500);
      }
      return true;
    }
    await page.waitForTimeout(500);
  }
  return false;
}

// The working model as the browser's storage holds it: this tab's autosave.
async function autosave(page) {
  return page.evaluate(() => new Promise((done) => {
    const tab = window.brickworksTab || "";
    const open = indexedDB.open("/userfs");
    open.onerror = () => done(null);
    open.onsuccess = () => {
      const db = open.result;
      if (!db.objectStoreNames.contains("FILE_DATA")) { db.close(); done(null); return; }
      const tx = db.transaction("FILE_DATA", "readonly");
      let found = null;
      const cursor = tx.objectStore("FILE_DATA").openCursor();
      cursor.onsuccess = () => {
        const c = cursor.result;
        if (!c) return;
        if (String(c.key).endsWith(`sessions/${tab}/autosave.ldr`) && c.value && c.value.contents) {
          const v = c.value.contents;
          const bytes = ArrayBuffer.isView(v) ? new Uint8Array(v.buffer, v.byteOffset, v.byteLength) : new Uint8Array(0);
          found = new TextDecoder().decode(bytes);
        }
        c.continue();
      };
      tx.oncomplete = () => { db.close(); done(found); };
      tx.onerror = () => { db.close(); done(null); };
    };
  })).catch(() => null);
}
// A file's placed parts, sorted: "colour x y z a..i file" of each type-1 line.
const placed = (text) => (text || "").replace(/\r/g, "").split("\n").map((l) => l.trim())
  .filter((l) => /^1 /.test(l)).map((l) => l.split(/\s+/).slice(1).join(" ")).sort();

// The model's view drawn: the number of distinct colours (16 levels a
// channel) in a picture of it. The loading screen over it, or a canvas that
// draws nothing, is a handful.
async function viewColours(page, name) {
  const layout = await askApp(page, "Layout", { seconds: 15 }).catch(() => null);
  const v = layout && layout.view;
  if (!v) return { colours: 0, why: "no Layout view" };
  const png = await page.screenshot({ path: `${out}/${name}.png`, timeout: 60000 }).catch(() => null);
  if (!png) return { colours: 0, why: "no picture" };
  const colours = await page.evaluate(async ([src, r]) => {
    const image = await new Promise((done) => { const i = new Image(); i.onload = () => done(i); i.src = src; });
    const c = document.createElement("canvas");
    c.width = image.width;
    c.height = image.height;
    const g = c.getContext("2d");
    g.drawImage(image, 0, 0);
    const d = g.getImageData(Math.round(r[0]), Math.round(r[1]), Math.round(r[2]), Math.round(r[3])).data;
    const seen = new Set();
    for (let i = 0; i < d.length; i += 4 * 7) seen.add(((d[i] >> 4) << 8) | ((d[i + 1] >> 4) << 4) | (d[i + 2] >> 4));
    return seen.size;
  }, [`data:image/png;base64,${png.toString("base64")}`, v]).catch(() => 0);
  return { colours, view: v };
}

// A part clicked and deleted by its key, as a person does (pfrev's way).
async function deleteOne(page, skip = 0) {
  const was = (await state(page)).bricks;
  const layout = await askApp(page, "Layout", { seconds: 15 });
  for (const target of ((layout && layout.targets) || []).slice(skip, skip + 8)) {
    await page.mouse.click(target.x, target.y);
    await page.waitForTimeout(900);
    if (((await state(page)).selected || 0) < 1) continue;
    await page.keyboard.press("Delete");
    for (let n = 0; n < 30; n++) {
      await page.waitForTimeout(150);
      if ((await state(page)).bricks === was - 1) return true;
    }
  }
  return false;
}

// The screen watched for [ms] after a loss: each change of its words or
// button, and whether the page reloaded by itself (its loads went up).
async function watch(page, ms, loads0) {
  const seen = [];
  const t0 = Date.now();
  while (Date.now() - t0 < ms) {
    await page.waitForTimeout(250);
    const s = await page.evaluate(() => ({
      english: window.brickworksDrawingSaid || "", button: (document.getElementById("again") || {}).textContent || null,
      loads: window.backLoads ?? null,
    })).catch(() => null);
    if (!s) continue;
    if (s.loads > loads0) return { seen, reloaded_at_ms: Date.now() - t0 };
    const last = seen[seen.length - 1];
    if (!last || last.english !== s.english || last.button !== s.button) {
      seen.push({ at_ms: Date.now() - t0, english: s.english, button: s.button });
    }
  }
  return { seen, reloaded_at_ms: null };
}

const browser = await launch();
const context = await browser.newContext({ viewport: { width: 1280, height: 800 } });
await context.addInitScript(COUNT);
const page = await context.newPage();
page.on("dialog", (d) => { d.dismiss().catch(() => {}); });
const errors = [];
page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
const report = { site, at: new Date().toISOString(), model: MODEL };
const save = () => writeFileSync(`${out}/drawing_back.json`, JSON.stringify({ ...report, checks, errors }, null, 1));

await page.goto(`${site}/app?model=${MODEL}${bypass}`, { waitUntil: "domcontentloaded", timeout: 180000 });
const up = await studioUp(page);
check(up, "the studio up with the car");
if (!up) { save(); await browser.close(); process.exit(1); }
// ?model= opens that file at every start: the address put back to /app, as
// a person's tab has it, so a reload restores the tab's own model.
await page.evaluate(() => history.replaceState(null, "", "/app"));

// 1. Two edits: one settled into the autosave, one made just before the loss.
const one = await deleteOne(page);
await page.waitForTimeout(4000);
const two = await deleteOne(page, 1);
check(one && two, `two parts deleted (${one}, ${two})`);
const before = await state(page);
const drawnBefore = await viewColours(page, "1_before");
report.before = { ...before, colours: drawnBefore.colours };
check(drawnBefore.colours >= 24, `the model drawn before the loss (${drawnBefore.colours} colours in its view)`);

// 2. The drawing taken back; the page opens the studio again by itself.
const lostAt = Date.now();
const lost = await page.evaluate(LOSE);
check(lost, "WEBGL_lose_context took the drawing back");
await page.waitForTimeout(150);
await page.screenshot({ path: `${out}/2_lost.png` }).catch(() => {});
const watched = await watch(page, 60000, before.loads);
report.watched = watched;
const words = watched.seen.map((w) => w.english);
check(watched.reloaded_at_ms !== null, `the page reloaded by itself, no button pressed (at ${watched.reloaded_at_ms} ms; `
  + `said ${JSON.stringify(words)})`);
check(words.some((w) => /Your work is kept: the studio is opening again/.test(w)),
  "it said the work is kept and the studio is opening again");
const back = await studioUp(page);
report.back_ms = Date.now() - lostAt;
check(back, `the studio up again with a live drawing context (${Math.round(report.back_ms / 1000)} s after the loss)`);
await framesDrawn(page, 5, 60000);
const after = await state(page);
report.after = after;
const drawnAfter = await viewColours(page, "3_back");
report.after.colours = drawnAfter.colours;
check(drawnAfter.colours >= 24, `the model drawn again (${drawnAfter.colours} colours in its view, ${drawnBefore.colours} before)`);
check(after.bricks === before.bricks, `the same number of parts (${after.bricks}, ${before.bricks} before)`);
check(after.title === before.title, `the same name ("${after.title}", "${before.title}" before)`);
const stored = placed(await autosave(page));
report.autosave_parts = stored.length;
check(stored.length === before.bricks, `the autosave holds every part as the person left it (${stored.length} placed lines, ${before.bricks} parts)`);
check(after.alerts === 0, `no alert (${after.alerts})`);
save();

// 3. Taken again in the same tab soon after: the person's Reload.
const again = await page.evaluate(LOSE);
check(again, "the drawing taken back a second time");
const watched2 = await watch(page, 20000, after.loads);
report.watched2 = watched2;
const last = watched2.seen[watched2.seen.length - 1] || {};
check(watched2.reloaded_at_ms === null, `no reload of its own the second time within five minutes (${JSON.stringify(watched2.seen.map((w) => w.english))})`);
check(/Your work is kept\.$/.test(last.english || "") && last.button === "Reload", `"kept", with Reload ("${last.english}", "${last.button}")`);
await page.screenshot({ path: `${out}/4_again.png` }).catch(() => {});
const at = await page.evaluate(() => {
  const b = document.getElementById("again");
  if (!b) return null;
  const r = b.getBoundingClientRect();
  return { x: r.x + r.width / 2, y: r.y + r.height / 2 };
}).catch(() => null);
if (at) await page.mouse.click(at.x, at.y);
let pressedBack = false;
for (let n = 0; n < 60 && at; n++) {
  await page.waitForTimeout(500);
  const loads = await page.evaluate(() => window.backLoads).catch(() => null);
  if (loads && loads > after.loads) { pressedBack = await studioUp(page); break; }
}
const final = await state(page);
check(pressedBack, "Reload pressed: the studio up again");
check(final.bricks === before.bricks && final.title === before.title,
  `the same model after the person's Reload (${final.bricks} parts, "${final.title}")`);
await viewColours(page, "5_reloaded");
report.final = final;
save();
await browser.close();
const failed = checks.filter((c) => !c.ok).length;
console.log(`drawing_back: ${checks.length - failed} ok, ${failed} FAIL`);
process.exit(failed ? 1 : 0);
