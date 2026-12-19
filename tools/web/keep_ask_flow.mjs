// A guest's one ask to keep their build with an account, met as a person meets it (keepA, uxaudit15 #1):
//
//   node tools/web/keep_ask_flow.mjs --url=<a site with the studio at /app> [--bypass=…] --out=DIR [--sizes=1440,390]
//
// A local export behind a read-only relay (node tools/web/relay_server.mjs PORT --static=build/web), or a preview:
// the studio needs a deployment with accounts for a guest to be asked (serve.py says it has none).
//
// A person's browser, signed out, a new visitor at each size (a desk's 1440 x 900, a phone's 390 x 844 by touch):
// a blank start, 16 parts of their own put down with a person's pauses, and then the ask. It was a link in the status
// line's last 15 px, its reason in a tooltip, and on a phone the keep's own "Saved" covered it at the moment it was
// due. Now, each must hold:
//   1. the ask is offered (keep_ask at a desk, phone_keep_ask on a phone) within 60 s of the last part;
//   2. a pill at least 28 px tall in the top bar, above the model (the layout's model rectangle), whole on the page;
//   3. still offered 3 s after it was first offered, and 3 s after that (the keep's "Saved" says itself meanwhile);
//   4. pressed, the sign-in door for keeping it is up (brickworksAccount.asked), the pill gone;
//   5. the door's Not now puts it away, and the ask does not come back.
// Nothing is written anywhere: no account is made. Pictures <size>_1_asked.png, _2_door.png; results.json.
import { clickStill, framesDrawn, launch } from "./browser.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
import path from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
if (!args.url) {
  console.error("keep_ask_flow: --url=<a site with the studio at /app> [--bypass=…] [--out=DIR] [--sizes=1440,390]");
  process.exit(2);
}
const site = String(args.url).replace(/\/app\/?$/, "").replace(/\/+$/, "");
if (/brickworks\.diy/.test(site)) { console.error("keep_ask_flow: never against brickworks.diy"); process.exit(2); }
const bypass = args.bypass || process.env.BW_BYPASS || "";
const out = path.resolve(String(args.out || "shots/keep_ask"));
mkdirSync(out, { recursive: true });
const sizes = String(args.sizes || "1440,390").split(",").map(Number);
let failed = 0;
const results = [];
const pass = (what) => { console.log(`  ok    ${what}`); results.push({ ok: true, what }); };
const fail = (what) => { failed++; console.log(`  FAIL  ${what}`); results.push({ ok: false, what }); };

const browser = await launch({ signedOut: true });
for (const width of sizes) {
  const phone = width < 600;
  const height = phone ? 844 : 900;
  const label = `${width}x${height}`;
  console.log(`keep_ask_flow at ${label}`);
  const context = await browser.newContext({ viewport: { width, height }, isMobile: phone, hasTouch: phone,
    deviceScaleFactor: phone ? 2 : 1, colorScheme: "light", serviceWorkers: "block" });
  // The page's counter answered here: nothing counted from a check.
  await context.route(/\/api\/plans\?op=(tally|crash)(?:&|$)/, (route) => route.fulfill({ status: 200,
    contentType: "application/json", body: "{\"ok\":true}" }));
  const page = await context.newPage();
  const controls = async () => (await page.evaluate(() => window.brickworksControls || {}).catch(() => ({}))) || {};
  const state = async () => (await page.evaluate(() => window.brickworksState || {}).catch(() => ({}))) || {};
  const account = async () => (await page.evaluate(() => window.brickworksAccount || {}).catch(() => ({}))) || {};
  const until = async (read, test, seconds) => {
    const end = Date.now() + seconds * 1000;
    for (;;) {
      const now = await read();
      if (test(now)) return now;
      if (Date.now() > end) return null;
      await page.waitForTimeout(250);
    }
  };
  const pressAt = async (at) => {
    if (phone) { await page.touchscreen.tap(at.x, at.y); await framesDrawn(page, 4).catch(() => {}); return; }
    await page.mouse.move(at.x, at.y, { steps: 4 });
    await framesDrawn(page, 3).catch(() => {});
    await page.mouse.click(at.x, at.y);
    await framesDrawn(page, 4).catch(() => {});
  };
  const press = (name, seconds = 30) => clickStill(page, name, { seconds, optional: true, act: pressAt });
  const asked = phone ? "phone_keep_ask" : "keep_ask";
  const askedNow = async () => Boolean((await controls())[asked]);
  // A part of their own, Brick 2 x 4 or any tile in sight, where the person points.
  const spots = phone ? [[0.5, 0.42], [0.36, 0.46], [0.64, 0.46], [0.5, 0.52], [0.4, 0.38], [0.6, 0.38], [0.3, 0.52], [0.7, 0.52]]
    : [[0.5, 0.62], [0.42, 0.66], [0.58, 0.66], [0.36, 0.58], [0.64, 0.58], [0.5, 0.7], [0.3, 0.66], [0.7, 0.66], [0.46, 0.54], [0.56, 0.54]];
  let spot = 0;
  const tileOf = (c) => (c.parts_tile_3001 ? "parts_tile_3001" : Object.keys(c).find((k) => /^parts_tile_\d/.test(k)) || "");
  const putOne = async () => {
    let c = await controls();
    if (!tileOf(c) && phone && c.phone_parts) { await press("phone_parts", 10); c = await until(controls, tileOf, 8) || {}; }
    const tile = tileOf(c);
    if (!tile) return false;
    await press(tile, 10);
    const before = (await state()).bricks || 0;
    for (let tries = 0; tries < 3; tries++) {
      const [fx, fy] = spots[spot++ % spots.length];
      await pressAt({ x: Math.round(width * fx), y: Math.round(height * fy) });
      if (await until(state, (s) => (s.bricks || 0) > before, 6)) { if (!phone) await page.keyboard.press("Escape"); return true; }
    }
    if (!phone) await page.keyboard.press("Escape");
    return false;
  };
  try {
    const first = bypass ? `${site}/app?x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true` : `${site}/app`;
    await page.goto(first, { waitUntil: "domcontentloaded", timeout: 120000 });
    const welcome = await until(controls, (c) => c.welcome_blank || c.welcome_close, 300);
    if (!welcome) throw new Error("the first visit's welcome never came");
    const who = await account();
    if (who.state !== "signed_out") throw new Error(`not a guest here: the account is ${who.state} (a site with accounts is needed)`);
    await press(welcome.welcome_blank ? "welcome_blank" : "welcome_close", 10);
    await page.waitForTimeout(3000);
    let placed = 0;
    let misses = 0;
    let offered = 0;
    while (placed < 16 && misses < 6 && !(await askedNow())) {
      if (await putOne()) placed++; else misses++;
      // A person looks at what they made: a pause after every sixth.
      if (placed > 0 && placed % 6 === 0) {
        for (let w = 0; w < 72 && !(await askedNow()); w++) await page.waitForTimeout(250);
      }
    }
    const built = Date.now();
    if (await until(askedNow, Boolean, 60)) offered = Date.now();
    const s = await state();
    if (offered) pass(`${label}: the ask offered ${Math.round((offered - built) / 1000)} s after the last of ${placed} parts (${s.bricks} on the plate)`);
    else { fail(`${label}: no ask (${asked}) within 60 s of ${placed} parts (${s.bricks} on the plate; ${misses} misses)`); continue; }
    const at = (await controls())[asked];
    await page.evaluate(() => { window.brickworksLayout = null; window.brickworksAskLayout = true; });
    const laid = await until(() => page.evaluate(() => window.brickworksLayout || null).catch(() => null), Boolean, 15);
    const view = laid ? laid.view : null;
    const box = [at.x - at.w / 2, at.y - at.h / 2, at.w, at.h];
    const top = laid && laid.panels && laid.panels.menus;
    const inTop = phone ? box[1] + box[3] <= (view ? view[1] + 1 : height / 3) : Boolean(top) && box[1] >= top[1] - 1 && box[1] + box[3] <= top[1] + top[3] + 1;
    if (at.h >= 28 && inTop && box[0] >= -1 && box[0] + box[2] <= width + 1) {
      pass(`${label}: a pill ${Math.round(at.w)}x${Math.round(at.h)} px at ${Math.round(box[0])},${Math.round(box[1])} in the top bar, above the model${view ? ` (its top ${view[1]})` : ""}`);
    } else fail(`${label}: the ask ${JSON.stringify(at)} is not a 28 px pill in the top bar (bar ${JSON.stringify(top)}, model ${JSON.stringify(view)})`);
    await page.screenshot({ path: path.join(out, `${label}_1_asked.png`) });
    // Still offered 3 s on, and 3 s after that, whatever the status line says meanwhile.
    await page.waitForTimeout(3000);
    const three = await askedNow();
    const said = (await state()).said || "";
    await page.waitForTimeout(3000);
    const six = await askedNow();
    if (three && six) pass(`${label}: still offered 3 s and 6 s after it was first offered (the line says "${said}")`);
    else fail(`${label}: offered at first, then gone ${three ? "by 6 s" : "by 3 s"} (the line says "${said}")`);
    // Pressed: the keep door.
    await press(asked, 10);
    const door = await until(account, (a) => Boolean(a.asked), 20);
    if (door && !(await askedNow())) pass(`${label}: pressed, the sign-in door for keeping it: "${door.asked}"`);
    else fail(`${label}: pressed, no door (${JSON.stringify(door || await account())})`);
    await page.screenshot({ path: path.join(out, `${label}_2_door.png`) });
    if (await press("signin_not_now", 10)) {
      await page.waitForTimeout(4000);
      const back = await askedNow();
      const gone = !(await account()).asked;
      if (gone && !back) pass(`${label}: the door's Not now puts it away, and the ask does not come back`);
      else fail(`${label}: after the door's Not now: door ${gone ? "gone" : "up"}, ask ${back ? "back" : "gone"}`);
    } else fail(`${label}: the door has no Not now (signin_not_now)`);
  } catch (error) {
    fail(`${label}: ${error.message.split("\n")[0]}`);
    await page.screenshot({ path: path.join(out, `${label}_trouble.png`) }).catch(() => {});
  } finally {
    await context.close();
  }
}
await browser.close();
writeFileSync(path.join(out, "results.json"), JSON.stringify(results, null, 1));
console.log(`keep_ask_flow: ${failed} FAIL`);
process.exit(failed ? 1 : 0);
