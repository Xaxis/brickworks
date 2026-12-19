// Does any control on the site look wrong to a person? (web/site.css,
// docs/DESIGN_SYSTEM.md)
//
// flows_for: every page
//
//   node tools/web/design_flow.mjs [--out=shots/design]              # this checkout's web/ and api/
//   node tools/web/design_flow.mjs --root=DIR [--out=...]            # another checkout's (an old one, to see it fail)
//   node tools/web/design_flow.mjs --url=<deployment> [--out=...]    # a deployment's pages, the API answered here
//   [--only=gallery,model] [--widths=390,1280] [--themes=light,dark] [--no-layout]
//
// The owner found the age question's month was the browser's bare
// dropdown, small and unstyled beside a full-size year box: each unit had
// copied the control styles it needed, and what a copy missed fell back
// to the browser. This visits every page and opens every dialog, at 390
// and 1280 px, light and dark, signed out and signed in, and reads each
// visible input, select, textarea and button as the browser draws it. An
// object's page shows one tab's panel at a time (web/tabs.js, pagekit): each
// of its other tabs is chosen and the page judged again with it shown. It
// fails on what a person would notice:
//
//   a control the browser drew its own way: a dropdown it drew (appearance
//     menulist), a checkbox in its own colour, any field or button in its
//     own 13.33 px type or font, a button with its outset border;
//   controls of one kind that differ from each other there: the fields
//     (text boxes, dropdowns, text areas, file pickers) in type, height,
//     corners, border or fill; the checkboxes; the buttons of one size;
//   a page that scrolls sideways at 390 px;
//   a scroller (site.css "the scroller", web/scroller.js) with no name, a
//     swipe past its end that would scroll the page, a scrollbar that is
//     not thin, a row that does not snap, an edge faded with nothing past
//     it or not faded with more, one that overflows with nothing the
//     keyboard can reach, or a row's Previous or Next shown at its own
//     end, missing under a mouse, shown to a finger, or over what is in
//     view: each scrolled to its end and back, as a person would;
//   a count of none shown ("0 likes", "following 0"): a count is said once
//     there is one (docs/SOCIAL.md);
//   a screen with more than one yellow button, the page scrolled a screen
//     at a time (tools/web/yellows.mjs; onecta, 2026-12-06: four on one
//     phone screen of the gallery, three on a model's page);
//   a header out of its order: Gallery, Talk, Challenges, Docs, Open the
//     studio, then your account (Sign in, or your avatar) last at the far
//     right; under 900 px Open the studio, then Menu (your avatar signed in)
//     (landing, 2026-11-22: the community's places first, Plans in the
//     footer, Menu and the account's menu; site356, 2026-10-29: Download
//     went to the footer and Menu). The owner,
//     2026-10-23: "the user account circle obviously is the item that goes
//     to the far right with the 'Open the app' button to the left of it";
//   a header whose last item is closer than the page's 16 px gutter to the
//     screen's right edge, on a phone at 320, 360 and 390 px;
//   a page whose main container (the first drawn .wrap in <main>) does not
//     have the header's left and right edges, the gallery's, within a
//     pixel: one page width for every page (homefix, 2026-11-23, the owner:
//     Talk "does not have the same page width as the other pages"; every
//     page of words was 108 px narrower than the header at 1280);
//   a heading off the type scale: an h2 not at --t-h2 (a landing page's
//     h2.title at --t-section) or an h3 not at --t-h3, as drawn. There were three sizes of h2 and four of h3 (site273,
//     2026-10-26): a model's About it at 18 px under More by at 30;
//   a page off the site's one layout: its container, its h1 or its tabs
//     not where the pattern puts them (tools/web/layout_audit.mjs, run
//     here after the rest, listkit 2026-11-23; --no-layout leaves it out);
//   a shelf of the gallery whose h1 is not its tab's name (sitefixB;
//     sitewalk #5: Sets, Minifigures and Lists all said "Gallery"), the
//     models' tabs (Top, New, Following) the Gallery's;
//   a card's Have or Want with no word shown, or a word or button cut
//     (scrollWidth over clientWidth) at any width (sitefixB; sitewalk #8:
//     a phone's two to a row showed a bare + and heart);
//   and, in any stylesheet or page style the page has, a font size, a
//     corner or a colour off the token scale (site.css :root): a size not
//     var(--t-*), a corner not var(--r-*) (or 0, or 50%), a colour written
//     as itself rather than a token. Each such rule is named once, with its
//     stylesheet, however many pages have it.
//
// With no --url nothing leaves this machine: the pages are served from
// --root's web/ by the browser's own routing, the pages the server makes
// (/m/<id>, /u/<handle>, /c/<id>, the embed) are made by --root's api/ in
// this process, and every API call is answered by design_stand_in.mjs.
// Signed in is a session put where web/account.js keeps one.
//
// Pictures of every page and dialog in --out, named page_width_theme_who.
import "./secure_stand_in.mjs";
import { launch } from "./browser.mjs";
import * as stand from "./design_stand_in.mjs";
import { onDeployment, sitePages, visit } from "./site_pages.mjs";
import { yellowScreens } from "./yellows.mjs";
import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(String(args.root || path.resolve(here, "../..")));
const web = path.join(root, "web");
const api = path.join(root, "api");
const remote = args.url ? String(args.url).replace(/\/+$/, "").replace(/\/app$/, "") : "";
const base = remote || stand.ORIGIN;
const out = args.out ? path.resolve(String(args.out)) : "";
if (out) mkdirSync(out, { recursive: true });
const widths = String(args.widths || "390,1280").split(",").map(Number);
const themes = String(args.themes || "light,dark").split(",");
const only = args.only ? String(args.only).split(",") : null;
const bypass = process.env.BW_BYPASS || process.env.VERCEL_BYPASS || "";
const headers = remote && bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};

let passed = 0;
let failed = 0;
const failures = [];
const fail = (where, what) => {
  failed += 1;
  failures.push(`${where}: ${what}`);
  console.log(`  FAIL  ${where}: ${what}`);
};

// The Supabase project a deployment names (/api/account), standing for the
// stand-in's DB in what the browser is told and keeps.
let remoteDb = "";

// --- what a person would notice, read in the page ---------------------------

/// Every visible control on the page (or inside [scope]): any the browser
/// drew its own way, and any that differs from the others of its kind
/// there. Runs in the page; returns { controls, findings: [what, why] }.
function audit(scope) {
  const where = scope ? document.querySelector(scope) : document;
  if (!where) return { controls: 0, findings: [[scope, "is not on the page"]] };
  const bodyFont = getComputedStyle(document.body).fontFamily;
  const shown = (el) => {
    if (!el.getClientRects().length) return false;
    const box = el.getBoundingClientRect();
    if (box.width <= 2 || box.height <= 2) return false;
    const style = getComputedStyle(el);
    if (style.visibility === "hidden" || Number(style.opacity) === 0) return false;
    // A dialog's controls are judged with the dialog, not the page under it.
    return Boolean(scope) || !el.closest("dialog");
  };
  const name = (el) => {
    const tag = el.tagName.toLowerCase();
    const type = tag === "input" ? `[type=${el.type}]` : "";
    const id = el.id ? `#${el.id}` : "";
    const cls = !id && el.classList.length ? `.${[...el.classList].join(".")}` : "";
    const words = (el.textContent || el.placeholder || el.getAttribute("aria-label") || "").trim().replace(/\s+/g, " ").slice(0, 24);
    return `${tag}${type}${id}${cls}${words ? ` "${words}"` : ""}`;
  };
  // The browser's own type for a control is 13.33 px in its own font.
  const browserType = (style) => Math.abs(parseFloat(style.fontSize) - 13.333) < 0.05
    || (style.fontFamily !== bodyFont && !/mono/i.test(style.fontFamily));
  const px = (value) => Math.round(parseFloat(value) * 10) / 10;
  const findings = [];
  const groups = new Map();
  const join = (key, el, looks) => {
    if (!groups.has(key)) groups.set(key, []);
    groups.get(key).push({ el, looks });
  };
  const controls = [...where.querySelectorAll("input, select, textarea, button, a.cta, summary.cta")]
    .filter((el) => el.type !== "hidden" && shown(el));
  for (const el of controls) {
    const style = getComputedStyle(el);
    const tag = el.tagName.toLowerCase();
    const type = tag === "input" ? el.type : "";
    const height = px(el.getBoundingClientRect().height);
    // Its roundest corner: a split button's halves round their outer sides
    // only, Save its left and its lists' arrow its right (touchfit2: read at
    // the top left, the arrow's 0 was "unlike Save's 999" on every card).
    const corners = Math.max(...["TopLeft", "TopRight", "BottomRight", "BottomLeft"]
      .map((at) => px(style[`border${at}Radius`])));
    if (type === "checkbox" || type === "radio") {
      if (style.accentColor === "auto") findings.push([name(el), `the browser's own ${type}`]);
      join("the other checkboxes", el, { size: `${px(el.getBoundingClientRect().width)} x ${height}`, colour: style.accentColor });
    } else if (tag === "input" || tag === "select" || tag === "textarea") {
      const kind = tag === "select" ? "dropdown" : tag === "textarea" ? "text area" : type === "file" ? "file picker" : "text box";
      if (tag === "select" && style.appearance !== "none") findings.push([name(el), `the browser's own dropdown (appearance ${style.appearance})`]);
      if (browserType(style)) findings.push([name(el), `the browser's own ${kind} type (${style.fontSize} ${style.fontFamily.split(",")[0]})`]);
      // Every field is one box: a dropdown as the text boxes are. A text
      // area is as tall as its rows.
      join("the other fields", el, { type: style.fontSize, corners, border: style.borderTopWidth, fill: style.backgroundColor,
        ...(tag === "textarea" ? {} : { height }) });
    } else {
      if (browserType(style) || style.borderTopStyle === "outset") {
        findings.push([name(el), `the browser's own button (${style.fontSize} ${style.fontFamily.split(",")[0]}, ${style.borderTopStyle} border)`]);
      }
      // Underlined words take the size of the words around them: a .link,
      // or a button drawn as one where it has no room for its box (a narrow
      // card's Build it and Open in the studio, site.css card-words).
      if (el.classList.contains("link")
        || (style.textDecorationLine.includes("underline") && style.borderTopStyle === "none" && parseFloat(style.paddingLeft) === 0)) continue;
      // A .cta of one size is one button, primary or not; any other button
      // is like the others in the same place. The header's nav and the
      // beta's strip (32 px from 600 px wide, d2ed4ae41) are chrome of their
      // own size, judged each with its own.
      const size = el.closest(".nav") ? "nav" : el.closest(".beta-bar") ? "beta bar"
        : ["small", "big"].find((one) => el.classList.contains(one)) || "regular";
      const holder = el.parentElement?.closest("[class]");
      const key = el.classList.contains("cta") ? `the other ${size} buttons`
        : `the other buttons in .${holder ? holder.classList[0] : "page"}`;
      join(key, el, { height, type: style.fontSize, corners, weight: style.fontWeight });
    }
  }
  for (const [key, members] of groups) {
    if (members.length < 2) continue;
    // What most of them look like; each that does not is named.
    const counts = new Map();
    for (const one of members) {
      const said = JSON.stringify(one.looks);
      counts.set(said, (counts.get(said) || 0) + 1);
    }
    const usual = JSON.parse([...counts.entries()].sort((a, b) => b[1] - a[1])[0][0]);
    const like = members.find((one) => JSON.stringify(one.looks) === JSON.stringify(usual));
    for (const one of members) {
      const differs = Object.keys({ ...usual, ...one.looks })
        .filter((what) => usual[what] !== undefined && one.looks[what] !== undefined && usual[what] !== one.looks[what])
        .map((what) => `${what} ${one.looks[what]} where ${name(like.el)} has ${usual[what]}`);
      if (differs.length) findings.push([name(one.el), `differs from ${key}: ${differs.join(", ")}`]);
    }
  }
  return { controls: controls.length, findings };
}

/// Every declaration in the page's own stylesheets and style attributes
/// that is off the token scale (site.css :root defines it, and only rules
/// for :root may hold a literal). Runs in the page; returns
/// [[sheet, selector, declaration]].
function offScale() {
  const found = [];
  const colourProps = /^(color|background(-color|-image)?|border(-(top|right|bottom|left|block|inline)(-(start|end))?)?(-color)?|outline(-color)?|box-shadow|text-shadow|fill|stroke|accent-color|caret-color|text-decoration(-color)?|column-rule(-color)?)$/;
  // Colour words a style might use; the rest of CSS's names are as wrong.
  const named = /\b(white|black|red|green|blue|yellow|orange|purple|pink|gray|grey|silver|gold|navy|teal|maroon|olive|lime|aqua|fuchsia|brown|tan)\b/i;
  const literal = /#[0-9a-f]{3,8}\b|\b(rgba?|hsla?|hwb|lab|lch|oklab|oklch|color)\(/i;
  // A value with its tokens taken out: var(--x) and var(--x, fallback).
  const bare = (value) => {
    let out = value;
    for (let guard = 0; guard < 8 && /var\(/.test(out); guard += 1) out = out.replace(/var\([^()]*(\([^()]*\)[^()]*)*\)/g, " ");
    return out;
  };
  const judge = (sheet, selector, text) => {
    const root = /^:root\b/.test(selector.trim());
    for (const one of text.split(/;(?=\s*[-\w]+\s*:)/)) {
      const at = one.indexOf(":");
      if (at < 0) continue;
      const prop = one.slice(0, at).trim().toLowerCase();
      const value = one.slice(at + 1).replace(/!important/i, "").replace(/;\s*$/, "").trim();
      if (!prop || !value) continue;
      const said = `${prop}: ${value}`;
      if (prop.startsWith("--")) {
        // A token is made in :root and nowhere else.
        if (!root) found.push([sheet, selector, `${said} (a token made outside :root)`]);
        continue;
      }
      if (prop === "font-size" && !/^(var\(--t-[\w-]+\)|inherit)$/.test(value)) found.push([sheet, selector, said]);
      if (prop === "font" && /(^|[\s/])\d*\.?\d+(px|em|rem|pt|%)/.test(bare(value))) found.push([sheet, selector, said]);
      if (/radius$/.test(prop) && !value.split(/\s+\/?\s*/).every((part) => /^(var\(--(r-[\w-]+|radius|control-radius)\)|0(px)?|50%|inherit|\/)$/.test(part))) {
        found.push([sheet, selector, said]);
      }
      if (colourProps.test(prop) && (literal.test(bare(value)) || named.test(bare(value).replace(/url\([^)]*\)/g, "")))) {
        found.push([sheet, selector, said]);
      }
    }
  };
  // What is only printed is on paper's own scale, not the screen's: a step
  // booklet (web/steps.js, @media print) is set in points and millimetres,
  // black on white in either theme, as a set's booklet is (designreds: its 18
  // rules were 18 of a run's fails, none of them on any screen).
  const printOnly = (rule) => rule instanceof CSSMediaRule
    && [...rule.media].every((medium) => /^\s*print\b/i.test(medium));
  const walk = (sheet, rules) => {
    for (const rule of rules) {
      if (rule.style && rule.selectorText !== undefined) judge(sheet, rule.selectorText, rule.style.cssText);
      if (rule.cssRules && !(rule instanceof CSSKeyframesRule) && !printOnly(rule)) walk(sheet, rule.cssRules);
    }
  };
  for (const sheet of document.styleSheets) {
    let rules;
    try {
      rules = sheet.cssRules;
    } catch {
      continue; // another site's, which this cannot read
    }
    const name = sheet.href ? new URL(sheet.href).pathname : `<style> of ${location.pathname}`;
    // orangecheck's own, copied as it ships (tools/web/vendor_orangecheck.sh):
    // zero specificity, and its literals are its brand appearance alone,
    // which nothing here asks for.
    if (name === "/oc-button.css") continue;
    walk(name, rules);
  }
  for (const el of document.querySelectorAll("[style]")) {
    judge(`style="" of ${location.pathname}`, el.tagName.toLowerCase() + (el.id ? `#${el.id}` : ""), el.style.cssText);
  }
  return found;
}

/// Every visible h2 and h3 (inside [scope], or the page's outside its
/// dialogs) not drawn at its step of the scale: --t-h2 and --t-h3 as this
/// window resolves them. Runs in the page; returns [[heading, why]].
function headings(scope) {
  const where = scope ? document.querySelector(scope) : document;
  if (!where) return [];
  const step = (token) => {
    const probe = document.createElement("span");
    probe.style.fontSize = `var(${token})`;
    document.body.append(probe);
    const size = parseFloat(getComputedStyle(probe).fontSize);
    probe.remove();
    return size;
  };
  const want = { H2: step("--t-h2"), H3: step("--t-h3"), TITLE: step("--t-section") };
  const found = [];
  for (const el of where.querySelectorAll("h2, h3")) {
    if (!el.getClientRects().length || getComputedStyle(el).visibility === "hidden") continue;
    if (!scope && el.closest("dialog")) continue;
    const size = parseFloat(getComputedStyle(el).fontSize);
    // A landing page's section title (h2.title) is a step of its own,
    // --t-section (site356).
    const kind = el.tagName === "H2" && el.classList.contains("title") ? "TITLE" : el.tagName;
    if (Math.abs(size - want[kind]) > 0.25) {
      const words = el.textContent.trim().replace(/\s+/g, " ").slice(0, 32);
      const token = { H2: "--t-h2", H3: "--t-h3", TITLE: "--t-section" }[kind];
      found.push([`${el.tagName.toLowerCase()} "${words}"`, `${Math.round(size * 10) / 10} px, off the scale's ${token} (${Math.round(want[kind] * 10) / 10} px here)`]);
    }
  }
  return found;
}

/// Every button whose words do not fit inside it (sitewalk 12-10 #10: "Liste
/// de souhaits Brick Owl" was 191 px in a 186 px button, its words over its
/// padding to the edge): the words' own boxes, never an icon's or a finger's
/// room (a ::before wider than the button, touchfit2), against the button's
/// box less its padding. A menu not open, a dialog not open and words hidden
/// for a screen reader are not shown, so not judged. Runs in the page;
/// returns [what, why].
function labelFit(scope) {
  const found = [];
  const where = scope ? document.querySelector(scope) : document;
  for (const el of where ? where.querySelectorAll("button, a.cta, summary.cta, a.pill, summary.pill, input[type=submit]") : []) {
    if (!scope && el.closest("dialog")) continue;
    if (!el.getClientRects().length) continue;
    const style = getComputedStyle(el);
    if (style.visibility === "hidden" || Number(style.opacity) === 0) continue;
    const closed = el.closest("details:not([open])");
    if ((closed && el !== closed.querySelector(":scope > summary")) || el.closest("dialog:not([open])")) continue;
    const box = el.getBoundingClientRect();
    if (box.width <= 2 || box.height <= 2) continue;
    let left = Infinity;
    let right = -Infinity;
    const walker = document.createTreeWalker(el, NodeFilter.SHOW_TEXT);
    for (let node = walker.nextNode(); node; node = walker.nextNode()) {
      if (!/[\p{L}\p{N}]/u.test(node.textContent)) continue;
      // Words a screen reader alone is given sit in a 1 px box.
      let hidden = false;
      for (let up = node.parentElement; up && up !== el.parentElement; up = up.parentElement) {
        const at = up.getBoundingClientRect();
        if (at.width <= 2 || getComputedStyle(up).display === "none") { hidden = true; break; }
      }
      if (hidden) continue;
      const range = document.createRange();
      range.selectNodeContents(node);
      for (const one of range.getClientRects()) {
        if (one.width < 1) continue;
        left = Math.min(left, one.left);
        right = Math.max(right, one.right);
      }
    }
    if (right < left) continue;
    const inner = [box.left + parseFloat(style.borderLeftWidth) + parseFloat(style.paddingLeft),
      box.right - parseFloat(style.borderRightWidth) - parseFloat(style.paddingRight)];
    if (left < inner[0] - 1 || right > inner[1] + 1) {
      const words = (el.innerText || el.value || "").trim().replace(/\s+/g, " ").slice(0, 40);
      found.push([`${el.tagName.toLowerCase()}${el.classList.length ? `.${[...el.classList].join(".")}` : ""} "${words}"`,
        `its words are ${Math.round(right - left)} px in ${Math.round(inner[1] - inner[0])} px of button, past its padding`]);
    }
  }
  return found;
}

/// The ways into the studio each model's card shows (web/card.js goHtml):
/// {id: [words of each, in order]}, for every gallery card and home build
/// post with a model's id. Runs in the page.
function studioActs() {
  const acts = {};
  for (const card of document.querySelectorAll("article.model[data-id], article.post.build[data-id]")) {
    if (!/^[A-Za-z0-9]{10}$/.test(card.dataset.id || "") || !card.getClientRects().length) continue;
    acts[card.dataset.id] = [...card.querySelectorAll(":is(.go, .pick-go, .post-go) > [data-verb]")]
      .map((one) => `${one.dataset.verb}: ${one.textContent.trim()}`);
    // A short word for the studio ("Studio", foryougrid) is never its name.
    if ([...card.querySelectorAll("a, button")].some((one) => one.textContent.trim() === "Studio")) acts[card.dataset.id].push("Studio");
  }
  return acts;
}

/// A count of none said where a person reads it ("0 likes", "following
/// 0"). Runs in the page, on what is shown; returns the words found.
function zeroCounts() {
  const words = "likes?|views?|remix(es)?|built|builds?( finished)?|comments?|followers?|favourites?|saves?|photos?|votes?";
  const shown = document.body.innerText;
  return [...shown.matchAll(new RegExp(`(?<![\\d.,])0\\s+(${words})\\b|\\bfollowing\\s+0(?![\\d.,])`, "gi"))]
    .map((match) => match[0].replace(/\s+/g, " "));
}

/// What is wrong with the page's scrollers, as [what, why]: each one shown
/// (site.css "the scroller"), at its start and its end, then put back where
/// it was. Runs in the page.
async function scrollers() {
  const frames = () => new Promise((done) => requestAnimationFrame(() => requestAnimationFrame(() => requestAnimationFrame(done))));
  const named = (el) => Boolean(el?.getAttribute("aria-label") || el?.getAttribute("aria-labelledby"));
  const focusable = "a[href], button, input, select, textarea, summary, [tabindex]";
  // Previous and Next are shown to a mouse where the browser can tie them to the row.
  const pointer = matchMedia("(hover: hover) and (pointer: fine)").matches && CSS.supports("anchor-name: --a");
  const showing = (el) => getComputedStyle(el).display !== "none";
  const found = [];
  for (const el of document.querySelectorAll(".scroller, .tabs, .table, .code > pre")) {
    if (!el.getClientRects().length || el.closest("[aria-hidden='true']")) continue;
    const who = `${el.localName}${el.id ? `#${el.id}` : ""}.${[...el.classList].join(".")}`;
    const style = getComputedStyle(el);
    if (!named(el) && !named(el.closest("nav, [role=group], [role=region]"))) {
      found.push([who, "has no name: a role and aria-label, or a place in a named nav or group"]);
    }
    if (style.overscrollBehaviorX !== "contain") found.push([who, `lets a swipe past its end scroll the page (overscroll ${style.overscrollBehaviorX})`]);
    if (style.scrollbarWidth !== "thin") found.push([who, `has a ${style.scrollbarWidth} scrollbar, not a thin one`]);
    const row = el.matches(".scroller:not(.card), .tabs");
    if (row && style.scrollSnapType !== "x mandatory") found.push([who, `is a row that does not snap (${style.scrollSnapType})`]);
    const most = el.scrollWidth - el.clientWidth;
    if (most > 1 && el.tabIndex < 0 && !el.querySelector(focusable)) found.push([who, "overflows, and the keyboard cannot reach it"]);
    const go = row && el.matches(".scroller") ? [el.nextElementSibling, el.nextElementSibling?.nextElementSibling] : [];
    if (go.length && !go.every((button) => button?.matches(".scroller-go"))) found.push([who, "has no Previous and Next after it"]);
    const was = el.scrollLeft;
    for (const to of most > 1 ? [0, most] : [0]) {
      el.scrollTo({ left: to, behavior: "instant" });
      await frames();
      const at = el.scrollLeft;
      const want = [most > 1 && at > 1 && "start", most > 1 && at < most - 1 && "end"].filter(Boolean).join(" ");
      const where = most > 1 ? `scrolled to ${at > 1 ? "its end" : "its start"}` : "fitting";
      const more = el.getAttribute("data-more") || "";
      if (more !== want) found.push([who, `${where} says it has more at "${more}", not "${want}"`]);
      const mask = getComputedStyle(el).maskImage;
      const faded = Boolean(mask) && mask !== "none";
      if (faded !== Boolean(want)) found.push([who, `${where}: ${want ? `more at its ${want}, and no fade` : "an edge faded with nothing past it"}`]);
      if (!go.length || !go.every((button) => button?.matches(".scroller-go"))) continue;
      const box = el.getBoundingClientRect();
      const view = [box.left + parseFloat(style.scrollPaddingLeft), box.right - parseFloat(style.scrollPaddingRight)];
      for (const [button, has] of [[go[0], want.includes("start")], [go[1], want.includes("end")]]) {
        const words = button.getAttribute("aria-label");
        if (!pointer) {
          if (showing(button)) found.push([who, `"${words}" is shown to a finger, which swipes`]);
          continue;
        }
        if (showing(button) !== has) found.push([who, `${where}: "${words}" is ${has ? "hidden with more to go to" : "shown at its own end"}`]);
        if (!showing(button)) continue;
        const r = button.getBoundingClientRect();
        if (r.right > view[0] + 0.5 && r.left < view[1] - 0.5) found.push([who, `"${words}" is over what is in view`]);
        if (r.top < box.top - 1 || r.bottom > box.bottom + 1) found.push([who, `"${words}" is not beside the row (${Math.round(r.top - box.top)} px from its top)`]);
      }
    }
    el.scrollTo({ left: was, behavior: "instant" });
  }
  return found;
}

/// The header as a person reads it, left to right: the mark, what is shown
/// of the main nav, and Menu, each with where it is drawn. Your account
/// signed in, on a laptop or on Menu, is "avatar". Runs in the page; null
/// on a page with no site header.
function headerItems() {
  const bar = document.querySelector(".site-head .bar");
  if (!bar) return null;
  const shown = (el) => el.getClientRects().length > 0 && el.getBoundingClientRect().width > 2
    && getComputedStyle(el).visibility !== "hidden";
  const style = getComputedStyle(bar);
  const edge = bar.getBoundingClientRect().right - parseFloat(style.paddingRight);
  const items = [...bar.querySelectorAll(":scope > .mark, :scope > .nav > a, :scope > .nav > .account-menu, :scope > .menu")]
    .filter(shown).map((el) => {
      const box = el.getBoundingClientRect();
      const avatar = el.matches(".account-menu") || Boolean(el.querySelector(":scope > summary.account-btn"));
      return { word: avatar ? "avatar" : el.matches(".menu") ? "Menu" : el.textContent.trim(), left: box.left, right: box.right };
    });
  return { items, edge, screen: document.documentElement.clientWidth };
}

/// What is wrong with the header's order on this page, as [what, why].
async function headerOrder(page, signedIn) {
  const said = await page.evaluate(headerItems);
  if (!said) return [];
  const wide = page.viewportSize().width >= 900;
  const account = signedIn ? "avatar" : wide ? "Sign in" : "Menu";
  // The studio's one name (onecta, 2026-12-06; web/_shell.html).
  const want = wide ? ["Brickworks", "Gallery", "Talk", "Challenges", "Docs", "Open the studio", account]
    : ["Brickworks", "Open the studio", account];
  const words = said.items.map((one) => one.word);
  const findings = [];
  if (words.join(" | ") !== want.join(" | ")) findings.push(["the header", `reads ${words.join(", ")}, not ${want.join(", ")}`]);
  // As written is as drawn: each to the right of the one before it, and
  // the last at the far right, nothing after it.
  const crossed = said.items.findIndex((one, i) => i > 0 && one.left < said.items[i - 1].right);
  if (crossed > 0) findings.push(["the header", `draws ${words[crossed]} left of ${words[crossed - 1]}`]);
  const last = said.items.at(-1);
  if (last && said.edge - last.right > 1) {
    findings.push(["the header", `ends with ${last.word} ${Math.round(said.edge - last.right)} px short of its right edge`]);
  }
  return findings;
}

/// What is wrong with where the header ends, as [what, why]: its last
/// item keeps the page's gutter (.wrap's 16 px) from the screen's right
/// edge. On a phone at 320, 360 and 390 px as well as the width visited,
/// the page made that width and then put back: at 390 signed out the
/// mark, Open the app and Menu ran Menu 8 px from the edge (2026-10-23).
const GUTTER = 16;
const PHONES = [320, 360, 390];

/// What is wrong with the page's width, as [what, why]: its main
/// container's edges are the header's (site.css .wrap, one width for every
/// page). Run in the page.
/// A shelf of the gallery (web/gallery.html and its copies): its h1 its
/// tab's name, or the Gallery's on the models' tabs (sitefixB).
function shelfHead() {
  const h1 = document.getElementById("gallery-h");
  const tab = document.querySelector('#tabs [aria-current="page"]');
  if (!h1 || !tab) return [];
  // The models' tabs are the Gallery's: the header's own word for it.
  const models = ["top", "new", "following"].includes(tab.dataset.tab);
  const want = (models ? document.querySelector('header a[href$="/gallery"]') : tab)?.textContent.trim() || "";
  const said = h1.textContent.trim();
  return said === want ? [] : [["the shelf's h1", `says "${said}", not "${want}" (its tab ${tab.dataset.tab})`]];
}

/// Each card's Have and Want (web/card.js haveHtml): its word shown and
/// whole, and the button whole, at this width (sitefixB).
function cardWords() {
  const found = [];
  for (const button of document.querySelectorAll(".model .keep.have > :is(.have-it, .want-it)")) {
    if (!button.getClientRects().length) continue;
    const word = button.querySelector(".word");
    const shown = word && getComputedStyle(word).display !== "none" ? word.textContent.trim() : "";
    const name = button.getAttribute("aria-label") || button.className;
    if (!shown) found.push([name, "shows no word, only its icon"]);
    else if (word.scrollWidth > word.clientWidth + 1 || button.scrollWidth > button.clientWidth + 1) {
      found.push([name, `"${shown}" is cut (${word.scrollWidth} px in ${word.clientWidth})`]);
    }
    if (found.length >= 3) break;
  }
  return found;
}

/// A set's page (api/_sets.js setPage): one name for each place its side's
/// links and buttons go, never one word for two of them (uxaudit9 #8: our
/// steps' "Instructions" over the LEGO Group's "Building instructions",
/// in German "Bauanleitung" over "Bauanleitungen"). Each shown act of the
/// side (its ways in, its keep bar) is a place (its href, or its kind), the
/// instructions line one place with its heading and its links; two places
/// sharing a word of five letters or more (lowered, accents off, a plural
/// ending off) is the fault. The modeller's line is prose, not an act. Run in
/// the page; returns [what, why].
function setLabels() {
  const side = document.querySelector(".set-page .side");
  if (!side) return [["the set's page", "has no side"]];
  const shown = (el) => el.getClientRects().length > 0 && getComputedStyle(el).visibility !== "hidden";
  const words = (text) => String(text).normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase()
    .split(/[^a-z0-9ß]+/).map((w) => w.replace(/(en|es|s)$/, "")).filter((w) => w.length >= 5);
  const said = (el) => {
    const copy = el.cloneNode(true);
    copy.querySelectorAll(".visually-hidden").forEach((hidden) => hidden.remove());
    return copy.textContent.replace(/\s+/g, " ").trim();
  };
  const places = new Map();
  const line = side.querySelector(".set-instructions");
  if (line && shown(line)) places.set("the LEGO Group's instructions", [said(line)]);
  for (const el of side.querySelectorAll(":is(.actions, .keep-bar) :is(a, button)")) {
    if (!shown(el)) continue;
    const where = el.getAttribute("href") || el.dataset.tab || el.className || el.tagName;
    if (!places.has(where)) places.set(where, []);
    places.get(where).push(said(el));
  }
  const found = [];
  const all = [...places.entries()].map(([where, labels]) => [where, labels.join(" / "), new Set(labels.flatMap(words))]);
  for (let i = 0; i < all.length; i++) {
    for (let j = i + 1; j < all.length; j++) {
      const both = [...all[i][2]].filter((w) => all[j][2].has(w));
      if (both.length) found.push(["two places", `"${all[i][1]}" (${all[i][0]}) and "${all[j][1]}" (${all[j][0]}) share "${both.join(", ")}"`]);
    }
  }
  if (!found.length) console.log(`set labels: ${all.map(([, label]) => `"${label}"`).join(", ")}`);
  return found;
}

function pageEdges() {
  const drawn = (el) => el.getBoundingClientRect().width > 0 && el.getBoundingClientRect().height > 0;
  const head = document.querySelector(".site-head > .wrap");
  // The page's container: the .wrap round <main> (the docs' .docs-layout,
  // with its contents beside main), else the first drawn in it.
  const main = document.querySelector("main")?.closest(".wrap") || [...document.querySelectorAll("main .wrap")].find(drawn);
  if (!head || !main || !drawn(head)) return [];
  const [h, m] = [head.getBoundingClientRect(), main.getBoundingClientRect()];
  if (Math.abs(h.left - m.left) <= 1 && Math.abs(h.right - m.right) <= 1) return [];
  return [["the page", `is ${Math.round(m.left)} to ${Math.round(m.right)} px wide (main .${String(main.className).trim().split(/\s+/).join(".")}), `
    + `not the header's and the gallery's ${Math.round(h.left)} to ${Math.round(h.right)}`]];
}
async function headerGutter(page) {
  const { width, height } = page.viewportSize();
  const widths = width < 600 ? [...new Set([...PHONES, width])] : [width];
  const findings = [];
  for (const one of widths) {
    if (one !== page.viewportSize().width) await page.setViewportSize({ width: one, height });
    const said = await page.evaluate(headerItems);
    const last = said?.items.at(-1);
    if (last && said.screen - last.right < GUTTER - 0.5) {
      findings.push(["the header", `ends with ${last.word} ${Math.round(said.screen - last.right)} px from the right edge at ${one} px, inside the page's ${GUTTER} px gutter`]);
    }
  }
  if (page.viewportSize().width !== width) await page.setViewportSize({ width, height });
  return findings;
}

// --- run ---------------------------------------------------------------------

console.log(`design flow: ${remote || `${root} (its web/ and api/, served here)`}`);
const PAGES = sitePages({ remote });
if (remote) remoteDb = await onDeployment(PAGES, remote, headers);

const browser = await launch({ signedOut: true });
const errors = [];
let states = 0;
let controls = 0;
// Each declaration off the token scale, once however many pages have it:
// "sheet | selector | declaration" -> the first page it was seen on.
const offScaleSeen = new Map();

async function judge(page, label, what, scope, file, more = []) {
  states += 1;
  const where = `${label} ${what}`;
  if (/\(missing\)$/.test(what)) {
    fail(where, "was not there to open");
    return;
  }
  const said = await page.evaluate(audit, scope);
  controls += said.controls;
  said.findings.push(...more, ...await page.evaluate(headings, scope));
  // On a phone, with whatever was opened open: nothing sideways, and every
  // button's words inside it.
  if (page.viewportSize().width < 600) {
    if (await page.evaluate(() => document.documentElement.scrollWidth > document.documentElement.clientWidth + 1)) {
      said.findings.push(["the page", "scrolls sideways at 390 px"]);
    }
    said.findings.push(...await page.evaluate(labelFit, scope));
  }
  if (!scope) {
    // One yellow button a screen (onecta, tools/web/yellows.mjs): the page
    // scrolled a screen at a time, each read as drawn. The owner's console
    // (/admin) is a desk of tools, each card its own act (its switches' Turn
    // it on side by side), not a page a visitor is shown the way in on; the
    // component kit (/_kit, never deployed) shows each button side by side.
    if (!/^\/(admin|_kit)\b/.test(new URL(page.url()).pathname)) {
      const { worst } = await yellowScreens(page);
      if (worst.names.length > 1) said.findings.push(["the page", `shows ${worst.names.length} yellow buttons on one screen (at ${worst.at} px): ${worst.names.join(", ")}`]);
    }
    said.findings.push(...await page.evaluate(scrollers));
    for (const words of await page.evaluate(zeroCounts)) said.findings.push(["the page", `shows a count of none: "${words}"`]);
    for (const [sheet, selector, declaration] of await page.evaluate(offScale)) {
      const key = `${sheet} | ${selector} | ${declaration}`;
      if (!offScaleSeen.has(key)) offScaleSeen.set(key, where);
    }
  }
  for (const [control, why] of said.findings) fail(where, `${control}: ${why}`);
  if (!said.findings.length) {
    passed += 1;
    console.log(`  ok    ${where}: ${said.controls} control${said.controls === 1 ? "" : "s"}`);
  }
  if (out) {
    await page.screenshot({ path: path.join(out, file), fullPage: !scope, timeout: 60000 })
      .catch((trouble) => console.log(`  --    no picture ${file}: ${String(trouble).split("\n")[0]}`));
  }
}

/// The tabs of an object's page (api/_tabs.js, web/tabs.js) shown but not
/// chosen as it opened, by key, in their order; none on other pages.
const otherTabs = (page) => page.evaluate(() => [...document.querySelectorAll('#page-tabs[role="tablist"] [role="tab"]')]
  .filter((tab) => !tab.hidden && tab.getAttribute("aria-selected") !== "true"
    && document.getElementById(tab.getAttribute("aria-controls") || ""))
  .map((tab) => tab.dataset.tab));

/// [key]'s tab pressed (with none, the first shown), as a person presses
/// it: whether it was chosen and its panel shows.
async function chooseTab(page, key) {
  const tab = key ? `#page-tabs [role="tab"][data-tab="${key}"]` : '#page-tabs [role="tab"]:not([hidden])';
  if (!(await page.$(tab))) return false;
  await page.click(tab, { timeout: 10000 }).catch(() => null);
  return page.waitForFunction((at) => {
    const one = document.querySelector(at);
    const panel = document.getElementById(one?.getAttribute("aria-controls") || "");
    return one?.getAttribute("aria-selected") === "true" && Boolean(panel) && !panel.hidden;
  }, tab, { timeout: 5000 }).then(() => true, () => false);
}

try {
  for (const one of PAGES) {
    if ((only && !only.includes(one.name)) || one.skip || (remote && one.local)) continue;
    for (const signedIn of one.signedInOnly ? [true] : [false, true]) {
      for (const width of widths) {
        for (const theme of themes) {
          const who = signedIn ? "in" : "out";
          const label = `${one.name} ${width} ${theme} ${who}`;
          const stem = `${one.name}_${width}_${theme}_${who}`;
          const context = await visit(browser, one, { width, theme, signedIn, web, api, remote, headers, remoteDb });
          const page = await context.newPage();
          page.on("pageerror", (e) => errors.push(`${label}: ${String(e).slice(0, 200)}`));
          page.on("console", (m) => {
            if (m.type() === "error" && /Content Security Policy|Refused|SyntaxError|TypeError/.test(m.text())) {
              errors.push(`${label}: ${m.text().slice(0, 200)}`);
            }
          });
          try {
            await page.goto(base + one.path, { waitUntil: "load", timeout: 60000 });
            if (one.ready && !(await one.ready(page, { width, signedIn }))) fail(label, "did not finish drawing");
            await page.waitForTimeout(300);
            if (!one.dialogOnly) {
              await judge(page, label, "page", null, `${stem}.png`, [...await headerOrder(page, signedIn), ...await headerGutter(page),
                ...await page.evaluate(pageEdges), ...await page.evaluate(shelfHead), ...await page.evaluate(cardWords)]);
              // Each other tab of an object's page, pressed: the page as it
              // then shows, its picture whole; then the first tab again, for
              // the dialogs.
              for (const key of await otherTabs(page)) {
                const shown = await chooseTab(page, key);
                await judge(page, label, shown ? `${key} tab` : `${key} tab (missing)`, null, `${stem}_tab-${key}.png`);
              }
              await chooseTab(page, null);
            }
            // A state that does not last is judged as it is shown.
            const now = (what, scope) => judge(page, label, what, scope, `${stem}_${what.replace(/\W+/g, "-")}.png`);
            for (const [what, scope] of one.open ? await one.open(page, { width, signedIn, judge: now }) : []) {
              await page.waitForTimeout(200);
              await judge(page, label, what, scope, `${stem}_${what.replace(/\W+/g, "-")}.png`);
            }
          } catch (trouble) {
            fail(label, `could not be visited: ${String(trouble).split("\n")[0]}`);
          } finally {
            await context.close();
          }
        }
      }
    }
  }
  // Each page with a copy, in German, French and Spanish on a phone: every
  // button's words inside it (labelFit), each tab of an object's page
  // chosen (sitewalk 12-10 #10: French and Spanish buy labels ran past
  // their buttons at 390; English fit). A page with a copy is one of
  // web/<code>/ (tools/site_lang.py) or one the server makes in each
  // language (/m/, /u/, /c/, /library/).
  // --only=langs alone: every page; with page names beside it, those.
  const named = only ? only.filter((name) => !["langs", "cards", "setlabels"].includes(name)) : [];
  if (widths.some((width) => width < 600) && (!only || only.includes("langs"))) {
    for (const code of ["de", "fr", "es"]) {
      for (const one of PAGES) {
        if (one.skip || one.dialogOnly || one.signedInOnly || (remote && one.local) || (named.length && !named.includes(one.name))) continue;
        const [where, query = ""] = one.path.split("?");
        const copied = /^\/(m|u|c|library)\//.test(where)
          || existsSync(path.join(web, code, `${where === "/" ? "index" : where.slice(1)}.html`));
        if (!copied) continue;
        const label = `${one.name} 390 ${code}`;
        const context = await visit(browser, one, { width: 390, theme: themes[0], signedIn: false, web, api, remote, headers, remoteDb });
        const page = await context.newPage();
        try {
          await page.goto(`${base}/${code}${where === "/" ? "" : where}${query ? `?${query}` : ""}`, { waitUntil: "load", timeout: 60000 });
          if (one.ready && !(await one.ready(page, { width: 390, signedIn: false }))) fail(label, "did not finish drawing");
          await page.waitForTimeout(300);
          const states = [["page", null]];
          for (const key of await otherTabs(page)) states.push([`${key} tab`, key]);
          for (const [what, key] of states) {
            if (key && !(await chooseTab(page, key))) { fail(`${label} ${what}`, "was not there to open"); continue; }
            const found = await page.evaluate(labelFit, null);
            for (const [control, why] of found) fail(`${label} ${what}`, `${control}: ${why}`);
            if (!found.length) {
              passed += 1;
              console.log(`  ok    ${label} ${what}: every button's words inside it`);
            }
            if (out && (found.length || key === "parts")) {
              await page.screenshot({ path: path.join(out, `fit_${one.name}_390_${code}${key ? `_tab-${key}` : ""}.png`), fullPage: true, timeout: 60000 })
                .catch(() => null);
            }
          }
        } catch (trouble) {
          fail(label, `could not be visited: ${String(trouble).split("\n")[0]}`);
        } finally {
          await context.close();
        }
      }
    }
  }
  // One model's card offers one set of ways into the studio wherever it is
  // (sitewalk 12-10 #7, web/card.js goHtml): the home's feed, the gallery,
  // its builder's profile and a model page's More by, each card's Build it
  // and Open in the studio the same, never "Studio" alone.
  if (!only || only.includes("cards")) {
    const seen = new Map();
    for (const [name, where] of [["home", "/"], ["gallery", "/gallery"], ["profile", `/u/${stand.HANDLE}`], ["more by", `/m/${stand.MODEL_ID}`]]) {
      const one = PAGES.find((page) => page.path === where) || { name, path: where };
      if (remote && one.local) continue;
      const context = await visit(browser, one, { width: 1280, theme: themes[0], signedIn: false, web, api, remote, headers, remoteDb });
      const page = await context.newPage();
      try {
        await page.goto(base + where, { waitUntil: "load", timeout: 60000 });
        if (one.ready) await one.ready(page, { width: 1280, signedIn: false });
        await page.waitForTimeout(800);
        for (const [id, acts] of Object.entries(await page.evaluate(studioActs))) {
          if (!seen.has(id)) seen.set(id, []);
          seen.get(id).push([name, acts.join(", ") || "none"]);
        }
      } catch (trouble) {
        fail(`cards ${name}`, `could not be visited: ${String(trouble).split("\n")[0]}`);
      } finally {
        await context.close();
      }
    }
    const across = [...seen.entries()].filter(([, places]) => new Set(places.map(([name]) => name)).size >= 2);
    for (const [id, places] of seen) {
      const sets = new Set(places.map(([, acts]) => acts));
      const bad = places.filter(([, acts]) => acts === "none" || /Studio(,|$)/.test(acts));
      if (sets.size > 1 || bad.length) fail(`cards ${id}`, `its ways into the studio differ: ${places.map(([name, acts]) => `${name}: ${acts}`).join("; ")}`);
    }
    if (!across.length) fail("cards", "no model's card was on two of home, gallery, profile and More by to compare");
    else {
      passed += 1;
      console.log(`  ok    cards: ${across.length} models on two or more of home, gallery, profile and More by, each with one set of ways into the studio`);
    }
  }
  // A set's page names each place it goes once (setLabels, uxaudit9 #8): a
  // set LDraw modelled (Build it and its steps beside the LEGO Group's
  // instructions), where uxaudit9 met it: 1280 and 390 in English, German,
  // French and Spanish at 1024.
  if (!only || only.includes("setlabels")) {
    const SET = "/library/set/6080-1";
    for (const [width, lang] of [[1280, "en"], [390, "en"], [1024, "de"], [1024, "fr"], [1024, "es"]]) {
      const label = `set labels ${width} ${lang}`;
      const one = { name: "set", path: SET };
      const context = await visit(browser, one, { width, theme: themes[0], signedIn: false, web, api, remote, headers, remoteDb });
      const page = await context.newPage();
      page.on("console", (m) => { if (m.text().startsWith("set labels:")) console.log(`        ${m.text()}`); });
      try {
        await page.goto(`${base}${lang === "en" ? "" : `/${lang}`}${SET}`, { waitUntil: "load", timeout: 60000 });
        await page.waitForTimeout(400);
        const found = await page.evaluate(setLabels);
        if (out) await page.locator(".set-page .side").screenshot({ path: path.join(out, `setlabels_${width}_${lang}.png`) }).catch(() => null);
        for (const [what, why] of found) fail(label, `${what}: ${why}`);
        if (!found.length) {
          passed += 1;
          console.log(`  ok    ${label}: one name for each place its side goes`);
        }
      } catch (trouble) {
        fail(label, `could not be visited: ${String(trouble).split("\n")[0]}`);
      } finally {
        await context.close();
      }
    }
  }
} finally {
  await browser.close();
}
for (const error of errors) fail("script", error);
// And every page laid out as one site (tools/web/layout_audit.mjs, listkit):
// the release's [design] runs both. Its own pages, at this run's widths,
// in the first theme (a layout is the same in both).
if (!args["no-layout"]) {
  const layoutArgs = [path.join(here, "layout_audit.mjs"), `--root=${root}`, `--widths=${widths.join(",")}`, `--themes=${themes[0]}`,
    ...(remote ? [`--url=${remote}`] : []), ...(only ? [`--only=${only.join(",")}`] : []), ...(out ? [`--out=${path.join(out, "layout")}`] : [])];
  console.log("\nlayout audit (tools/web/layout_audit.mjs):");
  const ran = spawnSync(process.execPath, layoutArgs, { stdio: ["ignore", "pipe", "inherit"], encoding: "utf8", maxBuffer: 64 << 20 });
  const lines = String(ran.stdout || "").split("\n");
  for (const line of lines) if (line) console.log(`  ${line}`);
  if (ran.status === 0) passed += 1;
  else fail("layout", `layout_audit.mjs failed (${lines.filter((line) => /^\s*FAIL/.test(line)).length} pages off the pattern)`);
}
// Off the scale: one failure a rule, named with its stylesheet.
for (const [key, where] of offScaleSeen) fail("style", `${key}: off the token scale (first on ${where})`);
if (!offScaleSeen.size && states) console.log("  ok    style: every font size, corner and colour on the token scale");
// A check is a page or a dialog judged.
console.log(`\ndesign flow: ${states} pages and dialogs, ${controls} controls; ${passed} checks passed, ${failed} failed`);
if (failed) {
  const common = new Map();
  for (const line of failures) {
    const key = line.replace(/^\S+ \d+ \w+ \w+ [^:]*: /, "");
    common.set(key, (common.get(key) || 0) + 1);
  }
  console.log("the most common:");
  for (const [what, n] of [...common.entries()].sort((a, b) => b[1] - a[1]).slice(0, 15)) console.log(`  ${n} x ${what}`);
}
if (!controls) {
  console.log("design flow: no control was judged");
  process.exit(1);
}
process.exit(failed ? 1 : 0);
