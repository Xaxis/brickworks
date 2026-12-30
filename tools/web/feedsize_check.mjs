// Is every card of the home's feed one size? (samecards, 2026-12-25; the
// owner, a second time: "I want all the cards to be the same size on the
// homepage under the 'What builders are making' section".)
//
//   node tools/web/feedsize_check.mjs [--out=DIR] [--web=web] [--api=api]
//        [--widths=390,768,1280,1440,1680] [--langs=en,de,fr,es]
//        [--themes=light,dark] [--who=out,in] [--worlds=full,sparse,kept,live1,live5]
//        [--from=https://brickworks.diy] [--url=<a preview>]
//
// The home page (this checkout's web/ and api/ over the design stand-in,
// tools/web/design_stand_in.mjs, nothing leaving the box) with a stream of
// every kind of post web/home-feed.js draws: builds (the week's pick with
// its note, Tested, how it was made, what you own signed in), Talk's
// threads (a picture, none, a reply, none), the month's challenge (entries
// and this week's quick build, or none), the studio to try, builders to
// follow (pictured, or names alone), photos of builds, houses moved into
// the village, and Building now over them. Three worlds:
//   full    every kind at its fullest: long titles and names, German words
//           with no break in them, four entries, four builders, two shows
//           building now
//   live1, live5  full with one and with five shows building now, which lead
//           the stream itself (web/live-now.js), its posts filling their row
//   sparse  every kind at its barest: one-word titles, no entries, builders
//           with no models, threads with no picture and no reply
//   kept    web/_home.json's answers, the first posts written into the page
//           as the deploy writes them (tools/web/home_shelf.mjs decide and
//           filled), the rest drawn by web/landing.js under them
//   live    (--from) the public site's answers, read once (GETs only, the
//           pictures the stand-in's), written in as kept is
// With --url the pages are that deployment's (BW_BYPASS for a preview), its
// first posts the ones its deploy wrote, and the feed's answers the worlds'
// (full and sparse), signed out: [feedsize] in tools/release/preview_checks.sh.
// In each language, theme and sign-in, at each width, on the first page as
// it comes (Show more still there) and again after Show more, every post's border
// box, its picture (media) area, its head, where its title starts and where
// its controls end are measured against the build cards'; a FAIL names the
// post whose box differs by more than a pixel, a picture area that differs
// or is missing, a title or a row of controls out of line with the row's,
// a control cut by its card, a row short of the columns anywhere but the
// stream's end (a hole beside the live builds, a short last row while Show
// more has more), the shows building now not leading the stream, and a
// card of Building now that is not a post's size.
//
// Ends "feedsize: N measured, F first pages, M cards, F FAIL". --out keeps a
// picture of the feed after Show more at every width, named
// world-lang-theme-who-width.png.

import { mkdirSync, readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { launch } from "./browser.mjs";
import * as stand from "./design_stand_in.mjs";
import { decide, filled, gated, weekOf } from "./home_shelf.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const web = path.resolve(String(args.web || path.join(ROOT, "web")));
const api = path.resolve(String(args.api || path.join(ROOT, "api")));
const list = (value, all) => (value ? String(value).split(",").filter(Boolean) : all);
const WIDTHS = list(args.widths, ["390", "768", "1280", "1440", "1680"]).map(Number);
const LANGS = list(args.langs, ["en", "de", "fr", "es"]);
const THEMES = list(args.themes, ["light", "dark"]);
const remote = args.url ? String(args.url).replace(/\/+$/, "") : "";
const bypass = process.env.VERCEL_BYPASS || process.env.BW_BYPASS || "";
const headers = remote && bypass ? { "x-vercel-protection-bypass": bypass } : {};
const base = remote || stand.ORIGIN;
const WHO = list(args.who, remote ? ["out"] : ["out", "in"]);
const WORLDS = list(args.worlds, remote ? ["full", "sparse", "live1", "live5"]
  : ["full", "sparse", "kept", "live1", "live5", ...(args.from ? ["live"] : [])]);
const out = args.out ? path.resolve(String(args.out)) : "";
if (out) mkdirSync(out, { recursive: true });
// A pixel either way: boxes laid out on fractions of a pixel round apart.
const NEAR = 1;

// ---------------------------------------------------------------------------
// The worlds' answers, as the API gives them.

const ROBIN = { handle: "robin-castell", name: "Robin Castell" };
const LONGNAME = { handle: "maximiliane-fh", name: "Maximiliane Fürstenberg-Hohenzollern von Württemberg" };
const PRIYA = { handle: "priya-builds", name: "Priya" };
const JO = { handle: "jo-makes", name: "Jo" };
const HOUSE = { handle: "brickworks", name: "Brickworks" };
const at = (day) => `2026-12-${String(day).padStart(2, "0")}T10:00:00Z`;
let serial = 0;
/// A model of a list's answer: [id] ten letters, its picture the stand-in's.
function model(name, by, extra = {}) {
  serial += 1;
  const id = extra.id || `Feed${String(serial).padStart(6, "0")}`;
  return { id, name, author: by.name, parts: 640 + serial * 37, listed_at: at(24 - (serial % 20)), kind: "town", steps: 40 + serial,
    own_steps: true, tested: false, likes: serial % 3 ? serial : 0, comments: serial % 4 ? 1 : 0, moves: [], motions: [], by,
    thumb: `/m/${id}.webp?v=abc${serial}`, image: `/m/${id}.png`, made_with_shown: false, ...extra };
}

function fullWorld(building = 2) {
  serial = 0;
  const builds = [
    model("Ein außergewöhnlich detailliertes Fachwerkhaus mit Dachgarten, Wendeltreppe und beleuchteten Fenstern", LONGNAME,
      { tested: true, motions: ["Die Zugbrücke senkt sich langsam über den Burggraben"], made_with: "assistant", made_with_shown: true,
        made: { way: "assistant", by: "assistant" } }),
    model("Donaudampfschifffahrtsgesellschaftskapitänskajüte", PRIYA, { moves: ["hinge", "turntable"] }),
    model("Kingfisher Lock", ROBIN, { comments: 12, likes: 230 }),
    model("A", JO, { steps: 1 }),
    model("Redcap Lighthouse on the rocks at the end of the long harbour wall, with its keeper's cottage", ROBIN, { tested: true }),
    model("Snowgable Ski Chalet", PRIYA, { parts: 12840 }),
    model("Herring Wharf", JO),
    model("Weathervane Barn", LONGNAME),
    model("Foxglove Creek Covered Bridge", ROBIN),
    model("Dustwater Trading Post", PRIYA),
    model("Bluegable Treehouse", JO),
    model("Clocktower Engine House", ROBIN),
    model("Maroon Side Tank Engine", HOUSE, { tested: true }),
    model("6080 King's Castle", HOUSE),
    model("928 Galaxy Explorer", HOUSE),
    model("10183 Hobby Train", HOUSE),
  ];
  const pick = model("A narrow-gauge tank engine and coach, with a water tower and a coal stage", ROBIN, { tested: true, id: "FeedPick01" });
  const entries = builds.slice(2, 6);
  const challenge = { id: 109, title: "Winter village under the northern lights, lit from within", state: "open", test: false,
    brief: "A cabin in the snow, a market stall, a skating pond, a train through the hills. Light it up: transparent parts make lamps, lanterns and lit windows.",
    starts_on: "2026-12-01", ends_on: "2026-12-31", groups: [{ way: "hand", label: "Built by hand", entries }] };
  const week = { id: 207, title: "Snowed in: a cabin you could sleep in tonight", brief: "One room, a stove, a window.", ends_on: "2026-12-28",
    start: "/app?copy=FeedTmpl01", shown: [{ id: "FeedTmpl01", picture: "/m/FeedTmpl01.webp", example: true }], people: 3 };
  const reply = (by, said) => ({ by, said, at: at(24) });
  const threads = [
    { id: 152, board: "help", title: "How should I build a roof that slopes two ways at once without the studs showing through?",
      said: "I have tried slopes and hinges and every way leaves a gap at the ridge. Pictures attached, the model is linked.",
      at: at(23), by: LONGNAME, replies: 4, reply: reply(ROBIN, "Use 45° double slopes at the ridge and hinge plates under them: the gap closes."),
      path: "/talk/t/152/how-should-i-build-a-roof", picture: "/m/Feed000003.webp?v=x1" },
    { id: 10, board: "news", title: "Neu auf der Website: Besitzen, Wünschen und deine Listen",
      said: "Jedes Set in der Bibliothek, jede Seite eines Sets und jedes Modell in der Galerie hat jetzt einen Knopf: Besitzen oder Speichern, mit Rückgängig.",
      at: at(22), by: HOUSE, replies: 1, reply: reply(PRIYA, "Endlich! Genau das habe ich mir gewünscht, danke."), path: "/talk/t/10/neu", picture: "" },
    { id: 9, board: "ideas", title: "Ideas", said: "", at: at(21), by: JO, replies: 0, reply: null, path: "/talk/t/9/ideas", picture: "" },
  ];
  const talking = [{ model: builds[2].id, by: PRIYA, said: "That lock gate is lovely: how did you hinge it?", comment: 41, at: at(24) },
    { model: builds[2].id, by: JO, said: "Brilliant colours.", comment: 42, at: at(24) }];
  const photos = [
    { id: "FeedPhoto1", model: builds[2].id, model_name: builds[2].name, by: LONGNAME, at: at(23), width: 1200, height: 900,
      words: "Built it over the holidays with my daughter: the lock gates really open, and the water is trans-blue tiles over a black base." },
    { id: "FeedPhoto2", model: builds[4].id, model_name: builds[4].name, by: JO, at: at(22), width: 900, height: 1200, words: "" },
  ];
  const designers = [ROBIN, PRIYA, LONGNAME, JO].map((one, i) => ({ ...one, score: 90 - i, models: [{ id: builds[i].id, name: builds[i].name }] }));
  const houses = [
    { plot: 7, model: "FeedHouse7", name: "Ein Haus mit einem sehr langen Namen am Ende der Dorfstraße", at: at(24), by: LONGNAME, founder: 3,
      thumb: "/m/FeedHouse7.webp?v=h7" },
    { plot: 6, model: "FeedHouse6", name: "My first house", at: at(23), by: null, founder: null, thumb: "" },
  ];
  // Each show's picture as op=live names it (api/together.js pictureOfShow):
  // a .webp, its page's .png, or none, whose post wears the mark.
  const live = [
    { watch: "FeedWatch001", model: builds[5].id, picture: `/m/${builds[5].id}.webp?v=s1`,
      title: "A Victorian railway station with a glass roof over four platforms", designer: LONGNAME, watchers: 0 },
    { watch: "FeedWatch002", model: builds[6].id, picture: null, title: "Mill", designer: JO, watchers: 12 },
    { watch: "FeedWatch003", model: builds[7].id, picture: `/m/${builds[7].id}.png`, title: "Ein Leuchtturm", designer: PRIYA, watchers: 1 },
    { watch: "FeedWatch004", model: builds[8].id, picture: `/m/${builds[8].id}.webp?v=s4`, title: "Covered bridge", designer: ROBIN, watchers: 3 },
    { watch: "FeedWatch005", model: builds[9].id, picture: null, title: "Trading post on the dusty road", designer: JO, watchers: 0 },
  ].slice(0, building);
  return { builds, more: model("Page two, a long title that wraps onto a second line and a third", PRIYA), pick, pickNote:
    "Every wagon couples and the water tower's arm swings out: the cleanest small engine shared this month, and its steps build it in an evening.",
  challenge, week, threads, talking, photos, designers, houses, live };
}

function sparseWorld() {
  serial = 0;
  const builds = ["Mill", "Hut", "Bus", "Cat", "Owl", "Ark", "Cog", "Kit", "Rig", "Van", "Yak", "Zip"].map((name, i) =>
    model(name, [ROBIN, PRIYA, JO][i % 3], { steps: 0, parts: 0, likes: 0, comments: 0 }));
  const challenge = { id: 110, title: "Tiny", state: "open", test: false, brief: "", starts_on: "2026-12-01", ends_on: "2026-12-31",
    groups: [{ way: "hand", label: "Built by hand", entries: [] }] };
  const threads = [{ id: 11, board: "help", title: "Help?", said: "", at: at(20), by: JO, replies: 0, reply: null, path: "/talk/t/11/help", picture: "" }];
  const photos = [{ id: "FeedPhoto3", model: builds[0].id, model_name: builds[0].name, by: JO, at: at(19), width: 4, height: 3, words: "" }];
  const designers = [{ ...PRIYA, score: 3, models: [] }];
  const houses = [{ plot: 3, model: "FeedHouse3", name: "", at: at(18), by: null, founder: null, thumb: "" }];
  return { builds, more: null, pick: null, pickNote: "", challenge, week: null, threads, talking: [], photos, designers, houses, live: [] };
}

/// Each answer the feed asks for, by its address, from a world.
function answersOf(world, { signedIn }) {
  const owned = (m, i) => (signedIn && i % 3 === 0 ? { ...m, owned: { have: Math.round(m.parts * 0.87), pieces: m.parts } } : m);
  const lists = (order) => ({ models: order.map(owned), more: Boolean(world.more) });
  const half = Math.ceil(world.builds.length / 2);
  return {
    top: lists([...world.builds.slice(half), ...world.builds.slice(0, half)]),
    newest: lists(world.builds),
    page2: { models: world.more ? [world.more].map(owned) : [], more: false },
    shelves: { pick: world.pick ? { chosen: true, note: world.pickNote, model: world.pick } : null, challenge: world.challenge,
      prompt_now: world.week },
    challenge: { ready: true, challenge: world.challenge, prompt_now: world.week },
    talk: { ready: true, threads: world.threads, talking: world.talking },
    latest: { models: [], photos: world.photos, designers: world.designers },
    village: { count: world.houses.length, houses: world.houses, next: 9, founders: 3, founder_next: 4 },
    live: { live: world.live },
  };
}

/// A kept or live world's answers (home_shelf.mjs ASKS' by name), from
/// web/_home.json or from [from] once, read-only.
async function keptAnswers(from) {
  if (!from) {
    const kept = JSON.parse(readFileSync(path.join(web, "_home.json"), "utf8")).answers || {};
    const byPath = (start) => Object.entries(kept).find(([where]) => where.startsWith(start))?.[1] || null;
    return { top: byPath("/api/share?op=list&page=1&sort=top"), newest: byPath("/api/share?op=list&page=1&sort=newest"),
      shelves: byPath("/api/share?op=shelves"), challenge: byPath("/api/people?op=challenge"), talk: byPath("/api/people?op=talk_latest"),
      latest: byPath("/api/people?op=latest"), village: null, live: { live: [] }, page2: { models: [], more: false } };
  }
  const ask = async (where) => {
    try {
      const reply = await fetch(`${from}${where}`, { headers: { accept: "application/json", "user-agent": "brickworks-check" },
        signal: AbortSignal.timeout(20000) });
      return reply.ok ? await reply.json() : null;
    } catch {
      return null;
    }
  };
  const names = { top: "/api/share?op=list&page=1&sort=top", newest: "/api/share?op=list&page=1&sort=newest", shelves: "/api/share?op=shelves",
    challenge: "/api/people?op=challenge", talk: "/api/people?op=talk_latest&n=6&reply=1&talking=24", latest: "/api/people?op=latest",
    village: "/api/share?op=village", live: "/api/together?op=live", page2: "/api/share?op=list&page=2&sort=newest" };
  const got = {};
  for (const [name, where] of Object.entries(names)) got[name] = await ask(where);
  return got;
}

const worlds = {};
for (const name of WORLDS) {
  if (name === "full") worlds.full = { answers: (o) => answersOf(fullWorld(), o), served: false, building: 2 };
  else if (/^live[1-9]$/.test(name)) {
    const building = Number(name.slice(4));
    worlds[name] = { answers: (o) => answersOf(fullWorld(building), o), served: false, building };
  }
  else if (name === "sparse") worlds.sparse = { answers: (o) => answersOf(sparseWorld(), o), served: false, building: 0 };
  else if (name === "kept" || name === "live") {
    // Each of the house's builds marked with its showcase tier, as this
    // checkout's API marks them (home_shelf.mjs gated): unmarked, the
    // browser chose another model to try than the deploy, and drew two.
    const got = gated(await keptAnswers(name === "live" ? String(args.from).replace(/\/+$/, "") : ""));
    worlds[name] = { answers: () => got, served: true, building: (got.live?.live || []).length };
  }
}

// ---------------------------------------------------------------------------
// The browser.

const browser = await launch({ quiet: true, signedOut: true });
const fails = [];
const notes = [];
let measured = 0;
let firsts = 0;
let cards = 0;
const fail = (label, what) => fails.push(`FAIL ${label}: ${what}`);

/// The feed's asks, answered from [got] (answersOf's); null for the rest.
function feedAnswer(url, got) {
  const op = url.searchParams.get("op");
  if (url.pathname === "/api/share" && op === "list") return Number(url.searchParams.get("page")) > 1 ? got.page2
    : url.searchParams.get("sort") === "top" ? got.top : got.newest;
  if (url.pathname === "/api/share" && op === "shelves") return got.shelves;
  if (url.pathname === "/api/share" && op === "village") return got.village;
  if (url.pathname === "/api/people" && op === "challenge") return got.challenge;
  if (url.pathname === "/api/people" && op === "talk_latest") return got.talk;
  if (url.pathname === "/api/people" && op === "latest") return got.latest;
  if (url.pathname === "/api/together" && op === "live") return got.live;
  return undefined;
}

/// The page's copy for [lang] as it is served: the deploy's first posts
/// written in where the world is served (home_shelf.mjs decide, filled).
function servedPage(lang, got) {
  const code = lang === "en" ? "" : lang;
  const page = readFileSync(path.join(web, code, "index.html"), "utf8");
  return filled(page, code, decide(got), new Map(), weekOf(got));
}

async function visit({ world, lang, theme, signedIn, touch, width }) {
  const context = await browser.newContext({ viewport: { width, height: touch ? 844 : 900 }, colorScheme: theme, serviceWorkers: "block",
    ...(touch ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
  await stand.serveSite(context, { web, api, remote, headers, state: {} });
  const got = world.answers({ signedIn });
  // Registered after the stand-in's, so asked first (Playwright runs the
  // newest route first).
  await context.route((url) => url.origin === new URL(base).origin, async (route) => {
    const url = new URL(route.request().url());
    const said = feedAnswer(url, got);
    if (said !== undefined) {
      return route.fulfill({ status: said ? 200 : 404, contentType: "application/json", body: JSON.stringify(said || { error: "none" }) });
    }
    const index = /^\/(?:(de|fr|es)\/?)?$/.exec(url.pathname);
    if (world.served && index && !remote) return route.fulfill({ status: 200, contentType: "text/html; charset=utf-8", body: servedPage(index[1] || "en", got) });
    return route.fallback();
  });
  if (signedIn) {
    const kept = stand.signedInStorage();
    await context.addInitScript(([session, access]) => {
      try {
        localStorage.setItem("brickworks.session", session);
        sessionStorage.setItem("brickworks.access", access);
      } catch { /* nothing kept */ }
    }, [JSON.stringify(kept.session), JSON.stringify(kept.access)]);
  }
  const page = await context.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
  await page.goto(`${base}/${lang === "en" ? "" : `${lang}/`}`, { waitUntil: "load", timeout: 60000 });
  // The stream drawn from the answers and the shows building now in it.
  await page.waitForFunction(() => document.documentElement.dataset.feedLive && document.getElementById("stream")?.getAttribute("aria-busy") === "false",
    null, { timeout: 30000 }).catch(() => errors.push("the stream never settled"));
  await page.evaluate(async () => {
    const live = document.querySelector("[data-live-now]");
    const until = Date.now() + 8000;
    while (live && !live.dataset.liveCount && Date.now() < until) await new Promise((done) => setTimeout(done, 100));
  });
  return { context, page, errors };
}

/// Its next page (Show more), so the rows go on past the first, then every
/// picture in or failed.
async function nextPage(page) {
  const more = page.locator("#feed-more");
  if (await more.isVisible().catch(() => false)) {
    const before = await page.locator("#stream > .post").count();
    await more.click().catch(() => null);
    await page.waitForFunction((n) => document.querySelectorAll("#stream > .post").length > n && !document.getElementById("feed-more")
      .hasAttribute("aria-busy"), before, { timeout: 15000 }).catch(() => null);
  }
  await page.evaluate(async () => {
    for (const img of document.querySelectorAll("#feed img")) {
      img.loading = "eager";
      if (!img.complete) await new Promise((done) => { img.addEventListener("load", done, { once: true }); img.addEventListener("error", done, { once: true }); setTimeout(done, 5000); });
    }
  });
}

/// [page] at [width], its layout settled.
async function sized(page, width, touch) {
  await page.setViewportSize({ width, height: touch ? 844 : 900 });
  await page.evaluate(() => new Promise((done) => requestAnimationFrame(() => requestAnimationFrame(done))));
  await page.waitForTimeout(150);
}

/// Every post of the feed at the page's width, and Building now's cards.
const measure = (page) => page.evaluate(() => {
  const shown = (el) => el && el.getClientRects().length > 0 && getComputedStyle(el).visibility !== "hidden";
  const box = (el) => {
    const r = el.getBoundingClientRect();
    return { x: r.left, y: r.top + scrollY, w: r.width, h: r.height, right: r.right, bottom: r.bottom + scrollY };
  };
  const stream = document.getElementById("stream");
  const columns = getComputedStyle(stream).gridTemplateColumns.split(" ").filter(Boolean).length;
  const posts = [...stream.children].filter((el) => el.matches(".post") && shown(el));
  const of = (post) => {
    const card = box(post);
    const media = [...post.querySelectorAll(":scope > .post-pic, :scope > .post-media")].find(shown);
    const head = [...post.querySelectorAll(":scope > .post-head")].find(shown);
    const title = [...post.querySelectorAll(".post-title")].find(shown);
    const foot = [...post.querySelectorAll(".post-acts, .post-verbs, .go-on, .post-foot")].filter(shown).pop();
    // A control a person needs that its card, or a box inside it that
    // clips, cuts: outside the card, outside a clipping box round it, or
    // its words cut short.
    const cut = [];
    for (const el of post.querySelectorAll("a, button, summary")) {
      if (!shown(el) || el.closest(".menu-list, [hidden], .post-talk:not(.open)") || el.closest("[aria-hidden='true']")) continue;
      // A line that ends in "…" by design (the title's two lines, the line
      // under it, the head's) keeps its link pressable where it shows.
      if (el.closest(".post-title, .post-meta, .post-made, .post-line, .post-name")) continue;
      const r = el.getBoundingClientRect();
      if (r.width < 1 || r.height < 1) continue;
      let clipped = false;
      for (let up = el.parentElement; up && up !== post.parentElement; up = up.parentElement) {
        const style = getComputedStyle(up);
        if (style.overflow === "visible" && style.overflowX === "visible" && style.overflowY === "visible") continue;
        const u = up.getBoundingClientRect();
        if (r.bottom > u.bottom + 1 || r.top < u.top - 1 || r.right > u.right + 1 || r.left < u.left - 1) clipped = true;
      }
      const words = el.matches(".cta, .follow, .tally") && el.scrollWidth > el.clientWidth + 1;
      if (clipped || words) cut.push(`${el.tagName.toLowerCase()}${el.className ? `.${String(el.className).split(" ").filter(Boolean).join(".")}` : ""} "${(el.textContent || el.getAttribute("aria-label") || "").trim().slice(0, 30)}"${words ? " (words cut)" : ""}`);
    }
    return {
      kind: post.dataset.kind || (post.classList.contains("skeleton") ? "skeleton" : "?"),
      card, media: media ? box(media) : null, head: head ? box(head).h : null,
      titleTop: title ? box(title).y - card.y : null, footEnd: foot ? card.bottom - box(foot).bottom : null, cut,
    };
  };
  const live = document.querySelector("[data-live-now]");
  // Building now's own cards: none on the home, whose shows are posts of
  // the stream (a profile keeps a row of small cards).
  const liveCards = shown(live) ? [...live.querySelectorAll(".live-card")].filter(shown).map((el) => box(el)) : [];
  return { columns, posts: posts.map(of), live: liveCards, more: shown(document.getElementById("feed-more")) };
});

const median = (values) => {
  const sorted = values.filter((v) => typeof v === "number").sort((a, b) => a - b);
  return sorted.length ? sorted[Math.floor(sorted.length / 2)] : null;
};
const px = (v) => (v === null || v === undefined ? "none" : `${Math.round(v * 10) / 10}`);

function judge(label, seen, building = 0) {
  const builds = seen.posts.filter((one) => one.kind === "build");
  if (!builds.length) return fail(label, "no build card to measure the rest by");
  const ref = { w: median(builds.map((b) => b.card.w)), h: median(builds.map((b) => b.card.h)), media: median(builds.map((b) => b.media?.h)),
    head: median(builds.map((b) => b.head)), titleTop: median(builds.map((b) => b.titleTop)), footEnd: median(builds.map((b) => b.footEnd)) };
  const off = (a, b) => a === null || b === null || Math.abs(a - b) > NEAR;
  for (const [i, one] of seen.posts.entries()) {
    cards += 1;
    const name = `#${i + 1} ${one.kind}`;
    if (off(one.card.w, ref.w) || off(one.card.h, ref.h)) fail(label, `${name} is ${px(one.card.w)} x ${px(one.card.h)}, a build ${px(ref.w)} x ${px(ref.h)}`);
    if (off(one.media?.h ?? null, ref.media)) fail(label, `${name}'s picture area is ${px(one.media?.h)} high, a build's ${px(ref.media)}`);
    if (off(one.head, ref.head)) fail(label, `${name}'s head is ${px(one.head)} high, a build's ${px(ref.head)}`);
    if (off(one.titleTop, ref.titleTop)) fail(label, `${name}'s title starts ${px(one.titleTop)} down, a build's ${px(ref.titleTop)}`);
    if (off(one.footEnd, ref.footEnd)) fail(label, `${name}'s controls end ${px(one.footEnd)} over its foot, a build's ${px(ref.footEnd)}`);
    for (const what of one.cut) fail(label, `${name} cuts ${what}`);
  }
  // The shows building now lead the stream, every one of them.
  const leading = seen.posts.findIndex((one) => one.kind !== "live");
  const led = leading < 0 ? seen.posts.length : leading;
  const lives = seen.posts.filter((one) => one.kind === "live").length;
  if (lives !== building || led !== building) fail(label, `${building} shows building now: ${lives} in the stream, the first ${led} posts`);
  // Rows: each as many posts as there are columns, but the stream's last
  // when it has ended.
  const rows = new Map();
  for (const one of seen.posts) {
    const key = Math.round(one.card.y);
    rows.set(key, [...(rows.get(key) || []), one]);
  }
  const ordered = [...rows.values()];
  for (const [i, row] of ordered.entries()) {
    const last = i === ordered.length - 1;
    if (row.length !== seen.columns && (!last || seen.more)) fail(label, `row ${i + 1} holds ${row.length} posts in ${seen.columns} columns${last ? " with more to show" : ""}`);
  }
  for (const [i, card] of seen.live.entries()) {
    if (off(card.w, ref.w) || off(card.h, ref.h)) fail(label, `Building now's card ${i + 1} is ${px(card.w)} x ${px(card.h)}, a build ${px(ref.w)} x ${px(ref.h)}`);
  }
  return ref;
}

for (const [worldName, world] of Object.entries(worlds)) {
  for (const lang of LANGS) {
    for (const theme of THEMES) {
      for (const who of WHO) {
        // A touch screen's widths (a phone, a tablet), then a mouse's.
        for (const touch of [true, false]) {
          const widths = WIDTHS.filter((w) => (touch ? w < 1000 : w >= 1000));
          if (!widths.length) continue;
          const { context, page, errors } = await visit({ world, lang, theme, signedIn: who === "in", touch, width: widths[0] });
          // The first page as it comes, Show more still there in most worlds:
          // every row whole beside the shows building now (no picture).
          for (const width of widths) {
            await sized(page, width, touch);
            const seen = await measure(page);
            firsts += 1;
            judge(`${worldName} ${lang} ${theme} ${who} ${width} first page`, seen, world.building);
          }
          await nextPage(page);
          for (const width of widths) {
            const label = `${worldName} ${lang} ${theme} ${who} ${width}`;
            await sized(page, width, touch);
            const seen = await measure(page);
            measured += 1;
            const ref = judge(label, seen, world.building);
            const kinds = [...new Set(seen.posts.map((one) => one.kind))].join(",");
            notes.push(`${label}: ${seen.posts.length} posts (${kinds}) in ${seen.columns} columns, a build ${px(ref?.w)} x ${px(ref?.h)}`
              + `${world.building ? `, ${world.building} building now leading it` : ""}`);
            // The whole page's picture cut to the feed, so the site's sticky
            // header stays at the page's top, not over the posts.
            if (out) {
              const clip = await page.evaluate(() => {
                // At the page's top, where the sticky header is drawn.
                scrollTo(0, 0);
                const r = document.getElementById("feed").getBoundingClientRect();
                return { x: Math.max(0, r.left), y: r.top + scrollY, width: Math.min(r.width, innerWidth), height: r.height };
              });
              await page.screenshot({ path: path.join(out, `${worldName}-${lang}-${theme}-${who}-${width}.png`), fullPage: true, clip, timeout: 60000 })
                .catch((e) => notes.push(`${label}: no picture (${String(e).slice(0, 80)})`));
            }
          }
          for (const e of errors) fail(`${worldName} ${lang} ${theme} ${who}`, `the page said ${e}`);
          await context.close();
        }
      }
    }
  }
}
await browser.close();

for (const line of notes) console.log(`  ${line}`);
for (const line of fails) console.log(line);
console.log(`feedsize: ${measured} measured, ${firsts} first pages, ${cards} cards, ${fails.length} FAIL`);
process.exit(fails.length ? 1 : 0);
