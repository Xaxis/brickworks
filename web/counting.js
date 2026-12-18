// Whether this browser may be counted (insights, 2026-11-18; docs/ANALYTICS.md,
// /counting): read by web/tally.js before it does anything, by the ask
// (web/counting-ask.js) and by Settings' choice. No imports: the studio's
// page loads it too.
//
// Nothing is counted, and nothing asked, when the browser says Do Not Track
// or Global Privacy Control (navigator.globalPrivacyControl, W3C GPC), when
// the person turned it off (Settings, or "No" to the ask), or in a browser a
// check drives (navigator.webdriver) unless the check asked to be counted.
// Where the law wants a yes first (the EU, the EEA, the UK, Switzerland: the
// browser's time zone says so here, the server's country header there),
// nothing is counted until the person says yes. A clock that names no place
// (UTC, Etc/*) is asked too.
//
// The ask's × is a "later" (laterHeld, below), never a no.
//
// web/theme.js and src/boot/shell.html repeat this file's cheap no (Do Not
// Track, GPC, a No kept, a driven browser that did not ask) before they
// fetch the counter at all: change one, change them. The headless test
// (below) is this file's alone: theme.js is every page's first script, an
// embed's frame among them, held to 24 KB (tests/test_embed_script_budget.py),
// and a headless page that fetches the counter sends nothing from it.

const KEY = "brickworks.counting";
const CHECK = "brickworks.counting.check";

function kept(key) {
  try {
    return localStorage.getItem(key);
  } catch {
    return null;
  }
}

/// Whether the browser's own settings ask not to be tracked.
export function browserSaysNo() {
  const dnt = String(navigator.doNotTrack ?? window.doNotTrack ?? navigator.msDoNotTrack ?? "");
  return dnt === "1" || dnt === "yes" || navigator.globalPrivacyControl === true || crawler();
}

/// The words a reader that is no person names itself by: a search engine's,
/// an AI's or a link preview's (Googlebot, bingbot, Applebot, GPTBot,
/// ChatGPT-User, Google-InspectionTool, Bytespider…), a page test's or a
/// script's. api/_analytics.js reads the same list for the beacon's own
/// request (NAMED there): change one, change both.
export const NAMED = /bot\/|bot;|bot-|crawl|spider|slurp|facebookexternalhit|bingpreview|lighthouse|google-inspectiontool|googleother|google-extended|mediapartners-google|feedfetcher|google-read-aloud|apis-google|bytespider|ia_archiver|qwantify|yandexrenderresolver|chatgpt-user|perplexity-user|claude-user|anthropic-ai|diffbot|prerender|rendertron|ptst\/|gtmetrix|pingdom|scrapy|python-requests|python-urllib|curl\/|wget\/|go-http-client|node-fetch|axios\/|okhttp/i;

/// Whether this browser is a search engine's or a link preview's, drawing
/// the page to read it, by the name it gives itself: no person, so never a
/// visit (sitefixA: rendered pages of each language's sitemap read as
/// 2-second visits).
export function crawler(agent = navigator.userAgent) {
  return NAMED.test(String(agent || ""));
}

/// Whether [nav], [win] and [doc] are a headless browser's, whatever its user
/// agent says (guestask, 12-18): 678 of the week's 779 landings on 12-17 were
/// one crawler whose every beacon came as a person's Chrome on Linux
/// (Chrome/159, the stable one, from rented networks in four countries), its
/// HeadlessChrome taken out of the user agent. What it cannot take out so:
///   - the brands Chromium gives the page and every request (Sec-CH-UA):
///     "HeadlessChrome" in headless Chromium's shell, whatever user agent it
///     was given;
///   - its window: a headless browser draws the page in none, so its outer
///     size is 0 x 0 in every headless mode, while a person's desktop
///     browser showing the page has a window round it. Asked only of a page
///     shown (never a background tab's or a prerender's) and never of a
///     touch screen's or a phone's, whose web views may say 0.
/// A person's browser never says either (tests/test_tally_names.py holds a
/// person's every browser, the week's real visits' among them, to it).
export function headless(nav = navigator, win = window, doc = document) {
  const agent = String(nav?.userAgent || "");
  if (/HeadlessChrome|PhantomJS|SlimerJS|HtmlUnit/i.test(agent)) return true;
  const brands = nav?.userAgentData?.brands;
  if (Array.isArray(brands) && brands.some((one) => /headless/i.test(String(one?.brand || "")))) return true;
  const touch = Number(nav?.maxTouchPoints || 0) > 0 || /Mobi|Android|iPhone|iPad|iPod/.test(agent);
  return !touch && doc?.visibilityState === "visible" && doc?.prerendering !== true
    && win?.outerWidth === 0 && win?.outerHeight === 0 && Number(win?.innerWidth || 0) > 0;
}

// Once seen headless, this page stays so: a headless crawler's page is
// hidden as it is closed, and its one beacon went then (12-17).
let headlessSeen = false;
const headlessNow = () => {
  if (!headlessSeen && typeof navigator !== "undefined" && typeof window !== "undefined" && typeof document !== "undefined") {
    headlessSeen = headless();
  }
  return headlessSeen;
};
headlessNow();

// Time zones where a yes is asked first: Europe's, and the EU's islands and
// regions on other continents' clocks.
const ASKED_ZONES = new Set(["Atlantic/Canary", "Atlantic/Madeira", "Atlantic/Azores", "Atlantic/Reykjavik", "Atlantic/Faroe",
  "Atlantic/Jan_Mayen", "Arctic/Longyearbyen", "Africa/Ceuta", "America/Guadeloupe", "America/Martinique", "America/Cayenne",
  "America/St_Barthelemy", "America/Marigot", "Indian/Reunion", "Indian/Mayotte", "Asia/Nicosia", "Asia/Famagusta"]);
// A clock that names no place (UTC, GMT, Etc/GMT+1, none at all) could be
// anywhere, the EU too: a yes comes first there as well (inreview L4).
const NOWHERE = /^(?:Etc\/.*|UTC|UCT|GMT.*|Universal|Zulu|Greenwich)?$/;

/// Whether this browser's clock is one where a yes comes first.
export function asksFirst(zone = undefined) {
  if (zone === undefined) {
    try {
      zone = Intl.DateTimeFormat().resolvedOptions().timeZone || "";
    } catch {
      return true;
    }
  }
  zone = String(zone ?? "");
  return NOWHERE.test(zone) || zone.startsWith("Europe/") || ASKED_ZONES.has(zone);
}

/// Where this browser stands: "browser" (DNT or GPC), "off" (said no),
/// "check" (a driven browser that did not ask), "ask" (a yes is needed and
/// not given), "yes" (said yes) or "on" (counted, never asked).
export function countingState() {
  if (browserSaysNo()) return "browser";
  const said = kept(KEY);
  if (said === "no") return "off";
  // A driven browser, or a headless one, that did not ask: a check's, or a
  // crawler's that hides its name (headless).
  if ((navigator.webdriver === true || headlessNow()) && kept(CHECK) !== "1") return "check";
  if (said === "yes") return "yes";
  return asksFirst() ? "ask" : "on";
}

/// Whether a beacon may go now.
export const counting = () => ["yes", "on"].includes(countingState());

// The ask's × ("Ask me later", uxaudit12 #6): an answer for this visit. Not
// asked again in it (this tab's, or for VISIT_GAP in any tab: a visit is
// web/tally.js's, a tab's time here ended by 30 minutes away), asked again
// on one later visit at most, and closed on two visits never asked again
// (Settings › Privacy keeps the choice). Nothing is counted meanwhile.
// web/theme.js repeats laterHeld before the first frame, to hold the ask's
// room only where it will be shown: change one, change them.
const LATER = "brickworks.counting.later";
const AGAIN = "brickworks.counting.again";
const VISIT_GAP = 30 * 60 * 1000;

function laterKept() {
  try {
    const later = JSON.parse(localStorage.getItem(LATER) || "null");
    return later && typeof later === "object" ? later : null;
  } catch {
    return null;
  }
}

function tabKept(key) {
  try {
    return sessionStorage.getItem(key);
  } catch {
    return null;
  }
}

/// Whether a × holds the ask back now.
export function laterHeld(now = Date.now()) {
  const later = laterKept();
  if (!later) return false;
  if (Number(later.n) >= 2 || tabKept(LATER) === "1" || now - Number(later.at || 0) < VISIT_GAP) return true;
  // Asked again on one later visit, and that visit is over.
  return Boolean(later.again) && tabKept(AGAIN) !== "1" && now - Number(later.again) >= VISIT_GAP;
}

/// Whether the ask is shown now: a yes needed and not given, and no × holding it.
export const askNow = () => countingState() === "ask" && !laterHeld();

/// The ask shown: on the later visit after a ×, that visit noted as its one.
export function asked(now = Date.now()) {
  const later = laterKept();
  if (!later || Number(later.n) !== 1 || later.again) return;
  try {
    localStorage.setItem(LATER, JSON.stringify({ ...later, again: now }));
    sessionStorage.setItem(AGAIN, "1");
  } catch {
    // A browser that keeps nothing asks on its next visit too.
  }
}

/// The ask closed unanswered (its ×, Escape): later, as above.
export function askLater(now = Date.now()) {
  const later = laterKept();
  try {
    localStorage.setItem(LATER, JSON.stringify({ n: Number(later?.n || 0) + 1, at: now }));
    sessionStorage.setItem(LATER, "1");
  } catch {
    // A browser that keeps nothing asks again on its next page.
  }
}

/// A check's browser, whose beacons say so (web/tally.js): a driven one, or
/// one whose check asked to be counted (CHECK), which a person's never does.
/// The flows launch as a person's (tools/web/browser.mjs), navigator.webdriver
/// false, so a counted check is told by what it asked.
export const checking = () => navigator.webdriver === true || kept(CHECK) === "1";

/// The person's own choice, kept in this browser; told to the page's
/// counter at once (brickworks:counting).
export function setCounting(on) {
  try {
    localStorage.setItem(KEY, on ? "yes" : "no");
  } catch {
    // A browser that keeps nothing asks again on its next page.
  }
  dispatchEvent(new CustomEvent("brickworks:counting", { detail: { on: Boolean(on) } }));
}
