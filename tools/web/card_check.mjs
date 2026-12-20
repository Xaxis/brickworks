// Is a model's card the same markup from the server as from the browser?
// (web/card.js, docs/SOCIAL.md U2)
//
//   node tools/web/card_check.mjs [--root=DIR]
//
// There were three card renderers, and they differed: the server's had no
// Moves line and showed Tested only on a designer's page, and a model's
// remixes had a small card of their own. Now there is one, web/card.js,
// which the server's pages draw with (through api/_card.js) and the
// browser's. This proves the two agree where it matters, in a browser:
//
//   the collection page /c/<id> as --root's api/people.js makes it, its
//     cards read by the browser's own HTML parser, against the cards the
//     browser draws itself with /card.js from the same handler's JSON
//     (?op=collection&id=), card by card;
//   and a set of cards with everything a card can say (owned, won, moves,
//     motions, Tested, its designer's avatar and link, comments, a like
//     that is a button and pressed, no picture, a name with markup and
//     quotes in it, a designer's earned card), drawn by the module the
//     server imports and by the browser's /card.js, none saying how it was
//     made, which its own page says;
//   and a card's shape (site273, sitebold): a like that is a button is in
//     the row at its foot with its comments, Remix and builds, a like that
//     is a count is on its designer's line, no count says 0, and no card
//     ends in a row holding only a button; the marks nearly every card of a page
//     carries are named on <body data-quiet>, by the server's page as the
//     browser names them for the same cards.
//
// Fails on any card that differs, or when no card was compared. Needs no
// network: the site is served from --root's web/ and api/ as
// design_flow.mjs serves it (design_stand_in.mjs).
import { launch } from "./browser.mjs";
import * as stand from "./design_stand_in.mjs";
import { readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(String(args.root || path.resolve(here, "../..")));
const web = path.join(root, "web");
const api = path.join(root, "api");

let failed = 0;
let compared = 0;
const check = (ok, what) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
};

// Cards with everything a card can say, and words that must stay words.
const SAMPLES = [
  [{ id: "CardAbcde1", name: "Wizard's <b>Tower</b> & \"keep\"", parts: 9541, author: "Robin <i>C</i>",
    thumb: "/m/CardAbcde1.webp?v=k2x9", views: 3, likes: 12, remixes: 2, builds: 4, tested: true,
    moves: ["door", "drawbridge"], motions: ["Open the gate", "LED blink", "Raise it", "Lower it"],
    won: [{ title: "October: <things> that move", way: "hand" }], owned: { pieces: 9541, have: 4000 } }, {}],
  [{ id: "CardAbcde2", name: "No picture", parts: 1, author: "", views: 0, likes: 0 }, {}],
  [{ id: "CardAbcde3", name: "Sports car", parts: 187, author: "Sam", image: "/m/CardAbcde3.png",
    owned: { pieces: 187, have: 187 }, moves: ["steering"] }, {}],
  [{ id: "CardAbcde4", name: "Designer's own", parts: 640, author: "Dana", thumb: "/m/CardAbcde4.webp",
    views: 90, likes: 5, remixes: 1, builds: 7, comments: 3, tested: true }, { earned: true }],
  [{ id: "CardAbcde5", name: "Liked, from the gallery", parts: 412, author: "Robin Castell", thumb: "/m/CardAbcde5.webp",
    likes: 97, liked: true, builds: 37, comments: 3, tags: ["castle", "ai-designed"],
    by: { handle: "robin-castell", name: "Robin <Castell>" } }, { like: true }],
  [{ id: "CardAbcde6", name: "A handle that is not one", parts: 9, author: "Eve", by: { handle: "../admin", name: "Eve" },
    tags: ["brickify"] }, { like: true }],
  // Its designer's own picture (supabase/avatars.sql), and one from
  // anywhere else, which is never drawn: the tile is.
  [{ id: "CardAbcde7", name: "With a face", parts: 88, author: "Robin Castell", thumb: "/m/CardAbcde7.webp",
    by: { handle: "robin-castell", name: "Robin Castell", picture: "/api/people?op=avatar&id=FaceRobin1" } }, {}],
  [{ id: "CardAbcde8", name: "A face from elsewhere", parts: 88, author: "Mallory", thumb: "/m/CardAbcde8.webp",
    by: { handle: "mallory-m", name: "Mallory", picture: "https://tracker.example/pixel.png" } }, {}],
  // Who laid its parts, as its app said (supabase/made_with.sql), over its
  // tags: hand-built though tagged ai-designed; Claude's though untagged;
  // Brickify's.
  [{ id: "CardMade01", name: "Hand-built, tagged", parts: 40, thumb: "/m/CardMade01.webp", tags: ["ai-designed"],
    made_with: "hand" }, {}],
  [{ id: "CardMade02", name: "Claude's, untagged", parts: 40, thumb: "/m/CardMade02.webp", tags: ["tower"],
    made_with: "assistant" }, {}],
  [{ id: "CardMade03", name: "Brickify's", parts: 40, thumb: "/m/CardMade03.webp", made_with: "brickify" }, {}],
  // Somebody else's, from LDraw's library, shared by the house
  // (supabase/modelled_by.sql): who modelled it, never the sharer's link.
  [{ id: "CardOmr001", name: "6080 King's Castle", parts: 739, author: "Brickworks", thumb: "/m/CardOmr001.webp",
    licence: "cc-by-2.0", by: { handle: "brickworks", name: "Brickworks" },
    modelled_by: { name: "Stefan <Frenz>", page: "https://library.ldraw.org/omr/sets/1034" } }, { like: true }],
];

const cardsOf = (html) => [...html.matchAll(/<article class="model"[\s\S]*?<\/article>/g)].map((m) => m[0]);

console.log(`card check: ${root}`);
const browser = await launch({ signedOut: true });
try {
  const context = await browser.newContext({ viewport: { width: 1280, height: 900 } });
  await stand.serveSite(context, { web, api });
  const page = await context.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
  await page.goto(`${stand.ORIGIN}/404`, { waitUntil: "load" });
  // Markup as a browser reads it: parsed, then said again.
  const parsed = (html) => page.evaluate((text) => {
    const made = document.createElement("template");
    made.innerHTML = text;
    return [...made.content.children].map((el) => el.outerHTML);
  }, html);
  const drawn = (models, options) => page.evaluate(async ([list, opts]) => {
    const { modelCard } = await import("/card.js");
    return list.map((model) => modelCard(model, opts).outerHTML);
  }, [models, options]);

  // 1. A page the server made, against the browser's drawing of its data.
  const made = await stand.serverPage(api, `/c/${stand.LIST_ID}`);
  const listed = await stand.serverAsk(api, { name: "people", query: { op: "collection", id: stand.LIST_ID } });
  const models = JSON.parse(listed.html || "{}").models || [];
  const fromServer = await parsed(cardsOf(made.html).join(""));
  // Its first screen's pictures asked for at once, as the page does (FIRST_SCREEN).
  const fromBrowser = await page.evaluate(async (list) => {
    const { FIRST_SCREEN, modelCard } = await import("/card.js");
    return list.map((model, i) => modelCard(model, { eager: i < FIRST_SCREEN }).outerHTML);
  }, models);
  check(made.status === 200 && fromServer.length > 0, `/c/${stand.LIST_ID}: the server made ${fromServer.length} cards`);
  check(fromServer.length === fromBrowser.length,
    `the browser drew ${fromBrowser.length} cards from ?op=collection, the page has ${fromServer.length}`);
  fromServer.forEach((card, at) => {
    compared += 1;
    const id = /data-id="([^"]+)"/.exec(card)?.[1];
    check(card === fromBrowser[at], `card ${id}: the server's markup is the browser's`
      + (card === fromBrowser[at] ? "" : `\n        server:  ${card}\n        browser: ${fromBrowser[at]}`));
  });

  // 2. Everything a card can say, by the module the server imports and by
  //    the browser's /card.js.
  const { cardHtml } = await import(pathToFileURL(path.join(api, "_card.js")).href);
  for (const [model, options] of SAMPLES) {
    compared += 1;
    const [server] = await parsed(cardHtml(model, options));
    const [browserMade] = await drawn([model], options);
    check(server === browserMade, `sample ${model.id}${options.earned ? " (earned)" : options.like ? " (a like button)" : ""}: the same markup`
      + (server === browserMade ? "" : `\n        server:  ${server}\n        browser: ${browserMade}`));
  }
  // The pages' card skeletons are skeletonHtml's: each page holds its own
  // copy in its HTML, and site275's stood for the card before site277's.
  const { skeletonHtml } = await import(pathToFileURL(path.join(api, "_card.js")).href);
  for (const name of ["gallery", "profile", "feed"]) {
    const copies = readFileSync(path.join(web, `${name}.html`), "utf8").match(/<div class="skeleton-card[^\n]*?<\/span><\/div><\/div>/g) || [];
    const off = copies.filter((copy) => copy !== skeletonHtml());
    check(copies.length > 0 && !off.length, `${name}.html: ${copies.length} card skeletons, ${off.length} not skeletonHtml's`
      + (off.length ? `\n        page:    ${off[0]}\n        card.js: ${skeletonHtml()}` : ""));
  }
  // The home's stream holds posts, not cards, since it became the feed
  // (homefeed, 2026-11-23): its skeletons are a post's, in the page and in
  // each language's copy, the one web/landing.js puts back on a tab's change
  // (web/home-feed.js postSkeletonHtml), and no card's.
  const { postSkeletonHtml } = await import(pathToFileURL(path.join(web, "home-feed.js")).href);
  for (const name of ["index", "de/index", "fr/index", "es/index"]) {
    const html = readFileSync(path.join(web, `${name}.html`), "utf8");
    const stream = /<div class="stream" id="stream"[^>]*>([\s\S]*?)<\/div>\s*<p class="stream-said"/.exec(html)?.[1] || "";
    const copies = stream.match(/<div class="post skeleton[^\n]*?<\/span><\/div><\/div>/g) || [];
    const off = copies.filter((copy) => copy !== postSkeletonHtml());
    const cards = (html.match(/class="skeleton-card/g) || []).length;
    check(copies.length > 0 && !off.length && !cards, `${name}.html: ${copies.length} post skeletons in the stream, ${off.length} not postSkeletonHtml's, ${cards} card skeletons`
      + (off.length ? `\n        page:         ${off[0]}\n        home-feed.js: ${postSkeletonHtml()}` : ""));
  }
  // Words stay words: a name's markup is text on the card.
  const [risky] = await drawn([SAMPLES[0][0]], {});
  check(!/<b>Tower<\/b>|<i>C<\/i>/.test(risky) && /&lt;b&gt;Tower/.test(risky), "a name's markup is shown as words");
  // A designer's link only from a handle that is one; their name as words.
  const [linked, odd] = await drawn([SAMPLES[4][0], SAMPLES[5][0]], { like: true });
  check(/href="\/u\/robin-castell"/.test(linked) && /Robin &lt;Castell&gt;/.test(linked) && /aria-pressed="true"/.test(linked)
    && !/href="\/u\//.test(odd), "a designer's link from a handle alone, their name as words, a liked heart pressed");
  // How it was made is no card's mark (the owner, 2026-11-02): not as its
  // app said, not by its tags. Its own page says it, among its facts, and
  // only where its owner chose to (the owner, 2026-11-23,
  // supabase/made_with_shown.sql).
  const madeCards = await drawn([SAMPLES[8][0], SAMPLES[9][0], SAMPLES[10][0], SAMPLES[4][0], SAMPLES[5][0]], {});
  const saying = madeCards.filter((one) => /class="pill made"|data-made=|>Assistant<|>Brickify</.test(one));
  check(!saying.length, `no card says how it was made: hand-built, Claude's, Brickify's, tagged ai-designed or brickify (${saying.length} of ${madeCards.length} do)`);
  const pageOf = async (id) => (await stand.serverPage(api, `/m/${id}`)).html;
  const madeFacts = (html) => /<ul class="facts pills">[^]*?<\/ul>/.exec(html)?.[0] || "";
  const [quietPage, shownPage, robinPage] = [await pageOf("HouseMod01"), await pageOf("HouseMod02"), await pageOf(stand.MODEL_ID)];
  check(/<li class="pill made" title="Designed with the assistant, as its designer tagged it">With the assistant<\/li>/.test(madeFacts(shownPage))
    && !/class="pill made"/.test(madeFacts(robinPage)), "a model's own page says it: With the assistant among the facts of one tagged "
    + "ai-designed whose owner chose to show it, nothing for one built by hand");
  check(!/class="pill made"|ai-designed|With the assistant/.test(quietPage) && /ai-designed/.test(shownPage),
    "one tagged ai-designed whose owner did not choose to show it: no fact, no ai-designed tag, nothing anywhere on its page says it");
  // Their own picture only from this site's address for one.
  const [face, elsewhere] = await drawn([SAMPLES[6][0], SAMPLES[7][0]], {});
  check(/class="avatar small c\d pictured"[^>]*><img src="\/api\/people\?op=avatar&amp;id=FaceRobin1"/.test(face)
    && !/<img[^>]*tracker\.example/.test(elsewhere) && /class="avatar small c\d minifig"[^>]*style="background-image:url\(\/minifig\/128\//.test(elsewhere),
  "a designer's own picture drawn, and one from anywhere else never: the minifig made from their handle");
  // Where the like is a button (the gallery's): the row at the card's foot
  // (sitebold, 2026-11-23), Like with its count, its comments and Remix,
  // then its builds; nothing over the picture, no numbers on the designer's
  // line, and no count of none said (feedcards: no remixes yet, no 0).
  // Remix's copy is in data-app, its href the studio's bare one, nofollow,
  // so a crawler opens no studio from a card (crawlcut, web/theme.js).
  const [liked] = await drawn([SAMPLES[4][0]], { like: true });
  const social = /<div class="social">[^]*<\/div><\/div><\/article>$/.exec(liked)?.[0] || "";
  check(/<button type="button" class="icon-btn small"[^>]*data-like="CardAbcde5"[^>]*>[^]*<span class="n" aria-hidden="true">97<\/span><\/button>/.test(social)
    && /href="\/m\/CardAbcde5#comments"[^>]*>[^]*<span class="n" aria-hidden="true">3<\/span><\/a>/.test(social)
    && /href="\/app" rel="nofollow" data-app="\/app\?copy=CardAbcde5"[^>]*>(?:(?!<\/a>)[^])*<\/svg><\/a>/.test(social)
    && /<span class="tally" title="37 built">/.test(social)
    && !/<div class="frame">[^]*<button[^]*<\/div><div class="words">/.test(liked) && !/<small class="acts">/.test(liked) && !/>0</.test(liked),
  "a like that is a button: in the row at the card's foot with its comments, Remix and builds; nothing over the picture, no 0");
  const [counted] = await drawn([SAMPLES[0][0]], {});
  check(/<span class="by">[^]*<small class="acts"><span class="tally" title="12 likes">/.test(counted)
    && !/<div class="frame">[^]*<button/.test(counted), "a like that is a count: on the designer's line, nothing over the picture");
  const lonely = await page.evaluate(async (list) => {
    const { modelCard } = await import("/card.js");
    return list.flatMap(([model, options]) => {
      const card = modelCard(model, options);
      const acts = card.querySelector(".acts");
      return acts && [...acts.children].length && [...acts.children].every((one) => one.matches(".icon-btn")) ? [model.id] : [];
    });
  }, SAMPLES);
  check(lonely.length === 0, `no card's numbers are a button alone (${lonely.join(", ") || "none"})`);
  // The marks that tell no card apart.
  const quiet = await page.evaluate(async () => {
    const { quietMarks } = await import("/card.js");
    const tested = ["tested"];
    return {
      all: quietMarks(Array(10).fill(tested)), nine: quietMarks([...Array(9).fill(tested), []]),
      eight: quietMarks([...Array(8).fill(tested), [], []]), few: quietMarks(Array(3).fill(tested)),
    };
  });
  check(quiet.all === "tested" && quiet.nine === "tested" && quiet.eight === "" && quiet.few === "",
    `quiet marks: 10 of 10 "${quiet.all}", 9 of 10 "${quiet.nine}", 8 of 10 "${quiet.eight}", three cards "${quiet.few}"`);
  const serverQuiet = /<body[^>]*\sdata-quiet="([^"]*)"/.exec(made.html)?.[1] || "";
  const browserQuiet = await page.evaluate(async (list) => {
    const { marksOf, quietMarks } = await import("/card.js");
    return quietMarks(list.map(marksOf));
  }, models);
  check(serverQuiet === browserQuiet, `/c/${stand.LIST_ID}: the server's page leaves off "${serverQuiet}", the browser "${browserQuiet}" for its ${models.length} cards`);
  // In a browser, cards that come onto the page say it on <body> before it
  // is drawn: put in at once, and put in two frames after they were made
  // (the landing page's strip waits for its pictures to decode).
  const drawnQuiet = await page.evaluate(async () => {
    const { modelCard } = await import("/card.js");
    const make = (n, tag) => Array.from({ length: n }, (_, i) => modelCard({ id: `Quiet${tag}${i}`.padEnd(10, "0").slice(0, 10),
      name: "Q", parts: 1, tested: true, made_with: i ? "assistant" : "hand" }));
    const frame = () => new Promise((done) => requestAnimationFrame(done));
    const grid = document.body.appendChild(document.createElement("div"));
    grid.append(...make(5, "A"));
    await Promise.resolve();
    const now = document.body.dataset.quiet || "";
    grid.remove();
    // Said afresh: a removal says nothing, so the late cards must.
    delete document.body.dataset.quiet;
    const later = make(5, "B");
    await frame();
    await frame();
    const strip = document.body.appendChild(document.createElement("div"));
    strip.append(...later);
    await Promise.resolve();
    const late = document.body.dataset.quiet || "";
    strip.remove();
    return { now, late };
  });
  check(drawnQuiet.now === "tested" && drawnQuiet.late === "tested",
    `five cards put on the page, all Tested and four with the assistant: <body data-quiet="${drawnQuiet.now}">, `
    + `and "${drawnQuiet.late}" for five put on two frames after they were made`);
  check(!errors.length, `no script errors${errors.length ? `: ${errors.join("; ")}` : ""}`);
} finally {
  await browser.close();
}
console.log(`\ncard check: ${compared} cards compared, ${failed} failed`);
process.exit(failed || !compared ? 1 : 0);
