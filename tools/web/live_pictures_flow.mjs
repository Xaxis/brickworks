// Building now's cards ask only for the picture that is there (leftover1230,
// 2026-12-30; web/live-now.js, api/together.js pictureOfShow): three shows
// open to watchers, on a model with a .webp, one with its page's .png alone,
// and one with no picture, as op=live names them. On the home (a post of
// the feed each, leading #stream) and on their designer's profile (a row of
// small cards), at 1280 (light) and 390 (dark, a phone): every /m/ picture
// asked is one that is there (no 404), the two with pictures draw them, the
// third wears the build mark, and each picture box is the size of the others
// before and after the pictures came (no jump). Until leftover1230 each card
// asked /m/<model>.webp, guessed: two 404s a page view here, and the third
// card a blank box.
//
//   node tools/web/live_pictures_flow.mjs [--out=DIR] [--web=DIR] [--api=DIR]
//
// Nothing leaves this machine: the pages are this checkout's web/ (or
// --web's, a base's to see it fail) and every call is answered by
// design_stand_in.mjs; op=live and the shows' pictures by this flow. Local
// only (tools/release/preview_checks.sh): a preview's database has no show
// open to watchers to list. Pictures in --out.
import { launch } from "./browser.mjs";
import * as stand from "./design_stand_in.mjs";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "../..");
const web = path.resolve(String(args.web || path.join(root, "web")));
const api = path.resolve(String(args.api || path.join(root, "api")));
const site = stand.ORIGIN;
const out = path.resolve(String(args.out || "shots/live_pictures"));
mkdirSync(out, { recursive: true });

// The shows, as op=live answers them, and the pictures /m/ has of each model.
const designer = { name: "Robin Castell", handle: stand.HANDLE };
const SHOWS = [
  { watch: "LiveWatch0A1", link: "/live/LiveWatch0A1", title: "Harbour crane", model: "LivePicW01",
    picture: "/m/LivePicW01.webp?v=mx3xkao0", designer, watchers: 3, since: "2026-12-30T12:00:00Z" },
  { watch: "LiveWatch0B2", link: "/live/LiveWatch0B2", title: "Corner bakery", model: "LivePicP02",
    picture: "/m/LivePicP02.png", designer, watchers: 1, since: "2026-12-30T12:00:00Z" },
  { watch: "LiveWatch0C3", link: "/live/LiveWatch0C3", title: "Lighthouse keeper's cottage", model: "LivePicN03",
    picture: null, designer, watchers: 0, since: "2026-12-30T12:00:00Z" },
];
const THERE = { "/m/LivePicW01.webp": ["image/webp", readFileSync(path.join(root, "web/example/ice-cream-cart-1.webp"))],
  "/m/LivePicP02.png": ["image/webp", readFileSync(path.join(root, "web/example/fox.webp"))] };

let failed = 0;
const results = { checks: [], asked: [], missing: [] };
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  results.checks.push({ what, ok: Boolean(ok) });
  if (!ok) failed += 1;
  return ok;
};
const errors = [];
const browser = await launch({ signedOut: true, quiet: true });

async function context({ width, height, dark, phone }) {
  const made = await browser.newContext({ viewport: { width, height }, colorScheme: dark ? "dark" : "light",
    serviceWorkers: "block", ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
  await stand.serveSite(made, { web, api });
  return made;
}

/// A page whose op=live is the shows above and whose /m/ pictures of them are
/// those THERE alone: any other is a 404, as the site answers one it has not.
async function pageOf(made, tag) {
  const page = await made.newPage();
  page.on("pageerror", (e) => errors.push(`${tag}: ${String(e).slice(0, 200)}`));
  page.on("console", (m) => {
    if (/SCRIPT ERROR|Parse Error|Content Security Policy|Refused to/.test(m.text())) errors.push(`${tag}: ${m.text().slice(0, 220)}`);
  });
  page.asked = [];
  page.on("response", (response) => {
    const url = new URL(response.url());
    if (url.origin === site && url.pathname.startsWith("/m/") && /\.(webp|png)$/.test(url.pathname)) {
      page.asked.push({ path: url.pathname + url.search, status: response.status() });
    }
  });
  await page.route((url) => url.origin === site && url.pathname === "/api/together" && url.searchParams.get("op") === "live",
    (route) => route.fulfill({ status: 200, contentType: "application/json", body: JSON.stringify({ live: SHOWS }) }));
  await page.route((url) => url.origin === site && /^\/m\/LivePic/.test(url.pathname), (route) => {
    const there = THERE[new URL(route.request().url()).pathname];
    return there ? route.fulfill({ status: 200, contentType: there[0], body: there[1] })
      : route.fulfill({ status: 404, contentType: "text/plain", body: "" });
  });
  return page;
}

async function until(page, test, what, seconds = 30, arg = null) {
  const end = Date.now() + seconds * 1000;
  for (;;) {
    const value = await page.evaluate(test, arg).catch(() => null);
    if (value) return value;
    if (Date.now() > end) throw new Error(`${what}: not within ${seconds} s`);
    await page.waitForTimeout(300);
  }
}

/// Each show's picture box as drawn: its size, the picture it asks, whether
/// that came, and whether it wears the mark.
const boxes = (page, selector) => page.evaluate((sel) => [...document.querySelectorAll(sel)].map((box) => {
  const r = box.getBoundingClientRect();
  const img = box.querySelector("img");
  return { w: Math.round(r.width * 10) / 10, h: Math.round(r.height * 10) / 10, src: img?.getAttribute("src") || "",
    drawn: Boolean(img && img.complete && img.naturalWidth > 0), mark: Boolean(box.querySelector(".none svg.icon")) };
}), selector);

const sideways = (page) => page.evaluate(() => document.documentElement.scrollWidth > document.documentElement.clientWidth + 1);

/// The three boxes judged: each asked what it has, drawn or marked, one size.
async function judge(page, where, selector) {
  // Each into view, so a lazy picture is asked as a person scrolling would.
  const count = await page.locator(selector).count();
  check(`${where}: three shows`, count === 3);
  const first = await boxes(page, selector);
  for (let k = 0; k < count; k++) await page.locator(selector).nth(k).scrollIntoViewIfNeeded().catch(() => {});
  await until(page, (sel) => [...document.querySelectorAll(`${sel} img`)].every((img) => img.complete), `${where}: pictures settled`, 30, selector);
  await page.waitForTimeout(500);
  const after = await boxes(page, selector);
  const [webp, png, none] = after;
  check(`${where}: the .webp show draws its picture (${webp?.src})`, webp?.src === SHOWS[0].picture && webp.drawn);
  check(`${where}: the .png-only show draws its page's picture (${png?.src})`, png?.src === SHOWS[1].picture && png.drawn);
  check(`${where}: the show with none asks nothing and wears the mark`, none && !none.src && none.mark);
  const sizes = after.map((one) => `${one.w}x${one.h}`);
  check(`${where}: every box one size (${sizes.join(", ")})`, new Set(sizes).size === 1);
  check(`${where}: no box moved as the pictures came (${first.map((one) => `${one.w}x${one.h}`).join(", ")} before)`,
    first.every((one, k) => one.w === after[k]?.w && one.h === after[k]?.h));
}

try {
  for (const look of [{ width: 1280, height: 800, dark: false, phone: false, tag: "1280_light" },
    { width: 390, height: 844, dark: true, phone: true, tag: "390_dark" }]) {
    console.log(`At ${look.width} (${look.dark ? "dark" : "light"})`);
    const made = await context(look);

    // The home: each show a post leading the feed.
    const home = await pageOf(made, `home ${look.tag}`);
    await home.goto(`${site}/`, { waitUntil: "load" });
    await until(home, () => document.querySelector("[data-live-now]")?.dataset.liveCount === "3"
      && document.querySelectorAll("#stream > .post.live").length === 3, "the home's three live posts");
    await judge(home, `home ${look.tag}`, "#stream > .post.live .post-pic");
    check(`home ${look.tag}: nothing sideways`, !(await sideways(home)));
    await home.locator("#stream > .post.live").first().scrollIntoViewIfNeeded();
    await home.screenshot({ path: path.join(out, `home_${look.tag}.png`), timeout: 90000 });

    // The designer's profile: a row of small cards.
    const profile = await pageOf(made, `profile ${look.tag}`);
    await profile.goto(`${site}/u/${stand.HANDLE}`, { waitUntil: "load" });
    await until(profile, () => document.querySelector("[data-live-now]")?.dataset.liveCount === "3"
      && document.querySelectorAll("[data-live-now] .live-card").length === 3, "the profile's three live cards");
    await judge(profile, `profile ${look.tag}`, "[data-live-now] .live-card .live-pic");
    check(`profile ${look.tag}: nothing sideways`, !(await sideways(profile)));
    await profile.locator("[data-live-now]").screenshot({ path: path.join(out, `profile_${look.tag}.png`), timeout: 90000 });

    for (const [tag, page] of [[`home ${look.tag}`, home], [`profile ${look.tag}`, profile]]) {
      const missing = page.asked.filter((one) => one.status === 404);
      results.asked.push(...page.asked.map((one) => ({ page: tag, ...one })));
      results.missing.push(...missing.map((one) => ({ page: tag, ...one })));
      check(`${tag}: no /m/ picture asked that is not there (${missing.length} 404: ${missing.map((one) => one.path).join(", ")})`,
        missing.length === 0);
    }
    await made.close();
  }
} catch (trouble) {
  check(`the flow ran: ${String(trouble?.message || trouble).split("\n")[0]}`, false);
} finally {
  await browser.close();
}
check(`no script's error: ${errors.slice(0, 3).join(" | ")}`, errors.length === 0);
const webp404 = results.missing.filter((one) => /\.webp(\?|$)/.test(one.path)).length;
results.webp_404 = webp404;
writeFileSync(path.join(out, "live_pictures.json"), JSON.stringify(results, null, 1));
console.log(`/m/*.webp 404s: ${webp404}; every /m/ 404: ${results.missing.length}`);
console.log(failed ? `live_pictures_flow: ${failed} FAIL` : "live_pictures_flow: 0 FAIL");
process.exit(failed ? 1 : 0);
