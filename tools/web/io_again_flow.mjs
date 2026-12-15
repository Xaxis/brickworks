// A model's BrickLink Studio export opened again in a second tab at 1024 x 768,
// as uxaudit14's walk did it (below its ten: "String formatting error: a
// number is required" in the console two seconds after, once): fails on any
// error the page's console says from the open to twenty seconds after.
//
//   node tools/web/io_again_flow.mjs --url=http://127.0.0.1:PORT/index.html --out=shots/io_again_web
//
// The orrery (sub-models, its author's steps) opened by ?model=, File > Export
// > BrickLink Studio model, then that file through Open… > From a file, which
// opens it in a tab of its own; the timeline opened on it (B). Every console
// error counts, the engine's own "ERROR:" lines too: io_flow's filter
// (SCRIPT ERROR, USER ERROR) let the walk's through.
import { exportFromFile, launch, openFromFile } from "./browser.mjs";
import { mkdirSync } from "node:fs";
import { resolve } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = args.url || "http://127.0.0.1:8147/index.html";
const out = resolve(args.out || "shots/io_again_web");
mkdirSync(out, { recursive: true });
const t0 = Date.now();
let failed = 0;
const ok = (passed, line) => {
  console.log(`  ${passed ? "ok  " : "FAIL"}  ${line}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  if (!passed) failed += 1;
  return passed;
};

const browser = await launch({ quiet: true });
const page = await browser.newPage({ viewport: { width: 1024, height: 768 }, acceptDownloads: true,
  colorScheme: "light" });
page.choosers = [];
page.on("filechooser", (chooser) => page.choosers.push(chooser));
const errors = [];
page.on("pageerror", (e) => errors.push(`${Math.round((Date.now() - t0) / 1000)}s page: ${String(e).slice(0, 300)}`));
page.on("console", (m) => {
  // A file the server has not (an icon, a part not in the local store) is the
  // network's, not the app's.
  if (/Failed to load resource/.test(m.text())) return;
  if (m.type() === "error" || /ERROR|String formatting/.test(m.text())) {
    errors.push(`${Math.round((Date.now() - t0) / 1000)}s ${m.type()}: ${m.text().slice(0, 300)}`);
  }
});
const state = async () => (await page.evaluate(() => window.brickworksState || {}).catch(() => ({}))) || {};
async function until(test, seconds) {
  for (let n = 0; n < seconds * 2; n++) {
    const now = await state();
    if (test(now)) return now;
    await page.waitForTimeout(500);
  }
  return null;
}

const join = url.includes("?") ? "&" : "?";
await page.goto(`${url}${join}model=res://models/orrery.ldr`, { waitUntil: "domcontentloaded", timeout: 180000 });
const up = await until((s) => (s.bricks || 0) > 400 && !s.laying, 600);
ok(Boolean(up), `the orrery is open: ${(await state()).bricks} parts`);
await page.waitForTimeout(8000);
const download = await exportFromFile(page, "BrickLink Studio model", { shots: out });
ok(Boolean(download), `exported ${download ? download.suggestedFilename() : "nothing"}`);
let from = errors.length;
if (download) {
  const file = `${out}/${download.suggestedFilename()}`;
  await download.saveAs(file);
  from = errors.length;
  await openFromFile(page, file, { shots: out });
  // A second tab: the strip's second tab is published to the page.
  const tabbed = async () => Boolean(await page.evaluate(() => (window.brickworksControls || {}).doc_tab_1)
    .catch(() => false));
  let again = null;
  for (let n = 0; n < 600 && !again; n++) {
    const now = await state();
    if ((now.bricks || 0) > 400 && !now.laying && await tabbed()) again = now;
    else await page.waitForTimeout(1000);
  }
  ok(Boolean(again), `opened again in a second tab: ${(await state()).bricks} parts`);
  await page.waitForTimeout(3000);
  await page.keyboard.press("b");
  await page.waitForTimeout(20000);
  await page.screenshot({ path: `${out}/again_1024.png` }).catch(() => {});
}
const after = errors.slice(from);
ok(after.length === 0, `no error in the console from the open to twenty seconds after (${after.length})`);
for (const line of errors) console.log(`  console: ${line}`);
await browser.close();
console.log(failed ? `io_again flow: ${failed} FAILED` : "io_again flow: passed");
process.exit(failed ? 1 : 0);
