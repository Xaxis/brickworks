// Every minifigure there is (collect1, 2026-12-09, the owner: "browse the
// gallery and add which sets and minifigures ... they have in their personal
// collections ... highly intuitive and searchable"): the gallery's
// Minifigures tab (/minifigures, web/figs.js), a page each at
// /library/fig/<number>, and each one's picture, as the sets are (api/_sets.js).
//
// What a minifigure is comes from tools/set_catalog.py's second file,
// fig_catalog.json (Rebrickable's minifigs table and set inventories, kept by
// tools/fetch_data.sh at most a day old): its number (Rebrickable's,
// fig-000123), name, part count, the sets it comes in, and its year and theme,
// its first set's. Beside the share function at deploy as _fig_catalog.json,
// read from assets/generated in a checkout. Its themes are the set
// catalogue's, so a theme is named the same on both tabs.
//
// Its picture is Rebrickable's, fetched once into our storage by
// tools/set_pictures.py --figs (each figure cut from its photo's ground onto one
// surface, figs-cut2/card/ and figs-cut2/page/) and served from here
// (api/share.js fig_photo, /library/fig/N.webp): a visitor's browser never
// asks them. One with none there is drawn as the site's minifigure outline.
//
// Kept in a collection (api/collection.js op own with fig: true) as the app's
// My collection keeps a figure: {"set": "fig-000123", "fig": true, "name"},
// and wanted on the person's wishlist (api/_mylists.js, wanted_figs).
//
// Searched as the sets are, by api/_search.js: words of its name or theme,
// misspelt or run together, a year; its number (fig-000123, or 000123)
// finds it first; and "4 parts" (or pieces) keeps those of that many. Pure
// but for the catalogue's read: tests/test_figs.py drives it.

import { existsSync, readFileSync } from "node:fs";
import { SITE_LANGS, STYLES, asText, escapeHtml, fitTitle, sayHtml, wordsScript } from "./_directory.js";
import { counted, iconHtml, say, themeSaid } from "./_card.js";
import { setCatalog, catalogSet, catalogCard, CREDIT, markedName } from "./_sets.js";
import { byKey, search } from "./_search.js";

/// A minifigure's number as Rebrickable writes it: what a page's address holds.
export const FIG_NUMBER = /^fig-[0-9]{6}$/;
/// A page of the gallery's Minifigures: two screens of cards at 1920.
export const FIGS_PER_PAGE = 48;
const MOST_PAGES = 400;
const MAX_QUERY = 100;
/// How minifigures are put in order, the first with nothing typed.
export const FIG_SORTS = { match: "Best match", newest: "Newest first", oldest: "Oldest first", sets: "In the most sets",
  name: "By name" };
export const FIG_FIRST_SORT = "newest";
/// The sets a figure's page shows it comes in, the oldest first.
const SETS_SHOWN = 24;

const word = (given, most) => (typeof given === "string" ? given.replace(/\s+/g, " ").trim().slice(0, most) : "");

let catalog = null;

/// The minifigures as the pages read them: {figs (newest first), by
/// (number -> entry)}, each {fig, set (its number again, as api/_search.js
/// reads one), name, parts, year, theme (its path of names), photo, sets
/// ([[set, n]], oldest first)}. Null where there is no file.
export function figCatalog() {
  if (catalog !== null) return catalog || null;
  for (const where of ["./_fig_catalog.json", "../assets/generated/fig_catalog.json"]) {
    const url = new URL(where, import.meta.url);
    if (existsSync(url)) return useFigs(JSON.parse(readFileSync(url, "utf8")));
  }
  catalog = false;
  return null;
}

/// [raw] (tools/set_catalog.py's fig_catalog.json) as figCatalog keeps it,
/// its themes named from [sets] (the set catalogue's): a test's own, or null
/// for none.
export function useFigs(raw, sets = setCatalog()) {
  if (raw === null) {
    catalog = false;
    return null;
  }
  const themes = sets?.themes || new Map();
  const paths = new Map();
  const pathOf = (id) => {
    if (!paths.has(id)) {
      const names = [];
      for (let at = id, hops = 0; at && themes.has(at) && hops < 8; hops += 1) {
        names.unshift(themes.get(at).name);
        at = themes.get(at).parent;
      }
      paths.set(id, names);
    }
    return paths.get(id);
  };
  const figs = [];
  const by = new Map();
  for (const row of Array.isArray(raw?.figs) ? raw.figs : []) {
    const [number, name, parts, year, theme, photo] = row;
    if (!FIG_NUMBER.test(String(number)) || by.has(String(number))) continue;
    const entry = {
      fig: String(number), set: String(number), name: word(String(name), 200) || String(number),
      parts: Number(parts) || 0, year: Number(year) || 0, theme: pathOf(Number(theme)), photo: photo === 1,
      sets: (raw.fig_sets?.[number] || []).filter((one) => Array.isArray(one) && typeof one[0] === "string")
        .map(([set, n]) => [set, Number(n) || 1]),
    };
    figs.push(entry);
    by.set(entry.fig, entry);
  }
  figs.sort((a, b) => b.year - a.year || collate(a.name, b.name));
  catalog = { figs, by };
  return catalog;
}

const collate = new Intl.Collator("en", { numeric: true, sensitivity: "base" }).compare;

/// A minifigure by its number, "fig-000123" or "000123" or "123"; null for none.
export function catalogFig(number, given = figCatalog()) {
  const asked = String(number || "").trim().toLowerCase();
  if (!given) return null;
  if (FIG_NUMBER.test(asked)) return given.by.get(asked) || null;
  const digits = /^(?:fig-?)?([0-9]{1,6})$/.exec(asked);
  return digits ? given.by.get(`fig-${digits[1].padStart(6, "0")}`) || null : null;
}

/// "4 parts", "12 pieces", "4pcs" in what was typed: that many parts, and the
/// words without it. {q, parts}.
export function partsTyped(q) {
  const found = /(?:^|\s)([0-9]{1,5})\s*(?:parts?|pieces?|pcs)(?=\s|$)/i.exec(q);
  if (!found) return { q, parts: 0 };
  return { q: `${q.slice(0, found.index)} ${q.slice(found.index + found[0].length)}`.replace(/\s+/g, " ").trim(),
    parts: Number(found[1]) };
}

/// What a page of minifigures asks, from an address's query: q, theme (a
/// top theme or a path), decade ("1990s"), year, sort (FIG_SORTS), page.
export function askFigs(query = {}) {
  const page = Number.parseInt(String(query.page ?? "1"), 10);
  const year = Number.parseInt(String(query.year ?? ""), 10);
  const q = word(String(query.q ?? ""), MAX_QUERY);
  const sort = Object.hasOwn(FIG_SORTS, String(query.sort ?? "")) ? String(query.sort) : "";
  return {
    q,
    theme: word(String(query.theme ?? ""), 300),
    decade: /^(19|20)[0-9]0s$/.test(String(query.decade ?? "")) ? String(query.decade) : "",
    year: Number.isInteger(year) && year >= 1940 && year <= 2100 ? year : 0,
    sort: sort && !(sort === "match" && !q) ? sort : q ? "match" : FIG_FIRST_SORT,
    page: Number.isFinite(page) ? Math.min(Math.max(page, 1), MOST_PAGES) : 1,
  };
}

/// The minifigures [ask] (askFigs) asks for, a page of them: {figs, total,
/// page, pages, near, meant}. [only], when given, a Set of the numbers to
/// keep to (I have, I want).
export function searchFigs(figs, ask, only = null) {
  const theme = ask.theme ? ask.theme.split(">").map((one) => one.trim()).filter(Boolean) : [];
  const decade = ask.decade ? Number(ask.decade.slice(0, 4)) : -1;
  const typed = partsTyped(ask.q);
  const keep = (entry) => {
    if (only && !only.has(entry.fig)) return false;
    if (theme.length && theme.some((name, at) => entry.theme[at] !== name)) return false;
    if (decade >= 0 && Math.floor(entry.year / 10) * 10 !== decade) return false;
    if (ask.year && entry.year !== ask.year) return false;
    if (typed.parts && entry.parts !== typed.parts) return false;
    return true;
  };
  // Its number typed: that one first, whatever else is asked.
  const exact = catalogFig(typed.q);
  const asked = typed.q && !exact ? search(figs, typed.q, keep) : null;
  const finds = exact ? (keep(exact) ? [{ item: exact }] : [])
    : asked ? asked.found : figs.filter(keep).map((item) => ({ item }));
  const order = {
    newest: (a, b) => b.year - a.year,
    oldest: (a, b) => (a.year || 9999) - (b.year || 9999),
    sets: (a, b) => b.sets.length - a.sets.length,
    name: () => 0,
  }[ask.sort];
  if (asked && ask.sort === "match") finds.sort((a, b) => byKey(a, b) || collate(a.item.name, b.item.name));
  else if (order) finds.sort((a, b) => order(a.item, b.item) || collate(a.item.name, b.item.name));
  const found = finds.map((one) => one.item);
  const pages = Math.max(1, Math.ceil(found.length / FIGS_PER_PAGE));
  const page = Math.min(ask.page, pages);
  return { figs: found.slice((page - 1) * FIGS_PER_PAGE, page * FIGS_PER_PAGE), total: found.length, page, pages,
    near: Boolean(asked?.near), meant: asked?.meant || "" };
}

/// The top themes there are minifigures of, each with how many, most first.
export function figThemes(figs) {
  const tops = new Map();
  for (const entry of figs) if (entry.theme[0]) tops.set(entry.theme[0], (tops.get(entry.theme[0]) || 0) + 1);
  return [...tops].map(([name, n]) => ({ name, n })).sort((a, b) => b.n - a.n || a.name.localeCompare(b.name, "en"));
}

/// A minifigure's own page.
export const figPageOf = (entry) => `/library/fig/${entry.fig}`;

/// Its picture: its own from our storage, card or page; "" for none.
export const figPictureOf = (entry, as = "card") => (entry.photo ? `${figPageOf(entry)}${as === "card" ? "" : ".page"}.webp` : "");

/// A minifigure as a card (web/card.js cardHtml): its page and picture, its
/// theme and year, how many sets it comes in.
export function figCard(entry) {
  return {
    id: entry.fig, name: entry.name, parts: entry.parts,
    figure: { fig: entry.fig, theme: entry.theme[0] || "", year: entry.year, page: figPageOf(entry),
      picture: figPictureOf(entry), sets: entry.sets.length },
  };
}

/// Its name's first part, "Luke Skywalker" of "Luke Skywalker, White Robe":
/// Rebrickable names a figure by who and then how it differs.
export const shortName = (entry) => entry.name.split(",")[0].trim() || entry.name;

/// Have it and Want it on its page, under its name (web/keep.js), as a set
/// page's keep bar, and how many once had.
export function figKeepHtml(entry) {
  const key = `fig:${entry.fig}`;
  return `<div class="keep-bar have-bar" data-keep="${escapeHtml(key)}" data-name="${escapeHtml(shortName(entry))}" role="group" `
    + `aria-label="${asText(say("{name} in your collection", { name: shortName(entry) }))}">`
    + `<button type="button" class="cta ghost" data-keep-main aria-pressed="false">`
    + `<span class="off">${iconHtml("plus")}</span><span class="on">${iconHtml("check")}</span>`
    + `<span class="word">${asText(say("I have it"))}</span><span class="n" aria-hidden="true" hidden></span></button>`
    + `<span class="have-n" data-keep-count hidden role="group" aria-label="${asText(say("How many you have"))}">`
    + `<button type="button" data-keep-step="-1" aria-label="${asText(say("One fewer"))}">−</button>`
    + `<b class="n-shown" aria-live="polite">1</b>`
    + `<button type="button" data-keep-step="1" aria-label="${asText(say("One more"))}">+</button></span>`
    + `<button type="button" class="cta ghost" data-keep-want aria-pressed="false">${iconHtml("like")}`
    + `<span class="word">${asText(say("I want it"))}</span></button></div>`;
}

/// /library/fig/<number>: [entry]'s page, its sets drawn with [cardHtml].
export function figPage({ origin, entry, chrome, cardHtml, lang = "en", words = null }) {
  const at = lang === "en" ? "" : `/${lang}`;
  const picture = figPictureOf(entry, "page");
  const themeLine = entry.theme.map(themeSaid).join(" › ");
  // Its number in its head (seoaudit): 12,022 of 17,405 minifigures share
  // their short name ("Woman") with another, and every one of those pages
  // had another's title.
  const named = { name: markedName(shortName(entry)), fig: entry.fig };
  const title = fitTitle([say("{name}, LEGO® minifigure {fig} — Brickworks", named), say("{name}, LEGO® minifigure {fig}", named),
    say("{name} ({fig})", named)]);
  const description = `${markedName(entry.name)} (${[entry.fig, entry.year].filter(Boolean).join(", ")}): `
    + `${say("a LEGO® minifigure of {parts}", { parts: counted(entry.parts, "part") })}`
    + `${entry.sets.length ? `, ${say("in {sets}", { sets: counted(entry.sets.length, "set") })}` : ""}. `
    + say("Keep the ones you have and want in your collection on Brickworks.");
  const url = `${origin}${at}${figPageOf(entry)}`;
  const image = picture ? `${origin}${figPictureOf(entry)}` : `${origin}/share.png`;
  const crumbs = [`<a href="${at}/gallery">${asText(say("Gallery"))}</a>`, `<a href="${at}/minifigures">${asText(say("Minifigures"))}</a>`,
    ...(entry.theme[0] ? [`<a href="${at}/minifigures?theme=${encodeURIComponent(entry.theme[0])}">${escapeHtml(themeSaid(entry.theme[0]))}</a>`] : [])]
    .join(' <span aria-hidden="true">›</span> ');
  const sets = entry.sets.map(([number, n]) => [catalogSet(number), n]).filter(([one]) => one);
  const setsHtml = sets.length
    ? `<section class="next" id="in-sets" aria-labelledby="in-sets-h"><h2 id="in-sets-h">${asText(say("Comes in {sets}", { sets: counted(sets.length, "set") }))}</h2>`
      + `<div class="models compact">${sets.slice(0, SETS_SHOWN).map(([one]) => cardHtml(catalogCard(one))).join("")}</div>`
      + `${sets.length > SETS_SHOWN ? `<p class="note">${asText(say("And {n} more.", { n: sets.length - SETS_SHOWN }))}</p>` : ""}</section>`
    : `<p class="obj-empty">${asText(say("Rebrickable lists no set it comes in."))}</p>`;
  const facts = [entry.year ? say("From {year}", { year: entry.year }) : "", counted(entry.parts, "part"),
    sets.length ? counted(sets.length, "set") : ""].filter(Boolean).map((one) => `<li class="pill">${escapeHtml(one)}</li>`).join("");
  const scriptWords = words ? wordsScript(lang) : "";
  // Its copies in each language, each naming the others, and what it is as
  // schema.org says it, with the way to it (seoaudit: a minifigure's page
  // had neither, where a set's had both).
  const alternates = [["en", ""], ...SITE_LANGS.map((code) => [code, `/${code}`]), ["x-default", ""]]
    .map(([code, where]) => `<link rel="alternate" hreflang="${code}" href="${escapeHtml(`${origin}${where}${figPageOf(entry)}`)}">`).join("\n");
  const trail = [[say("Gallery"), `${origin}${at}/gallery`], [say("Minifigures"), `${origin}${at}/minifigures`],
    ...(entry.theme[0] ? [[themeSaid(entry.theme[0]), `${origin}${at}/minifigures?theme=${encodeURIComponent(entry.theme[0])}`]] : []),
    [shortName(entry), url]];
  const data = [{
    "@context": "https://schema.org", "@type": "CreativeWork", name: say("LEGO® minifigure {name}", { name: markedName(entry.name) }), url,
    identifier: entry.fig, description, image: picture ? image : undefined,
    dateCreated: entry.year ? String(entry.year) : undefined, genre: themeLine || undefined, isAccessibleForFree: true,
  }, {
    "@context": "https://schema.org", "@type": "BreadcrumbList",
    itemListElement: trail.map(([name, item], n) => ({ "@type": "ListItem", position: n + 1, name, item })),
  }];
  return `<!doctype html>
<html lang="${lang}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>${escapeHtml(title)}</title>
<meta name="description" content="${escapeHtml(description)}">
<link rel="canonical" href="${escapeHtml(url)}">
${alternates}
<script type="application/ld+json">${JSON.stringify(data).replace(/</g, "\\u003c")}</script>
<meta property="og:type" content="website">
<meta property="og:site_name" content="Brickworks">
<meta property="og:title" content="${escapeHtml(title)}">
<meta property="og:description" content="${escapeHtml(description)}">
<meta property="og:url" content="${escapeHtml(url)}">
<meta property="og:image" content="${escapeHtml(image)}">
${picture ? '<meta property="og:image:width" content="640">\n<meta property="og:image:height" content="480">\n' : ""}<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="${escapeHtml(title)}">
<meta name="twitter:description" content="${escapeHtml(description)}">
<meta name="twitter:image" content="${escapeHtml(image)}">
<link rel="icon" href="/icon.svg" type="image/svg+xml">
<link rel="icon" href="/favicon-32.png" sizes="32x32" type="image/png">
${scriptWords}${chrome.head}
<link rel="stylesheet" href="${STYLES.site}">
<link rel="stylesheet" href="${STYLES.directory}">
<script src="/keep.js" type="module"></script>
<script src="/follow.js" type="module"></script>
</head>
<body data-fig="${escapeHtml(entry.fig)}">
<a class="skip" href="#main">${asText(say("Skip to content"))}</a>
${chrome.header}
<main id="main">
<article class="wrap wide model-page set-page fig-page" data-fig="${escapeHtml(entry.fig)}">
  <nav class="crumbs" aria-label="${asText(say("Where it is"))}">${crumbs}</nav>
  <div class="top">
    <div class="media">
      <div class="picture photo fig-picture">${picture
    ? `<img src="${escapeHtml(picture)}" alt="${escapeHtml(entry.name)}" width="600" height="800" fetchpriority="high">`
    : `<span class="none">${asText(say("No picture yet"))}</span>`}</div>
      ${picture ? `<p class="picture-credit">${asText(say("Picture:"))} <a href="${CREDIT.url}minifigs/${escapeHtml(entry.fig)}/">Rebrickable</a></p>` : ""}
    </div>
    <div class="side">
      <h1 class="obj-title">${escapeHtml(shortName(entry))}</h1>
      <p class="modelled">${escapeHtml(entry.name)}</p>
      <p class="modelled">${escapeHtml([say("Minifigure {fig}", { fig: entry.fig }), themeLine].filter(Boolean).join(" · "))}</p>
      ${figKeepHtml(entry)}
      <ul class="facts pills">${facts}</ul>
    </div>
    <div class="rest">
  ${setsHtml}
  <section class="words set-credit" aria-label="${asText(say("About this page"))}">
    <p class="credit">${sayHtml("Minifigure and inventory data: {rebrickable}.", { rebrickable: `<a href="${CREDIT.url}">Rebrickable</a>` })} ${asText(say("LEGO® is a trademark of the LEGO Group, which does not sponsor, authorise or endorse this site."))}</p></section>
    </div>
  </div>
</article>
</main>
${chrome.footer}
</body>
</html>`;
}

/// The decades there are minifigures of, newest first ("2020s").
export function figDecades(figs) {
  return [...new Set(figs.filter((entry) => entry.year > 0).map((entry) => `${Math.floor(entry.year / 10) * 10}s`))]
    .sort().reverse();
}
