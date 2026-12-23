// A press on the site's pages counted, as a person presses (sitepress,
// 2026-12-23): a set's page is the second landing from search, and none of
// what its visitors pressed was known.
//
//   node tools/web/sitepress_flow.mjs [--port=17820] [--out=DIR] [--only=desk-en,phone-de,...]
//
// No deployment and no database: a local relay of its own on --port, the
// site as tools/web/design_stand_in.mjs answers it (the pages of web/, a
// set's page and the steps' made by this checkout's api/, every other API
// call the stand-in's), with the counter's own route, api/_analytics.js
// tallyRoute, run for real, and its database call (rpc/insights_take)
// kept in this process: the rows it would have written are what is read.
// A link off the site (lego.com, Rebrickable, BrickLink) is answered here
// too, so nothing leaves the box. Never .env: nothing here needs it.
//
// A person's browser, counted (browser.mjs launch counted: its beacons
// say check), on an American clock (asked nothing first), at a desk
// (1280 x 900, a mouse and keys) and on a phone (390 x 844, a finger), in
// English and in German. On each, one tab, one visit:
//   a set's page LDraw modelled (6080-1): View in 3D, Build it, Step by
//     step, I have it, I want it (Space at a desk), More and in it Add to a
//     list, Make your own version, Open its parts in the studio; Ask the
//     builders; Add to a BrickLink wanted list; More lists and its
//     Rebrickable CSV; the building instructions on lego.com and on
//     Rebrickable (a middle click at a desk), each opening a tab of its own;
//     Sets in its crumbs (Enter at a desk);
//   a set it did not model (75276-1, "lego 75276 instructions"): Open its
//     parts in the studio, pressed before the counter has loaded (it is held
//     back 15 s), so carried in the tab to the next page's counter;
//   the home: Open the studio, See the gallery, the feed's See the gallery
//     (signed out it has no tabs), the Sets
//     card, the top bar's Gallery (on a phone Menu, then its Gallery), its
//     Open the studio, and a post's title;
// and each press is in the rows the API kept for that visit as site press
// <name>, as many times as it was pressed (never twice for a finger's
// pointerdown and click), the links off the site as out_lego,
// out_rebrickable and out_bricklink.
//
// At a desk in English too: a press alone sends nothing (no beacon for 16 s
// after the page's first, three presses made), the next leave carries it;
// and a navigation is not held up: Sets in the crumbs, the next page's
// start after the press, counted and with counting off (a browser that said
// No: nothing is heard), three each, medians side by side.
//
// Pictures of each first screen in DIR. Exits 1 on any FAIL.
import http from "node:http";
import { mkdirSync, writeFileSync } from "node:fs";
import path from "node:path";
import { launch } from "./browser.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const port = Number(args.port || 17820);
const out = path.resolve(String(args.out || "shots/sitepress"));
const only = args.only ? String(args.only).split(",") : null;
mkdirSync(out, { recursive: true });
const root = path.resolve(path.dirname(new URL(import.meta.url).pathname), "../..");
const site = `http://127.0.0.1:${port}`;
// The stand-in makes its pages for this origin (read as it is imported).
process.env.STAND_IN_ORIGIN = site;
const S = await import("./design_stand_in.mjs");
const { tallyRoute } = await import("../../api/_analytics.js");
const web = path.join(root, "web");
const api = path.join(root, "api");

let failures = 0;
const pass = (what) => console.log(`  ok    ${what}`);
const fail = (what) => { failures += 1; console.log(`  FAIL  ${what}`); };
const check = (ok, what) => (ok ? pass(what) : fail(what));
const sleep = (ms) => new Promise((done) => setTimeout(done, ms));

// ---------------------------------------------------------------------------
// The relay.

// Its first page made puts the stand-in's database in (design_stand_in
// standIn); the counter's call to it is kept here, over that.
await S.serverPage(api, "/library/set/6080-1");
const takes = [];
const beacons = [];
const through = globalThis.fetch;
globalThis.fetch = async (input, init = {}) => {
  const asked = typeof input === "string" || input instanceof URL ? String(input) : input.url;
  if (asked === `${S.DB}/rest/v1/rpc/insights_take`) {
    takes.push({ at: Date.now(), ...JSON.parse(String(init.body || "{}")) });
    return new Response("null", { status: 200, headers: { "content-type": "application/json" } });
  }
  return through(input, init);
};

// The server's pages, as serveSite routes them.
const SERVER = (p, q) => /^\/(m|u|c|library|(?:de|fr|es)\/(?:library|m|u|c)|sitemaps)\//.test(p)
  || /^\/((?:de|fr|es)\/)?talk(?:\/(?:new|b\/[a-z]+))?\/?$/.test(p)
  || (/^\/((?:de|fr|es)\/)?challenge\/?$/.test(p) && /^[1-9][0-9]{0,15}$/.test(q.get("id") || ""));
// The studio, which this relay has none of: a page with nothing in it.
const STUDIO = "<!doctype html><html lang=\"en\"><title>The studio (stand-in)</title><p>The studio.</p></html>";
let addresses = 0;

function shim() {
  return {
    statusCode: 200, headers: {}, body: "",
    status(code) { this.statusCode = code; return this; },
    setHeader(name, value) { this.headers[String(name).toLowerCase()] = value; return this; },
    json(value) { this.headers["content-type"] = "application/json"; this.body = JSON.stringify(value); return this; },
    end(text) { this.body = text ?? ""; return this; },
  };
}

const server = http.createServer(async (incoming, outgoing) => {
  const url = new URL(incoming.url, site);
  const chunks = [];
  for await (const chunk of incoming) chunks.push(chunk);
  const text = Buffer.concat(chunks).toString("utf8");
  const answer = (status, type, body, headers = {}) => {
    outgoing.writeHead(status, { "content-type": type, "cache-control": "no-store", ...headers });
    outgoing.end(body);
  };
  try {
    if (url.pathname === "/api/plans" && url.searchParams.get("op") === "tally") {
      // Each beacon from an address of its own: the counter's limit of
      // beacons an address (clientMay) is not what this proves.
      addresses += 1;
      const request = { method: incoming.method, query: Object.fromEntries(url.searchParams), body: text,
        headers: { ...incoming.headers, "x-real-ip": `10.77.${(addresses >> 8) & 255}.${addresses & 255}` } };
      const response = shim();
      await tallyRoute(request, response);
      beacons.push({ at: Date.now(), status: response.statusCode, bytes: text.length, v: (/"v":"([a-z0-9]{16})"/.exec(text) || [])[1] });
      return answer(response.statusCode, "text/plain", String(response.body || ""));
    }
    if (/^\/app(?:\/|$)/.test(url.pathname)) return answer(200, "text/html; charset=utf-8", STUDIO);
    if (S.isPicture(url)) {
      const id = /^\/(?:m|library\/set)\/([A-Za-z0-9][A-Za-z0-9.-]*?)(?:\/v\/\d+)?(?:\.cutout)?\.(?:png|webp|jpg)$/.exec(url.pathname)?.[1] || "";
      return answer(200, "image/webp", S.pictureOf(id));
    }
    if (url.pathname.startsWith("/api/")) {
      let body;
      try {
        body = text ? JSON.parse(text) : undefined;
      } catch {
        body = undefined;
      }
      const said = S.apiAnswer({ url, method: incoming.method, body, state: { signedIn: false } });
      if (!said) return answer(404, "application/json", "{}");
      return answer(said.status, "application/json", JSON.stringify(said.json));
    }
    if (SERVER(url.pathname, url.searchParams)) {
      const made = await S.serverPage(api, url.pathname + url.search);
      const policy = made.headers?.["content-security-policy"];
      return answer(made.status, made.headers?.["content-type"] || "text/html; charset=utf-8", made.bytes ?? made.html,
        policy ? { "content-security-policy": policy } : {});
    }
    const file = S.staticFile(web, url.pathname);
    return answer(file.status, file.type, file.body);
  } catch (trouble) {
    return answer(500, "text/plain", String(trouble?.stack || trouble));
  }
});
await new Promise((ready) => server.listen(port, "127.0.0.1", ready));
console.log(`sitepress: the site on ${site} (stand-in API and database)`);

// ---------------------------------------------------------------------------
// The browser.

const browser = await launch({ signedOut: true, counted: true });
const AWAY = "<!doctype html><title>Away</title><p>Another site.</p>";

/// One tab's context: [phone] a finger at 390 x 844, else a desk; [no]
/// counting told No (nothing heard). Every other site is answered here.
async function contextOf({ phone = false, no = false } = {}) {
  const context = await browser.newContext({
    ...(phone ? { viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true }
      : { viewport: { width: 1280, height: 900 } }),
    timezoneId: "America/Chicago", locale: "en-US", serviceWorkers: "block", acceptDownloads: true,
  });
  await context.route((address) => !address.href.startsWith(site),
    (route) => route.fulfill({ status: 200, contentType: "text/html", body: AWAY }));
  // When each press's click reached the window, and each page's start, in
  // the tab's own time (epoch ms), to time a navigation from the press.
  await context.addInitScript(([told]) => {
    if (told) {
      try { localStorage.setItem("brickworks.counting", "no"); } catch { /* none kept */ }
    }
    addEventListener("click", (event) => {
      try { sessionStorage.setItem("sitepress.pressed", String(performance.timeOrigin + event.timeStamp)); } catch { /* none */ }
    }, { capture: true });
  }, [no]);
  return context;
}

const until = (page, test, what, ms = 30000) => page.waitForFunction(test, null, { timeout: ms })
  .catch(() => { throw new Error(`${what} never came`); });

/// [act] given [ms] to end, else a step that stalled, named [what]: the
/// context's run stops there and says so (two runs sat 15 and 30 minutes
/// on a phone's step with the page idle).
function within(ms, what, act) {
  let timer = null;
  return Promise.race([act().finally(() => clearTimeout(timer)),
    new Promise((_, refuse) => { timer = setTimeout(() => refuse(new Error(`${what} did not end in ${ms / 1000} s`)), ms); })]);
}

/// [at] opened in [page], its counter running ([early]: the counter held
/// back 15 s, pressed before it loads).
async function open(page, at, options = {}) {
  return within(120000, `opening ${at}`, () => opening(page, at, options));
}

async function opening(page, at, { early = false } = {}) {
  if (early) await page.route(/\/tally\.js(?:\?|$)/, async (route) => { await sleep(15000); await route.fallback(); }, { times: 1 });
  await page.goto(`${site}${at}`, { waitUntil: early ? "domcontentloaded" : "load" });
  if (early) await until(page, () => Array.isArray(window.brickworksPresses), "web/follow.js hearing presses");
  else await until(page, () => window.brickworksTallying === true && window.brickworksPresses && !Array.isArray(window.brickworksPresses),
    `the counter on ${at}`);
}

/// A press of [selector] on [page] by [how] (pointer, finger, enter, space,
/// middle), counted in [expected] as [name]; [goes] it navigates, [pops] it
/// opens a tab of its own (closed), [downloads] a file.
async function press(page, expected, name, selector, options = {}) {
  console.log(`  ..    ${name}`);
  return within(120000, `the press of ${name}`, () => pressing(page, expected, name, selector, options));
}

async function pressing(page, expected, name, selector, { how = "pointer", goes = false, pops = false, downloads = false } = {}) {
  const target = page.locator(selector).first();
  try {
    await target.waitFor({ state: "visible", timeout: 15000 });
  } catch {
    fail(`${name}: ${selector} is not there to press on ${page.url().replace(site, "")}`);
    return false;
  }
  await target.scrollIntoViewIfNeeded();
  const before = page.url();
  const waits = [];
  if (goes) waits.push(page.waitForURL((now) => now.href !== before, { timeout: 20000, waitUntil: "commit" }).then(() => true, () => false));
  // The tab it opened is left to the context's close: closing it at once
  // could wait for ever on a phone's.
  if (pops) waits.push(page.context().waitForEvent("page", { timeout: 15000 }).then(() => true, () => false));
  if (downloads) waits.push(page.waitForEvent("download", { timeout: 15000 }).catch(() => null));
  const act = how === "finger" ? target.tap()
    : how === "enter" ? target.focus().then(() => page.keyboard.press("Enter"))
      : how === "space" ? target.focus().then(() => page.keyboard.press(" "))
        : how === "middle" ? target.click({ button: "middle" })
          : target.click();
  try {
    await act;
  } catch (trouble) {
    fail(`${name}: the ${how} press did not land: ${String(trouble?.message || trouble).split("\n")[0]}`);
    await page.screenshot({ path: path.join(out, `stuck-${name}.png`) }).catch(() => {});
    return false;
  }
  const [went] = await Promise.all(waits);
  if (goes && !went) fail(`${name}: pressed, and the page did not go on (${page.url().replace(site, "")})`);
  expected.set(name, (expected.get(name) || 0) + 1);
  return true;
}

/// Every row the API kept for visit [v]: {"site|press|name": n}.
function rowsOf(v) {
  const rows = new Map();
  for (const take of takes.filter((one) => one.p_visit === v)) {
    for (const [surface, kind, name, n] of take.p_events || []) {
      const key = `${surface}|${kind}|${name}`;
      rows.set(key, (rows.get(key) || 0) + n);
    }
  }
  return rows;
}

const CASES = [
  { label: "desk-en", phone: false, lang: "" },
  { label: "phone-en", phone: true, lang: "" },
  { label: "desk-de", phone: false, lang: "de" },
  { label: "phone-de", phone: true, lang: "de" },
].filter((one) => !only || only.includes(one.label));

const timings = { on: [], off: [] };

/// The time from a press to the next page's start, read on that page.
const navigationMs = (page) => page.evaluate(() => performance.timeOrigin - Number(sessionStorage.getItem("sitepress.pressed")));

for (const { label, phone, lang } of CASES) {
  console.log(`\n${label}`);
  const at = lang ? `/${lang}` : "";
  const context = await contextOf({ phone });
  const page = await context.newPage();
  // A press waits for its control at most this long, never for ever (an
  // action's own default): a run once sat 15 minutes on one tap.
  page.setDefaultTimeout(45000);
  const errors = [];
  page.on("pageerror", (error) => errors.push(String(error.message || error).slice(0, 200)));
  const expected = new Map();
  const finger = phone ? "finger" : "pointer";
  const set = `${at}/library/set/6080-1`;
  const plain = `${at}/library/set/75276-1`;
  const home = at || "/";
  try {
    await open(page, set);
    await page.screenshot({ path: path.join(out, `${label}-set.png`) });
    const v = await page.evaluate(() => JSON.parse(sessionStorage.getItem("brickworks.visit") || "null")?.id || "");
    check(/^[a-z0-9]{16}$/.test(v), `a visit: ${v}`);
    if (label === "desk-en") {
      // The page's first beacon (15 s), then three presses that go nowhere:
      // no beacon of their own in the 16 s after.
      await page.waitForTimeout(16000);
      check(beacons.some((one) => one.v === v), "the page's own first beacon went at 15 s");
      const quietFrom = Date.now();
      await press(page, expected, "set_group_kind", '[data-press="set_group_kind"]');
      await press(page, expected, "set_tab_asks", '[data-press="set_tab_asks"]');
      await press(page, expected, "set_tab_parts", '[data-press="set_tab_parts"]');
      await page.waitForTimeout(16000);
      const sent = beacons.filter((one) => one.v === v && one.at >= quietFrom).length;
      check(sent === 0, `three presses alone sent no beacon in 16 s (${sent} sent)`);
    }
    await press(page, expected, "set_view_3d", '[data-press="set_view_3d"]', { how: finger });
    await open(page, set);
    await press(page, expected, "set_build_it", '[data-press="set_build_it"]', { how: finger, goes: true });
    await open(page, set);
    await press(page, expected, "set_steps", '[data-press="set_steps"]', { how: finger, goes: true });
    await open(page, set);
    await press(page, expected, "set_have", '[data-press="set_have"]', { how: finger });
    await open(page, set);
    await press(page, expected, "set_want", '[data-press="set_want"]', { how: phone ? "finger" : "space" });
    await open(page, set);
    await press(page, expected, "set_more", '[data-press="set_more"]', { how: finger });
    await press(page, expected, "set_add_list", '[data-press="set_add_list"]', { how: finger });
    await open(page, set);
    await press(page, expected, "set_more", '[data-press="set_more"]', { how: finger });
    await press(page, expected, "set_own_version", '[data-press="set_own_version"]', { how: finger, goes: true });
    await open(page, set);
    await press(page, expected, "set_more", '[data-press="set_more"]', { how: finger });
    await press(page, expected, "set_open_parts", '[data-press="set_open_parts"]', { how: finger, goes: true });
    await open(page, set);
    await press(page, expected, "parts_bricklink_wanted", '[data-press="parts_bricklink_wanted"]', { how: finger, pops: true });
    await open(page, set);
    await press(page, expected, "parts_more_lists", '[data-press="parts_more_lists"]', { how: finger });
    await press(page, expected, "parts_csv", '[data-press="parts_csv"]', { how: finger, downloads: true });
    await open(page, set);
    await press(page, expected, "out_lego", '.set-instructions a[data-instructions="lego"]', { how: finger, pops: true });
    await open(page, set);
    await press(page, expected, "out_rebrickable", '.set-instructions a[data-instructions="rebrickable"]',
      { how: phone ? "finger" : "middle", pops: true });
    for (let round = 0; round < (label === "desk-en" ? 3 : 1); round += 1) {
      await open(page, set);
      await press(page, expected, "set_crumb_sets", '[data-press="set_crumb_sets"]', { how: phone ? "finger" : "enter", goes: true });
      await page.waitForLoadState("load");
      if (label === "desk-en") timings.on.push(await navigationMs(page));
    }
    // "lego 75276 instructions": a set nobody modelled, pressed before the
    // counter is there, carried to the next page's.
    await open(page, plain, { early: true });
    const early = await page.evaluate(() => window.brickworksTallying === true);
    check(!early, "the counter is not there yet when its parts are pressed");
    await press(page, expected, "set_open_parts", '[data-press="set_open_parts"]', { how: finger, goes: true });
    await open(page, plain);
    await page.screenshot({ path: path.join(out, `${label}-plain.png`) });
    // The home.
    await open(page, home);
    await page.screenshot({ path: path.join(out, `${label}-home.png`) });
    await press(page, expected, "home_studio", '[data-press="home_studio"]', { how: finger, goes: true });
    await open(page, home);
    await press(page, expected, "home_gallery", '[data-press="home_gallery"]', { how: finger, goes: true });
    await open(page, home);
    // Signed out the feed has no tabs: its See the gallery beside them.
    await press(page, expected, "home_feed_all", '[data-press="home_feed_all"]', { how: finger, goes: true });
    await open(page, home);
    await press(page, expected, "home_card_sets", '[data-press="home_card_sets"]', { how: finger, goes: true });
    await open(page, home);
    if (phone) {
      await press(page, expected, "top_menu", '.site-head [data-press="top_menu"]', { how: finger });
      await press(page, expected, "menu_gallery", '.site-head [data-press="menu_gallery"]', { how: finger, goes: true });
    } else {
      await press(page, expected, "top_gallery", '.site-head [data-press="top_gallery"]', { how: finger, goes: true });
    }
    await open(page, home);
    await press(page, expected, "top_studio", '.site-head [data-press="top_studio"]', { how: finger, goes: true });
    await open(page, home);
    await press(page, expected, "post_title", '#stream [data-press="post_title"]', { how: finger, goes: true });
    // The last page left: its leave beacon carries what is still held.
    await open(page, home);
    await page.goto("about:blank");
    await sleep(1500);
    const rows = rowsOf(v);
    for (const [name, n] of expected) {
      const got = rows.get(`site|press|${name}`) || 0;
      check(got === n, `${name}: pressed ${n}, the API kept ${got}`);
    }
    const presses = [...rows.keys()].filter((key) => key.startsWith("site|press|"));
    const extra = presses.filter((key) => !expected.has(key.split("|")[2]));
    check(!extra.length, `no press kept that was not made${extra.length ? `: ${extra.join(", ")}` : ""}`);
    check(rows.has("site|view|/library/set/:n") && rows.has("site|view|/"), "its views kept beside them (/library/set/:n, /)");
    const last = takes.filter((one) => one.p_visit === v).map((one) => one.p_about?.last).filter(Boolean);
    check(last.some((one) => /^press:/.test(one)), `a beacon's last act a press (${[...new Set(last)].slice(-3).join(", ")})`);
    check(!errors.length, `no page error${errors.length ? `: ${errors.slice(0, 3).join(" | ")}` : ""}`);
  } catch (trouble) {
    fail(`${label}: ${String(trouble?.message || trouble).split("\n")[0]}`);
    await within(60000, "its picture", () => page.screenshot({ path: path.join(out, `${label}-stopped.png`) })).catch(() => {});
  }
  await within(60000, `closing ${label}`, () => context.close()).catch((trouble) => fail(String(trouble.message)));
}

// A navigation is not held up: the same press with counting off.
if (!only || only.includes("desk-en")) {
  console.log("\ncounting off (a browser that said No)");
  const context = await contextOf({ no: true });
  const page = await context.newPage();
  for (let round = 0; round < 3; round += 1) {
    await page.goto(`${site}/library/set/6080-1`, { waitUntil: "load" });
    await sleep(1500);
    const heard = await page.evaluate(() => window.brickworksPresses === undefined && !window.brickworksTallying);
    if (round === 0) check(heard, "nothing hears a press, and no counter loads");
    await Promise.all([page.waitForURL(/\/library$/, { timeout: 20000 }), page.locator('[data-press="set_crumb_sets"]').first().focus()
      .then(() => page.keyboard.press("Enter"))]);
    await page.waitForLoadState("load");
    timings.off.push(await navigationMs(page));
  }
  await context.close();
  const median = (list) => [...list].sort((a, b) => a - b)[Math.floor(list.length / 2)];
  const on = median(timings.on);
  const off = median(timings.off);
  console.log(`  press to the next page's start: counted ${timings.on.map(Math.round).join(", ")} ms, `
    + `off ${timings.off.map(Math.round).join(", ")} ms`);
  check(Number.isFinite(on) && Number.isFinite(off) && on <= off + 50, `a navigation is not held up by the count (median ${Math.round(on)} ms against ${Math.round(off)} ms)`);
}

writeFileSync(path.join(out, "rows.json"), JSON.stringify({ takes, beacons }, null, 1));
await browser.close();
server.close();
console.log(failures ? `\nsitepress: ${failures} FAIL` : "\nsitepress: all ok");
process.exit(failures ? 1 : 0);
