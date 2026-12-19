// The Brickworks village in a browser (village, 2026-12-13; api/_village.js,
// community1's COMMUNITY.txt items 1 and 5).
//
//   node tools/web/village_flow.mjs [--root=DIR] [--out=DIR]
//
// On the stand-in (design_stand_in.mjs useVillage), served from --root's web/
// and api/: five first houses on their plots, four by people with profiles
// and one by somebody with none, three of them founding builders.
//
//   0. Never an empty room (villageseed): with nobody yet, /village at 1280
//      and 390, light and dark, draws the street, its first plot marked out
//      in white dashes (counted in the picture's pixels), and says "Plot no.
//      1 is waiting for your house" with Build your house; its og:image is
//      the street; /de, /fr and /es say it in their language. With only the
//      house's own first house (plot no. 1, by Brickworks): its card says
//      so, the lede counts no builder, plot no. 2 waits, the home's row
//      says no count and the feed has no moved-in post for it;
//   1. /village at 1280 and 390: the village's picture drawn from the houses'
//      own parts, every house credited (one "a builder"'s), founding builders'
//      chips and wall, Build your house to the guide;
//   2. /village?house=2: house no. 2 ringed in the picture (its yellow ring
//      counted in the picture's pixels, none in the plain one), its card lit;
//   3. the link fetched as Discordbot: og:image is /village/2.png, which
//      answers a PNG, the ringed one, framed on the house (its ring at least
//      a quarter of the card's height), and the title names its maker;
//   4. Report on house no. 4: sent, and the village shows four, without it;
//   5. the home's first screen: the village row says how many have a house
//      and shows their pictures, at 1280 and 390; the feed has a moved-in post;
//   6. /de, /fr and /es village are in their language; Build your house
//      opens the guide at /app?lang=<code>&tour (the deploy routes no
//      /de/app: uxaudit13 #2, a 404 live), and the page's other links answer;
//      each copy's home leads to its own village;
//   7. signed in as Sam (house no. 1), at 1280 and 390: the header is theirs;
//      on their house's page Share your house is the primary, and opens the
//      site's share sheet with the house's link; on another house's, Find my
//      house and Share your house both.
//
// Pictures of each in --out. No page error. Exits 1 on any failure.
import { launch } from "./browser.mjs";
import * as stand from "./design_stand_in.mjs";
import { STORAGE_KEY } from "./session.mjs";
import { mkdirSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const root = path.resolve(String(args.root || path.join(path.dirname(fileURLToPath(import.meta.url)), "../..")));
const out = path.resolve(String(args.out || "shots/village"));
mkdirSync(out, { recursive: true });
let failed = 0;
const check = (ok, what) => {
  console.log(`${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed++;
};
const errors = [];
stand.useVillage("empty");

const PHONE = { viewport: { width: 390, height: 844 }, isMobile: true, hasTouch: true, deviceScaleFactor: 2 };
const DESK = { viewport: { width: 1280, height: 800 } };

const browser = await launch({ signedOut: true });
try {
  const pageOf = async (options) => {
    const made = await browser.newContext({ serviceWorkers: "block", ...options });
    await stand.serveSite(made, { web: path.join(root, "web"), api: path.join(root, "api") });
    const page = await made.newPage();
    page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
    return page;
  };
  // How many of a picture's pixels are the ring's yellow (api/_village.js ring).
  const yellow = (page, selector) => page.evaluate(async (sel) => {
    const img = document.querySelector(sel);
    if (!img) return -1;
    if (!img.complete) await new Promise((done) => { img.onload = done; img.onerror = done; });
    if (!img.naturalWidth) return -1;
    const pen = Object.assign(document.createElement("canvas"), { width: img.naturalWidth, height: img.naturalHeight }).getContext("2d");
    pen.drawImage(img, 0, 0);
    const { data } = pen.getImageData(0, 0, img.naturalWidth, img.naturalHeight);
    let n = 0;
    for (let k = 0; k < data.length; k += 4) if (data[k] > 230 && data[k + 1] > 180 && data[k + 1] < 230 && data[k + 2] < 70) n += 1;
    return n;
  }, selector);
  const wait = (page) => page.waitForLoadState("networkidle", { timeout: 60000 }).catch(() => {});
  // The share of a picture's pixels it leaves clear (no ground of its own, so its frame's shows), 0 to 1.
  const clearShare = (page, selector) => page.evaluate(async (sel) => {
    const img = document.querySelector(sel);
    if (!img) return -1;
    if (!img.complete) await new Promise((done) => { img.onload = done; img.onerror = done; });
    if (!img.naturalWidth) return -1;
    const pen = Object.assign(document.createElement("canvas"), { width: img.naturalWidth, height: img.naturalHeight }).getContext("2d");
    pen.drawImage(img, 0, 0);
    const { data } = pen.getImageData(0, 0, img.naturalWidth, img.naturalHeight);
    let n = 0;
    for (let k = 3; k < data.length; k += 4) if (data[k] === 0) n += 1;
    return Math.round((100 * n) / (data.length / 4)) / 100;
  }, selector);
  // How many of a picture's pixels are a waiting plot's white dashes (api/_village.js markOut).
  const white = (page, selector) => page.evaluate(async (sel) => {
    const img = document.querySelector(sel);
    if (!img) return -1;
    if (!img.complete) await new Promise((done) => { img.onload = done; img.onerror = done; });
    if (!img.naturalWidth) return -1;
    const pen = Object.assign(document.createElement("canvas"), { width: img.naturalWidth, height: img.naturalHeight }).getContext("2d");
    pen.drawImage(img, 0, 0);
    const { data } = pen.getImageData(0, 0, img.naturalWidth, img.naturalHeight);
    let n = 0;
    for (let k = 0; k < data.length; k += 4) if (data[k] > 251 && data[k + 1] > 251 && data[k + 2] > 251) n += 1;
    return n;
  }, selector);
  // A link to the guide in [lang]: the app is /app alone in every language
  // (tools/deploy.sh routes no /de/app; uxaudit13 #2 was a 404 live).
  const toGuide = (href, lang) => {
    const to = new URL(href || "x:", stand.ORIGIN);
    return to.origin === stand.ORIGIN && to.pathname === "/app" && to.searchParams.has("tour") && to.searchParams.get("lang") === lang;
  };
  // The page as a visitor meets it: the picture's box, what it says under it, the houses.
  const villageSeen = (page) => page.evaluate(() => {
    const view = document.querySelector(".village-view .big")?.getBoundingClientRect();
    const img = document.querySelector(".village-view img");
    const og = document.querySelector('meta[property="og:image"]')?.content || "";
    return {
      lede: document.querySelector(".village-head .lede")?.textContent || "",
      waiting: document.querySelector(".village-waiting")?.textContent.trim() || "",
      waitingTo: document.querySelector(".village-waiting a")?.getAttribute("href") || "",
      picture: img ? { w: img.naturalWidth, src: img.getAttribute("src") } : null,
      box: view ? { w: Math.round(view.width), h: Math.round(view.height), top: Math.round(view.top) } : null,
      // How light the frame's ground is drawn, 0 to 1: the theme's (uxaudit14 #10, a bright box on the dark page).
      ground: (() => {
        const big = document.querySelector(".village-view .big");
        const rgb = big && /rgba?\((\d+), (\d+), (\d+)/.exec(getComputedStyle(big).backgroundImage + getComputedStyle(big).backgroundColor);
        return rgb ? Math.round((0.2126 * rgb[1] + 0.7152 * rgb[2] + 0.0722 * rgb[3]) / 2.55) / 100 : -1;
      })(),
      og: og.replace(/^https?:\/\/[^/]+/, ""),
      houses: [...document.querySelectorAll(".house")].map((one) => ({ plot: one.dataset.plot,
        name: one.querySelector(".house-name")?.textContent || "", by: one.querySelector(".house-by")?.textContent || "" })),
      wide: document.documentElement.scrollWidth,
    };
  });

  // 0. Never an empty room: nobody yet, then only the house's own first house.
  for (const [size, options] of [["1280", DESK], ["390", PHONE]]) {
    for (const scheme of ["light", "dark"]) {
      const page = await pageOf({ ...options, colorScheme: scheme });
      await page.goto(`${stand.ORIGIN}/village`, { waitUntil: "load" });
      await wait(page);
      const seen = await villageSeen(page);
      const dashes = await white(page, ".village-view img");
      // At 1280 beside the words, whole on the first screen; on a phone under them, the width of the screen.
      // Its ground is the theme's: the picture leaves it clear, and the frame is dark on the dark page.
      const clear = await clearShare(page, ".village-view img");
      check(clear > 0.2 && (scheme === "dark" ? seen.ground >= 0 && seen.ground < 0.3 : seen.ground > 0.7),
        `empty, ${size} ${scheme}: its ground is the theme's (${Math.round(clear * 100)}% of the picture clear; the frame ${seen.ground} light)`);
      check(seen.picture && seen.picture.w === 1200 && seen.picture.src === "/village.png?ground=none" && seen.box
        && (size === "1280" ? seen.box.h > 300 && seen.box.top + seen.box.h <= options.viewport.height : seen.box.h > 150),
        `empty, ${size} ${scheme}: the street's picture is there, no blank region (${JSON.stringify(seen.picture)}, ${JSON.stringify(seen.box)})`);
      check(dashes > 300, `empty, ${size} ${scheme}: its first plot is marked out in white dashes (${dashes} pixels)`);
      check(/^Plot no\. 1 is waiting for your house\. Build your house$/.test(seen.waiting) && /\/app\?tour$/.test(seen.waitingTo),
        `empty, ${size} ${scheme}: "${seen.waiting}" leads to the guide (${seen.waitingTo})`);
      check(seen.houses.length === 0 && seen.og === "/village.png", `empty, ${size} ${scheme}: no house cards, og:image the street (${seen.og})`);
      check(seen.wide <= options.viewport.width, `empty, ${size} ${scheme}: nothing wider than the window (${seen.wide})`);
      await page.screenshot({ path: path.join(out, `0-empty-${size}-${scheme}.png`) });
      await page.context().close();
    }
  }
  for (const lang of ["de", "fr", "es"]) {
    for (const [size, options] of [["1280", DESK], ["390", PHONE]]) {
      const page = await pageOf(options);
      await page.goto(`${stand.ORIGIN}/${lang}/village`, { waitUntil: "load" });
      await wait(page);
      const seen = await villageSeen(page);
      check(seen.picture?.w === 1200 && seen.waiting && !/waiting for your house|Build your house/.test(seen.waiting) && /1/.test(seen.waiting)
        && toGuide(seen.waitingTo, lang), `empty, /${lang} ${size}: the street and "${seen.waiting}" (${seen.waitingTo})`);
      check(seen.wide <= options.viewport.width, `empty, /${lang} ${size}: nothing wider than the window (${seen.wide})`);
      await page.screenshot({ path: path.join(out, `0-empty-${lang}-${size}.png`) });
      await page.context().close();
    }
  }
  stand.useVillage("house");
  for (const [size, options] of [["1280", DESK], ["390", PHONE]]) {
    const page = await pageOf(options);
    await page.goto(`${stand.ORIGIN}/village`, { waitUntil: "load" });
    await wait(page);
    const seen = await villageSeen(page);
    check(seen.houses.length === 1 && seen.houses[0].plot === "1" && seen.houses[0].name === "The first house" && /^by Brickworks\b/.test(seen.houses[0].by),
      `the house's own, ${size}: plot no. 1 is "The first house", by Brickworks (${JSON.stringify(seen.houses)})`);
    check(/^Brickworks built the first house/.test(seen.lede) && !/builders? ha(s|ve) moved in/.test(seen.lede),
      `the house's own, ${size}: the lede counts no builder ("${seen.lede}")`);
    check(/^Plot no\. 2 is waiting for your house\./.test(seen.waiting) && (await white(page, ".village-view img")) > 300,
      `the house's own, ${size}: plot no. 2 waits, marked out ("${seen.waiting}")`);
    await page.screenshot({ path: path.join(out, `0-house-${size}.png`) });
    await page.locator(".village-houses").scrollIntoViewIfNeeded();
    await page.screenshot({ path: path.join(out, `0-house-cards-${size}.png`) });
    await page.context().close();
  }
  {
    const page = await pageOf(DESK);
    await page.goto(`${stand.ORIGIN}/village?house=1`, { waitUntil: "load" });
    await wait(page);
    const said = await page.evaluate(() => document.querySelector(".village-ringed")?.textContent || "");
    check(said === "House no. 1 is ringed: The first house, by Brickworks", `the house's own, ringed: "${said}"`);
    await page.goto(`${stand.ORIGIN}/`, { waitUntil: "load" });
    await wait(page);
    await page.waitForFunction(() => document.querySelectorAll("#village-row [data-village-strip] img").length > 0, null, { timeout: 30000 }).catch(() => {});
    await page.waitForFunction(() => document.querySelectorAll("#stream .post").length > 2, null, { timeout: 30000 }).catch(() => {});
    const home = await page.evaluate(() => ({ said: document.querySelector("#village-row [data-village-said]")?.textContent || "",
      pictures: document.querySelectorAll("#village-row img").length, moved: document.querySelectorAll("#stream .post.moved").length }));
    // No count of one; the plot the next house takes, by its number (uxaudit16 #7: "Every first build becomes a
    // house" stood beside a street with nobody's house in it).
    check(/^Build a house in two minutes and it takes the next plot in the village: plot no\. 2 is waiting\./.test(home.said)
      && home.pictures === 1 && home.moved === 0,
      `the house's own, home: no count, plot no. 2 waiting, its picture in the row, no moved-in post (${JSON.stringify(home)})`);
    await page.context().close();
  }
  stand.useVillage("street");

  // 1. The village, at both sizes.
  for (const [size, options] of [["1280", DESK], ["390", PHONE]]) {
    const page = await pageOf(options);
    await page.goto(`${stand.ORIGIN}/village`, { waitUntil: "load" });
    await wait(page);
    const seen = await page.evaluate(() => ({
      h1: document.querySelector("h1")?.textContent || "",
      houses: [...document.querySelectorAll(".house")].map((one) => ({ plot: one.dataset.plot,
        by: one.querySelector(".house-by")?.textContent || "", chip: one.querySelector(".founder-chip")?.textContent || "" })),
      wall: [...document.querySelectorAll(".founders-wall li")].map((one) => one.textContent.trim()),
      picture: (() => { const img = document.querySelector(".village-view img"); return img ? { w: img.naturalWidth, src: img.getAttribute("src") } : null; })(),
      build: document.querySelector(".village-acts .cta.start")?.getAttribute("href") || "",
      wide: document.documentElement.scrollWidth,
    }));
    check(seen.h1 === "The Brickworks village", `${size}: the page's head is "${seen.h1}"`);
    check(seen.houses.length === 5 && seen.houses[0].plot === "5",
      `${size}: every house is credited on its card, newest first (${seen.houses.map((one) => one.plot).join(", ")})`);
    check(seen.houses.some((one) => /a builder/.test(one.by)) && seen.houses.some((one) => /Sam Okafor/.test(one.by)),
      `${size}: a house with no profile is "a builder"'s, the rest their makers' (${seen.houses.map((one) => one.by.split(" · ")[0]).join("; ")})`);
    check(seen.houses.filter((one) => /Founding builder · no\. \d/.test(one.chip)).length === 3,
      `${size}: three houses carry the founding builder's chip (${seen.houses.map((one) => one.chip || "-").join("; ")})`);
    check(seen.wall.length === 2 && /no\. 1/.test(seen.wall[0]), `${size}: the founders' wall names those with a profile (${seen.wall.join("; ")})`);
    check(seen.picture && seen.picture.w === 1200 && seen.picture.src === "/village.png?ground=none",
      `${size}: the village's picture is drawn from the houses' parts (${JSON.stringify(seen.picture)})`);
    check(/\/app\?tour$/.test(seen.build), `${size}: Build your house opens the guide (${seen.build})`);
    check(seen.wide <= options.viewport.width, `${size}: nothing wider than the window (${seen.wide})`);
    await page.screenshot({ path: path.join(out, `1-village-${size}.png`) });
    if (await page.locator(".village-houses").count()) {
      await page.locator(".village-houses").scrollIntoViewIfNeeded();
      await page.screenshot({ path: path.join(out, `1-village-houses-${size}.png`) });
    }
    await page.context().close();
  }

  // 2. A house asked for: ringed.
  const desk = await pageOf(DESK);
  await desk.goto(`${stand.ORIGIN}/village`, { waitUntil: "load" });
  await wait(desk);
  const plainYellow = await yellow(desk, ".village-view img");
  await desk.goto(`${stand.ORIGIN}/village?house=2`, { waitUntil: "load" });
  await wait(desk);
  const ringedYellow = await yellow(desk, ".village-view img");
  const asked = await desk.evaluate(() => ({ src: document.querySelector(".village-view img")?.getAttribute("src"),
    lit: document.querySelector(".house.lit")?.dataset.plot, said: document.querySelector(".village-ringed")?.textContent || "" }));
  check(asked.src === "/village/2.png?ground=none" && asked.lit === "2" && /no\. 2/.test(asked.said),
    `?house=2: its picture is /village/2.png, its card lit, said (${JSON.stringify(asked)})`);
  check(ringedYellow > 500 && plainYellow >= 0 && plainYellow < 50,
    `?house=2: the house is ringed in the picture (${ringedYellow} ring pixels; ${plainYellow} in the plain one)`);
  await desk.screenshot({ path: path.join(out, "2-village-house2-1280.png") });

  // 3. The link as Discord fetches it.
  const bot = await pageOf({ ...DESK, userAgent: "Mozilla/5.0 (compatible; Discordbot/2.0; +https://discordapp.com)" });
  await bot.goto(`${stand.ORIGIN}/village?house=2`, { waitUntil: "domcontentloaded" });
  const card = await bot.evaluate(async () => {
    const image = document.querySelector('meta[property="og:image"]')?.content || "";
    const title = document.querySelector('meta[property="og:title"]')?.content || "";
    const answer = image ? await fetch(new URL(image).pathname) : null;
    // The ring's box on the card (api/_village.js ring's yellow): the house is the card, not a speck of the street.
    let ring = null;
    if (answer?.ok) {
      const picture = await createImageBitmap(await answer.clone().blob());
      const pen = Object.assign(document.createElement("canvas"), { width: picture.width, height: picture.height }).getContext("2d");
      pen.drawImage(picture, 0, 0);
      const { data } = pen.getImageData(0, 0, picture.width, picture.height);
      let [y0, y1] = [Infinity, -Infinity];
      for (let k = 0; k < data.length; k += 4) {
        // The ring's own yellow (255, 207, 26), never a lit yellow roof's.
        if (data[k] > 250 && data[k + 1] > 195 && data[k + 1] < 220 && data[k + 2] < 40) {
          const y = Math.floor(k / 4 / picture.width);
          y0 = Math.min(y0, y);
          y1 = Math.max(y1, y);
        }
      }
      ring = { tall: y1 - y0, of: picture.height };
    }
    return { image, title, status: answer?.status, type: answer?.headers.get("content-type"), ring };
  });
  check(/\/village\/2\.png$/.test(card.image) && card.status === 200 && card.type === "image/png",
    `as Discordbot: the link unfurls with the ringed picture (${JSON.stringify(card)})`);
  // uxaudit13 #6: the whole street, the house about a twentieth of it, and nobody's title.
  check(card.ring && card.ring.tall >= card.ring.of / 4, `as Discordbot: the card is framed on the house, its ring ${card.ring?.tall} of ${card.ring?.of} px tall`);
  check(/^Jo Lindqvist.s first house in the Brickworks village$/.test(card.title), `as Discordbot: the title names its maker ("${card.title}")`);
  await bot.context().close();

  // 4. Report a house: it hides.
  await desk.goto(`${stand.ORIGIN}/village`, { waitUntil: "load" });
  await wait(desk);
  await desk.locator('#house-4 [data-report-house]').click();
  const dialog = desk.locator("dialog.report");
  await dialog.waitFor({ state: "visible", timeout: 10000 }).catch(() => {});
  await dialog.locator('input[type="radio"]').first().check().catch(() => {});
  await desk.screenshot({ path: path.join(out, "4-report-1280.png") });
  await dialog.locator('button[type="submit"]').click().catch(() => {});
  await desk.waitForTimeout(1500);
  await desk.goto(`${stand.ORIGIN}/village`, { waitUntil: "load" });
  await wait(desk);
  const after = await desk.evaluate(() => [...document.querySelectorAll(".house")].map((one) => one.dataset.plot));
  check(after.length === 4 && !after.includes("4"), `a reported house hides: the village shows ${after.join(", ")}`);
  await desk.context().close();

  // 5. The home's first screen and the feed.
  for (const [size, options] of [["1280", DESK], ["390", PHONE]]) {
    const page = await pageOf(options);
    await page.goto(`${stand.ORIGIN}/`, { waitUntil: "load" });
    await wait(page);
    await page.waitForFunction(() => document.querySelectorAll("#village-row [data-village-strip] img").length > 0, null, { timeout: 30000 }).catch(() => {});
    const row = await page.evaluate(() => {
      const box = document.getElementById("village-row");
      const r = box?.getBoundingClientRect();
      return { said: box?.querySelector("[data-village-said]")?.textContent || "", pictures: box?.querySelectorAll("img").length || 0,
        top: r ? Math.round(r.top) : -1, bottom: r ? Math.round(r.bottom) : -1, shown: r ? r.width > 0 && r.height > 0 : false,
        links: [...(box?.querySelectorAll("p a") || [])].map((a) => a.getAttribute("href")) };
    });
    check(/4 builders have a house in the Brickworks village/.test(row.said) && row.pictures >= 3,
      `${size} home: the village row says how many and shows their houses (${row.said}; ${row.pictures} pictures)`);
    check(row.shown && row.bottom <= options.viewport.height, `${size} home: the row is on the first screen (${row.top}-${row.bottom})`);
    check(row.links.includes("/village") && row.links.includes("/app?tour"), `${size} home: it leads to the village and the guide (${row.links.join(", ")})`);
    await page.screenshot({ path: path.join(out, `5-home-${size}.png`) });
    if (size === "1280") {
      await page.waitForFunction(() => document.querySelector("#stream .post.moved"), null, { timeout: 30000 }).catch(() => {});
      const moved = await page.evaluate(() => {
        const post = document.querySelector("#stream .post.moved");
        return post ? { title: post.querySelector(".post-title")?.textContent || "", line: post.querySelector(".post-line")?.textContent || "",
          href: post.querySelector(".post-title a")?.getAttribute("href") } : null;
      });
      check(moved && /House no\. \d: My first house/.test(moved.title) && /moved into the village/.test(moved.line) && /\/village\?house=\d/.test(moved.href),
        `the feed has a moved-in post (${JSON.stringify(moved)})`);
      if (moved) {
        await page.locator("#stream .post.moved").first().scrollIntoViewIfNeeded();
        await page.screenshot({ path: path.join(out, "5-feed-moved-1280.png") });
      }
    }
    await page.context().close();
  }

  // 6. In German, French and Spanish, and every link of the page's own goes
  // somewhere: the app at /app in the language, the rest answered.
  for (const lang of ["de", "fr", "es"]) {
    const page = await pageOf(DESK);
    await page.goto(`${stand.ORIGIN}/${lang}/village`, { waitUntil: "load" });
    await wait(page);
    const h1 = await page.evaluate(() => document.querySelector("h1")?.textContent || "");
    check(h1 && h1 !== "The Brickworks village", `/${lang}/village is in its language ("${h1}")`);
    const links = await page.evaluate(() => [...document.querySelectorAll("main a[href]")].map((a) => a.href)
      .filter((href) => new URL(href).origin === location.origin));
    // The waiting plot's link, the button and the picture.
    const apps = links.filter((href) => /\/app(?:[?#]|$)/.test(new URL(href).pathname + "?"));
    check(apps.length >= 3 && apps.every((href) => toGuide(href, lang)), `/${lang}/village: Build your house opens the guide at /app in ${lang} (${apps.join(", ")})`);
    const answered = await page.evaluate(async (hrefs) => Promise.all(hrefs.map(async (href) => {
      const answer = await fetch(href, { redirect: "follow" }).catch(() => null);
      return [new URL(href).pathname + new URL(href).search, answer ? answer.status : 0];
    })), [...new Set(links.filter((href) => !apps.includes(href)))]);
    const dead = answered.filter(([, status]) => status !== 200);
    check(answered.length >= 3 && dead.length === 0, `/${lang}/village: its other ${answered.length} links answer${dead.length ? `; dead: ${JSON.stringify(dead)}` : ""}`);
    await page.screenshot({ path: path.join(out, `6-village-${lang}-1280.png`) });
    // The copy's home leads to the village in its language (uxaudit13 #9: /de's Zum Dorf opened /village).
    await page.goto(`${stand.ORIGIN}/${lang}`, { waitUntil: "load" });
    await wait(page);
    const row = await page.evaluate(() => [...document.querySelectorAll("#village-row p a")].map((a) => a.href));
    check(row.some((href) => new URL(href).pathname === `/${lang}/village`) && row.some((href) => toGuide(href, lang)),
      `/${lang} home: the village row leads to /${lang}/village and the guide in ${lang} (${row.map((href) => href.replace(stand.ORIGIN, "")).join(", ")})`);
    await page.locator("#village-row").scrollIntoViewIfNeeded().catch(() => {});
    await page.screenshot({ path: path.join(out, `6-home-${lang}-1280.png`) });
    await page.context().close();
  }
  // 7. Signed in, as Sam, whose house is no. 1: the header is the person's,
  // as on every other page (uxaudit13 #8: the village said Sign in).
  const kept = stand.signedInStorage();
  for (const [size, options] of [["1280", DESK], ["390", PHONE]]) {
    const made = await browser.newContext({ serviceWorkers: "block", ...options });
    await stand.serveSite(made, { web: path.join(root, "web"), api: path.join(root, "api") });
    await made.addInitScript(([key, value, access]) => {
      try {
        if (!localStorage.getItem(key)) localStorage.setItem(key, value);
        if (!sessionStorage.getItem("brickworks.access")) sessionStorage.setItem("brickworks.access", access);
      } catch { /* a browser that keeps nothing */ }
    }, [STORAGE_KEY, JSON.stringify(kept.session), JSON.stringify(kept.access)]);
    const page = await made.newPage();
    page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
    await page.goto(`${stand.ORIGIN}/village?house=1`, { waitUntil: "load" });
    await wait(page);
    await page.waitForFunction(() => document.querySelector(".site-head .account-btn"), null, { timeout: 15000 }).catch(() => {});
    const head = await page.evaluate(() => {
      const shown = (el) => Boolean(el && el.getClientRects().length && getComputedStyle(el).visibility !== "hidden");
      return { face: [...document.querySelectorAll(".site-head .account-btn")].some(shown),
        signIn: [...document.querySelectorAll(".site-head a[data-account]")].some(shown) };
    });
    check(head.face && !head.signIn, `signed in, ${size}: the village's header shows the person, not Sign in (${JSON.stringify(head)})`);
    // Share your house, their house's page's primary (uxaudit13 #5: none at any size).
    await page.waitForFunction(() => document.getElementById("village-share")?.hidden === false, null, { timeout: 15000 }).catch(() => {});
    const acts = await page.evaluate(() => {
      const button = document.getElementById("village-share");
      const r = button?.getBoundingClientRect();
      const seen = (el) => { const b = el.getBoundingClientRect(); return b.width > 0 && b.top >= 0 && b.bottom <= innerHeight; };
      const card = document.querySelector("#house-1 .house-share");
      return { shown: Boolean(button && !button.hidden && r.width > 0), words: button?.textContent.trim() || "",
        primary: Boolean(button && !button.classList.contains("ghost")),
        // Build your house is for those without one (uxaudit14 #10), and the lede names theirs.
        build: document.querySelector(".village-acts .cta.start")?.getClientRects().length === 0,
        lede: document.querySelector(".village-head .lede")?.textContent.trim() || "",
        waiting: document.querySelector(".village-waiting")?.textContent.trim() || "",
        mine: document.getElementById("village-mine")?.hidden,
        // Their own card says Share your house in place of Report, and the page opens with one of the two in view
        // (a phone scrolls to the lit card).
        card: card?.textContent.trim() || "", report: Boolean(document.querySelector("#house-1 [data-report-house]")),
        inView: [button, card].some((el) => el && seen(el)) };
    });
    check(acts.shown && acts.words === "Share your house" && acts.primary && acts.build && acts.mine && acts.card === "Share your house"
      && !acts.report && acts.inView, `signed in, ${size}, their own house: Share your house is the primary, on their card, and in view (${JSON.stringify(acts)})`);
    check(acts.lede === "Your house is no. 1: share it" && !/next door|Build your house|your house\./.test(acts.waiting),
      `signed in, ${size}, house no. 1's owner: the lede names their house, and nothing asks them to build one ("${acts.lede}"; "${acts.waiting}")`);
    await page.screenshot({ path: path.join(out, `7-mine-${size}.png`) });
    // As a person would: the head's at a desk; on a phone, the card's the page opened on.
    await page.locator(size === "390" ? "#house-1 .house-share" : "#village-share").click();
    await page.waitForFunction(() => document.getElementById("share-sheet")?.open, null, { timeout: 10000 }).catch(() => {});
    // Once it has risen (site.css dialog[open]'s rise).
    await page.waitForTimeout(600);
    const sheet = await page.evaluate(() => {
      const dialog = document.getElementById("share-sheet");
      const r = dialog?.getBoundingClientRect();
      return { open: Boolean(dialog?.open), link: dialog?.querySelector("#share-link")?.value || "",
        head: dialog?.querySelector("h2")?.textContent || "", wide: r ? Math.round(r.width) : 0,
        to: [...(dialog?.querySelectorAll("a[data-to]") || [])].map((a) => a.dataset.to) };
    });
    check(sheet.open && sheet.link === `${stand.ORIGIN}/village?house=1` && /House no\. 1/.test(sheet.head) && sheet.to.includes("pinterest")
      && sheet.wide <= options.viewport.width, `signed in, ${size}: Share opens the site's sheet with their house's link (${JSON.stringify(sheet)})`);
    await page.screenshot({ path: path.join(out, `7-share-${size}.png`) });
    await page.locator('#share-sheet [data-copy="share-link"]').click();
    const copied = await page.evaluate(() => document.querySelector("#share-sheet .said")?.textContent || "");
    check(/Link copied|did not copy/.test(copied), `signed in, ${size}: Copy link says what it did ("${copied}")`);
    await page.keyboard.press("Escape");
    // Elsewhere in the village too: Find my house, and Share still theirs.
    await page.goto(`${stand.ORIGIN}/village?house=2`, { waitUntil: "load" });
    await wait(page);
    await page.waitForFunction(() => document.getElementById("village-share")?.hidden === false, null, { timeout: 15000 }).catch(() => {});
    const there = await page.evaluate(() => ({ mine: document.getElementById("village-mine")?.hidden === false
      ? document.getElementById("village-mine").getAttribute("href") : "", share: document.getElementById("village-share")?.hidden === false }));
    check(there.mine === "/village?house=1" && there.share, `signed in, ${size}, house no. 2: Find my house and Share your house (${JSON.stringify(there)})`);
    await made.close();
  }
} finally {
  await browser.close();
}
check(errors.length === 0, `no page errors${errors.length ? `: ${errors.slice(0, 3).join(" | ")}` : ""}`);
console.log(failed ? `village_flow: ${failed} FAIL` : "village_flow: 0 FAIL");
process.exit(failed ? 1 : 0);
