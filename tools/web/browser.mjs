// The one way a browser is started here: drawing in software, on SwiftShader.
//
// Never on the GPU. This box's GPU is leased one job at a time, because two
// amdgpu hangs that took the desktop down both began with several programs on
// it at once, one of them headless Chromium on Vulkan. Two of these scripts
// asked for SwiftShader and five took Playwright's default, so whether a
// deploy's landing check stayed off the GPU was up to Playwright.
//
// And signed in. Everyone who uses Brickworks signs in (2026-10-11), and the
// app shows nothing but the sign-in screen until they have, so every flow
// here that drives the app would otherwise drive that screen. Each context
// this browser opens starts as a returning visitor's: a session of the test
// account, minted on the test side (session.mjs) and put where the app keeps
// one. Needs .env sourced; without it the pages start signed out and say
// so. launch({ signedOut: true }) for a flow about signing in itself, and
// launch({ ownAccount: true }) for one that spends what an account may do
// in an hour or a day, such as publishing: its pages are signed in as an
// account of the run's own, deleted when the run ends (session.mjs).
//
// And as a person's browser (personmode, 12-12): navigator.webdriver false,
// so every page sees what a person's sees, and the site's counting told No
// (brickworks.counting), so nothing a check does is counted. The studio read
// navigator.webdriver and gave every check a start no person gets, and the
// owner's crash was in the one no check had. A flow about something other
// than the studio's start asks for the quiet one by name, launch({ quiet:
// true }) (Main.quiet_check: the example car, no first screen, the late code
// waited for, nothing kept by a name, dark under System; a model page's 3D
// left to the flow); an address with ?start in it still gets the person's.
// launch({ counted: true }) for a flow that proves the counting itself (its
// beacons say check, as it asks), launch({ driven: true }) for one that
// proves a driven browser is never counted.
// And never on the live site unless the command line says --live
// (live_guard.mjs): first, so its refusal comes before anything is made.
import { isLive, LIVE_RULES, refusal } from "./live_guard.mjs";
import { steadyShots } from "./steady_shots.mjs";
import { madeTouch } from "./fingers.mjs";
import { pageRoute } from "./page_routes.mjs";
// Every browser any script here starts reads the parts bucket from this
// machine's copy (storage_mirror.mjs), each object from Supabase at most once.
import "./storage_mirror.mjs";
import { chromium, webkit } from "playwright";
import { canSignIn, endOwnAccount, ownAccount, signInContext, TEST_EMAIL } from "./session.mjs";

/// Every browser here starts with these (direct launches too), so the live
/// site's hosts resolve to nothing in it without --live (live_guard.mjs).
export const SOFTWARE = [
  "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
  ...(LIVE_RULES.length ? [`--host-resolver-rules=${LIVE_RULES.join(", ")}`] : []),
];

/// [args] with every --host-resolver-rules in one: Chromium keeps only the
/// last it is given, so NO_PROVIDERS after SOFTWARE's would let the live site
/// resolve again, and a flow's own (sitehair_flow's) dropped NO_PROVIDERS.
export function oneResolverRule(args) {
  const SWITCH = "--host-resolver-rules=";
  const rules = args.filter((a) => a.startsWith(SWITCH)).flatMap((a) => a.slice(SWITCH.length).split(",")).map((r) => r.trim()).filter(Boolean);
  const rest = args.filter((a) => !a.startsWith(SWITCH));
  return rules.length ? [...rest, `${SWITCH}${[...new Set(rules)].join(", ")}`] : rest;
}

/// Google's and GitHub's sign-in pages never answer a check: their hosts
/// resolve to nothing in the flows' Chromium, so a sign-in that escapes the
/// relay's stand-in (tools/web/ways_stand_in.mjs) fails on this machine and
/// never reaches a real provider (signin5, signreview2 SR4: ways_flow's runs
/// reached the real accounts.google.com, since Playwright routes no hop of
/// a redirect it already follows).
export const NO_PROVIDERS = ["--host-resolver-rules=MAP accounts.google.com ~NOTFOUND, MAP github.com ~NOTFOUND"];

/// WebKit's environment, drawing in software too: Mesa's llvmpipe, never
/// the GPU (phonetruth, 2026-11-18). Playwright's WebKit on Linux is WPE,
/// whose WebGL is Mesa's; asked for software, it opens no render node.
export const WEBKIT_SOFTWARE = { LIBGL_ALWAYS_SOFTWARE: "1", GALLIUM_DRIVER: "llvmpipe" };

// How long a page has for the app to come up and show its controls: five
// minutes, which a fresh page of the web build drawn in software needs on a
// loaded machine (arrival_check, fit_check).
export const START_MS = 5 * 60 * 1000;

let warned = false;

async function signedIn(context, email) {
  if (!canSignIn()) {
    if (!warned) {
      warned = true;
      console.log("  (not signed in: no Supabase keys in the environment — "
        + "`set -a; . ./.env; set +a` — so the app will show its sign-in screen)");
    }
    return context;
  }
  try {
    await signInContext(context, email);
  } catch (trouble) {
    console.log(`  (could not sign ${email} in: ${trouble.message})`);
  }
  return context;
}

// BW_RATIO=2 draws every page a flow opens at that device pixel ratio,
// unless the flow chooses one itself: how the site's pictures of the app
// are taken, so they stay sharp on a high-density screen.
const RATIO = Number(process.env.BW_RATIO || 0);
const withRatio = (options = {}) =>
  RATIO > 0 && options.deviceScaleFactor === undefined ? { ...options, deviceScaleFactor: RATIO } : options;

/// The visit counter (Overlook) answered from here in a check, not from its
/// own server: the server answers a burst of loads from one address with a
/// 403 that carries no Cross-Origin-Resource-Policy, which the site's
/// isolation then blocks and the page logs, so site_check failed m35 on
/// its 21st page (2026-10-16). A check is not a visit; site_check loads the
/// real one once, on purpose ({ realCounter: true }). Only its requests are
// stopped (page_routes.mjs): a Playwright route held every request of the
// page to the end of the task that asked for it.
const COUNTER = "https://overlook.technology/*";

/// A preview's protection lets a page in by the bypass header its context
/// sends, but a service worker's script is fetched without that header, so
/// sw.js was sent to Vercel's sign-in and every page logged "The script
/// resource is behind a redirect, which is disallowed" (homescreen's push.js
/// registers it on every page: rel-m319's site check, 80 FAILs, 2026-11-23).
/// So the context also takes Vercel's bypass cookie, which that fetch does
/// carry: asked for once per origin, through the context's own request API
/// (it shares the context's cookies), before its first page goes there.
/// The key is the context's header, or else BW_BYPASS, which every flow is
/// run with: oc_flow and others route the header onto their own site's
/// requests only, so that orangecheck's window is never sent it, and their
/// pages went to Vercel's login once the worker fetched them (rel-m319's oc,
/// 2026-11-23). Asked for only on Brickworks' own preview hosts, so the key
/// never reaches another site, whichever way a flow was given it.
const OWN_PREVIEW = /^brickworks-[a-z0-9-]+\.vercel\.app$/;
export function bypassCookie(context, headers) {
  const key = (headers && headers["x-vercel-protection-bypass"]) || process.env.BW_BYPASS || "";
  if (!key) return context;
  const asked = new Map();
  const ask = (url) => {
    let where;
    try { where = new URL(String(url)); } catch { return null; }
    if (where.protocol !== "https:" || !OWN_PREVIEW.test(where.hostname)) return null;
    const origin = where.origin;
    if (!asked.has(origin)) {
      const at = `${origin}/sw.js?x-vercel-protection-bypass=${encodeURIComponent(key)}&x-vercel-set-bypass-cookie=true`;
      asked.set(origin, context.request.get(at, { failOnStatusCode: false, timeout: 60000 }).catch(() => null));
    }
    return asked.get(origin);
  };
  const wrap = (page) => {
    const goto = page.goto.bind(page);
    page.goto = async (url, options) => { await ask(url); return goto(url, options); };
  };
  // A persistent context opens with its first page already there.
  for (const page of context.pages()) wrap(page);
  context.on("page", wrap);
  return context;
}

export async function quietCounter(context) {
  return pageRoute(context, [COUNTER], () => ({ status: 200, body: "",
    headers: { "content-type": "application/javascript", "cross-origin-resource-policy": "cross-origin",
      "access-control-allow-origin": "*" } }));
}

/// Every picture on the page loaded and decoded, hidden ones too, so a
/// full-page shot or a card's naturalWidth shows the page as read. A lazy
/// picture loads only when drawn near the view, and one in a hidden part of
/// the page never does: its decode() never settles. The gallery's shelves
/// hide while a search is asked, and share_flow, the one copy of this that
/// did not make them eager first, waited on them for 45 minutes and held
/// m84 (2026-10-19). And never more than [ms], whatever a picture does.
export async function allPictures(page, ms = 30000) {
  await page.evaluate(async (limit) => {
    for (const img of document.querySelectorAll("img[loading=lazy]")) img.loading = "eager";
    await Promise.race([
      Promise.all([...document.images].map((img) => img.decode().catch(() => {}))),
      new Promise((done) => setTimeout(done, limit)),
    ]);
  }, ms);
}

/// Every scroll a page is asked for lands at once, never on its way. The
/// site scrolls smoothly (site.css: the page, and its sideways rows), so a
/// flow that scrolled and then measured read the page part way there:
/// model_page_flow measured a frame at -808 px at 1280 dark (arview,
/// 2026-11-07), and 17 more scrollTo calls in 11 flows could do the same,
/// as could a scrollIntoView or a jump to #part. The site honours reduced
/// motion too, but that also stops /compare's clips playing, which
/// site_check plays: so only the scrolling changes, in every document and
/// frame of [context]. Every context launch() makes has it; a browser
/// opened otherwise gives it to its contexts here (tests/test_flow_scroll.py
/// fails a script that scrolls one without). A constructed sheet, which no
/// page's content security policy refuses.
export async function instantScroll(context) {
  await context.addInitScript(() => {
    const sheet = new CSSStyleSheet();
    sheet.replaceSync(":root, :root * { scroll-behavior: auto !important; }");
    document.adoptedStyleSheets = [...document.adoptedStyleSheets, sheet];
  });
  return context;
}

/// Chromium's switch that makes navigator.webdriver false, as a person's.
export const AS_PERSON = "--disable-blink-features=AutomationControlled";

/// What each context of a person's browser is told before its pages run
/// ([driven]: Playwright's own, told nothing; [counted]: counting left as
/// a person's; [quiet]: the quiet start asked for, window.brickworksCheck,
/// which the studio's page turns into --check=quiet and the model page reads).
/// WebKit has no switch for navigator.webdriver, so its getter is replaced.
async function asPerson(context, { driven, counted, quiet, engine, realCounter }) {
  if (driven && !quiet) return context;
  await context.addInitScript(([person, count, asked, getter]) => {
    if (person && getter) {
      try { Object.defineProperty(Navigator.prototype, "webdriver", { get: () => false, configurable: true }); } catch {}
    }
    if (person && !count) {
      try {
        if (localStorage.getItem("brickworks.counting") === null && localStorage.getItem("brickworks.counting.check") !== "1") {
          localStorage.setItem("brickworks.counting", "no");
        }
      } catch { /* a page that keeps nothing */ }
    }
    // Counted, as a check that asks to be (its beacons say check): headless
    // Chromium is never counted otherwise, as a crawler hiding its name is
    // not (web/counting.js headless, guestask).
    if (person && count) {
      try {
        if (localStorage.getItem("brickworks.counting.check") === null) localStorage.setItem("brickworks.counting.check", "1");
      } catch { /* a page that keeps nothing */ }
    }
    if (asked) window.brickworksCheck = "quiet";
  }, [!driven, Boolean(counted), Boolean(quiet), engine === "webkit"]);
  // Overlook's visit counter (/ov/s.js) skips a driven browser but counts a
  // person's: a check's page would be counted as a visitor of the live site
  // and, on a preview, its beacon refused by overlook's CORS (rel-m469's site
  // check, 74 console errors). Not counted, a check's pages get the script
  // as an empty one, same origin, so nothing is sent and nothing fails
  // (realCounter, the check of the counter itself, gets the real one).
  if (!counted && !realCounter) {
    await context.route((address) => address.pathname === "/ov/s.js",
      (route) => route.fulfill({ status: 200, contentType: "text/javascript", body: "/* not counted: a check */" }));
  }
  return context;
}

export async function launch(options = {}) {
  const { signedOut = false, realCounter = false, ownAccount: own = false, engine = "chromium",
    driven = false, counted = false, quiet = false, ...rest } = options;
  // A run's own account is deleted before the run ends, stopped too, so the
  // run answers its signals itself (ownAccount), not Playwright.
  const mine = own && !signedOut && canSignIn();
  const email = mine ? await ownAccount() : TEST_EMAIL;
  const signals = mine ? { handleSIGINT: false, handleSIGTERM: false, handleSIGHUP: false } : {};
  // { engine: "webkit" }: Playwright's WebKit, the engine of every iPhone
  // browser, in software (WEBKIT_SOFTWARE); it speaks no CDP, so its
  // routes are Playwright's own (page_routes.mjs).
  const browser = engine === "webkit"
    ? await webkit.launch({ ...signals, ...rest, env: { ...process.env, ...WEBKIT_SOFTWARE, ...(rest.env || {}) } })
    : await chromium.launch({ ...signals, ...rest,
      args: oneResolverRule([...SOFTWARE, ...NO_PROVIDERS, ...(driven ? [] : [AS_PERSON]), ...(rest.args || [])]) });
  const made = browser.newContext.bind(browser);
  // Every page of every context takes a dropped picture again (steady_shots.mjs),
  // and a request the live site's hosts failed says why, once (live_guard.mjs).
  // WebKit takes no resolver rules: its contexts abort the live site's
  // requests by a route of their own instead.
  const steady = async (context) => {
    context.on("page", (page) => steadyShots(page));
    context.on("requestfailed", (request) => { if (LIVE_RULES.length && isLive(request.url())) refusal(request.url()); });
    if (engine === "webkit" && LIVE_RULES.length) {
      await context.route((address) => isLive(address.href), (route) => route.abort("namenotresolved"));
    }
    return context;
  };
  const told = { driven, counted, quiet, engine, realCounter };
  const bare = async (contextOptions) => asPerson(await instantScroll(await steady(bypassCookie(await made(contextOptions),
    contextOptions && contextOptions.extraHTTPHeaders))), told);
  const newContext = realCounter ? bare : async (contextOptions) => quietCounter(await bare(contextOptions));
  if (signedOut) {
    const newPage = browser.newPage.bind(browser);
    browser.newContext = (contextOptions) => newContext(withRatio(contextOptions));
    // Its own context, told as every other is before the page goes anywhere.
    browser.newPage = async (pageOptions) => {
      const page = steadyShots(await newPage(withRatio(pageOptions)));
      await asPerson(page.context(), told);
      return page;
    };
    return browser;
  }
  browser.newContext = async (contextOptions) => signedIn(await newContext(withRatio(contextOptions)), email);
  // A page of its own context, which Playwright closes with the page.
  browser.newPage = async (pageOptions) => {
    const context = await browser.newContext(pageOptions);
    const page = await context.newPage();
    page.on("close", () => context.close().catch(() => {}));
    return page;
  };
  browser.testAccount = canSignIn() ? email : null;
  if (mine) {
    console.log(`  (signed in as this run's own account, ${email})`);
    const close = browser.close.bind(browser);
    browser.close = async (...how) => {
      try {
        return await close(...how);
      } finally {
        await endOwnAccount();
      }
    };
  }
  return browser;
}

/// Where the app's controls are (window.brickworksControls), once every one
/// of [names] is there, as a person waits for a panel to open: polled every
/// 250 ms for up to [ms]. A control is told to the page only once it has
/// stayed where it is drawn for a publish (Main._page_places, every 500 ms),
/// so about a second after it appears, longer under load; a flow that read
/// the map once right after showing a control could miss it (fit_check,
/// 2026-10-14). Returns whatever the map holds at the deadline, so the
/// caller judges a missing control as strictly as before. With
/// `{ any: true }`, once any one of them is there: whichever of two panels
/// is up (the assistant's brief, or its key form before there is a key).
export async function controlsWith(page, names, ms = 10000, { any = false } = {}) {
  const wanted = [].concat(names || []);
  const read = () => page.evaluate(() => window.brickworksControls || {});
  const until = Date.now() + ms;
  const missing = (where) => (any ? !wanted.some((name) => where[name])
    : wanted.some((name) => !where[name]));
  let where = await read();
  while (missing(where) && Date.now() < until) {
    await page.waitForTimeout(250);
    where = await read();
  }
  return where;
}

/// The page's next [frames] frames, each a turn of the app's loop, however
/// long software drawing makes them: a press is read on the first, so a menu
/// it opens is up once they have run. A fixed wait typed into a menu not up
/// yet on a box drawing three browsers, and a word's letters a frame of over
/// 2 s apart began the menu's search again (cloud_library, 2026-10-31): pick
/// from a menu by its first letter.
export async function framesDrawn(page, frames = 3, ms = 120000) {
  await page.evaluate(([left, limit]) => new Promise((done) => {
    const next = () => (--left > 0 ? requestAnimationFrame(next) : done());
    requestAnimationFrame(next);
    setTimeout(done, limit);
  }), [frames, ms]);
}

/// A fence after everything the page has asked of WebGL so far, and when it
/// passed. In a browser drawing in software, SwiftShader draws in Chromium's
/// GPU process, behind the page: the page hands a frame over in the
/// display's 17 ms, and a dozen of them can be queued before it has to wait,
/// so what a frame cost is when the drawing is done, not when it was asked.
export async function fenced(page, seconds = 600) {
  await page.evaluate(() => {
    const canvas = document.getElementById("canvas") || document.querySelector("canvas");
    const gl = canvas.getContext("webgl2");
    window.lookFence = { gl, sync: gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE, 0), put: performance.now() };
    gl.flush();
  });
  const end = Date.now() + seconds * 1000;
  for (;;) {
    const done = await page.evaluate(() => {
      const f = window.lookFence;
      if (f.gl.getSyncParameter(f.sync, f.gl.SYNC_STATUS) !== f.gl.SIGNALED) return null;
      f.gl.deleteSync(f.sync);
      return { put: f.put, passed: performance.now() };
    });
    if (done) return done;
    if (Date.now() > end) throw new Error(`a fence: not passed within ${seconds} s`);
    await page.waitForTimeout(25);
  }
}

/// Before a picture judged by its pixels: the frame after what the flow
/// waited for, drawn. The app's next [frames] frames run (framesDrawn), so
/// the state waited for is in a frame handed over, and then a fence after
/// them passes (fenced), so that frame is drawn. A fixed wait is not
/// enough: SwiftShader draws behind the page, and 3 s after the app said
/// the nine bricks were open, drawn_flow's picture was still a frame from
/// before the open, its status bar saying the first visit's car's 61
/// bricks (rel-m253, load 40 to 55). Never more than [seconds]: past them
/// it says so, and a picture then may be of an older frame.
export async function caughtUp(page, { frames = 2, seconds = 180 } = {}) {
  const began = Date.now();
  await framesDrawn(page, frames, seconds * 1000);
  const left = Math.max(1, seconds - (Date.now() - began) / 1000);
  try {
    await fenced(page, left);
    return Date.now() - began;
  } catch (trouble) {
    console.log(`        (the drawing had not caught up after ${Math.round((Date.now() - began) / 1000)} s:`
      + ` ${trouble.message}; the picture may be of an older frame)`);
    return -1;
  }
}

/// A picture of the app for a person to look at, [options] as
/// page.screenshot takes them: once the drawing has caught up with what the
/// flow waited for (caughtUp). phone_flow's Welcome back, taken 3 s after the
/// app said its sheet was up, was the studio from before it at load 120, and
/// the same moment caught up, 4.5 s later, showed the sheet (reds22).
export async function caughtUpPicture(page, options) {
  await caughtUp(page);
  return page.screenshot(options);
}

/// [words] typed into the menu just opened, to find its row: without spaces
/// (a space presses the row the menu is on) and all in one task, as the keys
/// a person types during a frame reach the page together. Typed a key at a
/// time, each waits for a frame, and a menu begins its search again when
/// more than 2 s pass between two keys (Godot's
/// gui/timers/incremental_search_max_interval_msec): at 2.5 s a frame,
/// together_flow's "Comm" was "m", and My collection opened in place of
/// Comments (2026-10-31). Letters past the row's own words keep the row.
export async function typeInMenu(page, words) {
  await framesDrawn(page, 2);
  await page.evaluate((letters) => {
    const canvas = document.getElementById("canvas") || document.querySelector("canvas");
    for (const key of letters) {
      const code = /[a-z]/i.test(key) ? `Key${key.toUpperCase()}` : /[0-9]/.test(key) ? `Digit${key}` : "";
      for (const type of ["keydown", "keyup"]) canvas.dispatchEvent(new KeyboardEvent(type, { key, code, bubbles: true }));
    }
  }, String(words).replace(/ /g, ""));
}

/// What the app says when it is asked: window.brickworksAsk<what> set, and
/// its answer, window.brickworks<what> (Main._tell_page: "Phone", a finger's
/// targets and the text shown; "Layout", the model's place and its parts;
/// "Words", every word in the window), or null when it has not answered.
///
/// The app answers the first time it tells the page after the ask, which it
/// does on a frame, at most twice a second. So the wait is counted in its
/// tellings, not the clock's seconds: it has [seconds] and [tellings] both.
/// A telling is seen as a new window.brickworksControls, which each one
/// writes. A page just up at 2048 x 2732, drawn in software, drew one frame
/// in 4.4 s at load 24 and over 30 s at load 40, so a fixed 10 s ran out
/// before the app had told the page once: phone and tablet held rel-m236 on
/// "the app said what is on the screen", then passed alone. Null once the
/// app has told the page [tellings] times since the ask without answering
/// (it heard and said nothing), or nothing at all for [quiet] ms (it has
/// stopped drawing); either is said.
export async function askApp(page, what, { seconds = 10, tellings = 20, quiet = START_MS } = {}) {
  const keys = { answer: `brickworks${what}`, ask: `brickworksAsk${what}`, seen: `brickworksSeen${what}` };
  // A look that never comes back is a page that has stopped too.
  const look = async (body) => {
    let timer;
    const late = new Promise((done) => { timer = setTimeout(done, quiet); });
    try {
      return await Promise.race([page.evaluate(body, keys), late]);
    } finally {
      clearTimeout(timer);
    }
  };
  const asked = Date.now();
  await look((k) => {
    window[k.answer] = null;
    window[k.ask] = true;
    window[k.seen] = window.brickworksControls;
  });
  let told = 0;
  let last = asked;
  for (;;) {
    const now = await look((k) => {
      const fresh = window.brickworksControls !== window[k.seen];
      window[k.seen] = window.brickworksControls;
      return { answer: window[k.answer] || null, fresh };
    });
    if (now && now.answer) return now.answer;
    if (now && now.fresh) { told += 1; last = Date.now(); }
    const spent = Date.now() - asked;
    if (told >= tellings && spent >= seconds * 1000) {
      console.log(`  --    the app told the page ${told} times in ${Math.round(spent / 1000)} s `
        + `and did not answer ${what}`);
      return null;
    }
    if (Date.now() - last >= quiet) {
      console.log(`  --    the app told the page nothing for ${Math.round((Date.now() - last) / 1000)} s `
        + `after ${what} was asked (${told} tellings)`);
      return null;
    }
    await page.waitForTimeout(250);
  }
}

/// From a model's page into the app, as a person goes there: since the
/// picture turns the model in 3D in its own place (viewer369, 2026-10-30,
/// web/start3d.js), pressed, then the 3D view's Open in the app, the
/// picture's own link, there once a quarter of the model has drawn, or at
/// once for one too big to turn. A press on the picture alone waited 180 s
/// for an app it never opens (play, share_steps, 2026-10-31). False on a page
/// with no such picture (the local relay's).
export async function appFromModelPage(page, { finger = false, ms = 180000 } = {}) {
  // Its address waits in data-app until a person points at it (crawlcut,
  // web/theme.js), in the href after.
  const picture = await page.$('.model-page a.picture:is([href^="/app?view="],[data-app^="/app?view="])').catch(() => null);
  if (!picture) return false;
  await (finger ? picture.tap() : picture.click());
  const app = await page.waitForSelector(".view3d-app:not([hidden]), .view3d-said a.cta", { state: "visible", timeout: ms });
  await Promise.all([page.waitForURL(/\/app\?view=/, { timeout: ms }), finger ? app.tap() : app.click()]);
  return true;
}

/// The beta's welcome in the app, answered as a person answers it when
/// joining is not what they came for: Not now. While the beta is open, an
/// account made in the last seven days that has not answered it is welcomed
/// once (supabase/beta_join.sql beta_member), and an app started signed in
/// shows the welcome over the builder when its own question of who this is
/// comes back (Account._ask_who), seconds in on a busy box. Until it is
/// answered nothing else can be pressed and the page is told of nothing
/// else (Main._page_controls): bugreport_flow and feedback_flow, each with
/// a new account, waited a minute for a Report a bug and a feedback dialog
/// behind it (betaopen, 2026-11-10). Whether it is due is asked of the
/// deployment as the app asks it (GET /api/account, which changes nothing),
/// so a welcome due and never shown is told apart from one not due. What
/// happened: "not due", "Not now" (pressed, and the builder back), or what
/// went wrong, for the flow's check. Only for a flow that means to meet the
/// welcome, whose accounts are minted with { welcome: false }: every other
/// account minted has it answered before a page asks (session.mjs notNow).
export async function answerWelcome(page, { site, headers = {}, token, seconds = 240 }) {
  const reply = await fetch(`${site}/api/account`, { headers: { ...headers, authorization: `Bearer ${token}` } })
    .catch(() => null);
  const said = await reply?.json().catch(() => null);
  if (!said?.signed_in) return `the account not read (${reply?.status ?? "unreachable"})`;
  if (said.beta?.welcome !== true) return "not due";
  if (!(await clickStill(page, "beta_not_now", { seconds, optional: true }))) return "due, and never shown";
  const gone = await page.waitForFunction(() => (window.brickworksAccount || {}).gated === false, null,
    { timeout: 60000 }).then(() => true, () => false);
  return gone ? "Not now" : "Not now pressed, and the welcome stayed";
}

/// The studio's start as a person meets it at a plain /app, and answered as a
/// person answers it (personflows, 12-12). Signed out, a first visit's Welcome
/// (FirstWelcome: welcome_close, its doors welcome_guide, welcome_blank,
/// welcome_open); signed in, Welcome back (StudioStart: start_close,
/// start_new, start_open), each over a bare baseplate, and either one only
/// once the app knows who is here, its late code arriving whenever it does.
/// [how]: "close" its x; "new" a new model (Start from a blank plate, New
/// model); "example" its Open door and the Open dialog's first example ("Try
/// one of these"), or the card of the model named [example] (OpenDialog's
/// open_card:<name>), waited until its parts are on the baseplate. [act]
/// presses a place (a mouse click unless a finger's tap is given). Which
/// start it met ("welcome", "back", or "" when neither came in [seconds]:
/// the start turned off, or an address that opened something), and whether
/// what was asked of it was done.
export async function answerStart(page, how = "close", { seconds = START_MS / 1000, act = null, shots = "",
  example = "" } = {}) {
  const press = act || ((at) => page.mouse.click(at.x, at.y));
  const told = () => page.evaluate(() => window.brickworksControls || {}).catch(() => ({}));
  let met = "";
  for (let end = Date.now() + seconds * 1000; Date.now() < end && !met; await page.waitForTimeout(500)) {
    const now = await told();
    met = now.welcome_close ? "welcome" : now.start_close ? "back" : "";
  }
  if (!met) return { met, done: false };
  const name = { welcome: { close: "welcome_close", new: "welcome_blank", example: "welcome_open" },
    back: { close: "start_close", new: "start_new", example: "start_open" } }[met][how];
  await clickStill(page, name, { seconds: 30, act: press, after: 400, optional: true, shots });
  const gone = await page.waitForFunction((n) => !(window.brickworksControls || {})[n], met === "welcome"
    ? "welcome_close" : "start_close", { timeout: 30000, polling: 250 }).then(() => true, () => false);
  if (how !== "example") return { met, done: gone };
  // The Open dialog's card of [example] by its model's name, or its examples by their place in its list
  // (OpenDialog: open_example_<n>), the first one.
  const first = await page.waitForFunction((called) => {
    const named = Object.keys(window.brickworksControls || {});
    if (called) return named.includes(`open_card:${called}`) ? `open_card:${called}` : null;
    return named.filter((n) => /^open_example_\d+$/.test(n)).sort((a, b) => Number(a.slice(13)) - Number(b.slice(13)))[0]
      || null;
  }, example, { timeout: 120000, polling: 250 }).then((h) => h.jsonValue(), () => null);
  if (!first) return { met, done: false };
  await clickStill(page, first, { seconds: 30, act: press, after: 400, optional: true, shots });
  const opened = await page.waitForFunction(() => ((window.brickworksState || {}).bricks || 0) > 0, null,
    { timeout: 180000, polling: 500 }).then(() => true, () => false);
  return { met, done: opened, example: first };
}

// The assistant's controls, which live in the right-hand column.
const ASSISTANT =/^(key_field|use_key|change_key|brief|build|stop|connect_claude|claude_|connector_)/;
// The model tree's and the properties' controls: down the right-hand
// column, which the assistant shares, or a phone's drawer down the left.
const PROPERTIES = /^(prop_|properties$|outliner|sections_)/;

/// Open the column a control lives in, if it is folded, by its rail — as a
/// person does. A window under the design width (1600 units across: every
/// laptop) shows one column beside the model at a time, so the other
/// column's controls are not on the page until its rail is clicked. And a
/// first visit builds by hand, with no assistant at all (Settings,
/// Assistant (AI)): a control of the assistant's turns it on first
/// ([turnAssistantOn]), which opens its column. A flow's wait for a control
/// calls this again and again while the control has not shown, not once: it
/// does nothing before the app has come up, which on a loaded machine is
/// many seconds after the page (arrival_check asked once, 3 s in, 2026-10-31).
/// Does nothing on a build that does not say which columns are open
/// (brickworksState.columns, from 2026-10-12), or when the control's column
/// is open already, so it is safe to call again. True when it clicked.
export async function openColumnFor(page, name) {
  const everything = await page.evaluate(() => window.brickworksState || {});
  const state = everything.columns || null;
  if (!state) return false;
  const column = ASSISTANT.test(name) ? "assistant" : PROPERTIES.test(name) ? "properties" : "parts";
  if (column === "assistant" && everything.assistant === false) return turnAssistantOn(page);
  if (state[column] !== false) return false;
  // The old docks' own rails ("parts_rail"), or under the studio's frame its
  // fold rails' tabs (FoldRail.controls_by_name: "rail_left_parts", the right
  // column's "rail_right_inspector" and "rail_right_assistant"): at 1280 the
  // frame's columns take turns, the docks' rails are never told, and every
  // flow that asked for the parts after the assistant waited for good.
  const rail = await page.evaluate((names) => {
    const told = window.brickworksControls || {};
    return names.map((n) => told[n]).find(Boolean) || null;
  }, [`${column}_rail`, `rail_left_${column}`, `rail_right_${column === "properties" ? "inspector" : column}`]);
  if (!rail) return false;
  await page.mouse.click(rail.x, rail.y);
  await page.waitForTimeout(1500);
  return true;
}

/// The app bar's bell, by each name it has had.
export const BELLS = ["bell", "notices_bell", "studio_bell"];

/// The place of a choice in the bell's list, opened as a person opens it: a
/// notice's "notice_act_<id>" (Notices.controls_by_name; a second choice
/// "_2"), and at a desk under the studio's frame each note of the strip,
/// which is never drawn there, "notice_act_strip_<its name>"
/// (Main._notes_to_bell): the storage warning's Download my models is
/// notice_act_strip_storage_offer, the full account's Delete old models…
/// notice_act_strip_full_offer. [wanted] is that name, or a test of the told
/// controls that gives a place (reload_flow takes the update's dialog too).
/// The bell is pressed every 2 s until it is told, for [seconds]; null if
/// it never is (reload_flow's way since menus2, moved here for every flow).
export async function bellChoice(page, wanted, seconds = 30) {
  const find = typeof wanted === "function" ? wanted : (named) => named[wanted] || null;
  for (let n = 0; n < seconds * 2; n++) {
    const named = await page.evaluate(() => window.brickworksControls || {}).catch(() => ({}));
    const found = find(named);
    if (found) return found;
    const bell = BELLS.map((b) => named[b]).find(Boolean);
    if (bell && n % 4 === 0) await page.mouse.click(bell.x, bell.y);
    await page.waitForTimeout(500);
  }
  return null;
}

/// The app's control [name] clicked where it has come to rest, as a person
/// clicks what they see once it has stopped moving. The app tells the page
/// a control's place only once it stood there at the telling before
/// (Main._page_places), but a panel can lay itself out again a frame or
/// more after what changed it: Account's Done moved Connect Claude 136 px
/// after its place was told, the click went where it had been, and rel-m233
/// was held twice on it (oauth_flow, a01d21bf). So the place is read again
/// at the app's next telling, not twice from the same one, until two agree;
/// when no new telling comes in 5 s the app is moving nothing.
///
/// [find] waits until the control shows and gives its place, or null: the
/// flow's own way where it has one (its column opened, a dialog scrolled
/// to it); by default asked every 500 ms for [seconds], five minutes unless
/// said ([START_MS]), and with [open] its column opened every 5 s
/// ([openColumnFor]). Never shown:
/// a picture in [shots], then an error, or false when [optional]. [act]
/// presses the place (a mouse click by default; a finger's tap, a right
/// click), and [after] ms are waited after it. The place it pressed.
export async function clickStill(page, name, { find = null, seconds = START_MS / 1000, open = false,
  shots = "", optional = false, act = (at) => page.mouse.click(at.x, at.y), after = 0 } = {}) {
  const look = find || ((n) => shownWithin(page, n, seconds, open));
  const still = () => stillAt(page, name, look);
  let at = await still();
  // Cut off by a list it is in, scrolled into sight first, as a person
  // scrolls to what they want: its middle may be under something else.
  if (at && at.clipped) {
    const was = at;
    const tried = [];
    at = await intoSight(page, name, at, still, tried);
    console.log(`  --    ${name} was cut off by its list at ${was.x}, ${was.y} (${was.w} x ${was.h}): `
      + (at && !at.clipped ? `wheeled into sight, at ${at.x}, ${at.y}`
        : `the wheel did not bring it into sight (turned at ${tried.join("; ") || "no place"})`));
  }
  if (!at) {
    if (shots) await page.screenshot({ path: `${shots}/never_showed_${name}.png` }).catch(() => {});
    if (optional) return false;
    throw new Error(`the app never showed "${name}"${shots ? `; see ${shots}/never_showed_${name}.png` : ""}`);
  }
  await act(at);
  if (after) await page.waitForTimeout(after);
  return at;
}

/// The place of the app's control [name] once it stands still: read by
/// [look] (which waits for it to show, or gives null), then again at each of
/// the app's next tellings, not twice from one, until two agree; when no new
/// telling comes in 5 s the app is moving nothing ([clickStill]). After a
/// finger's drag on a list, the list may still be gliding and the app tells
/// a place only once it stood there at the telling before (Main._page_places):
/// read at once, a loaded box gave the place before the drag, and the next
/// drag went past what it was after (tablet_flow's Dark Blue, rel-m472).
export async function stillAt(page, name, look) {
  let at = await look(name);
  for (let n = 0; at && n < 10; n++) {
    const again = await nextTelling(page, name);
    if (again === undefined || (again && again.x === at.x && again.y === at.y)) break;
    at = again || (await look(name));
  }
  return at;
}

/// How long a list a finger dragged may take to come to rest, s: only a control that never comes back waits it out.
export const LIST_REST_S = 60;

/// The place of [name], cut off by the list it is in (the app says clipped, with the part of the list that shows) or
/// under [foot], the screen's foot, brought into sight as a finger brings it: dragged on that list toward it, at
/// most 0.6 of the list a drag, until it is whole or a drag moves it no further (the list's end). [look](name, s) is
/// the flow's wait for the app to tell a control, [drag](from, to, steps, stillMs) its finger, [say] its log. Its
/// place, cut off still when the list ends first; null when the app never told it.
///
/// Each drag is measured from where it stands once the list has come to rest ([stillAt]), and the app tells a control
/// only once it stood still since the telling before (Main._page_places): while the list moves it is told nowhere.
/// That wait was 5 s. On a loaded train (load 88, SwiftShader drawing 2048 x 1536) the frames after a lift left
/// the swatch untold longer, the wait gave null, and tablet_flow said Dark Blue was "never whole" 15 s into a step
/// that needs four drags, while each drag had moved the list exactly as far as the finger (rel-m490, rel-m492;
/// tabletfling measured up to 3.7 s untold at load 55). The rest is waited for, up to LIST_REST_S.
export async function reachByFinger(page, name, { look, drag, foot, seconds = 5, say = () => {} }) {
  const still = () => stillAt(page, name, (n) => look(n, LIST_REST_S));
  let at = await look(name, seconds) && await still();
  if (at && at.clipped) say(`${name} cut off by its list at ${at.x}, ${at.y}: scrolled to by a finger`);
  for (let n = 1; n <= 20 && at && (at.clipped || at.y + at.h / 2 > foot); n++) {
    const list = at.list || { x: at.x, y: foot / 2, h: foot };
    const end = Math.min(list.y + list.h / 2, foot);
    const head = Math.max(list.y - list.h / 2, 0);
    const below = at.y + at.h / 2 > end - 2;
    const by = below ? -Math.min(at.y + at.h / 2 - end + 12, list.h * 0.6)
      : Math.min(head - (at.y - at.h / 2) + 12, list.h * 0.6);
    const from = { x: list.x, y: list.y + (below ? 0.25 : -0.25) * list.h };
    await drag(from, { x: from.x, y: from.y + by }, 10, 400);
    const was = at;
    const lifted = Date.now();
    // A telling made after the lift first (the web build hears a lift, and the moves before it, as the page's
    // touchend is handled, so the drag's last touch is through): the one before is where the drag began.
    await nextTelling(page, name, LIST_REST_S * 1000);
    at = await still();
    const waited = (Date.now() - lifted) / 1000;
    if (!at) say(`${name} not told again in ${LIST_REST_S} s after drag ${n}`);
    else if (waited > 5) say(`${name} told at rest ${waited.toFixed(1)} s after drag ${n} (at ${at.x}, ${at.y})`);
    if (at && at.x === was.x && at.y === was.y) {
      say(`${name}: drag ${n} moved it nothing, the list's end`);
      break;
    }
  }
  return at;
}

/// [at], the place of [name], which the app says a list it is in cuts off
/// (clipped: Main._cut_off), brought into sight as a person brings it: the
/// wheel turned over the list beside it until the app tells it whole, its
/// place read again each time once it stands still ([still]). Pressed where
/// its middle was, a control under a list's foot pressed whatever stood
/// there: share_flow's List it in the gallery, under the Share form's foot
/// once the model had a link and Ask the builders (28a1fe332, 2026-11-23),
/// pressed Publish again and published it listed; link and in_view's
/// Private address, under the assistant column's foot once the app's
/// header (c2f7790d7, 2026-11-23) took 61 px, was pressed off the window
/// and never opened (nightly 2026-11-24).
///
/// The app tells the part of the list that shows ([at].list): the wheel is
/// turned inside it, at its right edge first (its scroll bar, which takes
/// the wheel whatever the rows are), toward the control: down when the
/// control is under the list's middle. Where that is not told (a build
/// before nightreds), at places in the control's own column, first above it
/// (a list cut off at its foot, the wheel down) and then below (cut off at
/// its top, the wheel up), each over none of the controls the app tells (a
/// field or a choice may take the wheel for itself) nor the view (the wheel
/// zooms it), until one moves it. None does: [at] as it was.
async function intoSight(page, name, at, still, tried = []) {
  const size = page.viewportSize() || { width: 1280, height: 720 };
  const told = await page.evaluate(() => window.brickworksControls || {});
  const over = (x, y) => Object.entries(told).some(([n, c]) => n !== name && c && c.w && c.h
    && Math.abs(c.x - x) <= c.w / 2 && Math.abs(c.y - y) <= c.h / 2);
  const view = told.view;
  const inView = (x, y) => view && Math.abs(view.x - x) <= view.w / 2 && Math.abs(view.y - y) <= view.h / 2;
  // A phone's WebKit has no wheel ("Mouse wheel is not supported in mobile
  // WebKit"), and a person on an iPhone scrolls a list with a finger: drawn
  // up the list to bring what is under its foot up, from a place on none of
  // the controls the app tells (a field or a button keeps a finger for
  // itself) and never on the list's scroll bar, which a finger drags the
  // other way. sharesimple stopped there at webkit_390 on Share's Close, cut
  // off by the panel since it scrolls as one (7524fe965; m372held).
  const finger = page.context().browser()?.browserType().name() === "webkit"
    && Boolean(await page.evaluate(() => matchMedia("(pointer: coarse)").matches
      && !matchMedia("(any-pointer: fine)").matches).catch(() => false));
  const turn = async (x, y, way) => {
    let moved = false;
    const from = at.y;
    for (let n = 0; n < 20 && at && at.clipped; n++) {
      if (finger) {
        const to = Math.max(2, Math.min(size.height - 2, y - way * 120));
        await madeTouch(page, "touchStart", [{ x, y }]);
        for (let k = 1; k <= 8; k++) {
          await madeTouch(page, "touchMove", [{ x, y: y + ((to - y) * k) / 8 }]);
          await page.waitForTimeout(30);
        }
        await madeTouch(page, "touchEnd", []);
      } else {
        await page.mouse.move(x, y);
        await page.mouse.wheel(0, way * 120);
      }
      // A telling made before the wheel was heard passed by, so one where
      // it stood is not read as the wheel moving nothing.
      await nextTelling(page, name);
      const now = await still();
      if (!now || now.y === at.y) { at = now || at; break; }
      moved = true;
      at = now;
    }
    tried.push(`${Math.round(x)},${Math.round(y)} ${way > 0 ? "down" : "up"}: ${at ? `${from} to ${at.y}${at.clipped ? ", cut off" : ""}` : "gone"}`);
    return moved;
  };
  const list = at.list;
  if (list && list.w > 8 && list.h > 8) {
    const way = at.y > list.y ? 1 : -1;
    const top = Math.max(2, list.y - list.h / 2 + 4), foot = Math.min(size.height - 2, list.y + list.h / 2 - 4);
    const right = Math.min(size.width - 2, list.x + list.w / 2 - 4), left = Math.max(2, list.x - list.w / 2 + 4);
    const near = way > 0 ? foot : top;
    const places = finger ? [] : [[right, list.y], [right, near], [left, near], [left, list.y]];
    for (let y = near; y >= top && y <= foot && places.length < 8; y -= way * 24) {
      if (!over(at.x, y)) places.push([at.x, y]);
    }
    // Drawn on from the next place where one stops moving the list: a field
    // scrolled under the finger keeps the drag for itself, and a person
    // puts the finger down beside it. Simple's Share at webkit_390 moved
    // 494 px from its first place, then stopped on a field, and the box
    // was left cut off by the foot.
    // Every place is inside what shows of the list, which is drawn over the
    // view wherever the two meet: a phone's sheet stands over the model, and
    // the view the app tells is the model's whole room under it. Passed by
    // as the view's, every place was, and nothing was turned: the minifigure
    // builder's Torso and the Library's Open, cut off by their lists at 390,
    // were pressed where they lay hidden (dialogs_390, phone390).
    for (const [x, y] of places) {
      await turn(x, y, way);
      if (!at || !at.clipped) return at;
    }
    return at;
  }
  const x = Math.max(2, Math.min(size.width - 2, at.x));
  for (const way of [1, -1]) {
    // The first edge of the control toward the list, inside the window.
    const edge = way > 0 ? Math.min(at.y - at.h / 2, size.height) - 2 : Math.max(at.y + at.h / 2, 0) + 2;
    // First the control's own edge, just inside it: in the list when any of
    // it shows, where a box or a button leaves the wheel to the list. Then
    // up the column as far as half the window: the Share form's foot (its
    // buttons, the guidelines, Ask the builders) is 180 px tall since
    // 28a1fe332, and List it in the gallery lay wholly under it, so the six
    // places within 240 px were all on the foot, which scrolls nothing
    // (nightreds, 2026-11-24).
    const own = edge + way * 5;
    const places = own > 0 && own < size.height ? [own] : [];
    for (let by = 0; by <= size.height / 2 && places.length < 12; by += 8) {
      const y = edge - way * by;
      if (y < 0 || y > size.height) break;
      if (over(x, y) || inView(x, y)) continue;
      if (places.length && Math.abs(places[places.length - 1] - y) < 24) continue;
      places.push(y);
    }
    for (const y of places) {
      const moved = await turn(x, y, way);
      // Moved, this way is the list's: the other would scroll it back.
      if (!at || !at.clipped || moved) return at;
    }
  }
  return at;
}

async function shownWithin(page, name, seconds, open) {
  for (let tries = 0; tries < seconds * 2; tries++) {
    const at = await page.evaluate((n) => (window.brickworksControls || {})[n], name);
    if (at) return at;
    if (open && tries % 10 === 6) await openColumnFor(page, name);
    await page.waitForTimeout(500);
  }
  return null;
}

/// [name]'s place at the app's next telling (null when that telling leaves
/// it out: it moved, or went), or undefined when none comes in [ms]. Each
/// telling is a new window.brickworksControls, told apart from the one
/// there now by identity.
async function nextTelling(page, name, ms = 5000) {
  await page.evaluate(() => { window.brickworksControlsBefore = window.brickworksControls; });
  const next = await page.waitForFunction((n) => {
    const told = window.brickworksControls;
    return told && told !== window.brickworksControlsBefore ? { at: told[n] || null } : false;
  }, name, { timeout: ms, polling: 100 }).catch(() => null);
  return next ? (await next.jsonValue()).at : undefined;
}

/// Open… > "From a file on this computer…", as a person opens a file, and
/// the page's file chooser it brings up, answered with [file] when one is
/// given. Open is pressed once it has come to rest ([clickStill]), then the
/// first row of the menu it opens. The app tells no menu's rows, but this
/// menu opens under the pointer (ModelBar._on_open: 8 px below it), so the
/// row is where the press put it, 40 right and 22 down, once the app has
/// drawn the frames that read the press ([framesDrawn]). Twenty-three flows
/// read Open's place once, pressed it there, and pressed the row a fixed 3
/// to 12 s later: on a busy box the toolbar could still be laying itself
/// out, or the menu not up yet (2026-11-01). Tried again, the menu shut by
/// Escape, when no chooser comes in 30 s.
///
/// The chooser is caught into [choosers] (page.choosers by default) by a
/// listener the page has had from its start: Playwright stops a chooser
/// only while something listens for one, and a waitForEvent added just
/// before the press was sometimes switched on after the app had asked, so
/// the chooser was never seen (studio_flow). The chooser, or null when none
/// came and [optional]; otherwise an error. A picture of each try that
/// brought none, and of an Open never shown, in [shots].
export async function openFromFile(page, file = null, { choosers = page.choosers, shots = "",
  optional = false } = {}) {
  if (!choosers) throw new Error("openFromFile: the page catches no file choosers (page.choosers)");
  for (let n = 0; n < 3; n++) {
    choosers.length = 0;
    const told = await page.evaluate(() => window.brickworksControls || {});
    if (told.open || !told.menu_file) {
      await clickStill(page, "open", { shots });
    } else {
      // Under the studio's frame Open is File's and Ctrl+O's, the toolbar's
      // Open gone (rel-m385, where placing never found it). (File's Open…
      // by its letters went to Open recent, which "Open" begins too.)
      await page.focus("canvas").catch(() => {});
      await page.keyboard.press("Control+o");
    }
    await framesDrawn(page, 6);
    // Open is a dialog of model cards (OpenDialog, uxaudit3 #5): From a
    // file… at its head, pressed by its name once it stands still.
    await clickStill(page, "open_from_file", { shots, optional: true, seconds: 20 });
    for (let wait = 0; wait < 60 && choosers.length === 0; wait++) await page.waitForTimeout(500);
    const chooser = choosers.shift();
    if (chooser) {
      if (file) await chooser.setFiles(file);
      return chooser;
    }
    if (shots) await page.screenshot({ path: `${shots}/no_picker_${n}.png` }).catch(() => {});
    await page.keyboard.press("Escape");
    await framesDrawn(page, 3);
  }
  if (optional) return null;
  throw new Error(`Open… > From a file brought no file chooser${shots ? `; see ${shots}/no_picker_*.png` : ""}`);
}

/// The first lines of File > Export, in the order Shell.SUBMENUS gives them.
const EXPORTS = ["LDraw model", "BrickLink Studio model", "3D model"];

/// File > Export > [row] (one of [EXPORTS]), by the menu's own keys, and
/// the download it brings, or null after three tries. File is pressed once
/// it has come to rest ([clickStill]), Export typed ([typeInMenu]) and
/// opened by the right arrow, and the row reached by the down arrow from
/// Export's first line. Not by its name typed: a menu's search moves to the
/// next line that starts with what is typed, so "BrickLink" swung between
/// the Studio model and the wanted list a letter at a time and downloaded
/// the wanted list on a busy box (io_flow), and "3" is View, From the left
/// (model3d_flow). Six flows read File's place once and pressed it there
/// (2026-11-01). [chosen] runs after the row is chosen, try [n], for a row
/// that asks something first (3D model's dialog); the download is waited
/// for [ms]. A picture of each try that brought none in [shots].
export async function exportFromFile(page, row, { chosen = null, ms = 90000, shots = "" } = {}) {
  const down = EXPORTS.indexOf(row);
  if (down < 0) throw new Error(`exportFromFile: no "${row}" among File > Export's first lines`);
  for (let n = 0; n < 3; n++) {
    const download = page.waitForEvent("download", { timeout: ms }).catch(() => null);
    await clickStill(page, "menu_file", { shots });
    await typeInMenu(page, "Export");
    await framesDrawn(page, 2);
    await page.keyboard.press("ArrowRight");
    for (let line = 0; line < down; line++) {
      await framesDrawn(page, 2);
      await page.keyboard.press("ArrowDown");
    }
    await framesDrawn(page, 2);
    await page.keyboard.press("Enter");
    if (chosen) await chosen(n);
    const got = await download;
    if (got) return got;
    if (shots) await page.screenshot({ path: `${shots}/no_download_${n}.png` }).catch(() => {});
    await page.keyboard.press("Escape");
    await framesDrawn(page, 3);
  }
  return null;
}

/// A row of a menu or of its submenus chosen as a person chooses it by keys:
/// the menu [title] ("menu_build") clicked where it rests, then each step of
/// [path] typed (a row's first words) or, as a number, that many presses of
/// the down arrow from the row the menu opened on, the arrow right into each
/// submenu, and Enter on the last. Since the menu plan (ac2852238, 12-06)
/// Make is Build › Make, Library is File › Import › Library… and Cut is
/// View › Cut away by › Cut away; flows that pressed menu_make, the hidden
/// old Toolbar's tool_cut or the hidden bin's "print part" never got there,
/// and art, decor, drawn and flex_pose stopped at the start of every train.
export async function menuPath(page, title, path, { shots = "", seconds = START_MS / 1000 } = {}) {
  await clickStill(page, title, { shots, seconds });
  for (const [index, words] of path.entries()) {
    await framesDrawn(page, 2);
    if (typeof words === "number") {
      for (let k = 0; k < words; k++) {
        await page.keyboard.press("ArrowDown");
        await framesDrawn(page, 2);
      }
    } else {
      await typeInMenu(page, words);
    }
    await framesDrawn(page, 2);
    await page.keyboard.press(index < path.length - 1 ? "ArrowRight" : "Enter");
  }
}

/// A Build together link opened as a person opens it: since f6a4da211
/// (12-09) the link (/together/<id>) is a page of its own, and the studio
/// opens only from its Join the build (#invite-join), once the page knows who
/// is asking (window.brickworksInvite.state: invited, in or owner). A link
/// of the older kind (straight to /app) is only opened. pointat went to the
/// link and waited for the session for 300 s on every train since.
export async function throughInvitePage(page, link, { seconds = 60 } = {}) {
  await page.goto(link, { waitUntil: "domcontentloaded", timeout: 180000 });
  if (!/\/together\/[A-Za-z0-9_-]{32}\/?$/.test(new URL(link).pathname)) return;
  let at = null;
  for (let n = 0; n < seconds * 2 && !at; n++) {
    const told = await page.evaluate(() => (window.brickworksInvite || {}).state).catch(() => null);
    if (["invited", "in", "owner"].includes(told)) at = await page.locator("#invite-join").boundingBox();
    if (!at) await page.waitForTimeout(500);
  }
  if (!at) throw new Error(`the link's page: not within ${seconds} s`);
  await page.mouse.click(at.x + at.width / 2, at.y + at.height / 2);
  await page.waitForURL(/\/app\?/, { timeout: 30000 });
}

/// The app's address as the site links to it for someone who came for the
/// assistant: `assistant=on` added (Main._assistant_from_address). A first
/// visit builds by hand with the connector held off, so a flow that drives
/// Claude through the connector arrives this way, as such a person does.
export function withAssistant(address) {
  if (/[?&]assistant=/.test(address)) return address;
  return `${address}${address.includes("?") ? "&" : "?"}assistant=on`;
}

/// The assistant on, as a person turns it on: Settings (the comma key), the
/// choice "Show the assistant", and Done. A first visit builds by hand, with
/// no assistant anywhere in the window (the app's ShellPrefs.assistant_shown),
/// so a flow that drives the assistant asks for it first; turned on, its
/// column opens. Does nothing on a build that does not say
/// (brickworksState.assistant, from 2026-10-13) or when it is on already.
/// True when it turned it on.
export async function turnAssistantOn(page) {
  return chooseAssistant(page, true);
}

/// Settings, Assistant (AI): on or off, by the clicks a person makes. True
/// when it changed it.
export async function chooseAssistant(page, on) {
  const now = () => page.evaluate(() => (window.brickworksState || {}).assistant);
  const was = await now();
  if (was === undefined || was === on) return false;
  const named = () => page.evaluate(() => window.brickworksControls || {});
  const choice = on ? "assistant_on" : "assistant_off";
  for (let tries = 0; tries < 60 && !(await named())[choice]; tries++) {
    // The comma key is Settings; a page that has not had a click yet may
    // not have the keys, so the model is clicked once to give them to it.
    if (tries === 8) {
      const view = (await named()).view;
      if (view) await page.mouse.click(view.x, view.y);
    }
    // Settings open on another of its sections (panels, 12-06): its
    // Assistant row in the list, as a person picks it: scrolled into the
    // list's sight first where the list cuts it off (clipped, as the app
    // says). On a phone on its side Settings' sections list shows five rows,
    // Assistant the sixth half under its foot, and a click at the row's
    // middle met the dialog's edge: the assistant was never turned on and
    // Settings stayed over the model (fit_check 844 x 390, reds12).
    let row = (await named()).settings_section_assistant;
    for (let n = 0; row && row.clipped && row.list && n < 8; n++) {
      await page.mouse.move(row.list.x, row.list.y);
      await page.mouse.wheel(0, row.y - row.list.y);
      await page.waitForTimeout(500);
      let still = null;
      for (let wait = 0; wait < 12 && !still; wait++) {
        still = (await named()).settings_section_assistant;
        if (!still) await page.waitForTimeout(250);
      }
      row = still;
    }
    if (row) await page.mouse.click(row.x, row.y);
    else if (tries % 8 === 0) await page.keyboard.press("Comma");
    await page.waitForTimeout(500);
  }
  let where = (await named())[choice];
  if (!where) return false;
  // Below the foot of a short screen (a phone on its side: Settings is
  // taller than 390 points), scrolled up into sight as a person scrolls,
  // and read again once it stands still (Main._page_places). In sight is
  // whole and above Done, which stands over the dialog's foot: half under
  // it at 844 x 390, the click went to Done and closed Settings.
  const pageSize = page.viewportSize();
  const done = (await named()).settings_done;
  const foot = done ? done.y - done.h / 2 : pageSize.height;
  const hidden = (at) => at.y - at.h / 2 < 0 || at.y + at.h / 2 > foot;
  for (let tries = 0; tries < 12 && where && hidden(where); tries++) {
    await page.mouse.move(pageSize.width / 2, pageSize.height / 2);
    await page.mouse.wheel(0, where.y - pageSize.height / 2);
    await page.waitForTimeout(500);
    where = null;
    for (let n = 0; n < 12 && !where; n++) {
      where = (await named())[choice];
      if (!where) await page.waitForTimeout(250);
    }
  }
  if (!where) return false;
  await page.mouse.click(where.x, where.y);
  for (let tries = 0; tries < 40 && (await now()) !== on; tries++) await page.waitForTimeout(250);
  if (done) await page.mouse.click(done.x, done.y);
  await page.waitForTimeout(1500);
  return (await now()) === on;
}

/// Tool calls made as a session makes them (src/net/tool_jobs.gd). A call
/// still going after 20 s answers "Started job N": the job tool is called
/// (it waits up to 10 s a time) until the job is done, and its answer is the
/// call's. A call made while a job holds the app answers "The app is busy
/// with job N": that job is followed, then the call made again. On a loaded
/// box the knowledge check's own edit_model became a job and the call after
/// it was turned away, so the check failed with the app doing as it says
/// (2026-10-15). `claude(method, params)` sends one request; the wrapped one
/// has the same shape.
export function withJobs(claude, { waits = 60 } = {}) {
  const said = (answer) => (answer?.result?.content || []).map((c) => c.text || "").join(" ");
  const follow = async (id) => {
    let answer;
    for (let n = 0; n < waits; n++) {
      answer = await claude("tools/call", { name: "job", arguments: { id } });
      if (!/is still going/.test(said(answer))) break;
    }
    return answer;
  };
  return async (method, params) => {
    if (method !== "tools/call" || params?.name === "job") return claude(method, params);
    for (let tries = 0; ; tries++) {
      const answer = await claude(method, params);
      const busy = /The app is busy with job (\d+)/.exec(said(answer));
      if (busy && tries < 3) { await follow(Number(busy[1])); continue; }
      const started = /Started job (\d+)/.exec(said(answer));
      return started ? follow(Number(started[1])) : answer;
    }
  };
}
