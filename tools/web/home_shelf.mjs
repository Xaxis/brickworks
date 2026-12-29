// The home page's first posts, written into the page as it is served
// (homefeed, 2026-11-23; landing's shelf before it): the feed's first
// FIRST posts, real models with their pictures, Talk's threads with their
// latest reply and the month's challenge with its entries, drawn as
// web/home-feed.js draws them in the browser.
//
//   node tools/web/home_shelf.mjs OUT [--from=https://brickworks.diy] [--save] [--offline]
//
// OUT is the site put together (tools/site.py OUT): its index.html and each
// language's (OUT/de/index.html, ...). tools/deploy.sh runs it after
// tools/site.py. Each of the feed's answers (ASKS, as web/landing.js asks
// them for somebody signed out) is asked of --from; what cannot be read
// there is read from web/_home.json, the answers kept the last time --save
// was given, so a deploy never ships a first screen that waits on the
// server. --offline reads web/_home.json alone (tests, a checkout's look).
//
// Each post is the site's own (web/home-feed.js postHtml), in the page's
// language from its copy's words (web/<code>/words.json); each picture of a
// model in them is copied into OUT/img/home/, so the first screen's pictures
// come from the CDN beside the page and never wait on a function or the
// bucket. web/landing.js asks each answer again once the page is in, tells
// each post its counts as they are now and puts in the rest under them.
//
// It changes nothing it cannot fill: a page without the feed's markers is
// refused and said; nothing to show leaves the skeletons, and says so.
//
// And the gallery's front (seo2): its first card, the week's pick across
// the grid, whose picture is the first screen's largest, was drawn only
// once the list and the shelves had been asked (3.3 s on a phone's slow
// 4G). From the same answers (the shelves' pick, the list's own word on it
// and its kinds' names), each OUT/<lang>/gallery.html is served with the
// pick drawn as web/models.js drawShelves draws it (web/card.js
// pickParts), marked data-served, its picture copied beside the page with
// the home's. web/models.js keeps it where it is until the shelves answer,
// then draws it again with the served picture in it. /library and the
// gallery's other copies open on another tab, so they are left as they are,
// but for the tabs' row: in every copy, Builds and Lists are on it as served
// where their shelves hold somebody's work (ROOMS, pagefinish).
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { cardHtml, challengeLineHtml, escapeHtml, pickParts, pictureOf, say } from "../../web/card.js";
import { EAGER, FIRST, compose, newestByPerson, personLineHtml, postHtml, villageSaid, weekRowHtml } from "../../web/home-feed.js";
import { gateOfModel } from "../../api/_showcase.js";

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "../..");
const SNAPSHOT = join(ROOT, "web/_home.json");
const LANGS = ["", "de", "fr", "es"];
/// What the feed is made of, as web/landing.js feeds() asks it signed out.
export const ASKS = {
  top: "/api/share?op=list&page=1&sort=top",
  newest: "/api/share?op=list&page=1&sort=newest",
  shelves: "/api/share?op=shelves",
  challenge: "/api/people?op=challenge",
  talk: "/api/people?op=talk_latest&n=6&reply=1&talking=24",
  latest: "/api/people?op=latest",
};
export { EAGER, FIRST };

const args = Object.fromEntries(process.argv.slice(2).filter((a) => a.startsWith("--")).map((a) => {
  const [k, ...rest] = a.slice(2).split("=");
  return [k, rest.join("=") || true];
}));
const out = process.argv.slice(2).find((a) => !a.startsWith("--"));
const from = String(args.from || "https://brickworks.diy").replace(/\/+$/, "");
// A preview asked by hand (BW_BYPASS, as the flows take it): past its protection.
const HEADERS = { "user-agent": "brickworks-deploy",
  ...(process.env.BW_BYPASS && /\.vercel\.app$/.test(new URL(from).host) ? { "x-vercel-protection-bypass": process.env.BW_BYPASS } : {}) };

/// What [path] answers as JSON, or null.
async function ask(path) {
  try {
    const reply = await fetch(from + path, { headers: { ...HEADERS, accept: "application/json" },
      signal: AbortSignal.timeout(20000) });
    return reply.ok ? await reply.json() : null;
  } catch {
    return null;
  }
}

/// [given] with each of the house's builds marked with the tier this
/// checkout's showcase gate gives it (api/_showcase.js gateOfModel), as this
/// checkout's server marks its cards: a deploy asks the deployment before it,
/// or reads web/_home.json, neither of which marks them, and what it decides
/// is baked into the page until the next deploy (gatefix, 2026-11-30).
/// The tier the deployment before gave a card is its gate's, not this one's:
/// rel-m540's preview baked live's "listed" on the signal box (CoZ3JWJPvR)
/// that its own GATE.txt line makes featured, so its served lead was not the
/// lead its own server gave. This checkout's gate decides every card.
export function gated(given) {
  const mark = (m) => {
    if (!m || typeof m !== "object") return m;
    const gate = gateOfModel(m);
    if (gate) return gate === m.gate ? m : { ...m, gate };
    if (!("gate" in m)) return m;
    const { gate: _theirs, ...ungated } = m;
    return ungated;
  };
  const list = (answer) => (Array.isArray(answer?.models) ? { ...answer, models: answer.models.map(mark) } : answer);
  const pick = given.shelves?.pick;
  return { ...given, top: list(given.top), newest: list(given.newest),
    shelves: pick?.model ? { ...given.shelves, pick: { ...pick, model: mark(pick.model) } } : given.shelves };
}

/// The feed's first posts from [given] (each of ASKS's answers, by name):
/// what web/landing.js would draw first for somebody signed out.
export function decide(given) {
  return compose(gated(given), { tab: "foryou" }).slice(0, FIRST);
}

/// Every picture of a model in [items]: the builds', the studio's to try
/// and the challenge's entries'.
export function picturesOf(items) {
  const models = items.flatMap((item) => (item.kind === "build" || item.kind === "try" ? [item.model]
    : item.kind === "challenge" ? (item.entries || []).slice(0, 4) : []));
  return [...new Set(models.map((m) => pictureOf(m)).filter((src) => src.startsWith("/")))];
}

/// Where a picture of the site is copied to under img/home/, by its address.
const copyName = (src) => `${src.replace(/^\/+/, "").replace(/\?v=/, "-").replace(/[^A-Za-z0-9.-]+/g, "-")}`.replace(/\.webp-/, "-") + (/\.webp$/.test(src) ? "" : ".webp");

/// Each of [wanted] copied into [dir], each its address on the site once
/// copied: a Map of the site's address to the copy's.
async function copyPictures(wanted, dir) {
  const copied = new Map();
  mkdirSync(dir, { recursive: true });
  let next = 0;
  const one = async () => {
    while (next < wanted.length) {
      const src = wanted[next++];
      try {
        const reply = await fetch(from + src, { headers: { ...HEADERS, accept: "image/webp" }, signal: AbortSignal.timeout(20000) });
        const type = reply.headers.get("content-type") || "";
        if (!reply.ok || !type.startsWith("image/webp")) continue;
        const body = Buffer.from(await reply.arrayBuffer());
        if (body.length < 64) continue;
        const name = copyName(src);
        writeFileSync(join(dir, name), body);
        copied.set(src, `/img/home/${name}`);
      } catch {
        // Left at its own address: the post still shows it, from the server.
      }
    }
  };
  await Promise.all(Array.from({ length: 6 }, one));
  return copied;
}

/// The words a copy's scripts say in [code] (tools/site_lang.py's
/// web/<code>/words.json, the table its /<code>/words.js gives the page),
/// or none in English.
function wordsOf(code) {
  const at = join(ROOT, "web", code, "words.json");
  return existsSync(at) ? JSON.parse(readFileSync(at, "utf8")) : null;
}

/// [draw] in [code]'s language, as the server draws a page in one
/// (api/_directory.js inLanguage).
function inLanguage(code, words, draw) {
  if (!code || !words) return draw();
  globalThis.brickworksLang = { code, locale: code, say: (english) => words[english] ?? english };
  try {
    return draw();
  } finally {
    delete globalThis.brickworksLang;
  }
}

const MARKERS = /<!--feed-->[\s\S]*?<!--\/feed-->/;
const WEEK = /<!--week-->[\s\S]*?<!--\/week-->/;
const PERSON = /<!--person-->[\s\S]*?<!--\/person-->/;
// Marked "numbered" once written with the numbers: web/landing.js villageRow says them again as they are now only
// on such a row, so a page written from an answer without them never grows under a visitor's eyes.
const VILLAGE_SAID = /<span data-village-said(?:="numbered")?>[^<]*<\/span>/;
/// The village's answer, for the first screen's row (web/landing.js asks it
/// too): asked of --from alone, never kept in web/_home.json, so a row with
/// no answer keeps the page's own words, which name no number.
export const VILLAGE = "/api/share?op=village";

/// This week's quick build as the shelves (else the challenge's answer)
/// name it, for the home's front (web/home-feed.js weekRowHtml), or null.
export const weekOf = (given) => given.shelves?.prompt_now || given.challenge?.prompt_now || null;

/// [page] with [items] written in as posts, and [week] (weekOf) as the
/// front's quick build where the page has its markers, in [code]'s
/// language; [copied] the pictures' copies. And on the first screen
/// (uxaudit16 #6, #7): [person] (home-feed.js newestByPerson's model) as
/// its line, and the village row's words from [village] (the village's
/// answer, home-feed.js villageSaid), where the page has their places.
export function filled(page, code, items, copied, week = null, { person = null, village = null } = {}) {
  if (!MARKERS.test(page)) throw new Error("the feed has no <!--feed--> markers");
  const words = code ? wordsOf(code) : null;
  const copies = (html) => {
    let made = html;
    for (const [src, copy] of copied) made = made.replaceAll(`src="${escapeHtml(src)}"`, `src="${copy}" data-from="${escapeHtml(src)}"`);
    return made;
  };
  const row = copies(inLanguage(code, words, () => weekRowHtml(week)));
  const line = copies(inLanguage(code, words, () => personLineHtml(person)));
  const villageWords = inLanguage(code, words, () => villageSaid(village));
  let withWeek = row && WEEK.test(page) ? page.replace(WEEK, () => `<!--week-->${row}<!--/week-->`) : page;
  if (line) withWeek = withWeek.replace(PERSON, () => `<!--person-->${line}<!--/person-->`);
  if (villageWords) withWeek = withWeek.replace(VILLAGE_SAID, () => `<span data-village-said="numbered">${escapeHtml(villageWords)}</span>`);
  if (!items.length) return withWeek;
  const posts = copies(inLanguage(code, words, () => items.map((item, i) => postHtml(item, { eager: i < EAGER })).join("\n")));
  return withWeek.replace(MARKERS, () => `<!--feed-->${posts}<!--/feed-->`)
    .replace('<div class="stream" id="stream" data-stream="skeleton"', '<div class="stream" id="stream" data-stream="served"');
}

// The gallery's front as web/gallery.html opens it: the month's challenge
// in a line and the pick's place, hidden and empty until web/models.js
// draws them, and the grid they lead.
const CHALLENGE_LINE = '<p class="note" id="challenge-line" data-list="models" hidden></p>';
const PICK_SECTION = '<section class="pick" id="pick" aria-labelledby="pick-h" data-list="models" hidden>';
const PICK_HOLDER = '<div id="pick-card"></div>';
const FEED = '<div class="models feed" id="feed">';

/// What the gallery's front opens with, from [given] (ASKS' answers):
/// {pick, model (the pick's model with the list's own word on it, as
/// web/models.js draws it), kinds (the list's, to name its kind),
/// challenge}; pick null when the shelves name none, and null for neither.
export function galleryPick(given) {
  const marked = gated(given);
  const named = marked.shelves?.pick;
  const pick = named?.model && /^[A-Za-z0-9]{10}$/.test(String(named.model.id)) ? named : null;
  const challenge = marked.shelves?.challenge?.title ? marked.shelves.challenge : null;
  if (!pick && !challenge) return null;
  const listed = pick ? (marked.top?.models || []).find((one) => String(one?.id) === String(pick.model.id)) : null;
  return { pick, model: pick ? { ...pick.model, ...(listed || {}) } : null, challenge,
    kinds: Array.isArray(marked.top?.kinds) ? marked.top.kinds : [] };
}

/// The gallery's Builds and Lists tabs (pagefinish): each is hidden in the
/// page until its shelf holds somebody's work (web/gallery.js showShelves),
/// which every first visit asked of both, and the one that held something
/// came onto the row after the first frame, moving the tabs after it 61 px
/// (CLS 0.0026 at 390). The deploy asks each once and serves the page with
/// those that hold something on the row; gallery.js asks only for one still
/// hidden. Each by its tab, the list's first page as gallery.js asks it, and
/// the answer's key that holds the shelf.
export const ROOMS = { builds: ["/api/people?op=builds&page=1", "photos"],
  collections: ["/api/people?op=collections&page=1", "collections"] };
/// Every copy of the gallery (tools/browse_pages.py) has the tabs' row.
const GALLERY_COPIES = ["gallery.html", "builds.html", "gallery-lists.html", "library.html", "minifigures.html"];

/// [page] with the tab of each of [shown] (ROOMS' names) on the row, as
/// served: the page as it was where it has no such hidden tab.
export function roomsShown(page, shown) {
  let made = page;
  for (const tab of shown) {
    made = made.replace(new RegExp(`(<a href="[^"]*" data-tab="${tab}" data-press="[a-z_]+") hidden>`), "$1>");
  }
  return made;
}

/// [page] (a copy of web/gallery.html) with [front] (galleryPick) drawn in
/// [code]'s language: the month's challenge in its line over the cards
/// (card.js challengeLineHtml) and the pick as their first card, marked
/// data-served; [copied] the pictures' copies. The page as it was with
/// neither, or without their places.
export function galleryFilled(page, code, front, copied = new Map()) {
  if (!front || ![CHALLENGE_LINE, PICK_SECTION, PICK_HOLDER, FEED].every((place) => page.includes(place))) return page;
  const words = code ? wordsOf(code) : null;
  let made = page;
  if (front.challenge) {
    const line = inLanguage(code, words, () => challengeLineHtml(front.challenge));
    made = made.replace(CHALLENGE_LINE, () => CHALLENGE_LINE.replace(" hidden></p>", `>${line}</p>`));
  }
  if (!front.pick) return made;
  let drawn = inLanguage(code, words, () => {
    const kindSaid = (id) => {
      const one = front.kinds.find((kind) => String(kind?.id) === id);
      return one ? say(String(one.label)) : "";
    };
    return cardHtml(front.model, { like: true, eager: true, keep: true, picked: pickParts(front.pick, front.model, kindSaid) });
  });
  drawn = drawn.replace('<article class="model pick-card"', '<article class="model pick-card" data-served');
  for (const [src, copy] of copied) drawn = drawn.replaceAll(`src="${escapeHtml(src)}"`, `src="${copy}" data-from="${escapeHtml(src)}"`);
  return made.replace(PICK_SECTION, () => PICK_SECTION.replace(" hidden>", ">"))
    .replace(PICK_HOLDER, () => `<div id="pick-card">${drawn}</div>`)
    .replace(FEED, () => '<div class="models feed" id="feed" data-front="pick">');
}

/// Only what a first screen and its posts show, of each answer, to keep.
function kept(name, answer) {
  // Top's kinds too: the gallery's pick says its kind by their names.
  if (name === "top") return { models: (answer.models || []).slice(0, FIRST + 4), kinds: answer.kinds || [] };
  if (name === "newest") return { models: (answer.models || []).slice(0, FIRST + 4) };
  if (name === "shelves") return { pick: answer.pick || null, challenge: answer.challenge || null, prompt_now: answer.prompt_now || null };
  if (name === "challenge") {
    const c = answer.challenge;
    return { ready: answer.ready, challenge: c ? { ...c, groups: (c.groups || []).map((g) => ({ ...g, entries: (g.entries || []).slice(0, 4) })) } : null,
      prompt_now: answer.prompt_now || null };
  }
  if (name === "talk") return { ready: answer.ready, threads: (answer.threads || []).slice(0, 4), talking: (answer.talking || []).slice(0, 12) };
  if (name === "latest") return { models: [], photos: (answer.photos || []).slice(0, 2), designers: (answer.designers || []).slice(0, 4) };
  return answer;
}

async function main() {
  if (!out || !existsSync(join(out, "index.html"))) {
    console.error("home_shelf: give the site's folder (tools/site.py OUT), with its index.html");
    process.exit(2);
  }
  const snapshot = existsSync(SNAPSHOT) ? JSON.parse(readFileSync(SNAPSHOT, "utf8")) : { answers: {} };
  const given = {};
  const said = [];
  for (const [name, path] of Object.entries(ASKS)) {
    const live = args.offline ? null : await ask(path);
    given[name] = live || snapshot.answers?.[path] || null;
    said.push(`${name}: ${live ? "live" : given[name] ? `kept (${snapshot.at || "?"})` : "none"}`);
  }
  const items = decide(given);
  // The gallery's rooms, each shown where its shelf holds one (ROOMS).
  const rooms = {};
  for (const [tab, [path, key]] of Object.entries(ROOMS)) {
    const live = args.offline ? null : await ask(path);
    const answer = live || snapshot.answers?.[path] || null;
    rooms[tab] = { answer: Array.isArray(answer?.[key]) ? { [key]: answer[key].slice(0, 1) } : null, live: Boolean(live) };
  }
  const roomsOn = Object.entries(rooms).filter(([tab, room]) => room.answer?.[ROOMS[tab][1]].length).map(([tab]) => tab);
  if (args.save && !args.offline) {
    const keep = Object.fromEntries(Object.entries(ASKS).filter(([name]) => given[name]).map(([name, path]) => [path, kept(name, given[name])]));
    for (const [tab, room] of Object.entries(rooms)) if (room.answer) keep[ROOMS[tab][0]] = room.answer;
    writeFileSync(SNAPSHOT, `${JSON.stringify({ at: new Date().toISOString().slice(0, 10), answers: keep }, null, 1)}\n`);
  }
  const front = galleryPick(given);
  const week = weekOf(given);
  const weekShots = (Array.isArray(week?.shown) ? week.shown : []).map((one) => String(one?.picture || "")).slice(0, 1);
  const person = newestByPerson(gated(given).newest);
  const village = args.offline ? null : await ask(VILLAGE);
  const wanted = [...new Set([...picturesOf(items), ...(front?.pick ? [pictureOf(front.model)] : []), ...weekShots,
    ...(person ? [pictureOf(person)] : [])])].filter((src) => src.startsWith("/"));
  const copied = args.offline ? new Map() : await copyPictures(wanted, join(out, "img/home"));
  let pages = 0;
  for (const code of LANGS) {
    const where = join(out, code, "index.html");
    if (!existsSync(where)) continue;
    writeFileSync(where, filled(readFileSync(where, "utf8"), code, items, copied, week, { person, village }));
    pages += 1;
  }
  let galleries = 0;
  let roomed = 0;
  for (const code of LANGS) {
    for (const name of GALLERY_COPIES) {
      const where = join(out, code, name);
      if (!existsSync(where)) continue;
      const page = readFileSync(where, "utf8");
      const fronted = name === "gallery.html" ? galleryFilled(page, code, front, copied) : page;
      if (fronted !== page) galleries += 1;
      const made = roomsShown(fronted, roomsOn);
      if (made !== fronted) roomed += 1;
      if (made !== page) writeFileSync(where, made);
    }
  }
  const kinds = items.map((item) => item.kind).join(", ");
  console.log(`home_shelf: ${items.length ? `${items.length} posts (${kinds})` : "NOTHING to show: the skeletons stay, and web/landing.js asks"}; `
    + `${front?.pick ? `the gallery's pick ${front.pick.model.id}` : "NO pick for the gallery"}${front?.challenge ? " and its challenge line" : ""}`
    + ` on ${galleries} pages; `
    + `${roomsOn.length ? `the gallery's ${roomsOn.join(" and ")} on its row` : "NO room of the gallery's shown"} on ${roomed} pages `
    + `(${Object.entries(rooms).map(([tab, room]) => `${tab}: ${room.live ? "live" : room.answer ? "kept" : "none"}`).join(", ")}); `
    + `${person ? `the first screen's builder ${person.by?.handle} (${person.id})` : "NO builder for the first screen"}; `
    + `the village row ${villageSaid(village) ? "numbered" : "in the page's own words"}; `
    + `${copied.size} pictures copied; ${pages} pages; ${said.join(", ")}`);
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) await main();
