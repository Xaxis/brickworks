// A browser with the desktop app sends its links into the studio there, and
// every other browser's are the web's, untouched (desktopparity, 12-14:
// web/desktop-links.js, asked for by web/notice.js; the app's side is src/net/app_link.gd).
//
//   python3 tools/web/serve.py web 16864 --site web &
//   node tools/web/desktop_link_flow.mjs --url=http://127.0.0.1:16864 --out=DIR
//
// 1. A page the desktop app opened (?app=desktop, src/ui/outside.gd) keeps the
//    app for this browser and drops the word from its address.
// 2. In that browser, a press on the FAQ's Open the studio (/app) leaves the
//    page where it is, asks brickworks://brickworks.diy/app in a hidden frame,
//    and the toast says "Opening in the desktop app…" with Open it here
//    instead; that goes to the web's /app, and the browser forgets the app.
// 3. A browser the app never opened a page in: the same press goes to /app,
//    the web's studio, with no frame and no toast.
// 4. A model's page (the design stand-in's, made by this checkout's api/; run
//    with `env -u PARTS_URL -u SUPABASE_URL` as village_flow is), at 1440 and
//    390: with the app, Open in the desktop app beside its acts, asking the app
//    for brickworks://brickworks.diy/m/ID; without, no such offer (uxaudit14 #3).
import { launch } from "./browser.mjs";
import * as stand from "./design_stand_in.mjs";
import { mkdirSync } from "node:fs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = String(args.url || "http://127.0.0.1:16864").replace(/\/$/, "");
const out = args.out || "shots/desktop_link";
mkdirSync(out, { recursive: true });

let failed = 0;
const ok = (passed, line) => {
  console.log(`  ${passed ? "ok  " : "FAIL"}  ${line}`);
  if (!passed) failed += 1;
  return passed;
};

const browser = await launch({ quiet: true });
const errors = [];
const watch = (page) => page.on("pageerror", (e) => errors.push(String(e)));
// The header's Open the studio.
const studioLink = 'a.cta[href="/app"]';

console.log("1. a page the desktop app opened");
const app = await browser.newContext({ viewport: { width: 1280, height: 800 } });
const page = await app.newPage();
watch(page);
await page.goto(`${url}/faq?app=desktop`, { waitUntil: "load" });
// Asked for by web/notice.js once the page is up, which every page asks for.
await page.waitForFunction(() => localStorage.getItem("brickworks.desktop") === "1", null, { timeout: 20000 })
  .catch(() => null);
const kept = await page.evaluate(() => localStorage.getItem("brickworks.desktop"));
ok(kept === "1", `this browser keeps the app: brickworks.desktop=${kept}`);
ok(!/app=desktop/.test(page.url()), `the address no longer says so: ${page.url()}`);
const loaded = await page.waitForFunction(() => performance.getEntriesByType("resource")
  .some((entry) => /\/desktop-links\.js/.test(entry.name)), null, { timeout: 15000 }).then(() => true, () => false);
ok(loaded, "web/desktop-links.js is loaded in it");

console.log("2. its press on Open the studio");
const before = page.url();
await page.locator(studioLink).first().scrollIntoViewIfNeeded();
await page.locator(studioLink).first().click();
await page.waitForTimeout(1500);
ok(page.url() === before, `the page stays where it was: ${page.url()}`);
const frame = await page.evaluate(() => document.querySelector("iframe[data-desktop-app]")?.dataset.desktopApp || "");
ok(frame === "brickworks://brickworks.diy/app", `the app is asked in a hidden frame: ${frame || "none"}`);
const toast = await page.locator("body > .toast").innerText().catch(() => "");
ok(/Opening in the desktop app/.test(toast) && /Open it here instead/.test(toast), `the toast says: ${toast.replace(/\s+/g, " ")}`);
await page.screenshot({ path: `${out}/desktop_toast_1280.png` });
await page.locator("body > .toast button").first().click();
await page.waitForURL((address) => new URL(address).pathname === "/app", { timeout: 15000 }).catch(() => null);
ok(new URL(page.url()).pathname === "/app", `Open it here instead goes to the web's studio: ${page.url()}`);
const forgot = await page.evaluate(() => localStorage.getItem("brickworks.desktop"));
ok(forgot === null, `...and the browser forgets the app: ${forgot}`);

console.log("3. a browser the app never opened a page in");
const plain = await browser.newContext({ viewport: { width: 1280, height: 800 } });
const other = await plain.newPage();
watch(other);
await other.goto(`${url}/faq`, { waitUntil: "load" });
await other.locator(studioLink).first().click();
await other.waitForURL((address) => new URL(address).pathname === "/app", { timeout: 15000 }).catch(() => null);
ok(new URL(other.url()).pathname === "/app", `the press goes to the web's studio: ${other.url()}`);
const plainFrame = await other.evaluate(() => Boolean(document.querySelector("iframe[data-desktop-app]")));
ok(!plainFrame, "no frame asks the app");

// The toast at a phone's width, for the eye (a phone never has the desktop
// app, but a narrow window may): the page's first visible link into the studio.
const narrow = await browser.newContext({ viewport: { width: 390, height: 844 } });
const phone = await narrow.newPage();
await phone.goto(`${url}/faq?app=desktop`, { waitUntil: "load" });
await phone.waitForTimeout(1000);
const shown = phone.locator('a[href^="/app"]:visible').first();
await shown.scrollIntoViewIfNeeded().catch(() => null);
await shown.click({ timeout: 10000 }).catch(() => null);
await phone.waitForTimeout(1500);
await phone.screenshot({ path: `${out}/desktop_toast_390.png` });

// 4. A model's page, as the server makes it (the design stand-in's, served
// from this checkout's web/ and api/): a browser with the app is offered Open
// in the desktop app beside its acts, which asks the app for /m/ID in a
// hidden frame and leaves the page; any other browser is offered nothing
// (uxaudit14 #3: a link sent in a chat opens the browser on Linux).
console.log("4. a model's page, with the app and without");
const root = new URL("../../", import.meta.url).pathname;
for (const [width, height] of [[1440, 900], [390, 844]]) {
  for (const marked of [true, false]) {
    const context = await browser.newContext({ serviceWorkers: "block", viewport: { width, height } });
    await stand.serveSite(context, { web: `${root}web`, api: `${root}api` });
    const tab = await context.newPage();
    watch(tab);
    await tab.goto(`${stand.ORIGIN}/m/${stand.MODEL_ID}${marked ? "?app=desktop" : ""}`, { waitUntil: "load" });
    const offered = await tab.waitForSelector("[data-desktop-open]", { timeout: marked ? 20000 : 4000 }).then(() => true, () => false);
    if (!marked) {
      ok(!offered, `${width}, no app: no Open in the desktop app`);
      await context.close();
      continue;
    }
    const seen = await tab.evaluate(() => {
      const button = document.querySelector("[data-desktop-open]");
      const box = button?.getBoundingClientRect();
      return { words: button?.textContent.trim() || "", app: button?.dataset.desktopOpen || "",
        ghost: Boolean(button?.classList.contains("ghost")), inActs: Boolean(button?.closest(".model-page .actions")),
        // As recipient_flow counts a primary: a cta drawn, neither ghost nor small.
        primaries: [...document.querySelectorAll(".model-page .actions .cta:not(.ghost):not(.small)")]
          .filter((one) => one.getClientRects().length > 0).map((one) => one.textContent.trim()),
        shown: Boolean(box && box.width > 0 && box.right <= innerWidth) };
    });
    ok(offered && seen.words === "Open in the desktop app" && seen.app === `brickworks://brickworks.diy/m/${stand.MODEL_ID}`
      && seen.ghost && seen.inActs && seen.primaries.length === 1 && seen.shown,
      `${width}, with the app: Open in the desktop app beside its acts, Make your own version still the one primary (${JSON.stringify(seen)})`);
    await tab.screenshot({ path: `${out}/model_offer_${width}.png` });
    const at = tab.url();
    await tab.locator("[data-desktop-open]").click();
    await tab.waitForTimeout(1200);
    const asked = await tab.evaluate(() => document.querySelector("iframe[data-desktop-app]")?.dataset.desktopApp || "");
    const said = await tab.locator("body > .toast").innerText().catch(() => "");
    ok(tab.url() === at && asked === `brickworks://brickworks.diy/m/${stand.MODEL_ID}` && /Opening in the desktop app/.test(said),
      `${width}, pressed: the app is asked for the model in a hidden frame, the page stays (${asked || "none"}; "${said.replace(/\s+/g, " ")}")`);
    await tab.screenshot({ path: `${out}/model_offer_pressed_${width}.png` });
    await context.close();
  }
}

ok(errors.length === 0, `no page error${errors.length ? `: ${errors.slice(0, 3).join(" | ")}` : ""}`);
await browser.close();
console.log(failed ? `\n${failed} FAILED` : "\nALL OK");
process.exit(failed ? 1 : 0);
