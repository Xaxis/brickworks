// How the site and the studio are used, counted (insights, 2026-11-18;
// docs/ANALYTICS.md, the page /counting; /admin › Analytics reads it).
//
// Loaded after the first screen: by web/theme.js on every site page once
// the page has loaded and gone idle, and by the studio's shell
// (src/boot/shell.html) once the studio is up. It does nothing at all, not
// even look, unless this browser may be counted (web/counting.js): not
// with Do Not Track or GPC, not after a no, not in a driven browser that
// did not ask, and not before a yes where one is asked first.
//
// A visit is this tab's time here, ended by 30 minutes away: a random id
// in the tab's session storage, which the site and the studio share. What
// goes, every 15 seconds while something happened and when the tab is
// hidden or left (one request each, counts added up):
//
//   the site    a page's template (/m/:id, never the id), what the visit
//               came from (the referrer's host, utm_*), an act that wrote
//               (an API's name and op: people.like, share.comment), a
//               sign-in; a press of a control the page names (data-press)
//               or of a link off the site, by where it goes (lego.com,
//               Rebrickable, BrickLink, elsewhere), never its address; one
//               visit in four, the page's own timings (LCP, FCP, TTFB, CLS,
//               INP).
//   the studio  the tool in use and for how long, a panel or dialog
//               opened, a named control pressed, a command run from the
//               palette, a part put down and a model saved (counts only),
//               the first of each and how long after the studio came up,
//               a Simulate, Render, booklet or Together run (how long, and
//               whether it went), the start's own timings, frame times a
//               few seconds at a time, and the controls shown.
//   both        an error's place (a file and line, never its words), the
//               last act, the kind of device, browser and system, the
//               page's language, the account's id when signed in (the
//               server keeps only a keyed hash of it).
//
// Never what a model holds, a part's number, words typed, a file's name, an
// address, anything from the page's text.

import { checking, counting, countingState } from "/counting.js";

const ENDPOINT = "/api/plans?op=tally";
const VISIT = "brickworks.visit";
const AWAY_MS = 30 * 60 * 1000;
const EVERY_MS = 15000;
// The studio's page says which engine it chose (window.brickworksEngine) before
// its first start mark: this may load that early, for a lost session (lostSessions).
const studio = Boolean(window.brickworksBoot || window.brickworksEngine) || /^\/(?:app|b\/[0-9a-f]{7,40})\/?/.test(location.pathname);
const surface = studio ? "studio" : "site";

// ---------------------------------------------------------------------------
// Names: only what code names, made safe for a row.

/// [text] as a row's name: lower case, a-z 0-9 _ : / # . - only (accents
/// and zero-width marks taken off, spaces as _), runs of digits as # unless
/// [digits] (an error's line, a page's own address, a link's utm_*), at
/// most 60 long; "" when nothing is left, and for anything with an @ in it
/// (an email address in a link's utm_source is never kept, even mangled).
export function nameOf(text, digits = false) {
  if (String(text ?? "").includes("@")) return "";
  const plain = String(text ?? "").trim().toLowerCase().normalize("NFKD").replace(/[\u0300-\u036f\u200b-\u200f\u2060\ufeff]/g, "")
    .replace(/\s+/g, "_");
  return (digits ? plain : plain.replace(/[0-9]+/g, "#")).replace(/[^a-z0-9_:/#.-]/g, "").slice(0, 60);
}

const LANGS = /^\/(de|fr|es)(?=\/|$)/;
// The pages with an id in their address, as templates: each pattern, and
// its name in the rows (names, never links: tools/site_lang.py's check of
// a script's links reads a quoted page address as one).
// Talk's pages are the server's (api/_talk.js), so they are templates too: a
// thread never by its number, a board by none of its names.
// A minifigure's page and a model's or a library set's steps were named by
// their canonical, with their id, which no row may hold: the server let
// each such visit go without its page (sitefixA, funnel's 92 unnamed
// visits, 12-10), so they are templates too.
// (One string: tools/insights_names.py reads it as one.)
const TEMPLATE_NAMES = "/m/:id/v/:n /m/:id/steps /m/:id /u/:handle /c/:id /library/set/:n /library/fig/:fig /library/:id/steps /library/:id /app /talk/t/:n /talk/b/:board /talk/new /talk"
  .split(" ");
const TEMPLATES = [/^\/m\/[A-Za-z0-9]{10}\/v\/\d+\/?$/, /^\/m\/[A-Za-z0-9]{10}\/steps\/?$/, /^\/m\/[A-Za-z0-9]{10}\/?$/,
  /^\/u\/[a-z0-9-]{3,24}\/?$/, /^\/c\/[A-Za-z0-9]{10}\/?$/, /^\/library\/set\/[^/]+\/?$/, /^\/library\/fig\/fig-[0-9]{6}\/?$/,
  /^\/library\/[a-z]{2,8}-[^/]+\/steps\/?$/, /^\/library\/[a-z]{2,8}-[^/]+\/?$/,
  /^\/(?:app|b\/[0-9a-f]{7,40})(?:\/.*)?$/, /^\/talk\/t\/[1-9][0-9]{0,11}(?:\/[a-z0-9-]{0,80})?\/?$/,
  /^\/talk\/b\/[a-z]{2,12}\/?$/, /^\/talk\/new\/?$/, /^\/talk\/?$/].map((pattern, at) => [pattern, TEMPLATE_NAMES[at]]);

/// This page's address as a template, and its language: an id never, and
/// an address the site did not make (a 404's) as /other. A page names
/// itself by its canonical link, which the site writes.
export function pageOf(path = location.pathname, canonical = document.querySelector('link[rel="canonical"]')?.href,
  said = document.documentElement.lang) {
  const lang = (LANGS.exec(path) || [])[1] || (["de", "fr", "es"].includes(String(said || "").slice(0, 2)) ? String(said).slice(0, 2) : "en");
  const bare = path.replace(LANGS, "") || "/";
  for (const [pattern, name] of TEMPLATES) if (pattern.test(bare)) return { name, lang };
  let named = "/other";
  try {
    if (canonical) named = new URL(canonical).pathname.replace(LANGS, "").replace(/\/$/, "") || "/";
  } catch {
    named = "/other";
  }
  return { name: /^\/[a-z0-9_/.-]{0,79}$/.test(named) ? named : "/other", lang };
}

// ---------------------------------------------------------------------------
// The visit.

// The visit as this page last wrote it, kept here too: a tab whose storage
// keeps nothing (Safari's Block All Cookies throws at sessionStorage) read
// none back at each beacon and made a new visit of every one, so one iPad's
// two studio sessions were counted as 64 visits of 15 s (funnel, 12-10).
let held = null;

function sessionRead() {
  try {
    return JSON.parse(sessionStorage.getItem(VISIT) || "null") || held;
  } catch {
    return held;
  }
}

function sessionWrite(value) {
  held = value;
  try {
    sessionStorage.setItem(VISIT, JSON.stringify(value));
  } catch {
    // A tab that keeps nothing makes a visit a page.
  }
}

const SEARCH = /(^|\.)(google\.[a-z.]+|bing\.com|duckduckgo\.com|yahoo\.[a-z.]+|yandex\.[a-z.]+|ecosia\.org|baidu\.com|startpage\.com|qwant\.com|search\.brave\.com|kagi\.com)$/;
const SOCIAL = /(^|\.)(reddit\.com|redd\.it|facebook\.com|fb\.com|instagram\.com|x\.com|twitter\.com|t\.co|youtube\.com|youtu\.be|tiktok\.com|pinterest\.[a-z.]+|linkedin\.com|lnkd\.in|bsky\.app|threads\.net|mastodon\.[a-z.]+|discord\.com|discord\.gg|news\.ycombinator\.com|tumblr\.com|flickr\.com|whatsapp\.com|t\.me|vk\.com|eurobricks\.com|brickset\.com|rebrickable\.com|bricklink\.com)$/;
const AI = /(^|\.)(chatgpt\.com|chat\.openai\.com|perplexity\.ai|claude\.ai|gemini\.google\.com|copilot\.microsoft\.com|you\.com|phind\.com|poe\.com|chat\.mistral\.ai|deepseek\.com)$/;
const MAIL = /(^|\.)(mail\.google\.com|outlook\.live\.com|outlook\.office\.com|outlook\.office365\.com|mail\.yahoo\.com|mail\.proton\.me)$/;

/// Where a visit came from: its channel, source, medium and campaign, from
/// the landing's utm_* (as it was before web/theme.js took them out) and
/// the referrer's host. Only names: never the referrer's path.
export function cameFrom(landing = location.href, referrer = document.referrer) {
  let params = new URLSearchParams();
  try {
    params = new URL(landing).searchParams;
  } catch {
    // An address that does not read is direct.
  }
  let host = "";
  try {
    host = referrer ? new URL(referrer).hostname.toLowerCase().replace(/^www\./, "") : "";
  } catch {
    host = "";
  }
  if (host === location.hostname.replace(/^www\./, "")) host = "";
  // Digits kept: the social desk's campaigns are bw- and a post's id.
  const medium = nameOf(params.get("utm_medium"), true).replace(/[:/#]/g, "").slice(0, 40);
  const campaign = nameOf(params.get("utm_campaign"), true).replace(/[:/#]/g, "");
  const source = nameOf(params.get("utm_source"), true).replace(/[:/#]/g, "") || nameOf(host, true).replace(/[:/#]/g, "");
  let channel = "direct";
  if (/^(cpc|ppc|paid|paidsearch|paid_social|display|cpm|ads?)$/.test(medium)) channel = "paid";
  else if (/^(email|newsletter|e-mail|mail)$/.test(medium) || MAIL.test(host)) channel = "email";
  else if (/^bw-[a-z0-9]{10}$/.test(campaign) || /^(social|social-media|social_media)$/.test(medium)) channel = "social";
  else if (AI.test(host) || /^(chatgpt|perplexity|claude|gemini|copilot)/.test(source)) channel = "ai";
  else if (SEARCH.test(host)) channel = "search";
  else if (SOCIAL.test(host)) channel = "social";
  else if (host) channel = "referral";
  else if (source) channel = "referral";
  return { channel, source: source || null, medium: medium || null, campaign: campaign || null };
}

/// The kind of device, browser and system, from the browser's own words.
export function deviceOf(ua = navigator.userAgent, touch = navigator.maxTouchPoints || 0,
  short = Math.min(screen.width || 0, screen.height || 0)) {
  const ipad = /iPad/.test(ua) || (/Macintosh/.test(ua) && touch > 1);
  const os = /Windows/.test(ua) ? "windows" : ipad || /iPhone|iPod/.test(ua) ? "ios" : /Android/.test(ua) ? "android"
    : /CrOS/.test(ua) ? "chromeos" : /Mac OS X|Macintosh/.test(ua) ? "macos" : /Linux/.test(ua) ? "linux" : "other";
  const browser = /Edg\//.test(ua) ? "edge" : /OPR\/|Opera/.test(ua) ? "opera" : /SamsungBrowser/.test(ua) ? "samsung"
    : /Firefox\/|FxiOS/.test(ua) ? "firefox" : /Chrome\/|CriOS/.test(ua) ? "chrome" : /Safari\//.test(ua) ? "safari" : "other";
  const device = ipad || /Tablet/.test(ua) || (/Android/.test(ua) && !/Mobile/.test(ua)) ? "tablet"
    : /Mobi|iPhone|iPod|Android/.test(ua) || (touch > 0 && short > 0 && short < 600) ? "phone" : "desktop";
  return { device, browser, os };
}

/// This tab's visit, a new one after 30 minutes away: {id, at, about}.
function visitNow() {
  const now = Date.now();
  const had = sessionRead();
  if (had && /^[a-z0-9]{16}$/.test(had.id || "") && now - Number(had.at || 0) < AWAY_MS && had.about) {
    had.at = now;
    sessionWrite(had);
    return had;
  }
  const id = Array.from(crypto.getRandomValues(new Uint8Array(16)), (byte) => (byte % 36).toString(36)).join("");
  const navigation = performance.getEntriesByType?.("navigation")?.[0];
  const { lang } = pageOf();
  const about = { landing: pageOf().name, ...cameFrom(navigation?.name || location.href), ...deviceOf(), lang };
  const visit = { id, at: now, about };
  sessionWrite(visit);
  return visit;
}

// ---------------------------------------------------------------------------
// What happened, queued.

let queue = new Map();
let singles = [];
let seenNew = [];
let lastAct = "";
let lastSent = "";
let visibleSince = document.visibilityState === "visible" ? Date.now() : 0;
let secondsHeld = 0;

/// [kind] [name] counted: added up within a beacon (n, and ms for a time);
/// [on] the surface it was said on, this page's unless carried from another.
function count(kind, name, { n = 1, ms = null, ok = null, digits = false, on = surface } = {}) {
  const safe = nameOf(name, digits);
  if (!safe) return;
  const key = `${on}|${kind}|${safe}|${ok}`;
  const had = queue.get(key);
  if (had) {
    had[3] += n;
    if (ms !== null) had[4] = (had[4] || 0) + ms;
  } else {
    queue.set(key, [on, kind, safe, n, ms, ok]);
  }
}

/// One row of its own: a run, a first, a timing.
function one(kind, name, ms, ok = null) {
  const safe = nameOf(name, true);
  if (!safe || singles.length > 60) return;
  singles.push([surface, kind, safe, 1, Number.isFinite(ms) ? Math.max(0, Math.round(ms * 10) / 10) : null, ok]);
}

const acted = (kind, name, digits = false) => {
  const safe = nameOf(name, digits);
  if (safe) lastAct = `${kind}:${safe}`.slice(0, 60);
  pressLast = false;
};

// The site's presses (web/follow.js hears them: a named control's, data-press,
// or a link off the site's by where it goes), held apart from the queue: each
// rides the next beacon that goes anyway (a page's first at 15 s, an act's,
// and the leave beacon a navigation or a hidden tab sends), never one of its
// own, so a press costs no request (sitepress). Their name as the page gives
// it, digits and all ("set_view_3d"), and only one the API keeps
// (api/_insights_names.js, from every data-press: tools/insights_names.py).
let presses = new Map();
// The last act is a press: told with the next beacon, never sending one.
let pressLast = false;
const PRESS = /^[a-z][a-z0-9_]{1,59}$/;
const PRESSES_CARRIED = "brickworks.presses.carried";
function pressed(name, on = surface) {
  const safe = String(name);
  if (!PRESS.test(safe)) return;
  const key = `${on}|${safe}`;
  const had = presses.get(key);
  if (had) had[3] += 1;
  else presses.set(key, [on, "press", safe, 1, null, null]);
  if (on !== surface) return;
  lastAct = `press:${safe}`.slice(0, 60);
  pressLast = true;
}

/// The seconds this page was shown, added up to now.
function holdSeconds() {
  if (visibleSince) secondsHeld += (Date.now() - visibleSince) / 1000;
  visibleSince = document.visibilityState === "visible" ? Date.now() : 0;
}

/// The signed-in account's access token, for the server to verify and
/// hash (it never takes a page's word for whose a visit is): the tab's own
/// (web/account.js keeps it in session storage), or the last one the page
/// itself sent to the site's API (the studio keeps its token in the engine,
/// and its own calls carry it). Held in memory, never written.
let bearerSeen = null;
function tokenNow() {
  try {
    const kept = JSON.parse(sessionStorage.getItem("brickworks.access") || "null");
    if (kept && typeof kept.token === "string" && Number(kept.until) > Date.now()) return kept.token;
  } catch {
    // None kept: the page's own, if it sent one.
  }
  return bearerSeen && Date.now() - bearerSeen.at < 50 * 60 * 1000 ? bearerSeen.token : null;
}

/// A bearer the page sent to its own API: [init]'s or [input]'s header.
function heardBearer(input, init) {
  try {
    const headers = new Headers(init?.headers || (input instanceof Request ? input.headers : undefined));
    const found = /^Bearer\s+([A-Za-z0-9_.-]{20,4000})$/.exec(headers.get("authorization") || "");
    if (found && found[1].split(".").length === 3) bearerSeen = { token: found[1], at: Date.now() };
  } catch {
    // Headers this cannot read are not heard.
  }
}

/// Everything queued sent, as one beacon; [leaving]: by sendBeacon.
function send(leaving = false) {
  if (!counting()) {
    queue = new Map();
    presses = new Map();
    singles = [];
    return;
  }
  holdSeconds();
  const counted = [...queue.values(), ...presses.values()].slice(0, 80);
  const events = [...counted, ...singles.slice(0, 80 - counted.length)];
  // Only seconds: told when leaving, or once a minute's worth is held.
  const quiet = !events.length && !seenNew.length && lastAct === lastSent;
  if (quiet && (secondsHeld < 1 || (!leaving && secondsHeld < 60))) return;
  const seconds = Math.floor(secondsHeld);
  secondsHeld -= seconds;
  queue = new Map();
  presses = new Map();
  singles = singles.slice(80 - counted.length);
  const visit = visitNow();
  // A visit's first beacon says so: the server takes only so many new
  // visits an hour from one place.
  const first = !visit.sent;
  if (first) {
    visit.sent = true;
    sessionWrite(visit);
  }
  const body = JSON.stringify({ v: visit.id, about: { ...visit.about, studio, last: lastAct || undefined },
    e: events, seen: seenNew.splice(0, 400), seconds, bearer: tokenNow() || undefined, first: first || undefined,
    consent: countingState() === "yes" ? true : undefined, check: checking() ? true : undefined });
  lastSent = lastAct;
  try {
    if (leaving && navigator.sendBeacon && navigator.sendBeacon(ENDPOINT, new Blob([body], { type: "application/json" }))) return;
    fetch(ENDPOINT, { method: "POST", headers: { "content-type": "application/json" }, body, keepalive: true, credentials: "omit" })
      .catch(() => null);
  } catch {
    // Not counted: never the page's trouble.
  }
}

// ---------------------------------------------------------------------------
// The site.

/// A page seen, once per address (a page that changes its address counts
/// the new one).
let pageSeen = "";
function viewed() {
  const { name } = pageOf();
  if (name === pageSeen) return;
  pageSeen = name;
  count("view", name, { digits: true });
  acted("view", name, true);
}

// The APIs whose writes are a person's acts, and the ops that are the
// counter's own or the page's machinery.
const ACTS = new Set(["share", "people", "collection", "models", "account", "plans", "otp", "orangecheck"]);
const NOT_ACTS = new Set(["tally", "social_visit", "notice", "feed_count", "seen", "me"]);
// The acts a page says itself, which no request of the API's does: a kit
// to post a model elsewhere, taken, for each place (web/post-kit.js).
const KIT_ACTS = ["share.kit_legomoc", "share.kit_lego", "share.kit_instagram", "share.kit_ideas", "share.kit_rebrickable",
  "share.kit_flickr"];
// And these, each said by a page pushing its name to window.brickworksActs,
// kept there until this has loaded (invitepage): a Build together link's own
// page shown on a live invitation, and its Join the build pressed
// (web/together-invite.js); and Share your entry, pressed once a model is
// entered in a challenge (cheers, web/share-sheet.js saidAct).
// tools/insights_names.py reads PAGE_ACTS.
// And Make your own version, pressed on a model's page (loop2,
// web/model-page.js): pressed before this has loaded there, it is carried to
// the next page in the tab (CARRIED) and counted as the site's from there.
// And the pages for a tool of the studio's (makerpages, web/open-file.js
// saidAct, web/maker-example.js): an example shown or handed, a file chosen,
// and on /instructions-maker the example's PDF saved and the studio gone to
// with no file; each said as the page goes on is carried (CARRIED).
const PAGE_ACTS = ["together.invite_open", "together.invite_join", "share.entry", "model.make_own",
  "maker.instructions_example", "maker.instructions_file", "maker.instructions_pdf", "maker.instructions_studio",
  "maker.parts_list_example", "maker.parts_list_file", "maker.mosaic_example", "maker.mosaic_file",
  "maker.brickify_example", "maker.brickify_file", "maker.open_example", "maker.open_file"];
const CARRIED = "brickworks.acts.carried";
// The person a shared link reaches, in the studio (loop2): the link's copy on
// the plate as theirs, its first change, that change kept (by the studio at a
// pause or by a Save) and their own version shared, each pushed by the studio
// to window.brickworksActs (Account.tell_act; Main._copy_is_theirs,
// SharePanel.COPY_SHARED), kept there until this has loaded, and counted once
// a visit, so a visit that landed on /m/:id reads link -> copy -> changed ->
// kept -> shared. tools/insights_names.py reads STUDIO_ACTS.
// And a guest's one ask to keep their build with an account (guestask,
// src/ui/keep_ask.gd): shown, pressed, put away by Not now, and a sign-up
// that came from it, so the funnel reads the ask's rate (q14).
// And a booklet drawn to its end and its PDF saved (makerpages, Main
// BOOKLET_MADE, BOOKLET_PDF): a visit that landed on /instructions-maker
// reads file chosen -> booklet made -> PDF saved.
const STUDIO_ACTS = ["studio.copy_opened", "studio.copy_changed", "studio.copy_kept", "studio.copy_shared",
  "studio.keep_ask_shown", "studio.keep_ask_pressed", "studio.keep_ask_not_now", "studio.keep_ask_signed_up",
  "studio.booklet_made", "studio.booklet_pdf"];
// The first build's guide (guidecount, src/ui/first_build.gd FirstBuild._tell):
// begun (n: its way in, 1 the Welcome, 2 /app?tour, 3 Help › Take the tour),
// each part of the house in for the first time (n: how many are in, ms since
// begun; 8 is its Save card reached), done (ms) and skipped (n: the step the
// card said, ms), each pushed to window.brickworksActs as {name, n, ms} and
// counted as a row of its own with its n and ms, each time it is said: steps
// one to eight are eight rows. tools/insights_names.py reads GUIDE_ACTS; the
// server keeps their n as which, not how many (api/_analytics.js WHICH).
const GUIDE_ACTS = ["studio.guide_begun", "studio.guide_step", "studio.guide_done", "studio.guide_skipped"];
// The most a guide act's n says: a step of the longest guided build.
const GUIDE_MOST = 64;

/// The page's own fetch, watched for writes to the site's API: their name
/// and op, whether they went, never what they sent or got; and the bearer
/// its calls to the API carry (tokenNow).
function watchActs() {
  const before = window.fetch;
  if (typeof before !== "function" || before.brickworksTally) return;
  const watched = function (input, init) {
    const answer = before.apply(this, arguments);
    try {
      const method = String(init?.method || (input instanceof Request ? input.method : "GET")).toUpperCase();
      if (method === "GET" || method === "HEAD") {
        const url = new URL(input instanceof Request ? input.url : String(input), location.href);
        if (url.origin === location.origin && url.pathname.startsWith("/api/")) heardBearer(input, init);
      } else {
        const url = new URL(input instanceof Request ? input.url : String(input), location.href);
        const fn = (/^\/api\/([a-z_]+)$/.exec(url.pathname) || [])[1];
        if (url.origin === location.origin && fn) heardBearer(input, init);
        const op = url.searchParams.get("op") || method.toLowerCase();
        if (url.origin === location.origin && fn && ACTS.has(fn) && !NOT_ACTS.has(op)) {
          const name = `${fn}.${op}`;
          answer.then((reply) => {
            count("act", name, { ok: reply.ok });
            acted("act", name);
          }, () => count("act", name, { ok: false }));
        }
      }
    } catch {
      // A request this cannot read is not counted.
    }
    return answer;
  };
  watched.brickworksTally = true;
  window.fetch = watched;
}

/// The page's own timings, one visit in four: Largest Contentful Paint,
/// First Contentful Paint, time to first byte, layout shift (x1000) and the
/// slowest interaction (INP's measure), as the browser timed them.
function siteTimings(visitId) {
  if (parseInt(visitId.slice(-1), 36) % 4 !== 0 || !("PerformanceObserver" in window)) return () => {};
  let lcp = null;
  let cls = 0;
  let inp = null;
  const watch = (type, take, extra = {}) => {
    try {
      new PerformanceObserver((list) => list.getEntries().forEach(take)).observe({ type, buffered: true, ...extra });
    } catch {
      // A browser without it gives none.
    }
  };
  watch("largest-contentful-paint", (entry) => { lcp = entry.startTime; });
  watch("layout-shift", (entry) => { if (!entry.hadRecentInput) cls += entry.value; });
  watch("event", (entry) => { if (entry.interactionId) inp = Math.max(inp || 0, entry.duration); }, { durationThreshold: 40 });
  let told = false;
  return () => {
    if (told) return;
    told = true;
    const navigation = performance.getEntriesByType("navigation")[0];
    const fcp = performance.getEntriesByName("first-contentful-paint")[0];
    if (navigation) one("load", "site_ttfb", navigation.responseStart);
    if (fcp) one("load", "site_fcp", fcp.startTime);
    if (lcp !== null) one("load", "site_lcp", lcp);
    one("load", "site_cls", cls * 1000);
    if (inp !== null) one("load", "site_inp", inp);
  };
}

// ---------------------------------------------------------------------------
// The studio, read from what it tells the page (src/main.gd _tell_page and
// the panels' own): nothing in it changes.

// Each panel or dialog, and how its being open shows.
const PANELS = {
  parts: (s) => s.columns?.parts, assistant: (s) => s.columns?.assistant, properties: (s) => s.columns?.properties,
  palette: (s) => s.palette?.open, app_menu: (s) => (s.app_menu || []).length > 0,
  page_editor: (s) => s.page_editor && Object.keys(s.page_editor).length > 0, saved_models: (s) => s.saved_models?.open,
  versions: (s) => s.storage?.versions?.open, feedback: (s) => s.feedback?.open, split_view: (s) => s.split,
  see_inside: (s) => s.cut?.on, xray: (s) => s.xray > 0, step_playback: (s) => s.playing, reference: (s) => s.reference?.shown,
  minifig: (s) => Boolean(s.bench && Object.keys(s.bench).length), simulate: () => window.brickworksSimulate?.open,
  render: () => window.brickworksRender?.open,
  // A first visit's brick in hand and its card (src/ui/first_part.gd): the
  // step between the welcome put away and a first part put down (funnel).
  first_part: (s) => s.first_part === true,
  // A first visit's Welcome (src/ui/first_welcome.gd) shown (guidecount): a
  // visit that saw it and left, told from one that never saw it.
  first_welcome: (s) => s.first_welcome === true,
};
const RUN_MS = 6 * 3600 * 1000;

// The start's studio_ui again, named by how it went (src/boot/shell.html
// startHow): the engine's files from the cache or not, which engine, a GPU
// or the processor drawing. Edge's start read 3x Chrome's, and nothing
// could say that one slow browser's starts were set against Macs started
// again (edgestart, 2026-12-31). tools/insights_names.py names them.
const STARTED = /^studio_ui_(cold|part|warm)_(threads|nothreads)_(gpu|soft)$/;

function watchStudio() {
  const boot = window.brickworksBoot || {};
  const since = Number(boot.ui || boot.ready || performance.now());
  for (const mark of ["compiled", "made", "ready", "data", "catalogue", "ui"]) {
    if (Number.isFinite(boot[mark])) one("load", `studio_${mark}`, boot[mark]);
  }
  const how = window.brickworksEngine?.start;
  const started = how ? `studio_ui_${how.files}_${how.engine}_${how.drawn}` : "";
  if (STARTED.test(started) && Number.isFinite(boot.ui)) one("load", started, boot.ui);
  const navigation = performance.getEntriesByType("navigation")[0];
  if (navigation) one("load", "studio_ttfb", navigation.responseStart);
  // A start that failed as a file of it did not come (src/boot/shell.html
  // fetchFailed, loadsilent): its own stage, what did not come and which
  // engine (studio_failed_<engine|files|data|gone>_<threads|nothreads>), when,
  // failed. The studio never came, so nothing more of it is watched.
  const failed = window.brickworksLoadFailed;
  if (failed && typeof failed.name === "string") {
    one("load", failed.name, failed.at, false);
    return () => {};
  }
  one("milestone", "studio", since);
  let tool = "";
  let toolSince = performance.now();
  const open = {};
  let put = undefined;
  let parts = 0;
  let saves = 0;
  let simulating = null;
  let rendering = null;
  let booklet = null;
  let together = null;
  // Pins resolved in the studio (src/ui/part_pins.gd), counted as they go.
  let resolves = Number(window.brickworksPins?.resolves) || 0;
  let controls = {};
  const shown = new Set();

  // A part put down or a model saved: counted, the first timed from when
  // the studio came up.
  const firstOf = (what) => one("milestone", `first_${what}`, performance.now() - since);
  // The person's Save or Save as, as the studio says it (ModelStore.SAVED_JS):
  // never a write under models/, which the account's own downloads and the
  // versions also make.
  addEventListener("brickworks:saved", () => {
    count("save", "model");
    acted("save", "model");
    if (saves++ === 0) firstOf("save");
    // The studio is anybody's (trystudio): a save by somebody signed out,
    // kept on the device, counted once a visit.
    if (guest() && !guestKept) {
      guestKept = true;
      count("act", "studio.guest_kept");
    }
  });
  // The person's unnamed build kept by a name of its own at a pause
  // (src/ui/keep_by_name.gd, ModelStore.KEPT_JS, loop1): the studio's own
  // save, never counted as the person's; once a visit.
  let keptByName = false;
  addEventListener("brickworks:kept", () => {
    if (keptByName) return;
    keptByName = true;
    count("act", "studio.kept_by_name");
    acted("act", "studio.kept_by_name");
  });
  // Whether nobody is signed in to the studio (window.brickworksAccount, as
  // Main tells the page): signed out or unreachable, never still checking.
  const guest = () => ["signed_out", "unreachable"].includes(window.brickworksAccount?.state);
  let guestPart = false;
  let guestKept = false;

  const tick = () => {
    const s = window.brickworksState;
    if (!s || typeof s !== "object") return;
    const mode = typeof s.mode === "string" ? s.mode : "";
    const now = performance.now();
    if (mode !== tool) {
      if (tool) count("tool", tool, { ms: Math.min(now - toolSince, RUN_MS) });
      tool = mode;
      toolSince = now;
      if (mode) acted("tool", mode);
    }
    for (const [panel, isOpen] of Object.entries(PANELS)) {
      let now = false;
      try {
        now = Boolean(isOpen(s));
      } catch {
        now = false;
      }
      if (now && !open[panel]) {
        count("panel", panel);
        acted("panel", panel);
      }
      open[panel] = now;
    }
    const putId = s.put && typeof s.put === "object" ? s.put.id : null;
    if (put === undefined) put = putId;
    else if (putId !== null && putId !== put) {
      put = putId;
      count("part", "placed");
      acted("part", "placed");
      if (parts++ === 0) firstOf("part");
      // A part put down by somebody signed out, once a visit: the studio
      // open to all is measured by these (growth1's PLAN § 1).
      if (guest() && !guestPart) {
        guestPart = true;
        count("act", "studio.guest_part");
      }
    }
    // Runs: how long, and whether they went.
    const sim = window.brickworksSimulate;
    if (sim?.playing && !simulating) simulating = now;
    else if (simulating && !sim?.playing) {
      one("run", "simulate", now - simulating, !String(sim?.trouble || ""));
      acted("run", "simulate");
      simulating = null;
    }
    const render = window.brickworksRender;
    if (render?.working && !rendering) rendering = now;
    else if (rendering && !render?.working) {
      one("run", `render${render?.kind ? `_${render.kind}` : ""}`, now - rendering, Boolean(render?.bytes || render?.frames));
      acted("run", "render");
      rendering = null;
    }
    if (window.brickworksBooklet && !booklet) booklet = now;
    else if (booklet && !window.brickworksBooklet) {
      one("run", "booklet", now - booklet);
      acted("run", "booklet");
      booklet = null;
    }
    const room = window.brickworksTogether;
    if (room?.live && !together) {
      together = now;
      acted("run", "together");
      // Somebody else's build joined, by its link (invitepage: the link's
      // page's together.invite_open, then this).
      if (room.owner === false) one("run", "together_joined", 0, true);
    } else if (together && !room?.live) {
      one("run", "together", now - together, true);
      together = null;
    }
    const pins = Number(window.brickworksPins?.resolves) || 0;
    for (; resolves < pins; resolves += 1) {
      one("run", "pin_resolved", 0, true);
      acted("run", "pin_resolved");
    }
    // The controls shown, each once a page.
    controls = window.brickworksControls && typeof window.brickworksControls === "object" ? window.brickworksControls : {};
    for (const name of Object.keys(controls)) {
      if (shown.has(name)) continue;
      shown.add(name);
      const safe = nameOf(name);
      if (safe && !seenNew.includes(safe) && seenNew.length < 400) seenNew.push(safe);
    }
  };

  // A press: the smallest named control under the finger or pointer.
  addEventListener("pointerdown", (event) => {
    if (!event.isTrusted) return;
    const canvas = document.querySelector("canvas");
    const box = canvas ? canvas.getBoundingClientRect() : { left: 0, top: 0 };
    const x = event.clientX - box.left;
    const y = event.clientY - box.top;
    let best = "";
    let area = Infinity;
    for (const [name, at] of Object.entries(controls)) {
      if (!at || !Number.isFinite(at.w) || !Number.isFinite(at.h)) continue;
      if (Math.abs(x - at.x) <= at.w / 2 && Math.abs(y - at.y) <= at.h / 2 && at.w * at.h < area) {
        best = name;
        area = at.w * at.h;
      }
    }
    if (best) {
      count("press", best);
      acted("press", best);
    }
  }, { capture: true, passive: true });
  // A command run from the palette: the one lit when Enter went down.
  addEventListener("keydown", (event) => {
    if (event.key !== "Enter" || !event.isTrusted) return;
    const palette = window.brickworksState?.palette;
    if (!palette?.open || !palette.lit) return;
    const lit = String(palette.lit);
    const name = /^[a-z0-9_]+$/.test(lit) ? lit : "find_part";
    count("command", name);
    acted("command", name);
  }, { capture: true, passive: true });

  tick();
  setInterval(() => {
    if (document.visibilityState === "visible") tick();
  }, 1000);
  // Frames, a few seconds at a time: 60 s in, then every five minutes.
  let samples = 0;
  const sample = () => {
    if (document.visibilityState !== "visible" || samples >= 8) return;
    samples += 1;
    const gaps = [];
    let last = 0;
    const until = performance.now() + 3000;
    const step = (at) => {
      if (last) gaps.push(at - last);
      last = at;
      if (at < until && document.visibilityState === "visible") requestAnimationFrame(step);
      else if (gaps.length > 10) {
        gaps.sort((a, b) => a - b);
        one("frames", "frame_ms", gaps[Math.floor(gaps.length / 2)]);
        one("frames", "frame_p95_ms", gaps[Math.floor(gaps.length * 0.95)]);
      }
    };
    requestAnimationFrame(step);
  };
  setTimeout(sample, 60000);
  setInterval(sample, 300000);
  return () => {
    if (tool) count("tool", tool, { ms: Math.min(performance.now() - toolSince, RUN_MS) });
    toolSince = performance.now();
  };
}

// A studio session this browser lost without a word (lostpage): iOS ends a
// page that holds too much and loads it again, with no event at all. The
// studio's page keeps a record while it runs and judges the others' at its
// start (src/boot/shell.html liveWatch), handing over each it found lost in
// window.brickworksLost: in use (its last heartbeat said visible), held (on
// screen with its thread held, as a tab closed on a page that stopped
// answering is: lostuse) or put away (hidden), and which engine. Each is
// three rows of their own, sent at once (the next start may be lost too):
// studio_lost_<inuse|held|away>_<engine> with how long it had run (ms) and
// whether it had come up (ok), the same name and _mb with its Wasm memory in
// MB, and how long before this start its last beat was (ms, a day at most):
// _back where this start is in the lost page's own tab (loaded again there),
// _gap where it is in another. Then the page lets the records go.
// tools/insights_names.py names them.
const LOST = /^studio_lost_(inuse|held|away)_(threads|nothreads)$/;
function lostSessions() {
  const lost = window.brickworksLost;
  if (!lost || lost.told || !Array.isArray(lost.sessions)) return;
  lost.told = true;
  let any = false;
  for (const session of lost.sessions.slice(0, 4)) {
    if (!session || !LOST.test(String(session.name))) continue;
    any = true;
    const up = session.up === true;
    one("load", session.name, Math.min(Number(session.ran) || 0, 86400000), up);
    one("load", `${session.name}_mb`, Math.min(Number(session.mb) || 0, 65536), up);
    one("load", `${session.name}${session.back === true ? "_back" : "_gap"}`, Math.min(Number(session.gap) || 0, 86400000), up);
  }
  if (any) send(false);
  try {
    if (typeof lost.sent === "function") lost.sent();
  } catch {
    // Told again at the next start.
  }
}

/// Whether this was loaded at the studio's start for a lost session, ahead of
/// the studio: its page sets brickworksStudioUp as it loads this once the
/// studio is up (and brickworksLoadFailed when its start failed, said as a
/// stage of its own). Any other load is the studio's own, as before.
const aheadOfStudio = () => Boolean(window.brickworksLost) && window.brickworksStudioUp !== true
  && !window.brickworksLoadFailed;

// ---------------------------------------------------------------------------
// Errors: where, never what they said.

function watchErrors() {
  let told = 0;
  const places = new Set();
  // At most ten places a page, each counted however often it comes.
  const place = (where) => {
    if (told > 500) return;
    told += 1;
    const safe = nameOf(where, true);
    if (!places.has(safe) && places.size >= 10) return;
    places.add(safe);
    count("error", safe, { digits: true });
  };
  addEventListener("error", (event) => {
    if (!(event instanceof ErrorEvent)) return;
    let file = "external";
    try {
      const url = new URL(event.filename || "", location.href);
      if (url.origin === location.origin) file = url.pathname.split("/").pop() || "page";
    } catch {
      file = "page";
    }
    place(`js:${file}:${event.lineno || 0}`);
  });
  addEventListener("unhandledrejection", () => place("js:rejection"));
  if (!studio) return;
  // The engine's errors come out through console.error with the script's
  // place: "res://src/main.gd:120".
  const before = console.error;
  if (before.brickworksTally) return;
  const watched = function (...args) {
    try {
      const found = /res:\/\/([A-Za-z0-9_/.-]+\.gd):(\d+)/.exec(typeof args[0] === "string" ? args[0] : "");
      if (found) place(`gd:${found[1]}:${found[2]}`);
    } catch {
      // Never in the way of what is being said.
    }
    return before.apply(this, args);
  };
  watched.brickworksTally = true;
  console.error = watched;
}

// ---------------------------------------------------------------------------
// Start, once a page.

/// [asked]: started by the yes this page asked for, so nothing from before it.
function start(asked = false) {
  if (window.brickworksTallying) return;
  window.brickworksTallying = true;
  const visit = visitNow();
  watchErrors();
  watchActs();
  let timings = () => {};
  let stopTool = () => {};
  // A sign-in made here, and a new account's sign-up finished (its age
  // question answered 13 or over), as the site's pages say them
  // (web/account.js) and the studio's own sign-in says them
  // (src/account/account.gd tell_page): the studio's went uncounted, 37
  // accounts made in 28 days against 5 visits counted as signing in
  // (funnel, 2026-12-10; loop1).
  for (const [event, name] of [["brickworks:signed-in", "account.signed_in"], ["brickworks:signed-up", "account.signed_up"]]) {
    addEventListener(event, () => {
      count("act", name, { ok: true });
      acted("act", name);
    });
  }
  if (studio) {
    count("view", "/app");
    acted("view", "/app");
    lostSessions();
    // Loaded at the start for a lost session: the studio is watched once it
    // is up, as when this loads then.
    if (!aheadOfStudio()) stopTool = watchStudio();
    else {
      const waiting = setInterval(() => {
        if (aheadOfStudio()) return;
        clearInterval(waiting);
        stopTool = watchStudio();
      }, 1000);
    }
  } else {
    viewed();
    timings = siteTimings(visit.id);
    addEventListener("popstate", viewed);
    for (const method of ["pushState", "replaceState"]) {
      const before = history[method];
      history[method] = function () {
        const out = before.apply(this, arguments);
        setTimeout(viewed, 0);
        return out;
      };
    }
    // A kit to post a model elsewhere, taken (web/post-kit.js): made in
    // the browser, so no request of the API's says it. Each place its own
    // act, and only these (tools/insights_names.py reads KIT_ACTS).
    addEventListener("brickworks:kit", (event) => {
      const name = `share.kit_${event.detail?.place}`;
      if (!KIT_ACTS.includes(name)) return;
      count("act", name, { ok: true });
      acted("act", name);
    });
  }
  // An act a page or the studio says itself (PAGE_ACTS, STUDIO_ACTS): those
  // said before this loaded, then each as it is said, by either route; the
  // studio's once a visit.
  const once = new Set();
  const said = (given) => {
    const name = String(given?.name ?? given);
    // The guide's: a row of its own, its n and ms as the studio said them.
    if (studio && GUIDE_ACTS.includes(name)) {
      const n = Number.isInteger(given?.n) && given.n >= 1 && given.n <= GUIDE_MOST ? given.n : 1;
      const ms = Number.isFinite(given?.ms) && given.ms >= 0 ? Math.round(given.ms) : null;
      if (singles.length <= 60) singles.push([surface, "act", name, n, ms, true]);
      acted("act", name);
      return;
    }
    if (!(studio ? STUDIO_ACTS : PAGE_ACTS).includes(name) || once.has(name)) return;
    if (studio) once.add(name);
    count("act", name, { ok: true });
    acted("act", name);
  };
  const early = Array.isArray(window.brickworksActs) ? window.brickworksActs : [];
  window.brickworksActs = { push: said };
  early.forEach(said);
  // And one a page in this tab said before this had loaded there, and left
  // (CARRIED): counted as that page's.
  try {
    const carried = sessionStorage.getItem(CARRIED);
    sessionStorage.removeItem(CARRIED);
    if (PAGE_ACTS.includes(carried)) count("act", carried, { ok: true, on: "site" });
  } catch {
    // A tab that keeps nothing carries nothing.
  }
  // The site's presses (web/follow.js): those made before this loaded, then
  // each as it is made; and those a page in this tab made and left before
  // its counter had loaded (PRESSES_CARRIED), counted as the site's. Not
  // those before a yes this page asked for: counted from the yes on.
  if (!studio) {
    const early = Array.isArray(window.brickworksPresses) ? window.brickworksPresses : [];
    window.brickworksPresses = { push: (name) => pressed(name) };
    if (!asked) early.forEach((name) => pressed(name));
  }
  try {
    const carried = JSON.parse(sessionStorage.getItem(PRESSES_CARRIED) || "[]");
    sessionStorage.removeItem(PRESSES_CARRIED);
    if (!asked && Array.isArray(carried)) carried.slice(0, 20).forEach((name) => pressed(name, "site"));
  } catch {
    // A tab that keeps nothing carries nothing.
  }
  // A press alone sends nothing: it waits for a beacon that goes anyway.
  setInterval(() => {
    if (queue.size || singles.length || seenNew.length || (lastAct !== lastSent && !pressLast)) send(false);
  }, EVERY_MS);
  const leave = () => {
    stopTool();
    timings();
    send(true);
  };
  addEventListener("visibilitychange", () => {
    if (document.visibilityState === "hidden") leave();
    else visibleSince = Date.now();
  });
  addEventListener("pagehide", leave);
  if (!studio) setTimeout(() => { timings(); send(false); }, EVERY_MS);
}

const state = countingState();
if (state === "yes" || state === "on") start();
else if (state === "ask") {
  // Asked on a site page, never in the studio; counted from the yes on.
  addEventListener("brickworks:counting", (event) => { if (event.detail?.on) start(true); }, { once: true });
  if (!studio) import("/counting-ask.js").then((ask) => ask.ask()).catch(() => null);
}
