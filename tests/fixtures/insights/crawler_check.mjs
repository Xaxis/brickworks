// What tests/test_tally_names.py asks of the crawler rule (guestask, 12-18):
// web/counting.js crawler and headless, and api/_analytics.js tallyRoute's
// drop (crawlerRequest), over a person's every browser, the week's real
// beacons' user agents among them (week_agents.json, from Vercel's request
// logs of 12-11 to 12-18: the user agent alone, no address), and the shapes
// headless Chromium has, as measured on the box (12-18, Playwright's
// Chromium 153: its shell and its new headless mode, each with its user
// agent replaced by a person's, as 12-17's crawler's was).
//
//   node tests/fixtures/insights/crawler_check.mjs
//
// Prints one JSON object, each finding by name.
import { readFileSync } from "node:fs";

process.env.SUPABASE_URL = "https://db.check.invalid";
process.env.SUPABASE_SECRET_KEY = "check-secret";
const taken = [];
globalThis.fetch = async (input) => {
  const url = String(input);
  if (url.includes("/rest/v1/rpc/insights_take")) taken.push(url);
  return new Response("null", { status: 200, headers: { "content-type": "application/json" } });
};
const { crawler, headless } = await import("../../../web/counting.js");
const { crawlerRequest, tallyRoute } = await import("../../../api/_analytics.js");

const CRAWLER_UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36";
const shown = { visibilityState: "visible", prerendering: false };
const desk = { outerWidth: 1920, outerHeight: 1040, innerWidth: 1920, innerHeight: 940 };
const brands = (...names) => ({ brands: names.map(([brand, version]) => ({ brand, version })), platform: "" });

// A person's browsers, as their pages see them.
const PEOPLE = {
  chrome_windows: [{ userAgent: "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36",
    userAgentData: brands(["Google Chrome", "159"], ["Chromium", "159"], ["Not_A Brand", "24"]), maxTouchPoints: 0 }, desk, shown],
  edge_windows: [{ userAgent: "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36 Edg/159.0.0.0",
    userAgentData: brands(["Microsoft Edge", "159"], ["Chromium", "159"], ["Not_A Brand", "24"]), maxTouchPoints: 0 }, desk, shown],
  // The very user agent 12-17's crawler gave, in a person's Chrome on Linux.
  chrome_linux: [{ userAgent: CRAWLER_UA, userAgentData: brands(["Google Chrome", "159"], ["Chromium", "159"], ["Not_A Brand", "24"]),
    maxTouchPoints: 0 }, { outerWidth: 1366, outerHeight: 768, innerWidth: 1366, innerHeight: 657 }, shown],
  // A Linux distribution's own Chromium: no Google brand.
  chromium_linux: [{ userAgent: CRAWLER_UA, userAgentData: brands(["Chromium", "159"], ["Not_A Brand", "24"]), maxTouchPoints: 0 },
    { outerWidth: 1280, outerHeight: 1024, innerWidth: 1280, innerHeight: 913 }, shown],
  firefox_linux: [{ userAgent: "Mozilla/5.0 (X11; Linux x86_64; rv:146.0) Gecko/20100101 Firefox/146.0", maxTouchPoints: 0 }, desk, shown],
  safari_mac: [{ userAgent: "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.1 Safari/605.1.15",
    maxTouchPoints: 0 }, { outerWidth: 1512, outerHeight: 945, innerWidth: 1512, innerHeight: 840 }, shown],
  chrome_android: [{ userAgent: "Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36",
    userAgentData: brands(["Google Chrome", "159"], ["Chromium", "159"]), maxTouchPoints: 5 },
    { outerWidth: 412, outerHeight: 915, innerWidth: 412, innerHeight: 788 }, shown],
  // An app's web view (an in-app browser) that says no window size: a touch screen's, never asked.
  webview_android: [{ userAgent: "Mozilla/5.0 (Linux; Android 14; SM-S918B Build/UP1A; wv) AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 Chrome/159.0.0.0 Mobile Safari/537.36 [FBAN/EMA;FBLC/en_US]",
    userAgentData: brands(["Android WebView", "159"], ["Chromium", "159"]), maxTouchPoints: 5 },
    { outerWidth: 0, outerHeight: 0, innerWidth: 412, innerHeight: 800 }, shown],
  iphone: [{ userAgent: "Mozilla/5.0 (iPhone; CPU iPhone OS 26_1 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.1 Mobile/15E148 Safari/604.1",
    maxTouchPoints: 5 }, { outerWidth: 390, outerHeight: 844, innerWidth: 390, innerHeight: 664 }, shown],
  ipad: [{ userAgent: "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.1 Safari/605.1.15",
    maxTouchPoints: 5 }, { outerWidth: 0, outerHeight: 0, innerWidth: 820, innerHeight: 1100 }, shown],
  // A tab opened behind, and a page Chrome draws ahead of a click: never asked.
  background_tab: [{ userAgent: CRAWLER_UA, userAgentData: brands(["Google Chrome", "159"], ["Chromium", "159"]), maxTouchPoints: 0 },
    { outerWidth: 0, outerHeight: 0, innerWidth: 1280, innerHeight: 800 }, { visibilityState: "hidden", prerendering: false }],
  prerendered: [{ userAgent: CRAWLER_UA, userAgentData: brands(["Google Chrome", "159"], ["Chromium", "159"]), maxTouchPoints: 0 },
    { outerWidth: 0, outerHeight: 0, innerWidth: 1280, innerHeight: 800 }, { visibilityState: "visible", prerendering: true }],
};

// Headless Chromium as measured (scratch headless_signals.mjs, 12-18): the
// shell, given a person's user agent by Playwright's context or by
// --user-agent; the full browser's new headless mode, so given, with and
// without navigator.webdriver; and untouched.
const frameless = { outerWidth: 0, outerHeight: 0, innerWidth: 1280, innerHeight: 720 };
const SHELL = brands(["HeadlessChrome", "153"], ["Not_A Brand", "8"], ["Chromium", "153"]);
const NEW = brands(["Chromium", "153"], ["Not_A Brand", "8"]);
const HEADLESS = {
  shell_context_ua: [{ userAgent: CRAWLER_UA, userAgentData: SHELL, maxTouchPoints: 0 }, frameless, shown,
    "\"HeadlessChrome\";v=\"153\", \"Not_A Brand\";v=\"8\", \"Chromium\";v=\"153\""],
  shell_switch_ua: [{ userAgent: CRAWLER_UA, userAgentData: SHELL, maxTouchPoints: 0 }, frameless, shown,
    "\"HeadlessChrome\";v=\"153\", \"Not_A Brand\";v=\"8\", \"Chromium\";v=\"153\""],
  new_context_ua: [{ userAgent: CRAWLER_UA, userAgentData: NEW, maxTouchPoints: 0 }, frameless, shown,
    "\"Chromium\";v=\"153\", \"Not_A Brand\";v=\"8\""],
  new_switch_ua_not_driven: [{ userAgent: CRAWLER_UA, userAgentData: NEW, maxTouchPoints: 0, webdriver: false }, frameless, shown,
    "\"Chromium\";v=\"153\", \"Not_A Brand\";v=\"8\""],
  new_untouched: [{ userAgent: "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/153.0.0.0 Safari/537.36",
    userAgentData: NEW, maxTouchPoints: 0 }, frameless, shown, "\"Chromium\";v=\"153\", \"Not_A Brand\";v=\"8\""],
};

/// The brands a person's browser of [agent] sends with a request (Sec-CH-UA):
/// Chromium's alone say them.
function personsBrands(agent) {
  const chrome = /Chrome\/(\d+)/.exec(agent);
  if (!chrome || /Firefox|FxiOS/.test(agent)) return "";
  const major = chrome[1];
  const name = /Edg\//.test(agent) ? "Microsoft Edge" : /OPR\//.test(agent) ? "Opera" : /SamsungBrowser/.test(agent)
    ? "Samsung Internet" : "Google Chrome";
  return `"${name}";v="${major}", "Chromium";v="${major}", "Not_A Brand";v="24"`;
}

const out = { people: {}, headless: {}, week: {}, route: {} };
for (const [name, [nav, win, doc]] of Object.entries(PEOPLE)) {
  const hints = nav.userAgentData ? nav.userAgentData.brands.map((one) => `"${one.brand}";v="${one.version}"`).join(", ") : "";
  out.people[name] = { crawler: crawler(nav.userAgent), headless: headless(nav, win, doc),
    request: crawlerRequest({ "user-agent": nav.userAgent, "sec-ch-ua": hints }) };
}
for (const [name, [nav, win, doc, hints]] of Object.entries(HEADLESS)) {
  out.headless[name] = { crawler: crawler(nav.userAgent), headless: headless(nav, win, doc),
    request: crawlerRequest({ "user-agent": nav.userAgent, "sec-ch-ua": hints }) };
}

// The week's beacons' user agents, each as a person's browser would send it.
const week = JSON.parse(readFileSync(new URL("./week_agents.json", import.meta.url), "utf8"));
out.week.agents = week.agents.length;
out.week.beacons = week.agents.reduce((sum, one) => sum + one.beacons, 0);
out.week.named = week.agents.filter((one) => crawler(one.agent)).map((one) => one.agent);
out.week.refused = week.agents.filter((one) => crawlerRequest({ "user-agent": one.agent, "sec-ch-ua": personsBrands(one.agent) }))
  .map((one) => one.agent);
// And what among them was no person's: a check's headless browser, a script, Meta's crawler.
out.week.not_people = week.not_people.length;
out.week.let_through = week.not_people.filter((one) => !crawlerRequest({ "user-agent": one.agent })).map((one) => one.agent);

// The route itself: what reaches insights_take.
let n = 0;
async function beacon(headers, more = {}) {
  n += 1;
  const before = taken.length;
  const body = { v: `crawl${String(n).padStart(11, "0")}`, about: { landing: "/library/set/:n", channel: "direct", device: "desktop",
    browser: "chrome", os: "linux", lang: "de" }, e: [["site", "view", "/library/set/:n", 1]], seen: [], seconds: 1, first: true, ...more };
  let status = 0;
  const response = { setHeader() {}, status(code) { status = code; return this; }, end() { return this; }, json() { return this; } };
  await tallyRoute({ method: "POST", headers: { "content-type": "application/json", ...headers }, body: JSON.stringify(body) }, response);
  return { status, kept: taken.length > before };
}
out.route.person = await beacon({ "user-agent": CRAWLER_UA, "sec-ch-ua": personsBrands(CRAWLER_UA) });
out.route.person_firefox = await beacon({ "user-agent": "Mozilla/5.0 (X11; Linux x86_64; rv:146.0) Gecko/20100101 Firefox/146.0" });
out.route.googlebot = await beacon({ "user-agent": "Mozilla/5.0 AppleWebKit/537.36 (KHTML, like Gecko; compatible; Googlebot/2.1; +http://www.google.com/bot.html) Chrome/159.0.0.0 Safari/537.36" });
out.route.headless_named = await beacon({ "user-agent": HEADLESS.new_untouched[0].userAgent });
out.route.shell_hiding = await beacon({ "user-agent": CRAWLER_UA, "sec-ch-ua": HEADLESS.shell_context_ua[3] });
out.route.check_asked = await beacon({ "user-agent": HEADLESS.new_untouched[0].userAgent }, { check: true });
console.log(JSON.stringify(out));
