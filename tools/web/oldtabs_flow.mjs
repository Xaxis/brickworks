// A studio tab open across two releases, its build kept by the first and gone
// by the second, in real Chromium on a local export placed as deploy.sh does.
//
//   heavy tools/export.sh web
//   heavy node tools/web/oldtabs_flow.mjs --export=build/web --port=17821 --out=shots/oldtabs
//
// Every release deployed only its own /b/<sha>/, so a studio open across one
// asked its build for what it fetches after its start (the late code, the
// packs, a language, the knowledge files, the page tracer) and got a 404,
// and what the person pressed broke under them (oldtabs, 2026-12-22). Now a
// release carries the last few live builds (tools/web/keep_builds.py), and a
// tab older than those is told its build is gone and offered a reload that
// keeps its models (src/boot/shell.html's buildGone, UpdateOffer.gone).
//
// Nothing is simulated in the browser: the flow places the export under
// /b/A/ (tools/web/place_build.py) and serves it as the deployment does
// (tools/web/serve.py --compressed --cached --site web), then deploys on
// disk, the server started again over the new folder each time:
//
//   1. Build A live. The house is opened, renamed and a part deleted; its
//      autosave reaches the browser's storage.
//   2. Build B released, carrying A as keep_builds.py carries it: fetched
//      from the live server, its brotli alone. The tab, still on A, is told
//      of B, and each file it fetches late comes: the booklet's type,
//      Studio's light, French, a knowledge file, the late code, the tracer.
//      Nothing says its build is gone.
//   3. Build B released again without A, as before keep_builds.py. The tab
//      asks for LDraw's primitives and Spanish: 404. It never retries, the
//      page knows its build is gone, and the app asks, with Reload.
//   4. Reload: the page comes back on B with the model as it was left, part
//      for part, under its name, in the same tab session.
import { askApp, launch } from "./browser.mjs";
import { spawn, spawnSync } from "node:child_process";
import { cpSync, existsSync, mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "../..");
const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const exported = resolve(String(args.export || join(ROOT, "build/web")));
const port = Number(args.port || 17821);
const out = resolve(String(args.out || join(ROOT, "shots/oldtabs")));
const A = "aaaaaa1";
const B = "bbbbbb2";
const NAME = "Old Tab House";
const USER = "/userfs/godot/app_userdata/Brickworks";
const origin = `http://127.0.0.1:${port}`;

let failed = 0;
function check(what, ok) {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
  return ok;
}
const wait = (ms) => new Promise((done) => setTimeout(done, ms));
async function until(test, seconds) {
  for (let n = 0; n < seconds * 2; n++) {
    if (await test().catch(() => false)) return true;
    await wait(500);
  }
  return false;
}

// -- the deployment, on disk --------------------------------------------
if (!existsSync(join(exported, "index.html")) || !existsSync(join(exported, "index.code.bin.br"))) {
  console.log(`  FAIL  no web export with its brotli in ${exported} (heavy tools/export.sh web)`);
  process.exit(2);
}
rmSync(out, { recursive: true, force: true });
const live = join(out, "live");
const next = join(out, "next");
mkdirSync(join(live, "b"), { recursive: true });
// As deploy.sh copies it: no build.json, no part names (the API's), the
// knowledge beside it with its own .gz files.
cpSync(exported, join(live, "b", A), { recursive: true,
  filter: (from) => !/\/build\.json$|\/part_names(\/|$)/.test(from) });
const placed = spawnSync("python3", ["tools/web/place_build.py", live, A], { cwd: ROOT, encoding: "utf8" });
if (placed.status !== 0) {
  console.log(`  FAIL  place_build.py: ${placed.stderr.slice(0, 300)}`);
  process.exit(2);
}
// The build's own version.json and the site's, as deploy.sh writes them.
writeFileSync(join(live, "b", A, "version.json"), JSON.stringify({ commit: A }) + "\n");
writeFileSync(join(live, "version.json"), JSON.stringify({ commit: A, deployed: new Date().toISOString() }) + "\n");

let server = null;
async function serve(folder, sha) {
  if (server) {
    server.kill("SIGTERM");
    await new Promise((done) => server.once("exit", done));
  }
  server = spawn("python3", ["tools/web/serve.py", folder, String(port), "--compressed", "--cached", "--site", "web",
    "--app", `/b/${sha}/index.html`, "--parts", "assets/generated/parts", "--delay", "0"],
  { cwd: ROOT, stdio: ["ignore", "ignore", "pipe"] });
  server.stderr.on("data", () => {});
  return until(async () => (await fetch(`${origin}/version.json`, { cache: "no-store" })).ok, 30);
}
// Build B: A's export again under another sha, its page pointed at it.
function release(folder) {
  mkdirSync(join(folder, "b"), { recursive: true });
  cpSync(join(live, "b", A), join(folder, "b", B), { recursive: true });
  cpSync(join(live, "e"), join(folder, "e"), { recursive: true });
  const page = join(folder, "b", B, "index.html");
  writeFileSync(page, readFileSync(page, "utf8").replaceAll(`/b/${A}/`, `/b/${B}/`));
  writeFileSync(join(folder, "b", B, "version.json"), JSON.stringify({ commit: B }) + "\n");
  writeFileSync(join(folder, "version.json"), JSON.stringify({ commit: B, deployed: new Date().toISOString() }) + "\n");
}

// -- the page -------------------------------------------------------------
async function state(page) {
  return page.evaluate(() => window.brickworksState || {});
}
async function controlAt(page, name, seconds = 400) {
  for (let n = 0; n < seconds * 2; n++) {
    const where = await page.evaluate((c) => (window.brickworksControls || {})[c], name).catch(() => null);
    if (where) return where;
    await page.waitForTimeout(500);
  }
  await page.screenshot({ path: `${out}/missing_${name}.png` }).catch(() => {});
  return null;
}
async function rename(page, name) {
  const field = await controlAt(page, "model_name");
  await page.mouse.click(field.x, field.y);
  await page.keyboard.press("Control+A");
  await page.keyboard.type(name);
  await page.keyboard.press("Enter");
  await page.waitForTimeout(500);
  await page.keyboard.press("Escape");
  return until(async () => (await page.title()) === `${name} — Brickworks`, 20);
}
async function deleteAPart(page) {
  const was = (await state(page)).bricks;
  await page.keyboard.press("KeyF");
  await page.waitForTimeout(1500);
  const layout = await askApp(page, "Layout", { seconds: 15 });
  for (const target of (layout && layout.targets) || []) {
    await page.mouse.move(target.x, target.y, { steps: 3 });
    await page.waitForTimeout(300);
    await page.mouse.click(target.x, target.y);
    await page.waitForTimeout(700);
    if (((await state(page)).selected || 0) !== 1) continue;
    await page.keyboard.press("Delete");
    for (let n = 0; n < 20; n++) {
      await page.waitForTimeout(300);
      if ((await state(page)).bricks === was - 1) return true;
    }
  }
  return false;
}
async function storedText(page, key) {
  return page.evaluate((wanted) => new Promise((done) => {
    const opened = indexedDB.open("/userfs");
    opened.onerror = () => done("");
    opened.onsuccess = () => {
      const db = opened.result;
      if (!db.objectStoreNames.contains("FILE_DATA")) { db.close(); done(""); return; }
      const read = db.transaction("FILE_DATA", "readonly").objectStore("FILE_DATA").get(wanted);
      read.onsuccess = () => {
        db.close();
        const entry = read.result;
        done(entry && entry.contents ? new TextDecoder().decode(entry.contents) : "");
      };
      read.onerror = () => { db.close(); done(""); };
    };
  }), key);
}
// A pack the app asks for the first time it wants it (WebPacks.ask): asked
// the same way, then its state once written or given up.
async function pack(page, name, seconds = 60) {
  await page.evaluate((n) => window.brickworksPack(n), name);
  await until(async () => page.evaluate((n) => {
    const one = (window.brickworksPacks || {})[n] || {};
    return Boolean(one.written || one.gave_up);
  }, name), seconds);
  return page.evaluate((n) => ({ ...((window.brickworksPacks || {})[n] || {}) }), name);
}
// A file of the build the app fetches itself (Origin.build()), its status.
async function own(page, file) {
  return page.evaluate((f) => fetch(new URL(f, new URL(GODOT_CONFIG.executable, location.href)).href)
    .then((r) => r.status, () => 0), file);
}

let page = null;
let browser = null;
const problems = [];
try {
  check(`build ${A} placed and served at ${origin}/app`, await serve(live, A));
  browser = await launch({ quiet: true });
  const context = await browser.newContext({ viewport: { width: 1280, height: 800 } });
  page = await context.newPage();
  page.on("pageerror", (e) => problems.push(String(e).slice(0, 200)));
  page.on("console", (m) => { if (/gone from the site/.test(m.text())) console.log(`  (page: ${m.text().slice(0, 160)})`); });

  // -- 1 ----------------------------------------------------------------
  console.log(`\n1. build ${A} live: a model, changed`);
  await page.goto(`${origin}/app?model=res://models/house.ldr`, { waitUntil: "domcontentloaded", timeout: 180000 });
  if (!(await controlAt(page, "model_name"))) throw new Error("the app never came up");
  await page.waitForTimeout(8000);
  check(`the page runs ${A}: ${await page.evaluate(() => GODOT_CONFIG.executable)}`,
    (await page.evaluate(() => GODOT_CONFIG.executable)) === `/b/${A}/index`);
  check(`renamed by typing to "${NAME}"`, await rename(page, NAME));
  check("a part clicked and deleted", await deleteAPart(page));
  const tab = await page.evaluate(() => window.brickworksTab || "");
  const autosave = `${USER}/sessions/${tab}/autosave.ldr`;
  check(`its autosave reaches the browser's storage (tab ${tab || "none"})`,
    await until(async () => (await storedText(page, autosave)).startsWith(`0 ${NAME}`), 120));
  const started = await page.evaluate(() => ["data", "code"].map((n) => Boolean(((window.brickworksPacks || {})[n] || {}).written)));
  check(`the start's packs came (data ${started[0]}, code ${started[1]})`, started[0] && started[1]);

  // -- 2 ----------------------------------------------------------------
  console.log(`\n2. build ${B} released, carrying ${A} (tools/web/keep_builds.py)`);
  release(next);
  const kept = spawnSync("python3", ["tools/web/keep_builds.py", next, B], { cwd: ROOT, encoding: "utf8",
    env: { ...process.env, KEEP_FROM: origin, KEEP_CACHE: join(out, "cache"), KEEP_BUILDS: "4" } });
  console.log((kept.stderr || "").trim().split("\n").map((l) => `  (${l})`).join("\n"));
  const carried = existsSync(join(next, "b", A)) ? readdirSync(join(next, "b", A)) : [];
  check(`${A} carried as brotli alone: ${carried.filter((f) => f.endsWith(".br")).length} packs, no plain pack`,
    kept.status === 0 && carried.includes("index.fonts.bin.br") && !carried.includes("index.fonts.bin")
      && carried.includes("knowledge"));
  check(`/version.json names it kept: ${readFileSync(join(next, "version.json"), "utf8").trim()}`,
    JSON.parse(readFileSync(join(next, "version.json"), "utf8")).kept.includes(A));
  check(`build ${B} live at ${origin}/app`, await serve(next, B));
  await page.evaluate(() => window.dispatchEvent(new Event("focus")));
  check(`the tab, still on ${A}, is told ${B} is live`,
    await until(async () => (await page.evaluate(() => window.brickworksNewer())) === B, 60));
  for (const name of ["fonts", "hdri"]) {
    const one = await pack(page, name);
    check(`${name}: fetched from ${A} and written in (${one.written ? "written" : one.failed || "nothing"})`,
      Boolean(one.written) && !one.gone);
  }
  check("French: fetched from its build at once and written in",
    await page.evaluate(() => window.brickworksLanguageNow("fr")));
  for (const file of ["knowledge/snippets.json.gz", "index.code.bin", "tracer.js"]) {
    check(`${file}: ${A} answers ${await own(page, file)}`, (await own(page, file)) === 200);
  }
  await page.waitForTimeout(3000);
  check("nothing says its build is gone", (await page.evaluate(() => window.brickworksGone())) === "");
  await page.screenshot({ path: `${out}/1_kept.png` });

  // -- 3 ----------------------------------------------------------------
  console.log(`\n3. build ${B} released without ${A}, as every release did before`);
  rmSync(join(next, "b", A), { recursive: true, force: true });
  const plain = JSON.parse(readFileSync(join(next, "version.json"), "utf8"));
  delete plain.kept;
  writeFileSync(join(next, "version.json"), JSON.stringify(plain) + "\n");
  check(`build ${B} live, ${A} gone (${origin}/b/${A}/index.primitives.bin answers ${
    (await fetch(`${origin}/b/${A}/index.primitives.bin`)).status})`,
  (await fetch(`${origin}/b/${A}/index.primitives.bin`)).status === 404);
  const askedAt = Date.now();
  const primitives = await pack(page, "primitives", 30);
  check(`LDraw's primitives: given up at once, not retried (${((Date.now() - askedAt) / 1000).toFixed(1)} s, ${
    primitives.failed || "no trouble"})`, primitives.gave_up && primitives.gone && Date.now() - askedAt < 8000);
  check(`the page knows its build is gone: ${await page.evaluate(() => window.brickworksGone())}`,
    (await page.evaluate(() => window.brickworksGone())) === "index.primitives.bin");
  check("Spanish, asked at once: not there, and nothing thrown",
    (await page.evaluate(() => window.brickworksLanguageNow("es"))) === false);
  const reload = await controlAt(page, "update_reload", 30);
  await page.waitForTimeout(1500);
  const shown = ((await askApp(page, "Words", { seconds: 20 })) || []).map(String);
  const why = shown.find((w) => w.includes("only in the new one")) || "";
  await page.screenshot({ path: `${out}/2_gone.png` });
  check(`the app asks, saying why, with Reload: "${why.slice(0, 140)}"`, Boolean(reload) && Boolean(why));
  // And in a phone's width, then back: the question laid out again.
  await page.setViewportSize({ width: 390, height: 844 });
  await page.waitForTimeout(4000);
  await page.screenshot({ path: `${out}/2_gone_390.png` });
  await page.setViewportSize({ width: 1280, height: 800 });
  await page.waitForTimeout(4000);
  check(`the model still there meanwhile: ${(await state(page)).bricks} parts`, (await state(page)).bricks > 0);

  // -- 4 ----------------------------------------------------------------
  console.log("\n4. Reload");
  const left = (await state(page)).bricks;
  if (reload) {
    const navigated = page.waitForEvent("framenavigated", { timeout: 120000 }).then(() => Date.now()).catch(() => 0);
    const pressedAt = Date.now();
    // Where it is now, laid out again at 1280.
    const at = (await controlAt(page, "update_reload", 30)) || reload;
    await page.mouse.click(at.x, at.y);
    const went = await navigated;
    check(`Reload reloads the page${went ? ` in ${((went - pressedAt) / 1000).toFixed(1)} s` : ""}`, went > 0);
    const back = await controlAt(page, "model_name", 400);
    check(`the app comes back${back ? "" : ": never"}`, Boolean(back));
    check(`...on ${B}: ${await page.evaluate(() => GODOT_CONFIG.executable)}`,
      (await page.evaluate(() => GODOT_CONFIG.executable)) === `/b/${B}/index`);
    const named = await until(async () => (await page.title()) === `${NAME} — Brickworks`, 120);
    await until(async () => (await state(page)).bricks === left, 60);
    check(`...with the model as it was left: "${await page.title()}", ${(await state(page)).bricks} parts (was ${left})`,
      named && (await state(page)).bricks === left);
    check(`...in the same tab session: ${await page.evaluate(() => window.brickworksTab || "none")}`,
      (await page.evaluate(() => window.brickworksTab || "")) === tab);
    const primitivesNow = await pack(page, "primitives", 60);
    check(`...and LDraw's primitives come now, from ${B}`, Boolean(primitivesNow.written));
    check("...nothing says a build is gone", (await page.evaluate(() => window.brickworksGone())) === "");
    // Once the opening's build-up has played (the status counts the parts as they come).
    await page.waitForTimeout(8000);
    await page.screenshot({ path: `${out}/3_reloaded.png` });
  } else {
    check("no Reload to press", false);
  }
  check(`the page raised no errors${problems.length ? ": " + problems[0] : ""}`, problems.length === 0);
} catch (trouble) {
  check(`the flow ran to its end: ${String(trouble).slice(0, 200)}`, false);
  if (page) await page.screenshot({ path: `${out}/stopped.png` }).catch(() => {});
} finally {
  if (browser) await browser.close().catch(() => {});
  if (server) server.kill("SIGTERM");
  for (const folder of [live, next]) rmSync(folder, { recursive: true, force: true });
}
console.log(failed ? `\n${failed} failed`
  : "\na tab open across releases: its build kept, then gone, said, and reloaded with nothing lost");
process.exit(failed ? 1 : 0);
