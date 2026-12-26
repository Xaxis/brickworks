// The app's own menu in a browser: About Brickworks, Send feedback, Find a
// command, the website, the docs, Account and Back to brickworks.diy, and the
// way home leaves the app for the site's home page in the same tab. The web
// app had no way back to the site but the browser's own Back (brand373,
// 2026-10-29). Since appchrome (2026-11-23) the app's header is the site's
// (src/ui/app_header.gd): the mark at the far left is the way home, as the
// site's mark is (app_home), and the menu is Menu at the right beside Account
// (app_menu). A build from before has the menu on the mark, and Back to
// brickworks.diy is then the way home this checks.
//
//   node tools/web/app_menu_flow.mjs --url=<preview>/app --bypass=… [--out=shots/app_menu_web]
//   node tools/web/app_menu_flow.mjs --url=http://127.0.0.1:8761/index.html
//
// At 1280 x 800, and at a phone's size with a mouse (390 x 844, the phone's
// layout, which any window a phone's size gets: Phone): the mark is the
// left-most control of the bar's row (window.brickworksControls.app_home, or
// app_menu before appchrome),
// drawn in its yellow, red and blue, and at the phone's size a fingertip
// square, 44 points or more each way (it was 9 x 15 in the desktop's layout
// drawn there, 2026-10-30); a click opens its menu with exactly its rows
// (window.brickworksState.app_menu); Down and Return on the first open
// About Brickworks; then the mark (before appchrome Back to brickworks.diy,
// the menu's last row) puts the page at the site's own address, its header's
// mark showing. Pictures in
// --out; it fails if a step does not happen or a script error is thrown.
import { caughtUp, controlsWith, launch, START_MS } from "./browser.mjs";
import { mkdirSync } from "node:fs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = args.url || "https://brickworks.diy/app";
const out = args.out || "shots/app_menu_web";
const first = args.bypass
  ? `${url}${url.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${args.bypass}&x-vercel-set-bypass-cookie=true`
  : url;
mkdirSync(out, { recursive: true });

const DESKTOP_ROWS = ["About Brickworks", "Send feedback…", "-", "Search commands and parts", "-", "Brickworks website",
  "Documentation", "-", "Account…", "-", "Back to brickworks.diy"];
// A phone's Menu (PhoneShell) has Settings… after Send feedback…: it has no menu bar, and in
// Simple no More, so Settings was out of reach there (Shell.app_rows, phonewalk 2026-12-04).
// And Save first (the lead, 12-06): the desk's Save is the tab's unsaved dot, which a phone's
// bar has not. Then Notices, the bell's list, which a phone's bar has not either (275016a30,
// 12-22: this list went unchanged, and rel-m535 held on the row it never named).
const PHONE_ROWS = ["Save", "Notices", "-", ...DESKTOP_ROWS.slice(0, 2), "Settings…", ...DESKTOP_ROWS.slice(2)];
let ROWS = DESKTOP_ROWS;

let failed = 0;
function check(what, ok) {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
  return ok;
}

async function until(page, test, seconds) {
  for (let n = 0; n < seconds * 2; n++) {
    if (await test()) return true;
    await page.waitForTimeout(500);
  }
  return false;
}

const browser = await launch({ quiet: true });
for (const [width, height] of [[1280, 800], [390, 844]]) {
  const size = `${width}x${height}`;
  ROWS = width < 600 ? PHONE_ROWS : DESKTOP_ROWS;
  console.log(`\nat ${size}`);
  const page = await browser.newPage({ viewport: { width, height } });
  const thrown = [];
  page.on("pageerror", (error) => thrown.push(String(error)));
  await page.goto(first, { waitUntil: "domcontentloaded", timeout: 180000 });
  const controls = () => page.evaluate(() => window.brickworksControls || {});
  const state = () => page.evaluate(() => window.brickworksState || {});
  // Under the studio's frame (studio_* published, 12-06) a desktop's width has
  // no Menu beside Account: the app's own rows are Help's, after its own, the
  // bar's Find a command and Account aside; the mark at the left goes home.
  if (width >= 600 && await until(page, async () => Object.keys(await controls()).some((k) => k.startsWith("studio_")),
    START_MS / 1000)) {
    await page.waitForTimeout(3000);
    const now = await controls();
    check(`no Menu beside Account under the studio's frame (${JSON.stringify(now.app_menu || null)})`, !now.app_menu);
    const help = now.menu_help;
    if (check("Help is on the bar", Boolean(help))) {
      await page.mouse.click(help.x, help.y);
      check("a click opens Help", await until(page, async () => ((await state()).help_menu || []).length > 0, 20));
      const rows = (await state()).help_menu || [];
      const want = ["About Brickworks", "Send feedback…", "Brickworks website", "Documentation", "Back to brickworks.diy"];
      // Every command in one of the six menus (menus2): Search commands and
      // parts and Account… are Help's too, beside the bar's own controls.
      check(`...the app's own rows after its own: ${rows.join(", ")}`,
        want.every((r) => rows.includes(r)) && rows.indexOf("About Brickworks") > rows.indexOf("Report a bug…"));
      await page.screenshot({ path: `${out}/${size}_help.png` });
      await page.keyboard.press("Escape");
    }
    const named = await controlsWith(page, ["app_home"], 30000);
    const home = named.app_home;
    // Left of everything in the bar's row, at the window's gutter (24 points
    // on a desktop's width, AppHeader.GUTTER) and the bar's top.
    const row = home ? Object.entries(named).filter(([, at]) => Math.abs(at.y - home.y) < 8) : [];
    const leftMost = row.every(([name, at]) => name === "app_home" || at.x > home.x);
    if (check(`the mark is at the top left, the way home (${home ? `${home.x - home.w / 2}, ${home.y - home.h / 2}; `
      + `${home.w} x ${home.h}` : "not published"}), left of: ${row.map(([name]) => name).join(", ")}`,
      Boolean(home) && home.x - home.w / 2 <= 25 && home.y - home.h / 2 < 24 && leftMost)) {
      await until(page, async () => (await page.evaluate(() => (window.brickworksUnstored ? window.brickworksUnstored() : 0))) === 0, 60);
      const app = new URL(page.url());
      await page.mouse.click(home.x, home.y);
      const left = await page.waitForURL((at) => at.pathname === "/" && at.origin === app.origin, { timeout: 60000 })
        .then(() => true, () => false);
      check(`the mark leaves the app for the site's home page, in this tab (${page.url().split("?")[0]})`, left);
    }
    check(`no script error thrown${thrown.length ? ": " + thrown.slice(0, 3).join(" | ") : ""}`, thrown.length === 0);
    await page.close();
    continue;
  }
  if (!check("the app shows the mark", await until(page, async () => Boolean((await controls()).app_menu),
    START_MS / 1000))) {
    await page.screenshot({ path: `${out}/${size}_no_mark.png` }).catch(() => {});
    await page.close();
    continue;
  }
  // The map is told again as the layout settles: at 390 x 844 the mark left
  // it for two seconds as Account's count came and the name beside the mark
  // went (rel-m223), and a single read three seconds in found nothing. Read
  // it once it is back.
  await page.waitForTimeout(3000);
  const where = await controlsWith(page, ["app_menu"], 30000);
  // The mark, the way home (appchrome), or on an older build the menu itself.
  const markName = where.app_home ? "app_home" : "app_menu";
  const mark = where[markName];
  const menu = where.app_menu;
  if (!check("...and still there once the layout settles", Boolean(mark))) {
    await page.screenshot({ path: `${out}/${size}_mark_gone.png` }).catch(() => {});
    await page.close();
    continue;
  }
  const row = Object.entries(where).filter(([, at]) => Math.abs(at.y - mark.y) < 8);
  const leftMost = row.every(([name, at]) => name === markName || at.x > mark.x);
  check(`...at the top left (${mark.x - mark.w / 2}, ${mark.y - mark.h / 2}; ${mark.w} x ${mark.h}), `
    + `left of everything in its row: ${row.map(([name]) => name).join(", ")}`,
    mark.x - mark.w / 2 < 24 && mark.y - mark.h / 2 < 24 && leftMost);
  if (width < 600) check(`...a fingertip square at a phone's size: ${mark.w} x ${mark.h}, 44 or more each way`,
    mark.w >= 44 && mark.h >= 44);
  // Its colours, read off a picture of its left end, where the mark is: the
  // page's own picture, as a person sees it (the canvas read back between
  // frames can be blank, the app drawing only what changes), of the frame
  // that put it where the map says (caughtUp).
  await caughtUp(page);
  const square = { x: Math.max(0, mark.x - mark.w / 2), y: Math.max(0, mark.y - mark.h / 2), width: mark.h, height: mark.h };
  const shot = (await page.screenshot({ clip: square })).toString("base64");
  const colours = await page.evaluate(async (png) => {
    const bytes = Uint8Array.from(atob(png), (c) => c.charCodeAt(0));
    const picture = await createImageBitmap(new Blob([bytes], { type: "image/png" }));
    const canvas = new OffscreenCanvas(picture.width, picture.height);
    const ctx = canvas.getContext("2d");
    ctx.drawImage(picture, 0, 0);
    const { data } = ctx.getImageData(0, 0, picture.width, picture.height);
    const near = (i, [r, g, b]) => Math.abs(data[i] - r) + Math.abs(data[i + 1] - g) + Math.abs(data[i + 2] - b) < 60;
    const found = { yellow: 0, red: 0, blue: 0 };
    for (let i = 0; i < data.length; i += 4) {
      if (near(i, [0xf2, 0xcd, 0x37])) found.yellow += 1;
      if (near(i, [0xd0, 0x33, 0x2f])) found.red += 1;
      if (near(i, [0x2a, 0x6f, 0xc4])) found.blue += 1;
    }
    return found;
  }, shot);
  // Some of each: at a phone's width and one pixel to the point the mark is
  // a few pixels across, its edges blended.
  // A phone's top left is Menu, three lines, as phone.png draws it and a
  // phone's apps put it (studio2, 12-07); the mark in its colours is the
  // desktop's.
  if (width < 600) console.log(`  --    a phone's top left is Menu (☰), as phone.png draws it: ${JSON.stringify(colours)} pixels of the mark's colours`);
  else check(`...drawn in the mark's colours: ${JSON.stringify(colours)} pixels`,
    colours.yellow > 0 && colours.red > 0 && colours.blue > 0);
  await page.screenshot({ path: `${out}/${size}_bar.png`, clip: { x: 0, y: 0, width, height: Math.min(height, 90) } });

  if (markName === "app_home") {
    check(`Menu at the right of the mark (${menu.x}, ${menu.y})`, menu && menu.x > mark.x + 100 && Math.abs(menu.y - mark.y) < 8);
  }
  // Where Menu is now: Account's count comes seconds in, signed in (it sits
  // over Account's corner since appchrome, so nothing should have moved).
  const now = (await controlsWith(page, ["app_menu"], 30000)).app_menu || menu;
  check(`...Menu where it was before Account's count came (${menu.x}, ${menu.y}; now ${now.x}, ${now.y})`,
    Math.abs(now.x - menu.x) < 2 && Math.abs(now.y - menu.y) < 2);
  await page.mouse.click(now.x, now.y);
  check("a click opens its menu", await until(page, async () => ((await state()).app_menu || []).length > 0, 20));
  const rows = (await state()).app_menu || [];
  check(`...its rows: ${rows.join(", ")}`, JSON.stringify(rows) === JSON.stringify(ROWS));
  await page.screenshot({ path: `${out}/${size}_menu.png` });
  // Down to About Brickworks (on a phone Save is above it) and Return.
  const toAbout = ROWS.filter((r) => r !== "-").indexOf("About Brickworks") + 1;
  for (let n = 0; n < toAbout; n++) {
    await page.keyboard.press("ArrowDown");
    await page.waitForTimeout(400);
  }
  await page.keyboard.press("Enter");
  check("Down to About Brickworks and Return open it",
    await until(page, async () => Boolean((await controls()).about_ok), 20));
  await page.screenshot({ path: `${out}/${size}_about.png` });
  const ok = (await controls()).about_ok;
  if (ok) await page.mouse.click(ok.x, ok.y);
  await until(page, async () => !(await controls()).about_ok, 10);

  // Nothing waiting to be written to the browser's storage, or the page
  // rightly asks before it is left (src/boot/shell.html).
  await until(page, async () => (await page.evaluate(() => (window.brickworksUnstored ? window.brickworksUnstored() : 0))) === 0, 60);
  const app = new URL(page.url());
  if (markName === "app_home") {
    // The mark is the way home, as the site's mark is.
    const again = (await controlsWith(page, ["app_home"], 30000)).app_home || mark;
    await page.mouse.click(again.x, again.y);
  } else {
    await page.mouse.click(menu.x, menu.y);
    await until(page, async () => ((await state()).app_menu || []).length > 0, 20);
    const back = ROWS.filter((r) => r !== "-").indexOf("Back to brickworks.diy") + 1;
    for (let n = 0; n < back; n++) {
      await page.keyboard.press("ArrowDown");
      await page.waitForTimeout(250);
    }
    await page.keyboard.press("Enter");
  }
  const left = await page.waitForURL((at) => at.pathname === "/" && at.origin === app.origin, { timeout: 60000 })
    .then(() => true, () => false);
  check(`${markName === "app_home" ? "the mark" : "Back to brickworks.diy"} leaves the app for the site's home page, `
    + `in this tab (${page.url().split("?")[0]})`, left);
  const header = left && await page.locator(".site-head .mark .chip").first().isVisible({ timeout: 30000 }).catch(() => false);
  check("...its header showing the mark", Boolean(header));
  await page.screenshot({ path: `${out}/${size}_site.png`, clip: { x: 0, y: 0, width, height: Math.min(height, 200) } });
  check(`no script error thrown${thrown.length ? ": " + thrown.slice(0, 3).join(" | ") : ""}`, thrown.length === 0);
  await page.close();
}
await browser.close();
console.log(failed ? `\napp menu flow: ${failed} checks failed` : "\napp menu flow: all checks passed");
process.exit(failed ? 1 : 0);
