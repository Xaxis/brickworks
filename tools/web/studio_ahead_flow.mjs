// The studio fetched ahead of a click into it (web/studio-ahead.js), in a
// real browser: a model's page, as the home page has done since webstart14
// (prestart, 2026-12-10).
//
//   node tools/web/studio_ahead_flow.mjs [--out=DIR]
//
// Nothing leaves this machine: the pages are made by this checkout's api/
// and answered by design_stand_in.mjs, as model_page_flow.mjs does, and /app
// is a placed build's page made up here (its GODOT_CONFIG naming an engine
// under /e/ and a pack under /b/), whose three files are counted as asked.
//
//   1. A model's page at 1280 x 800, light and dark, signed out: it waits
//      (<html data-studio-ahead="waiting">) and asks for nothing of the
//      studio while the pointer is still.
//   2. The pointer brought to its Build it: the page reads /app's own
//      GODOT_CONFIG and prefetches the engine's script and wasm and the
//      pack, once each ("fetched", by "near"). Pictured there.
//   3. The same page on a phone (390 x 844, touch): "skipped phone", and a
//      tap beside the link asks for nothing.
//   4. The home page (its hero's Start building) still waits and fetches
//      the same way, now through the shared module.
import { launch } from "./browser.mjs";
import * as stand from "./design_stand_in.mjs";
import { mkdirSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "../..");
const out = args.out && args.out !== true ? path.resolve(String(args.out)) : "";
if (out) mkdirSync(out, { recursive: true });

// A placed build's page: only what the module reads of it.
const ENGINE = "/e/0123456789abcdef/index";
const BUILD = "/b/flow0000000/index";
const APP_PAGE = `<!doctype html><html><head><meta charset="utf-8"><title>Brickworks</title></head><body><script>
const GODOT_CONFIG = {"engine":"${ENGINE}","executable":"${BUILD}","mainPack":"${BUILD}.pck"};
</script></body></html>`;
const STUDIO_FILES = [`${ENGINE}.js`, `${ENGINE}.wasm`, `${BUILD}.pck`];

let failed = 0;
const check = (ok, what) => {
  console.log(`  ${ok ? "PASS" : "FAIL"}  ${what}`);
  if (!ok) failed++;
};

const browser = await launch({ signedOut: true });

/// A context with the stand-in's site and the made-up studio, and what of
/// the studio each page asked for, by address.
async function site(options) {
  const context = await browser.newContext(options);
  await stand.serveSite(context, { web: path.join(root, "web"), api: path.join(root, "api") });
  const asked = new Map();
  // Routes added later are matched first: these before the stand-in's.
  await context.route((url) => url.origin === stand.ORIGIN && (url.pathname === "/app" || url.pathname.startsWith("/e/")
    || url.pathname.startsWith("/b/")), (route) => {
    const where = new URL(route.request().url()).pathname;
    asked.set(where, (asked.get(where) || 0) + 1);
    if (where === "/app") return route.fulfill({ status: 200, contentType: "text/html; charset=utf-8", body: APP_PAGE });
    return route.fulfill({ status: 200, contentType: where.endsWith(".wasm") ? "application/wasm" : "application/octet-stream",
      body: Buffer.alloc(1024), headers: { "cache-control": "public, max-age=31536000, immutable" } });
  });
  return { context, asked };
}
const ahead = (page) => page.evaluate(() => ({ state: document.documentElement.dataset.studioAhead ?? null,
  by: document.documentElement.dataset.studioAheadBy ?? null }));
async function until(page, want, ms = 15000) {
  const end = Date.now() + ms;
  let now = await ahead(page);
  while (now.state !== want && Date.now() < end) {
    await page.waitForTimeout(150);
    now = await ahead(page);
  }
  return now;
}
/// The pointer brought from the bottom of the window to [link]'s middle, as a
/// hand moves it: in steps, through the page's pointermove.
async function bringTo(page, link) {
  const box = await link.boundingBox();
  const view = page.viewportSize();
  await page.mouse.move(Math.round(view.width / 2), view.height - 10);
  await page.mouse.move(Math.round(box.x + box.width / 2), Math.round(box.y + box.height / 2), { steps: 12 });
}
const studioAsked = (asked) => STUDIO_FILES.map((file) => asked.get(file) || 0);

// 1-2: a model's page at a desk, both themes.
for (const scheme of ["light", "dark"]) {
  console.log(`a model's page, 1280 x 800, ${scheme}`);
  const { context, asked } = await site({ viewport: { width: 1280, height: 800 }, colorScheme: scheme });
  const page = await context.newPage();
  await page.goto(`${stand.ORIGIN}/m/${stand.MODEL_ID}`, { waitUntil: "load" });
  await page.waitForTimeout(2500);
  const still = await ahead(page);
  check(still.state === "waiting", `waits for intent (data-studio-ahead ${still.state})`);
  check(!asked.get("/app") && studioAsked(asked).every((n) => n === 0), `asks for nothing of the studio while the pointer is still (${JSON.stringify(Object.fromEntries(asked))})`);
  const link = page.locator('.model-page a[href^="/app"]:visible').first();
  check(await link.count() === 1, `its way into the studio is there (${await link.getAttribute("href").catch(() => "none")})`);
  await bringTo(page, link);
  const went = await until(page, "fetched");
  check(went.state === "fetched" && went.by === "near", `the pointer near it fetches the studio ahead (${went.state}, by ${went.by})`);
  check(asked.get("/app") === 1, `reads /app's page once (${asked.get("/app") || 0})`);
  const each = studioAsked(asked);
  check(each.every((n) => n === 1), `the engine's script and wasm and the pack, once each (${each.join(", ")})`);
  if (out) await page.screenshot({ path: path.join(out, `model_page_1280_${scheme}.png`) });
  await context.close();
}

// 3: a phone.
{
  console.log("a model's page, 390 x 844, touch");
  const { context, asked } = await site({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true });
  const page = await context.newPage();
  await page.goto(`${stand.ORIGIN}/m/${stand.MODEL_ID}`, { waitUntil: "load" });
  await page.waitForTimeout(2000);
  await page.touchscreen.tap(195, 300);
  await page.waitForTimeout(1500);
  const said = await ahead(page);
  check(said.state === "skipped phone", `a phone is never fetched for (${said.state})`);
  check(!asked.get("/app") && studioAsked(asked).every((n) => n === 0), `and asks for nothing of the studio (${JSON.stringify(Object.fromEntries(asked))})`);
  if (out) await page.screenshot({ path: path.join(out, "model_page_390.png") });
  await context.close();
}

// 4: the home page, through the same module.
{
  console.log("the home page, 1280 x 800");
  const { context, asked } = await site({ viewport: { width: 1280, height: 800 } });
  const page = await context.newPage();
  await page.goto(`${stand.ORIGIN}/`, { waitUntil: "load" });
  await page.waitForTimeout(2500);
  const still = await ahead(page);
  check(still.state === "waiting", `waits for intent (${still.state})`);
  check(!asked.get("/app"), "asks for nothing of the studio while the pointer is still");
  const link = page.locator('a.cta.start[href^="/app"]:visible').first();
  if (await link.count()) {
    await bringTo(page, link);
    const went = await until(page, "fetched");
    check(went.state === "fetched" && went.by === "near", `Start building's studio fetched ahead (${went.state}, by ${went.by})`);
    check(studioAsked(asked).every((n) => n === 1), `its three files once each (${studioAsked(asked).join(", ")})`);
  } else {
    check(false, "the home's Start building is there");
  }
  await context.close();
}

await browser.close();
console.log(failed ? `${failed} FAIL` : "0 FAIL");
process.exit(failed ? 1 : 0);
