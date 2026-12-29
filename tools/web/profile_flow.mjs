// A person's page, /u/<handle> (api/people.js profilePage, docs/SOCIAL.md
// U5, supabase/profile_shows.sql), in a real browser at 390 and 1280 px, in
// light and dark, signed out and signed in.
//
//   node tools/web/profile_flow.mjs [--out=DIR]                       this checkout, the stand-in's people
//   node --env-file=.env tools/web/relay_server.mjs 8993 --hold=profile_shows &
//   node --env-file=.env tools/web/profile_flow.mjs --url=http://127.0.0.1:8993 --out=DIR
//   BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/profile_flow.mjs --url=<preview> --out=DIR
//
// The owner: "the users account/profile page needs to be drastically
// improved". What a person sees, on every page and both widths, themes and
// sign-ins:
//
//   the head: an avatar made from the handle (a coloured tile and the
//     initial, never a picture of a figure), or the picture its owner chose
//     (Robin's, here: supabase/avatars.sql), the name, @handle, the words
//     and links (https, rel="ugc nofollow"), one row of numbers with no
//     count of none, Follow, Share and More; at 390 px the avatar, the
//     name, the numbers and Follow on the first screen;
//   the models they pinned, in their order, first in the Models tab; a banner of
//     one of their models' pictures when they chose one, the one with
//     nothing behind the model (/m/<id>.cutout.png, the picture itself for
//     a model published before) on the theme's own ground, as a card's
//     picture is: no light box in the dark;
//   the tabs, Models · Builds · Lists, one shown, each with its count
//     once there is one, and what goes there said when it has nothing;
//   every model reached: a person with 60 has three pages, Show more
//     brings each (web/pager.js), and with no script each is a page of its
//     own, Show earlier and the numbered links real links;
//   whom they follow only when they chose to show it, and never a list of
//     who follows them: one who follows them is named only where More like
//     them names designers for their work (api/_alike.js);
//   what they earned (docs/SOCIAL.md U13 and section 7), a row of pills
//     under the numbers: each challenge won (a link to the model that won
//     it), then their level on each track of supabase/achievements.sql
//     (Designer, Built, Builder, Remixed, Tested, Challenger), the highest
//     first, each with its level and number on hover; before that file,
//     the five marks of before (ten builds, Tested, first model listed,
//     first build finished); none for somebody with nothing yet;
//   your own /profile's Achievements tab: a tile a track, in the tracks'
//     order, at the levels your page shows everybody, how far the next is
//     and the way there, a track not begun said so;
//   nothing scrolling sideways, no script error, no refused request.
//
// Locally (no --url) nothing leaves this machine: design_stand_in.mjs's
// people, served as design_flow.mjs serves them. Robin chose links, a
// banner and pins; the house account ("Brickworks", as the live gallery's
// models are credited) chose nothing and has a person-shaped page all the
// same; Ines has 60 models; Alex has nothing yet.
//
// With --url: throwaway accounts at Resend test addresses on that site's
// project. Ada makes a profile, lists two models and chooses links, a
// banner and pins through /api/people?op=showcase, which refuses what it
// should whether or not profile_shows.sql is applied, and says "not open
// yet" until it is. Her page is checked as above (links, banner and pins
// only once it is applied, or held by the relay). Her account is deleted
// at the end, and with it her row of profile_shows: read back with the
// secret key on a deployment; on the relay the table is held in memory,
// where the dry run (tools/profile_shows_try.sql) proves the cascade.
// Her achievements, earned by doing each thing: none with a profile alone;
// Designer once she lists (Designer · 3 models at her third); Tested once
// a model of hers is; Builder once she posts a photo of her build of Bob's
// model; Built · 10 times once her castle is built to its last step on ten
// devices (before supabase/achievements.sql, which the answer says: First
// model listed, Tested, First build finished and Ten builds). And Cy,
// who had a profile and a model in the gallery before saying he is under 13
// (an account from before the age question): his page, its answer and his
// achievements are shown to nobody, and his own /profile shows none.
// A challenge won is challenges_flow.mjs's, which has the challenge.
// Pictures in --out.
import { launch } from "./browser.mjs";
import * as stand from "./design_stand_in.mjs";
import { deleteAccount, mintSession, STORAGE_KEY } from "./session.mjs";
import { modelHash } from "../../api/_directory.js";
import { mkdirSync, readFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { HOUSE_HANDLE, minifigLayers, minifigOf } from "../../web/card.js";

// The minifigure an avatar made from [handle] shows (web/card.js minifigOf),
// as faceOf reads one in the page: its hair and face layers.
const minifigKey = (handle) => minifigLayers(minifigOf(handle)).map((file) => file.match(/(?:face|hair)-[\w-]+/)?.[0])
  .filter(Boolean).join(" ");

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "../..");
const remote = args.url ? String(args.url).replace(/\/+$/, "").replace(/\/app$/, "") : "";
const site = remote || stand.ORIGIN;
const out = args.out ? path.resolve(String(args.out)) : "";
if (out) mkdirSync(out, { recursive: true });
const widths = String(args.widths || "390,1280").split(",").map(Number);
const themes = String(args.themes || "light,dark").split(",");
const bypass = process.env.BW_BYPASS || "";
const headers = remote && bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};
const ID = /^[A-Za-z0-9]{10}$/;

let failed = 0;
let passed = 0;
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (ok) passed += 1;
  else failed += 1;
  return ok;
};
const errors = [];
function listen(page, who) {
  page.on("pageerror", (e) => errors.push(`${who}: ${String(e).slice(0, 200)}`));
  page.on("console", (m) => {
    if (m.type() === "error" || /Content Security Policy|Refused to/.test(m.text())) errors.push(`${who}: ${m.text().slice(0, 220)}`);
  });
}
const shot = (page, name, full = true) => (out ? page.screenshot({ path: path.join(out, name), fullPage: full, timeout: 60000 })
  .catch((trouble) => console.log(`  --    no picture ${name}: ${String(trouble).split("\n")[0]}`)) : null);

/// Until [test] holds in [page], or [ms] pass: whether it did.
const until = (page, test, arg, ms = 15000) => page.waitForFunction(test, arg, { timeout: ms }).then(() => true, () => false);

/// The page as a person reads it: its head, numbers, links, pins, tabs,
/// what its tab shows, and where things sit on the first screen.
const drawn = (page) => page.evaluate(() => {
  const box = (el) => (el ? el.getBoundingClientRect() : null);
  const shown = (el) => Boolean(el && !el.hidden && el.offsetParent !== null);
  const avatar = document.querySelector(".profile-head .avatar");
  const follow = document.querySelector(".profile-head button[data-follow]");
  const numbers = [...document.querySelectorAll(".numbers li")];
  const firstNumber = numbers.find(shown);
  return {
    name: document.querySelector(".profile-head h1")?.textContent || "",
    handle: document.querySelector(".profile-head .handle")?.textContent.replace(/\s+/g, " ").trim() || "",
    avatar: avatar ? { minifig: avatar.classList.contains("minifig") ? (avatar.style.backgroundImage.match(/(?:face|hair)-[\w-]+/g) || []).join(" ") : "",
      picture: Boolean(avatar.querySelector("img")), house: avatar.classList.contains("house"),
      loaded: Boolean(avatar.querySelector("img")?.naturalWidth),
      tile: [...avatar.classList].some((c) => /^c[1-8]$/.test(c)), bottom: box(avatar).bottom } : null,
    nameBottom: box(document.querySelector(".profile-head h1"))?.bottom ?? 1e9,
    numbersBottom: firstNumber ? box(firstNumber).bottom : null,
    follow: follow ? { shown: shown(follow), text: follow.textContent, bottom: box(follow).bottom } : null,
    numbers: numbers.map((li) => ({ kind: li.dataset.stat, shown: shown(li), n: li.querySelector("b")?.textContent || "",
      text: li.textContent.replace(/\s+/g, " ").trim() })),
    links: [...document.querySelectorAll(".profile .links a")].map((a) => ({ href: a.getAttribute("href"), rel: a.rel,
      text: a.textContent })),
    banner: document.querySelector(".profile .banner img")?.getAttribute("src") || "",
    bannerLoaded: Boolean(document.querySelector(".profile .banner img")?.naturalWidth),
    bannerGround: document.querySelector(".profile .banner")
      ? getComputedStyle(document.querySelector(".profile .banner")).backgroundImage : "",
    cardGround: document.querySelector(".model .frame") ? getComputedStyle(document.querySelector(".model .frame")).backgroundImage : "",
    pins: [...document.querySelectorAll(".pinned .model")].map((card) => card.dataset.id),
    // One section left is its heading (.work-head), read as the one tab open.
    tabs: [...document.querySelectorAll(".profile .tabs a, .profile .work > .work-head")].map((a) => ({ tab: a.dataset.tab,
      current: a.matches(".work-head") || a.getAttribute("aria-current") === "page", n: a.querySelector(".n")?.textContent || "" })),
    oneSection: (() => {
      const heading = document.querySelector(".profile .work > .work-head");
      if (!heading) return null;
      const style = getComputedStyle(heading);
      return { tag: heading.tagName, role: heading.getAttribute("role") || "", text: heading.textContent.replace(/\s+/g, " ").trim(),
        line: style.borderBottomWidth, row: Boolean(document.querySelector(".profile .work > .tabs")) };
    })(),
    panel: document.querySelector(".tab-panel")?.dataset.panel || "",
    cards: [...document.querySelectorAll("[data-models] .model")].map((card) => card.dataset.id),
    builds: document.querySelectorAll(".tab-panel figure.build").length,
    lists: [...document.querySelectorAll(".list-card")].map((card) => ({ id: card.dataset.id,
      pictures: card.querySelectorAll(".mosaic img").length, name: card.querySelector("b")?.textContent || "" })),
    empty: document.querySelector(".tab-panel .obj-empty, .tab-panel .state")?.textContent.replace(/\s+/g, " ").trim() || "",
    more: document.querySelector("nav.pager:not([hidden]) .pager-more:not([hidden])")?.getAttribute("href") || "",
    follows: [...document.querySelectorAll(".follows a")].map((a) => a.getAttribute("href")),
    // Every award, those behind a phone's "+N" too (web/card.js fitAwards); not the "+N".
    awards: [...document.querySelectorAll(".profile .awards li[data-award]")].map((li) => ({ id: li.dataset.award,
      text: li.textContent.replace(/\s+/g, " ").trim(), href: li.querySelector("a")?.getAttribute("href") || "",
      said: li.querySelector(".pill")?.title || "", icon: Boolean(li.querySelector("svg.icon use[href$='#award']")),
      level: Number(li.dataset.level) || 0 })),
    // Beside the numbers or under them, never before them.
    awardsAfter: Boolean(document.querySelector(".profile .numbers")?.compareDocumentPosition(document.querySelector(".profile .awards") || document.body)
      & Node.DOCUMENT_POSITION_FOLLOWING) && Boolean(document.querySelector(".profile .awards")),
    share: shown(document.querySelector("button[data-share]")),
    sideways: document.documentElement.scrollWidth > document.documentElement.clientWidth + 1,
    screen: innerHeight,
  };
});

/// What every person's page holds, whoever they are.
function headHolds(said, label, { name, handle, phone, pictured = false, likes = false, tabs = ["models", "builds", "lists"] }) {
  check(`${label}: "${said.name}", ${said.handle.split(" · ")[0]}`, said.name === name && said.handle.startsWith(`@${handle}`));
  // Their own picture, where they chose one (supabase/avatars.sql: Robin,
  // in the stand-in), on its tile until it loads; else the minifig made
  // from their handle (web/card.js minifigOf).
  if (pictured) {
    check(`${label}: their own picture as the avatar, loaded, over its tile`,
      Boolean(said.avatar && said.avatar.tile && said.avatar.picture && said.avatar.loaded));
  } else if (handle === HOUSE_HANDLE) {
    // Brickworks' own account is its mark, never a minifigure (docs/TRADEMARKS.md).
    check(`${label}: the house's avatar is the Brickworks mark, no minifig and no picture`,
      Boolean(said.avatar && said.avatar.house && !said.avatar.minifig && !said.avatar.picture));
  } else {
    check(`${label}: an avatar made from the handle (the minifig "${said.avatar?.minifig}" on a coloured tile, no picture)`,
      Boolean(said.avatar && said.avatar.tile && !said.avatar.picture && said.avatar.minifig === minifigKey(handle)));
  }
  const zeros = said.numbers.filter((one) => one.shown && (!one.n || one.n === "0"));
  check(`${label}: numbers ${said.numbers.filter((one) => one.shown).map((one) => one.text).join(" · ") || "(none yet)"}, no count of none`,
    zeros.length === 0);
  check(`${label}: tabs ${said.tabs.map((one) => `${one.tab}${one.n ? ` ${one.n}` : ""}${one.current ? "*" : ""}`).join(" · ")}`,
    // The tabs that hold something, Models alone where nothing does (an empty
    // one is not offered: api/people.js drawnProfile, pagefinish); Likes too
    // where they chose to show them (Robin, here: supabase/avatars.sql).
    said.tabs.map((one) => one.tab).join(",") === [...tabs, ...(likes ? ["likes"] : [])].join(",")
    && said.tabs.filter((one) => one.current).length === 1
      && said.tabs.every((one) => one.n !== "0")
      // Two or more: the row of tabs; one: its heading, no row (pagefinish).
      && (said.tabs.length > 1 ? !said.oneSection : Boolean(said.oneSection) && !said.oneSection.row));
  check(`${label}: every link https and ugc nofollow`, said.links.every((one) => /^https:\/\//.test(one.href)
    && /\bugc\b/.test(one.rel) && /\bnofollow\b/.test(one.rel)));
  if (phone) {
    const last = Math.max(said.avatar?.bottom ?? 1e9, said.nameBottom, said.numbersBottom ?? 0, said.follow?.shown ? said.follow.bottom : 0);
    check(`${label}: avatar, name, numbers and Follow on the first screen (to ${Math.round(last)} of ${said.screen} px)`, last <= said.screen);
  }
  check(`${label}: nothing sideways`, !said.sideways);
}

const browser = await launch({ signedOut: true });

/// A page of the site at [width] in [theme], [signedIn] or not.
async function open(pathname, { width, theme, signedIn = null, label }) {
  const phone = width < 600;
  const context = await browser.newContext({ viewport: { width, height: phone ? 844 : 900 }, colorScheme: theme,
    extraHTTPHeaders: headers, ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
  if (!remote) await stand.serveSite(context, { web: path.join(root, "web"), api: path.join(root, "api") });
  if (signedIn) {
    await context.addInitScript(([key, value, access]) => {
      try {
        localStorage.setItem(key, value);
        if (access) sessionStorage.setItem("brickworks.access", access);
      } catch { /* a browser that keeps nothing */ }
    }, signedIn);
  }
  // What Share copies, kept where the check reads it: the stand-in's site is
  // plain http, which a browser gives no clipboard.
  await context.addInitScript(() => {
    const keep = { writeText: async (text) => { window.copiedText = String(text); } };
    try {
      Object.defineProperty(navigator, "clipboard", { value: keep, configurable: true });
      // The share sheet uses the clipboard only on a secure page (web/share-sheet.js copy).
      Object.defineProperty(window, "isSecureContext", { value: true, configurable: true });
    } catch { /* kept as the browser has it */ }
  });
  const page = await context.newPage();
  listen(page, label);
  await page.goto(site + pathname, { waitUntil: "load", timeout: 60000 });
  await until(page, () => document.querySelector("button[data-share]") && !document.querySelector("button[data-share]").hidden);
  await page.evaluate(async () => {
    for (const img of document.querySelectorAll("img[loading=lazy]")) img.loading = "eager";
    await Promise.race([Promise.all([...document.images].map((img) => img.decode().catch(() => {}))),
      new Promise((done) => setTimeout(done, 8000))]);
  });
  return { page, context };
}

/// The stand-in's signed-in session (Sam), as web/account.js keeps one.
function standSession() {
  const kept = stand.signedInStorage();
  return [STORAGE_KEY, JSON.stringify(kept.session), JSON.stringify(kept.access)];
}

async function local() {
  console.log("1. Robin: links, a banner and three models pinned");
  for (const width of widths) {
    for (const theme of themes) {
      for (const who of ["out", "in"]) {
        const label = `Robin ${width} ${theme} ${who}`;
        const { page, context } = await open(`/u/${stand.HANDLE}`, { width, theme, label, signedIn: who === "in" ? standSession() : null });
        if (who === "in") await until(page, () => !document.querySelector("button[data-follow]")?.hidden);
        const said = await drawn(page);
        headHolds(said, label, { name: "Robin Castell", handle: stand.HANDLE, phone: width < 600, pictured: true, likes: true });
        const kinds = said.numbers.filter((one) => one.shown).map((one) => one.kind).join(",");
        check(`${label}: builds finished and remixes first (${kinds}); 77 builds, the sum of the cards`,
          kinds === "builds,remixes,models,likes,followers,following" && said.numbers[0].n === "77");
        check(`${label}: two links, said as their domain (${said.links.map((one) => one.text).join(", ")})`,
          said.links.map((one) => one.text).join(",") === "robin-castell.example/castles,flickr.com/photos/robin-castell");
        check(`${label}: the watchtower across the top, cut out (${said.banner}), loaded, on the cards' ground (${said.bannerGround.slice(0, 60)})`,
          said.banner === `/m/${stand.MODEL_ID}.cutout.png` && said.bannerLoaded
          && /gradient/.test(said.bannerGround) && said.bannerGround === said.cardGround);
        check(`${label}: pinned in Robin's order: ${said.pins.join(", ")}`, said.pins.join(",") === `DesignGea1,${stand.MODEL_ID},DesignFox1`);
        check(`${label}: achievements ${said.awards.map((one) => one.text).join(" · ")}, the win a link to the watchtower, each with its icon and what it means`,
          said.awards.map((one) => one.id).join(",") === "won,built,designer,builder,remixed,tested,challenger"
          && said.awards[0].text === "Won “Castle September”, by hand" && said.awards[0].href === `/m/${stand.MODEL_ID}`
          && said.awards.slice(1).map((one) => one.text).join("|")
            === "Built · 50 times|Designer · 3 models|Builder · first build|Remixed · once|Tested · first model|Challenger · first challenge"
          && said.awards[1].said === "Level 3 of 6: 77 builds finished to the last step"
          && said.awards.slice(1).every((one) => one.level > 0) && said.awards.every((one) => one.icon && one.said));
        check(`${label}: Models shown, 4 cards; whom Robin follows, shown by choice (${said.follows.join(", ")}); Follow ${said.follow?.shown ? "shown" : "hidden"}`,
          said.panel === "models" && said.cards.length === 4 && said.follows.join(",") === "/u/priya-plays,/u/mika-mocs"
          && Boolean(said.follow?.shown));
        // Jo follows Robin; Robin does not follow Jo: nobody's followers are
        // listed. Jo's watchtower is a castle, as Robin's are, so More like
        // Robin names Jo for the work (api/_alike.js), which follows only
        // order: read once it is drawn, Jo is there and nowhere else.
        await until(page, () => document.documentElement.dataset.alike);
        const jo = await page.evaluate(() => {
          const rest = document.documentElement.cloneNode(true);
          rest.querySelector("#alike")?.remove();
          return { elsewhere: rest.outerHTML.includes("jo-bricks"), alike: document.documentElement.dataset.alike,
            said: document.querySelector('#alike li.person-row[data-handle="jo-bricks"] small')?.textContent || "" };
        });
        check(`${label}: no list of who follows Robin; Jo only in More like Robin, for the work ("${jo.said}", ${jo.alike})`,
          !jo.elsewhere && jo.alike === "shown" && jo.said.startsWith("Castles and fantasy"));
        if (width >= 600 && who === "out") {
          // Share opens the site's share sheet (docs/SOCIAL.md section 7):
          // the page's link, Copy link said in the sheet, and Post it to,
          // Pinterest pinning Robin's banner.
          await page.click("button[data-share]");
          const sheet = await until(page, () => document.querySelector("dialog.share-sheet[open]")
            && document.activeElement?.id === "share-link");
          await page.click('dialog.share-sheet [data-copy="share-link"]');
          const told = await until(page, () => document.querySelector("dialog.share-sheet .said")?.textContent === "Link copied");
          const got = await page.evaluate(() => ({ copied: window.copiedText || "", link: document.getElementById("share-link")?.value,
            to: [...document.querySelectorAll("dialog.share-sheet .share-to a[data-to]")].map((a) => `${a.dataset.to} ${a.href}`) }));
          const url = `${stand.ORIGIN}/u/${stand.HANDLE}`;
          check(`${label}: Share opens its sheet on the page's link (${got.link}); Copy link copies it ("${got.copied}") and says so; `
            + `Post it to ${got.to.map((one) => one.split(" ")[0]).join(", ")}`, Boolean(sheet) && told && got.link === url && got.copied === url
            && ["reddit", "bluesky", "pinterest", "x", "facebook", "email"].every((to) => got.to.some((one) => one.startsWith(`${to} `)
              && one.includes(encodeURIComponent(url))))
            && got.to.some((one) => one.startsWith("pinterest ") && one.includes(encodeURIComponent("/m/"))));
          await page.keyboard.press("Escape");
          await until(page, () => !document.querySelector("dialog.share-sheet[open]"));
          await page.click(".profile-head .more-menu summary");
          check(`${label}: More opens with Report it`, await until(page, () => document.querySelector(".profile-head .more-menu[open] button[data-report]")?.offsetParent !== null));
          await page.keyboard.press("Escape");
        }
        await shot(page, `robin_${width}_${theme}_${who}.png`);
        await shot(page, `robin_${width}_${theme}_${who}_fold.png`, false);
        await context.close();
      }
    }
  }

  console.log("2. Robin's other tabs");
  for (const width of widths) {
    for (const theme of themes) {
      const { page, context } = await open(`/u/${stand.HANDLE}?tab=builds`, { width, theme, label: `builds ${width} ${theme}` });
      let said = await drawn(page);
      const loaded = await page.evaluate(() => [...document.querySelectorAll(".tab-panel figure.build img")].every((img) => img.naturalWidth > 0));
      check(`builds ${width} ${theme}: the Builds tab, ${said.builds} photos in columns, loaded`, said.panel === "builds"
        && said.tabs.find((one) => one.current)?.tab === "builds" && said.builds === Number(said.tabs.find((one) => one.tab === "builds")?.n) && said.builds > 0 && loaded);
      check(`builds ${width} ${theme}: nothing sideways`, !said.sideways);
      await shot(page, `robin-builds_${width}_${theme}.png`);
      await page.click('.profile .tabs a[data-tab="lists"]');
      await page.waitForLoadState("load");
      said = await drawn(page);
      check(`lists ${width} ${theme}: ${said.lists.map((one) => `"${one.name}" (${one.pictures} pictures)`).join(", ")}`,
        said.panel === "lists" && said.lists.length === 2 && said.lists[0].pictures === 3 && said.lists[1].pictures === 2);
      check(`lists ${width} ${theme}: nothing sideways`, !said.sideways);
      await shot(page, `robin-lists_${width}_${theme}.png`);
      await context.close();
    }
  }

  console.log("3. The house account, and somebody with nothing yet");
  for (const width of widths) {
    for (const theme of themes) {
      const house = await open("/u/brickworks?tests=1", { width, theme, label: `house ${width} ${theme}` });
      let said = await drawn(house.page);
      headHolds(said, `house ${width} ${theme}`, { name: "Brickworks", handle: "brickworks", phone: width < 600, tabs: ["models"] });
      check(`house ${width} ${theme}: its 7 models, no banner, no pins, no links`, said.cards.length === 7 && !said.banner
        && said.pins.length === 0 && said.links.length === 0);
      check(`house ${width} ${theme}: achievements ${said.awards.map((one) => one.text).join(" · ")}, no challenge won`,
        said.awards.map((one) => one.text).join("|") === "Designer · 3 models" && !said.awards.some((one) => one.id === "won"));
      await shot(house.page, `house_${width}_${theme}.png`);
      // On somebody else's page a tab with nothing in it is not offered (pagefinish): it was a dead end.
      check(`house ${width} ${theme}: tabs ${said.tabs.map((one) => one.tab).join(", ")}: no Builds, which holds nothing, Models open`,
        !said.tabs.some((one) => one.tab === "builds") && said.tabs.find((one) => one.current)?.tab === "models"
        && said.tabs.every((one) => one.n !== ""));
      // One section left: its heading and count, no row of one tab (the lead's look, pagefinish).
      const one = said.oneSection;
      check(`house ${width} ${theme}: Models alone is its heading, "${one?.text}", no tab row, no tab line`,
        one?.tag === "H2" && !one.role && !one.row && one.line === "0px" && /^Models \d+$/.test(one.text));
      await house.context.close();
      const alex = await open("/u/new-here", { width, theme, label: `new ${width} ${theme}` });
      said = await drawn(alex.page);
      headHolds(said, `new ${width} ${theme}`, { name: "Alex Moreau", handle: "new-here", phone: width < 600, tabs: ["models"] });
      check(`new ${width} ${theme}: no numbers, no achievements, Models says what goes there: "${said.empty.slice(0, 50)}…"`,
        said.numbers.every((one) => !one.shown) && said.awards.length === 0 && /^Nothing in the gallery yet\./.test(said.empty));
      check(`new ${width} ${theme}: nothing in any tab, Models alone (${said.tabs.map((one) => one.tab).join(", ")})`,
        said.tabs.map((one) => one.tab).join(",") === "models");
      check(`new ${width} ${theme}: Models is its heading, "${said.oneSection?.text}", no count of none, no tab row`,
        said.oneSection?.tag === "H2" && !said.oneSection.row && said.oneSection.text === "Models");
      await shot(alex.page, `new_${width}_${theme}.png`);
      await alex.context.close();
    }
  }

  console.log("4. Ines: 60 models, every one reached");
  for (const width of widths) {
    const theme = themes[themes.length - 1];
    const { page, context } = await open("/u/ines-many?tests=1", { width, theme, label: `Ines ${width}` });
    let said = await drawn(page);
    check(`Ines ${width}: pinned ${said.pins.join(", ")}; Models ${said.tabs[0].n}; the first page ${said.cards.length} cards`,
      said.pins.join(",") === "InesMod003,InesMod059" && said.tabs[0].n === "60" && said.cards.length === 24);
    for (const wanted of [48, 60]) {
      await page.click(".pager-more");
      await until(page, (n) => document.querySelectorAll("[data-models] .model").length >= n, wanted);
    }
    said = await drawn(page);
    const all = new Set(said.cards);
    const every = Array.from({ length: 60 }, (_, at) => `InesMod${String(at + 1).padStart(3, "0")}`);
    check(`Ines ${width}: Show more twice: ${said.cards.length} cards, ${all.size} different, every one of hers, then no Show more`,
      said.cards.length === 60 && every.every((id) => all.has(id)) && !said.more);
    check(`Ines ${width}: nothing sideways`, !said.sideways);
    await shot(page, `ines_${width}_${theme}_all.png`);
    await context.close();
  }
  // With no script: each page a page of its own.
  const third = await stand.serverPage(path.join(root, "api"), "/u/ines-many?tab=models&page=3&tests=1");
  const grid = /<div class="models" id="models" data-models[^>]*>([\s\S]*?)<\/div>\s*<nav class="pager"/.exec(third.html)?.[1] || "";
  // A card is an article, its id its own (web/card.js).
  const cards = [...grid.matchAll(/<article class="model" data-id="(InesMod\d{3})"/g)].map((one) => one[1]);
  const earlier = /<p class="pager-earlier" data-pager-earlier="models"><a class="cta ghost" href="([^"]+)"/.exec(third.html)?.[1] || "";
  const first = third.html.includes('<a href="/u/ines-many?tab=models&amp;tests=1" aria-label="Page 1">');
  check(`page 3 as served: ${cards.length} cards (${cards[0]}…${cards[cards.length - 1]}), no Show more, Show earlier to ${earlier}, `
    + `page 1 a link`, third.status === 200 && cards.length === 12 && /data-pager-go="more" hidden/.test(third.html)
    && earlier === "/u/ines-many?tab=models&amp;page=2&amp;tests=1" && first);
  const nobody = await stand.serverPage(path.join(root, "api"), "/u/nobody-here");
  check(`a handle nobody has: ${nobody.status}`, nobody.status === 404);

  console.log("5. Your own page shows what you earned, as everybody sees it on your page");
  const theirs = await stand.serverPage(path.join(root, "api"), "/u/sam-builds");
  const shownToAll = [...theirs.html.matchAll(/<li data-award="([a-z]+)"/g)].map((one) => one[1]);
  for (const width of widths) {
    const theme = themes[0];
    const phone = width < 600;
    const context = await browser.newContext({ viewport: { width, height: phone ? 844 : 900 }, colorScheme: theme,
      ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
    await stand.serveSite(context, { web: path.join(root, "web"), api: path.join(root, "api") });
    await context.addInitScript(([key, value, access]) => {
      try {
        localStorage.setItem(key, value);
        if (access) sessionStorage.setItem("brickworks.access", access);
      } catch { /* a browser that keeps nothing */ }
    }, standSession());
    const page = await context.newPage();
    listen(page, `your page ${width}`);
    await page.goto(`${site}/profile`, { waitUntil: "load", timeout: 60000 });
    await until(page, () => document.documentElement.dataset.profile === "ready");
    const mine = await page.evaluate(() => [...document.querySelectorAll("#awards-shown .awards li[data-award]")]
      .map((li) => `${li.dataset.award}:${li.textContent.trim()}`));
    check(`your page ${width} ${theme}: ${mine.join(" · ") || "(none)"}, as /u/sam-builds shows everybody (${shownToAll.join(", ")})`,
      mine.length > 0 && mine.map((one) => one.split(":")[0]).join(",") === shownToAll.join(","));
    // In your studio (toolsB): the account's own models, as GET /api/models
    // lists them, each its parts and the studio's open of it; the press
    // itself is tools/web/your_models_flow.mjs's, on a local export.
    const kept = stand.apiAnswer({ url: new URL("/api/models", stand.ORIGIN), method: "GET", state: { signedIn: true } }).json.models;
    const studio = await page.evaluate(() => ({ heading: document.querySelector("#yours:not([hidden]) h2")?.textContent.trim() || "",
      cards: [...document.querySelectorAll("#yours-list .model")].map((card) => [card.querySelector("b")?.textContent.trim(),
        card.querySelector(".parts")?.textContent.trim(), card.querySelector("a.open")?.getAttribute("href")]) }));
    const wanted = kept.map((one) => [one.name, `${one.parts} parts`, `/app?model=${encodeURIComponent(`user://models/${one.name}.ldr`)}`]);
    check(`your page ${width} ${theme}: "${studio.heading}" lists ${JSON.stringify(studio.cards)}`,
      studio.heading === "In your studio" && JSON.stringify(studio.cards) === JSON.stringify(wanted));
    // Sam's models are in the gallery: no card asking for a first one (uxaudit16 #8; section 6).
    const act = await page.evaluate(() => ({ said: document.documentElement.dataset.firstAct || "", hidden: document.getElementById("first-act")?.hidden }));
    check(`your page ${width} ${theme}: with models in the gallery, no first-act card (${act.said})`, act.said === "none" && act.hidden === true);
    await shot(page, `yours_${width}_${theme}.png`, false);
    // Achievements: every track, where you are on it and the way to the next.
    await page.click('#tabs a[data-tab="achievements"]');
    await until(page, () => document.querySelector('[data-panel="achievements"]:not([hidden]) #achievements li'));
    const tiles = await page.evaluate(() => [...document.querySelectorAll("#achievements li")].map((li) => ({
      track: li.dataset.track, level: Number(li.dataset.level), name: li.querySelector("h3")?.textContent.trim() || "",
      icon: Boolean(li.querySelector("h3 svg.icon use[href$='#award']")),
      lines: [...li.querySelectorAll("p")].map((one) => one.textContent.trim()),
      bar: li.querySelector(".reach span")?.style.width || "", how: li.querySelector(".how a")?.getAttribute("href") || "",
      dashed: getComputedStyle(li).borderTopStyle === "dashed" })));
    const tab = await page.evaluate(() => ({ address: location.search,
      current: document.querySelector('#tabs [aria-current="page"]')?.dataset.tab || "" }));
    const levels = Object.fromEntries(tiles.map((one) => [one.track, one.level]));
    const built = tiles.find((one) => one.track === "built") || { lines: [] };
    const challenger = tiles.find((one) => one.track === "challenger") || { lines: [] };
    check(`your page ${width} ${theme}: Achievements (${tab.address}), a tile a track in order: ${tiles.map((one) => `${one.name}:${one.level}`).join(" · ")}`,
      tab.current === "achievements" && tab.address === "?tab=achievements"
      && tiles.map((one) => one.track).join(",") === "designer,built,builder,remixed,tested,challenger,streak"
      && tiles.every((one) => one.icon) && shownToAll.every((id) => levels[id] > 0));
    check(`your page ${width} ${theme}: Built says where it is and what is next: ${built.lines.join(" / ")} (${built.bar})`,
      built.name === "Built · once" && built.lines.join("|") === "Level 1 of 6|9 builds finished to the last step.|1 more to reach Built · 10 times.|Each build of one of your models that somebody finishes counts."
      && built.bar === "90%" && !built.dashed);
    check(`your page ${width} ${theme}: a track not begun, dashed: ${challenger.lines.join(" / ")}, its way ${challenger.how}`,
      challenger.level === 0 && challenger.name === "Challenger" && challenger.dashed
      && challenger.lines.join("|") === "Not reached yet|0 challenges entered.|1 more to reach Challenger · first challenge.|Enter this month's building challenge."
      && challenger.how === "/challenge" && challenger.bar === "0%");
    await shot(page, `achievements_${width}_${theme}.png`, false);
    await context.close();
  }

  // uxaudit16 #8: 5 people made a profile and none listed a model; after Make my profile the page said "Share a
  // model from the app (Share, on its bar)" on an empty tab, with no button, no founding mark, no village.
  console.log("6. A new member makes their profile and is offered their first public act");
  const SAYS = { "": "Founding builder no. 1 is still open: the first 100 builders to make something public carry the mark on their page for good.",
    de: "Gründungsmitglied Nr. 1 ist noch frei: Die ersten 100 Bauenden, die etwas öffentlich zeigen, tragen das Zeichen für immer auf ihrer Seite." };
  for (const width of widths) {
    for (const theme of themes) {
      for (const code of width >= 600 && theme === themes[0] ? ["", "de"] : [""]) {
        const label = `new member ${width} ${theme}${code ? ` /${code}` : ""}`;
        const phone = width < 600;
        const context = await browser.newContext({ viewport: { width, height: phone ? 844 : 900 }, colorScheme: theme,
          ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
        // Signed in as somebody with no profile yet (the stand-in's fresh person, aged so no question comes first).
        await stand.serveSite(context, { web: path.join(root, "web"), api: path.join(root, "api"),
          state: { fresh: { aged: true, profile: null, follows: new Set() } } });
        await context.addInitScript(([key, value, access]) => {
          try {
            localStorage.setItem(key, value);
            if (access) sessionStorage.setItem("brickworks.access", access);
          } catch { /* a browser that keeps nothing */ }
        }, standSession());
        const page = await context.newPage();
        listen(page, label);
        await page.goto(`${site}${code ? `/${code}` : ""}/profile`, { waitUntil: "load", timeout: 60000 });
        await until(page, () => document.documentElement.dataset.profile === "ready");
        const before = await page.evaluate(() => ({ start: !document.getElementById("start").hidden, act: document.documentElement.dataset.firstAct || "" }));
        check(`${label}: Make your profile first, no first-act card yet (${before.act})`, before.start && before.act === "none");
        await page.fill("#name", "Nova Reyes");
        await page.fill("#handle", `nova-${width}-${theme}${code ? `-${code}` : ""}`);
        await page.click("#save");
        const shown = await until(page, () => document.getElementById("first-act") && !document.getElementById("first-act").hidden);
        const card = await page.evaluate(() => {
          const el = document.getElementById("first-act");
          return { title: el.querySelector("h2")?.textContent.trim() || "", said: document.getElementById("first-act-said")?.textContent.trim() || "",
            links: [...el.querySelectorAll("a")].map((a) => a.getAttribute("href")), act: document.documentElement.dataset.firstAct || "",
            wide: document.documentElement.scrollWidth > innerWidth + 1 };
        });
        await shot(page, `first_act_${width}_${theme}${code ? `_${code}` : ""}.png`, false);
        // The Models tab, empty, offers the same two.
        await page.click('#tabs a[data-tab="models"]');
        await until(page, () => document.getElementById("no-models") && !document.getElementById("no-models").hidden);
        card.empty = await page.evaluate(() => [...document.querySelectorAll("#no-models:not([hidden]) a")].filter((a) => a.offsetWidth)
          .map((a) => a.getAttribute("href")));
        // Share a model, then Build your house in the village: the studio's Share and its guide (a copy's
        // links carry its language into the app: /app?lang=de&share=).
        const ways = (links) => links.length === 2 && /^\/app\?(lang=[a-z]{2}&)?share\b/.test(links[0])
          && /^\/app\?(lang=[a-z]{2}&)?tour\b/.test(links[1]);
        check(`${label}: after Make my profile, "${card.title}": "${card.said}" (${card.act})`, shown && card.act === "founder-1" && card.said === SAYS[code]);
        check(`${label}: its ways in, ${card.links.join(" and ")}; the empty Models tab's, ${card.empty.join(" and ") || "none"}; nothing sideways`,
          ways(card.links) && ways(card.empty) && !card.wide);
        await shot(page, `first_act_models_${width}_${theme}${code ? `_${code}` : ""}.png`, false);
        await context.close();
      }
    }
  }
}

/// A throwaway account's request to the site's API.
async function api(pathname, { method = "GET", token, body } = {}) {
  const sent = { ...headers };
  if (token) sent.authorization = `Bearer ${token}`;
  if (body !== undefined) sent["content-type"] = "application/json";
  const reply = await fetch(site + pathname, { method, headers: sent, body: body === undefined ? undefined : JSON.stringify(body) });
  return { status: reply.status, json: await reply.json().catch(() => null) };
}

/// [count] 1 x 2 bricks, each its own step: a model small enough to share.
function stepped(name, count, rand) {
  const lines = [`0 ${name}`, `0 Name: profile_${rand}.ldr`, "0 Author: Profile Flow", `0 !BRICKWORKS PAGES {"v":1,"steps":${count}}`];
  for (let n = 0; n < count; n++) lines.push(`1 14 ${(n % 6) * 80} ${-24 * Math.floor(n / 6)} 0 1 0 0 0 1 0 0 0 1 3004.dat`, "0 STEP");
  return `${lines.join("\r\n")}\r\n`;
}

/// The app's finding of [text] as the Share panel sends it: all four passed.
const finding = (text, count) => ({ v: 1, app: "0.3.0", model: modelHash(text), steps: count, parts: count,
  tests: Object.fromEntries(["stands", "steps", "parts", "whole"].map((name) => [name, { ok: true, why: "The profile flow's model" }])) });

// Whether the site has supabase/achievements.sql (the answer's levels):
// its tracks' levels, else the marks of before.
let levelled = null;
// Each handle's founding number as its answer gives it (supabase/founders.sql,
// 12-13): the first public act makes a check's account one of the checks' own
// founders, first among its marks, until their hundred are given. The flow
// expected none and failed on brickworks.diy from then on, 13 times a run.
const founders = new Map();
const marksOf = (before, after, handle) =>
  (founders.get(handle) >= 1 ? "founder," : "") + (levelled ? after : before);

/// What [handle]'s page answers it earned (?op=profile), by id: "listed,built".
async function earned(handle) {
  const r = await api(`/api/people?op=profile&handle=${handle}&tests=1`);
  if (r.status === 200 && levelled === null) levelled = Array.isArray(r.json?.levels);
  if (r.status === 200) founders.set(handle, r.json?.founder);
  return r.status === 200 ? (r.json?.achievements || []).map((one) => one.id).join(",") : `HTTP ${r.status}`;
}

async function deployed() {
  const rand = randomBytes(4).toString("hex");
  const adaEmail = `delivered+bw-profile-ada-${rand}@resend.dev`;
  const bobEmail = `delivered+bw-profile-bob-${rand}@resend.dev`;
  const cyEmail = `delivered+bw-profile-cy-${rand}@resend.dev`;
  const ADA = `profile-ada-${rand}`;
  const CY = `profile-cy-${rand}`;
  const made = [];
  const others = [];
  let ada = null;
  let bob = null;
  let cy = null;
  try {
    console.log("1. Ada makes a profile, lists two models, and chooses what her page shows");
    ada = await mintSession(adaEmail);
    bob = await mintSession(bobEmail);
    let r = await api("/api/people?op=profile", { method: "POST", token: ada.access_token,
      body: { handle: ADA, name: "Ada Profile", bio: "Castles and small machines, for the profile flow." } });
    check(`Ada's profile: ${r.status} /u/${r.json?.handle}`, r.status === 200 && r.json?.handle === ADA);
    let marks = await earned(ADA);
    check(`a profile alone has earned nothing: "${marks}" (${levelled ? "levels, supabase/achievements.sql" : "the marks of before"})`,
      marks === "");
    const picture = readFileSync(path.join(root, "web/share.png")).toString("base64");
    for (const [file, name] of [["castle.ldr", "Profile Castle"], ["lighthouse.ldr", "Profile Lighthouse"]]) {
      r = await api("/api/share", { method: "POST", token: ada.access_token, body: { name: `${name} ${rand}`, author: "Ada Profile",
        model: readFileSync(path.join(root, "models", file), "utf8"), image: picture, listed: true, kind: "castle",
        tags: "profile flow", licence: "cc-by-4.0" } });
      check(`listed ${name}: ${r.status} ${r.json?.id}`, r.status === 201 && ID.test(String(r.json?.id || "")));
      made.push(r.json?.id);
    }
    marks = await earned(ADA);
    check(`listed, she has her first model listed: "${marks}"`, marks === marksOf("listed", "designer", ADA));
    {
      // A model the app tested as she shared it.
      const text = stepped(`Profile Tested ${rand}`, 6, rand);
      r = await api("/api/share", { method: "POST", token: ada.access_token, body: { name: `Profile Tested ${rand}`,
        author: "Ada Profile", model: text, image: picture, listed: true, tested: finding(text, 6) } });
      check(`a Tested one listed: ${r.status} ${r.json?.id}, Tested ${r.json?.tested?.passed}`, r.status === 201 && r.json?.tested?.passed === true);
      made.push(r.json?.id);
    }
    marks = await earned(ADA);
    check(`...and Tested, three models listed: "${marks}"`, marks === marksOf("tested,listed", "designer,tested", ADA));
    {
      // Bob lists a model, and Ada posts a photo of her real build of it.
      r = await api("/api/share", { method: "POST", token: bob.access_token, body: { name: `Profile Bob's ${rand}`, author: "Bob Profile",
        model: readFileSync(path.join(root, "models", "castle.ldr"), "utf8"), image: picture, listed: true } });
      others.push([r.json?.id, bob]);
      const png = readFileSync(path.join(root, "web/share.png"));
      const start = await api("/api/people?op=photo_start", { method: "POST", token: ada.access_token,
        body: { model: r.json?.id, type: "image/png", size: png.length } });
      const sent = start.status === 200 ? await fetch(start.json.upload, { method: "PUT", headers: { "content-type": "image/png" }, body: png }) : null;
      const kept = start.status === 200 ? await api("/api/people?op=photo", { method: "POST", token: ada.access_token,
        body: { model: r.json?.id, ticket: start.json.ticket } }) : start;
      check(`her photo of her build of Bob's model: ${start.status}, ${sent?.status ?? "-"}, ${kept.status}`, kept.status === 201);
    }
    marks = await earned(ADA);
    check(`...and her first build finished: "${marks}"`, marks === marksOf("tested,listed,built", "designer,builder,tested", ADA));
    {
      // Her castle built to its last step on ten devices (the desktop app's finish).
      const counted = [];
      for (let n = 0; n < 10; n += 1) {
        const one = await fetch(`${site}/api/share?op=built&id=${made[0]}`, { method: "POST", body: JSON.stringify({ device: randomBytes(16).toString("hex") }),
          headers: { ...headers, "content-type": "application/json", "user-agent": "Brickworks/0.3.0 (desktop)" } });
        counted.push((await one.json().catch(() => ({}))).counted === true);
      }
      check(`her castle finished on ten devices: ${counted.filter(Boolean).length} counted`, counted.every(Boolean));
    }
    marks = await earned(ADA);
    check(`...and ten builds of her models, the rarest first: "${marks}"`,
      marks === marksOf("ten,tested,listed,built", "designer,built,builder,tested", ADA));

    // Refused whether or not profile_shows.sql is applied: each is checked first.
    const refused = [
      ["signed out", null, { links: ["https://ada.example"] }, 401],
      ["a link not https", ada, { links: ["http://ada.example"] }, 400],
      ["three links", ada, { links: ["https://a.example", "https://b.example", "https://c.example"] }, 400],
      ["javascript:", ada, { links: ["javascript:alert(1)"] }, 400],
      ["four pins", ada, { pins: ["AAAAAAAAAA", "BBBBBBBBBB", "CCCCCCCCCC", "DDDDDDDDDD"] }, 400],
      ["a model not hers", ada, { pins: ["AAAAAAAAAA"] }, 422],
      ["Bob pinning Ada's model", bob, { pins: [made[0]] }, 422],
    ];
    for (const [what, who, body, status] of refused) {
      r = await api("/api/people?op=showcase", { method: "POST", token: who?.access_token, body });
      check(`refused, ${what}: ${r.status} "${r.json?.error}"`, r.status === status);
    }
    r = await api("/api/people?op=showcase", { method: "POST", token: ada.access_token,
      body: { links: ["ada-builds.example/castles", "https://www.flickr.com/photos/ada"], banner: made[1], pins: [made[1], made[0]] } });
    const applied = r.status === 200;
    check(applied ? `kept: links ${r.json.links.join(", ")}, banner ${r.json.banner}, pins ${r.json.pins.join(", ")}`
      : `not open yet: ${r.status} "${r.json?.error}"`, applied ? r.json.links[0] === "https://ada-builds.example/castles"
      && r.json.banner === made[1] && r.json.pins.join(",") === `${made[1]},${made[0]}`
      : r.status === 503 && /not open on Brickworks yet/.test(r.json?.error || ""));
    const me = await api("/api/people?op=me", { token: ada.access_token });
    check(`her account page has them to choose from: ${me.json?.showcase?.models?.length} models`,
      me.status === 200 && me.json.showcase.ready === applied && me.json.showcase.models.length === 3);

    console.log("2. Her page, at both widths and themes, signed out and as Bob");
    for (const width of widths) {
      for (const theme of themes) {
        for (const who of ["out", "in"]) {
          const label = `Ada ${width} ${theme} ${who}`;
          const signedIn = who === "in" ? [STORAGE_KEY, JSON.stringify(bob.kept), ""] : null;
          const { page, context } = await open(`/u/${ADA}?tests=1`, { width, theme, label, signedIn });
          await until(page, () => !document.querySelector("button[data-follow]")?.hidden);
          const said = await drawn(page);
          // Her models and builds; no list of hers, so no Lists (pagefinish).
          headHolds(said, label, { name: "Ada Profile", handle: ADA, phone: width < 600, tabs: ["models", "builds"] });
          check(`${label}: her 3 models; the Models tab shown`, said.panel === "models" && said.cards.length === 3
            && said.cards.every((id) => made.includes(id)) && said.tabs[0].n === "3");
          check(`${label}: what she earned, after her numbers: ${said.awards.map((one) => one.text).join(" · ")}`,
            said.awards.map((one) => one.id).join(",") === marksOf("ten,tested,listed,built", "designer,built,builder,tested", ADA)
            && said.awards.every((one) => one.icon)
            && said.awardsAfter);
          check(applied ? `${label}: links, the lighthouse across the top, pins in her order`
            : `${label}: no links, banner or pins before profile_shows.sql`, applied
            ? said.links.length === 2 && said.banner === `/m/${made[1]}.cutout.png` && said.bannerLoaded
              && /gradient/.test(said.bannerGround) && said.pins.join(",") === `${made[1]},${made[0]}`
            : said.links.length === 0 && !said.banner && said.pins.length === 0);
          await shot(page, `ada_${width}_${theme}_${who}.png`);
          await context.close();
        }
      }
    }

    console.log("3. Cy had a profile and a model in the gallery, then said he is under 13");
    cy = await mintSession(cyEmail);
    r = await api("/api/people?op=profile", { method: "POST", token: cy.access_token, body: { handle: CY, name: "Cy Profile" } });
    const cys = await api("/api/share", { method: "POST", token: cy.access_token, body: { name: `Profile Cy ${rand}`, author: "Cy Profile",
      model: readFileSync(path.join(root, "models", "castle.ldr"), "utf8"), image: picture, listed: true } });
    others.push([cys.json?.id, cy]);
    marks = await earned(CY);
    check(`before: /u/${CY} shows his first model listed ("${marks}")`, r.status === 200 && marks === marksOf("listed", "designer", CY));
    // As an account from before the age question stands once it answers
    // under 13: its row says so (answer_age would also take its models out
    // of the gallery; here they stay in it, the harder case).
    const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
    const secret = process.env.SUPABASE_SECRET_KEY || "";
    const said = await fetch(`${base}/rest/v1/profiles?id=eq.${cy.kept.user_id}`, { method: "PATCH",
      headers: { apikey: secret, authorization: `Bearer ${secret}`, "content-type": "application/json", prefer: "return=minimal" },
      body: JSON.stringify({ over_13: false, age_asked_at: new Date().toISOString() }) });
    const page = await fetch(`${site}/u/${CY}?tests=1`, { headers });
    const body = await page.text();
    const json = await api(`/api/people?op=profile&handle=${CY}&tests=1`);
    check(`after (${said.status}): his page ${page.status}, its answer ${json.status}, neither naming what he earned`,
      said.ok && page.status === 404 && json.status === 404 && !/First model listed|data-award/.test(body)
      && !/achievements|First model listed/.test(JSON.stringify(json.json || {})));
    {
      const width = widths[0];
      const phone = width < 600;
      const context = await browser.newContext({ viewport: { width, height: phone ? 844 : 900 }, colorScheme: themes[0],
        extraHTTPHeaders: headers, ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
      await context.addInitScript(([key, value]) => {
        try { localStorage.setItem(key, value); } catch { /* a browser that keeps nothing */ }
      }, [STORAGE_KEY, JSON.stringify(cy.kept)]);
      const his = await context.newPage();
      listen(his, `Cy's own page ${width}`);
      await his.goto(`${site}/profile`, { waitUntil: "load", timeout: 60000 });
      await until(his, () => document.documentElement.dataset.profile === "ready", undefined, 45000);
      const own = await his.evaluate(() => ({ young: document.documentElement.dataset.young,
        awards: document.querySelectorAll("#awards-shown li, .awards li").length,
        told: document.getElementById("young")?.hidden === false }));
      check(`his own /profile at ${width}: under 13 said (${own.young}), no achievements (${own.awards})`,
        own.young === "yes" && own.told && own.awards === 0);
      await shot(his, `cy_own_${width}.png`, false);
      await context.close();
    }
  } finally {
    for (const id of made) {
      if (id && ada) await api(`/api/share?op=unpublish&id=${id}`, { method: "POST", token: ada.access_token }).catch(() => {});
    }
    for (const [id, who] of others) {
      if (id && who) await api(`/api/share?op=unpublish&id=${id}`, { method: "POST", token: who.access_token }).catch(() => {});
    }
    const account = ada?.kept?.user_id;
    // Ada's by the site's own Delete account, which deletes her photo's file
    // by name first; the others' as every flow's.
    const hers = ada ? await api("/api/account?op=delete", { method: "POST", token: ada.access_token, body: { confirm: adaEmail } }) : null;
    const gone = [hers?.status === 200 || await deleteAccount(adaEmail), await deleteAccount(bobEmail), await deleteAccount(cyEmail)];
    check(`the throwaway accounts deleted (Ada's by Delete account: ${hers?.status})`, gone.every(Boolean));
    const page = await api(`/u/${ADA}?tests=1`);
    check(`her page after: ${page.status}`, page.status === 404);
    // Her row of profile_shows, gone with her account (on delete cascade).
    // A deployment answers /__held/ with a page, not JSON: only a relay holds rows.
    const held = remote ? await fetch(`${site}/__held/profile_shows`).then((a) => (a.ok ? a.json() : null)).catch(() => null) : null;
    if (held) {
      console.log("  --    the relay holds profile_shows in memory: the cascade is the dry run's (tools/profile_shows_try.sql)");
    } else if (account && process.env.SUPABASE_URL) {
      const base = String(process.env.SUPABASE_URL).replace(/\/+$/, "");
      const secret = process.env.SUPABASE_SECRET_KEY || "";
      const rows = await fetch(`${base}/rest/v1/profile_shows?account=eq.${account}&select=account`,
        { headers: { apikey: secret, authorization: `Bearer ${secret}` } });
      const left = rows.ok ? await rows.json().catch(() => null) : null;
      check(`her row of profile_shows after: ${rows.status === 404 ? "no table yet" : `${left?.length ?? `HTTP ${rows.status}`} rows`}`,
        rows.status === 404 || (Array.isArray(left) && left.length === 0));
    }
  }
}

try {
  console.log(`profile flow: ${remote || `${root} (its web/ and api/, the stand-in's people)`}`);
  if (remote) await deployed();
  else await local();
} catch (trouble) {
  check(`ran: ${String(trouble?.stack || trouble).split("\n").slice(0, 3).join(" | ")}`, false);
} finally {
  await browser.close();
}
for (const error of errors) check(`no script error: ${error}`, false);
console.log(`\nprofile flow: ${passed} passed, ${failed} failed`);
process.exit(failed ? 1 : 0);
