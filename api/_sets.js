// Every LEGO® set there is, a page each (sets364, 2026-10-29): the whole of
// Rebrickable's catalogue in the site's library, beside LDraw's 3D models of
// a few hundred of them (api/_library.js).
//
// What a set is comes from tools/set_catalog.py (its number, name, year,
// theme, part count, minifigures, the sets packed in it, the parts its
// picture is drawn from), beside the share function at deploy as
// _set_catalog.json and read from assets/generated in a checkout; what is in
// it from tools/collection_data.py's shards (api/_owned.js readShard), which
// the app's My collection already reads. Nothing here asks Rebrickable
// anything: the catalogue is the copy tools/fetch_data.sh keeps, at most a
// day old. A set's picture is LDraw's model's render when there is one,
// else the set's own picture as Rebrickable has it, credited to them and
// served from here (tools/set_pictures.py fetched it once into our
// storage; a visitor's browser never asks them), else one drawn here from
// its parts' own geometry (api/_flatlay.js) for the few with none.
//
// The library (/library) lists every set, searched by number or name and
// filtered by theme (and the theme inside it), decade and year, size,
// whether LDraw has a 3D model of it and minifigures, a page at a time as
// the LDraw shelf was (PER_PAGE), each set's card marked 3D where it has a
// model. Browsed with nothing typed, it leaves out what Rebrickable lists
// with no parts (books, gear, promotions); a search finds those too.
//
// Each set's page is /library/set/<number> (setPage), kept by the CDN a
// day: its facts, its parts list drawn with the site's own part pictures
// (web/model-page.js and web/part-pictures.js, as a model's Parts list),
// how much of it a signed-in person owns and the rest as a wanted list
// (ownedOf), the app opened with its parts in the bin or the assistant
// asked to design with them, and its 3D model and that model's page, each
// linking the other. Pure but for the catalogue's read: tests/test_sets.py
// drives it.
//
// The page is in German, French and Spanish too, at /de/library/set/<number>
// and so on, as the site's copies are (tools/site_lang.py): every word said
// through the site's say() and counted() (web/card.js) in the copy's words
// (api/_directory.js siteWords, inLanguage), its themes by the app's own
// entries (themeSaid), the site's header and footer the gallery's copy's.
// A set's name is LEGO's, never translated. Each page names the others
// (hreflang) and is its own canonical.

import { existsSync, readFileSync } from "node:fs";
import { LDRAW_FROM, SIZES, SITE_LANGS, STYLES, asText, count, escapeHtml, fitTitle, sayHtml, studioAttrs, wordsScript } from "./_directory.js";
import { avatarHtml, counted, iconHtml, number, say, themeSaid } from "./_card.js";
import { SET_SORTS } from "./_library.js";
import { pagerHtml, pagerLinks } from "./_pager.js";
import { LOTS_SHOWN, LOT_ROW, listRows } from "./_parts.js";
import { byKey, search } from "./_search.js";
import { panelAttrs, tabsHtml } from "./_tabs.js";

/// How the library's sets are put in order, the first by default: those LDraw
/// has a model of first, since their picture is the set built in 3D, to
/// open and build. Newest first opened the library on 24 of this year's
/// sets, none modelled yet, and showed no set at all, only parts (the owner,
/// 2026-10-30), before every set had its own picture.
/// A query typed is in best match order (api/_search.js) unless another is
/// asked: newest first put Hogwarts' newest wing above Hogwarts Castle
/// (search, 2026-10-30).
export const SETS_SORTS = { built: "Built in 3D first", match: "Best match", ...SET_SORTS };
export const FIRST_SORT = "built";
export const MATCH_SORT = "match";

/// A set's number as Rebrickable writes it, "10497-1", "COMCON001-1", "214.1-1": what a
/// page's address may hold.
export const SET_NUMBER = /^[A-Za-z0-9][A-Za-z0-9.-]{0,29}$/;
/// A set's card's id in the library's list: its number after this, so the
/// list's ids (web/library.js) keep the shape the LDraw shelf's had.
export const CARD_ID = "set-";
export const PER_PAGE = 24;
/// Every page of the list a visitor can page to: the whole catalogue.
const MOST_PAGES = 1200;
const MAX_QUERY = 100;
/// The sets a page ends with: its theme's, nearest in years.
const NEXT_MOST = 12;
/// How many of a set's lots the assistant's starter brief names.
const BRIEF_LOTS = 12;
/// Where the catalogue's facts come from, credited on every page.
export const CREDIT = { name: "Rebrickable", url: "https://rebrickable.com/" };
/// A set's own page there, which its picture is credited to.
export const creditOf = (entry) => `${CREDIT.url}sets/${encodeURIComponent(entry.set)}/`;
/// One URL for a crawler a sitemap file: a twentieth of Google's 50,000.
export const SITEMAP_SETS = 10000;

const word = (given, most) => (typeof given === "string" ? given.replace(/\s+/g, " ").trim().slice(0, most) : "");

let catalog = null;

/// The catalogue as the pages read it: {sets (by number), by (lower-cased
/// number -> set), themes (id -> {name, parent})}, each set {set, name,
/// year, theme (its path of names, outermost first), parts, figs, lots,
/// photo (its own picture is in our storage), inside, picks}. From _set_catalog.json
/// beside this file in a deployment, or assets/generated in a checkout;
/// null where there is neither.
export function setCatalog() {
  if (catalog !== null) return catalog || null;
  for (const where of ["./_set_catalog.json", "../assets/generated/set_catalog.json"]) {
    const url = new URL(where, import.meta.url);
    if (existsSync(url)) return useCatalog(JSON.parse(readFileSync(url, "utf8")));
  }
  return null;
}

/// [raw] (tools/set_catalog.py's file) as setCatalog keeps it: a test's own,
/// or null for a deployment with none (the library is LDraw's shelf alone).
export function useCatalog(raw) {
  if (raw === null) {
    catalog = false;
    return null;
  }
  const themes = new Map();
  for (const [id, row] of Object.entries(raw?.themes || {})) {
    if (Array.isArray(row)) themes.set(Number(id), { name: word(String(row[0]), 120), parent: Number(row[1]) || 0 });
  }
  const pathOf = (id) => {
    const names = [];
    for (let at = id, hops = 0; at && themes.has(at) && hops < 8; hops += 1) {
      names.unshift(themes.get(at).name);
      at = themes.get(at).parent;
    }
    return names;
  };
  const sets = [];
  const by = new Map();
  for (const row of Array.isArray(raw?.sets) ? raw.sets : []) {
    const [number, name, year, theme, parts, figs, lots, photo] = row;
    if (!SET_NUMBER.test(String(number)) || by.has(String(number).toLowerCase())) continue;
    const path = pathOf(Number(theme));
    const entry = {
      set: String(number), name: word(String(name), 200) || String(number), year: Number(year) || 0, theme: path,
      parts: Number(parts) || 0, figs: Number(figs) || 0, lots: Number(lots) || 0, photo: photo === 1,
      inside: (raw.inside?.[number] || []).filter((one) => Array.isArray(one) && SET_NUMBER.test(String(one[0])))
        .map(([other, n]) => [String(other), Number(n) || 1]),
      picks: (raw.picks?.[number] || []).filter((one) => typeof one === "string"),
    };
    sets.push(entry);
    by.set(entry.set.toLowerCase(), entry);
  }
  catalog = { sets, by, themes };
  return catalog;
}

/// A set of the catalogue by its number, case not minded, "-1" understood
/// ("10497" is 10497-1); null for none.
export function catalogSet(number, given = setCatalog()) {
  const asked = String(number || "").trim().toLowerCase();
  if (!given || !SET_NUMBER.test(asked)) return null;
  return given.by.get(asked) || (asked.includes("-") ? null : given.by.get(`${asked}-1`)) || null;
}

/// "Star Wars > Ultimate Collector Series", each in the page's language.
export const themeWords = (entry) => entry.theme.map(themeSaid).join(" > ");

/// Who modelled [model], LDraw's 3D model of a set, as a model's page heads
/// it (api/share.js designerRow, sitebold 2026-11-23): their initial for an
/// avatar, "Modelled by" them for LDraw's library (its page there), and the
/// model's own page here; with no name, that page alone.
function modellerHtml(model, at) {
  const own = sayHtml("LDraw's model of it has {page}: who modelled it, its steps and its file.",
    { page: `<a href="${at}/library/${escapeHtml(model.id)}">${asText(say("a page of its own"))}</a>` });
  const name = typeof model.author === "string" ? model.author.trim() : "";
  if (!name) return `<p class="from">${own}</p>`;
  const page = typeof model.page === "string" && model.page.startsWith("https://library.ldraw.org/") ? model.page : "";
  return `<div class="shared-by credit">${avatarHtml({ name })}<div class="names">`
    + `<p class="from modelled-by">${sayHtml("Modelled by {name} for {ldraw}", { name: `<b>${escapeHtml(name)}</b>`,
      ldraw: page ? `<a href="${escapeHtml(page)}">${asText(say(LDRAW_FROM))}</a>` : asText(say(LDRAW_FROM)) })}</p>`
    // One run of words in the row's flex line (as designerRow's "Shared by"):
    // bare, its link and the words either side were three items, the colon
    // after the link wrapping onto a line of its own at 390 (sitewalk2).
    + `<p class="shared-via"><span>${own}</span></p></div></div>`;
}

/// LDraw's 3D models of each set (api/_library.js librarySets), by the set's
/// lower-cased number: {main, more}, main its model of the set itself and
/// more its others (another build of it, a second model), kept while the
/// shelf is the same.
let modelled = { from: null, by: new Map() };
export function modelsBySet(models) {
  if (models === modelled.from) return modelled.by;
  const by = new Map();
  for (const one of Array.isArray(models) ? models : []) {
    const key = String(one.set || "").toLowerCase();
    if (!key) continue;
    if (!by.has(key)) by.set(key, { main: null, more: [] });
    const held = by.get(key);
    if (!held.main && !one.alternate_of) held.main = one;
    else held.more.push(one);
  }
  modelled = { from: models, by };
  return by;
}

/// What a page of the library asks, from an address's query, checked here:
/// q (a set's number or words of its name or theme), theme (a top theme, or
/// a path to one inside it, "Star Wars > Ultimate Collector Series"),
/// decade ("1990s"), year, size (the gallery's SIZES), model ("3d": only
/// those LDraw has a model of), figs ("with" or "none"), sort (SETS_SORTS),
/// page (from 1). Anything else is left out, as if not asked.
export function askSets(query = {}) {
  const page = Number.parseInt(String(query.page ?? "1"), 10);
  const year = Number.parseInt(String(query.year ?? ""), 10);
  const q = word(String(query.q ?? ""), MAX_QUERY);
  const sort = Object.hasOwn(SETS_SORTS, String(query.sort ?? "")) ? String(query.sort) : "";
  return {
    q,
    theme: word(String(query.theme ?? ""), 300),
    decade: /^(19|20)[0-9]0s$/.test(String(query.decade ?? "")) ? String(query.decade) : "",
    year: Number.isInteger(year) && year >= 1940 && year <= 2100 ? year : 0,
    size: Object.hasOwn(SIZES, String(query.size ?? "")) ? String(query.size) : "",
    model: String(query.model ?? "") === "3d" ? "3d" : "",
    figs: ["with", "none"].includes(String(query.figs ?? "")) ? String(query.figs) : "",
    // Best match with something typed, unless another order is asked;
    // with nothing typed there is nothing to match.
    sort: sort && !(sort === MATCH_SORT && !q) ? sort : q ? MATCH_SORT : FIRST_SORT,
    page: Number.isFinite(page) ? Math.min(Math.max(page, 1), MOST_PAGES) : 1,
  };
}

/// One collator for every comparison: localeCompare with options makes one
/// a call, which took 250 ms to put 6,500 sets of gear in order.
const collate = new Intl.Collator("en", { numeric: true, sensitivity: "base" }).compare;
/// Two names in the app's order: numbers by their value, case not minded.
const byName = (a, b) => collate(a.name, b.name);
/// Two set numbers in order: 6020-1 before 10497-1.
const byNumber = (a, b) => collate(a.set, b.set);

/// The sets [ask] (askSets) asks for, a page of them: {sets, total, page,
/// pages, near, meant}. What is typed is read as api/_search.js reads it
/// (misspelt, run together, a plural, a number or a year), every word
/// wanted; when no set has every word, those with the most (near). meant
/// is what the words were taken to mean, "" when as typed. With nothing
/// typed and no 3D asked for, a set Rebrickable lists with no parts is left
/// out: the library is browsed for sets, not books and key rings.
export function searchCatalog(sets, ask, models = new Map()) {
  const theme = ask.theme ? ask.theme.split(">").map((one) => one.trim()).filter(Boolean) : [];
  const decade = ask.decade ? Number(ask.decade.slice(0, 4)) : -1;
  const size = SIZES[ask.size] || null;
  const browsing = !ask.q && !ask.model;
  const keep = (entry) => {
    if (browsing && entry.parts <= 0) return false;
    if (theme.length && theme.some((name, at) => entry.theme[at] !== name)) return false;
    if (decade >= 0 && Math.floor(entry.year / 10) * 10 !== decade) return false;
    if (ask.year && entry.year !== ask.year) return false;
    if (size && (entry.parts < (size.least || 0) || entry.parts > (size.most ?? Infinity))) return false;
    if (ask.figs === "with" && !entry.figs) return false;
    if (ask.figs === "none" && entry.figs) return false;
    if (ask.model && !models.get(entry.set.toLowerCase())?.main) return false;
    return true;
  };
  const asked = ask.q ? search(sets, ask.q, keep) : null;
  const finds = asked ? asked.found : sets.filter(keep).map((item) => ({ item, matched: 0, numbered: false }));
  // A year's biggest sets first: a year holds key rings and promotions too.
  const built = (entry) => (models.get(entry.set.toLowerCase())?.main ? 1 : 0);
  const order = {
    built: (a, b) => built(b) - built(a) || b.year - a.year || b.parts - a.parts,
    oldest: (a, b) => a.year - b.year || b.parts - a.parts,
    largest: (a, b) => b.parts - a.parts,
    smallest: (a, b) => a.parts - b.parts,
    name: (a, b) => byName(a, b),
    newest: (a, b) => b.year - a.year || b.parts - a.parts,
  }[ask.sort] || ((a, b) => b.year - a.year || b.parts - a.parts);
  // In another order, the sets with the most words first all the same, and
  // a number's own set before the rest.
  const first = (a, b) => b.matched - a.matched || Number(b.numbered) - Number(a.numbered);
  finds.sort(ask.sort === MATCH_SORT && asked ? (a, b) => byKey(a, b) || byName(a.item, b.item) || byNumber(a.item, b.item)
    : (a, b) => first(a, b) || order(a.item, b.item) || byName(a.item, b.item) || byNumber(a.item, b.item));
  const found = finds.map((one) => one.item);
  const pages = Math.max(1, Math.ceil(found.length / PER_PAGE));
  const page = Math.min(ask.page, pages);
  return { sets: found.slice((page - 1) * PER_PAGE, page * PER_PAGE), total: found.length, page, pages,
    near: Boolean(asked?.near), meant: asked?.meant || "" };
}

/// The theme tree the library filters by: every top theme with how many
/// sets it has (with parts) and the themes inside it, each with theirs.
export function themeTree(sets) {
  const tops = new Map();
  for (const entry of sets) {
    if (!entry.theme.length || entry.parts <= 0) continue;
    const [top, inner] = entry.theme;
    if (!tops.has(top)) tops.set(top, { name: top, n: 0, sub: new Map() });
    const held = tops.get(top);
    held.n += 1;
    if (inner) held.sub.set(inner, (held.sub.get(inner) || 0) + 1);
  }
  const named = (a, b) => a.name.localeCompare(b.name, "en");
  return [...tops.values()].sort(named).map((one) => ({ name: one.name, n: one.n,
    sub: [...one.sub].map(([name, n]) => ({ name, n })).sort(named) }));
}

/// The decades and years there are sets of, newest first.
export function yearsOf(sets) {
  const years = [...new Set(sets.filter((entry) => entry.year > 0 && entry.parts > 0).map((entry) => entry.year))]
    .sort((a, b) => b - a);
  const decades = [...new Set(years.map((year) => `${Math.floor(year / 10) * 10}s`))];
  return { decades, years };
}

/// A set's own page, its picture and its parts, under /library/set/.
export const pageOf = (entry) => `/library/set/${entry.set}`;

/// The picture a set is shown by: LDraw's model's render where it has one
/// (api/share.js set_cover); else its own, Rebrickable's, from our storage
/// (api/share.js catalog_photo): a card's 4:3 and the page's its own
/// shape; else the one drawn here from its parts (api/_flatlay.js); "" for
/// a set with none of these.
export function pictureOf(entry, model, as = "card") {
  if (model) return `/library/${model.id}${as === "card" ? "" : ".cutout"}.webp`;
  if (entry.photo) return `${pageOf(entry)}${as === "card" ? "" : ".page"}.webp`;
  return entry.picks.length ? `${pageOf(entry)}.jpg` : "";
}

/// A set's card picture's og:image:width and height, where its size is
/// fixed: the catalogue's photo card 640 x 480 (tools/set_pictures.py
/// CARD), the parts collage 1200 x 630; an LDraw render's is not said
/// (seoperfect: none was, and a link's card waited on the picture).
export function pictureSize(small) {
  const [width, height] = /^\/library\/set\/[^/]+\.webp$/.test(small || "") ? [640, 480]
    : /^\/library\/set\/[^/]+\.jpg$/.test(small || "") ? [1200, 630] : [0, 0];
  return width ? `<meta property="og:image:width" content="${width}">\n<meta property="og:image:height" content="${height}">\n` : "";
}

/// Whether a set is shown by its own picture: Rebrickable's, credited.
export const photoOf = (entry, model) => !model && entry.photo;

/// A set as a card (web/card.js cardHtml): its page and picture named,
/// marked 3D when LDraw has a model of it, and who modelled that.
export function catalogCard(entry, models = new Map()) {
  const model = models.get(entry.set.toLowerCase())?.main || null;
  return {
    id: `${CARD_ID}${entry.set}`, name: entry.name, parts: entry.parts,
    modelled_by: model && model.author && model.page ? { name: model.author, page: model.page } : null,
    library: { set: entry.set, theme: entry.theme[0] || "", year: entry.year, page: pageOf(entry),
      picture: pictureOf(entry, model), model3d: Boolean(model), figs: entry.figs },
  };
}

/// "10497-1 Galaxy Explorer".
export const titleOf = (entry) => `${entry.set} ${entry.name}`;

/// A catalogue name ("LEGO Truck", "Lego Mursten", as Rebrickable spells
/// them) as the head of a page says it, the mark in capitals with its ® but
/// in the company's name (docs/TRADEMARKS.md, tools/trademarks.py): what a
/// search result shows. The page's own heading keeps the name as it is
/// catalogued (seoaudit).
export const markedName = (name) => String(name).replace(/\b(?:LEGO|Lego)\b(?!®| Group| Gruppe)/g, "LEGO®");

/// The sets a set's page ends with: its theme's (as deep as it goes), the
/// nearest in years first.
export function setsBeside(sets, entry, most = NEXT_MOST) {
  if (!entry.theme.length) return [];
  const path = entry.theme.join(">");
  const top = entry.theme[0];
  const kin = (same) => sets.filter((one) => one !== entry && one.parts > 0 && same(one));
  let found = kin((one) => one.theme.join(">") === path);
  if (found.length < 4) found = kin((one) => one.theme[0] === top);
  return found.sort((a, b) => Math.abs(a.year - entry.year) - Math.abs(b.year - entry.year) || byNumber(a, b))
    .slice(0, most);
}

/// What the assistant is asked to start from, in the person's own words box
/// (/app?brief=, not sent until they send it): the set and its parts, the
/// most of a lot first, the rest counted.
export function starterBrief(entry, lots = []) {
  const shown = [...lots].sort((a, b) => b.count - a.count).slice(0, BRIEF_LOTS)
    .map((lot) => `${lot.count} × ${lot.name} in ${lot.colour_name}`);
  const rest = lots.length - shown.length;
  return `Design something new of your own with the parts of LEGO® set ${titleOf(entry)} `
    + `(${count(entry.parts, "part")}${shown.length ? `: ${shown.join(", ")}${rest > 0 ? `, and ${count(rest, "more lot")}` : ""}` : ""}). `
    + "Use only those parts, in those colours.";
}

/// The app opened with the set's parts in its parts bin (Main's --parts),
/// a tab of its own.
export const binLink = (entry) => `/app?new=1&parts=${encodeURIComponent(entry.set)}`;
/// LDraw's model of the set opened in the studio (Main's --library), at its
/// first step with --build (Build it), or as it is: a copy of it, credited
/// to its modeller, to change and publish as your own version (Make your
/// own version). Its publish is counted as the set's own model
/// (api/_omr_credit.js, api/_alts.js), so it is listed on the set's page
/// (sethub, supabase/set_versions.sql).
export const libraryLink = (model, build = false) => `/app?new=1&library=${encodeURIComponent(model.id)}${build ? "&build" : ""}`;
/// The app opened with the assistant on and its brief drafted (--brief).
export const designLink = (entry, lots) => `/app?new=1&assistant=on&parts=${encodeURIComponent(entry.set)}`
  + `&brief=${encodeURIComponent(starterBrief(entry, lots))}`;

/// How much of a set somebody owns, as the app's collection counts it
/// (api/_owned.js keyed: a part by the number it means today, a mould's
/// letter left off, a colour by the one a shop files it under), its lots
/// taken from their pool one at a time: {pieces (those a collection can
/// hold), have, missing [[part, colour, qty]] in the set's own numbers}.
/// [rows] is the set's inventory, [pool] keyed lots, [keyOf] api/_owned.js
/// keyed of one lot.
export function ownedOf(rows, pool, keyOf) {
  const left = new Map(pool.map((lot) => [`${lot.part}/${lot.colour}`, lot.qty]));
  let pieces = 0;
  let have = 0;
  const missing = [];
  for (const [part, colour, qty] of rows) {
    const keyed = keyOf([part, colour, qty]);
    if (!keyed) continue;
    const key = `${keyed.part}/${keyed.colour}`;
    const held = left.get(key) || 0;
    const taken = Math.min(held, qty);
    left.set(key, held - taken);
    pieces += qty;
    have += taken;
    if (taken < qty) missing.push([part, colour, qty - taken]);
  }
  return { pieces, have, missing };
}

/// A set's facts, in a page's pills: its parts, its minifigures, its year
/// and its theme (each a way to more of the library), and that LDraw has a
/// 3D model of it.
function facts(entry, model, at) {
  const decade = entry.year ? `${Math.floor(entry.year / 10) * 10}s` : "";
  const theme = entry.theme.map((name, n) => {
    const path = entry.theme.slice(0, n + 1).join(" > ");
    return `<li><a class="pill" href="${at}/library?theme=${encodeURIComponent(path)}" data-press="set_fact_theme">${escapeHtml(themeSaid(name))}</a></li>`;
  }).join("");
  return [
    `<li class="pill" data-parts="${entry.parts}">${escapeHtml(counted(entry.parts, "part"))}</li>`,
    entry.lots ? `<li class="pill">${escapeHtml(counted(entry.lots, "lot"))}</li>` : "",
    entry.figs ? `<li class="pill" data-figs="${entry.figs}">${escapeHtml(counted(entry.figs, "minifigure"))}</li>` : "",
    decade ? `<li><a class="pill" href="${at}/library?decade=${decade}&amp;year=${entry.year}" data-press="set_fact_year">${entry.year}</a></li>` : "",
    theme,
    model ? `<li><a class="pill good" href="${at}/library/${escapeHtml(model.id)}" data-press="set_fact_model">${asText(say("3D model"))}</a></li>` : "",
  ].join("");
}

/// What a search engine reads of the page: schema.org's CreativeWork (never
/// a Product: there is nothing sold here, no offer and no price) and its
/// place in the gallery's Sets as a BreadcrumbList. A data block, never
/// run; its "<" written as \u003c.
function structured(origin, entry, picture, description, at) {
  const url = `${origin}${at}${pageOf(entry)}`;
  const crumbs = [[say("Gallery"), `${origin}${at}/gallery`], [say("Sets"), `${origin}${at}/library`], ...entry.theme.map((name, n) =>
    [themeSaid(name), `${origin}${at}/library?theme=${encodeURIComponent(entry.theme.slice(0, n + 1).join(" > "))}`]),
  [entry.name, url]];
  const data = [{
    "@context": "https://schema.org", "@type": "CreativeWork", name: say("LEGO® set {title}", { title: markedName(titleOf(entry)) }), url,
    identifier: entry.set, description, image: picture ? `${origin}${picture}` : undefined,
    dateCreated: entry.year ? String(entry.year) : undefined, genre: themeWords(entry) || undefined,
    isAccessibleForFree: true,
    // A Dataset needs its description to be one (Google's, 50 characters
    // or more; seoaudit).
    citation: { "@type": "Dataset", name: "Rebrickable set and inventory data", url: CREDIT.url,
      description: say("Rebrickable’s catalogue of LEGO® sets, their parts and minifigures, from which this page’s parts list is made.") },
  }, {
    "@context": "https://schema.org", "@type": "BreadcrumbList",
    itemListElement: crumbs.map(([name, item], at) => ({ "@type": "ListItem", position: at + 1, name, item })),
  }];
  return `<script type="application/ld+json">${JSON.stringify(data).replace(/</g, "\\u003c")}</script>`;
}

/// A set's page (/library/set/X). [chrome] the site's head, header and
/// footer (api/_directory.js siteChrome); [held] LDraw's models of it
/// (modelsBySet); [inside] the sets packed in it that the catalogue has;
/// Own, Want and the rest, under a set's ways in on its page (lists1,
/// web/keep.js, docs/LISTS.md), as a model's page lays its action bar
/// (api/share.js actionBar; uxaudit7: seven buttons of one weight, two
/// opening the studio with nothing to tell them apart, Build it fourth on a
/// phone): I have it and I want it, small toggles, then More at the row's
/// end with Add to a list and [more] (the page's other ways into the studio,
/// markup). Drawn the same for everybody, as the page is kept by the CDN;
/// the person's own is asked by web/keep.js and pressed there, the whole
/// row its [data-keep], so Add to a list in More is still the set's. Each
/// button says its own name (a toggle's stays), the group the set's.
export function keepBarHtml(entry, { more = "" } = {}) {
  const key = `set:${String(entry.set).toLowerCase()}`;
  const said = asText(say("More"));
  return `<div class="keep-bar action-bar" data-keep="${escapeHtml(key)}" data-name="${escapeHtml(entry.name)}" role="group" `
    + `aria-label="${asText(say("{name} in your sets and lists", { name: entry.name }))}">`
    + `<button type="button" class="cta ghost small" data-keep-main data-press="set_have" aria-pressed="false">`
    + `<span class="off">${iconHtml("plus")}</span><span class="on">${iconHtml("check")}</span>`
    + `<span class="word">${asText(say("I have it"))}</span><span class="n" aria-hidden="true" hidden></span></button>`
    + `<button type="button" class="cta ghost small" data-keep-want data-press="set_want" aria-pressed="false">${iconHtml("like")}`
    + `<span class="word">${asText(say("I want it"))}</span></button>`
    + `<details class="more-menu end set-more"><summary class="icon-btn" data-press="set_more" aria-label="${said}" title="${said}">${iconHtml("more")}</summary>`
    + `<div class="menu-list"><button type="button" data-keep-more data-press="set_add_list" aria-haspopup="dialog" aria-expanded="false">`
    + `<span class="word">${asText(say("Add to a list"))}</span></button>${more}</div></details></div>`;
}

/// Where its building instructions are (sitefixB; sitewalk #1: a set's page
/// had no way to them unless LDraw modelled it, and most of the 21,300 have
/// no model, so a visitor from a search for "21325 instructions" met a dead
/// end): one line under the set's ways in, the LEGO Group's own page for the
/// number first (lego.com shows it in the reader's own country and language), then
/// Rebrickable's list of them. Each opens in a new tab and says so, is named
/// for where it goes, and carries nothing of ours: no referrer, nothing
/// added to the address. LEGO files instructions under a number of digits
/// (21325 for 21325-1), so a number of another shape (a promotional
/// "COMCON001-1") has Rebrickable's alone; a set with no parts (a book,
/// gear) has nothing to build, and no line. The LEGO Group's booklets are
/// the only thing on the page called instructions: LDraw's model's steps,
/// beside Build it, are "Step by step in 3D" (uxaudit9 #8: "Instructions" over
/// "Building instructions", in German "Bauanleitung" over "Bauanleitungen",
/// and a fan could not tell the real booklet from a fan model's steps).
export const LEGO_INSTRUCTIONS = "https://www.lego.com/service/building-instructions/";
export const REBRICKABLE_INSTRUCTIONS = "https://rebrickable.com/instructions/";
export function instructionsHtml(entry) {
  if (!entry.lots) return "";
  const lego = /^([0-9]{3,7})-[0-9]+$/.exec(String(entry.set))?.[1] || "";
  const away = `${iconHtml("away")}<span class="visually-hidden"> ${asText(say("(opens in a new tab)"))}</span>`;
  const link = (href, name, title, which) => `<a href="${escapeHtml(href)}" target="_blank" rel="noopener noreferrer" `
    + `data-instructions="${which}" title="${asText(title)}">${name}${away}</a>`;
  return `<p class="set-instructions"><span class="said">${iconHtml("book")}${asText(say("Building instructions"))}</span> <span class="ways">`
    + (lego ? link(`${LEGO_INSTRUCTIONS}${lego}`, "lego.com",
      say("The LEGO Group's own building instructions for set {number}, on lego.com", { number: lego }), "lego") : "")
    + link(`${REBRICKABLE_INSTRUCTIONS}${encodeURIComponent(entry.set)}/`, "Rebrickable",
      say("Rebrickable's list of the building instructions for set {set}", { set: entry.set }), "rebrickable")
    + "</span></p>";
}

/// Its parts to buy (uxaudit8 #4), first on a model's or a set's Parts bar:
/// Add to a BrickLink wanted list, the list copied and BrickLink's upload
/// page opened in one press, as the studio's parts list does (rel-m432;
/// web/buy-parts.js); Brick Owl's wishlist beside it, whose Import reads the
/// same file; and under More lists the files to download ([files], their
/// links), which were all the page offered: "BrickLink XML" and
/// "Rebrickable CSV" asked a visitor to know what a wanted list's file is
/// and where it goes. [xml] is the BrickLink list's address, [note] what a
/// list leaves off, said in the menu with the files.
export function buyHtml(xml, files, note = "") {
  const at = escapeHtml(xml);
  return `<div class="parts-buy" data-xml="${at}">`
    + `<button type="button" class="cta ghost small buy-main" data-buy="bricklink" data-press="parts_bricklink_wanted" title="${asText(say(
      "The list copied, and BrickLink's upload page opened: paste it under Upload BrickLink XML format"))}">`
    + `${asText(say("Add to a BrickLink wanted list"))}</button>`
    + `<a class="cta ghost small" href="${at}" download data-buy="brickowl" data-press="parts_brickowl" title="${asText(say(
      "The parts in BrickLink's XML, which Brick Owl's wishlist import reads, and your Brick Owl wishlists opened"))}">`
    + `${asText(say("Brick Owl wishlist"))}</a>`
    + `<details class="more-menu end parts-more"><summary class="cta ghost small" data-press="parts_more_lists">${asText(say("More lists"))}${iconHtml("down")}</summary>`
    + `<div class="menu-list"><div class="parts-shops">${files}</div>${note}</div></details></div>`;
}

/// The line under the Parts bar that says what Add to a BrickLink wanted
/// list or Brick Owl wishlist did (web/buy-parts.js), and offers BrickLink's
/// page as a link where the browser kept it from opening.
export const BUY_SAID = '<p class="note buy-said" role="status" hidden></p>';

/// How many of the set they own, to change in place (ownedparts): You own
/// − n +, the number typed (1 to 99, 0 takes it out) or stepped, shown by
/// web/keep.js once they own it. In Parts you own, which only somebody
/// signed in sees and which comes with what they own of it, so nothing on
/// the page moves for it.
export function ownCountHtml(entry) {
  const key = `set:${String(entry.set).toLowerCase()}`;
  return `<div class="owned-count" data-keep="${escapeHtml(key)}" data-name="${escapeHtml(entry.name)}">`
    + `<span class="keep-count" data-keep-count hidden><label for="keep-count-n">${asText(say("You have"))}</label>`
    + `<button type="button" class="icon-btn small" data-keep-step="-1" aria-label="${asText(say("One fewer"))}">−</button>`
    + `<input id="keep-count-n" type="number" inputmode="numeric" min="0" max="99" step="1" value="1" autocomplete="off" `
    + `aria-describedby="keep-count-note">`
    + `<button type="button" class="icon-btn small" data-keep-step="1" aria-label="${asText(say("One more"))}">${iconHtml("plus")}</button>`
    + `<span class="note" id="keep-count-note">${asText(say("copies of this set: its parts count as yours that many times"))}</span>`
    + `</span></div>`;
}

/// [next] cards (catalogCard) of its theme, drawn with [cardHtml]; [lots]
/// its parts list's lots, for the assistant's brief; [origin] the site.
/// In [lang] (/de/library/set/X: made inside api/_directory.js inLanguage,
/// with [words] the copy's, carried for the page's own scripts).
export function setPage({ origin, entry, chrome, held = null, inside = [], next = [], lots = [], cardHtml, lang = "en",
  words = null }) {
  // Into <html lang> and every link: a language of the site's, or English.
  if (!SITE_LANGS.includes(lang)) lang = "en";
  const at = lang === "en" ? "" : `/${lang}`;
  const model = held?.main || null;
  const others = [...(model ? [model] : []), ...(held?.more || [])];
  const picture = pictureOf(entry, model, "page");
  const photo = photoOf(entry, model);
  const small = pictureOf(entry, model, "card");
  const said = [entry.year ? String(entry.year) : "", themeWords(entry)].filter(Boolean).join(", ");
  const parts = entry.lots ? say("{parts} in {lots}", { parts: counted(entry.parts, "part"), lots: counted(entry.lots, "lot") })
    : counted(entry.parts, "part");
  const description = `${say("LEGO® set {title}", { title: markedName(titleOf(entry)) })}${said ? ` (${said})` : ""}: `
    + `${entry.figs ? say("{parts} and {figs}", { parts, figs: counted(entry.figs, "minifigure") }) : parts}. `
    + say("See every part, check what you own, and build with them in Brickworks.");
  const named = { name: markedName(entry.name), set: entry.set };
  const title = fitTitle([say("{name}, LEGO® set {set}: every part — Brickworks", named), say("{name}, LEGO® set {set}: every part", named),
    say("{name}, LEGO® set {set}", named)]);
  const url = `${origin}${at}${pageOf(entry)}`;
  const image = small ? `${origin}${small}` : `${origin}/share.png`;
  // The page in each language, each naming the others; English for any other.
  const alternates = [["en", ""], ...SITE_LANGS.map((code) => [code, `/${code}`]), ["x-default", ""]]
    .map(([code, where]) => `<link rel="alternate" hreflang="${code}" href="${escapeHtml(`${origin}${where}${pageOf(entry)}`)}">`)
    .join("\n");
  // Where it is: the gallery, its Sets tab, then its theme and sub-themes.
  const crumbs = [`<a href="${at}/gallery" data-press="set_crumb_gallery">${asText(say("Gallery"))}</a>`,
    `<a href="${at}/library" data-press="set_crumb_sets">${asText(say("Sets"))}</a>`,
    ...entry.theme.map((name, n) =>
      `<a data-press="set_crumb_theme" href="${at}/library?theme=${encodeURIComponent(entry.theme.slice(0, n + 1).join(" > "))}">${escapeHtml(themeSaid(name))}</a>`)]
    .join(' <span aria-hidden="true">›</span> ');
  const viewer = model ? libraryLink(model) : "";
  // Open its parts in the studio: the page's way in where LDraw modelled no
  // set to build ([kind] "cta"), else an item of More ("").
  const binHtml = (kind) => `<a${kind ? ` class="${kind}"` : ""} ${studioAttrs(binLink(entry))} data-bin data-press="set_open_parts" `
    + `title="${asText(say("Open the studio with this set's parts in its parts browser"))}">${asText(say("Open its parts in the studio"))}</a>`;
  const alt = model ? say("LDraw's 3D model of {name}", { name: entry.name })
    : photo ? say("{name}, LEGO® set {set}", { name: entry.name, set: entry.set })
    : say("Some of the parts of {name}, drawn by Brickworks", { name: entry.name });
  const pictureHtml = picture
    ? `<span class="waiting" aria-hidden="true">${asText(say("Loading its picture…"))}</span><img src="${escapeHtml(picture)}" `
      + `alt="${escapeHtml(alt)}" width="1200" height="630" fetchpriority="high" data-own-retry>`
      + `${model ? `<span class="go" aria-hidden="true">${asText(say("View in 3D"))}</span>` : ""}`
    : `<span class="none">${asText(say("No picture: Rebrickable lists no parts for it"))}</span>`;
  // Its own picture is Rebrickable's, and said so under it, short. A set
  // LDraw has a model of turns in 3D in the picture's frame (web/start3d.js,
  // as a gallery model's page does); one it has none of says so there,
  // where View in 3D would be (set3d); one with only another build of it
  // (3740-1, 3741-1) lists that under In 3D instead.
  const pictureCredit = photo
    ? `<p class="picture-credit">${asText(say("Picture:"))} <a href="${escapeHtml(creditOf(entry))}">Rebrickable</a></p>` : "";
  const pictureFoot = others.length ? pictureCredit
    : `<div class="picture-foot"><p class="no3d">${asText(say("No 3D model of this set yet"))}</p>${pictureCredit}</div>`;
  const insideHtml = inside.length
    ? `<section class="words" id="inside"${panelAttrs("inside")}><h2 class="visually-hidden" id="inside-h">${asText(say("Sets packed in it"))}</h2><ul class="pills">`
      + inside.map(([one, n]) => `<li><a class="pill" href="${at}${pageOf(one)}">${n > 1 ? `${n} × ` : ""}`
        + `${escapeHtml(titleOf(one))}</a></li>`).join("") + "</ul></section>" : "";
  const modelsHtml = others.length
    ? `<section class="words" id="models3d"${panelAttrs("models3d")}><h2 class="visually-hidden" id="models3d-h">${asText(say("In 3D"))}</h2><ul class="list">`
      + others.map((one) => `<li><a href="${at}/library/${escapeHtml(one.id)}">${escapeHtml(one.name)}</a>`
        + `${one.author ? asText(say(", modelled by {author} for LDraw's Official Model Repository", { author: one.author })) : ""}</li>`).join("")
      + "</ul></section>" : "";
  const owned = entry.lots
    ? `<section class="owned" id="owned" data-set="${escapeHtml(entry.set)}" aria-live="polite" hidden>`
      + `<h2 id="owned-h">${asText(say("Parts you own"))}</h2>${ownCountHtml(entry)}<p class="owned-said" id="owned-said"></p>`
      + `<div class="actions" id="owned-wanted" hidden><span class="note">${asText(say("What you are missing, as a wanted list:"))}</span>`
      // In one press too (uxaudit8 #4): only what they are missing, copied
      // and BrickLink's upload page opened (web/buy-parts.js).
      + `<button type="button" class="cta ghost small buy-main" data-wanted-buy>${asText(say("Add to a BrickLink wanted list"))}</button>`
      + `<button type="button" class="cta ghost small" data-wanted="bricklink">BrickLink XML</button>`
      + `<button type="button" class="cta ghost small" data-wanted="rebrickable">Rebrickable CSV</button>`
      + `<button type="button" class="cta ghost small" data-wanted="pickabrick" hidden>${asText(say("LEGO® Pick a Brick CSV"))}</button></div>`
      + `${BUY_SAID}</section>`
    : "";
  // The parts are its page's first tab, what you own of them at its top.
  // Its list's rows, lots and the colours over them, as the page will draw
  // it (listRows): their space kept, and Show all there from the start
  // where they are more than it shows. Its lots not read here, Show all is
  // there hidden for the list to show where it needs it.
  const rows = lots.length ? listRows(lots) : 0;
  const partsHtml = entry.lots
    ? `<section class="parts" id="parts"${panelAttrs("parts", true)} data-parts="${pageOf(entry)}/parts.json">`
      + `<h2 class="visually-hidden" id="parts-h">${asText(say("Parts"))}</h2>${owned}<p class="note">${asText(say("{parts} in {lots}, its minifigures' and the sets packed in it counted in, spares not",
        { parts: counted(entry.parts, "part"), lots: counted(entry.lots, "lot") }))}</p>`
      + `<div class="parts-bar"><div class="segmented" role="group" aria-label="${asText(say("Group them by"))}">`
      + `<button type="button" data-group="colour" data-press="set_group_colour" aria-pressed="true">${asText(say("Colour"))}</button>`
      + `<button type="button" data-group="kind" data-press="set_group_kind" aria-pressed="false">${asText(say("Kind"))}</button></div>`
      + buyHtml(`${pageOf(entry)}/parts.xml`, `<a href="${pageOf(entry)}/parts.xml" download rel="nofollow" data-press="parts_xml">BrickLink XML</a>`
        + `<a href="${pageOf(entry)}/parts.csv" download rel="nofollow" data-press="parts_csv">Rebrickable CSV</a>`)
      + `</div>${BUY_SAID}`
      + `<ul class="lot-list" style="min-height:${Math.min(LOTS_SHOWN, rows || entry.lots) * LOT_ROW}px"></ul>`
      + (!rows || rows > LOTS_SHOWN ? `<button type="button" class="cta ghost small" data-all data-press="set_show_all"${rows ? "" : " hidden"}>${asText(say("Show all {lots}",
        { lots: counted(entry.lots, "lot") }))}</button>` : "")
      + "</section>"
    : `<section class="parts" id="parts"${panelAttrs("parts", true)}><h2 class="visually-hidden">${asText(say("Parts"))}</h2><p class="obj-empty">`
      + `${asText(say("Rebrickable lists no parts for it: a book, gear or something else that is not built."))}</p></section>`;
  const last = entry.theme[entry.theme.length - 1];
  const nextHtml = next.length
    ? `<section class="next" id="similar" aria-labelledby="similar-h"><h2 id="similar-h">${escapeHtml(last
      ? say("More {theme}", { theme: themeSaid(last) }) : say("More sets"))}</h2>`
      + `<div class="models compact">${next.map((card) => cardHtml(card)).join("")}</div></section>` : "";
  // The copy's words, for what the page's own scripts say (web/card.js say).
  const scriptWords = words ? wordsScript(lang) : "";
  return `<!doctype html>
<html lang="${lang}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>${escapeHtml(title)}</title>
<meta name="description" content="${escapeHtml(description)}">
<link rel="canonical" href="${escapeHtml(url)}">
${alternates}
${entry.parts > 0 ? "" : '<meta name="robots" content="noindex">\n'}<meta property="og:type" content="website">
<meta property="og:site_name" content="Brickworks">
<meta property="og:title" content="${escapeHtml(title)}">
<meta property="og:description" content="${escapeHtml(description)}">
<meta property="og:url" content="${escapeHtml(url)}">
<meta property="og:image" content="${escapeHtml(image)}">
${pictureSize(small)}<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="${escapeHtml(title)}">
<meta name="twitter:description" content="${escapeHtml(description)}">
<meta name="twitter:image" content="${escapeHtml(image)}">
<link rel="icon" href="/icon.svg" type="image/svg+xml">
<link rel="icon" href="/favicon-32.png" sizes="32x32" type="image/png">
${scriptWords}${chrome.head}
<link rel="stylesheet" href="${STYLES.site}">
<link rel="stylesheet" href="${STYLES.directory}">
<link rel="stylesheet" href="/view3d.css">
<script src="/model-page.js" type="module"></script>
<script src="/set-page.js" type="module"></script>
<script src="/keep.js" type="module"></script>
<script src="/follow.js" type="module"></script>
${structured(origin, entry, small, description, at)}
</head>
<body data-set="${escapeHtml(entry.set)}">
<a class="skip" href="#main">${asText(say("Skip to content"))}</a>
${chrome.header}
<main id="main">
<article class="wrap wide model-page set-page" data-set="${escapeHtml(entry.set)}"${model ? ` data-model="${escapeHtml(model.id)}"` : ""}>
  <nav class="crumbs" aria-label="${asText(say("Where it is"))}">${crumbs}</nav>
  <div class="top">
    <div class="media">
    ${viewer ? `<a class="picture" ${studioAttrs(viewer)} data-press="set_view_3d" aria-label="${asText(say("View {name} in 3D", { name: entry.name }))}" `
      + `data-scene="/library/${escapeHtml(model.id)}/scene.json" data-parts="${Number(model.parts) || 0}">${pictureHtml}</a>`
    : `<div class="picture${photo ? " photo" : ""}">${pictureHtml}</div>`}
    ${pictureFoot}
    </div>
    <div class="side">
      <h1 class="obj-title"${entry.name.length > 48 ? ` title="${escapeHtml(entry.name)}"` : ""}>${escapeHtml(entry.name)}</h1>
      <p class="modelled">${escapeHtml(entry.year ? say("LEGO® set {set}, from {year}", { set: entry.set, year: entry.year })
        : say("LEGO® set {set}", { set: entry.set }))}</p>
      ${model ? modellerHtml(model, at) : ""}
      <div class="actions">
        ${model ? `<a class="cta" ${studioAttrs(libraryLink(model, true))} data-build3d data-press="set_build_it" title="${asText(say("Open LDraw's 3D model of it in Brickworks at its first step, and build it step by step"))}">${asText(say("Build it"))}</a>
        <a class="cta ghost" href="${escapeHtml(`${at}/library/${model.id}/steps`)}" data-steps-page data-press="set_steps" title="${asText(say("Follow its steps in 3D on a page of their own: no app to install"))}">${asText(say("Step by step in 3D"))}</a>`
    : entry.lots ? binHtml("cta") : ""}
      </div>
      ${keepBarHtml(entry, { more: `${model ? `<a ${studioAttrs(viewer)} data-version data-press="set_own_version" title="${asText(say("Open a copy of it in Brickworks, credited to whoever modelled it: change it, publish it, and it is listed on this page"))}">${asText(say("Make your own version"))}</a>`
        + (entry.lots ? binHtml("") : "") : ""}${entry.lots ? `<a ${studioAttrs(designLink(entry, lots))} data-design data-press="set_design" hidden title="${asText(say("Open the studio with the assistant on and a brief naming these parts, for your own AI to design with"))}">${asText(say("Design with these parts"))}</a>` : ""}` })}
      ${instructionsHtml(entry)}
      <ul class="facts pills">${facts(entry, model, at)}</ul>
    </div>
    <div class="rest">
  <div class="obj-panels">
  ${tabsHtml([{ key: "parts", name: say("Parts"), n: entry.parts, press: "set_tab_parts" },
    model && { key: "asks", name: say("Ask the builders"), press: "set_tab_asks" },
    others.length && { key: "models3d", name: say("In 3D"), n: others.length, press: "set_tab_models3d" },
    inside.length && { key: "inside", name: say("Sets packed in it"), n: inside.length, press: "set_tab_inside" }],
  { label: say("About this set"), extra: "page-tabs" })}
  ${partsHtml}
  ${model ? asksHtml(entry, model) : ""}
  ${modelsHtml}
  ${insideHtml}
  </div>
  <section class="words set-credit" id="about" aria-labelledby="about-h"><h2 class="visually-hidden" id="about-h">${asText(say("About this page"))}</h2>
    <p class="credit">${sayHtml("Set and inventory data: {rebrickable}.", { rebrickable: `<a href="${CREDIT.url}">Rebrickable</a>` })}${photo
    ? ` ${sayHtml("The set's picture is {rebrickable}.", { rebrickable: `<a href="${escapeHtml(creditOf(entry))}">${asText(say("Rebrickable's"))}</a>` })}`
    : ""} ${asText(say("The parts are drawn by Brickworks from LDraw's geometry."))} ${asText(say("LEGO® is a trademark of the LEGO Group, which does not sponsor, authorise or endorse this site."))}</p></section>
    </div>
  </div>
  ${nextHtml}
</article>
</main>
${chrome.footer}
</body>
</html>`;
}

/// Ask the builders (hubask, supabase/set_asks.sql): the tab's panel, the
/// second, as a model's Comments are. Filled by web/set-page.js, which asks
/// for the set's questions (api/_talk.js talkSetAsks): the box to ask about a
/// step of LDraw's model of it, the step seen in 3D before it is asked, and
/// what was asked here, newest first, each saying whether it was answered.
function asksHtml(entry, model) {
  return `<section class="set-asks" id="asks"${panelAttrs("asks")} data-set="${escapeHtml(entry.set.toLowerCase())}" `
    + `data-library="${escapeHtml(model.id)}" aria-busy="true"><h2 class="visually-hidden" id="asks-h">${asText(say("Ask the builders"))}</h2>`
    + `<p class="note set-asks-lede">${asText(say("Stuck on a step? Ask everybody who built a version of this set. They hear of it, "
      + "and an answer can point at the part in 3D."))}</p>`
    + `<div class="set-asks-body"><p class="note set-asks-wait">${asText(say("Getting the questions asked here…"))}</p></div></section>`;
}

/// The sitemap files of the sets' pages: their number, and each one's URLs
/// (every set Rebrickable lists parts for: a page of nothing is not one a
/// search should find); in [lang]'s copies (/de/library/set/<n>) for one
/// of SITE_LANGS, each language's files its own, so a search finds every
/// copy and each page names the others itself (hreflang).
export function sitemapSets(sets, origin, lang = "en") {
  const at = SITE_LANGS.includes(lang) ? `/${lang}` : "";
  const listed = sets.filter((entry) => entry.parts > 0);
  const files = [];
  for (let from = 0; from < listed.length; from += SITEMAP_SETS) {
    files.push(listed.slice(from, from + SITEMAP_SETS).map((entry) => `${origin}${at}${pageOf(entry)}`));
  }
  return files;
}

// ---------------------------------------------------------------------------
// A theme's own page (seo2, 2026-12-10): /library?theme=<path>, the library
// as it opens on that theme, drawn here so a crawler reads it before any
// script runs. Every set was more than three clicks from the home: /library
// and its lists are drawn by web/library.js, so a search engine found a set
// only through a model's pill or the sitemaps (seoaudit). Now /library
// names every top theme as a link (themesHtml, filled in by
// tools/web/library_themes.mjs at deploy), and a theme's page lists every
// set of it by year (yearsHtml): home > /library > a theme > a set.

/// Where /library's every theme goes (tools/browse_pages.py THEMES_MARK).
export const THEMES_MARK = "<!--set-themes-->";

/// A theme's name as an address carries it: encodeURIComponent and its
/// apostrophe too, so "Pharaoh's Quest" is %27 in a link and never &#39;
/// once the link is made safe for HTML, which a checker that reads the
/// address as written (tools/web/site_check.mjs) took for a fragment.
const themeAsked = (theme) => encodeURIComponent(theme).replace(/['()*!]/g, (c) => `%${c.charCodeAt(0).toString(16).toUpperCase()}`);

/// A theme's own page, [theme] a path ("Star Wars", "Star Wars > Ultimate
/// Collector Series"), in [at] ("" or "/de"), its page [n].
export const hubOf = (theme, at = "", n = 1) => `${at}/library?theme=${themeAsked(theme)}${n > 1 ? `&page=${n}` : ""}`;

/// The path of themes [theme] asks, each a top theme's or one inside it.
const pathOf = (theme) => String(theme || "").split(">").map((one) => one.trim()).filter(Boolean);

/// Every set of the path [path] that has parts (what a browse lists, and the
/// sitemaps), as the catalogue holds them.
const setsOfPath = (sets, path) => sets.filter((entry) => entry.parts > 0 && path.length
  && path.every((name, at) => entry.theme[at] === name));

/// Whether [theme] is a path of the catalogue's: some set with parts has it.
export const isTheme = (sets, theme) => setsOfPath(sets, pathOf(theme)).length > 0;

/// /library's every top theme, each a link to its own page and how many
/// sets it has, by name: what a crawler follows to every set.
export function themesHtml(sets, at = "") {
  const tree = themeTree(sets);
  if (!tree.length) return "";
  return `<section class="wrap wide set-themes" aria-labelledby="set-themes-h" data-list="sets">`
    + `<h2 id="set-themes-h">${asText(say("Every theme"))}</h2><ul class="pills">`
    + tree.map((one) => `<li><a class="pill" data-press="lib_theme" href="${escapeHtml(hubOf(one.name, at))}">${escapeHtml(themeSaid(one.name))}`
      + ` <span class="n">${escapeHtml(number(one.n))}</span></a></li>`).join("")
    + "</ul></section>";
}

/// Every set of [theme] with parts, by year, newest first, each its number
/// and name, a link to its page: the theme's whole shelf in one place.
export function yearsHtml(sets, theme, at = "") {
  const path = pathOf(theme);
  const by = new Map();
  for (const entry of setsOfPath(sets, path)) {
    if (!by.has(entry.year)) by.set(entry.year, []);
    by.get(entry.year).push(entry);
  }
  if (!by.size) return "";
  const said = path.map(themeSaid).join(" > ");
  // Its theme said as web/library.js asks it, which hides it for another.
  return `<section class="wrap wide set-years" aria-labelledby="set-years-h" data-list="sets" data-theme="${escapeHtml(path.join(" > "))}">`
    + "<style>.set-years h3{margin:var(--s-4) 0 var(--s-2);font-size:var(--t-body)}"
    + ".set-years .set-index{display:flex;flex-wrap:wrap;gap:var(--s-1) var(--s-4);margin:0;padding:0;list-style:none;font-size:var(--t-small)}</style>"
    + `<h2 id="set-years-h">${asText(say("Every {theme} set, by year", { theme: said }))}</h2>`
    + [...by.keys()].sort((a, b) => b - a).map((year) => `<h3>${year || "–"}</h3><ul class="set-index">`
      + by.get(year).sort(byNumber).map((entry) => `<li><a data-press="lib_year_set" href="${escapeHtml(`${at}${pageOf(entry)}`)}">${escapeHtml(titleOf(entry))}</a></li>`)
        .join("") + "</ul>").join("")
    + "</section>";
}

/// Whether [ask] (askSets) asks the theme's page itself, page and all, and
/// nothing narrower: the page a search engine keeps; any other question
/// about the theme is a copy of it (its canonical is the theme's page).
export const plainHub = (ask) => !ask.q && !ask.decade && !ask.year && !ask.size && !ask.model && !ask.figs && ask.sort === FIRST_SORT;

/// A theme's page: /library's own page ([shell], web/library.html or its
/// copy in [lang]) with its head the theme's, the theme's page [found]
/// (searchCatalog) of [cards] (their HTML) in place of the skeletons, the
/// pager's numbered links, and on its first page every set of the theme by
/// year; /library's every theme under it. [origin] the site's; [plain]
/// whether it is the theme's page itself (plainHub).
export function hubHtml(shell, { origin, theme, sets, found, cards, lang = "en", plain = true }) {
  const at = SITE_LANGS.includes(lang) ? `/${lang}` : "";
  const path = pathOf(theme);
  // The head says a theme the LEGO Group names for itself ("LEGO Art",
  // "LEGO Brand Store") without its "LEGO": the line round it says LEGO®
  // already, and "LEGO® Art" is the Group's line only as "LEGO® Art sets",
  // which German's "Art-Sets" never is (tools/trademarks.py, seo_audit).
  const said = markedName(path.map(themeSaid).join(" > ")).replace(/^LEGO®\s+/, "");
  const n = found.page;
  const page = (one) => (one > 1 ? `${say("Page {n}", { n: number(one) })} · ` : "");
  const title = fitTitle([say("{theme} sets · Every LEGO® set and its parts, in Brickworks", { theme: said }),
    say("{theme} sets · Every LEGO® set and its parts", { theme: said }), say("{theme}: every LEGO® set", { theme: said })]
    .map((one) => `${page(n)}${one}`));
  const description = `${page(n)}${say("Every LEGO® {theme} set there is, {sets}, each with its whole parts list drawn by Brickworks.",
    { theme: said, sets: counted(found.total, "set") })}`;
  // Each address of the head (its canonical, its copies, its card's) the
  // theme's, at the page shown; a narrower question's canonical the theme's.
  const own = (lead) => `${origin}${lead}/library?theme=${themeAsked(theme)}${plain && n > 1 ? `&amp;page=${n}` : ""}`;
  const [head, body] = [shell.slice(0, shell.indexOf("</head>")), shell.slice(shell.indexOf("</head>"))];
  let top = head
    .replace(/<title>[^<]*<\/title>/, `<title>${escapeHtml(title)}</title>`)
    .replace(/(<meta (?:name|property)="(?:description|og:description|twitter:description)" content=")[^"]*(")/g,
      (all, open, close) => `${open}${escapeHtml(description)}${close}`)
    .replace(/(<meta (?:name|property)="(?:og:title|twitter:title)" content=")[^"]*(")/g, (all, open, close) => `${open}${escapeHtml(title)}${close}`)
    .replace(/((?:href|content)=")https:\/\/brickworks\.diy((?:\/(?:de|fr|es))?)\/library(")/g, (all, open, lead, close) => `${open}${own(lead)}${close}`);
  top += pagerLinks({ at: plain ? n : 1, more: plain && n < found.pages, href: (one) => `${origin}${hubOf(theme, at, one)}` });
  let out = top + body;
  out = out.replace(/(<div id="models">)\s*(?:<div class="skeleton-card skeleton"[^\n]*\n\s*)+<\/div>/, (all, open) => `${open}\n${cards}\n\t\t\t</div>`);
  out = out.replace(/(<p class="note found-said" id="found-said"[^>]*>)(<\/p>)/, (all, open, close) => `${open}${escapeHtml(counted(found.total, "set"))}${close}`);
  const pager = pagerHtml({ id: "models", first: n, last: n, shown: found.sets.length, pages: found.pages, total: found.total,
    size: PER_PAGE, noun: ["set", "sets"], href: (one) => hubOf(theme, at, one) });
  out = out.replace(/<p class="pager-earlier" data-pager-earlier="models"[^>]*>[\s\S]*?<\/p>/, pager.earlier);
  out = out.replace(/<nav class="pager" data-pager="models"[\s\S]*?<\/nav>/, pager.after);
  const index = plain && n === 1 ? yearsHtml(sets, theme, at) : "";
  return out.replace(THEMES_MARK, `${index}${themesHtml(sets, at)}`);
}
