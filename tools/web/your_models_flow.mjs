// Your models on /profile (toolsB, 2026-12-18, uxaudit15 #7: a member back
// on the site found their own models nowhere), as the member meets them.
//
//   python3 tools/site.py SITE
//   python3 tools/web/serve.py build/web PORT --parts assets/generated/parts --delay 0 --site SITE --compressed
//   node tools/web/your_models_flow.mjs --url=http://127.0.0.1:PORT [--out=DIR] [--sizes=1440,390]
//
// The pages and the studio are that local export's; every API call and the
// sign-in are the design stand-in's (design_stand_in.mjs: Sam, whose account
// keeps two models of this checkout's, Red kart and Harbour boat, newest
// first), so nothing is sent anywhere. A person's browser (browser.mjs
// launch), light, at each size:
//
//   1. Signed out: /profile has no In your studio row.
//   2. Signed in, an account that keeps none (the stand-in's state.yours
//      []): no row either.
//   3. Signed in with the two: "In your studio" under the page's head and over
//      its tabs, on the first screen at 1440, its cards newest first, each
//      its name and its parts as GET /api/models answered them, each a link
//      to the studio's own for that saved model (/app?model=user://models/
//      <name>.ldr, Main._open), and nothing sideways.
//   4. A press opens the studio on one, as for a member who has built in
//      this browser: the studio first (signed in, it takes the account's
//      models into the browser, CloudModels), then /profile, a press (a tap
//      on a phone) on Harbour boat's card: the studio, its tab "Harbour
//      boat" shown (its file's first line says "Boat"), with its parts down.
//   5. Another device: a fresh browser with its own session that the studio
//      never ran in, a press on Harbour boat: the studio waits for the
//      account to bring it (Main._open_saved_coming) and opens it, under the
//      card's name with the card's parts, never saying it is not there.
//
// No script error on /profile, and GET /api/models answered.
// Pictures in --out: yours-<size>-signed-in.png, -studio.png and -another-device.png.
import { launch } from "./browser.mjs";
import * as stand from "./design_stand_in.mjs";
import { mkdirSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
if (!args.url) {
  console.error("your_models_flow: --url=<a local export served with its site> [--out=DIR] [--sizes=1440,390]");
  process.exit(2);
}
const site = String(args.url).replace(/\/+$/, "").replace(/\/app$/, "");
if (!/^http:\/\/(127\.0\.0\.1|localhost)(:\d+)?$/.test(site)) {
  console.error("your_models_flow: only a local export (its API is the stand-in's)");
  process.exit(2);
}
const out = path.resolve(String(args.out || "shots/your_models"));
mkdirSync(out, { recursive: true });
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const web = path.join(root, "web");
const api = path.join(root, "api");
const sizes = String(args.sizes || "1440,390").split(",").map(Number);
const KEPT = [["Red kart", 0], ["Harbour boat", 0]];

let failures = 0;
const pass = (what) => console.log(`  ok    ${what}`);
const fail = (what) => { failures += 1; console.log(`  FAIL  ${what}`); };
const check = (ok, what) => (ok ? pass(what) : fail(what));

/// A context at [width], light, signed in as Sam unless [signedOut], the
/// stand-in answering its API with [state]; the parts from this server.
async function contextAt(browser, width, { signedOut = false, state = {} } = {}) {
  const phone = width < 600;
  const context = await browser.newContext({ viewport: { width, height: phone ? 844 : 900 }, colorScheme: "light",
    isMobile: phone, hasTouch: phone, deviceScaleFactor: 1 });
  await stand.serveSite(context, { web, api, remote: site, state: { partsUrl: `${site}/parts/`, ...state } });
  if (!signedOut) {
    const kept = stand.signedInStorage();
    await context.addInitScript(([session, access]) => {
      try {
        localStorage.setItem("brickworks.session", session);
        sessionStorage.setItem("brickworks.access", access);
      } catch { /* a browser that keeps nothing */ }
    }, [JSON.stringify(kept.session), JSON.stringify(kept.access)]);
  }
  return context;
}

/// /profile in [context], drawn: what Your models shows, and what went wrong.
async function profileIn(context) {
  const page = await context.newPage();
  const errors = [];
  const refused = [];
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
  page.on("response", (r) => {
    const url = new URL(r.url());
    // The row's own read. Other calls the stand-in has no answer for (the
    // site notice's /api/plans?op=notice) are not this flow's to judge.
    if (url.origin === site && url.pathname === "/api/models" && r.status() >= 400) refused.push(`${r.status()} ${url.pathname}${url.search}`);
  });
  await page.goto(`${site}/profile`, { waitUntil: "load", timeout: 120000 });
  await page.waitForFunction(() => ["ready", "signed-out"].includes(document.documentElement.dataset.profile || ""),
    null, { timeout: 60000 });
  const row = await page.evaluate(() => {
    const yours = document.getElementById("yours");
    const box = yours.getBoundingClientRect();
    const tabs = document.getElementById("tabs").getBoundingClientRect();
    return {
      shown: !yours.hidden && box.height > 0, top: Math.round(box.top), bottom: Math.round(box.bottom),
      tabsTop: Math.round(tabs.top), height: innerHeight, heading: yours.querySelector("h2")?.textContent.trim() || "",
      cards: [...yours.querySelectorAll("#yours-list .model")].map((card) => ({
        name: card.querySelector("b")?.textContent.trim() || "", parts: card.querySelector(".parts")?.textContent.trim() || "",
        href: card.querySelector("a.open")?.getAttribute("href") || "", label: card.querySelector("a.open")?.getAttribute("aria-label") || "",
      })),
      wide: document.documentElement.scrollWidth > innerWidth + 1,
    };
  });
  return { page, row, errors, refused };
}

/// The studio in [page], once it shows [title] as its tab with its parts
/// down, or [ms] go by: its tabs, the shown one, its parts.
async function studioOn(page, title, ms = 240000) {
  const until = Date.now() + ms;
  let s = null;
  while (Date.now() < until) {
    s = await page.evaluate(() => window.brickworksState || null).catch(() => null);
    const titles = s?.tabs?.titles || [];
    if (titles[s?.tabs?.shown] === title && Number(s?.bricks) > 0 && !Number(s?.awaited)) break;
    await page.waitForTimeout(1000);
  }
  const titles = s?.tabs?.titles || [];
  return { titles, shown: titles[s?.tabs?.shown] || "", bricks: Number(s?.bricks) || 0, awaited: Number(s?.awaited) || 0 };
}

// The parts each kept model has, as the stand-in's GET /api/models says.
{
  const said = stand.apiAnswer({ url: new URL("/api/models", stand.ORIGIN), method: "GET", state: { signedIn: true } });
  for (const one of said.json.models) {
    const at = KEPT.findIndex(([name]) => name === one.name);
    if (at >= 0) KEPT[at][1] = one.parts;
  }
}

console.log(`your models flow: ${site}, the stand-in's API (Sam keeps ${KEPT.map(([n, p]) => `${n} ${p}`).join(", ")})`);
const browser = await launch({ signedOut: true });
try {
  for (const width of sizes) {
    const phone = width < 600;
    console.log(`at ${width}`);
    // 1. Signed out.
    {
      const context = await contextAt(browser, width, { signedOut: true });
      const { row, errors } = await profileIn(context);
      check(!row.shown && !row.cards.length, `signed out: no Your models (${row.cards.length} cards)`);
      check(!errors.length, `signed out: no script error${errors.length ? `: ${errors[0]}` : ""}`);
      await context.close();
    }
    // 2. Signed in, none kept.
    {
      const context = await contextAt(browser, width, { state: { yours: [] } });
      const { row, errors, refused } = await profileIn(context);
      check(!row.shown && !row.cards.length, `signed in with none kept: no Your models (${row.cards.length} cards)`);
      check(!errors.length && !refused.length, `with none: no script error, GET /api/models answered${errors[0] || refused[0] ? `: ${errors[0] || refused[0]}` : ""}`);
      await context.close();
    }
    // 3. Signed in with two; 4. a press opens the studio on one.
    {
      const context = await contextAt(browser, width);
      // The studio first, as a member who built in this browser: it takes
      // the account's models into the browser.
      const studio = await context.newPage();
      const fetched = new Set();
      studio.on("response", (r) => {
        const url = new URL(r.url());
        if (url.pathname === "/api/models" && url.searchParams.has("name") && r.status() === 200) fetched.add(url.searchParams.get("name"));
      });
      await studio.goto(`${site}/app`, { waitUntil: "load", timeout: 120000 });
      // CloudModels.sync, as the person is signed in: each model only the
      // account has is fetched (GET ?name=) and kept in this browser.
      const by = Date.now() + 240000;
      while (Date.now() < by && !KEPT.every(([name]) => fetched.has(name))) await studio.waitForTimeout(1000);
      check(KEPT.every(([name]) => fetched.has(name)), `the studio, signed in, took the account's models: ${JSON.stringify([...fetched])}`);
      // Written into the browser's storage (the engine syncs it as it idles).
      await studio.waitForTimeout(5000);
      await studio.close();
      const { page, row, errors, refused } = await profileIn(context);
      await page.screenshot({ path: path.join(out, `yours-${width}-signed-in.png`) });
      check(row.shown && row.heading === "In your studio", `signed in with two: "${row.heading}" shown, at y ${row.top}-${row.bottom} of ${row.height}`);
      check(row.bottom <= row.tabsTop, `it is over the tabs (row ends ${row.bottom}, tabs at ${row.tabsTop})`);
      if (!phone) check(row.top < row.height, `on the first screen at ${width} (top ${row.top} of ${row.height})`);
      const names = row.cards.map((card) => card.name);
      check(JSON.stringify(names) === JSON.stringify(KEPT.map(([name]) => name)), `both, newest first: ${JSON.stringify(names)}`);
      for (const [name, parts] of KEPT) {
        const card = row.cards.find((one) => one.name === name) || {};
        check(card.parts === `${parts} parts`, `${name}: "${card.parts}" (GET /api/models says ${parts})`);
        const want = `/app?model=${encodeURIComponent(`user://models/${name}.ldr`)}`;
        check(card.href === want, `${name} opens ${card.href}, the studio's own link for it`);
        check(card.label === `Open ${name} in the studio`, `${name}'s link is named "${card.label}"`);
      }
      check(!row.wide, "nothing sideways");
      check(!errors.length && !refused.length, `no script error, GET /api/models answered${errors[0] || refused[0] ? `: ${errors[0] || refused[0]}` : ""}`);
      // The press, as a person presses: Harbour boat, the older one.
      const target = page.locator('#yours-list .model[data-yours="Harbour boat"] a.open');
      await target.scrollIntoViewIfNeeded();
      if (phone) await target.tap();
      else await target.click();
      await page.waitForURL(/\/app\?/, { timeout: 60000 });
      const address = new URL(page.url());
      check(address.pathname === "/app" && address.searchParams.get("model") === "user://models/Harbour boat.ldr",
        `the press went to ${address.pathname}${address.search}`);
      const opened = await studioOn(page, "Harbour boat");
      await page.screenshot({ path: path.join(out, `yours-${width}-studio.png`) });
      check(opened.shown === "Harbour boat" && opened.bricks > 0 && !opened.awaited,
        `the studio opened on it: tab "${opened.shown}" of ${JSON.stringify(opened.titles)}, ${opened.bricks} parts, ${opened.awaited} to come`);
      await context.close();
    }
    // 5. Another device: a fresh browser with its own session, which the
    // studio has never run in, so the model is not in it when the press
    // opens the address. The studio waits for the account to bring it
    // (Main._open_saved_coming) and opens it under the card's name, though
    // its file's first line says "Boat"; never "There is no model at this link".
    {
      const context = await contextAt(browser, width);
      const { page, row } = await profileIn(context);
      check(row.cards.some((card) => card.name === "Harbour boat"), `another device: ${JSON.stringify(row.cards.map((c) => c.name))} listed`);
      const said = [];
      page.on("console", (message) => said.push(message.text()));
      const target = page.locator('#yours-list .model[data-yours="Harbour boat"] a.open');
      if (phone) await target.tap();
      else await target.click();
      await page.waitForURL(/\/app\?/, { timeout: 60000 });
      const there = await studioOn(page, "Harbour boat");
      await page.screenshot({ path: path.join(out, `yours-${width}-another-device.png`) });
      const nowhere = said.find((line) => /could not open user:\/\/models\/|There is no model at this link/.test(line)) || "";
      check(there.shown === "Harbour boat" && there.bricks > 0 && !there.awaited,
        `another device: the studio opened on it under the card's name: tab "${there.shown}" of ${JSON.stringify(there.titles)}, `
        + `${there.bricks} parts, ${there.awaited} to come`);
      check(there.bricks === KEPT[1][1], `another device: its ${there.bricks} parts are the card's ${KEPT[1][1]}`);
      check(!nowhere, `another device: never said it was not there${nowhere ? `: ${nowhere.slice(0, 120)}` : ""}`);
      await context.close();
    }
  }
} finally {
  await browser.close();
}
console.log(failures ? `your models flow: ${failures} FAIL` : "your models flow: 0 FAIL");
process.exit(failures ? 1 : 0);
