// Share a model by link, open the link with no account, and take it down,
// in real browsers against a deployment.
//
//   set -a; . ./.env; set +a
//   BW_BYPASS=$VERCEL_BYPASS node tools/web/share_flow.mjs --url=<deployment>/app --out=shots/share_web
//   node tools/web/relay_server.mjs 8790 --static=build/web &   # or a local export
//   node tools/web/share_flow.mjs --url=http://127.0.0.1:8790/app --out=shots/share_local
//
// As people do it, by pressing what the app shows (it publishes where its
// controls are, window.brickworksControls, and what it is showing,
// window.brickworksShare):
//
//   1. The owner, signed in (a throwaway account), opens /app as a person
//      does: Welcome back over a bare baseplate, its Open… and the Car's
//      card among the examples, on the baseplate; then Share, names it, ticks Show who made it,
//      says a little about it and tags it (its kind guessed from its name,
//      its licence CC BY unless changed), ticks List it in the gallery, and
//      Publish: a link, said once (no intro over the status line, the
//      guidelines' line still shown for a listed model; uxaudit14 #7,
//      polishC), /m/<id>, and its card on /gallery, ahead of every
//      card listed before it, in a browser that never signed in, and found
//      there by a word of its description in the search box and by its tag.
//   2. A browser that has never signed in opens the link: the model's page
//      (og:title, og:image, its description, tags, licence and counts, the
//      view counted once); Build it on it opens the step player at step 1,
//      and View in 3D the viewer, which
//      shows the model, its name, author and part count, with no sign-in
//      screen and the address back at the link. The steps scrub (Start, Next, End),
//      the part under the pointer is named, the parts list opens and gives
//      BrickLink and Rebrickable lists, the booklet opens in a tab. A click,
//      a drag and the editing keys change nothing, and nothing is written
//      to the browser's storage. The link's card renders in a page of
//      somebody else's, in an iframe.
//   3. Open in Brickworks from there: the sign-in screen, then, signed in
//      as a second throwaway account, the model copied into their models.
//      They share the copy, and its page says what it was remixed from,
//      with a link to the owner's.
//   4. The owner unticks List it in the gallery and updates the link: said
//      once, and with More options shut, Use a Hero picture and the
//      guidelines' line under it, as signed out (polishC); the
//      card is gone from /gallery and the link still works. Then
//      Unpublish: the link's page, and the viewer, say the model is no
//      longer shared.
//
// Pictures in --out, 1_shared.png to 11_viewer_unpublished.png (1b_gallery
// and 9b_remix_shared and 9c_gallery_unlisted among them), and the link's
// own picture as og_image.png. Both accounts are deleted at the end, and
// their rows with them; both models were taken down first, so no file is
// left in the bucket.
//
// --signed-out instead (uxfixW, uxaudit10's eleventh line): Share with no
// account, on a local relay with the real API's code and supabase/
// unlisted_links.sql's two tables held in it, its links' account and its
// console's owner throwaways of the run's (never the owner's, never
// production data; tools/web/unlisted_run.sh starts it so):
//
//   UNLISTED_OWNER_EMAIL=<links> MASTER_EMAIL=<master> node tools/web/relay_server.mjs PORT \
//     --static=build/web --hold=unlisted_links,unlisted_shares
//   node tools/web/share_flow.mjs --signed-out --url=http://127.0.0.1:PORT/app --links-owner=<links> \
//     --master=<master> --out=DIR
//
//   a. a browser that never signed in at /app: the first visit's Welcome,
//      its Open a file door and the Car among the examples; the top
//      bar's Share gives a link /m/<id> within 10 s, with Copy link, the
//      link said once, "Anyone with this link can open it." (the intro
//      gives way to it; Use a Hero picture and the guidelines' line under
//      More options, uxaudit14 #7), under the link "Email me when someone
//      opens it or makes their own version" with its email field (growthA,
//      uxaudit14 #1), "List it in the gallery: sign in" under that, and
//      no sign-in asked;
//   b. the link opens its page for anyone (its name, noindex in its meta
//      and its X-Robots-Tag), and it is in none of the gallery's list, its
//      search, the sitemap;
//   c. the limits, said in words: a sixth link from one browser in the
//      hour (429), a name the gallery refuses, a web address for a name;
//   d. /admin?tests=1, Gallery › Links, as the run's console owner: the
//      link listed first, newest first;
//   n. the links' account is nobody: made by the admin API, confirmed,
//      flagged, never invited nor sent a confirmation; no sign-in code for
//      its address; no people row and its age never answered (so no profile, search,
//      Building now or follower count); not in /admin's People, Find or
//      the overview;
//   e. a sign-in in another browser adopts nothing of this one's; a sign-in
//      in the same browser: the link is the account's (the app says so;
//      op=mine lists it, published); the same claim from another account
//      afterwards takes nothing (adopted once, in one statement);
//   f. Take down on it in /admin: its page answers 410, "This model is no
//      longer shared".
// Pictures u1_shared.png, u2_page.png, u3_admin.png, u4_adopted.png,
// u5_taken_down.png; the throwaways deleted at the end (the links' account
// with every test link it holds).
import { allPictures, answerStart, clickStill, launch } from "./browser.mjs";
import { deleteAccount, deleteAccounts, mintSession, STORAGE_KEY } from "./session.mjs";
import { placed } from "./gallery_order.mjs";
import { pictureThemes } from "./picture_themes.mjs";
import { mkdirSync, writeFileSync, readFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
import { cpus, loadavg } from "node:os";
import http from "node:http";
import path from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const appUrl = String(args.url || "https://brickworks.diy/app");
const site = new URL(appUrl).origin;
const out = args.out || "shots/share_web";
const bypass = process.env.BW_BYPASS || "";
const NAME = "Share Flow Car";
const AUTHOR = "Flow Builder";
// A word nobody else's model has, to find it by in the gallery's search.
const WORD = `flowword${randomBytes(3).toString("hex")}`;
const ABOUT = `A small red car for the share flow, with a ${WORD} on its bonnet.`;
// What a person's browser says it is: a headless one says so, and is not
// counted as somebody looking.
const PERSON = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Safari/537.36";
mkdirSync(out, { recursive: true });

let failed = 0;
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
  return ok;
};
const errors = [];
const rand = randomBytes(4).toString("hex");
const owner = `delivered+bw-share-owner-${rand}@resend.dev`;
const copier = `delivered+bw-share-copier-${rand}@resend.dev`;

// A person's browser at a plain /app (personflows, 12-12): the start a
// person meets, a first visit's Welcome signed out and Welcome back signed
// in, each over a bare baseplate, answered as a person answers it: its Open
// door and the Car's card among the examples (browser.mjs answerStart), the
// model then shared.
const browser = await launch({ signedOut: true });

/// The start met at /app and answered with an example: which start, said and
/// checked ([want] "welcome" or "back"), and its parts waited for.
async function exampleFromStart(page, want, who, act = null) {
  const start = await answerStart(page, "example", { act, example: "Car" });
  check(`${who}: met ${want === "back" ? "Welcome back" : "the first visit's Welcome"} at /app and opened an example `
    + `from its Open door (met "${start.met}", ${start.example || "no example"})`, start.met === want && start.done);
}
// And never Vercel's preview toolbar, which it puts in a page for a browser
// that says it is a person's (the visitor here does) and which the site's
// own policy rightly refuses; it is never on the real site.
const headers = bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};

async function context({ as = null } = {}) {
  const made = await browser.newContext({ viewport: { width: 1400, height: 900 },
    acceptDownloads: true, extraHTTPHeaders: headers });
  if (as) await keepSession(made, as);
  return made;
}

async function keepSession(made, email) {
  const { kept } = await mintSession(email);
  await made.addInitScript(([name, value]) => {
    try {
      if (!localStorage.getItem(name)) localStorage.setItem(name, value);
    } catch {}
  }, [STORAGE_KEY, JSON.stringify(kept)]);
}

function listen(page, who) {
  page.on("pageerror", (e) => errors.push(`${who}: ${String(e).slice(0, 200)}`));
  page.on("console", (m) => {
    const text = m.text();
    if (/SCRIPT ERROR|Parse Error|Content Security Policy|Refused to/.test(text)) {
      errors.push(`${who}: ${text.slice(0, 220)}`);
    }
  });
}

const state = (page) => page.evaluate(() => window.brickworksShare || {});
const controls = (page) => page.evaluate(() => window.brickworksControls || {});

async function until(page, test, what, seconds = 240, arg = null) {
  const end = Date.now() + seconds * 1000;
  for (;;) {
    const value = await page.evaluate(test, arg).catch(() => null);
    if (value) return value;
    if (Date.now() > end) throw new Error(`${what}: not within ${seconds} s`);
    await page.waitForTimeout(500);
  }
}

/// Press what the app shows by its name where it stands still (browser.mjs
/// clickStill), and the place pressed.
function press(page, name, seconds = 60) {
  return clickStill(page, name, { seconds, after: 400 });
}

/// More options pressed when [name] is behind it: Full's Share keeps who
/// made it, the words about it, the link's Open and Unpublish there
/// (sharefull, APP_UX13 unit 3), as Simple's does.
async function opened(page, name) {
  const named = await controls(page);
  if (!named[name] && named.share_more) await press(page, "share_more");
}

async function type(page, name, text) {
  await press(page, name);
  await page.keyboard.press("Control+A");
  await page.keyboard.type(text, { delay: 20 });
}

// Not fatal: on SwiftShader under load one frame can outlast a screenshot's
// patience, and a picture missed says nothing about the feature.
const shot = (page, name) => page.screenshot({ path: path.join(out, name), timeout: 90000 })
  .catch((trouble) => console.log(`  --    no picture ${name}: ${String(trouble).split("\n")[0]}`));

/// What a link answers now, asked past the CDN (which keeps pages and the
/// list for up to a minute, api/share.js SHARED_CACHE) with a query of its
/// own: this side checks what was just done.
let asked = 0;
async function fetchText(url) {
  const fresh = `${url}${url.includes("?") ? "&" : "?"}fresh=${Date.now()}-${asked += 1}`;
  const reply = await fetch(fresh, { headers, redirect: "manual" });
  return { status: reply.status, type: reply.headers.get("content-type") || "",
    csp: reply.headers.get("content-security-policy") || "",
    bytes: Buffer.from(await reply.arrayBuffer()) };
}

/// The gallery as a stranger sees it, in a browser: the cards it draws.
/// Asked with tests=1: the flow signs in at a test address, so its model is
/// a test, which the gallery shows nobody who does not ask (api/share.js).
/// [settled] says when what it shows is what was just done: the CDN keeps
/// the list for up to a minute (api/share.js SHARED_CACHE), so the page is
/// loaded again until it is, for two minutes at most, as a person would.
/// Each card with when it was listed, from the list the page drew it from
/// (a card does not say), to judge its order by (gallery_order.mjs).
async function galleryCards(name, query = "", settled = () => true) {
  const made = await context();
  const page = await made.newPage();
  listen(page, "gallery");
  const answers = [];
  page.on("response", (reply) => {
    if (reply.url().includes("/api/share?op=list")) answers.push(reply.json().catch(() => ({})));
  });
  let cards = [];
  const end = Date.now() + 120000;
  for (;;) {
    answers.length = 0;
    // Newest first, as this flow places its model; the gallery's own
    // default is Top.
    const asked = query.includes("sort=") ? query.replace(/^\?/, "&") : `${query.replace(/^\?/, "&")}&sort=newest`;
    await page.goto(`${site}/gallery?tests=1${asked}`, { waitUntil: "load", timeout: 120000 });
    await until(page, () => document.documentElement.dataset.gallery === "ready"
      || document.documentElement.dataset.gallery === "broken", "the gallery's list", 60);
    await allPictures(page);
    const listed = new Map((await Promise.all(answers)).flatMap((one) => one.models || [])
      .map((model) => [model.id, model.listed_at]));
    // A card's size and its designer, said as one line ("3 parts, by Flow").
    cards = (await page.evaluate(() => [...document.querySelectorAll("#models .model")].map((a) => ({
      id: a.dataset.id, href: a.querySelector("a.open").getAttribute("href"), name: a.querySelector("b").textContent,
      about: [a.querySelector(".parts")?.textContent, a.querySelector(".who")?.textContent].filter(Boolean).join(", by "),
      picture: (a.querySelector("img") || {}).naturalWidth || 0 }))))
      .map((card) => ({ ...card, listed_at: listed.get(card.id) || null }));
    if (settled(cards) || Date.now() > end) break;
    await page.waitForTimeout(5000);
  }
  await shot(page, name);
  await made.close();
  return cards;
}

/// The gallery's list for [query] (op=list, tests=1, newest first), read
/// page by page back past [since] (ms since the epoch): every model listed
/// since then, however many runs listed theirs before it. {models, pages,
/// reached}: reached once a row listed over a minute before [since], or the
/// list's end, has been read, so an absence judged on it is not a first
/// page's alone.
async function listedSince(query, since, mostPages = 6) {
  const models = [];
  for (let n = 1; n <= mostPages; n += 1) {
    const answer = await (await fetch(`${site}/api/share?op=list&tests=1&sort=newest&page=${n}${query}&fresh=${Date.now()}`,
      { headers })).json().catch(() => ({}));
    if (!Array.isArray(answer.models)) return { models, pages: n, reached: false };
    const rows = answer.models;
    models.push(...rows);
    if (!answer.more || rows.some((m) => Date.parse(m.listed_at) < since - 60000)) return { models, pages: n, reached: true };
  }
  return { models, pages: mostPages, reached: false };
}

// --- --signed-out: Share with no account (uxfixW) ---------------------------
if (args["signed-out"]) {
  const linksOwner = String(args["links-owner"] || "");
  const master = String(args.master || "");
  if (!/@resend\.dev$/.test(linksOwner) || !/@resend\.dev$/.test(master) || /(^|\.)brickworks\.diy$/.test(new URL(site).hostname)) {
    console.error("share_flow --signed-out: a local relay, and --links-owner= and --master= at resend.dev (unlisted_run.sh)");
    process.exit(2);
  }
  const adopter = `delivered+bw-unlisted-adopt-${rand}@resend.dev`;
  const other = `delivered+bw-unlisted-other-${rand}@resend.dev`;
  let madeAdopter = false;
  let madeOther = false;
  let unlistedId = "";
  try {
    console.log("a stranger shares with no account");
    const made = await context();
    const page = await made.newPage();
    listen(page, "stranger");
    await page.goto(appUrl, { waitUntil: "domcontentloaded", timeout: 180000 });
    await exampleFromStart(page, "welcome", "a. the stranger");
    await until(page, () => (window.brickworksState || {}).bricks > 0, "a model on the baseplate", 300);
    await page.waitForTimeout(Number(args.load || 15000));
    const signedOut = await page.evaluate(() => (window.brickworksAccount || {}).state || "");
    check(`nobody signed in ("${signedOut}")`, signedOut !== "signed_in");
    // Timed from the click itself, the pointer brought over Share first as a person's is.
    const shareAt = await until(page, () => (window.brickworksControls || {}).tool_share, "Share on the top bar", 60);
    await page.mouse.move(shareAt.x - 12, shareAt.y + 8);
    await page.mouse.move(shareAt.x, shareAt.y, { steps: 4 });
    await page.waitForTimeout(400);
    const began = Date.now();
    await page.mouse.click(shareAt.x, shareAt.y);
    const panel = await until(page, () => {
      const p = (window.brickworksShare || {}).panel || {};
      return /\/m\/[A-Za-z0-9]{10}/.test(String(p.url || "")) && p.state === "published" ? p : null;
    }, "a link", 60).catch(() => null);
    const took = Math.round((Date.now() - began) / 100) / 10;
    // Judged within 10 s where the box can draw it (invite_flow's rule): SwiftShader on a box at a load over twice
    // its cores is not a person's machine, and the time is said, not judged, there.
    const load = loadavg()[0];
    const timed = `a. one press of Share, signed out: a link within 10 s (${panel ? panel.url : "none"}, ${took} s, `
      + `load ${load.toFixed(0)} on ${cpus().length} cores)`;
    if (!panel || took <= 10 || load <= cpus().length * 2) check(timed, Boolean(panel) && took <= 10);
    else console.log(`  --    ${timed}: the time not judged at this load`);
    unlistedId = panel ? String(panel.id || "") : "";
    // The page is told the panel's controls every 2 s at rest: read once it has been.
    const named = await until(page, () => {
      const c = window.brickworksControls || {};
      return c.share_copy_link && c.share_list_sign_in ? c : null;
    }, "Copy link and the line under it", 8).catch(() => controls(page));
    // The link said once (uxaudit14 #7): the intro gives way to the made link's one line, which says it.
    const said = await page.evaluate(() => (window.brickworksShare || {}).panel || {});
    const sayings = [said.intro, said.status].filter(Boolean)
      .reduce((n, line) => n + (String(line).match(/anyone with (it|this link)|listed nowhere|not listed anywhere/gi) || []).length, 0);
    check(`a. the panel names the link once: "Anyone with this link can open it." and no intro saying it again `
      + `(intro "${said.intro}", status "${said.status}")`,
      /^Anyone with this link can open it\./.test(String(said.status || "")) && !said.intro && sayings === 1);
    check(`a. Use a Hero picture and the guidelines' line are under More options for a link listed nowhere `
      + `(hero ${said.hero_shown}, guidelines ${said.guidelines_shown})`, !said.hero_shown && !said.guidelines_shown);
    check("a. Copy link beside it, and \"List it in the gallery: sign in\" under it, with no sign-in asked",
      Boolean(named.share_copy_link) && Boolean(named.share_list_sign_in) && !named.share_sign_in && !named.sign_in_email);
    // The ask for the account where the link is made (uxaudit14 #1, growthA): the line, its email field and Email me.
    check(`a. under the link: "Email me when someone opens it or makes their own version", an email field and Email me `
      + `(watch ${JSON.stringify(said.watch || {})})`,
      said.watch?.state === "ask" && said.watch?.said === "Email me when someone opens it or makes their own version"
      && Boolean(named.share_watch_email) && Boolean(named.share_watch_go));
    // The link made and nothing changed (uxaudit11 #3): the one primary is Copy link at a desk, Done beside it, and
    // no Update the link, which was the primary the moment the link came.
    const foot = await until(page, () => {
      const p = (window.brickworksShare || {}).panel || {};
      const c = window.brickworksControls || {};
      return p.primary && c.share_finish ? { primary: p.primary, linkNow: p.link_now, c } : null;
    }, "the foot after the link", 8).catch(() => null);
    check(`a. the link made, nothing changed: Copy link the one primary, Done beside it, no Update the link (primary "${foot?.primary}", `
      + `link ${foot?.linkNow})`, foot?.primary === "Copy link" && Boolean(foot?.c.share_finish) && !foot?.c.share_unlisted
      && foot?.linkNow === "current");
    await shot(page, "u1_shared.png");
    const claim = await page.evaluate(() => localStorage.getItem("brickworks.claim") || "");
    check("a. this browser keeps a claim key, and nothing about the person", /^[0-9a-f]{64}$/.test(claim));

    // a2. On a phone with a share sheet (uxaudit11 #3): the one primary is Send, which opens the device's own share
    // sheet with the link (navigator.share, as the site's pages offer it), the chat a link came from one tap away.
    // Playwright's Chromium on Linux has no share sheet: navigator.share stood in for, keeping what it was given.
    console.log("a stranger on a phone shares, and sends the link");
    const phoneMade = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 3,
      isMobile: true, hasTouch: true, extraHTTPHeaders: headers });
    await phoneMade.addInitScript(() => {
      navigator.share = async (data) => { window.__sharedWith = JSON.stringify(data || {}); };
      navigator.canShare = () => true;
    });
    const phone = await phoneMade.newPage();
    listen(phone, "phone");
    try {
      await phone.goto(appUrl, { waitUntil: "domcontentloaded", timeout: 180000 });
      await exampleFromStart(phone, "welcome", "a2. the stranger on a phone", (at) => phone.touchscreen.tap(at.x, at.y));
      await until(phone, () => (window.brickworksState || {}).bricks > 0, "a model on the phone's baseplate", 300);
      await phone.waitForTimeout(Number(args.load || 15000));
      const tapAt = async (name, seconds = 60) => {
        const at = await until(phone, (n) => (window.brickworksControls || {})[n], name, seconds, name);
        await phone.touchscreen.tap(at.x, at.y);
        await phone.waitForTimeout(450);
      };
      await tapAt("phone_share");
      const sheet = await until(phone, () => {
        const p = (window.brickworksShare || {}).panel || {};
        const c = window.brickworksControls || {};
        return /\/m\/[A-Za-z0-9]{10}/.test(String(p.url || "")) && p.state === "published" && c.share_send ? p : null;
      }, "the phone's link with Send", 90).catch(() => null);
      check(`a2. on a phone, the link made: Send the one primary, not Update the link (primary "${sheet?.primary}")`,
        sheet?.primary === "Send");
      await shot(phone, "u1b_phone_shared.png");
      if (sheet) {
        await tapAt("share_send", 10);
        const sent = await until(phone, () => window.__sharedWith || null, "the share sheet given the link", 15).catch(() => null);
        const given = sent ? JSON.parse(sent) : {};
        // Its words once the sheet has answered: the panel looks every quarter of a second, and read the
        // moment the sheet had the link it still said the line before (loopfixB2, the picture after said Sent.).
        const said = await until(phone, () => {
          const status = String(((window.brickworksShare || {}).panel || {}).status || "");
          return /Sent/.test(status) ? status : null;
        }, "the panel saying it went", 10).catch(async () => String(((await state(phone)).panel || {}).status || ""));
        check(`a2. Send opens the share sheet with the link (${given.url}, "${given.title}"), and says it went ("${said}")`,
          given.url === sheet.url && Boolean(given.title) && /Sent/.test(said));
        await shot(phone, "u1c_phone_sent.png");
      }
    } finally {
      await phoneMade.close().catch(() => {});
    }

    if (unlistedId) {
      console.log("anyone opens the link; it is listed nowhere");
      const linkUrl = `${site}/m/${unlistedId}`;
      const pageReply = await fetch(`${linkUrl}?fresh=${Date.now()}`, { headers });
      const html = await pageReply.text();
      check(`b. the link's page answers ${pageReply.status} with the model, noindex in its meta and X-Robots-Tag `
        + `(${pageReply.headers.get("x-robots-tag")})`, pageReply.status === 200
        && /<meta name="robots" content="noindex">/.test(html) && /noindex/.test(pageReply.headers.get("x-robots-tag") || ""));
      const visitor = await context();
      const look = await visitor.newPage();
      listen(look, "visitor");
      await look.goto(linkUrl, { waitUntil: "load", timeout: 120000 });
      await look.waitForTimeout(2000);
      check("b. a browser that never signed in sees the model's page", (await look.title()).length > 0
        && !/no longer shared|There is no model/.test(await look.evaluate(() => document.body.innerText)));
      await shot(look, "u2_page.png");
      await visitor.close();
      // Every model listed since the link was made, page by page, not the
      // first page alone: a pool other runs keep filling pushes a model
      // listed a minute ago off it, and its absence there proved nothing.
      const listed = await listedSince("", began);
      const searched = await listedSince(`&q=${encodeURIComponent(panel.name || "car")}`, began);
      const sitemap = await (await fetch(`${site}/api/share?op=sitemap_models&fresh=${Date.now()}`, { headers })).text()
        .catch(() => "");
      check(`b. in none of the gallery's models listed since it was made (${listed.models.length} on ${listed.pages} `
        + `page(s), read back to before it: ${listed.reached}), its search for its name (${searched.models.length}, `
        + `back to before it: ${searched.reached}), the sitemap`,
        listed.reached && searched.reached && !listed.models.some((m) => m.id === unlistedId)
        && !searched.models.some((m) => m.id === unlistedId) && !sitemap.includes(unlistedId));
    }

    console.log("the limits, in words");
    const fresh = randomBytes(32).toString("hex");
    const tiny = "0 Rate check\n0 Name: rate.ldr\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n1 15 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\n";
    const sendUnlisted = async (body) => {
      const reply = await fetch(`${site}/api/share?op=unlisted`, { method: "POST",
        headers: { ...headers, "content-type": "application/json" }, body: JSON.stringify(body) });
      return { status: reply.status, body: await reply.json().catch(() => ({})) };
    };
    const owned = await sendUnlisted({ claim: fresh, name: "Star Wars house", model: tiny });
    check(`c. a name the gallery refuses is refused in words (${owned.status}: "${owned.body.error}")`,
      owned.status >= 400 && owned.status < 500 && /Star Wars/.test(String(owned.body.error || "")));
    const linkish = await sendUnlisted({ claim: fresh, name: "see www.example.com", model: tiny });
    check(`c. a web address for a name is refused in words (${linkish.status}: "${linkish.body.error}")`,
      linkish.status === 422 && /web address/.test(String(linkish.body.error || "")));
    const ids = [];
    let last = null;
    for (let n = 1; n <= 6; n++) {
      last = await sendUnlisted({ claim: fresh, name: `Rate check ${n}`, model: tiny });
      if (last.status === 201 && last.body.id) ids.push(last.body.id);
      if (last.status !== 201) break;
    }
    check(`c. five links from one browser in the hour, then the sixth refused in words (${ids.length} made; `
      + `${last?.status}: "${last?.body?.error}")`, ids.length === 5 && last?.status === 429
      && /5 links in the last hour/.test(String(last?.body?.error || "")));
    check("c. each one listed nowhere and credited to nobody", ids.length > 0 && last && ids.every(Boolean));
    // The links' own account is nobody: no profile, so a link's page names no designer and leads to none of
    // the other links it holds (More by, a credit, a profile link).
    if (unlistedId) {
      const again = await (await fetch(`${site}/m/${unlistedId}?fresh=${Date.now()}`, { headers })).text();
      const named = await (await fetch(`${site}/api/share?op=page&id=${unlistedId}&fresh=${Date.now()}`, { headers })).text()
        .catch(() => "");
      // A designer is named by their profile (model.by: a byline and "More by"); the links' account has none.
      check("c. its page names no designer and shows none of the links' account's other links",
        !ids.some((one) => again.includes(one) || named.includes(one)) && !/more-by|More by/.test(again));
    }

    console.log("the console lists it, newest first");
    const console1 = await context({ as: master });
    const adminPage = await console1.newPage();
    listen(adminPage, "console");
    await adminPage.goto(`${site}/admin?tests=1#gallery/links`, { waitUntil: "load", timeout: 120000 });
    const rows = await until(adminPage, () => {
      const all = [...document.querySelectorAll("#links tr[data-model]")].map((tr) => tr.dataset.model);
      return all.length ? all : null;
    }, "the console's Links", 60).catch(() => []);
    check(`d. Gallery › Links lists the stranger's link among the newest (${rows.slice(0, 3).join(", ")})`,
      Boolean(unlistedId) && rows.slice(0, 8).includes(unlistedId) && rows.indexOf(ids[ids.length - 1] || "") === 0);
    await adminPage.waitForTimeout(800);
    await shot(adminPage, "u3_admin.png");

    console.log("the links' account is nobody");
    const supa = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
    const secret = process.env.SUPABASE_SECRET_KEY || "";
    const server = { apikey: secret, authorization: `Bearer ${secret}` };
    const found = await (await fetch(`${supa}/auth/v1/admin/users?page=1&per_page=50&filter=${encodeURIComponent(linksOwner)}`,
      { headers: server })).json().catch(() => ({}));
    const account = (found.users || []).find((one) => String(one.email || "").toLowerCase() === linksOwner) || {};
    check(`n1. made by the admin API, its address confirmed, flagged, never invited nor sent a confirmation `
      + `(${account.email_confirmed_at ? "confirmed" : "unconfirmed"}, invited ${account.invited_at || "never"}, `
      + `confirmation sent ${account.confirmation_sent_at || "never"}, flag ${account.app_metadata?.unlisted_links})`,
      Boolean(account.id && account.email_confirmed_at) && !account.invited_at && !account.confirmation_sent_at
      && account.app_metadata?.unlisted_links === true);
    const otp = await fetch(`${site}/api/otp`, { method: "POST", headers: { ...headers, "content-type": "application/json" },
      body: JSON.stringify({ email: linksOwner }) });
    check(`n1. no sign-in code is made for its address (${otp.status}: "${(await otp.json().catch(() => ({}))).error}")`,
      otp.status === 422);
    const rowsOf = async (path) => (await fetch(`${supa}/rest/v1/${path}`, { headers: server })).json().catch(() => null);
    // Every account has a profiles row (the sign-up trigger's), holding the age answer; this one's is never
    // answered, so it may make no profile and be named nowhere (supabase/trust.sql).
    const [personRow, profileRow, follows] = await Promise.all([rowsOf(`people?account=eq.${account.id}&select=handle`),
      rowsOf(`profiles?id=eq.${account.id}&select=over_13`), rowsOf(`follows?or=(follower.eq.${account.id},followed.eq.${account.id})&select=follower`)]);
    check(`n2. no profile (people ${JSON.stringify(personRow)}), its age never answered (${JSON.stringify(profileRow)}): no /u/ page, `
      + "people search, Building now or follower count names it", Array.isArray(personRow) && personRow.length === 0
      && Array.isArray(profileRow) && profileRow.every((one) => one.over_13 === null || one.over_13 === undefined)
      && !(Array.isArray(follows) && follows.length));
    const adminRead = async (query) => {
      const { access_token: t } = await mintSession(master);
      return (await fetch(`${site}/api/admin?${query}`, { headers: { ...headers, authorization: `Bearer ${t}` } })).json()
        .catch(() => ({}));
    };
    const [listedPeople, findings, overview] = await Promise.all([adminRead("op=people&tests=1"),
      adminRead(`op=find&tests=1&q=${encodeURIComponent(linksOwner.split("@")[0])}`), adminRead("op=overview&tests=1")]);
    const inPeople = (listedPeople.people || []).some((one) => one.id === account.id);
    const inFind = (findings.accounts || []).some((one) => one.id === account.id);
    check(`n3. /admin's People (${(listedPeople.people || []).length} read) and Find leave it out; its links are under `
      + `Gallery › Links alone`, Array.isArray(listedPeople.people) && !inPeople && Array.isArray(findings.accounts) && !inFind);
    check("n3. the overview's counts are of people (read without it)", overview && !JSON.stringify(overview).includes(account.id || "-"));

    console.log("a sign-in in the same browser adopts the link");
    // Another browser's sign-in (a claim of its own) takes nothing of this one's.
    const adoptAs = async (who, key) => {
      const { access_token: t } = await mintSession(who);
      const reply = await fetch(`${site}/api/share?op=adopt`, { method: "POST",
        headers: { ...headers, authorization: `Bearer ${t}`, "content-type": "application/json" }, body: JSON.stringify({ claim: key }) });
      return (await reply.json().catch(() => ({}))).adopted;
    };
    const elsewhere = await adoptAs(other, randomBytes(32).toString("hex"));
    madeOther = true;
    check(`e. a sign-in in another browser adopts none of this one's links (${JSON.stringify(elsewhere)})`,
      Array.isArray(elsewhere) && elsewhere.length === 0);
    const { kept, access_token: token } = await mintSession(adopter);
    madeAdopter = true;
    await page.evaluate(([name, value]) => localStorage.setItem(name, value), [STORAGE_KEY, JSON.stringify(kept)]);
    await page.goto(appUrl, { waitUntil: "domcontentloaded", timeout: 180000 });
    await until(page, () => (window.brickworksAccount || {}).state === "signed_in", "signed in", 180);
    const adopted = await until(page, (want) => {
      const c = ((window.brickworksState || {}).cloud || {}).adopted || [];
      return c.includes(want) ? c : null;
    }, "the link adopted", 90, unlistedId).catch(() => null);
    check(`e. signed in, the link is the account's (${JSON.stringify(adopted)})`, Boolean(adopted));
    const mine = await (await fetch(`${site}/api/share?op=mine`, { headers: { ...headers, authorization: `Bearer ${token}` } }))
      .json().catch(() => ({}));
    const theirs = (mine.shared || []).find((one) => one.id === unlistedId);
    check(`e. My models lists it, published and not listed (${theirs ? `${theirs.name}, listed ${theirs.listed}` : "absent"})`,
      Boolean(theirs) && theirs.published === true && theirs.listed === false);
    // The same claim again, from another account (two sign-ins at once): adopted once, so nothing.
    const twice = await adoptAs(other, claim);
    check(`e. adopted once: this browser's claim from another account then takes nothing (${JSON.stringify(twice)})`,
      Array.isArray(twice) && twice.length === 0);
    await shot(page, "u4_adopted.png");

    console.log("the console takes it down");
    await adminPage.reload({ waitUntil: "load", timeout: 120000 });
    await until(adminPage, (want) => document.querySelector(`#links tr[data-model="${want}"]`), "its row", 60, unlistedId);
    await adminPage.click(`#links tr[data-model="${unlistedId}"] button:has-text("Take down")`);
    await adminPage.click('dialog[open] button:has-text("Take it down"), [role="dialog"] button:has-text("Take it down")',
      { timeout: 15000 });
    const note = await until(adminPage, () => {
      const said = (document.getElementById("links-note") || {}).textContent || "";
      return /taken down/.test(said) ? said : null;
    }, "the take-down said", 60).catch(() => "");
    let gone = await fetch(`${site}/m/${unlistedId}?fresh=${Date.now()}`, { headers });
    const goneText = await gone.text();
    check(`f. Take down: "${note}"; the link answers ${gone.status}, "This model is no longer shared"`,
      gone.status === 410 && goneText.includes("This model is no longer shared"));
    await shot(adminPage, "u5_taken_down.png");
    // The rest of the run's links, down too.
    for (const one of ids) {
      await adminJsonAs(master, `op=unlisted_down&id=${one}&tests=1`).catch(() => {});
    }
  } catch (trouble) {
    check(String(trouble.stack || trouble).split("\n").slice(0, 3).join(" | "), false);
  } finally {
    check(`no script errors or refused requests (${errors.length})`, errors.length === 0);
    for (const e of errors.slice(0, 8)) console.log(`        ${e}`);
    // Every link the run made, taken down whether it got this far or not: the links' account holds each one
    // (and the adopter the one it adopted), published until its owner unpublishes it.
    let down = 0;
    for (const [who, made] of [[linksOwner, true], [adopter, madeAdopter]]) {
      if (!made) continue;
      const { access_token: t } = await mintSession(who).catch(() => ({}));
      if (!t) continue;
      const mine = await (await fetch(`${site}/api/share?op=mine`, { headers: { ...headers, authorization: `Bearer ${t}` } })
        .catch(() => null))?.json().catch(() => ({})) || {};
      for (const one of mine.shared || []) {
        if (!one.published) continue;
        await fetch(`${site}/api/share?op=unpublish&id=${one.id}`, { method: "POST",
          headers: { ...headers, authorization: `Bearer ${t}`, "content-type": "application/json" }, body: "{}" }).catch(() => {});
        down += 1;
      }
    }
    console.log(`  --    the run's links still up at its end, taken down: ${down}`);
    const gone = await Promise.all([deleteAccount(linksOwner), madeAdopter ? deleteAccount(adopter) : true,
      deleteAccount(master), madeOther ? deleteAccount(other) : true]);
    check(`the run's throwaways deleted (links' account, adopter, console owner, the other browser's: ${gone.join(", ")})`,
      gone[0] && gone[1] && gone[3]);
    await browser.close();
  }
  console.log(failed ? `${failed} FAILED` : "share_flow --signed-out: a link with no account, listed nowhere, adopted, taken down");
  process.exit(failed ? 1 : 0);
}

/// POST /api/admin?[query] as [email]'s minted session (the run's console owner).
async function adminJsonAs(email, query) {
  const { access_token: token } = await mintSession(email);
  const reply = await fetch(`${site}/api/admin?${query}`, { method: "POST",
    headers: { ...headers, authorization: `Bearer ${token}`, "content-type": "application/json" }, body: "{}" });
  return reply.json();
}

let id = "";
let link = "";
let ownerPage = null;
let remixId = "";
try {
  // --- 1. The owner shares
  console.log("the owner shares the model on the baseplate");
  const ownerContext = await context({ as: owner });
  ownerPage = await ownerContext.newPage();
  listen(ownerPage, "owner");
  await ownerPage.goto(appUrl, { waitUntil: "domcontentloaded", timeout: 120000 });
  await until(ownerPage, () => (window.brickworksAccount || {}).state === "signed_in",
    "the owner signed in");
  await exampleFromStart(ownerPage, "back", "the owner");
  await until(ownerPage, () => (window.brickworksState || {}).bricks > 0, "a model on the baseplate");
  // The example's parts arrive over the network after it opens.
  await ownerPage.waitForTimeout(Number(args.load || 15000));
  const bricks = (await ownerPage.evaluate(() => window.brickworksState)).bricks;
  await press(ownerPage, "tool_share");
  await until(ownerPage, () => (window.brickworksShare.panel || {}).open, "the Share panel");
  // One box at a time, each read back before the next: keys typed into a
  // canvas drawn in software arrive at the app later than they are sent,
  // and the tags' went nowhere while the description's were still landing.
  // The name was published as "Share Flow Ca" at load 30, its last key
  // still on its way when the next click landed (m84e).
  const shown = (field, want) => until(ownerPage, ([name, text]) => {
    const p = (window.brickworksShare || {}).panel || {};
    return p[name] === text ? p : null;
  }, `the ${field} typed`, 45, [field, want]).catch(() => ({}));
  await type(ownerPage, "share_name", NAME);
  await shown("name", NAME);
  await opened(ownerPage, "share_credit");
  await press(ownerPage, "share_credit");
  // Ticked, it offers the profile's name, and with none (this owner has
  // none), nothing: never a name made from the address, as it offered
  // "Delivered+walk 180 Web" (walk180, 2026-10-23). Given the time the
  // server's answer takes to come back and fill it.
  await ownerPage.waitForTimeout(3000);
  const offered = String(((await state(ownerPage)).panel || {}).author || "");
  check(`ticked Show who made it, with no profile: no name offered, nothing made from the address ("${offered}")`,
    offered === "");
  await type(ownerPage, "share_author", AUTHOR);
  await shown("author", AUTHOR);
  await type(ownerPage, "share_tags", "car, flow test");
  await shown("tags", "car, flow test");
  await type(ownerPage, "share_about", ABOUT);
  const words = await shown("about", ABOUT);
  check(`a description and tags typed; its kind guessed from its name (${words.kind}), CC BY unless changed (${words.licence})`,
    words.tags === "car, flow test" && words.kind === "vehicle" && words.licence === "cc-by-4.0");
  check("List it in the gallery is there, and not ticked", !(await state(ownerPage)).panel.listed
    && Boolean((await controls(ownerPage)).share_list));
  await press(ownerPage, "share_list");
  // What the app shows is published a few frames later, not at the click.
  check("ticked", Boolean(await until(ownerPage, () => ((window.brickworksShare || {}).panel || {}).listed === true,
    "the box ticked", 15).catch(() => false)));
  // The ask at the first public act (commfixA, uxaudit16 #1): this owner is
  // new and never asked, so under List it in the gallery, ticked for them,
  // "Email me once a day when someone comments, makes their own version or
  // follows me", sent with Publish. Before supabase/responses_reach.sql the
  // deployment has none (closed) and nothing is offered.
  const ask = await until(ownerPage, () => {
    const m = (((window.brickworksShare || {}).panel || {}).mail) || {};
    return m.state ? m : null;
  }, "the ask looked up", 30).catch(() => ({}));
  const askHere = ask.state !== "closed";
  if (askHere) {
    // A control is told to the page once its place holds still (Main._page_places): asked for, not read once.
    const askBox = await until(ownerPage, () => (window.brickworksControls || {}).share_mail_ask, "the ask's box told", 15)
      .catch(() => null);
    check(`the ask under it, ticked: ${JSON.stringify(ask)}, told at ${JSON.stringify(askBox)}`, ask.state === "ask"
      && ask.offered === true && ask.ticked === true && Boolean(askBox));
  } else console.log("  --    supabase/responses_reach.sql not applied here: no ask offered");
  const listing = Date.now();
  await press(ownerPage, "share_publish");
  const panel = await until(ownerPage, () => {
    const p = (window.brickworksShare || {}).panel || {};
    return p.state === "published" || p.state === "failed" ? p : null;
  }, "publishing", 180);
  check(`published: ${panel.status}`, panel.state === "published");
  check("...and listed in the gallery, it says", panel.listed === true && /listed in the gallery/.test(panel.status));
  // Its first listing is a public act: the founding builder's number it
  // claimed is said, with the way to the wall (uxaudit16 #3: it was thrown
  // away). A check's account is numbered among the checks' own.
  const wall = await until(ownerPage, () => (window.brickworksControls || {}).share_founder, "See the founders' wall told", 15)
    .catch(() => null);
  check(`...and its founding builder number: ${panel.founder}, "${/You are founding builder no\. \d+\./.exec(panel.status)?.[0] || "not said"}", `
    + `See the founders' wall at ${JSON.stringify(wall)}`,
    panel.founder >= 1 && panel.status.includes(`You are founding builder no. ${panel.founder}.`) && Boolean(wall));
  if (askHere) {
    check(`...and the ask's yes kept, said under the link: "${panel.mail?.said}", the one line about mail there `
      + `(the link's own offer "${panel.watch?.state}")`, panel.mail?.state === "on"
      && /^On: once a day we email you at .+ when someone comments, makes their own version or follows you\.$/.test(panel.mail.said || "")
      && panel.watch?.state !== "offer");
  }
  // Signed in, the link said once too (uxaudit14 #7, polishC): the intro ("A link anyone can open, with no
  // account.") gives way to the status line that says it; listed in the gallery, the guidelines' line stays.
  check(`signed in, the panel names the link once: the status "${panel.status}" and no intro over it ("${panel.intro}")`,
    !panel.intro && /this link/.test(String(panel.status || "")));
  check(`...listed in the gallery, the guidelines' line still shown (guidelines ${panel.guidelines_shown})`,
    panel.guidelines_shown === true);
  id = panel.id;
  link = panel.url;
  check(`a link at this deployment: ${link}`, link === `${site}/m/${id}` && /^[A-Za-z0-9]{10}$/.test(id));
  check("and an embed snippet", String(panel.embed).startsWith(`<iframe src="${site}/m/${id}/embed"`));
  await shot(ownerPage, "1_shared.png");

  const page = await fetchText(link);
  const html = page.bytes.toString("utf8");
  check(`the link's page: ${page.status}, og:title and og:image`, page.status === 200
    && html.includes(`<meta property="og:title" content="${NAME} by ${AUTHOR} — a Brickworks model">`)
    && html.includes(`<meta property="og:image" content="${link}.png?w=1200">`));
  // The credit is the designer's row under its name, the count a pill.
  const credit = /<div class="shared-by">[\s\S]*?<\/div>/.exec(html)?.[0] || "";
  check(`...crediting ${AUTHOR} with the part count`, credit.includes(`<b>${AUTHOR}</b>`)
    && /<li class="pill">[\d,]+ parts?<\/li>/.test(html));
  check("...what was said about it, its tags and its licence",
    html.includes(`<p class="description">${ABOUT}</p>`) && html.includes('href="/gallery?tag=car"')
    && html.includes('href="/gallery?tag=flow%20test"') && html.includes("<b>CC BY 4.0.</b>")
    && html.includes('href="/gallery?kind=vehicle"'));
  const picture = await fetchText(`${link}.png`);
  check(`its picture: ${picture.status} ${picture.type}, ${Math.round(picture.bytes.length / 1024)} KB`,
    picture.status === 200 && picture.type === "image/png" && picture.bytes.length > 1000);
  if (picture.status === 200) writeFileSync(path.join(out, "og_image.png"), picture.bytes);

  console.log("its card on /gallery");
  // Ahead of everything listed before it, newest first; another flow's
  // test model, listed after it while the release runs two at once
  // (preview_checks.sh), may be ahead of it.
  const cards = await galleryCards("1b_gallery.png", "", (shown) => placed(shown, id).ok);
  const stands = placed(cards, id, { since: listing });
  const listedCard = cards.find((c) => c.id === id);
  check(`on /gallery, newest first, ${stands.said}: "${listedCard && listedCard.name}", ${listedCard && listedCard.about}, its picture ${listedCard && listedCard.picture}px wide`,
    stands.ok && listedCard.name === NAME && listedCard.href === `/m/${id}`
    && listedCard.about === `${bricks.toLocaleString("en-US")} part${bricks === 1 ? "" : "s"}, by ${AUTHOR}`
    && listedCard.picture > 0);
  const found = await galleryCards("1c_gallery_search.png", `?q=${WORD}`, (shown) => shown.length > 0);
  check(`found by a word of its description in the search box: ${found.length} card, ${found[0] && found[0].name}`,
    found.length === 1 && found[0].id === id);
  // Its tag's page narrowed by the run's own word: every run's car is
  // tagged "flow test", so the tag alone, most liked first, put this new
  // one behind every earlier run's left in the pool.
  const tagged = await galleryCards("1d_gallery_tag.png", `?tag=flow%20test&q=${WORD}&sort=likes`,
    (shown) => shown.some((c) => c.id === id));
  check(`and by its tag "flow test", its page searched for the run's word ${WORD}: ${tagged.map((c) => c.name).join(", ")}`,
    tagged.some((c) => c.id === id));

  // Its pictures in the light theme and the dark one (docs/SOCIAL.md U15):
  // drawn with nothing behind the model, on the theme's own ground, never a
  // light box on the dark page; the card's four to three.
  console.log("its pictures in the light theme and the dark one");
  mkdirSync(path.join(out, "themes"), { recursive: true });
  await pictureThemes(browser, { site, id, name: WORD, headers, out: path.join(out, "themes"), check, tests: true });
  // Who laid its parts, as the app said (docs/SOCIAL.md U16): the example
  // opened from a file says nothing, and its card goes by its tags. Kept
  // once supabase/made_with.sql is applied; before, nothing is.
  const madeSaid = String(panel.made_with || "");
  const listedJson = JSON.parse((await fetchText(`${site}/api/share?op=list&page=1&tests=1&q=${WORD}`)).bytes.toString("utf8") || "{}");
  const madeKept = ((listedJson.models || []).find((m) => m.id === id) || {}).made_with ?? null;
  check(`who laid its parts: the app said ${madeSaid || "nothing"}, its card says ${madeKept || "nothing"}`,
    madeKept === null || madeKept === madeSaid);

  // --- 2. Somebody with no account opens it
  console.log("a browser that never signed in opens the link");
  const visitorContext = await browser.newContext({ viewport: { width: 1400, height: 900 },
    acceptDownloads: true, extraHTTPHeaders: headers, userAgent: PERSON });
  const visitor = await visitorContext.newPage();
  listen(visitor, "visitor");
  await visitor.goto(link, { waitUntil: "load", timeout: 120000 });
  // A studio link's address waits in data-app until a person points at it,
  // its href the studio's bare one (crawlcut, web/theme.js).
  const onPage = await until(visitor, () => {
    const h1 = document.querySelector("main h1");
    const go = document.querySelector('.model-page a.picture:is([href^="/app?view="],[data-app^="/app?view="])');
    const build = document.querySelector('.model-page .actions a.cta:is([href^="/app?view="],[data-app^="/app?view="])');
    const to = (a) => a.dataset.app || a.getAttribute("href");
    return h1 && go && build ? { name: h1.textContent, go: to(go), build: to(build),
      url: location.href } : null;
  }, "the model's page", 60);
  check(`the link is the model's page: "${onPage.name}", View in 3D (${onPage.go}) and Build it (${onPage.build})`,
    onPage.name === NAME && onPage.go === `/app?view=${id}` && onPage.build === `/app?view=${id}&build`
    && onPage.url === link);
  await visitor.waitForTimeout(1500);
  await shot(visitor, "2a_model_page.png");
  const counted = (await fetchText(link)).bytes.toString("utf8");
  check("the visit counted once: 1 view", counted.includes('<span data-count="views">1 view</span>'));
  // Build it: the step player at step 1, in one press. It was the viewer on
  // the finished model, its own Build it, then Start (walk180 W3). Closed,
  // so the viewer that View in 3D opens next is not this build taken up.
  await visitor.click('.model-page .actions a.cta:is([href^="/app?view="],[data-app^="/app?view="])');
  const building = await until(visitor, () => {
    const b = (window.brickworksShare || {}).build || {};
    return b.open && b.page >= 1 ? b : null;
  }, "the step player", 300).catch(() => ({}));
  check(`Build it opens the step player at step 1 ("${building.caption}")`, building.open === true && building.page === 1);
  await shot(visitor, "2b_build_it.png");
  if (building.open) {
    await press(visitor, "build_close");
    await until(visitor, () => !((window.brickworksShare || {}).build || {}).open, "the step player closed", 60).catch(() => null);
  }
  // The picture's link, followed: a click on it turns the model in 3D on
  // the page itself (viewer369, model_page_flow.mjs 17).
  await visitor.goto(new URL(onPage.go, link).href, { waitUntil: "load", timeout: 120000 });
  const viewing = await until(visitor, () => {
    const v = (window.brickworksShare || {}).view || {};
    return v.state === "ready" || v.state === "gone" || v.state === "failed" ? v : null;
  }, "the viewer", 300);
  check(`the viewer opened the model: ${viewing.name}, ${viewing.parts} parts, by ${viewing.author}`,
    viewing.state === "ready" && viewing.name === NAME && viewing.author === AUTHOR && viewing.parts === bricks);
  const account = await visitor.evaluate(() => window.brickworksAccount || {});
  check(`with no sign-in screen (${account.state}, gated ${account.gated})`, account.gated === false
    && account.state !== "signed_in");
  check(`every part standing (${(await visitor.evaluate(() => window.brickworksState)).bricks} of ${bricks})`,
    (await visitor.evaluate(() => window.brickworksState)).bricks === bricks);
  check(`the address is the link (${visitor.url()})`, visitor.url() === link);
  const view = await state(visitor);
  check("read-only: the store writes nothing", view.read_only === true && view.keeps === false);
  // Count every write the app makes to the browser's storage from here on.
  await visitor.evaluate(() => {
    window.__writes = [];
    const was = window.brickworksWrote;
    window.brickworksWrote = (p, ...rest) => {
      window.__writes.push(p);
      return was ? was(p, ...rest) : undefined;
    };
  });
  const names = Object.keys(await controls(visitor));
  check("its bar: Steps, Booklet, Parts list, Open in Brickworks",
    ["view_steps", "view_booklet", "view_parts", "view_copy"].every((n) => names.includes(n)));
  check(`and nothing of the builder's (${names.filter((n) => /^(new|open|save|tool_|menu_|share_|parts_rail|assistant_rail)/.test(n)).join(", ") || "none"})`,
    !names.some((n) => /^(new|open|save|tool_|menu_|share_|parts_rail|assistant_rail)/.test(n)));
  await shot(visitor, "2_viewer.png");

  console.log("the steps");
  let steps = (await state(visitor)).steps || [];
  check(`the timeline is up at the finished model (${steps})`, steps.length === 2 && steps[0] === steps[1] && steps[1] > 0);
  // A visitor follows on a follower's bar (follower): Start and End are
  // behind its More, pressed as a visitor does.
  const bar = await controls(visitor);
  if (bar.steps_edit && !bar.steps_start) {
    await press(visitor, "steps_edit");
  }
  // Read once the app has told it, as a person sees the plate empty, not at a
  // set time: on a busy preview 1.5 s came before the page was told (rel-m478:
  // "61, then 4 of 61", Start having emptied it all the same).
  const told = (want) => until(visitor, (w) => {
    const s = (window.brickworksShare || {}).steps;
    return s && (w === "start" ? s[0] === 0 : s[0] > 0) ? s : null;
  }, `steps ${want}`, 30, want).catch(async () => (await state(visitor)).steps || []);
  await press(visitor, "steps_start");
  const atStart = await told("start");
  await press(visitor, "steps_next");
  await press(visitor, "steps_next");
  await visitor.waitForTimeout(1500);
  steps = await told("next");
  check(`Start empties the baseplate, Next builds it up (${atStart[0]}, then ${steps[0]} of ${steps[1]})`,
    atStart[0] === 0 && steps[0] > 0 && steps[0] < steps[1]);
  await shot(visitor, "3_steps.png");
  await press(visitor, "steps_end");
  await visitor.waitForTimeout(1000);

  console.log("the part under the pointer");
  const middle = (await controls(visitor)).view;
  let named = "";
  for (const [dx, dy] of [[0, 0], [0, 40], [30, 20], [-30, 20], [0, -30], [60, 40], [-60, 40]]) {
    await visitor.mouse.move(middle.x + dx, middle.y + dy, { steps: 4 });
    await visitor.waitForTimeout(1200);
    named = (await state(visitor)).view.hover;
    if (named) break;
  }
  check(`it is named: ${named}`, Boolean(named));
  await shot(visitor, "4_hover.png");

  console.log("the parts list");
  await press(visitor, "view_parts");
  await until(visitor, () => window.brickworksShare.parts_open, "the parts list");
  await shot(visitor, "5_parts.png");
  for (const [button, ext, needle] of [["parts_bricklink", ".xml", "<INVENTORY>"], ["parts_rebrickable", ".csv", ","]]) {
    const coming = visitor.waitForEvent("download", { timeout: 60000 });
    // Each list is a row of Buy or export (ShopMenu, uxfixJ), opened first.
    await press(visitor, "parts_export");
    await visitor.waitForTimeout(800);
    await press(visitor, button);
    const download = await coming.catch(() => null);
    const file = download ? path.join(out, download.suggestedFilename()) : "";
    if (download) await download.saveAs(file);
    const body = file ? readFileSync(file, "utf8") : "";
    check(`${button.replace("parts_", "")} gives ${download ? download.suggestedFilename() : "nothing"}`,
      file.endsWith(ext) && body.includes(needle));
  }
  await press(visitor, "parts_done");

  console.log("the booklet");
  const tabComing = visitorContext.waitForEvent("page", { timeout: 60000 });
  await press(visitor, "view_booklet");
  const tab = await tabComing.catch(() => null);
  let pages = 0;
  if (tab) {
    listen(tab, "booklet");
    // Twenty minutes: alone it is about a minute, but at a load of 45 with
    // the viewer drawing beside it in software it once took over ten.
    const started = Date.now();
    while (Date.now() - started < 1200000 && pages === 0) {
      pages = await tab.evaluate(() => document.querySelectorAll("section.page").length).catch(() => 0);
      if (!pages) await tab.waitForTimeout(2000);
    }
    if (pages) {
      await tab.waitForTimeout(1500);
      await shot(tab, "6_booklet.png");
    }
    check(`it opens in a tab, ${pages} pages, ${Math.round((Date.now() - started) / 1000)} s`, pages > 0);
    // Closed, so a booklet still drawing takes no more of the machine
    // from the pages after it.
    await tab.close().catch(() => {});
  } else {
    check("it opens in a tab", false);
  }

  console.log("nothing that edits");
  const before = await visitor.evaluate(() => window.brickworksState.bricks);
  await visitor.mouse.click(middle.x, middle.y + 30);
  await visitor.mouse.move(middle.x, middle.y);
  await visitor.mouse.down();
  await visitor.mouse.move(middle.x + 140, middle.y, { steps: 8 });
  await visitor.mouse.up();
  for (const key of ["Delete", "Backspace", "q", "r", "x", "Control+z", "Control+v", "Control+d", "Control+s"]) {
    await visitor.keyboard.press(key);
    await visitor.waitForTimeout(200);
  }
  await visitor.waitForTimeout(4000);
  const after = await visitor.evaluate(() => ({ bricks: window.brickworksState.bricks,
    selected: window.brickworksState.selected, writes: window.__writes,
    session: localStorage.getItem("brickworks.session") }));
  check(`a click, a drag and Delete, Q, R, X, Ctrl Z/V/D/S change nothing (${after.bricks} bricks, ${after.selected} selected)`,
    after.bricks === before && after.selected === 0);
  check(`nothing written to the browser's storage (${after.writes.length} writes)`, after.writes.length === 0);
  check("and no session kept", after.session === null);

  console.log("the card, in somebody else's page");
  const card = await fetchText(`${link}/embed`);
  check(`the card: ${card.status}, frameable anywhere`, card.status === 200 && /frame-ancestors \*/.test(card.csp));
  // Somebody else's site: a page of its own origin on this machine, since
  // frame-ancestors * matches only pages served over a network scheme.
  const blogServer = http.createServer((_q, reply) => {
    reply.writeHead(200, { "content-type": "text/html; charset=utf-8" });
    reply.end(`<html><body style="margin:24px;font-family:sans-serif;background:#f6f3ec">
      <h2>My blog post</h2><p>Look what I built:</p>${panel.embed}</body></html>`);
  });
  await new Promise((done) => blogServer.listen(0, "127.0.0.1", done));
  const blog = await visitorContext.newPage();
  listen(blog, "blog");
  await blog.goto(`http://127.0.0.1:${blogServer.address().port}/post.html`, { waitUntil: "load", timeout: 60000 });
  let cardText = "";
  for (let n = 0; n < 30 && !cardText.includes("Build it"); n++) {
    const framed = blog.frames().find((f) => f.url().includes(`/m/${id}/embed`));
    cardText = framed ? await framed.evaluate(() => document.body.innerText).catch(() => "") : "";
    if (!cardText.includes("Build it")) await blog.waitForTimeout(2000);
  }
  blogServer.close();
  check(`it renders in an iframe, Build it and View in 3D: "${cardText.replace(/\s+/g, " ").trim()}"`,
    cardText.includes(NAME) && cardText.includes("Build it") && cardText.includes("View in 3D"));
  await shot(blog, "7_embed.png");
  await blog.close();

  // --- 3. Open in Brickworks
  console.log("Open in Brickworks");
  // Every file the app writes, so the save into their models is seen.
  await visitorContext.addInitScript(() => {
    let inner;
    window.__writes = [];
    Object.defineProperty(window, "brickworksWrote", {
      configurable: true,
      get() { return inner ? (p, ...rest) => { window.__writes.push(p); return inner(p, ...rest); } : undefined; },
      set(v) { inner = v; },
    });
  });
  // The studio is anybody's (trystudio): signed out, the copy is made at
  // once on the device, no sign-in asked.
  await press(visitor, "view_copy");
  const copied = await until(visitor, (want) => {
    const s = window.brickworksShare || {};
    const st = window.brickworksState || {};
    const a = window.brickworksAccount || {};
    return a.state !== "signed_in" && !a.gated && s.title && s.title.startsWith("Share Flow Car")
      && !location.search.includes("copy=") && st.bricks === want
      ? { title: s.title, bricks: st.bricks, search: location.search } : null;
  }, "the copy, signed out", 300, bricks);
  // Saved once its parts are all in: the bar says so.
  await visitor.waitForTimeout(4000);
  const copiedNow = await visitor.evaluate(() => ({ bricks: window.brickworksState.bricks, writes: window.__writes || [],
    gated: window.brickworksAccount.gated, viewing: window.brickworksShare.viewing, read_only: window.brickworksShare.read_only }));
  check(`copied into their models as "${copied.title}" with no sign-in asked, ${copiedNow.bricks} parts, editable`,
    copiedNow.bricks === bricks && !copiedNow.read_only && copiedNow.viewing === "" && !copiedNow.gated);
  const kept = copiedNow.writes.find((w) => /models\/Share Flow Car/.test(w)) || "";
  check(`...and saved there (${kept || copiedNow.writes.join(", ") || "nothing written"})`, Boolean(kept));
  await shot(visitor, "8_copied_signed_out.png");
  // Signed in as a returning visitor would be: the session where the app
  // keeps one. The copy is theirs, opened again, never made twice.
  await keepSession(visitorContext, copier);
  await visitor.reload({ waitUntil: "domcontentloaded" });
  const mine = await until(visitor, (want) => {
    const s = window.brickworksShare || {};
    const st = window.brickworksState || {};
    return (window.brickworksAccount || {}).state === "signed_in" && s.title === want ? { title: s.title } : null;
  }, "the copy, signed in", 300, copied.title);
  check(`signed in, the same copy is theirs: "${mine.title}"`, mine.title === copied.title);
  await shot(visitor, "9_copied.png");
  // Back signed in at /app, a person meets Welcome back over the copy the tab brought back (Continue listing
  // it), and puts it away by its x to go on with the copy, as they would.
  const back = await answerStart(visitor, "close", { seconds: 60 });
  console.log(`  --    back signed in: ${back.met === "back" ? `Welcome back over the copy, put away by its x (${back.done})`
    : back.met ? `met "${back.met}"` : "no start over the copy"}`);
  if (back.met) check("Welcome back over the copy goes by its x", back.done);

  console.log("the copy, shared by the one who copied it");
  await press(visitor, "tool_share");
  await until(visitor, () => (window.brickworksShare.panel || {}).open, "their Share panel");
  check(`it knows what it is a copy of (${(await state(visitor)).panel.remixed_from})`,
    (await state(visitor)).panel.remixed_from === id);
  await type(visitor, "share_name", "Share Flow Remix");
  await press(visitor, "share_publish");
  const remix = await until(visitor, () => {
    const p = (window.brickworksShare || {}).panel || {};
    return p.state === "published" || p.state === "failed" ? p : null;
  }, "publishing the remix", 180);
  remixId = remix.id || "";
  check(`shared at a link of its own, not listed: ${remix.status}`, remix.state === "published"
    && remixId && remixId !== id && remix.listed === false);
  const remixPage = (await fetchText(`${site}/m/${remixId}`)).bytes.toString("utf8");
  check("its page says remixed from, with a link to the owner's",
    remixPage.includes(`Remixed from <a href="/m/${id}">${NAME}</a>`));
  const ownerPageNow = (await fetchText(link)).bytes.toString("utf8");
  check("and the owner's page counts the remix, shared by link and so not named",
    ownerPageNow.includes(">1 remix<") && ownerPageNow.includes("shared by link, not in the gallery")
    && !ownerPageNow.includes(`/m/${remixId}"`));
  await shot(visitor, "9b_remix_shared.png");

  // --- 4. Out of the gallery, then unpublished
  console.log("the owner unticks List it in the gallery and updates the link");
  // Closed and opened again, as somebody coming back to it would.
  if ((await state(ownerPage)).panel.open) await press(ownerPage, "share_done");
  await press(ownerPage, "tool_share");
  await until(ownerPage, () => (window.brickworksShare.panel || {}).open, "the Share panel again");
  // Opened again, the box says what the link is: listed.
  await until(ownerPage, () => (window.brickworksShare.panel || {}).listed === true, "the box ticked, as the link is", 30);
  // Pressed as soon as it shows, as a person may: the account's list read
  // back for the link (SharePanel._check_link) can answer after the press,
  // and it ticked the box again (share3, 12-19). Said, with whether it did.
  const checksBefore = Number((await state(ownerPage)).panel.link_checks) || 0;
  await press(ownerPage, "share_list");
  // Unticked before Publish is pressed: pressed where Publish stood, the
  // box never changed and the link was published listed again.
  const unticked = await until(ownerPage, () => (window.brickworksShare.panel || {}).listed === false, "the box unticked", 10)
    .then(() => true, () => false);
  // A moment more for a late read-back to come in: the box must stay as pressed.
  await ownerPage.waitForTimeout(3000);
  const checksAfter = Number((await state(ownerPage)).panel.link_checks) || 0;
  console.log(`  --    the link read back ${checksAfter - checksBefore} time(s) after the press`);
  const stayed = unticked && (await state(ownerPage)).panel.listed === false;
  await ownerPage.screenshot({ path: `${out}/9b2_unticked.png` }).catch(() => {});
  check(`List it in the gallery unticked, and still so 3 s on (${JSON.stringify(await ownerPage.evaluate(() => (window.brickworksControls || {}).share_list || null))})`,
    stayed);
  await press(ownerPage, "share_publish");
  const unlisted = await until(ownerPage, () => {
    const p = (window.brickworksShare || {}).panel || {};
    // "Updated", or since versions (72eb1ae6) "Version 2 is up at this link".
    return (p.state === "published" && /^(Updated|Version \d+ is up)/.test(p.status)) || p.state === "failed" ? p : null;
  }, "updating the link", 180);
  check(`updated, not listed: ${unlisted.status}`, unlisted.state === "published" && unlisted.listed === false
    && !/gallery/.test(unlisted.status));
  // A link listed nowhere, signed in, as signed out (uxaudit14 #7, polishC): said once, and with More options
  // shut, Use a Hero picture and the guidelines' line are under it, the room under the link the ask's.
  if ((await state(ownerPage)).panel.more) await press(ownerPage, "share_more");
  const quiet = await until(ownerPage, () => {
    const p = (window.brickworksShare || {}).panel || {};
    return p.more === false ? p : null;
  }, "More options shut", 15).catch(() => ({}));
  check(`signed in, listed nowhere: the link named once ("${quiet.status}", intro "${quiet.intro}"), Use a Hero picture `
    + `and the guidelines' line under More options (hero ${quiet.hero_shown}, guidelines ${quiet.guidelines_shown})`,
    quiet.more === false && !quiet.intro && /this link/.test(String(quiet.status || ""))
    && !quiet.hero_shown && !quiet.guidelines_shown);
  await shot(ownerPage, "9b3_listed_nowhere.png");
  // Asked by the run's own word, which found it while it was listed (1c):
  // newest first alone, other runs' models listed since pushed it off the
  // first page whether it was gone or not.
  const unlistedCards = await galleryCards("9c_gallery_unlisted.png", `?q=${WORD}`, (shown) => !shown.some((c) => c.id === id));
  check(`gone from /gallery: its own word ${WORD} finds ${unlistedCards.length} cards, none of it`,
    !unlistedCards.some((c) => c.id === id));
  check("and the link still works", (await fetchText(link)).status === 200);

  console.log("the owner takes it down");
  await opened(ownerPage, "share_unpublish");
  await press(ownerPage, "share_unpublish");
  const down = await until(ownerPage, () => {
    const p = (window.brickworksShare || {}).panel || {};
    return p.state === "unpublished" || p.state === "failed" ? p : null;
  }, "unpublishing", 120);
  check(`unpublished: ${down.status}`, down.state === "unpublished");
  await shot(ownerPage, "10a_unpublished_panel.png");
  // Every other page drawn in software was still running: at a load of 66
  // a fresh viewer did not boot in five minutes beside them, and alone it
  // takes about fifteen seconds.
  await visitorContext.close();
  await ownerContext.close();
  const late = await context();
  const lateComer = await late.newPage();
  listen(lateComer, "late");
  // Within the CDN's minute (SHARED_CACHE), as a person loading it again.
  let gone = await lateComer.goto(link, { waitUntil: "load", timeout: 120000 });
  for (const end = Date.now() + 120000; gone.status() !== 410 && Date.now() < end;) {
    await lateComer.waitForTimeout(5000);
    gone = await lateComer.reload({ waitUntil: "load", timeout: 120000 });
  }
  await lateComer.waitForTimeout(1500);
  const said = await lateComer.evaluate(() => document.body.innerText);
  check(`the link says so: ${gone.status()} "${said.split("\n")[0]}"`, gone.status() === 410
    && said.includes("This model is no longer shared") && !said.includes(NAME));
  await shot(lateComer, "10_unpublished.png");
  await lateComer.goto(`${site}/app?view=${id}`, { waitUntil: "domcontentloaded", timeout: 120000 });
  const viewerGone = await until(lateComer, () => {
    const v = (window.brickworksShare || {}).view || {};
    return v.state === "gone" || v.state === "ready" ? v : null;
  }, "the viewer of a link taken down", 300);
  check(`and so does the viewer: "${viewerGone.title}"`, viewerGone.state === "gone"
    && viewerGone.title === "This model is no longer shared");
  await shot(lateComer, "11_viewer_unpublished.png");
} catch (trouble) {
  check(String(trouble.stack || trouble).split("\n").slice(0, 3).join(" | "), false);
} finally {
  check(`no script errors or refused requests (${errors.length})`, errors.length === 0);
  for (const e of errors.slice(0, 8)) console.log(`        ${e}`);
  // Taken down if it is still up, then both accounts, and their rows.
  if (id && ownerPage) {
    const { access_token } = await mintSession(owner).catch(() => ({}));
    if (access_token) {
      await fetch(`${site}/api/share?op=unpublish&id=${id}`, { method: "POST",
        headers: { ...headers, authorization: `Bearer ${access_token}` } }).catch(() => {});
    }
  }
  if (remixId) {
    const { access_token } = await mintSession(copier).catch(() => ({}));
    if (access_token) {
      await fetch(`${site}/api/share?op=unpublish&id=${remixId}`, { method: "POST",
        headers: { ...headers, authorization: `Bearer ${access_token}` } }).catch(() => {});
    }
  }
  // Each account exists from its first session minted; the copier's only
  // if the flow got that far.
  // Said by what is left: an account the run never made is not left.
  const left = await deleteAccounts([owner, copier]);
  check(`the run's accounts are gone, its shared rows with them: ${left.join(", ") || "none left"}`, !left.length);
  await browser.close();
}
console.log(failed ? `${failed} FAILED` : "a model can be shared by link, looked at by anyone, and taken down");
process.exit(failed ? 1 : 0);
