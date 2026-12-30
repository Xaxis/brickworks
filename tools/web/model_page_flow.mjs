// A model's page, /m/<id> (api/share.js, web/model-page.js; docs/SOCIAL.md
// U4): does it lead with the work, say what can be done as buttons with
// counts, and lead on to more?
//
//   node tools/web/model_page_flow.mjs [--out=DIR]                     # this checkout's web/ and api/
//   node tools/web/model_page_flow.mjs --url=<deployment> [--out=DIR]  # a deployment's pages
//   [--widths=390,1280] [--themes=light,dark]
//
// With no --url nothing leaves this machine: the pages are made by this
// checkout's api/ and every API call is answered by design_stand_in.mjs,
// as design_flow.mjs does. With --url (a preview: BW_BYPASS=$VERCEL_BYPASS)
// the pages are the deployment's own, its gallery's first model, and only
// what a signed-in page asks is answered here.
//
// At 390 x 844 and 1280 x 900, light and dark, signed out and signed in:
//
//   1. Media first. At 390 the picture leads, and it, the name, the
//      designer and the action bar are wholly on the first screen. At 1280
//      the picture and the column beside it are on the first screen, and
//      the column is still beside it, on screen, after the page scrolls.
//   2. One action bar: Like, Save, Share and More, each named for a
//      screen reader with its count ("Like, 96 likes"), the count beside
//      its icon, and never a count of none; no Comment and no I built it
//      (pagekit): the Comments and Builds tabs carry those counts.
//   3. Share opens its sheet (docs/SOCIAL.md U14), the site's dialog: the
//      page's link, selected, and Copy link puts it on the clipboard and
//      says "Link copied" in the sheet; the embed code, and Copy code puts
//      the iframe on the clipboard; Post it to (section 7): Reddit,
//      Bluesky, Pinterest, X, Facebook and Email, each its own share page
//      with the link, Reddit's opened in a new tab and said in the sheet;
//      Escape closes it, back on Share. Where the browser has a share
//      sheet of its own (navigator.share), the sheet offers it too, given
//      the link, and nothing copied.
//   4. Save, signed out, asks to sign in; signed in, its arrow opens the
//      card's panel (web/keep.js, lists2a: one Save on the card and the
//      page), Saved first and ticked when it is saved.
//   5. More holds Download first, a link to the model's .mpd file, then
//      Report it and Takedown requests (the embed code is in Share's
//      sheet); for its owner, their own come before them, in place of
//      Report it.
//   6. More by and Similar models show only with three cards or more, six
//      at most. On the stand-in: the watchtower has More by Robin Castell
//      (3) and no Similar (2 found); its remix at dusk has Similar (3: kind
//      and a shared tag) and no More by (Jo has no other model).
//   7. The paragraph that explained the buttons is gone.
//   8. Tabs under it (pagekit, web/tabs.js), a row of role tablist:
//      Overview, Comments, Parts, Builds, Remixes and (with two or more
//      versions, or one shared as work in progress) Log, in that order, each with its count once there is one and
//      never a count of none; Overview chosen on open, its panel alone
//      shown. A tab pressed shows its panel alone, marked aria-selected,
//      its key in the address (#comments), the page where it was; Right,
//      Left, Home and End move along the tabs choosing as they go, the
//      focus with them; Back goes back to the tab before; and
//      /m/<id>#comments opens on Comments.
//   9. A strip of its pictures under the picture: the published one first
//      and marked, then the photos; choosing one shows it in the picture's
//      place. With none it is not shown, but to its owner, who has Add a
//      picture there, which opens the photo form.
//  10. A model with no comments, builds or remixes (the stand-in's bakery,
//      Sam's, shared by link): each of those tabs, chosen, says so in one
//      line in its panel (.obj-empty; the comments' in their list), with
//      the way in, and no count of none is shown anywhere.
//  11. The last screen always has another model to open: with neither row,
//      the gallery's own (More in the gallery).
//  12. Comments that talk (docs/SOCIAL.md U8), on the stand-in's
//      watchtower, its Comments tab chosen: the newest thread first and its
//      replies oldest first under it; an avatar on every one; Designer on
//      Robin's (the model's owner's); a step comment's pill a link to the
//      viewer at that step (an older version's changed step, that version's
//      viewer); the box shown to everybody, above the list, and Reply on
//      each comment opening a box under its thread; signed out, sending
//      asks to sign in and keeps what was typed; signed in, the reply goes.
//  14. In N lists (docs/SOCIAL.md U11; collections until lists2a): a pill
//      among its facts going to its In lists block, the last part of
//      Overview (Overview chosen, the block on screen), a card for each
//      public list it is in; no tab of its own (pagekit); none when it is
//      in none. The watchtower is in two (Robin's and Sam's public ones),
//      the dusk in one.
//  15. The embed (/m/<id>/embed) in the theme its viewer chose: light
//      chosen on a dark computer is light, dark chosen on a light one dark,
//      and with no choice the computer's. Its button is Build it, the
//      guided build at step 1 as the page's Build it is (/app?view=<id>
//      &build), its picture saying View in 3D, a button that turns it there
//      (tools/web/embed_flow.mjs drives it), and its name the model's page,
//      each link a tab of its own; in a frame a phone's column wide the bar
//      still fits, Build it whole.
//  16. Its parts (site278): a Parts tab and panel saying one count, the
//      app's (api/_parts.js); the list not asked for while its panel is
//      hidden, asked once its tab is chosen and drawn into the space kept
//      for it in the panel, nothing under it moving; a row a colour over its lots, the lots' counts adding up to
//      the total, Kind grouping them by kind; each lot on screen its part
//      drawn on the page from its geometry (site304, web/part-pictures.js):
//      a canvas in place of the swatch, a part on it (not blank, lit and
//      lined) and the lot's colour in it, again at once after Kind and
//      Colour; no picture loaded from anywhere, and a policy that lets none
//      in but the site's own and talks only to it and its Supabase project
//      (the store the geometry comes from); the BrickLink wanted list well-formed
//      XML of ITEMTYPE P, ITEMID, a numbered COLOR and MINQTY, adding up to
//      the total less what it says it left off; the Rebrickable CSV
//      Part,Color,Quantity likewise; the LEGO® Pick a Brick CSV
//      (sitepickabrick) a link a file, each elementId,quantity with LEGO's
//      line ends, 400 lines and 999 of an element at most, byte for byte
//      the list api/_parts.js pickABrick makes of the same version's lots
//      as its parts.json gives them, its pieces and the pieces it leaves
//      off adding up to the total, and what it leaves off said under the
//      buttons, counted; and Download (More's first) the stored file byte
//      for byte, signed out, named for the model. And Like says its name
//      beside its icon.
//  17. In 3D, here (viewer369, tools/viewer/inline.js), on the watchtower
//      (a deployment's first model), signed out: none of the 3D view's code
//      (viewer3d.js, three.js and all) asked for until View in 3D is used;
//      then it in the picture's frame, nothing on the page moving; a
//      frame drawn with the model whole in it, timed to a pixel read back
//      (SwiftShader draws late); its tools named, and Open in the app the picture's own link;
//      on a laptop the arrows turn it, + zooms in, 0 and Reset the view go
//      back to where it started; Full screen fills the window, the model
//      fitted to it, and goes back to the frame as it was; on a phone a
//      swipe up the 3D view scrolls the page and leaves the model as it was
//      (touch-action pan-y until the person takes hold), a swipe across
//      turns it; Back to the picture puts the picture back. Its costs said: the code's bytes,
//      the scene's, the geometry's, and the first frame from the click.
//  19. Change it with your Claude (claudelink), signed out: Open in the
//      studio's second half, named for a screen reader, beside it in one
//      control on the page's width; Tab from Open in the studio reaches it,
//      Enter opens the panel with the keyboard in What should it change?;
//      Copy for Claude copies the message (the model's link, open_model
//      link=<id> and the ask, as one line: Unicode spaces made spaces, the
//      zero-width gone) and says so; an ask over 500 characters refused in
//      words, nothing copied; Connect Claude keeps the message for the
//      connect page; Escape closes it, back on the button. On a phone with
//      a share sheet, Share to Claude hands it the message.
//  20. A set's page offers its parts, the studio, buying them and its
//      building instructions (sitefixB; sitewalk #1: a set LDraw has no
//      model of, most of the 21,300, had no way to its instructions), for
//      one set with an LDraw model (6080-1) and one without (21336-1), at
//      each width and theme and in German: the Parts tab, Build it and our
//      Step by step in 3D (the model's) or Open its parts in the studio (none),
//      Add to a BrickLink wanted list, and one Building instructions line
//      after them: LEGO's own page for the number (lego.com) first and
//      Rebrickable's list second, each in a new tab, saying so, with no
//      referrer and nothing added to the address; on the first screen at
//      1280, the first two at 390; each link whole, nothing sideways.
//
// Pictures in --out: each page whole and its first screen (-fold), and
// Save's lists and More open, and Change it with your Claude open (_claude);
// each set's page's first screen (set_<number>_<width>_<theme>_<lang>).
import { launch } from "./browser.mjs";
import * as stand from "./design_stand_in.mjs";
import { PICK_A_BRICK_LINES, PICK_A_BRICK_MOST, pickABrick } from "../../api/_parts.js";
import { mkdirSync, readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "../..");
const remote = args.url ? String(args.url).replace(/\/+$/, "").replace(/\/app$/, "") : "";
const base = remote || stand.ORIGIN;
const out = args.out ? path.resolve(String(args.out)) : "";
if (out) mkdirSync(out, { recursive: true });
const widths = String(args.widths || "390,1280").split(",").map(Number);
const themes = String(args.themes || "light,dark").split(",");
const bypass = process.env.BW_BYPASS || process.env.VERCEL_BYPASS || "";
const headers = remote && bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};

let passed = 0;
let failed = 0;
const check = (what, ok) => {
  if (ok) passed += 1;
  else failed += 1;
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
};
/// Until the page stops scrolling (the site scrolls smoothly to a part).
async function settled(page) {
  let last = -1;
  for (let at = 0; at < 30; at++) {
    await page.waitForTimeout(120);
    const y = await page.evaluate(() => scrollY);
    if (y === last) return;
    last = y;
  }
}
const until = (page, test, arg, ms = 8000) => page.waitForFunction(test, arg, { timeout: ms }).then(() => true, () => false);
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
/// [key]'s tab pressed, as a visitor does (web/tabs.js), until its panel shows.
async function choose(page, key) {
  await page.click(`#page-tabs [data-tab="${key}"]`);
  return until(page, (k) => !document.getElementById(k)?.hidden, key, 4000);
}
/// 8's tabs as they are, read in the page: the tabs shown, the ones chosen,
/// the panels shown, the tab with the focus, the address's key, and how far
/// down the page is.
function tabsNow() {
  const tabs = [...document.querySelectorAll('#page-tabs [role="tab"]')].filter((tab) => !tab.hidden);
  return { keys: tabs.map((tab) => tab.dataset.tab), hash: location.hash, y: Math.round(scrollY),
    chosen: tabs.filter((tab) => tab.getAttribute("aria-selected") === "true").map((tab) => tab.dataset.tab),
    shown: [...document.querySelectorAll('.obj-panels > [role="tabpanel"]')].filter((panel) => !panel.hidden).map((panel) => panel.id),
    focused: document.activeElement?.closest?.('#page-tabs [role="tab"]')?.dataset.tab || "" };
}
/// 10's line where a tab has nothing yet, read once its tab is chosen: its
/// words and whether they show, the lines its panel says, whether its way
/// in shows, and any count of none its panel says in words.
function emptyOf(key) {
  const shown = (el) => Boolean(el) && !el.hidden && el.getClientRects().length > 0;
  const panel = document.getElementById(key);
  const [line, lines, ways] = {
    comments: ["#comments .comment-list .none", "#comments p.note:not(.owner-line), #comments li.note",
      "#comments .comment-why button, #comments form.comment-new"],
    builds: ["#builds .obj-empty.no-builds", "#builds > p", "#builds [data-add-build]"],
    // The studio link's address is in data-app until a person points at it (crawlcut).
    remixes: ["#remixes .obj-empty", "#remixes > p", '#remixes .obj-empty a:is([href^="/app?copy="],[data-app^="/app?copy="])'],
  }[key];
  const one = document.querySelector(line);
  return { panel: shown(panel), words: one?.textContent.replace(/\s+/g, " ").trim() || "", shown: shown(one),
    lines: [...document.querySelectorAll(lines)].filter((el) => shown(el) && el.textContent.trim()).length,
    wayIn: [...document.querySelectorAll(ways)].some(shown),
    noneSaid: panel?.innerText.match(/(^|[^\d,])0 (comments?|builds?|built|remix(es)?|likes?|views?|photos?)\b/g) || [] };
}

// The pages visited, and what each must lead on to: the number of cards in
// More by and in Similar (0 for no row). On a deployment, its own model, and
// only that a row shown has three to six.
const PAGES = remote ? [] : [
  { name: "watchtower", path: `/m/${stand.MODEL_ID}`, by: 3, like: 0, favourite: true, designer: "Robin Castell",
    tabs: ["Overview", "Comments 6", "Parts 3", "Builds 37", "Remixes 3", "Log 2"], thumbs: 3, threads: true, lists: 2 },
  { name: "dusk", path: "/m/DesignRmx1", by: 0, like: 3, favourite: false, designer: "Jo Lindqvist",
    tabs: ["Overview", "Comments 1", "Parts 3", "Builds 3", "Remixes"], thumbs: 0, lists: 1 },
  // Signed in, Sam's own: More has the owner's own in place of Report it.
  { name: "bakery", path: "/m/SamModel02", by: 0, like: 0, gallery: true, favourite: false, designer: null,
    tabs: ["Overview", "Comments", "Parts 3", "Builds", "Remixes"], thumbs: 0, empty: true, owner: true, lists: 0 },
];
let remoteDb = "";
const asProject = (text) => (remoteDb ? text.split(stand.DB).join(remoteDb) : text);
if (remote) {
  try {
    remoteDb = new URL((await (await fetch(`${remote}/api/account`, { headers })).json()).url).origin;
  } catch { /* none: the stand-in's own */ }
  const listed = await (await fetch(`${remote}/api/share?op=list&page=1`, { headers })).json().catch(() => ({}));
  const first = (listed.models || [])[0];
  if (first) PAGES.push({ name: "first", path: `/m/${first.id}`, by: null, like: null, favourite: null, designer: null });
  else check("the deployment's gallery has a model to visit", false);
}

/// What the page shows of itself, read in the page.
function read() {
  const box = (el) => {
    if (!el) return null;
    const r = el.getBoundingClientRect();
    return { top: r.top, bottom: r.bottom, left: r.left, right: r.right, width: r.width, height: r.height };
  };
  const bar = document.getElementById("marks");
  // Save is the card's control (web/card.js keepHtml, lists2a): its main
  // button, named "Save <the model>", read as Save; its arrow is its own.
  const buttons = bar ? [...bar.querySelectorAll(":scope > button, :scope > a, :scope > .keep > [data-keep-main], :scope > details > summary")] : [];
  const named = buttons.filter((b) => !b.hidden && b.getClientRects().length).map((b) => ({
    label: (b.getAttribute("aria-label") || "").replace(b.matches("[data-keep-main]") ? /^.*$/ : /^Saved$/, "Save"),
    // (Its count is the keep control's own, which lists2a's flows check.)
    n: b.matches("[data-keep-main]") ? "" : b.querySelector(".n")?.textContent || "",
    box: box(b), pressed: b.getAttribute("aria-pressed"),
  }));
  const rows = Object.fromEntries(["more-by", "similar", "from-gallery"].map((key) => [key,
    document.getElementById(key) ? document.querySelectorAll(`#${key} .model`).length : 0]));
  const zeros = [...document.querySelectorAll("#marks .n, .facts .pill, #page-tabs .n")]
    .filter((el) => el.getClientRects().length && /^0\b|(^|\s)0 \w/.test(el.textContent.trim()))
    .map((el) => el.textContent.trim());
  return {
    viewport: { width: innerWidth, height: innerHeight },
    picture: box(document.querySelector(".model-page .picture")),
    title: box(document.querySelector(".model-page h1")),
    designer: box(document.querySelector(".shared-by")),
    designerName: document.querySelector(".shared-by .names b")?.textContent || "",
    designerLink: document.querySelector(".shared-by a.who")?.getAttribute("href") || "",
    avatar: Boolean(document.querySelector(".shared-by .avatar")),
    bar: box(bar),
    side: box(document.querySelector(".model-page .side")),
    named, rows, zeros,
    // The buttons the tabs took over (pagekit), drawn or not.
    oldMarks: document.querySelectorAll('#marks [data-mark="comment"], #marks [data-mark="built"]').length,
    tabs: [...document.querySelectorAll("#page-tabs a")].filter((a) => !a.hidden)
      .map((a) => a.textContent.replace(/\s+/g, " ").trim()),
    tablist: document.getElementById("page-tabs")?.getAttribute("role") || "",
    // Each tab's count, as Comments and Builds now carry theirs.
    counts: Object.fromEntries([...document.querySelectorAll("#page-tabs [data-tab]")]
      .map((a) => [a.dataset.tab, a.querySelector(".n")?.textContent || ""])),
    strip: (() => {
      const row = document.getElementById("pictures");
      if (!row || row.hidden) return null;
      return { thumbs: [...row.querySelectorAll("a.thumb")].map((a) => ({ href: a.getAttribute("href"),
        current: a.getAttribute("aria-current") === "true" })),
      add: Boolean(row.querySelector("[data-add-picture]:not([hidden])")), box: box(row) };
    })(),
    // Its owner's Add a picture: in the strip, or over the picture while
    // there is no strip (site275: a strip shown for it alone moved the page).
    addPicture: (() => {
      const add = document.querySelector("[data-add-picture]");
      return add && !add.hidden ? (add.closest("#pictures") ? "strip" : "picture") : "";
    })(),
    // The page's last cards, and any count of none said in words.
    lastCards: (() => {
      const rows = [...document.querySelectorAll("main .next")];
      return rows.length ? rows[rows.length - 1].querySelectorAll(".model").length : 0;
    })(),
    noneSaid: (document.querySelector("main")?.innerText.match(/(^|[^\d,])0 (comments?|builds?|built|remix(es)?|likes?|views?|photos?)\b/g) || []),
    // The old paragraph that said what View in 3D and Open in Brickworks do.
    paragraph: /View in 3D turns it, steps through its build/.test(document.body.innerText),
    sideways: document.documentElement.scrollWidth > document.documentElement.clientWidth + 1,
  };
}

/// 16's pictures: every lot row on screen, once each has its picture or
/// has kept its swatch (data-picture), read pixel by pixel. A picture is a
/// canvas where the swatch was, a part on it (between a twentieth and
/// nineteen twentieths of the square covered, in three shades or more:
/// lit faces and lines), and the lot's colour in it (a third of the part
/// within a shade of it). On the stand-in every lot is drawn; on a
/// deployment's model a part its file carries keeps its swatch, and one
/// lot drawn at the least.
async function lotPictures(page, label, how) {
  const settled = await until(page, () => {
    const pics = [...document.querySelectorAll("#parts .lot:not([hidden]) .pic")].filter((pic) => {
      const r = pic.getBoundingClientRect();
      return r.bottom > 0 && r.top < innerHeight;
    });
    return pics.length > 0 && pics.every((pic) => pic.dataset.picture === "drawn" || pic.dataset.picture === "none");
  }, null, 30000);
  const lots = await page.evaluate(() => [...document.querySelectorAll("#parts .lot:not([hidden])")].filter((li) => {
    const r = li.getBoundingClientRect();
    return r.bottom > 0 && r.top < innerHeight;
  }).map((li) => {
    const pic = li.querySelector(".pic");
    const canvas = pic.querySelector("canvas");
    const hex = (li.querySelector(".meta .swatch rect")?.getAttribute("fill") || "").replace("#", "");
    const row = { part: li.dataset.part, hex, state: pic.dataset.picture || "", swatch: Boolean(pic.querySelector(".swatch")),
      canvas: Boolean(canvas) };
    if (!canvas) return row;
    const { data } = canvas.getContext("2d").getImageData(0, 0, canvas.width, canvas.height);
    const ink = [0, 2, 4].map((at) => parseInt(hex.slice(at, at + 2), 16));
    const inkSq = ink.reduce((a, c) => a + c * c, 0) || 1;
    let covered = 0;
    let near = 0;
    const shades = new Set();
    for (let i = 0; i < data.length; i += 4) {
      if (data[i + 3] < 200) continue;
      covered += 1;
      const px = [data[i], data[i + 1], data[i + 2]];
      shades.add(Math.round((0.2126 * px[0] + 0.7152 * px[1] + 0.0722 * px[2]) / 12));
      // The colour lit or shaded: the nearest of it, a half to eight fifths as bright. A dark colour's face
      // towards the key is lit 1.56x (web/part-pictures.js FRAGMENT: 1.043 + 0.704 x 0.669 + 0.19 x 0.242),
      // so six fifths left a dark grey tile's top out: 3069b 24% its colour, drawn right (stale3; sitebugs
      // looked, bench/results/sitebugs-2026-12-21/lots: k50 1.48, k90 1.57).
      const k = Math.min(Math.max(px.reduce((a, c, n) => a + c * ink[n], 0) / inkSq, 0.5), 1.6);
      if (Math.hypot(...px.map((c, n) => c - k * ink[n])) < 48) near += 1;
    }
    return { ...row, covered: covered / (canvas.width * canvas.height), shades: shades.size, near: covered ? near / covered : 0 };
  }));
  const good = (lot) => lot.state === "drawn" && lot.canvas && !lot.swatch && lot.covered > 0.05 && lot.covered < 0.95
    && lot.shades >= 3 && lot.near >= 0.33;
  const drawn = lots.filter((lot) => lot.state === "drawn");
  const said = lots.map((lot) => `${lot.part} #${lot.hex} ${lot.state}${lot.canvas ? ` ${Math.round(lot.covered * 100)}% covered, `
    + `${lot.shades} shades, ${Math.round(lot.near * 100)}% its colour` : ""}`).join("; ");
  check(`${label}: each lot on screen its part ${how}, in its colour (${said || "none"})`,
    settled && lots.length > 0 && drawn.length > 0 && drawn.every(good)
      && (remote ? lots.every((lot) => lot.state === "drawn" || (lot.state === "none" && lot.swatch)) : drawn.length === lots.length));
}

/// 16. The Parts panel, the shops' lists and the file, on [page].
async function partsChecks(page, label, seen, one) {
  const before = await page.evaluate(() => {
    const section = document.getElementById("parts");
    if (!section) return null;
    const list = section.querySelector(".lot-list");
    return { busy: list.getAttribute("aria-busy"), hidden: section.hidden,
      drawn: document.documentElement.dataset.parts || "", note: section.querySelector(".note").textContent,
      at: section.dataset.parts,
      // Shown beside its icon on a tablet or a laptop; on a phone the
      // row has room for icons and counts alone.
      words: [...document.querySelectorAll("#marks .icon-btn.labelled .word")]
        .filter((w) => innerWidth <= 600 || w.getClientRects().length).map((w) => w.textContent),
      // Download, More's first (pagekit).
      download: document.querySelector("#more .menu-list a[download]")?.getAttribute("href") || "",
      // Whether the list was asked for yet, against the page's load: never
      // with the page itself, nor while its panel is hidden.
      asked: performance.getEntriesByType("resource").find((r) => r.name.includes("/parts.json"))?.startTime ?? null,
      loaded: performance.getEntriesByType("navigation")[0]?.loadEventStart ?? null,
      painted: performance.getEntriesByName("first-contentful-paint")[0]?.startTime ?? null };
  });
  check(`${label}: a Parts panel (${before ? before.note : "none"})`, Boolean(before));
  if (!before) return;
  const total = Number((/^([\d,]+) parts?/.exec(before.note) || [])[1]?.replace(/,/g, ""));
  const tab = seen.tabs.find((t) => t.startsWith("Parts")) || "";
  check(`${label}: its tab (${tab}) and its panel say one count, ${total}`, tab === `Parts ${total.toLocaleString("en-US")}`);
  check(`${label}: Like says its name beside its icon on a tablet or a laptop (${before.words.join(", ")})`,
    JSON.stringify(before.words) === JSON.stringify(["Like"]));
  // With its words the row is wider: on a laptop it may take a second row
  // for More where the counts are long, never more, and never past the column.
  const bar = await page.evaluate(() => {
    const bar = document.getElementById("marks").getBoundingClientRect();
    const all = [...document.querySelectorAll("#marks > button, #marks > details")].map((el) => el.getBoundingClientRect());
    return { rows: new Set(all.map((r) => Math.round(r.top))).size, inside: all.every((r) => r.right <= bar.right + 0.5) };
  });
  check(`${label}: the action bar in ${bar.rows} row${bar.rows === 1 ? "" : "s"}, inside its column`,
    bar.rows <= 2 && bar.inside && (seen.viewport.width > 600 || bar.rows === 1));
  check(`${label}: the list not asked for while its panel is hidden (${before.asked === null ? "not asked"
    : `asked at ${Math.round(before.asked)} ms`}, loaded at ${Math.round(before.loaded)} ms, first paint at ${Math.round(before.painted)} ms)`,
  before.loaded !== null && before.hidden && before.asked === null && before.busy === "true");
  // Its tab pressed in the page, so the panel's space is read in the same
  // turn, before the list can come.
  const kept = await page.evaluate(() => {
    const at = performance.now();
    document.querySelector('#page-tabs [data-tab="parts"]').click();
    const section = document.getElementById("parts");
    return { at, shown: !section.hidden, height: section.getBoundingClientRect().height, drawn: document.documentElement.dataset.parts || "" };
  });
  await page.evaluate(() => document.getElementById("parts").scrollIntoView({ block: "start", behavior: "instant" }));
  const drawn = await until(page, () => document.documentElement.dataset.parts === "drawn", null, 20000);
  const asked = await page.evaluate(() => performance.getEntriesByType("resource").find((r) => r.name.includes("/parts.json"))?.startTime ?? null);
  check(`${label}: the list its own request, asked once its tab is chosen (chosen at ${Math.round(kept.at)} ms, asked at ${asked === null
    ? "none" : Math.round(asked)} ms) and drawn`, kept.shown && !kept.drawn && drawn && asked !== null && asked >= kept.at - 1);
  if (!drawn) return;
  const after = await page.evaluate(() => {
    const section = document.getElementById("parts");
    const rows = [...section.querySelectorAll(".lot-list li")];
    return { height: section.getBoundingClientRect().height, shown: rows.filter((li) => !li.hidden).length,
      groups: rows.filter((li) => li.classList.contains("group")).length,
      firstGroup: rows[0]?.classList.contains("group"), pictures: section.querySelectorAll(".lot-list img").length,
      all: Boolean(section.querySelector("[data-all]:not([hidden])")) };
  });
  check(`${label}: drawn into the space kept for it in its panel (${Math.round(kept.height)} px before, ${Math.round(after.height)} after)`,
    kept.height > 0 && Math.abs(after.height - kept.height) < 0.5);
  check(`${label}: ${after.shown} rows shown, a colour's row first, no picture loaded from anywhere (${after.pictures})`,
    after.shown > 0 && after.shown <= 12 && after.firstGroup && after.pictures === 0);
  // Each lot's picture, drawn on the page (site304): only images from the
  // site itself and what the page made (blob:, a kit's pictures, postkit),
  // and a fetch only to it, its own Supabase project and what the page made
  // itself (blob:, the GLB In your room writes, arview).
  const sources = (name) => (new RegExp(`(?:^|;)\\s*${name}\\s+([^;]*)`).exec(seen.policy || "") || [])[1]?.trim().split(/\s+/) || [];
  const project = remote ? remoteDb : stand.DB;
  check(`${label}: its policy lets in pictures from itself and what it made alone (img-src ${sources("img-src").join(" ")}) and talks to itself, its project and what it made (connect-src ${sources("connect-src").join(" ")})`,
    JSON.stringify(sources("img-src")) === JSON.stringify(["'self'", "blob:"])
      && sources("connect-src").every((one) => one === "'self'" || one === project || one === "blob:") && sources("connect-src").includes("'self'"));
  await lotPictures(page, label, "drawn from its geometry");
  if (after.all) await page.click("#parts [data-all]");
  const counted = await page.evaluate(() => {
    const qty = [...document.querySelectorAll("#parts .lot-list .lot .qty")].map((q) => Number(q.textContent.replace(/[^\d]/g, "")));
    return { lots: qty.length, sum: qty.reduce((a, b) => a + b, 0), hidden: document.querySelectorAll("#parts .lot-list li[hidden]").length };
  });
  check(`${label}: Show all shows every lot, and their counts add up to ${total} (${counted.sum} in ${counted.lots} lots)`,
    counted.sum === total && counted.hidden === 0);
  await page.click('#parts [data-group="kind"]');
  const kind = await page.evaluate(() => ({ pressed: document.querySelector('#parts [data-group="kind"]').getAttribute("aria-pressed"),
    first: document.querySelector("#parts .lot-list li.group span")?.textContent || "" }));
  check(`${label}: Kind groups them by kind (first: ${kind.first})`, kind.pressed === "true" && Boolean(kind.first));
  await page.click('#parts [data-group="colour"]');
  await page.evaluate(() => document.getElementById("parts").scrollIntoView({ block: "start", behavior: "instant" }));
  await lotPictures(page, label, "again by Colour, from what was drawn");
  // The shops' lists and the file, as a visitor's browser fetches them.
  const got = await page.evaluate(async ({ at, download }) => {
    const ask = async (href) => {
      const answer = await fetch(href);
      return { status: answer.status, type: answer.headers.get("content-type") || "", named: answer.headers.get("content-disposition") || "",
        text: await answer.text() };
    };
    const xml = await ask(at.replace(/json$/, "xml"));
    const csv = await ask(at.replace(/json$/, "csv"));
    const json = await (await fetch(at)).json();
    const file = await ask(download);
    // LEGO's Pick a Brick list: each file its link offers, and what the
    // page says it leaves off.
    const links = [...document.querySelectorAll('#parts .parts-bar a[href*="/parts-pab"]')]
      .map((a) => ({ href: a.getAttribute("href"), text: a.textContent, title: a.title, download: a.hasAttribute("download") }));
    const pab = [];
    for (const link of links) pab.push(await ask(link.href));
    const pabNote = document.querySelector("#parts .pab-note")?.textContent ?? null;
    const doc = new DOMParser().parseFromString(xml.text, "application/xml");
    const items = [...doc.querySelectorAll("INVENTORY > ITEM")].map((item) => ({
      type: item.querySelector("ITEMTYPE")?.textContent, id: item.querySelector("ITEMID")?.textContent,
      colour: item.querySelector("COLOR")?.textContent, qty: item.querySelector("MINQTY")?.textContent,
      fields: [...item.children].map((c) => c.tagName).join(",") }));
    return { xml: { ...xml, text: xml.text.slice(0, 300), wellFormed: !doc.querySelector("parsererror"),
      root: doc.documentElement.tagName, items }, csv: { ...csv, lines: csv.text.trim().split("\n") },
      left: json.left_out, file, links, pab, pabNote, json: { lots: json.lots, pickabrick: json.pickabrick, stand_ins: json.stand_ins } };
  }, { at: before.at, download: before.download });
  // The file as it is stored: the viewer's own answer on a deployment
  // (api/share.js gives the model's text as stored), the stand-in's bucket
  // here.
  let stored = stand.BRICKS;
  if (remote) {
    const id = one.path.split("/")[2];
    const v = /\/v\/(\d+)\.mpd$/.exec(before.download)?.[1];
    stored = (await (await fetch(`${remote}/api/share?id=${id}${v ? `&v=${v}` : ""}`, { headers })).json()).model || "";
  }
  got.file.same = Buffer.from(got.file.text).equals(Buffer.from(stored));
  got.file.length = Buffer.byteLength(got.file.text);
  const listed = got.xml.items.reduce((a, item) => a + Number(item.qty), 0);
  check(`${label}: the BrickLink wanted list is well-formed XML in INVENTORY, each ITEM ITEMTYPE P, ITEMID, a numbered COLOR and MINQTY (${got.xml.items.length} items, ${got.xml.named})`,
    got.xml.status === 200 && got.xml.wellFormed && got.xml.root === "INVENTORY" && /xml/.test(got.xml.type)
      && got.xml.items.length > 0 && got.xml.items.every((i) => i.type === "P" && i.id && /^\d+$/.test(i.colour) && /^[1-9]\d*$/.test(i.qty)
        && i.fields === "ITEMTYPE,ITEMID,COLOR,MINQTY") && /attachment; filename="[a-z0-9-]+-bricklink\.xml"/.test(got.xml.named));
  check(`${label}: its items, ${got.xml.items.length}, are the lots less the ${got.left.bricklink} it left off`,
    got.xml.items.length === counted.lots - got.left.bricklink && listed <= total);
  const rows = got.csv.lines.slice(1);
  check(`${label}: the Rebrickable CSV is Part,Color,Quantity, a lot a row (${rows.length}, ${got.left.rebrickable} left off, ${got.csv.named})`,
    got.csv.status === 200 && got.csv.lines[0] === "Part,Color,Quantity" && rows.every((r) => /^[^,]+,\d+,[1-9]\d*$/.test(r))
      && rows.length === counted.lots - got.left.rebrickable && /attachment; filename="[a-z0-9-]+-rebrickable\.csv"/.test(got.csv.named));
  pickABrickChecks(label, got, total, before.at);
  // The way to buy them, in words a visitor knows. The studio puts a model's
  // parts on a BrickLink wanted list in one press (buyparts, rel-m432); this
  // page offered only "BrickLink XML" and "Rebrickable CSV", files to download
  // and then know what to do with (uxaudit8 #4).
  const buy = await page.evaluate(() => [...document.querySelectorAll("#parts a, #parts button")]
    .map((a) => (a.textContent || "").trim()).filter((t) => /wanted list|buy/i.test(t)));
  check(`${label}: its parts are offered to buy in a visitor's words (${buy.join(" | ") || "only the files"})`, buy.length > 0);
  // And one press does it (web/buy-parts.js): the wanted list copied,
  // BrickLink's upload page opened in a tab (answered here: nothing goes to
  // BrickLink), and the line under the bar says how many lots it copied.
  if (buy.length) {
    const context = page.context();
    const bricklink = /^https:\/\/www\.bricklink\.com\//;
    await context.route(bricklink, (route) => route.fulfill({ status: 200, contentType: "text/html", body: "bricklink" }));
    const [tab] = await Promise.all([context.waitForEvent("page", { timeout: 15000 }).catch(() => null),
      page.click('#parts [data-buy="bricklink"]')]);
    await until(page, () => Boolean(document.documentElement.dataset.bought), null, 15000);
    const said = await page.evaluate(() => ({ how: document.documentElement.dataset.bought || "",
      line: document.querySelector("#parts .buy-said")?.textContent || "" }));
    const lots = got.xml.items.length.toLocaleString("en-US");
    check(`${label}: Add to a BrickLink wanted list opens BrickLink's upload page and says what it copied (${tab ? tab.url() : "no tab"}; ${said.how}: "${said.line}")`,
      Boolean(tab) && /bricklink\.com\/v2\/wanted\/upload\.page$/.test(tab.url()) && said.how === "opened"
        && new RegExp(`Copied ${lots} lots? for BrickLink, and its upload page opened`).test(said.line));
    if (tab) await tab.close();
    await context.unroute(bricklink);
    await page.bringToFront();
  }
  check(`${label}: Download is the stored file byte for byte, signed out (${got.file.length} bytes, ${got.file.named})`,
    got.file.status === 200 && got.file.same && got.file.length > 0 && /attachment; filename="[a-z0-9-]+(-v\d+)?\.mpd"/.test(got.file.named));
  await page.evaluate(() => window.scrollTo({ top: 0, behavior: "instant" }));
}

/// 16's LEGO® Pick a Brick list (sitepickabrick), from what [got] fetched as
/// the page offers it: a link a file, /m/X/parts-pab.csv then -2, -3 (the
/// version's own under /m/X/v/N, [at] its parts.json); each file LEGO's
/// template, elementId,quantity with \r\n line ends, at most 400 lines and
/// 999 of an element; byte for byte the list the checkout's pickABrick makes
/// of the same version's lots as the same deployment's parts.json gives
/// them (their element numbers, kinds and counts: the parts page probe holds
/// that port to the app's word for word), where no direct colour stands in
/// as another (parts.json has not their stand-in's element); its pieces and
/// the ones it leaves off adding up to the [total]; and those left off said
/// under the buttons as lots and parts, counted, where there are any.
function pickABrickChecks(label, got, total, at) {
  const summary = got.json.pickabrick || {};
  const base = at.replace(/\/parts\.json$/, "");
  const files = got.pab.map((one) => one.text);
  const hrefs = got.links.map((link) => link.href);
  const wantHrefs = files.map((_, n) => `${base}/parts-pab${n ? `-${n + 1}` : ""}.csv`);
  check(`${label}: the LEGO® Pick a Brick CSV is offered beside the other two, a link a file to download (${got.links.map((l) => `${l.text} ${l.href}`).join("; ") || "none"})`,
    got.links.length === summary.files && got.links.length >= 1 && got.links.every((l) => l.download && /^LEGO® Pick a Brick CSV/.test(l.text) && l.title)
      && JSON.stringify(hrefs) === JSON.stringify(wantHrefs));
  const named = got.pab.map((one) => one.named);
  const rows = files.flatMap((text) => text.split("\r\n").slice(1));
  const well = got.pab.every((one, n) => one.status === 200 && /text\/csv/.test(one.type)
    && new RegExp(`attachment; filename="[a-z0-9-]+-pickabrick${got.pab.length > 1 ? `-${n + 1}` : ""}\\.csv"`).test(one.named)
    && one.text.startsWith("elementId,quantity\r\n") && !/\n(?!$)/.test(one.text.replace(/\r\n/g, "")) && !one.text.endsWith("\n")
    && one.text.split("\r\n").length - 1 <= PICK_A_BRICK_LINES);
  check(`${label}: each Pick a Brick file is LEGO's template, elementId,quantity with its \\r\\n line ends, ${PICK_A_BRICK_LINES} lines at most (${named.join(", ")})`,
    well && rows.length === summary.lines && rows.every((row) => /^\d+,[1-9]\d*$/.test(row) && Number(row.split(",")[1]) <= PICK_A_BRICK_MOST));
  const asked = rows.reduce((n, row) => n + Number(row.split(",")[1]), 0);
  const over = Object.values(summary.over || {}).reduce((a, b) => a + b, 0);
  check(`${label}: its ${asked} pieces asked for, ${over} more by hand past ${PICK_A_BRICK_MOST} and the ${summary.left_out_pieces} it leaves off add up to the total, ${total}`,
    asked + over === summary.pieces && summary.pieces + summary.left_out_pieces === total);
  if (got.json.stand_ins.length) {
    console.log(`  (${label}: ${got.json.stand_ins.join(", ")}: its file is held to the app by the parts page probe, not here)`);
  } else {
    const made = pickABrick({ lots: got.json.lots.map((lot) => ({ ...lot, stand_in: null, element: lot.element || "" })) });
    check(`${label}: the Pick a Brick files are byte for byte the list of the version's own lots (${made.files.length} file${made.files.length === 1 ? "" : "s"}, ${made.lines} lines, ${made.missing.length} lots left off)`,
      JSON.stringify(made.files) === JSON.stringify(files) && made.missing.length === got.left.pickabrick);
  }
  const leftLots = got.left.pickabrick;
  const note = got.pabNote;
  check(`${label}: what it leaves off is said under the buttons, counted (${note ?? "nothing left off, no note"})`,
    leftLots === 0 ? note === null || !/element number/.test(note)
      : note !== null && note.includes(`${leftLots.toLocaleString("en-US")} lot${leftLots === 1 ? "" : "s"}`)
        && note.includes(`${summary.left_out_pieces.toLocaleString("en-US")} part${summary.left_out_pieces === 1 ? "" : "s"}`));
}

/// 17. The model in 3D, here, on [page] (the picture on screen).
async function threeD(page, label, stem, phone) {
  const frameOf = () => {
    const box = (el) => {
      if (!el || el.hidden) return null;
      const r = el.getBoundingClientRect();
      return [r.left, r.top, r.width, r.height].map((n) => Math.round(n));
    };
    const b = window.brickworks3d;
    return { picture: box(document.querySelector(".model-page .picture")), shell: box(document.querySelector(".model-page .view3d")),
      height: document.documentElement.scrollHeight, y: scrollY, state: b?.state || "", full: Boolean(b?.full),
      engaged: b?.engaged ? b.engaged() : null, touch: b?.touchAction ? b.touchAction() : "", angle: b?.angle ? b.angle() : null,
      viewport: [innerWidth, innerHeight] };
  };
  const before = await page.evaluate(() => {
    const frame = document.querySelector(".model-page .picture");
    return { asked: performance.getEntriesByType("resource").map((r) => r.name).filter((n) => /viewer3d|three/.test(n)),
      loaded: Boolean(window.brickworks3d), scene: frame?.dataset.scene || "", control: frame?.querySelector(".go")?.textContent || "",
      role: frame?.getAttribute("role") || "", name: frame?.getAttribute("aria-label") || "" };
  });
  check(`${label}: none of the 3D view's code asked for before View in 3D is used (${before.asked.join(", ") || "none"})`,
    before.asked.length === 0 && !before.loaded);
  check(`${label}: the picture says View in 3D (${before.control}), a button named "${before.name}", its scene ${before.scene}`,
    before.control === "View in 3D" && before.role === "button" && /^View .+ in 3D, here$/.test(before.name)
      && /^\/(m\/[A-Za-z0-9]{10}(\/v\/\d+)?|library\/[^/]+)\/scene\.json$/.test(before.scene));
  if (!before.scene) return;
  const was = await page.evaluate(frameOf);
  if (phone) await page.tap(".model-page .picture .go");
  else await page.click(".model-page .picture .go");
  const drawn = () => until(page, () => {
    const b = window.brickworks3d;
    return b && (b.timings.complete3d || b.state === "failed" || b.state === "big");
  }, null, 180000);
  let came = await drawn();
  // Past what this device turns smoothly: it asks first, and is told to.
  const asked = await page.evaluate(() => (window.brickworks3d.state === "big"
    ? document.querySelector(".view3d-said")?.textContent || "" : ""));
  if (asked) {
    check(`${label}: a model this big asks first ("${asked}")`, /Turn it anyway/.test(asked) && /Open in the studio/.test(asked));
    await page.click(".view3d-said button");
    came = await drawn();
  }
  const got = await page.evaluate(() => {
    const b = window.brickworks3d;
    const code = performance.getEntriesByType("resource").find((r) => /\/viewer3d\.js/.test(r.name));
    return { state: b.state, timings: b.timings, parts: b.parts, shapes: b.shapes, triangles: b.triangles, scene: b.sceneBytes,
      geometry: b.geometryBytes, errors: b.errors, sample: b.sample ? b.sample() : null, shown: b.shown ? b.shown() : 0,
      code: code ? { sent: code.transferSize, body: code.encodedBodySize, size: code.decodedBodySize } : null,
      tools: [...document.querySelectorAll(".view3d-tools [data-act]")].map((t) => t.getAttribute("aria-label")),
      app: (() => { const a = document.querySelector(".view3d-app"); return a && !a.hidden ? `${a.textContent} ${a.getAttribute("href")}` : ""; })(),
      // Where the picture's link goes: in data-app until a person points at it (crawlcut, web/theme.js).
      href: (() => { const a = document.querySelector(".model-page .picture"); return a.dataset.app || a.getAttribute("href"); })(),
      // A remix whose changes are counted has What changed on the bar too (remixdiff).
      changes: Boolean(document.querySelector(".model-page .picture").dataset.changes),
      said: document.querySelector(".view3d-said")?.textContent || "" };
  });
  const after = await page.evaluate(frameOf);
  const t = got.timings || {};
  const from = (k) => (t[k] && t.asked ? `${((t[k] - t.asked) / 1000).toFixed(2)} s` : "-");
  const kb = (n) => `${Math.round((n || 0) / 1024)} KB`;
  check(`${label}: View in 3D draws the model here (${got.state}${got.said ? `, "${got.said}"` : ""}): ${got.parts} parts, ${got.shapes} shapes, `
    + `${((got.triangles || 0) / 1e6).toFixed(2)}M triangles; code ${got.code ? `${kb(got.code.sent)} sent, ${kb(got.code.size)}` : "?"} `
    + `in ${from("code")}, scene ${kb(got.scene)}, geometry ${kb(got.geometry)}; first frame ${from("first3d")}, all drawn ${from("complete3d")}`,
  came && got.state === "ready" && got.code && got.code.size > 100000 && got.parts > 0 && got.shown === got.parts && !got.errors.length);
  check(`${label}: a frame with the model in it, whole (${got.sample ? `${(got.sample.drawn * 100).toFixed(1)}% of it, ${got.sample.colours} colours${got.sample.cut ? ", cut off at an edge" : ""}` : "none"})`,
    Boolean(got.sample && got.sample.drawn > 0.01 && !got.sample.cut));
  check(`${label}: in the picture's frame (${after.shell} over ${was.picture}), nothing on the page moved (${was.height} px tall, then ${after.height})`,
    JSON.stringify(after.shell) === JSON.stringify(was.picture) && JSON.stringify(after.picture) === JSON.stringify(was.picture)
      && after.height === was.height && after.y === was.y);
  check(`${label}: its tools named: ${got.tools.join(", ")}; and ${got.app || "no way into the app"}`,
    JSON.stringify(got.tools) === JSON.stringify(["Zoom out", "Zoom in", "Reset the view", ...(got.changes ? ["What changed"] : []),
      "Full screen", "Back to the picture"])
      && got.app === `Open in the studio ${got.href}`);
  if (out) await page.screenshot({ path: path.join(out, `${stem}_3d.png`) });
  if (got.state !== "ready") return;
  const near = (a, b) => a && b && Math.abs(a.round - b.round) < 1e-3 && Math.abs(a.up - b.up) < 1e-3
    && Math.abs(a.distance - b.distance) < b.distance * 1e-3;
  const home = after.angle;
  if (phone) {
    // Before taking hold: a swipe up it scrolls the page, the model as it
    // was. A finger's own touches (as phone_flow.mjs drags), not a scroll
    // gesture: headless Chromium scrolls nothing with one of those.
    const cdp = await page.context().newCDPSession(page);
    const touch = (type, points) => cdp.send("Input.dispatchTouchEvent", { type,
      touchPoints: points.map(([x, y], i) => ({ x, y, id: i + 1, radiusX: 4, radiusY: 4, force: 1 })) });
    const drag = async (a, b, steps = 12) => {
      await touch("touchStart", [a]);
      for (let n = 1; n <= steps; n++) {
        await touch("touchMove", [[a[0] + ((b[0] - a[0]) * n) / steps, a[1] + ((b[1] - a[1]) * n) / steps]]);
        await page.waitForTimeout(30);
      }
      await touch("touchEnd", []);
    };
    const middle = [after.shell[0] + after.shell[2] / 2, after.shell[1] + after.shell[3] / 2];
    await drag(middle, [middle[0], middle[1] - 260]);
    await page.waitForTimeout(300);
    const swiped = await page.evaluate(frameOf);
    check(`${label}: before it is taken hold of (touch-action ${after.touch}), a swipe up it scrolls the page (${swiped.y} px) and leaves the model as it was`,
      after.touch === "pan-y" && after.engaged === false && swiped.y > 100 && near(swiped.angle, home));
    await page.evaluate(() => window.scrollTo({ top: 0, behavior: "instant" }));
    await page.waitForTimeout(200);
    await drag([middle[0] + 80, middle[1]], [middle[0] - 80, middle[1]]);
    await page.waitForTimeout(300);
    const turned = await page.evaluate(frameOf);
    check(`${label}: a swipe across turns it (${home.round.toFixed(2)} to ${turned.angle?.round.toFixed(2)}), and it is the person's now (touch-action ${turned.touch}), the page where it was (${turned.y} px)`,
      turned.angle && Math.abs(turned.angle.round - home.round) > 0.05 && turned.engaged === true && turned.touch === "none" && turned.y === 0);
    await cdp.detach();
    await page.tap('.view3d-tools [data-act="reset"]');
    await page.waitForTimeout(150);
    const reset = await page.evaluate(frameOf);
    check(`${label}: Reset the view goes back to where it started`, near(reset.angle, home));
  } else {
    await page.focus(".model-page .view3d .stage");
    await page.keyboard.press("ArrowRight");
    const turned = await page.evaluate(frameOf);
    await page.keyboard.press("+");
    const nearer = await page.evaluate(frameOf);
    await page.keyboard.press("0");
    const back = await page.evaluate(frameOf);
    check(`${label}: the keys: an arrow turns it (${home.round.toFixed(2)} to ${turned.angle.round.toFixed(2)}), + brings it nearer (${Math.round(turned.angle.distance)} to ${Math.round(nearer.angle.distance)}), 0 goes back to the start`,
      Math.abs(turned.angle.round - home.round) > 0.2 && nearer.angle.distance < turned.angle.distance * 0.9 && near(back.angle, home));
    await page.keyboard.press("ArrowUp");
    await page.mouse.move(after.shell[0] + after.shell[2] * 0.4, after.shell[1] + after.shell[3] * 0.5);
    await page.mouse.down();
    await page.mouse.move(after.shell[0] + after.shell[2] * 0.6, after.shell[1] + after.shell[3] * 0.45, { steps: 6 });
    await page.mouse.up();
    const dragged = await page.evaluate(frameOf);
    await page.click('.view3d-tools [data-act="reset"]');
    await page.waitForTimeout(150);
    const reset = await page.evaluate(frameOf);
    check(`${label}: a drag turns it (${home.round.toFixed(2)} to ${dragged.angle.round.toFixed(2)}), Reset the view goes back to the start`,
      Math.abs(dragged.angle.round - home.round) > 0.05 && near(reset.angle, home));
  }
  // Full screen, and back into the frame.
  await page.click('.view3d-tools [data-act="full"]');
  await until(page, () => window.brickworks3d.full && window.brickworks3d.fullscreen !== "window", null, 8000);
  await page.waitForTimeout(300);
  const full = await page.evaluate(() => {
    const r = document.querySelector(".model-page .view3d").getBoundingClientRect();
    const b = document.querySelector('.view3d-tools [data-act="full"]');
    return { box: [r.left, r.top, r.width, r.height].map(Math.round), viewport: [innerWidth, innerHeight], full: window.brickworks3d.full,
      how: window.brickworks3d.fullscreen, pressed: b.getAttribute("aria-pressed"), name: b.getAttribute("aria-label"),
      sample: window.brickworks3d.sample(), angle: window.brickworks3d.angle() };
  });
  if (out) await page.screenshot({ path: path.join(out, `${stem}_3d_full.png`) });
  check(`${label}: Full screen fills the screen (${full.box} in ${full.viewport}, the ${full.how}'s), pressed, "${full.name}", the model drawn whole, fitted to it (${full.sample ? (full.sample.drawn * 100).toFixed(1) : 0}%${full.sample?.cut ? ", cut off at an edge" : ""}, ${Math.round(home.distance)} to ${Math.round(full.angle?.distance)} away)`,
    full.full && full.box[0] === 0 && full.box[1] === 0 && full.box[2] >= full.viewport[0] - 1 && full.box[3] >= full.viewport[1] - 1
      && full.pressed === "true" && full.name === "Leave full screen" && full.sample && full.sample.drawn > 0.01 && !full.sample.cut);
  await page.click('.view3d-tools [data-act="full"]');
  await until(page, () => !window.brickworks3d.full && !document.fullscreenElement, null, 8000);
  await page.waitForTimeout(300);
  const left = await page.evaluate(frameOf);
  check(`${label}: and leaving it puts it back in the frame (${left.shell}), as it started`, !left.full && JSON.stringify(left.shell) === JSON.stringify(was.picture)
    && near(left.angle, home));
  await page.click('.view3d-tools [data-act="close"]');
  await page.waitForTimeout(200);
  const closed = await page.evaluate(frameOf);
  check(`${label}: Back to the picture puts the picture back (${closed.state})`, closed.state === "closed" && closed.shell === null
    && JSON.stringify(closed.picture) === JSON.stringify(was.picture));
}

/// 19. Change it with your Claude (claudelink), in More, and only with the
/// assistant on (the owner's rule, 12-06; uxfixF): off, no Claude anywhere
/// on the page and Make your own version (Open in the studio before loop2) a
/// whole button across the column; on
/// (localStorage brickworks.assistant), the item in More, the keyboard's
/// way to it, the message copied, the refusal of an ask too long, the
/// message kept for the connect page, and on a phone the share sheet. The
/// page's clipboard is this flow's (window.__copied). The assistant is off
/// again after.
async function withYourClaude(page, context, { label, stem, phone, width }) {
  const drawn = () => page.evaluate(() => {
    const item = document.querySelector("[data-open-claude]");
    const open = document.querySelector(".model-page .actions > a[data-open-copy]");
    const column = document.querySelector(".model-page .actions")?.getBoundingClientRect();
    const o = open?.getBoundingClientRect();
    const claudeWords = [...document.querySelectorAll(".model-page .side *")].filter((el) => el.offsetParent && !el.closest("#claude-panel")
      && [...el.childNodes].some((node) => node.nodeType === 3 && /Claude/.test(node.textContent))).length;
    return { shown: Boolean(item && !item.hidden), inMore: Boolean(item?.closest("details#more .menu-list")),
      words: (item?.textContent || "").trim(), expanded: item?.getAttribute("aria-expanded"),
      // Its address is in data-app until a person points at it (crawlcut, web/theme.js).
      open: open?.textContent.trim() || "", href: open?.dataset.app || open?.getAttribute("href") || "",
      whole: Boolean(o && column && Math.abs(o.width - column.width) < 2), claudeWords,
      sideways: document.scrollingElement.scrollWidth > innerWidth + 1 };
  });
  await page.evaluate(() => { localStorage.removeItem("brickworks.assistant"); });
  await page.reload({ waitUntil: "load" });
  await page.waitForTimeout(300);
  const off = await drawn();
  check(`${label}: the assistant off (as it starts), no Claude on the page (${off.claudeWords} shown), ${off.open} across the column`,
    !off.shown && off.claudeWords === 0 && off.open === "Make your own version" && /^\/app\?copy=/.test(off.href) && off.whole && !off.sideways);
  await page.evaluate(() => { localStorage.setItem("brickworks.assistant", "on"); });
  await page.reload({ waitUntil: "load" });
  await until(page, () => !document.querySelector("[data-open-claude]")?.hidden, null, 8000);
  await page.evaluate(() => { window.scrollTo({ top: 0, behavior: "instant" }); window.__copied = []; });
  const on = await drawn();
  check(`${label}: the assistant on, "${on.words}" is in More, ${on.open} still across the column`,
    on.shown && on.inMore && on.words === "Change it with your Claude" && on.expanded === "false" && on.whole && !on.sideways);
  // The keyboard: More, Enter opens it, Tab to the item, Enter opens the
  // panel with the keyboard in its box, More closed.
  await page.focus("#more > summary");
  await page.keyboard.press("Enter");
  await until(page, () => document.getElementById("more")?.open, null, 2000);
  await page.focus("[data-open-claude]");
  const reached = await page.evaluate(() => document.activeElement?.matches("[data-open-claude]"));
  await page.keyboard.press("Enter");
  const opened = await until(page, () => !document.getElementById("claude-panel")?.hidden
    && document.activeElement?.id === "claude-ask" && !document.getElementById("more").open, null, 4000);
  check(`${label}: More holds it, Enter opens it with the keyboard in What should it change?, More closed`, reached && opened);
  const id = await page.evaluate(() => document.getElementById("claude-panel").dataset.id);
  const url = await page.evaluate(() => document.getElementById("claude-panel").dataset.url);
  // Typed with a no-break space and a zero-width one in it, as a paste brings them.
  await page.fill("#claude-ask", "Make the roof\u00a0dark\u200b blue");
  await page.press("#claude-ask", "Enter");
  await until(page, () => window.__copied.length > 0, null, 4000);
  const copied = await page.evaluate(() => ({ text: window.__copied.at(-1) || "", said: document.querySelector(".claude-said").textContent,
    claude: document.documentElement.dataset.claude, sideways: document.scrollingElement.scrollWidth > innerWidth + 1 }));
  if (out) {
    await page.locator("#claude-panel").scrollIntoViewIfNeeded();
    await page.screenshot({ path: path.join(out, `${stem}_claude.png`) });
  }
  check(`${label}: Copy for Claude copies the message with its link, open_model link=${id} and the ask as one line, and says so ("${copied.said}")`,
    copied.text.includes(url) && copied.text.includes(`call open_model with link=${id}:`) && copied.text.includes("Then change the copy: Make the roof dark blue")
      && copied.text.includes("its page will credit the original") && /^Copied\./.test(copied.said) && copied.claude === "copied" && !copied.sideways);
  // An ask too long is refused in words, nothing copied.
  await page.fill("#claude-ask", "x".repeat(501));
  await page.evaluate(() => { window.__copied = []; });
  await page.click("#claude-panel .claude-do > .cta:not(.ghost)");
  await page.waitForTimeout(200);
  const refused = await page.evaluate(() => ({ copied: window.__copied.length, said: document.querySelector(".claude-said").textContent,
    claude: document.documentElement.dataset.claude }));
  check(`${label}: an ask of 501 characters is refused in words, nothing copied ("${refused.said.slice(0, 60)}")`,
    refused.copied === 0 && refused.claude === "refused" && /^That is 501 characters/.test(refused.said));
  // Connect Claude keeps the message for the connect page (web/docs.js).
  await page.fill("#claude-ask", "Add a flag on top");
  const kept = await page.evaluate(() => {
    const link = document.querySelector("[data-claude-connect]");
    link.addEventListener("click", (event) => event.preventDefault(), { once: true });
    link.click();
    return { href: link.getAttribute("href"), kept: JSON.parse(localStorage.getItem("brickworks.claude.ask") || "null") };
  });
  check(`${label}: Connect Claude goes to ${kept.href}, the message kept for it`, kept.href === "/docs/connect#with-your-claude"
    && kept.kept?.id === id && kept.kept?.ask === "Add a flag on top" && kept.kept?.text.includes("Then change the copy: Add a flag on top"));
  await page.focus("#claude-ask");
  await page.keyboard.press("Escape");
  const closed = await page.evaluate(() => ({ hidden: document.getElementById("claude-panel").hidden,
    back: document.activeElement?.matches("#more > summary"), expanded: document.querySelector("[data-open-claude]").getAttribute("aria-expanded") }));
  check(`${label}: Escape closes it, back on More`, closed.hidden && closed.back && closed.expanded === "false");
  if (!phone) {
    const share = await page.evaluate(() => document.querySelector("[data-claude-share]").hidden);
    check(`${label}: no Share to Claude on a computer`, share);
    await page.evaluate(() => { localStorage.removeItem("brickworks.assistant"); });
    return;
  }
  // A phone with a share sheet of its own: Share to Claude hands it the message.
  await context.addInitScript(() => {
    navigator.share = async (data) => { window.__sheet = data; };
    navigator.canShare = () => true;
  });
  await page.reload({ waitUntil: "load" });
  await until(page, () => !document.querySelector("[data-open-claude]")?.hidden, null, 8000);
  await page.click("#more > summary");
  await page.click("[data-open-claude]");
  await page.fill("#claude-ask", "Recolour it red");
  const offered = await until(page, () => !document.querySelector("[data-claude-share]")?.hidden, null, 4000);
  if (offered) await page.click("[data-claude-share]");
  await page.waitForTimeout(200);
  const sheet = await page.evaluate(() => ({ text: window.__sheet?.text || "", claude: document.documentElement.dataset.claude }));
  check(`${label}: on a phone with a share sheet, Share to Claude hands it the message`,
    offered && sheet.text.includes("Then change the copy: Recolour it red") && sheet.claude === "shared");
  await page.evaluate(() => { localStorage.removeItem("brickworks.assistant"); });
}

const browser = await launch({ quiet: true, signedOut: true });
// On the stand-in, no service worker: at a secure origin (STAND_IN_ORIGIN=
// https://design.test) the first page registers the site's worker, and from
// then on it answers each page. Its own fetch is the browser's, which this
// context's routes never see, so design.test is unreachable to it and every
// reload or #comments came back as the offline page (reds16: 42 FAIL; "the
// assistant off/on", "visited (page.focus timeout)", "#comments opens on
// comments"). A deployment's worker reaches its own network, and the page is
// what this flow judges; homescreen_flow judges the worker.
if (!remote) {
  const made = browser.newContext.bind(browser);
  browser.newContext = (options = {}) => made({ serviceWorkers: "block", ...options });
}
const errors = [];
try {
  for (const one of PAGES) {
    for (const signedIn of [false, true]) {
      for (const width of widths) {
        for (const theme of themes) {
          const who = signedIn ? "in" : "out";
          const label = `${one.name} ${width} ${theme} ${who}`;
          const stem = `${one.name}_${width}_${theme}_${who}`;
          const phone = width < 600;
          console.log(label);
          const context = await browser.newContext({ viewport: { width, height: phone ? 844 : 900 },
            colorScheme: theme, extraHTTPHeaders: headers,
            ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
          await stand.serveSite(context, { web: path.join(root, "web"), api: path.join(root, "api"), remote, headers, remoteDb });
          // A deployment's own comments, asked as a visitor: the stand-in
          // knows none of its models.
          if (remote) {
            await context.route((url) => url.origin === new URL(remote).origin && url.pathname === "/api/people"
              && url.searchParams.get("op") === "comments", (route) => {
              const { authorization, ...rest } = route.request().headers();
              return route.continue({ headers: { ...rest, ...headers } });
            });
          }
          // What the page copies, and what it gives a share sheet, kept for
          // this flow to read: the clipboard of a page on plain http is not
          // the page's to use, nor to read back here.
          await context.addInitScript(() => {
            window.__copied = [];
            const keep = async (text) => { window.__copied.push(String(text)); };
            try {
              Object.defineProperty(navigator, "clipboard", { configurable: true, value: { writeText: keep } });
              Object.defineProperty(window, "isSecureContext", { configurable: true, value: true });
            } catch { /* kept as it is */ }
          });
          if (signedIn) {
            const kept = JSON.parse(asProject(JSON.stringify(stand.signedInStorage())));
            await context.addInitScript(([session, access]) => {
              try {
                localStorage.setItem("brickworks.session", session);
                sessionStorage.setItem("brickworks.access", access);
              } catch { /* a browser that keeps nothing */ }
            }, [JSON.stringify(kept.session), JSON.stringify(kept.access)]);
          }
          const page = await context.newPage();
          page.on("pageerror", (e) => errors.push(`${label}: ${String(e).slice(0, 200)}`));
          page.on("console", (m) => {
            if (m.type() === "error" && /Content Security Policy|Refused|SyntaxError|TypeError|ReferenceError/.test(m.text())) {
              errors.push(`${label}: ${m.text().slice(0, 200)}`);
            }
          });
          try {
            const visited = await page.goto(base + one.path, { waitUntil: "load", timeout: 60000 });
            // Signed in, the lists asked for; and the comments answered,
            // which say the Comments tab's count: their skeleton goes then,
            // listed or not (the panel itself hidden until its tab is chosen).
            await until(page, () => !document.getElementById("comments-hold"), null, 8000);
            await page.waitForTimeout(400);
            if (out) await page.screenshot({ path: path.join(out, `${stem}-fold.png`) });
            const seen = await page.evaluate(read);
            seen.policy = visited?.headers()["content-security-policy"] || "";
            const vh = seen.viewport.height;

            // 1. Media first.
            const onScreen = (b) => b && b.top >= 0 && b.bottom <= vh + 0.5;
            if (phone) {
              check(`${label}: the picture leads (${Math.round(seen.picture?.top)} px down) and is above the name`,
                seen.picture && seen.picture.top < 200 && seen.picture.bottom <= seen.title.top);
              check(`${label}: the picture, name, designer and action bar on the first screen (bar ends at ${Math.round(seen.bar?.bottom)} of ${vh})`,
                onScreen(seen.picture) && onScreen(seen.title) && (!one.designer || onScreen(seen.designer)) && onScreen(seen.bar));
            } else {
              check(`${label}: the picture and the column beside it on the first screen`,
                onScreen(seen.picture) && seen.side && seen.side.left >= seen.picture.right && onScreen(seen.title) && onScreen(seen.bar));
              await page.evaluate(() => window.scrollTo({ top: 1200, behavior: "instant" }));
              await page.waitForTimeout(200);
              const later = await page.evaluate(() => {
                const r = document.querySelector(".model-page .side").getBoundingClientRect();
                const rest = document.querySelector(".model-page .rest").getBoundingClientRect();
                return { top: r.top, bottom: r.bottom, restBottom: rest.bottom, scrolled: scrollY };
              });
              // Only while there is page beside it: a short page ends first.
              check(`${label}: the column stays on screen as the page scrolls (top at ${Math.round(later.top)} px after ${later.scrolled} px)`,
                later.restBottom <= later.bottom + 1 || (later.top >= 0 && later.top < 120));
              await page.evaluate(() => window.scrollTo({ top: 0, behavior: "instant" }));
            }
            check(`${label}: nothing sideways`, !seen.sideways);

            // The designer.
            if (one.designer) {
              check(`${label}: the designer, ${seen.designerName}, with an avatar and a link to their profile (${seen.designerLink})`,
                seen.designerName === one.designer && seen.avatar && /^\/u\/[a-z0-9-]+$/.test(seen.designerLink));
            }

            // 2. The action bar.
            const labels = seen.named.map((b) => b.label);
            const names = labels.map((l) => l.split(",")[0]);
            check(`${label}: the action bar says ${labels.join(" | ")}, no Comment or I built it (${seen.oldMarks} drawn)`,
              JSON.stringify(names) === JSON.stringify(["Like", "Save", "Share", "More"]) && seen.oldMarks === 0);
            const counted = seen.named.filter((b) => b.label.includes(","));
            check(`${label}: each count beside its icon as its label says it (${counted.map((b) => b.n).join(", ") || "none"})`,
              counted.every((b) => b.label.includes(` ${b.n} `)) && seen.named.every((b) => b.n === "" || b.label.includes(",")));
            check(`${label}: no count of none (${seen.zeros.join(", ") || "none"})`, !seen.zeros.length && seen.named.every((b) => b.n !== "0"));
            if (!remote && one.name === "watchtower") {
              check(`${label}: its counts are the stand-in's (96 likes on Like; on their tabs ${seen.counts.builds || "no"} builds of 37, `
                + `${seen.counts.comments || "no"} comments and replies of 6)`,
              labels.includes("Like, 96 likes") && seen.counts.builds === "37" && seen.counts.comments === "6");
            }
            check(`${label}: the paragraph explaining the buttons is gone`, !seen.paragraph);

            // 6. What comes next.
            if (one.by !== null) {
              check(`${label}: More by ${one.by ? `shows ${one.by}` : "is not shown"} (${seen.rows["more-by"]}), Similar ${one.like ? `shows ${one.like}` : "is not shown"} (${seen.rows.similar})`,
                seen.rows["more-by"] === one.by && seen.rows.similar === one.like);
              check(`${label}: More in the gallery ${one.gallery ? "shows, with neither row" : "is not shown"} (${seen.rows["from-gallery"]})`,
                one.gallery ? seen.rows["from-gallery"] >= 1 && seen.rows["from-gallery"] <= 6 : seen.rows["from-gallery"] === 0);
            } else {
              check(`${label}: More by (${seen.rows["more-by"]}) and Similar (${seen.rows.similar}) each none or three to six`,
                [seen.rows["more-by"], seen.rows.similar].every((n) => n === 0 || (n >= 3 && n <= 6)));
            }
            // 11. Another model to open, at the end.
            check(`${label}: the last screen has another model to open (${seen.lastCards} cards in its last row)`, seen.lastCards >= 1);

            // 8. The tabs.
            const tabNames = seen.tabs.map((t) => t.replace(/ [\d,]+$/, ""));
            // On a deployment its own model's: in this order, each there or
            // not as the model has it (Comments where they are open,
            // Log with two versions or work in progress), and Overview, Parts, Builds and Remixes
            // always; never a count of none. The lists it is in are
            // Overview's now, no tab of their own.
            const ORDER = ["Overview", "Comments", "Parts", "Builds", "Remixes", "Log"];
            const ordered = tabNames.every((n, k) => ORDER.includes(n) && (k === 0 || ORDER.indexOf(tabNames[k - 1]) < ORDER.indexOf(n)));
            check(`${label}: the tabs say ${seen.tabs.join(" | ")}`, (one.tabs ? JSON.stringify(seen.tabs) === JSON.stringify(one.tabs)
              : ordered && ["Overview", "Parts", "Builds", "Remixes"].every((n) => tabNames.includes(n)))
              && seen.tabs.every((t) => !/ 0$/.test(t)));
            const onOpen = await page.evaluate(tabsNow);
            check(`${label}: the row a tablist (${seen.tablist || "none"}), Overview chosen on open (${onOpen.chosen.join(", ") || "none"}), `
              + `its panel alone shown (${onOpen.shown.join(", ") || "none"})`,
            seen.tablist === "tablist" && same(onOpen.chosen, ["overview"]) && same(onOpen.shown, ["overview"]));

            // 16. Its parts, signed out.
            if (!signedIn) await partsChecks(page, label, seen, one);
            // 17. In 3D, here: once a pass, signed out.
            if (!signedIn && (remote || one.name === "watchtower")) await threeD(page, label, stem, phone);

            // 9. The strip of its pictures.
            if (one.thumbs !== undefined && !(signedIn && one.owner)) {
              check(`${label}: the strip has ${seen.strip ? seen.strip.thumbs.length : "no"} pictures (${one.thumbs || "none"} wanted), the published one first and marked`,
                one.thumbs ? seen.strip?.thumbs.length === one.thumbs && seen.strip.thumbs[0].current
                  && !seen.strip.thumbs[0].href.startsWith("#") && seen.strip.thumbs.slice(1).every((t) => t.href.startsWith("#photo-"))
                  && !seen.strip.add : seen.strip === null);
            } else if (seen.strip) {
              check(`${label}: the strip's first picture is the published one, marked`, seen.strip.thumbs[0]?.current === true);
            }
            if (seen.strip && seen.strip.thumbs.length > 1) {
              await page.click("#pictures a.thumb:nth-of-type(2)");
              await page.waitForTimeout(150);
              const big = await page.evaluate(() => ({ src: document.querySelector(".model-page .picture img").getAttribute("src"),
                photo: document.querySelector(".model-page .picture").classList.contains("photo"),
                current: document.querySelector("#pictures a.thumb:nth-of-type(2)").getAttribute("aria-current"),
                first: document.querySelector("#pictures a.thumb").getAttribute("aria-current"), y: scrollY }));
              check(`${label}: choosing a photo in the strip shows it in the picture's place, whole (${big.src})`,
                /op=photo_file&id=[A-Za-z0-9]{10}$/.test(big.src) && big.photo && big.current === "true" && big.first === null && big.y === 0);
              if (out) await page.screenshot({ path: path.join(out, `${stem}_photo.png`) });
              await page.click("#pictures a.thumb:nth-of-type(1)");
            }
            if (signedIn && one.owner) {
              check(`${label}: its owner has Add a picture, in the strip or over the picture while it has no photo (${seen.addPicture || "none"}, ${JSON.stringify(seen.strip?.thumbs.length ?? 0)} pictures)`,
                seen.addPicture === (seen.strip ? "strip" : "picture"));
              await page.click("[data-add-picture]");
              // On the Builds tab, which it chooses (pagekit).
              const formOpen = await until(page, () => !document.querySelector("#builds .build-form").hidden
                && !document.getElementById("builds").hidden, null, 4000);
              const onBuilds = await page.evaluate(tabsNow);
              check(`${label}: Add a picture opens the photo form, on the Builds tab (${onBuilds.chosen.join(", ") || "none"} chosen)`,
                formOpen && same(onBuilds.chosen, ["builds"]));
              await page.click("#builds .build-form [data-cancel]").catch(() => {});
            }

            // 10. Nothing yet, said once, with the way in.
            check(`${label}: no count of none said in words (${seen.noneSaid.join(", ") || "none"})`, !seen.noneSaid.length);
            if (one.empty) {
              // Each tab chosen first: a panel not chosen is hidden.
              const said = {};
              for (const key of ["comments", "builds", "remixes"]) {
                said[key] = (await choose(page, key)) ? await page.evaluate(emptyOf, key) : { words: "", noneSaid: [] };
              }
              const { comments: c, builds: b, remixes: r } = said;
              check(`${label}: Comments chosen, no comments is one line, "${c.words}", and the way in`,
                c.panel && c.shown && c.words === "Nobody has commented yet." && c.lines === 1 && c.wayIn);
              check(`${label}: Builds chosen, no builds is one line, "${b.words}", and the way in`,
                b.panel && b.shown && b.words.startsWith("Nobody has built it yet.") && b.lines === 1 && b.wayIn);
              check(`${label}: Remixes chosen, no remixes is one line, "${r.words.slice(0, 40)}…", and the way in`,
                r.panel && r.shown && r.words.startsWith("Nobody has remixed it yet.") && r.lines === 1 && r.wayIn);
              const none = [c, b, r].flatMap((tab) => tab.noneSaid);
              check(`${label}: and none of the three says a count of none in words (${none.join(", ") || "none"})`, !none.length);
            }

            // 8b. The tabs at work, their row on screen: one pressed shows
            // its panel alone, chosen, its key in the address, the page
            // where it was; the arrows, Home and End move along them
            // choosing as they go, the focus with them; Back goes back a tab.
            // Comments, or where comments are not open, Builds.
            const target = await page.evaluate(() => (document.querySelector('#page-tabs a[data-tab="comments"]').hidden
              ? "builds" : "comments"));
            await page.evaluate(() => document.getElementById("page-tabs").scrollIntoView({ block: "center", behavior: "instant" }));
            await page.waitForTimeout(150);
            const from = await page.evaluate(tabsNow);
            await page.click(`#page-tabs a[data-tab="${target}"]`);
            await settled(page);
            const pressed = await page.evaluate(tabsNow);
            check(`${label}: ${target} pressed (from ${from.chosen.join(", ") || "none"}) shows its panel alone (${pressed.shown.join(", ") || "none"}), `
              + `chosen (${pressed.chosen.join(", ") || "none"}), ${pressed.hash || "no key"} in the address, the page where it was (${from.y} px, then ${pressed.y})`,
            same(pressed.chosen, [target]) && same(pressed.shown, [target]) && pressed.hash === `#${target}` && pressed.y === from.y);
            if (out) await page.screenshot({ path: path.join(out, `${stem}_tabs.png`) });
            const keys = pressed.keys;
            const last = keys[keys.length - 1];
            await page.focus(`#page-tabs a[data-tab="${target}"]`);
            for (const [press, want] of [["ArrowRight", keys[(keys.indexOf(target) + 1) % keys.length]], ["ArrowLeft", target],
              ["End", last], ["Home", keys[0]]]) {
              await page.keyboard.press(press);
              const now = await page.evaluate(tabsNow);
              // The first tab is the address with no key (web/tabs.js).
              const hash = want === keys[0] ? "" : `#${want}`;
              check(`${label}: ${press} chooses ${want} (${now.chosen.join(", ") || "none"} chosen, ${now.shown.join(", ") || "none"} shown, `
                + `the focus on ${now.focused || "none"}, ${now.hash || "no key"} in the address)`,
              same(now.chosen, [want]) && same(now.shown, [want]) && now.focused === want && now.hash === hash);
            }
            await page.evaluate(() => history.back());
            await until(page, (key) => document.querySelector('#page-tabs [aria-selected="true"]')?.dataset.tab === key, last, 4000);
            const back = await page.evaluate(tabsNow);
            check(`${label}: Back goes back to the tab before, ${last} (${back.chosen.join(", ") || "none"} chosen, ${back.hash || "no key"})`,
              same(back.chosen, [last]) && same(back.shown, [last]) && back.hash === `#${last}`);
            // A link to a tab opens on it: once a page, at the first size.
            if (width === widths[0] && theme === themes[0]) {
              const deep = await context.newPage();
              deep.on("pageerror", (e) => errors.push(`${label} #${target}: ${String(e).slice(0, 200)}`));
              try {
                await deep.goto(`${base}${one.path}#${target}`, { waitUntil: "load", timeout: 60000 });
                await until(deep, (key) => document.querySelector(`#page-tabs [data-tab="${key}"]`)?.getAttribute("aria-selected") === "true",
                  target, 8000);
                const there = await deep.evaluate(tabsNow);
                check(`${label}: ${one.path}#${target} opens on ${target} (${there.chosen.join(", ") || "none"} chosen, `
                  + `${there.shown.join(", ") || "none"} shown)`, same(there.chosen, [target]) && same(there.shown, [target]));
              } catch (trouble) {
                check(`${label}: ${one.path}#${target} opened (${String(trouble).split("\n")[0]})`, false);
              } finally {
                await deep.close();
              }
            }

            // 12. Comments that talk, on their tab, chosen.
            if (one.threads) {
              const chosen = await choose(page, "comments");
              const t = await page.evaluate(() => {
                const top = [...document.querySelectorAll("#comments .comment-list > li.comment")];
                const pill = (li) => li.querySelector(":scope > .comment-main > .comment-head a.pill.step");
                return {
                  threads: top.map((li) => li.id),
                  replies: Object.fromEntries(top.map((li) => [li.id,
                    [...li.querySelectorAll(":scope > .comment-main > .replies > li.comment.reply")].map((r) => r.id)])),
                  avatars: [...document.querySelectorAll("#comments li.comment")].every((li) => li.querySelector(":scope > .avatar")),
                  all: document.querySelectorAll("#comments li.comment").length,
                  designer: [...document.querySelectorAll("#comments li.comment")].filter((li) => li.querySelector(
                    ":scope > .comment-main > .comment-head .pill.designer")?.textContent === "Designer").map((li) => li.id),
                  // A pill's address is in data-app until a person points at it (crawlcut, web/theme.js).
                  steps: Object.fromEntries(top.filter(pill).map((li) => [li.id,
                    [pill(li).textContent, pill(li).dataset.app || pill(li).getAttribute("href")]])),
                  box: !document.querySelector("#comments form.comment-new").hidden,
                  // The box to write one above the list (pagekit), in the
                  // page's order and on the screen.
                  above: (() => {
                    const form = document.querySelector("#comments form.comment-new");
                    const list = document.querySelector("#comments .comment-list");
                    return Boolean(form.compareDocumentPosition(list) & Node.DOCUMENT_POSITION_FOLLOWING)
                      && form.getBoundingClientRect().bottom <= list.getBoundingClientRect().top + 0.5;
                  })(),
                  send: document.querySelector("#comments form.comment-new button[type=submit]").textContent,
                  replyButtons: [...document.querySelectorAll("#comments .comment-acts button")].filter((b) => b.textContent === "Reply").length,
                  wide: document.documentElement.scrollWidth > innerWidth + 1,
                };
              });
              check(`${label}: the newest thread first (${t.threads.join(", ")}) and replies oldest first under it (${t.replies["comment-103"]?.join(", ")})`,
                JSON.stringify(t.threads) === JSON.stringify(["comment-103", "comment-102", "comment-101"])
                && JSON.stringify(t.replies["comment-103"]) === JSON.stringify(["comment-109", "comment-110"])
                && JSON.stringify(t.replies["comment-101"]) === JSON.stringify(["comment-108"]));
              check(`${label}: an avatar on each of the ${t.all}, Designer on Robin's (${t.designer.join(", ")})`,
                t.avatars && t.all === 6 && JSON.stringify(t.designer.sort()) === JSON.stringify(["comment-102", "comment-108", "comment-109"]));
              check(`${label}: a step is a pill to the viewer there: ${Object.entries(t.steps).map(([k, [w, h]]) => `${k} ${w} ${h}`).join("; ")}`,
                t.steps["comment-103"]?.[0] === "Step 5" && t.steps["comment-103"]?.[1] === `/app?view=${stand.MODEL_ID}&step=5`
                && /^Step 3/.test(t.steps["comment-101"]?.[0] || "") && /[?&]step=3$/.test(t.steps["comment-101"]?.[1] || "")
                && !t.steps["comment-102"]);
              check(`${label}: the box is shown (${t.send}) ${t.above ? "above" : "not above"} the list, Reply on each of the 3 comments (${t.replyButtons}), `
                + "nothing wider than the screen", chosen && t.box && t.above && t.send === "Post" && t.replyButtons === 3 && !t.wide);
              await page.click("#comment-103 > .comment-main > .comment-acts button:text-is('Reply')");
              const boxed = await until(page, () => document.activeElement?.closest?.("#comment-103 form.reply-new"), null, 4000);
              check(`${label}: Reply opens a box under Priya's thread, ready to type`, boxed);
              await page.fill("#comment-103 form.reply-new textarea", "Thank you: under, then it clicks.");
              if (out) await page.locator("#comments").screenshot({ path: path.join(out, `${stem}_comments.png`) }).catch(() => {});
              await page.click("#comment-103 form.reply-new button[type=submit]");
              if (!signedIn) {
                const asked = await until(page, () => document.querySelector("dialog.sign-in[open]"), null, 6000);
                check(`${label}: signed out, Reply asks to sign in first`, asked);
                await page.keyboard.press("Escape");
                const kept = await page.evaluate(() => document.querySelector("#comment-103 form.reply-new textarea")?.value);
                check(`${label}: and what was typed is kept ("${kept}")`, kept === "Thank you: under, then it clicks.");
              } else {
                const went = await until(page, () => document.querySelector("#comments .comments-said")?.textContent === "Posted."
                  && !document.querySelector("#comments form.reply-new"), null, 6000);
                check(`${label}: signed in, the reply goes ("Posted.") and its box closes`, went);
              }
            }
            await page.evaluate(() => window.scrollTo({ top: 0, behavior: "instant" }));
            await page.waitForTimeout(150);
            if (out) await page.screenshot({ path: path.join(out, `${stem}.png`), fullPage: true, timeout: 60000 }).catch(() => {});

            // 3. Share: its sheet, the link and the embed code each copied,
            // and said in the sheet.
            await page.click("#marks [data-share]");
            const opened = await until(page, () => document.querySelector("dialog.share-sheet[open]"), null, 4000);
            const sheetNow = await page.evaluate(() => {
              const link = document.getElementById("share-link");
              return { link: link?.value || "", selected: document.activeElement === link
                && link.selectionStart === 0 && link.selectionEnd === link.value.length,
              app: !document.querySelector("[data-share-app]")?.hidden, url: `${location.origin}${location.pathname}` };
            });
            check(`${label}: Share opens its sheet, the link ${sheetNow.link} selected, no other app's sheet offered here`,
              opened && sheetNow.link === sheetNow.url && sheetNow.selected && !sheetNow.app);
            if (out) await page.screenshot({ path: path.join(out, `${stem}_share.png`) });
            await page.click('dialog.share-sheet [data-copy="share-link"]');
            await until(page, () => document.querySelector("dialog.share-sheet .said")?.textContent, null, 4000);
            const copied = await page.evaluate(() => ({ copied: window.__copied.at(-1) || "",
              said: document.querySelector("dialog.share-sheet .said")?.textContent || "", url: `${location.origin}${location.pathname}` }));
            check(`${label}: Copy link copies it (${copied.copied || "nothing"}) and says "${copied.said}"`,
              copied.copied === copied.url && copied.said === "Link copied");
            await page.click('dialog.share-sheet [data-copy="share-embed"]');
            await until(page, () => /Embed/.test(document.querySelector("dialog.share-sheet .said")?.textContent || ""), null, 4000);
            const embedded = await page.evaluate(() => ({ copied: window.__copied.at(-1) || "",
              shown: document.getElementById("share-embed")?.value || "", said: document.querySelector("dialog.share-sheet .said")?.textContent || "" }));
            check(`${label}: Copy code puts the iframe on the clipboard, as the sheet shows it, and says "${embedded.said}"`,
              /^<iframe src="https?:\/\/[^"]+\/m\/[A-Za-z0-9]{10}\/embed"/.test(embedded.copied) && embedded.copied === embedded.shown
                && /^Embed code copied/.test(embedded.said));
            // 3c. Post it to (docs/SOCIAL.md section 7): each network's own
            // share page with the link in it, in a tab of its own with no
            // way back to this one; Pinterest with the model's picture.
            const posts = await page.evaluate(() => ({ url: document.getElementById("share-link")?.value || "",
              to: [...document.querySelectorAll("dialog.share-sheet .share-to a[data-to]")].map((a) => ({ to: a.dataset.to,
                href: a.href, tab: a.target === "_blank", rel: a.rel, shown: a.getClientRects().length > 0 })) }));
            const wanted = { reddit: "https://www.reddit.com/submit?", bluesky: "https://bsky.app/intent/compose?",
              x: "https://x.com/intent/tweet?", facebook: "https://www.facebook.com/sharer/sharer.php?", email: "mailto:?" };
            const each = Object.entries(wanted).map(([to, start]) => posts.to.find((one) => one.to === to && one.href.startsWith(start)
              && one.href.includes(encodeURIComponent(posts.url)) && one.shown && (to === "email" || (one.tab && /noopener/.test(one.rel)))));
            const pin = posts.to.find((one) => one.to === "pinterest");
            check(`${label}: Post it to ${posts.to.map((one) => one.to).join(", ")}, each its own share page with the link, `
              + "in a tab of its own (but email)", each.every(Boolean)
              && (!pin || /[?&]media=https?%3A%2F%2F[^&]+%2Fm%2F[A-Za-z0-9]{10}\.png/.test(pin.href)));
            if (width === widths[0] && theme === themes[0] && !signedIn) {
              await context.route(/^https:\/\/www\.reddit\.com\//, (route) => route.fulfill({ status: 200, contentType: "text/html", body: "reddit" }));
              const [tab] = await Promise.all([context.waitForEvent("page", { timeout: 6000 }).catch(() => null),
                page.click('dialog.share-sheet a[data-to="reddit"]')]);
              const went = tab ? tab.url() : "";
              if (tab) await tab.close();
              const [saidNow, h1] = await page.evaluate(() => [document.querySelector("dialog.share-sheet .said")?.textContent || "",
                document.querySelector("main h1")?.textContent || ""]);
              check(`${label}: Reddit opens its submit page in a new tab with the link and the name (${went.slice(0, 90)}…), `
                + `and the sheet says "${saidNow}"`, went.startsWith("https://www.reddit.com/submit?url=")
                && new URL(went).searchParams.get("url") === posts.url && new URL(went).searchParams.get("title") === `${h1} on Brickworks`
                && /^Reddit opens in a new tab/.test(saidNow));
            }
            await page.keyboard.press("Escape");
            const closed = await until(page, () => !document.querySelector("dialog.share-sheet[open]")
              && document.activeElement?.matches("#marks [data-share]"), null, 4000);
            check(`${label}: Escape closes it, back on Share`, closed);

            // 5. More: Download first (pagekit), a link to its file, then
            // Report it and Takedown requests; its owner's own before them
            // (web/model-page.js commentsSaid), in place of Report it.
            await page.click("#more > summary");
            const more = await page.evaluate(() => [...document.querySelectorAll("#more .menu-list > *")]
              .filter((el) => !el.hidden && el.getClientRects().length).map((el) => ({ text: el.textContent.trim(),
                own: el.classList.contains("owner-only"), href: el.getAttribute("href") || "", download: el.hasAttribute("download") })));
            const owns = signedIn && one.owner;
            const everyone = more.filter((item) => !item.own);
            check(`${label}: More holds ${more.map((item) => item.text).join(" | ")}, Download a link to ${everyone[0]?.href || "nothing"}`,
              same(everyone.map((item) => item.text), ["Download", ...(owns ? [] : ["Report it"]), "Takedown requests"])
              && everyone[0].download && /^\/m\/[A-Za-z0-9]{10}(\/v\/\d+)?\.mpd$/.test(everyone[0].href)
              && (!owns || more.some((item) => item.own && item.text === "How your models are doing")));
            if (out) await page.screenshot({ path: path.join(out, `${stem}_more.png`) });
            await page.keyboard.press("Escape");

              // 14. In N lists: the pill, to the In lists block at the end
              // of Overview, a card each; no tab of its own (pagekit).
            const lists = await page.evaluate(() => ({
              pill: document.querySelector('.facts a[href="#collections"]')?.textContent || "",
              tab: Boolean(document.querySelector('#page-tabs [data-tab="collections"]')),
              block: Boolean(document.getElementById("collections")),
              last: document.getElementById("overview")?.lastElementChild?.id === "collections",
              cards: [...document.querySelectorAll("#collections .list-card")].map((card) => card.getAttribute("href")) }));
            const n = one.lists ?? Number((/^In (\d+) lists?$/.exec(lists.pill) || [])[1] || 0);
            check(`${label}: "${lists.pill || "in no list"}", ${lists.cards.length} cards (${lists.cards.join(" ")}), `
              + `${lists.last ? "the last part of Overview" : "not Overview's last"}, ${lists.tab ? "a tab of its own" : "no tab of its own"}`,
            !lists.tab && (n ? lists.pill === `In ${n} list${n === 1 ? "" : "s"}` && lists.last
                && lists.cards.length === Math.min(n, 12) && lists.cards.every((href) => /^\/c\/[A-Za-z0-9]{10}$/.test(href))
              : !lists.pill && !lists.block && lists.cards.length === 0));
            if (n) {
              await page.click('.facts a[href="#collections"]');
              await settled(page);
              const at = await page.evaluate(() => {
                const r = document.getElementById("collections").getBoundingClientRect();
                return { top: Math.round(r.top), bottom: Math.round(r.bottom), vh: innerHeight, shown: !document.getElementById("overview").hidden,
                  chosen: document.querySelector('#page-tabs [aria-selected="true"]')?.dataset.tab || "" };
              });
              // On screen: its top in the screen's upper part, or, taller
              // than the screen, filling it.
              check(`${label}: the pill opens Overview (${at.chosen || "none"} chosen) with its lists on screen (${at.top} to ${at.bottom} px of ${at.vh})`,
                at.chosen === "overview" && at.shown && ((at.top >= 0 && at.top < at.vh - 60) || (at.top < 0 && at.bottom > at.vh)));
              await page.evaluate(() => window.scrollTo({ top: 0, behavior: "instant" }));
            }

            // 4. Save: the card's control (web/keep.js), Saved at a tap and
            // its arrow for the panel.
            const keepAt = `#marks .keep[data-keep="model:${(/\/m\/([A-Za-z0-9]{10})/.exec(new URL(page.url()).pathname) || [])[1]}"]`;
            check(`${label}: one Save in its bar, the card's, and no panel of its own`, await page.evaluate((at) =>
              document.querySelectorAll("#marks .keep").length === 1 && Boolean(document.querySelector(at))
              && !document.getElementById("save-panel") && !document.querySelector('#marks [data-mark="save"]'), keepAt));
            await page.click(`${keepAt} ${signedIn ? "[data-keep-more]" : "[data-keep-main]"}`);
            if (!signedIn) {
              const asked = await until(page, () => document.querySelector("dialog.sign-in[open]"), null, 6000);
              check(`${label}: Save asks to sign in`, asked);
              await page.keyboard.press("Escape");
              await page.click('#marks [data-mark="like"]');
              check(`${label}: Like asks to sign in`, await until(page, () => document.querySelector("dialog.sign-in[open]"), null, 6000));
              await page.keyboard.press("Escape");
            } else {
              const opened = await until(page, () => document.querySelector("dialog.keep-panel[open]")
                && document.querySelectorAll("dialog.keep-panel .keep-row").length > 1, null, 6000);
              const lists = await page.evaluate(() => [...document.querySelectorAll("dialog.keep-panel .keep-row")]
                .map((row) => ({ name: row.querySelector(".keep-name")?.textContent || "", on: Boolean(row.querySelector("input")?.checked) })));
              const save = await page.evaluate((at) => document.querySelector(`${at} [data-keep-more]`)?.getAttribute("aria-expanded"), keepAt);
              check(`${label}: Save's arrow opens your lists, Saved first${one.favourite === null ? "" : `, ${one.favourite ? "ticked" : "not ticked"}`}: `
                + lists.map((l) => `${l.name}${l.on ? " ✓" : ""}`).join(", "),
              opened && save === "true" && lists[0]?.name === "Saved" && (one.favourite === null || lists[0].on === one.favourite));
              if (out) await page.screenshot({ path: path.join(out, `${stem}_save.png`) });
              await page.keyboard.press("Escape");
            }

            // 3b. A browser with a share sheet of its own, a phone's: the
            // sheet offers it, and gives it the link.
            await page.evaluate(() => {
              window.__sheet = null;
              navigator.share = async (data) => { window.__sheet = data; };
              navigator.canShare = () => true;
              window.__copied = [];
            });
            await page.click("#marks [data-share]");
            const offered = await until(page, () => !document.querySelector("dialog.share-sheet[open] [data-share-app]")?.hidden, null, 4000);
            if (offered) await page.click("dialog.share-sheet [data-share-app]");
            await page.waitForTimeout(200);
            const sheet = await page.evaluate(() => ({ sheet: window.__sheet, copied: window.__copied.length,
              open: Boolean(document.querySelector("dialog.share-sheet[open]")), url: `${location.origin}${location.pathname}` }));
            check(`${label}: with a share sheet of its own, Share offers it, gives it the link (${sheet.sheet?.url}), copies nothing and closes`,
              offered && sheet.sheet?.url === sheet.url && sheet.copied === 0 && !sheet.open);

            // 19. Change it with your Claude (claudelink), signed out.
            if (!signedIn) await withYourClaude(page, context, { label, stem, phone, width });
          } catch (trouble) {
            check(`${label}: visited (${String(trouble).split("\n")[0]})`, false);
          } finally {
            await context.close();
          }
        }
      }
    }
  }

  // 15. The embed in the theme its viewer chose: on a computer set to one,
  // the other chosen on the site (web/theme.js), and none chosen.
  {
    const id = PAGES[0]?.path.split("/")[2];
    const ground = {};
    // The iframe the share sheet gives is 560 x 420, and max-width 100%: in
    // a phone's column, some 340 wide.
    for (const [system, chosen, width] of [["light", null, 560], ["dark", null, 560], ["dark", "light", 560],
      ["light", "dark", 560], ["light", null, 340], ["dark", null, 340]]) {
      const label = `the embed ${width}, ${system} computer, ${chosen ? `${chosen} chosen` : "nothing chosen"}`;
      const context = await browser.newContext({ viewport: { width, height: 420 }, colorScheme: system, extraHTTPHeaders: headers });
      await stand.serveSite(context, { web: path.join(root, "web"), api: path.join(root, "api"), remote, headers, remoteDb });
      if (chosen) await context.addInitScript((theme) => { try { localStorage.setItem("brickworks.theme", theme); } catch {} }, chosen);
      const page = await context.newPage();
      page.on("pageerror", (e) => errors.push(`${label}: ${String(e).slice(0, 200)}`));
      page.on("console", (m) => {
        if (m.type() === "error" && /Content Security Policy|Refused/.test(m.text())) errors.push(`${label}: ${m.text().slice(0, 200)}`);
      });
      try {
        await page.goto(`${base}/m/${id}/embed`, { waitUntil: "load", timeout: 60000 });
        const seen = await page.evaluate(() => ({ ground: getComputedStyle(document.body).backgroundColor,
          ink: getComputedStyle(document.querySelector(".embed-bar b")).color, theme: document.documentElement.dataset.theme || "" }));
        const card = await page.evaluate(() => {
          const shown = (el) => Boolean(el) && getComputedStyle(el).display !== "none" && el.getClientRects().length > 0;
          // A studio link's address is in data-app until a person points at it (crawlcut, web/theme.js).
          const said = (a) => a ? { href: a.dataset.app || a.getAttribute("href"), tab: a.target === "_blank", text: a.textContent.trim(),
            shown: shown(a), right: a.getBoundingClientRect().right, left: a.getBoundingClientRect().left } : null;
          return { build: said(document.querySelector(".embed-bar a.cta")), view: said(document.querySelector("a.picture .go")),
            name: said(document.querySelector(".embed-bar a.words")), picture: said(document.querySelector("a.picture")),
            base: document.querySelector("base")?.target || "", role: document.querySelector("a.picture")?.getAttribute("role") || "",
            wide: document.documentElement.scrollWidth, room: innerWidth };
        });
        if (width === 560) {
          // Every link a tab of its own (<base target>): the app cannot run in a frame.
          check(`${label}: its button is Build it, the guided build at step 1 (${card.build?.href}), in a tab of its own`,
            card.build?.text.startsWith("Build it") && card.build?.href === `${base}/app?view=${id}&build` && card.base === "_blank");
          check(`${label}: its picture says View in 3D, a button that turns it here (${card.role}; the viewer ${card.picture?.href} without its script)`,
            card.view?.shown && card.view?.text === "View in 3D" && card.role === "button" && card.picture?.href === `${base}/app?view=${id}`);
          check(`${label}: its name the model's page (${card.name?.href})`, card.name?.href === `${base}/m/${id}`);
        } else {
          check(`${label}: the bar fits (${card.wide} of ${card.room} px), Build it whole (${Math.round(card.build?.left)} to `
            + `${Math.round(card.build?.right)}), the name beside it (${card.name ? Math.round(card.name.right - card.name.left) : 0} px)`,
            card.wide <= card.room && card.build?.shown && card.build.left >= 0 && card.build.right <= card.room
            && card.name?.shown && card.name.right - card.name.left >= 80);
        }
        if (width === 560 && !chosen) {
          ground[system] = seen;
          check(`${label}: the computer's (${seen.ground}, its name in ${seen.ink})`, seen.theme === "");
        } else if (width === 560) {
          check(`${label}: ${chosen} (${seen.ground}, its name in ${seen.ink})`, seen.theme === chosen
            && seen.ground === ground[chosen]?.ground && seen.ink === ground[chosen]?.ink && ground.light?.ground !== ground.dark?.ground);
        }
        if (out) await page.screenshot({ path: path.join(out, `embed_${width}_${system}_${chosen || "none"}.png`) });
      } catch (trouble) {
        check(`${label}: visited (${String(trouble).split("\n")[0]})`, false);
      } finally {
        await context.close();
      }
    }
  }

  // 16. oEmbed (docs/SOCIAL.md section 7): the model's page names it in its
  // head, and it answers a rich card, the embed's iframe at 560 x 420, its
  // name and its picture; smaller to fit what a consumer asks; 501 for XML,
  // 404 for a link that is no model here.
  {
    const id = PAGES[0]?.path.split("/")[2];
    const context = await browser.newContext({ extraHTTPHeaders: headers });
    await stand.serveSite(context, { web: path.join(root, "web"), api: path.join(root, "api"), remote, headers, remoteDb });
    const page = await context.newPage();
    try {
      await page.goto(`${base}/m/${id}`, { waitUntil: "domcontentloaded", timeout: 60000 });
      const found = await page.evaluate(async () => {
        const link = document.querySelector('link[rel="alternate"][type="application/json+oembed"]');
        const ask = async (href) => {
          const reply = await fetch(href);
          return { status: reply.status, type: reply.headers.get("content-type") || "", body: await reply.json().catch(() => null) };
        };
        const href = link ? link.href : "";
        return { href, title: link?.title || "", name: document.querySelector("main h1")?.textContent || "",
          json: href ? await ask(href) : null, small: href ? await ask(`${href}&maxwidth=300`) : null,
          xml: href ? await ask(href.replace("format=json", "format=xml")) : null,
          other: await ask(`/oembed?url=${encodeURIComponent("https://example.com/m/AAAAAAAAAA")}&format=json`) };
      });
      const card = found.json?.body || {};
      check(`the oEmbed its page names (${found.href.replace(/^https?:\/\/[^/]+/, "")}): ${found.json?.status}, a ${card.type} `
        + `card "${card.title}" by ${card.author_name || "nobody"}, ${card.width} x ${card.height}`,
        new URL(found.href || "http://x/").pathname === "/oembed" && new URL(found.href).searchParams.get("url") === `${base}/m/${id}`
        && found.json?.status === 200 && /json/.test(found.json.type) && card.version === "1.0" && card.type === "rich"
        && card.provider_name === "Brickworks" && card.title === found.name && card.width === 560 && card.height === 420
        && new RegExp(`^<iframe src="${base.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")}/m/${id}/embed" width="560" height="420"`).test(card.html || "")
        && /^https?:\/\/.+\.png$/.test(card.thumbnail_url || ""));
      check(`oEmbed with maxwidth=300: ${found.small?.body?.width} x ${found.small?.body?.height}, four to three`,
        found.small?.body?.width === 300 && found.small?.body?.height === 225 && /width="300" height="225"/.test(found.small.body.html));
      check(`oEmbed asked for XML: ${found.xml?.status}; for a link that is no model here: ${found.other?.status}`,
        found.xml?.status === 501 && found.other?.status === 404);
    } catch (trouble) {
      check(`oEmbed: asked (${String(trouble).split("\n")[0]})`, false);
    } finally {
      await context.close();
    }
  }

  // 13. Build it starts the build at step 1 (?build: the step player, not the
  // viewer on the finished model; walk180 W3), and View in 3D is the viewer.
  // The picture slow to come, as a first view right after publishing was:
  // the frame says it is coming, never a blank grey frame (walk180 S2); and a
  // picture that fails once is asked again.
  const first = PAGES[0];
  for (const width of widths) {
    for (const theme of themes) {
      const label = `${first.name} ${width} ${theme}, its picture slow`;
      const phone = width < 600;
      const context = await browser.newContext({ viewport: { width, height: phone ? 844 : 900 },
        colorScheme: theme, extraHTTPHeaders: headers,
        ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
      await stand.serveSite(context, { web: path.join(root, "web"), api: path.join(root, "api"), remote, headers, remoteDb });
      const id = first.path.split("/")[2];
      let release = () => {};
      const held = new Promise((done) => { release = done; });
      let asked = 0;
      const failOnce = width === widths[0] && theme === themes[0];
      // The picture as the page asks it: a WebP at the screen's size
      // (pagecache, api/_cutout.js), or the PNG where a deployment has none.
      await context.route((url) => url.pathname === `/m/${id}.cutout.webp` || url.pathname === `/m/${id}.cutout.png`, async (route) => {
        asked += 1;
        // The first view's, failed once where this checks the asking again,
        // and held until this lets it go.
        if (asked === 1 && failOnce) return route.fulfill({ status: 404, contentType: "text/plain", body: "" });
        await held;
        return route.fallback();
      });
      const page = await context.newPage();
      page.on("pageerror", (e) => errors.push(`${label}: ${String(e).slice(0, 200)}`));
      try {
        await page.goto(base + first.path, { waitUntil: "domcontentloaded", timeout: 60000 });
        // The page's one yellow is Make your own version, the copy in the
        // studio (loop2); Build it beside it, quieter.
        // Each address is in data-app until a person points at it (crawlcut, web/theme.js).
        const links = await page.evaluate(() => {
          const to = (a) => a?.dataset.app || a?.getAttribute("href") || "";
          return { own: to(document.querySelector(".model-page .actions a.cta:not(.ghost)")),
            build: to(document.querySelector(".model-page .actions a.cta.ghost:is([href$='&build'],[data-app$='&build'])")),
            view: to(document.querySelector(".model-page a.picture")) };
        });
        check(`${label}: Make your own version is the copy (${links.own}), Build it starts the build at step 1 (${links.build}), `
          + `View in 3D is the viewer (${links.view})`,
          links.own === `/app?copy=${id}` && links.build === `/app?view=${id}&build` && links.view === `/app?view=${id}`);
        await page.waitForTimeout(1500);
        const waiting = await page.evaluate(() => {
          const frame = document.querySelector(".model-page .picture");
          const img = frame?.querySelector("img");
          const sign = frame?.querySelector(".waiting");
          const shown = sign && getComputedStyle(sign).display !== "none" && sign.getClientRects().length > 0;
          return { drawn: Boolean(img && img.complete && img.naturalWidth > 0), sign: shown ? sign.textContent.trim() : "" };
        });
        check(`${label}: while its picture comes, the frame says so ("${waiting.sign}"), not a blank frame`,
          !waiting.drawn && waiting.sign.length > 0);
        if (out) await page.locator(".model-page .picture").screenshot({
          path: path.join(out, `picture_waiting_${width}_${theme}.png`) }).catch(() => {});
        release();
        const came = await until(page, () => {
          const frame = document.querySelector(".model-page .picture");
          const img = frame?.querySelector("img");
          const sign = frame?.querySelector(".waiting");
          return img && img.complete && img.naturalWidth > 0
            && (!sign || getComputedStyle(sign).display === "none");
        }, null, 15000);
        check(`${label}: then the picture, and nothing over it${failOnce ? `, asked again after it failed (${asked} asks)` : ""}`,
          came && (!failOnce || asked >= 2));
        if (out) await page.locator(".model-page .picture").screenshot({
          path: path.join(out, `picture_came_${width}_${theme}.png`) }).catch(() => {});
      } catch (trouble) {
        check(`${label}: visited (${String(trouble).split("\n")[0]})`, false);
      } finally {
        release();
        await context.close();
      }
    }
  }

  // 20. A set's page: its parts, the studio, buying them, its instructions.
  // One with no model: 21325-1 has had LDraw's since 12-2026 (stale3), so it offered no Open its parts.
  const SETS = [{ set: "6080-1", lego: "6080", model: true }, { set: "21336-1", lego: "21336", model: false }];
  const runs = [...widths.flatMap((width) => themes.map((theme) => [width, theme, "en"])), [390, themes[0], "de"]];
  for (const one of SETS) {
    for (const [width, theme, lang] of runs) {
      const label = `set ${one.set} ${width} ${theme} ${lang}`;
      const phone = width < 600;
      console.log(label);
      const context = await browser.newContext({ viewport: { width, height: phone ? 844 : 900 }, colorScheme: theme,
        extraHTTPHeaders: headers, ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
      await stand.serveSite(context, { web: path.join(root, "web"), api: path.join(root, "api"), remote, headers, remoteDb });
      const page = await context.newPage();
      page.on("pageerror", (e) => errors.push(`${label}: ${String(e).slice(0, 200)}`));
      try {
        await page.goto(`${base}${lang === "en" ? "" : `/${lang}`}/library/set/${one.set}`, { waitUntil: "load", timeout: 60000 });
        await page.waitForTimeout(400);
        if (out) await page.screenshot({ path: path.join(out, `set_${one.set}_${width}_${theme}_${lang}.png`) });
        const seen = await page.evaluate(() => {
          const side = document.querySelector(".set-page .side");
          const line = side?.querySelector(".set-instructions");
          const box = (el) => el && el.getBoundingClientRect();
          const before = (a, b) => Boolean(a && b && a.compareDocumentPosition(b) & Node.DOCUMENT_POSITION_FOLLOWING);
          const links = [...(line?.querySelectorAll("a") || [])].map((a) => ({
            which: a.dataset.instructions, href: a.getAttribute("href"), target: a.target, rel: a.rel.split(/\s+/),
            words: a.textContent.replace(/\s+/g, " ").trim(), title: a.title,
            whole: a.scrollWidth <= a.clientWidth + 1 && box(a).right <= box(side).right + 1 && box(a).left >= box(side).left - 1,
            shown: a.getClientRects().length > 0,
          }));
          return {
            parts: Boolean(document.querySelector('#tab-parts[role="tab"]')) && Boolean(document.getElementById("parts")),
            build: side?.querySelector("[data-build3d]")?.textContent.trim() || "",
            steps: side?.querySelector("[data-steps-page]")?.getAttribute("href") || "",
            bin: side?.querySelector(".actions a.cta[data-bin]")?.textContent.trim() || "",
            buy: Boolean(document.querySelector('#parts [data-buy="bricklink"]')),
            said: line?.querySelector(".said")?.textContent.trim() || "",
            links,
            after: before(side?.querySelector(".actions"), line) && before(side?.querySelector(".keep-bar"), line),
            bottom: line ? Math.round(box(line).bottom + scrollY) : null, vh: innerHeight,
            sideways: document.documentElement.scrollWidth > innerWidth,
          };
        });
        const ways = one.model ? `Build it ("${seen.build}") and our Step by step in 3D (${seen.steps})` : `Open its parts in the studio ("${seen.bin}")`;
        check(`${label}: its Parts tab, ${ways}, and Add to a BrickLink wanted list`,
          seen.parts && seen.buy && (one.model ? Boolean(seen.build) && /\/library\/omr-[^/]+\/steps$/.test(seen.steps) : Boolean(seen.bin)));
        const lego = seen.links.find((l) => l.which === "lego");
        const rebrickable = seen.links.find((l) => l.which === "rebrickable");
        check(`${label}: one Building instructions line ("${seen.said}"): ${seen.links.map((l) => `${l.words} ${l.href}`).join(", ") || "none"}`,
          seen.said.length > 0 && seen.links.length === 2 && seen.links[0] === lego
          && lego?.href === `https://www.lego.com/service/building-instructions/${one.lego}`
          && rebrickable?.href === `https://rebrickable.com/instructions/${one.set}/`
          && /lego\.com/.test(lego.words) && /Rebrickable/.test(rebrickable.words));
        check(`${label}: each in a new tab, saying where it goes and that it opens a tab, no referrer, nothing added to its address`,
          seen.links.length === 2 && seen.links.every((l) => l.target === "_blank" && l.rel.includes("noopener") && l.rel.includes("noreferrer")
            && !/[?#]/.test(l.href) && /\(.+\)$/.test(l.words))
          && lego.title.includes(one.lego) && rebrickable.title.includes(one.set));
        check(`${label}: after the page's ways in (${one.model ? "Build it, Step by step in 3D" : "Open its parts"}, I have it), `
          + `its foot at ${seen.bottom} px of a ${seen.vh} px screen`, seen.after
          && seen.bottom !== null && seen.bottom <= (phone ? 2 : 1) * seen.vh);
        check(`${label}: each link whole in its column, nothing sideways`, seen.links.every((l) => l.shown && l.whole) && !seen.sideways);
      } catch (trouble) {
        check(`${label}: visited (${String(trouble).split("\n")[0]})`, false);
      } finally {
        await context.close();
      }
    }
  }

  // 1 again, for a name that wraps (redfix558): the watchtower named as
  // BrickManBill's longship was, with its strip and Step by step in 3D, at
  // 390 x 844. A deployment's newest model is the remote run's own case.
  if (!remote) {
    const was = stand.renameModel(stand.MODEL_ID, "Running Home on the Wind: A Viking Longship");
    stand.useFileOf(stand.MODEL_ID, readFileSync(path.join(root, "tests/fixtures/flow_models/versions_v1.ldr"), "utf8"));
    try {
      for (const theme of themes) {
        const label = `long name 390 ${theme}`;
        console.log(label);
        const context = await browser.newContext({ viewport: { width: 390, height: 844 }, colorScheme: theme,
          deviceScaleFactor: 2, isMobile: true, hasTouch: true });
        await stand.serveSite(context, { web: path.join(root, "web"), api: path.join(root, "api") });
        const page = await context.newPage();
        page.on("pageerror", (e) => errors.push(`${label}: ${String(e).slice(0, 200)}`));
        try {
          await page.goto(`${base}/m/${stand.MODEL_ID}`, { waitUntil: "load", timeout: 60000 });
          await page.waitForTimeout(400);
          if (out) await page.screenshot({ path: path.join(out, `long_390_${theme}-fold.png`) });
          const seen = await page.evaluate(() => {
            const box = (el) => {
              const r = el?.getBoundingClientRect();
              return r ? { top: r.top, bottom: r.bottom, width: r.width, height: r.height } : null;
            };
            const title = document.querySelector(".model-page h1");
            return { picture: box(document.querySelector(".model-page .picture")), title: box(title),
              lines: Math.round(title.getBoundingClientRect().height / parseFloat(getComputedStyle(title).lineHeight)),
              designer: box(document.querySelector(".shared-by")), bar: box(document.getElementById("marks")),
              strip: !document.getElementById("pictures")?.hidden, ways: document.querySelectorAll(".model-page .side .actions > .cta").length,
              vh: innerHeight };
          });
          const on = (b) => Boolean(b) && b.top >= 0 && b.bottom <= seen.vh + 0.5;
          check(`${label}: a name of ${seen.lines} lines over its designer, ${seen.ways} ways in and the bar, the strip ${seen.strip ? "shown" : "hidden"}: `
            + `the picture (${Math.round(seen.picture?.height)} px tall), name, designer and action bar on the first screen (bar ends at ${Math.round(seen.bar?.bottom)} of ${seen.vh})`,
          seen.lines === 2 && seen.strip && seen.ways === 3 && on(seen.picture) && on(seen.title) && on(seen.designer) && on(seen.bar));
          check(`${label}: the picture gives way no further than the shape it was published at (${Math.round(seen.picture?.width)} x ${Math.round(seen.picture?.height)})`,
            Boolean(seen.picture) && seen.picture.height >= (seen.picture.width * 630) / 1200 - 1 && seen.picture.height <= seen.picture.width + 1);
        } catch (trouble) {
          check(`${label}: visited (${String(trouble).split("\n")[0]})`, false);
        } finally {
          await context.close();
        }
      }
    } finally {
      stand.renameModel(stand.MODEL_ID, was);
      stand.useFileOf(stand.MODEL_ID, stand.BRICKS);
    }
  }
} finally {
  await browser.close();
}
for (const error of errors) check(`no script error: ${error}`, false);
console.log(`\nmodel page flow: ${passed} passed, ${failed} failed`);
if (!passed) process.exit(1);
process.exit(failed ? 1 : 0);
