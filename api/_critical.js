// The first screen's CSS in the page itself (seo2, 2026-12-10): a page that
// names the site's stylesheets (site.css 228 KB, directory.css 100 KB,
// view3d.css 15 KB) waited for all of them before it drew anything, the
// first ~0.8-1.2 s of a phone's slow 4G (Lighthouse's render-blocking
// requests). Each page now carries, in one <style data-critical> where its
// first stylesheet was named, the rules of those sheets that could draw
// something it has, and names the sheets themselves as media="print"
// data-later, which no browser waits for; web/theme.js, the plain script
// every page runs before its stylesheets are named, turns each to "all" as
// it loads, in the place it was named, so the cascade is what it was. A
// <noscript> names them plainly for a browser without scripts.
//
// Which rules: no browser here, so a rule is kept when, for one of its
// selectors, every class, id, element and attribute name it asks for is one
// the page has (its HTML's elements, attributes, classes and ids) or one its
// own scripts say (every word of each script the page names and of all it
// imports): what the scripts draw after the page arrives (the gallery's
// cards, a sheet, the header's menu) is drawn styled, whether or not the
// whole sheet has come yet, so nothing moves when it does. A state the page
// is in (:hover, :checked, [aria-expanded=true]) and what :not(), :is(),
// :where() and :has() hold are never asked for: kept if the rest is had.
// @font-face, @property and @keyframes are kept whole; @page and print's
// own rules wait for the sheet. More is kept than the first screen needs,
// never less than what it has.
//
// Pure: the sheets' and scripts' texts come from the caller (readers), so
// tools/web/critical_css.mjs uses it on the site put together, and
// api/share.js on the model and set pages it makes, from the files
// tools/package_api.sh puts beside the function. tests/test_critical_css.py
// drives it.

import { existsSync, readFileSync } from "node:fs";

/// A stylesheet as rules: [{selector, text}] for a style rule (or an at-rule
/// kept whole: {at, text}), [{at, prelude, rules}] for a block of rules
/// (@media, @supports, @container, @layer). Comments are left out.
export function parseCss(css) {
  const text = String(css || "");
  let at = 0;
  const skipComment = () => {
    if (text.startsWith("/*", at)) {
      const end = text.indexOf("*/", at + 2);
      at = end < 0 ? text.length : end + 2;
      return true;
    }
    return false;
  };
  // From [at] to the brace that closes the one just opened, strings and
  // comments minded: the block's inside.
  const block = () => {
    let depth = 1;
    const start = at;
    while (at < text.length && depth > 0) {
      const c = text[at];
      if (c === '"' || c === "'") {
        at = stringEnd(text, at);
        continue;
      }
      if (c === "/" && skipComment()) continue;
      if (c === "{") depth += 1;
      else if (c === "}") depth -= 1;
      at += 1;
    }
    return text.slice(start, at - 1);
  };
  const rules = (until) => {
    const found = [];
    let prelude = "";
    while (at < text.length) {
      const c = text[at];
      if (c === "/" && skipComment()) continue;
      if (c === '"' || c === "'") {
        const end = stringEnd(text, at);
        prelude += text.slice(at, end);
        at = end;
        continue;
      }
      if (c === "}" && until) {
        at += 1;
        return found;
      }
      if (c === ";" && prelude.trim().startsWith("@")) {
        found.push({ at: atName(prelude), text: `${prelude.trim()};` });
        prelude = "";
        at += 1;
        continue;
      }
      if (c === "{") {
        at += 1;
        const head = prelude.trim().replace(/\s+/g, " ");
        prelude = "";
        if (/^@(media|supports|container|layer|document)\b/i.test(head)) {
          found.push({ at: atName(head), prelude: head, rules: rules(true) });
        } else {
          const inside = block();
          if (head.startsWith("@")) found.push({ at: atName(head), text: `${head}{${inside.trim()}}` });
          else found.push({ selector: head, text: `${head}{${inside.trim()}}` });
        }
        continue;
      }
      prelude += c;
      at += 1;
    }
    return found;
  };
  return rules(false);
}

const atName = (prelude) => (/^@([a-z-]+)/i.exec(prelude.trim()) || ["", ""])[1].toLowerCase();

/// Where the string starting at [from] (its quote) ends, past its closing quote.
function stringEnd(text, from) {
  const quote = text[from];
  let at = from + 1;
  while (at < text.length && text[at] !== quote) at += text[at] === "\\" ? 2 : 1;
  return at + 1;
}

/// [list] split at its commas, not those inside brackets, parentheses or quotes.
function splitTop(list) {
  const parts = [];
  let depth = 0;
  let start = 0;
  for (let at = 0; at < list.length; at += 1) {
    const c = list[at];
    if (c === '"' || c === "'") {
      at = stringEnd(list, at) - 1;
      continue;
    }
    if (c === "(" || c === "[") depth += 1;
    else if (c === ")" || c === "]") depth -= 1;
    else if (c === "," && depth === 0) {
      parts.push(list.slice(start, at));
      start = at + 1;
    }
  }
  parts.push(list.slice(start));
  return parts.map((one) => one.trim()).filter(Boolean);
}

/// What one selector asks a page to have: {names} (classes, ids,
/// attributes and elements it names, each as the page would say it), the
/// insides of :not(), :is(), :where(), :has() and the like, its states and
/// pseudo-elements left out.
export function askedBy(selector) {
  let rest = String(selector);
  const names = [];
  // Attributes first: their values may hold dots and hashes.
  rest = rest.replace(/\[\s*([-\w]+)(?:[^\]"']|"[^"]*"|'[^']*')*\]/g, (all, name) => {
    names.push(name.toLowerCase());
    return " ";
  });
  // A functional pseudo-class, its parentheses and all, innermost first.
  for (let guard = 0; guard < 20 && /:{1,2}[-\w]+\(/.test(rest); guard += 1) {
    rest = rest.replace(/:{1,2}[-\w]+\([^()]*\)/g, " ");
  }
  rest = rest.replace(/:{1,2}[-\w]+/g, " ");
  rest = rest.replace(/\.((?:[-\w]|\\.)+)/g, (all, name) => {
    names.push(name.replace(/\\(.)/g, "$1"));
    return " ";
  });
  rest = rest.replace(/#((?:[-\w]|\\.)+)/g, (all, name) => {
    names.push(name.replace(/\\(.)/g, "$1"));
    return " ";
  });
  for (const tag of rest.match(/[a-zA-Z][-\w]*/g) || []) names.push(tag.toLowerCase());
  return names;
}

/// Whether a style rule's selector could draw something on a page that has
/// [has] (a Set of names): one of its selectors asks for nothing it lacks.
export function wanted(selector, has) {
  return splitTop(selector).some((one) => askedBy(one).every((name) => has.has(name) || madeHas(has, name)));
}

// Each Set of names' templates (scriptWords: "scroller-*", "*-open"), once.
const templates = new WeakMap();
/// Whether a template [has] holds can make [name].
function madeHas(has, name) {
  if (!templates.has(has)) {
    const made = [...has].filter((one) => one.length > 2 && (one.endsWith("*") || one.startsWith("*")));
    templates.set(has, { starts: made.filter((one) => one.endsWith("*")).map((one) => one.slice(0, -1)),
      ends: made.filter((one) => one.startsWith("*")).map((one) => one.slice(1)) });
  }
  const { starts, ends } = templates.get(has);
  return starts.some((start) => name.startsWith(start)) || ends.some((end) => name.endsWith(end));
}

/// The rules of [rules] (parseCss) a page with [has] could be drawn with,
/// as CSS: blocks kept with what they keep, @page and print's own blocks
/// left to the sheet.
export function keptCss(rules, has) {
  const out = [];
  for (const rule of rules) {
    if (rule.rules) {
      if (rule.at === "media" && /^@media\s+print\b/i.test(rule.prelude)) continue;
      const inside = keptCss(rule.rules, has);
      if (inside) out.push(`${rule.prelude}{${inside}}`);
    } else if (rule.selector !== undefined) {
      if (wanted(rule.selector, has)) out.push(rule.text);
    } else if (["font-face", "property", "keyframes", "-webkit-keyframes", "charset", "layer", "counter-style"].includes(rule.at)) {
      out.push(rule.text);
    }
  }
  return out.join("\n");
}

/// Every name a page's HTML has: its elements, attribute names, classes
/// and ids.
export function htmlNames(html) {
  const names = new Set();
  for (const tag of String(html).matchAll(/<([a-zA-Z][-\w]*)((?:[^>"']|"[^"]*"|'[^']*')*)>/g)) {
    names.add(tag[1].toLowerCase());
    for (const attr of tag[2].matchAll(/([^\s"'=/>]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+)))?/g)) {
      const name = attr[1].toLowerCase();
      names.add(name);
      if (name === "class" || name === "id") {
        for (const one of String(attr[2] ?? attr[3] ?? attr[4] ?? "").split(/\s+/)) if (one) names.add(one);
      }
    }
  }
  return names;
}

/// Every word a script says in its strings (the markup it writes, the
/// classes it sets, the elements it makes), lower-case and as written; its
/// comments and its own names left out. A template's ${…} is read whole.
export function scriptWords(source) {
  const text = String(source);
  const words = new Set();
  const take = (said) => {
    for (const word of said.match(/[A-Za-z_][-\w]*/g) || []) {
      words.add(word);
      words.add(word.toLowerCase());
    }
    // A name made in a template, `scroller-${way}`: every name it can
    // begin with ("scroller-*") or end with ("*-open"), as a name had.
    for (const [, start] of said.matchAll(/([A-Za-z_][-\w]*[-_])\$\{/g)) words.add(`${start}*`);
    for (const [, end] of said.matchAll(/\}([-_][-\w]*[A-Za-z0-9])/g)) words.add(`*${end}`);
  };
  for (let at = 0; at < text.length; at += 1) {
    const c = text[at];
    if (c === "/" && text[at + 1] === "/") {
      const end = text.indexOf("\n", at);
      at = end < 0 ? text.length : end;
    } else if (c === "/" && text[at + 1] === "*") {
      const end = text.indexOf("*/", at + 2);
      at = end < 0 ? text.length : end + 1;
    } else if (c === '"' || c === "'" || c === "`") {
      const end = stringEnd(text, at);
      take(text.slice(at + 1, end - 1));
      at = end - 1;
    }
  }
  // An attribute a script sets by its dataset name, root.dataset.betabar =
  // "held": the page then has data-betabar. web/theme.js holds the beta bar's
  // room so, before anything is drawn; its rule left to the sheet, the
  // gallery's first screen moved down 32 px when the sheet came, then up
  // again when the bar was not shown (seo2).
  for (const [, name] of text.matchAll(/\bdataset\.([A-Za-z_$][\w$]*)/g)) {
    words.add(`data-${name.replace(/[A-Z]/g, (c) => `-${c.toLowerCase()}`)}`);
  }
  return words;
}

// A module's static imports (import ... from "/x.js", export ... from "./x.js"),
// as tools/site.py module_graph reads them.
const IMPORTS = /(?:^|[;\n}])\s*(?:import|export)\s+(?:[^'"()]*?\s+from\s+)?["'](\.?\/[\w./-]+\.js)["']/g;

/// The scripts [src] imports, as addresses of the site.
export function importsOf(src, source) {
  const base = src.slice(0, src.lastIndexOf("/"));
  return [...String(source).matchAll(IMPORTS)].map((m) => (m[1].startsWith("./") ? `${base}/${m[1].slice(2)}` : m[1]));
}

/// Every script [srcs] names and all they import, each once: [src, ...].
export function scriptsOf(srcs, importsOfSrc) {
  const seen = new Set();
  const todo = [...srcs];
  while (todo.length) {
    const one = todo.shift();
    if (seen.has(one)) continue;
    seen.add(one);
    todo.push(...(importsOfSrc(one) || []));
  }
  return [...seen];
}

const LINK = /<link\s+rel="stylesheet"\s+href="(\/[\w.-]+\.css)"\s*>/g;
const SCRIPT = /<script\b[^>]*\ssrc="(\/[\w./-]+\.js)"/g;

/// [html] drawn first by its own CSS: the rules of each stylesheet it names
/// (sheet(href): its text, or null for one not to touch) that it could be
/// drawn with, in one <style data-critical> where the first was named, and
/// each named media="print" data-later in its own place (web/theme.js makes
/// it "all" as it loads), with a <noscript> naming them plainly. [words]
/// (src): the words of a script of the site and every script it imports
/// (a Set), or null where it is not known. A page already drawn so, or one
/// that names none of the sheets, is [html] as it is.
/// The page's first-screen picture (its first <img fetchpriority="high">,
/// or the <picture> it is in) asked for before the CSS inline: that CSS is
/// 15-21 KB of brotli in the <head>, so a phone on slow 4G read the <img>
/// a round trip or two later, and the set page's LCP came 0.6 s later than
/// with the sheets blocking (Lighthouse, seo2). A <picture>'s each source
/// is asked for where its media holds, and the <img> where none of theirs
/// does; "" for a page with no such picture.
export function firstPicture(page) {
  const body = String(page).slice(Math.max(0, String(page).indexOf("<body")));
  const img = /<img\b(?:[^>"']|"[^"]*"|'[^']*')*\bfetchpriority="high"(?:[^>"']|"[^"]*"|'[^']*')*>/i.exec(body);
  if (!img) return "";
  const attr = (tag, name) => {
    const m = new RegExp(`\\s${name}="([^"]*)"`, "i").exec(tag);
    return m ? m[1] : "";
  };
  const asked = (tag, media = "") => {
    const src = attr(tag, "src");
    const srcset = attr(tag, "srcset");
    const href = src || srcset.split(/\s+/)[0] || "";
    if (!href.startsWith("/") || href.startsWith("//")) return "";
    return `<link rel="preload" as="image" href="${href}"${srcset ? ` imagesrcset="${srcset}"` : ""}`
      + `${srcset && attr(tag, "sizes") ? ` imagesizes="${attr(tag, "sizes")}"` : ""}${media ? ` media="${media}"` : ""} fetchpriority="high">\n`;
  };
  const before = body.slice(0, img.index);
  const open = before.lastIndexOf("<picture");
  if (open < 0 || before.lastIndexOf("</picture") > open) return asked(img[0]);
  const sources = [...before.slice(open).matchAll(/<source\b[^>]*>/gi)].map((m) => m[0]);
  const medias = sources.map((one) => attr(one, "media"));
  // Only sources that say when they hold, one simple query each, so the
  // <img>'s own is what none of them hold; a type-only source is left alone.
  if (!sources.length || medias.some((media) => !/^\([^(),]*\)$/.test(media))) return "";
  return sources.map((one) => asked(one, attr(one, "media"))).join("")
    + asked(img[0], medias.map((media) => `not all and ${media}`).join(" and "));
}

export function firstScreen(html, { sheet, words }) {
  const page = String(html);
  if (page.includes("data-critical")) return page;
  const head = page.slice(0, Math.max(0, page.indexOf("</head>")));
  const links = [...head.matchAll(LINK)].filter((m) => sheet(m[1]) !== null && sheet(m[1]) !== undefined);
  if (!links.length) return page;
  const has = htmlNames(page);
  for (const m of page.matchAll(SCRIPT)) {
    for (const word of words(m[1]) || []) has.add(word);
  }
  const css = links.map((m) => keptCss(parsedSheet(m[1], sheet(m[1])), has)).filter(Boolean).join("\n")
    .replace(/<\/style/gi, "<\\/style");
  let first = true;
  const later = new Set(links.map((m) => m[0]));
  let made = page.replace(LINK, (all, href) => {
    if (!later.has(all)) return all;
    const deferred = `<link rel="stylesheet" href="${href}" media="print" data-later>`;
    if (!first) return deferred;
    first = false;
    return `${firstPicture(page)}<style data-critical>${css}</style>\n${deferred}`;
  });
  const plain = links.map((m) => m[0]).join("");
  const last = made.lastIndexOf("data-later>");
  made = `${made.slice(0, last + "data-later>".length)}\n<noscript>${plain}</noscript>${made.slice(last + "data-later>".length)}`;
  return made;
}

/// The stylesheets a page made here may name, by their name in web/
/// (site.css as /site.<hash>.css too, api/_directory.js STYLES).
export const SHEETS = ["site", "directory", "view3d"];
/// The scripts the pages made here name, whose words a deployment carries
/// beside the function (tools/package_api.sh: _script_words.json).
export const PAGE_SCRIPTS = ["/theme.js", "/share-page.js", "/model-page.js", "/report.js", "/follow.js",
  "/set-page.js", "/keep.js"];

const files = new Map();
/// The first of [wheres] there is, relative to this file (beside it in a
/// deployment, web/'s in a checkout), as text; null when none is there.
function fileHere(...wheres) {
  const key = wheres.join("|");
  if (!files.has(key)) {
    let text = null;
    for (const where of wheres) {
      const url = new URL(where, import.meta.url);
      if (existsSync(url)) {
        text = readFileSync(url, "utf8");
        break;
      }
    }
    files.set(key, text);
  }
  return files.get(key);
}

/// A stylesheet a page made here names, by its address: its text, or null.
export function sheetHere(href) {
  const name = (/^\/([a-z0-9]+)(?:\.[0-9a-f]{10})?\.css$/.exec(String(href)) || [])[1];
  return SHEETS.includes(name) ? fileHere(`./_css_${name}.css`, `../web/${name}.css`) : null;
}

let scriptTable = null;
const scriptSets = new Map();
/// The words of the script at [src] and of every script it imports (a
/// Set), as the deployment's table says them, else read from web/ in a
/// checkout; null for a script it does not know.
export function wordsHere(src) {
  if (scriptSets.has(src)) return scriptSets.get(src);
  if (scriptTable === null) {
    const deployed = fileHere("./_script_words.json");
    scriptTable = deployed ? JSON.parse(deployed) : false;
  }
  const own = (one) => {
    if (scriptTable) return scriptTable[one] || null;
    const source = /^\/[\w./-]+\.js$/.test(one) && !one.includes("..") ? fileHere(`../web${one}`) : null;
    return source === null ? null : { words: [...scriptWords(source)], imports: importsOf(one, source) };
  };
  if (!own(src)) {
    scriptSets.set(src, null);
    return null;
  }
  const words = new Set();
  for (const one of scriptsOf([src], (s) => own(s)?.imports || [])) for (const word of own(one)?.words || []) words.add(word);
  scriptSets.set(src, words);
  return words;
}

/// The table wordsHere reads in a deployment, for [srcs] and all they
/// import, read by [read] (src -> its source, or null).
export function scriptTableOf(srcs, read) {
  const table = {};
  for (const one of scriptsOf(srcs, (s) => {
    const source = read(s);
    return source === null ? [] : importsOf(s, source);
  })) {
    const source = read(one);
    if (source !== null) table[one] = { words: [...scriptWords(source)].sort(), imports: importsOf(one, source) };
  }
  return table;
}

/// firstScreen for a page this function made, from the sheets and words
/// beside it (or web/'s in a checkout). [html] as it is if anything fails:
/// the page is then drawn as it was before, waiting for its sheets.
export function firstScreenHere(html) {
  try {
    return firstScreen(html, { sheet: sheetHere, words: wordsHere });
  } catch (trouble) {
    console.error(`critical: ${String(trouble?.message || trouble).slice(0, 200)}`);
    return String(html);
  }
}

// Each stylesheet parsed once, by its address and bytes.
const parsed = new Map();
function parsedSheet(href, text) {
  const held = parsed.get(href);
  if (held && held.text === text) return held.rules;
  const rules = parseCss(text);
  parsed.set(href, { text, rules });
  return rules;
}
