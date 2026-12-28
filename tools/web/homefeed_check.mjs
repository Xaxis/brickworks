// The home page's feed (homefeed, 2026-11-23; docs/SOCIAL.md section 11,
// docs/HOME.md), each post's own ways, in real browsers:
//
//   BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/homefeed_check.mjs --url=<preview or local> --out=DIR [--signed-in] [--try-start]
//
// Signed out, at a phone's 390 x 844 and a laptop's 1280 x 800:
//   1. The page as served, before any script: the feed's first posts in it
//      (a crawler reads them), each build's links to its page and the
//      studio's four verbs, one picture asked for at once and the rest lazy.
//   2. The first screen: the line that says what Brickworks is, Start
//      building, and on a phone the first post begun just under the fold,
//      within 1.3 windows (the studio's loop over it, herostudio; 600 px
//      before); no tabs.
//   3. Each build's post: its picture, who made it with Follow, how it was
//      made as pills to the docs, those its model owes and no other
//      (feed_made.mjs: none for one built by hand, of one step, with
//      nothing that moves), like, comments and share, and its way
//      into the studio (Build it where it has steps, else Open in the
//      studio), Remix and Parts to the studio's own addresses; four
//      controls at rest. The stream an equal grid (foryougrid): the builds
//      of each row the same height, their controls level and on one line.
//   4. Like, Add a comment and Follow, signed out: each asks to sign in on
//      the spot, over the page, which stays where it was. Add a comment
//      opens the composer in the post (web/composer.js), its foot the
//      guidelines and the keys; Enter is a new line, Ctrl+Enter posts (here,
//      asks to sign in), what was typed is still there after, and Escape
//      closes it, the focus back on Add a comment.
//   5. 3D: the 3D button turns the model in its picture's place (its scene
//      asked for only then, and three.js too unless the hero's mark asked
//      for it first), Escape puts the picture back; on a laptop a
//      pointer brought to a picture and resting there turns it, and
//      leaving puts it back; a picture scrolled under a still pointer is
//      not turned (homefix, 12-19).
//   6. Try it here: nothing of the studio asked for before the tap; the tap
//      puts the studio in the post (/app?view=<id>). The page's own
//      prefetch of the engine for Start building (studio-ahead.js studioAhead)
//      is counted apart: bytes kept, no studio started. With --try-start, the
//      studio there starts, on the engine without threads (the page is not
//      cross-origin isolated): a deployment with this unit's deploy.sh and
//      src/boot/shell.html, a preview, not a local copy over an older one.
// --signed-in (a deployment whose checks' accounts may post: a preview or
// this machine's relay; never brickworks.diy): Ann shares a model of her
// own (in the checks' pool, ?tests=1) and Bea, signed in:
//   7. sees no line, the home's search whole in the first screen in one
//      row with Share a build to /app?share ("/" puts the cursor in it;
//      homefix, 2026-11-23), the first post begun over the window's foot,
//      and the tabs For you, Following and New, For you pressed, the arrows
//      moving along them; the header's search stepped back while the home's
//      is in view, so the screen shows one box, and back once it has gone
//      under the header, the bar not moved (sitelane);
//   8. likes Ann's post (counted at once and by the server) and takes it
//      back; comments on it in place with Ctrl+Enter (its line at once,
//      marked as going, then the server's, its count one; on the model);
//      replies to Ann's thread from its post in the feed (the reply under
//      the latest, its count, in the thread, the page not left);
//      follows Ann from it, and Following at once shows Ann's model (it
//      waits for the follow's answer); New puts Ann's newest first;
//   9. a visitor types a comment on Ann's post and presses Post, signs in
//      in the dialog that opens, and the comment goes from the same post,
//      the page where it was; their First steps then offered in a snackbar
//      over nothing, opening when pressed; then Like, signed in, goes at once.
//  10. another visitor presses Like on Ann's post, signs in in the dialog
//      that opens, and is back where they were with the like made, no
//      dialog over it, First steps offered after it in a snackbar (never
//      over the like, which waited behind them till 11-23).
// The accounts, Ann's model and her thread are deleted at the end.
//
// Pictures in --out. It passes when it ends "homefeed: all ok".
import { launch } from "./browser.mjs";
import { deleteAccounts, mintCode, mintSession, STORAGE_KEY } from "./session.mjs";
import { placed } from "./gallery_order.mjs";
import { madeVerdict } from "./feed_made.mjs";
import { mkdirSync, readFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
import path from "node:path";
import { fileURLToPath } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
if (!args.url) {
  console.error("homefeed_check: --url=<deployment> [--out=DIR] [--signed-in] [--try-start]");
  process.exit(2);
}
const site = String(args.url).replace(/\/+$/, "");
if (/^(?:www\.)?brickworks\.diy$/.test(new URL(site).host) && args["signed-in"]) {
  console.error("homefeed_check: --signed-in never on brickworks.diy");
  process.exit(2);
}
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const out = path.resolve(String(args.out || "shots/homefeed"));
mkdirSync(out, { recursive: true });
const bypass = process.env.BW_BYPASS || process.env.VERCEL_BYPASS || "";
const headers = bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};
const rand = randomBytes(4).toString("hex");

let failed = 0;
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
  return ok;
};
const errors = [];
const browser = await launch({ quiet: true, signedOut: true });

/// [selector] scrolled to the middle of the window at once, as a person
/// scrolls to what they mean to press; the page's place then.
async function centre(page, selector) {
  await page.waitForSelector(selector, { state: "attached", timeout: 30000 });
  return page.evaluate((wanted) => {
    document.querySelector(wanted)?.scrollIntoView({ block: "center", behavior: "instant" });
    return Math.round(scrollY);
  }, selector);
}

/// [selector] pressed where it is drawn, by a finger on a phone and the
/// pointer on a computer, never scrolled to first: what was under the
/// press, "" for nothing drawn there. Playwright's click scrolls a target
/// it finds moving, and that read as the page jumping (rel-m380). Pressed
/// once it has held still for three frames, as a person's press follows a
/// button that moved; how far it went first is said after the hit ("use
/// moved 0,48"). More "pressed use" opened no menu in 1 of 3 runs on 12-19
/// (homefix), its place read once and pressed at once.
async function pressAt(page, selector, touch) {
  const went = await page.evaluate(async (wanted) => {
    const at = () => {
      const box = document.querySelector(wanted)?.getBoundingClientRect();
      return box ? [Math.round(box.x), Math.round(box.y)] : null;
    };
    const first = at();
    let was = first;
    for (let frames = 0, still = 0; frames < 120 && still < 3; frames += 1) {
      await new Promise((done) => requestAnimationFrame(done));
      const now = at();
      still = now && was && now[0] === was[0] && now[1] === was[1] ? still + 1 : 0;
      was = now;
    }
    return first && was && (first[0] !== was[0] || first[1] !== was[1]) ? ` moved ${was[0] - first[0]},${was[1] - first[1]}` : "";
  }, selector).catch(() => "");
  const box = await page.locator(selector).first().boundingBox().catch(() => null);
  if (!box || !box.width || !box.height) return "";
  const x = box.x + box.width / 2;
  const y = box.y + box.height / 2;
  const hit = await page.evaluate(([px, py]) => {
    const at = document.elementFromPoint(px, py);
    return at ? `${at.localName}${at.dataset.follow ? "[data-follow]" : ""}${at.className && typeof at.className === "string" ? `.${at.className.trim().split(/\s+/)[0]}` : ""}` : "";
  }, [x, y]);
  if (touch) await page.touchscreen.tap(x, y);
  else await page.mouse.click(x, y);
  return `${hit}${went}`;
}

async function open(where, { width = 1280, height = 800, session = null, theme = "light", route = null } = {}) {
  const phone = width < 600;
  const context = await browser.newContext({ viewport: { width, height }, colorScheme: theme, extraHTTPHeaders: headers,
    ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
  if (route) await route(context);
  if (session) {
    await context.addInitScript(([name, value]) => {
      try {
        if (!localStorage.getItem(name)) localStorage.setItem(name, value);
      } catch { /* none kept */ }
    }, [STORAGE_KEY, JSON.stringify(session.kept)]);
  }
  const page = await context.newPage();
  const asked = [];
  // The home page's own fetch of the studio ahead of Start building
  // (web/studio-ahead.js studioAhead, webstart14): /app's page read for its
  // engine's addresses, and those files as the browser's prefetches (their
  // links' addresses, read at the check: Playwright gives a link prefetch no
  // type of its own). Only bytes kept for a click, nothing of a post's
  // studio started.
  asked.ahead = [];
  page.on("request", (request) => {
    const url = request.url();
    const path = new URL(url).pathname + new URL(url).search;
    const main = request.frame() === page.mainFrame();
    if (main && path === "/app" && request.resourceType() === "fetch") {
      asked.ahead.push(url);
    } else {
      asked.push(url);
    }
  });
  page.on("pageerror", (error) => errors.push(`${where}: ${error.message}`));
  // Each model the feed's replies gave the page, by id (the lists, the
  // shelves, latest, the challenge and Following): a post is judged by its
  // own model's fields (feed_made.mjs).
  const models = new Map();
  page.on("response", async (response) => {
    const url = new URL(response.url());
    if (url.origin !== new URL(site).origin || !/^\/api\/(?:share|people)$/.test(url.pathname)) return;
    const body = await response.json().catch(() => null);
    const walk = (value, depth) => {
      if (!value || typeof value !== "object" || depth > 6) return;
      if (Array.isArray(value)) return value.forEach((one) => walk(one, depth + 1));
      if (typeof value.id === "string" && /^[A-Za-z0-9]{10}$/.test(value.id) && "steps" in value) models.set(value.id, value);
      for (const one of Object.values(value)) walk(one, depth + 1);
    };
    walk(body, 0);
  });
  await page.addInitScript(() => {
    // Each post the page turned in 3D (web/landing.js html.dataset.feedTurn),
    // so a 3D asked for before its press names what turned it. The
    // document itself is watched: its <html> is not there yet here.
    window.__turned = [];
    new MutationObserver(() => {
      const id = document.documentElement?.dataset.feedTurn;
      if (id && window.__turned.at(-1) !== id) window.__turned.push(id);
    }).observe(document, { attributes: true, attributeFilter: ["data-feed-turn"], subtree: true });
    // And what moved, the largest first: each shift's time, size and what
    // it moved, from where to where (its first source), said when the page
    // moved more than the bar (homefix, 12-19).
    window.__shifts = 0;
    window.__moves = [];
    try {
      new PerformanceObserver((list) => {
        for (const entry of list.getEntries()) {
          if (entry.hadRecentInput) continue;
          window.__shifts += entry.value;
          const one = entry.sources?.[0];
          const node = one?.node;
          const named = node ? `${node.localName || "#text"}${node.id ? `#${node.id}` : ""}${typeof node.className === "string" && node.className
            ? `.${node.className.trim().split(/\s+/).slice(0, 2).join(".")}` : ""}${node.closest?.(".post")?.dataset.kind ? ` in a ${node.closest(".post").dataset.kind}` : ""}` : "?";
          const rect = (r) => (r ? `${Math.round(r.y)}+${Math.round(r.height)}` : "");
          window.__moves.push({ value: entry.value, said: `${entry.value.toFixed(3)} at ${Math.round(entry.startTime)} ms: ${named} `
            + `${rect(one?.previousRect)} to ${rect(one?.currentRect)}, scrolled ${Math.round(scrollY)}` });
        }
      }).observe({ type: "layout-shift", buffered: true });
    } catch { /* none */ }
  });
  await page.goto(site + where, { waitUntil: "load", timeout: 60000 });
  await page.waitForFunction(() => document.documentElement.dataset.feedLive, null, { timeout: 45000 }).catch(() => null);
  return { context, page, asked, models };
}

async function until(page, test, what, seconds = 30, arg = null) {
  const got = await page.waitForFunction(test, arg, { timeout: seconds * 1000 }).then((one) => one.jsonValue(), () => null);
  if (got === null && what) throw new Error(`${what}: not within ${seconds} s`);
  return got;
}

async function api(pathname, { method = "GET", token, body } = {}) {
  const sent = { ...headers, accept: "application/json" };
  if (token) sent.authorization = `Bearer ${token}`;
  if (body) sent["content-type"] = "application/json";
  const reply = await fetch(site + pathname, { method, headers: sent, body: body ? JSON.stringify(body) : undefined });
  return { status: reply.status, body: await reply.json().catch(() => ({})) };
}

const shot = (page, name) => page.screenshot({ path: path.join(out, name) }).catch(() => null);
const dialogOpen = (page) => until(page, () => Boolean(document.querySelector("dialog.sign-in[open]")), null, 10);
async function closeDialog(page) {
  await page.keyboard.press("Escape");
  await until(page, () => !document.querySelector("dialog.sign-in[open]") || null, null, 10);
}

/// The first build post's own parts, as drawn.
const buildPost = (page, id = "") => page.evaluate((wanted) => {
  const post = wanted ? document.querySelector(`#stream > .post.build[data-id="${wanted}"]`)
    : document.querySelector("#stream > .post.build");
  if (!post) return null;
  // A studio link's address is in data-app until a person points at it
  // (crawlcut, web/theme.js); every other link's is its href.
  const href = (sel) => post.querySelector(sel)?.dataset.app || post.querySelector(sel)?.getAttribute("href") || "";
  return {
    id: post.dataset.id,
    picture: Boolean(post.querySelector(".post-pic img[width][height]")),
    who: post.querySelector(".post-who .who")?.textContent.trim() || "",
    follow: Boolean(post.querySelector("button[data-follow]")),
    made: [...post.querySelectorAll(".post-made a[data-made]")].map((one) => one.getAttribute("href")),
    kinds: [...post.querySelectorAll(".post-made a[data-made]")].map((one) => one.dataset.made),
    like: post.querySelector("[data-like]")?.getAttribute("aria-pressed") || "",
    likes: post.querySelector("[data-like] .n")?.textContent.trim() || "0",
    say: Boolean(post.querySelector(".post-acts [data-say]")),
    share: Boolean(post.querySelector("[data-share]")),
    verbs: [href('[data-verb="open"]'), href('[data-verb="remix"]'), href('[data-verb="build"]'), href('[data-verb="parts"]')],
    page: href(".post-title a"),
    said: post.querySelector(".said-room")?.textContent.trim() || "",
  };
}, id);

// The way into the studio every model's card has (web/card.js goLink,
// homefix): Build it, the guided build, where it has steps, else Open in
// the studio, a copy of your own, as a model's page's; Remix (that copy)
// and Parts in More.
const verbsRight = (one) => one && one.verbs[1] === `/app?copy=${one.id}` && /\/m\/[A-Za-z0-9]{10}#parts$/.test(one.verbs[3])
  && (one.verbs[2] ? one.verbs[2] === `/app?view=${one.id}&build` && !one.verbs[0] : one.verbs[0] === `/app?copy=${one.id}`);

const people = {};
let modelId = "";
let threadId = 0;
let threadPost = 0;
try {
  // --- 1. As served ---------------------------------------------------------
  console.log(`homefeed: ${site}`);
  const served = await (await fetch(`${site}/`, { headers })).text();
  const feed = /<!--feed-->([\s\S]*?)<!--\/feed-->/.exec(served)?.[1] || "";
  const posts = [...feed.matchAll(/<article class="post (\w+)"/g)].map((one) => one[1]);
  const builds = [...feed.matchAll(/<article class="post build" data-kind="build" data-id="([A-Za-z0-9]{10})"/g)].map((one) => one[1]);
  // Its ways into the studio carry the model in data-app, their href the
  // studio's bare one, so a crawler never opens a studio (crawlcut).
  check(`1. served: ${posts.length} posts in the page (${posts.join(", ")}), each build linked for a crawler, no studio linked with a model`,
    posts.length >= 4 && builds.length >= 2 && builds.every((id) => feed.includes(`<a href="/m/${id}" data-press="post_title">`)
      && feed.includes(`data-app="/app?copy=${id}"`) && /data-verb="(?:build|open)"/.test(feed))
    && !/href="\/app\?(?:[^"]*&amp;)?(?:view|copy|new|library|parts)=/.test(feed));
  check(`   one picture asked for at once, the rest lazy: ${(feed.match(/loading="eager"/g) || []).length} eager, `
    + `${(feed.match(/loading="lazy"/g) || []).length} lazy`, (feed.match(/loading="eager"/g) || []).length === 1);

  // --- 1b. Pictures that fail (uxaudit8 #8) ---------------------------------
  // Storage answered 429 and 502 in bursts on 12-10, and the home showed
  // broken-image icons, a model's name in alt text over its Tested badge
  // and grey avatar circles for as long. Every picture the server makes
  // (/m/, /api/, /library/, /u/) answered 502 here: once, each comes on the
  // page's one retry a second later; every time, none in sight is left
  // broken, each in its place's calm face (web/theme.js). At 1440 dark, as
  // uxaudit8's picture.
  for (const [how, fails] of [["once", 1], ["always", Infinity]]) {
    const failed = new Map();
    const route = (context) => context.route((url) => /^\/(m|api|library|u)\//.test(url.pathname) && url.origin === new URL(site).origin,
      async (request) => {
        if (request.request().resourceType() !== "image") return request.continue();
        const url = request.request().url();
        const times = failed.get(url) || 0;
        if (times >= fails) return request.continue();
        failed.set(url, times + 1);
        return request.fulfill({ status: 502, contentType: "application/json", body: '{"error":"storage GET webp: 502"}' });
      });
    const { context, page } = await open("/", { width: 1440, height: 900, theme: "dark", route });
    // Down the page and back, so the lazy pictures are asked for too.
    const tall = await page.evaluate(() => document.documentElement.scrollHeight);
    for (let y = 0; y < Math.min(tall, 9000); y += 700) {
      await page.evaluate((top) => window.scrollTo(0, top), y);
      await page.waitForTimeout(350);
    }
    await page.waitForTimeout(2500);
    await page.evaluate(() => window.scrollTo(0, 0));
    await page.waitForTimeout(800);
    await shot(page, `pictures_fail_${how}_1440_dark.png`);
    const seen = await page.evaluate(() => {
      const imgs = [...document.querySelectorAll("img")].filter((img) => img.complete && img.getAttribute("src")
        && getComputedStyle(img).visibility !== "hidden" && img.getClientRects().length);
      return { asked: imgs.length, broken: imgs.filter((img) => img.naturalWidth === 0).map((img) => img.getAttribute("src")).slice(0, 4),
        brokenN: imgs.filter((img) => img.naturalWidth === 0).length,
        faces: document.querySelectorAll(".picture-none, .avatar[data-face].minifig").length };
    });
    const hit = [...failed.values()].length;
    check(`1b. pictures failing ${how}: ${hit} picture addresses answered 502, ${seen.asked} pictures shown, `
      + `${seen.brokenN} left broken${seen.brokenN ? ` (${seen.broken.join(", ")})` : ""}, ${seen.faces} calm faces`,
      hit > 0 && seen.brokenN === 0 && (how === "once" ? seen.faces === 0 : seen.faces > 0));
    await context.close();
  }

  for (const [label, width, height] of [["phone", 390, 844], ["laptop", 1280, 800]]) {
    // --- 2. The first screen ------------------------------------------------
    const { context, page, asked, models } = await open("/", { width, height });
    const first = await page.evaluate(() => {
      const band = document.getElementById("home");
      const start = band?.querySelector('a[href^="/app"]');
      const post = document.querySelector("#stream > .post:not(.skeleton)");
      return { line: band?.querySelector(".lede, p")?.textContent.trim() || "", band: Boolean(band?.offsetHeight),
        start: start ? start.getBoundingClientRect().bottom <= innerHeight : false,
        first: post ? Math.round(post.getBoundingClientRect().top + scrollY) : -1,
        tabs: Boolean(document.getElementById("feed-tabs")?.offsetHeight), share: Boolean(document.getElementById("share-build")?.offsetHeight),
        // The beta strip's room over the page (pagebar): the first post is
        // measured under it, as gallery_flow measures its first picture.
        strip: document.documentElement.hasAttribute("data-betabar") ? Math.round(parseFloat(getComputedStyle(document.body).paddingTop) || 0) : 0 };
    });
    check(`2. ${label}: the line "${first.line.slice(0, 60)}…", Start building in view, the first post at ${first.first} px`
      + `${first.strip ? ` (${first.first - first.strip} under the beta strip)` : ""}, no tabs or Share`,
      first.band && first.start && first.first >= 0 && (width >= 600 || first.first - first.strip <= height * 1.3) && !first.tabs && !first.share);
    await shot(page, `first-${label}.png`);

    // --- 3. A build's post --------------------------------------------------
    // Its made pills are what its model owes (feed_made.mjs): none for one
    // built by hand, of one step, with nothing that moves (the feed's newest
    // real build on rel-m541, 3bsgsHe5Du, wanted one and failed), the
    // assistant's, its moves or its steps otherwise. Its model is the one a
    // feed reply gave the page, its answer read a moment after it came.
    const one = await buildPost(page);
    for (let waited = 0; one && !models.has(one.id) && waited < 10; waited += 1) await page.waitForTimeout(500);
    const made = madeVerdict(one && models.get(one.id), one?.kinds);
    check(`3. ${label}: "${one?.who}"'s post: picture ${one?.picture}, Follow ${one?.follow}, ${made.said}${one?.made.length
      ? ` (${one.made.join(" ")})` : ""}, like/comments/share, verbs ${one?.verbs.join(" ")}`, Boolean(one) && one.picture && one.follow
      && made.ok && one.made.every((href) => /^\/docs\/[a-z-]+$/.test(href)) && one.say && one.share && verbsRight(one));
    // A card at rest (feedcards, APP_UX13): four controls in its words
    // (like, comments, its way into the studio, More), Remix, Parts, Share
    // and Follow in More (homefix, 12-19: its Build it and Open in the
    // studio both made five); no count says 0; nothing said yet, no
    // comment box; the month's challenge as tall as what it says; and on a
    // phone two builds' pictures in the first two screens.
    const rest = await page.evaluate(() => {
      const shown = (el) => {
        for (let at = el; at; at = at.parentElement) {
          const s = getComputedStyle(at);
          if (s.display === "none" || s.visibility === "hidden" || Number(s.opacity) === 0) return false;
          if (at.parentElement?.tagName === "DETAILS" && !at.parentElement.open && at.tagName !== "SUMMARY") return false;
        }
        return el.getBoundingClientRect().width > 0;
      };
      const posts = [...document.querySelectorAll("#stream > .post:not(.skeleton)")];
      const builds = posts.filter((post) => post.dataset.kind === "build");
      const controls = builds.map((post) => [...post.querySelectorAll(".post-words button, .post-words summary, .post-words a.cta, "
        + ".post-words a.icon-btn, .post-words a.pill")].filter((el) => shown(el) && !el.closest(".post-talk")).length);
      const zeros = posts.filter((post) => /(^|[^\d.,:])0(?![\d.,:])/.test(post.innerText)).map((post) => post.dataset.kind);
      const prompts = builds.filter((post) => !post.querySelector(".said-line") && [...post.querySelectorAll(".said-none, .post-say")].some(shown)).length;
      const challenge = posts.find((post) => post.dataset.kind === "challenge");
      const words = challenge?.querySelector(".post-words");
      const empty = words ? Math.round(challenge.getBoundingClientRect().bottom - Math.max(...[...words.children].filter(shown)
        .map((kid) => kid.getBoundingClientRect().bottom)) - parseFloat(getComputedStyle(words).paddingBottom) - 1) : null;
      // A stranger's home opens on its welcome (#424, the owner's), and the
      // feed's screens are counted from where the welcome ends; its own
      // height is step 2's bar (the first post within 1.3 windows).
      const hero = document.documentElement.dataset.signed === "in" ? null : document.querySelector(".home-hero");
      const welcome = hero && shown(hero) ? hero.getBoundingClientRect().bottom + scrollY : 0;
      const inTwo = builds.filter((post) => post.querySelector(".post-pic").getBoundingClientRect().bottom + scrollY - welcome
        <= 2 * innerHeight).length;
      // An equal grid (foryougrid): the builds of a row the same height,
      // their controls level, and on one line; every build card, in
      // whatever row, the same height (a row taller only by what else
      // sits in it). Rows by their top.
      const rows = new Map();
      for (const post of posts) {
        const top = Math.round(post.getBoundingClientRect().top + scrollY);
        rows.set(top, [...(rows.get(top) || []), post]);
      }
      const spread = (list) => (list.length ? Math.max(...list) - Math.min(...list) : 0);
      let uneven = 0;
      let wide = 0;
      for (const row of rows.values()) {
        const inRow = row.filter((post) => post.dataset.kind === "build");
        if (inRow.length > 1) wide += 1;
        const heights = inRow.map((post) => Math.round(post.getBoundingClientRect().height));
        const acts = inRow.map((post) => Math.round(post.querySelector(".post-acts").getBoundingClientRect().top));
        uneven = Math.max(uneven, spread(heights), spread(acts));
      }
      const lines = builds.map((post) => {
        const acts = post.querySelector(".post-acts");
        return Math.round(acts.getBoundingClientRect().height / Math.max(1, acts.querySelector("[data-like]").getBoundingClientRect().height));
      });
      return { controls, zeros, prompts, empty, inTwo, welcome: Math.round(welcome), rows: rows.size, wide, uneven,
        lines: Math.max(0, ...lines) };
    });
    check(`   at rest: controls in each build's words ${rest.controls.join(" ")}, 4 at most; posts showing a 0: ${rest.zeros.join(" ") || "none"}; `
      + `an empty comment box on ${rest.prompts}; the challenge ${rest.empty ?? "-"} px emptier than its words`
      + `${width < 600 ? `; ${rest.inTwo} builds' pictures in the first two screens${rest.welcome ? ` after the welcome (its end at ${rest.welcome} px)` : ""}` : ""}`,
      rest.controls.length >= 2 && rest.controls.every((n) => n <= 4) && !rest.zeros.length && rest.prompts === 0
      && (rest.empty === null || rest.empty < 40) && (width >= 600 || rest.inTwo >= 2));
    check(`   an equal grid: ${rest.rows} rows (${rest.wide} with two builds or more), the builds of a row ${rest.uneven} px apart `
      + `in height or controls; their controls on ${rest.lines} line`,
      rest.uneven === 0 && rest.lines === 1 && (width < 700 || rest.wide >= 1));

    // --- 4. Signed out, each asks to sign in on the spot ------------------
    const id = one?.id || "";
    const at = await page.evaluate((wanted) => {
      document.querySelector(`#stream > .post.build[data-id="${wanted}"]`)?.scrollIntoView({ block: "center" });
      return Math.round(scrollY);
    }, id);
    await page.click(`#stream > .post.build[data-id="${id}"] [data-like]`);
    const likeAsks = await dialogOpen(page);
    await closeDialog(page);
    const after = await buildPost(page, id);
    check(`4. ${label}: Like asks to sign in (${Boolean(likeAsks)}), and closed changes nothing (${after?.like}, ${after?.likes} likes)`,
      Boolean(likeAsks) && after?.like === one.like && after?.likes === one.likes);
    const said = `#stream > .post.build[data-id="${id}"] .post-talk`;
    await page.click(`#stream > .post.build[data-id="${id}"] .post-acts [data-say]`);
    const box = await until(page, (wanted) => document.activeElement?.id === `say-${wanted}` || null, null, 10, id);
    await page.keyboard.type(`What a build`);
    // Enter is a new line, never a post: no dialog, the words still there.
    await page.keyboard.press("Enter");
    await page.keyboard.type(`${rand}`);
    const enterAsked = await until(page, () => (document.querySelector("dialog.sign-in[open]") ? true : null), null, 2);
    const foot = await page.evaluate((s) => document.querySelector(`${s} form.composer .composer-foot`)?.textContent || "", said);
    await page.keyboard.press(process.platform === "darwin" ? "Meta+Enter" : "Control+Enter");
    const sayAsks = await dialogOpen(page);
    await closeDialog(page);
    const kept = await page.inputValue(`#say-${id}`).catch(() => "");
    check(`   the comment button opens the composer in the post (${Boolean(box)}), its foot "${foot}"; Enter is a new line (no sign-in: ${!enterAsked}); `
      + `Ctrl+Enter asks to sign in (${Boolean(sayAsks)}), the words kept: "${kept.replace(/\n/g, "⏎")}"`,
      Boolean(box) && /guidelines/i.test(foot) && !enterAsked && Boolean(sayAsks) && kept === `What a build\n${rand}`);
    await page.focus(`#say-${id}`);
    await page.keyboard.press("Escape");
    const closed = await until(page, (s) => (document.querySelector(`${s} form.composer`)?.hidden
      && document.activeElement?.matches("[data-say]") ? true : null), null, 5, said);
    check(`   Escape closes it, the focus back on the comment button (${Boolean(closed)})`, Boolean(closed));
    // Follow is in the post's More (feedcards), with Remix, Build it, Parts
    // and Share: More brought to the middle first, as a person scrolls to
    // it, and the page's place read there; then More pressed and, once its
    // menu has risen in (site.css drop), Follow, each where it is drawn as
    // a finger or a pointer presses it. Playwright's click found Follow
    // still rising, retried, and on its third try scrolled it to the
    // window's top or middle itself: rel-m380's "708 then 1013" was that,
    // not the page (feedfix's hand walk: 746 then 746 at 390, 794 then 794
    // at 1280). Read again after the ask closes, by Escape here.
    const more = `#stream > .post.build[data-id="${id}"] .post-more`;
    const followAt = await centre(page, `${more} > summary`);
    const moreHit = await pressAt(page, `${more} > summary`, width < 600);
    const risen = await until(page, (s) => {
      const list = document.querySelector(`${s}[open] > .menu-list`);
      return list && list.getAnimations().every((one) => one.playState !== "running") ? true : null;
    }, null, 5, more);
    const followHit = risen ? await pressAt(page, `${more} button[data-follow]`, width < 600) : "";
    const followAsks = await dialogOpen(page);
    await closeDialog(page);
    const still = await page.evaluate(() => Math.round(scrollY));
    check(`   More opens its menu (${Boolean(risen)}, pressed ${moreHit}), Follow in it asks to sign in (${Boolean(followAsks)}, `
      + `pressed ${followHit}); the page stayed where it was (${followAt} before More, ${still} after the ask closed)`,
      Boolean(risen) && Boolean(followAsks) && Math.abs(still - followAt) <= 2);

    // --- 5. 3D ----------------------------------------------------------------
    // A picture that comes under a still pointer, the page scrolled under it
    // by the wheel, is not a pointer resting on it (homefix, 12-19: a
    // laptop's 3D was asked for before its press, the pointer left on the
    // page by the steps before as the page was scrolled): the pointer put
    // in the second post's head, just over its picture, and the page
    // scrolled 60 px under it.
    const second = await page.evaluate(() => [...document.querySelectorAll("#stream > .post.build")][1]?.dataset.id || "");
    if (width >= 600 && second) {
      const spot = await page.evaluate((wanted) => {
        const pic = document.querySelector(`#stream > .post.build[data-id="${wanted}"] .post-pic`);
        pic.scrollIntoView({ block: "center", behavior: "instant" });
        const box = pic.getBoundingClientRect();
        return { x: Math.round(box.left + box.width / 2), y: Math.round(box.top - 12) };
      }, second);
      await page.mouse.move(spot.x, spot.y);
      await page.waitForTimeout(300);
      await page.evaluate(() => window.scrollBy({ top: 60, behavior: "instant" }));
      await page.waitForTimeout(1500);
      const under = await page.evaluate(([x, y]) => Boolean(document.elementFromPoint(x, y)?.closest(".post-pic")), [spot.x, spot.y]);
      const turnedStill = await page.evaluate(() => document.documentElement.dataset.feedTurn || "");
      check(`5. ${label}: a picture scrolled under a still pointer (under it: ${under}) is not turned (${turnedStill || "none"})`,
        under && !turnedStill);
    }
    // Nothing of a post's 3D before its tap: no model's scene, not the 3D
    // view's stylesheet and not three.js (web/viewer3d.js), which nothing
    // on the home's first screen asks for since the hero became the
    // studio's loop (herostudio, 2026-11-26).
    const early = asked.filter((url) => /\/viewer3d\.js|\/scene\.json|\/view3d\.css/.test(new URL(url).pathname));
    const before3d = early.length;
    const turnedBefore = await page.evaluate(() => window.__turned.join(" "));
    const said3d = early.length ? `${early.map((url) => new URL(url).pathname).join(" ")}; turned: ${turnedBefore || "none"}` : "nothing";
    // The picture's 3D button, at its foot (web/home-feed.js, the card's
    // .turn): brought to the middle first, where neither the sticky header
    // nor the beta bar at the window's foot is over it.
    await centre(page, `#stream > .post.build[data-id="${id}"] .post-pic button.turn[data-turn]`);
    await page.click(`#stream > .post.build[data-id="${id}"] .post-pic button.turn[data-turn]`);
    const turned = await until(page, () => (window.brickworks3d?.state === "ready" ? document.documentElement.dataset.feedTurn || "?" : null),
      null, 60);
    const canvas = await page.evaluate(() => Boolean(document.querySelector("#stream .post-pic .view3d.shown canvas")));
    await shot(page, `turn-${label}.png`);
    await page.keyboard.press("Escape");
    const back = await until(page, () => (!document.querySelector("#stream .view3d") ? true : null), null, 10);
    check(`5. ${label}: nothing of a post's 3D asked before (${said3d}); 3D turns it in place (${turned}, canvas ${canvas}); Escape puts the picture back (${Boolean(back)})`,
      before3d === 0 && turned === id && canvas && Boolean(back));
    if (width >= 600) {
      await page.locator(`#stream > .post.build[data-id="${second}"] .post-pic img`).scrollIntoViewIfNeeded();
      await page.hover(`#stream > .post.build[data-id="${second}"] .post-pic img`);
      const hovered = await until(page, () => document.documentElement.dataset.feedTurn || null, null, 5);
      await page.mouse.move(2, 2);
      const left = await until(page, () => (!document.documentElement.dataset.feedTurn ? true : null), null, 5);
      check(`   a pointer resting on a picture turns it (${hovered}), leaving puts it back (${Boolean(left)})`, hovered === second && Boolean(left));
    }

    // --- 6. Try it here -------------------------------------------------------
    const tryId = await page.evaluate(() => document.querySelector("#stream [data-try]")?.dataset.try || "");
    if (!tryId) {
      check(`6. ${label}: a Try it here post in the first page`, false);
    } else {
      const prefetched = new Set(await page.evaluate(() => [...document.querySelectorAll("head link[rel=prefetch]")].map((link) => link.href)));
      for (const url of asked.filter((url) => prefetched.has(url))) asked.ahead.push(url);
      const studioBefore = asked.filter((url) => !prefetched.has(url)
        && /\/app(?:\?|$)|\/b\/[^/]+\/|\/e\/[^/]+\//.test(new URL(url).pathname + new URL(url).search)).length;
      await page.locator("#stream [data-try]").scrollIntoViewIfNeeded();
      await page.click("#stream [data-try]");
      const framed = await until(page, () => document.querySelector("#stream [data-try-stage] iframe")?.getAttribute("src") || null, null, 10);
      check(`6. ${label}: nothing of the studio asked before the tap (${studioBefore}; fetched ahead of Start building: ${asked.ahead.length}); the tap puts it in the post (${framed})`,
        studioBefore === 0 && framed === `/app?view=${tryId}`);
      if (args["try-start"]) {
        const engine = await until(page, () => {
          const frame = document.querySelector("#stream [data-try-stage] iframe");
          try {
            const there = frame.contentWindow;
            return there.location.pathname === "/app" && there.brickworksEngine
              ? { threads: there.brickworksEngine.threads, shared: there.brickworksEngine.shared } : null;
          } catch {
            return null;
          }
        }, null, 60);
        const started = await until(page, () => {
          const there = document.querySelector("#stream [data-try-stage] iframe")?.contentWindow;
          try {
            return there?.document.getElementById("boot")?.classList.contains("done") ? true : null;
          } catch {
            return null;
          }
        }, null, 240);
        await shot(page, `try-${label}.png`);
        check(`   with --try-start: the studio in the post starts on the engine without threads (${JSON.stringify(engine)}), its boot gone (${Boolean(started)})`,
          engine && engine.threads === false && engine.shared === false && Boolean(started));
      }
    }
    const moved = await page.evaluate(() => window.__shifts);
    const moves = moved > 0.01 ? await page.evaluate(() => [...window.__moves].sort((a, b) => b.value - a.value).slice(0, 4).map((one) => one.said)) : [];
    check(`   ${label}: the page moved ${moved.toFixed(3)} with no press${moves.length ? ` (${moves.join("; ")})` : ""}`, moved <= 0.01);
    await context.close();
  }

  // --- 7-9. Signed in -----------------------------------------------------------
  if (args["signed-in"]) {
    const emails = Object.fromEntries(["ann", "bea", "cy"].map((who) => [who, `delivered+bw-feed-${who}-${rand}@resend.dev`]));
    for (const who of ["ann", "bea"]) {
      people[who] = await mintSession(emails[who]);
      const made = await api("/api/people?op=profile", { method: "POST", token: people[who].access_token,
        body: { handle: `hf-${who}-${rand}`, name: `${who === "ann" ? "Ann" : "Bea"} Feed` } });
      check(`${who}'s profile @hf-${who}-${rand}: ${made.status}`, made.status === 200);
    }
    const picture = readFileSync(path.join(root, "web/share.png")).toString("base64");
    const ldraw = `0 Feed tower\r\n0 Name: feed.ldr\r\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\r\n0 STEP\r\n`
      + `1 1 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\r\n0 STEP\r\n0 // homefeed check ${rand}\r\n`;
    const shared = await api("/api/share", { method: "POST", token: people.ann.access_token,
      body: { name: `Feed tower ${rand}`, author: "Ann Feed", model: ldraw, image: picture, listed: true } });
    modelId = shared.body.id || "";
    check(`Ann's tower /m/${modelId}: ${shared.status}`, shared.status === 201 && /^[A-Za-z0-9]{10}$/.test(modelId));
    const started = await api("/api/people?op=talk_start&tests=1", { method: "POST", token: people.ann.access_token,
      body: { board: "help", title: `How do I hide a gear? ${rand}`, body: `The homefeed check's thread ${rand}.` } });
    threadId = Number(started.body.thread?.id) || 0;
    threadPost = Number(started.body.post?.id) || 0;
    check(`Ann's thread ${threadId}: ${started.status}`, started.status === 201 && threadId > 0);

    // 7. The page as Bea has it.
    const { context, page } = await open("/?tests=1", { session: people.bea });
    const shown = await page.evaluate(() => {
      const bar = document.querySelector("#beta-bar.shown");
      const foot = bar && bar.getBoundingClientRect().top > innerHeight / 2 ? bar.getBoundingClientRect().top : innerHeight;
      const box = (el) => (el && el.offsetHeight ? el.getBoundingClientRect() : null);
      const field = box(document.getElementById("find-q"));
      const share = box(document.getElementById("share-build"));
      const post = box(document.querySelector("#stream > .post:not(.skeleton)"));
      return {
        line: Boolean(document.querySelector("#home .lede")?.offsetHeight),
        search: Boolean(field && field.top >= 0 && field.bottom <= foot && field.width >= 240),
        row: Boolean(field && share && Math.abs(field.top - share.top) < 2),
        first: post ? Math.round(post.top) : -1,
        foot: Math.round(foot),
        share: share ? document.getElementById("share-build").getAttribute("href") : "",
        tabs: [...document.querySelectorAll("#feed-tabs [role=tab]")].map((tab) => `${tab.textContent.trim()}${tab.getAttribute("aria-selected") === "true" ? "*" : ""}`),
      };
    });
    await page.keyboard.press("/");
    const slash = await page.evaluate(() => document.activeElement?.id || "");
    await page.keyboard.press("Escape");
    await page.evaluate(() => document.activeElement?.blur());
    check(`7. signed in: no line (${!shown.line}), the search in view (${shown.search}) beside Share a build (${shown.row}) to ${shown.share}, "/" to ${slash || "nothing"}, `
      + `the first post at ${shown.first} px (foot ${shown.foot}), tabs ${shown.tabs.join(" ")}`,
      !shown.line && shown.search && shown.row && slash === "find-q" && shown.first >= 0 && shown.first < shown.foot - 100
      && shown.share === "/app?share" && shown.tabs.join() === "For you*,Following,New");
    // One search box a screen (sitelane): the header's hidden while the
    // home's is in view, back once that has gone under the header, and the
    // bar's items where they were.
    // The nav's place in the bar (the bar itself is lower at the page's top
    // on a deployment with the beta's strip over it, which scrolls away).
    const headBox = () => page.evaluate(() => {
      const form = document.querySelector(".site-head form[data-site-search]");
      const bar = document.querySelector(".site-head .bar")?.getBoundingClientRect();
      const nav = document.querySelector(".site-head .nav")?.getBoundingClientRect();
      return { ceded: form?.dataset.ceded || "", seen: Boolean(form && getComputedStyle(form).visibility !== "hidden"),
        nav: nav && bar ? `${Math.round(nav.left - bar.left)},${Math.round(nav.top - bar.top)}` : "" };
    });
    await until(page, () => document.querySelector(".site-head form[data-site-search]")?.dataset.ceded || null, null, 10);
    const atTop = await headBox();
    await page.evaluate(() => scrollTo(0, document.querySelector("#home .home-acts").getBoundingClientRect().bottom + scrollY + 10));
    // Shown from its first frame back (its fade's first frame is still the
    // hidden one, so read once it has begun).
    await until(page, () => {
      const form = document.querySelector(".site-head form[data-site-search]");
      return form?.dataset.ceded === "no" && getComputedStyle(form).visibility !== "hidden" ? true : null;
    }, null, 5);
    const under = await headBox();
    await page.evaluate(() => scrollTo(0, 0));
    const back = await until(page, () => (document.querySelector(".site-head form[data-site-search]")?.dataset.ceded === "yes" ? true : null), null, 5);
    check(`7. one search a screen: the header's at the top ${atTop.seen ? "SHOWN" : "hidden"} (${atTop.ceded}), under the home's `
      + `${under.seen ? "shown" : "HIDDEN"} (${under.ceded}), at the top again ${back ? "hidden" : "SHOWN"}; the bar at ${atTop.nav} then ${under.nav}`,
      !atTop.seen && atTop.ceded === "yes" && under.seen && under.ceded === "no" && Boolean(back) && atTop.nav === under.nav);
    await page.focus("#tab-foryou");
    await page.keyboard.press("ArrowRight");
    const arrowed = await until(page, () => (document.documentElement.dataset.feedTab === "following"
      && document.activeElement?.id === "tab-following" ? true : null), null, 30);
    check(`   the right arrow shows Following (${Boolean(arrowed)})`, Boolean(arrowed));
    await page.click("#tab-foryou");
    await until(page, () => (document.documentElement.dataset.feedTab === "foryou" && document.querySelector("#stream > .post.build") ? true : null),
      "For you drawn again", 30);
    await shot(page, "signed-in.png");

    // 8. Ann's post: like, comment, follow.
    const findAnn = async () => {
      for (let i = 0; i < 4; i += 1) {
        if (await page.$(`#stream > .post.build[data-id="${modelId}"]`)) return true;
        if (!(await page.isVisible("#feed-more"))) return false;
        await page.click("#feed-more");
        await page.waitForTimeout(1500);
      }
      return Boolean(await page.$(`#stream > .post.build[data-id="${modelId}"]`));
    };
    if (!check(`8. Ann's tower is in Bea's For you`, await findAnn())) throw new Error("no post of Ann's to press");
    const sel = `#stream > .post.build[data-id="${modelId}"]`;
    await page.locator(sel).scrollIntoViewIfNeeded();
    await page.click(`${sel} [data-like]`);
    const liked = await until(page, (s) => {
      const button = document.querySelector(`${s} [data-like]`);
      return button?.getAttribute("aria-pressed") === "true" && !button.disabled ? button.querySelector(".n")?.textContent.trim() || "?" : null;
    }, null, 20, sel);
    // Asked by the run's own word (her tower's name), not newest's first page, which other runs' models can fill.
    const heard = await api(`/api/share?op=list&page=1&sort=newest&mine=1&tests=1&q=${rand}`, { token: people.bea.access_token });
    const there = (heard.body.models || []).find((m) => m.id === modelId);
    check(`   Like: pressed, ${liked} like; the server has it (${there?.liked}, ${there?.likes})`, liked === "1" && there?.liked === true && there?.likes === 1);
    await page.click(`${sel} [data-like]`);
    const unliked = await until(page, (s) => (document.querySelector(`${s} [data-like]`)?.getAttribute("aria-pressed") === "false"
      && !document.querySelector(`${s} [data-like]`).disabled ? true : null), null, 20, sel);
    check(`   pressed again, taken back (${Boolean(unliked)})`, Boolean(unliked));
    await page.click(`${sel} .post-acts [data-say]`);
    await page.fill(`#say-${modelId}`, `Lovely tower ${rand}`);
    await page.keyboard.press("Control+Enter");
    // At once, before the server has answered: the line, marked as going.
    const pendingLine = await until(page, (s) => document.querySelector(`${s} .said-line.pending`)?.textContent || null, null, 5, sel);
    const listed = await until(page, (s) => (!document.querySelector(`${s} .said-line.pending`)
      && (/Posted/.test(document.querySelector(`${s} .said-heard`)?.textContent || "") && document.querySelector(`${s} form.composer`)?.hidden === true)
      ? [...document.querySelectorAll(`${s} .said-lines li`)].map((li) => li.textContent).join(" | ") : null), null, 30, sel);
    const comments = await api(`/api/people?op=comments&id=${modelId}`);
    const counted = await page.evaluate((s) => document.querySelector(`${s} .post-acts [data-say] .n`)?.textContent || "", sel);
    const folded = await page.evaluate((s) => document.activeElement?.matches(`${s} [data-say]`) && !document.querySelector(`${s} .composer-said`)?.textContent, sel);
    check(`   a comment in place: at once "${pendingLine}", then "${listed}"; on the model too (${(comments.body.comments || []).length}); its count ${counted}; the box folded, focus on Add a comment (${folded})`,
      folded && String(listed).includes(`Lovely tower ${rand}`) && (comments.body.comments || []).some((one) => one.body === `Lovely tower ${rand}`)
      && counted === "1");
    await shot(page, "commented.png");
    // Ann's thread, as a post of the feed: Reply opens the composer there,
    // the reply under the latest, the thread's page left alone.
    const tsel = `#stream > .post.talk[data-thread="${threadId}"]`;
    if (check(`   Ann's thread is in Bea's For you`, Boolean(threadId) && Boolean(await page.$(tsel)))) {
      const at = page.url();
      await page.locator(tsel).scrollIntoViewIfNeeded();
      await page.click(`${tsel} [data-reply-thread]`);
      await until(page, (s) => document.activeElement?.matches(`${s} form.composer textarea`) || null, "the reply's box", 10, tsel);
      await page.keyboard.type(`Try a 1 x 2 plate under it ${rand}`);
      await page.keyboard.press("Control+Enter");
      const replied = await until(page, (s) => ((/Posted/.test(document.querySelector(`${s} .said-heard`)?.textContent || "") && document.querySelector(`${s} form.composer`)?.hidden === true)
        ? [...document.querySelectorAll(`${s} .said-lines li`)].map((li) => li.textContent).join(" | ") : null), null, 30, tsel);
      const thread = await api(`/api/people?op=talk_thread&id=${threadId}&tests=1`);
      const tally = await page.evaluate((s) => document.querySelector(`${s} [data-replies]`)?.textContent.trim() || "", tsel);
      check(`   a reply in the Talk post: "${replied}", ${tally}; in the thread (${(thread.body.posts || []).length} posts); still on ${new URL(page.url()).pathname}`,
        String(replied).includes(`1 x 2 plate under it ${rand}`) && /1/.test(tally) && page.url() === at
        && (thread.body.posts || []).some((one) => one.body === `Try a 1 x 2 plate under it ${rand}`));
      await shot(page, "replied.png");
    }
    // Follow, from the post's More.
    await page.click(`${sel} .post-more > summary`);
    await page.click(`${sel} .post-more button[data-follow]`);
    const followed = await until(page, (s) => (document.querySelector(`${s} button[data-follow]`)?.getAttribute("aria-pressed") === "true" ? true : null),
      null, 20, sel);
    await page.click("#tab-following");
    const inFollowing = await until(page, (id) => (document.documentElement.dataset.feedTab === "following"
      && document.querySelector(`#stream > .post.build[data-id="${id}"]`) ? true : null), null, 30, modelId);
    check(`   Follow Ann from her post (${Boolean(followed)}); Following shows her tower (${Boolean(inFollowing)})`, Boolean(followed) && Boolean(inFollowing));
    await page.click("#tab-new");
    // Newest first: her tower ahead of every build listed before it, and
    // behind only one listed after it (another run's, sharing as this one
    // ran; gallery_order.mjs placed), each build's listed_at the lists' the
    // tab is made of (web/home-feed.js compose).
    const newIds = await until(page, () => (document.documentElement.dataset.feedTab === "new"
      && document.querySelector("#stream > .post.build")
      ? [...document.querySelectorAll("#stream > .post.build")].map((post) => post.dataset.id) : null), null, 30) || [];
    const tabLists = await Promise.all(["newest", "top"].map((sort) => api(`/api/share?op=list&page=1&sort=${sort}&tests=1`)));
    const listedAt = new Map(tabLists.flatMap((one) => one.body.models || []).map((m) => [m.id, m.listed_at]));
    const upTo = newIds.indexOf(modelId);
    const stands = placed(newIds.slice(0, upTo < 0 ? newIds.length : upTo + 1)
      .map((id) => ({ id, listed_at: listedAt.get(id) || null })), modelId);
    check(`   New: Ann's tower ${stands.said}`, stands.ok);
    await context.close();

    // 9. A visitor signs in from a comment and is back where they were.
    const visitor = await open("/?tests=1", { width: 1280, height: 800 });
    const vp = visitor.page;
    if (await findAnnIn(vp)) {
      await vp.locator(sel).scrollIntoViewIfNeeded();
      // A comment typed signed out: Post asks to sign in, and once in, it
      // goes from the same post, nothing typed lost, no page left.
      await vp.click(`${sel} .post-acts [data-say]`);
      await vp.fill(`#say-${modelId}`, `Signed in from here ${rand}`);
      // Where the post is on the screen as Post is pressed, which a person
      // sees, not scrollY: the visitor's band giving way to the search row
      // moved it 268 px up and off the screen with scrollY the same
      // (checkdrift, 2026-11-23). Post brought into view first, as a
      // person scrolls to it: the click's own scrolling is not the page's.
      await vp.locator(`${sel} form.composer button[type="submit"]`).scrollIntoViewIfNeeded();
      const atTop = await topOf(vp);
      await vp.click(`${sel} form.composer button[type="submit"]`);
      await vp.locator("dialog.sign-in[open]").waitFor({ state: "visible", timeout: 20000 });
      await vp.fill("dialog.sign-in input", emails.cy);
      await vp.click('dialog.sign-in button[type="submit"]');
      await until(vp, () => document.querySelector("dialog.sign-in .code-boxes input")?.checkVisibility() || null, "the code's boxes", 30);
      const code = await mintCode(emails.cy, { welcome: false });
      await vp.fill("dialog.sign-in .code-boxes input:first-child", code);
      await until(vp, () => (!document.querySelector("dialog.sign-in") ? true : null), "the sign-in done", 30);
      await watchOffer(vp);
      const aged = await answerAge(vp, "comment");
      // A new account is asked for a name before its first comment goes
      // (web/account.js nameFirst), the words still in the box under it;
      // made there, the comment goes under it.
      const named = await until(vp, () => (document.querySelector("dialog.first-steps[open][data-step=profile]") ? true : null), null, 20);
      const kept = await vp.inputValue(`#say-${modelId}`).catch(() => "");
      check(`9. ...${aged}, asked for a name first, the words still in the box ("${kept}")`, Boolean(named) && kept === `Signed in from here ${rand}`);
      if (named) {
        await vp.fill("#first-name", "Cy Feed");
        await vp.fill("#first-handle", `bwf-cy-${rand}`);
        await vp.click("#first-make");
      }
      const went = await until(vp, (s) => ((/Posted/.test(document.querySelector(`${s} .said-heard`)?.textContent || "") && document.querySelector(`${s} form.composer`)?.hidden === true)
        && !document.querySelector(`${s} .said-line.pending`) ? document.querySelector(`${s} .said-lines`)?.textContent || "" : null), null, 40, sel);
      const nowTop = await topOf(vp);
      const heardIt = await api(`/api/people?op=comments&id=${modelId}`);
      check(`9. a visitor's comment: signed in in the dialog, posted from the same post (${String(went).slice(-40)}), on the model `
        + `(${(heardIt.body.comments || []).some((one) => one.body === `Signed in from here ${rand}`)}), the post still at ${nowTop} px on the screen (was ${atTop})`,
        String(went).includes(`Signed in from here ${rand}`) && (heardIt.body.comments || []).some((one) => one.body === `Signed in from here ${rand}`)
        && Math.abs(nowTop - atTop) <= 40);
      await offeredAfter(vp, "the comment", "first-steps-after-comment.png");
      // And now signed in, Like goes at once.
      await vp.click(`${sel} [data-like]`);
      const done = await until(vp, (s) => (document.querySelector(`${s} [data-like]`)?.getAttribute("aria-pressed") === "true" ? true : null), null, 30, sel);
      check(`   then Like, signed in, made (${Boolean(done)})`, Boolean(done));
      await shot(vp, "signed-in-from-comment.png");
    } else {
      check("9. Ann's tower is in a visitor's feed", false);
    }
    await visitor.context.close();

    // 10. Another visitor signs in from a like: the like first, nothing
    // over it, First steps offered after it.
    const liker = await open("/?tests=1", { width: 1280, height: 800 });
    const lp = liker.page;
    const dee = `delivered+bw-feed-dee-${rand}@resend.dev`;
    if (await findAnnIn(lp)) {
      await lp.locator(sel).scrollIntoViewIfNeeded();
      const atTop = await topOf(lp);
      await lp.click(`${sel} [data-like]`);
      await lp.locator("dialog.sign-in[open]").waitFor({ state: "visible", timeout: 20000 });
      await lp.fill("dialog.sign-in input", dee);
      await lp.click('dialog.sign-in button[type="submit"]');
      await until(lp, () => document.querySelector("dialog.sign-in .code-boxes input")?.checkVisibility() || null, "the code's boxes", 30);
      await lp.fill("dialog.sign-in .code-boxes input:first-child", await mintCode(dee, { welcome: false }));
      await until(lp, () => (!document.querySelector("dialog.sign-in") ? true : null), "the sign-in done", 30);
      await watchOffer(lp);
      const aged = await answerAge(lp, "like");
      const done = await until(lp, (s) => (document.querySelector(`${s} [data-like]`)?.getAttribute("aria-pressed") === "true"
        && !document.querySelector("dialog[open]") ? true : null), null, 30, sel)
        ?? await lp.evaluate((s) => `liked ${document.querySelector(`${s} [data-like]`)?.getAttribute("aria-pressed")}, over it `
          + `${[...document.querySelectorAll("dialog[open]")].map((d) => d.className).join(",") || "nothing"}`, sel);
      const nowTop = await topOf(lp);
      check(`10. a visitor's Like: signed in in the dialog, ${aged}, the like made with no dialog over it (${done}), the post still at ${nowTop} px on the screen (was ${atTop})`,
        done === true && Math.abs(nowTop - atTop) <= 40);
      await offeredAfter(lp, "the like", "first-steps-after-like.png");
      await shot(lp, "signed-in-from-like.png");
    } else {
      check("10. Ann's tower is in a visitor's feed", false);
    }
    await liker.context.close();

    // The age question a new account is asked once the sign-in is done
    // (web/sign-in.js askAgeIfAsked, after /api/account answers), answered
    // as a person answers it: waited for until it comes or what was
    // pressed ([act]: "like", "comment") goes on without it, 30 s. 8 s was
    // too short on a release's loaded preview: it came later, stood over
    // the page unanswered, and the like and First steps waited behind it
    // ("the like made with no dialog over it (null)", red since 12-11;
    // homefix). How long it took, said.
    async function answerAge(one, act) {
      const began = Date.now();
      const came = await until(one, ([s, what]) => {
        if (document.querySelector("dialog.age[open]")) return "age";
        if (what === "like") return document.querySelector(`${s} [data-like]`)?.getAttribute("aria-pressed") === "true" ? "none" : null;
        return document.querySelector("dialog.first-steps[open]") || /Posted/.test(document.querySelector(`${s} .said-heard`)?.textContent || "")
          ? "none" : null;
      }, null, 30, [sel, act]);
      const seconds = ((Date.now() - began) / 1000).toFixed(1);
      if (came !== "age") return came ? "no age asked" : `no age asked within ${seconds} s`;
      await one.selectOption("#age-month", { index: 1 });
      await one.selectOption("#age-year", "1990");
      await one.click("#age-go");
      return `the age asked ${seconds} s after`;
    }
    // Ann's post's top on the screen.
    async function topOf(one) {
      return one.evaluate((s) => Math.round(document.querySelector(s)?.getBoundingClientRect().top ?? NaN), sel);
    }
    // What the snackbar came with, looked at from the age's answer on, so a
    // check slower than its 8 s on the screen still sees it came: its
    // words, whether Ann's post was liked or commented on by then, and any
    // dialog open.
    async function watchOffer(one) {
      await one.evaluate((s) => {
        window.__offer = null;
        const look = setInterval(() => {
          const act = document.querySelector(".toast.shown .toast-act");
          if (!act) return;
          clearInterval(look);
          window.__offer = { said: act.textContent.trim(),
            done: document.querySelector(`${s} [data-like]`)?.getAttribute("aria-pressed") === "true"
              || /Posted/.test(document.querySelector(`${s} .said-heard`)?.textContent || ""),
            dialogs: [...document.querySelectorAll("dialog[open]")].map((d) => d.className).join(",") };
        }, 100);
      }, sel);
    }
    // First steps offered after [what] in a snackbar over no dialog, and
    // opened by it; pressed at once (a picture first takes seconds on a
    // loaded box, longer than the snackbar stays), then put away.
    async function offeredAfter(one, what, picture) {
      const offer = await until(one, () => window.__offer, null, 30);
      const shown = await one.click(".toast.shown .toast-act", { timeout: 2000 }).then(() => true, () => false);
      // While the beta is open, a new account is welcomed to it first
      // (web/account.js welcomeIfDue, betajoin) and First steps come after
      // its Not now, pressed here as a person does: left open, it covered
      // the page, and the next press timed out under it (rel-m320 to
      // rel-m325's previews).
      const first = shown && await until(one, () => (document.querySelector("dialog.first-steps[open]") ? "steps"
        : document.querySelector("dialog.beta-welcome[open]") ? "welcome" : null), null, 20);
      if (first === "welcome") await one.click("#beta-not-now", { timeout: 5000 }).catch(() => {});
      const steps = first === "steps" || (first === "welcome"
        && await until(one, () => (document.querySelector("dialog.first-steps[open]") ? true : null), null, 20));
      check(`   then First steps offered in a snackbar ("${offer?.said}") after ${what} (${offer?.done}), over no dialog (${offer?.dialogs || "none"}), `
        + `pressed (${shown}), opening (${Boolean(steps)}${first === "welcome" ? ", after the beta's welcome" : ""})`,
        offer?.said === "First steps" && offer.done && !offer.dialogs && Boolean(steps));
      await shot(one, picture);
      if (steps || first) {
        await one.keyboard.press("Escape");
        await until(one, () => (!document.querySelector("dialog[open]") ? true : null), null, 10).catch(() => null);
      }
    }

    async function findAnnIn(one) {
      for (let i = 0; i < 4; i += 1) {
        if (await one.$(sel)) return true;
        if (!(await one.isVisible("#feed-more"))) return false;
        await one.click("#feed-more");
        await one.waitForTimeout(1500);
      }
      return Boolean(await one.$(sel));
    }
  }
} catch (trouble) {
  failed += 1;
  console.log(`  FAIL  ${String(trouble.stack || trouble).split("\n").slice(0, 3).join(" | ")}`);
} finally {
  if (modelId && people.ann) await api(`/api/share?op=unpublish&id=${modelId}`, { method: "POST", token: people.ann.access_token }).catch(() => {});
  // Its first post removed, the thread goes with it.
  if (threadPost && people.ann) {
    await api("/api/people?op=talk_change&tests=1", { method: "POST", token: people.ann.access_token, body: { post: threadPost, what: "remove" } })
      .catch(() => {});
  }
  await browser.close();
  // All four of the run's accounts here, Cy's and Dee's too: deleted where
  // each was done with, a throw between left them (bw-feed-cy, -dee).
  if (args["signed-in"]) {
    const left = await deleteAccounts(["ann", "bea", "cy", "dee"].map((who) => `delivered+bw-feed-${who}-${rand}@resend.dev`));
    check(`the run's four accounts are gone, Ann's tower and thread with them: ${left.join(", ") || "none left"}`, !left.length);
  }
}
for (const error of errors) console.log(`  page: ${error}`);
check("no page errors", errors.length === 0);
console.log(failed ? `${failed} FAILED` : "homefeed: all ok");
process.exit(failed ? 1 : 0);
