// The site's one search, in every page's header (headsearch, 2026-12-06;
// docs/APP_UX14.md block 3): what a builder types, answered as they type it
// in six groups, builds, builders, sets, minifigures (collect1), Talk's
// threads and the docs, the
// group that matches best first. GitHub, Printables and Reddit put one box
// atop every page; until this, a visitor on a model's page, a profile or
// Talk could not search the site at all.
//
// api/share.js op=suggest asks each place what it finds (the gallery's
// search, the catalogue's, Talk's, the docs' index) and hands what came
// back here. Every group is read with the same engine (api/_search.js), so
// "deathstar" and "milenium falcon" mean the same in all five, and its
// rank is its best row's: a set's number asked, then a name typed whole,
// then every word in a name, then every word anywhere, then some of them.
// Two groups that rank alike keep the order a builder looks in: builds,
// builders, sets, Talk, docs. Pure: no fetch, no clock.

import { SMALL, byKey, fold, search, stem, wordsOf } from "./_search.js";
import { threadPath } from "./_talk.js";

/// The groups, in the order two that match alike are shown.
export const KINDS = ["builds", "builders", "sets", "figs", "talk", "docs"];
/// Rows a group shows as the box is typed in, and on the results page.
export const EACH = 4;
export const EACH_ALL = 24;
/// The most characters a search reads.
export const MOST = 100;

/// What was typed, as it is asked: no zero-width characters, every run of
/// spaces (a no-break one too) one space, at most MOST characters.
export function askedOf(typed) {
  return String(typed ?? "").replace(/[​-‍⁠﻿]/g, "").replace(/\s+/g, " ").trim().slice(0, MOST);
}

const MODEL = /^[A-Za-z0-9]{10}$/;
const HANDLE = /^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$/;
const SET_PAGE = /^\/library\/set\/[A-Za-z0-9][A-Za-z0-9.-]{0,29}$/;
const FIG_PAGE = /^\/library\/fig\/fig-[0-9]{6}$/;
const LDRAW_SET = /^[a-z]{2,8}-[A-Za-z0-9_-]{1,120}$/;
const DOCS = /^\/docs(?:\/[a-z0-9-]+)?(?:#[\w-]+)?$/;

/// A row's picture, as web/card.js pictureOf finds a card's: only this
/// site's own addresses.
function pictureOf(model) {
  if (model?.library) {
    const own = String(model.library.picture || "");
    return /^\/library\/[A-Za-z0-9._/-]+$/.test(own) ? own : LDRAW_SET.test(String(model.id || "")) ? `/library/${model.id}.webp` : "";
  }
  const version = typeof model?.thumb === "string" ? (model.thumb.split("?v=")[1] || "") : "";
  return model?.thumb ? `/m/${model.id}.webp${/^[a-z0-9]+$/.test(version) ? `?v=${version}` : ""}`
    : model?.image ? `/m/${model.id}.png` : "";
}

/// [rows] in the engine's order for [q] (each {item, ...} as [itemOf]
/// makes it for the engine), with how well the best one matches: {rows,
/// rank}, rank [near, tier, -quality] (lower first) or null for none.
/// [keepOrder]: the rows stay in the order they came in (the place asked
/// ranked them already: a set's by size, which the engine here cannot see),
/// only those the engine finds kept, and the rank is still the best's.
export function ranked(q, rows, itemOf, { keepOrder = false } = {}) {
  if (!rows.length) return { rows: [], rank: null };
  const items = rows.map((row, at) => ({ ...itemOf(row), at }));
  const answer = search(items, q);
  if (!answer.found.length) return { rows: [], rank: null };
  const found = [...answer.found].sort((a, b) => byKey(a, b) || a.at - b.at);
  const best = found[0].key;
  // The key is [(-matched when near,) gear, tier, theme, exact, -quality, -soft].
  // Then whether its words hold every word as typed: "microscale" is Talk's
  // Microscale before a set the engine read as "micro scale".
  const said = new Set(wordsOf([found[0].item.name, ...(found[0].item.theme || [])].join(" ")).map(stem));
  const typed = wordsOf(q).filter((word) => !SMALL.has(word)).map(stem);
  const literal = typed.length && typed.every((word) => said.has(word)) ? 0 : 1;
  const rank = [answer.near ? 1 : 0, best[best.length - 5], best[best.length - 2], literal];
  const kept = keepOrder ? [...found].sort((a, b) => a.at - b.at) : found;
  return { rows: kept.map((one) => rows[one.at]), rank };
}

/// Two ranks, lower first; none last.
function byRank(a, b) {
  if (!a || !b) return (a ? 0 : 1) - (b ? 0 : 1);
  for (let i = 0; i < a.length; i += 1) if (a[i] !== b[i]) return a[i] - b[i];
  return 0;
}

/// The words of [q] that ask for something, for a builder's name: two
/// letters or more.
const wordsAsked = (q) => wordsOf(q).filter((word) => word.length > 1);

/// The groups for [q] from what each place found: [models] the gallery's
/// cards (api/share.js gallery), [sets] the catalogue's (catalogList), each
/// with its page, [threads] Talk's (talk2_list), [docs] the docs' index
/// rows ({p, s, h, u}: /docs/search.json). [each] rows a group at most.
/// Each group {kind, rows, total}, every row {href, name, ...} as the box
/// draws it; only the groups with a row, the best first.
export function suggestGroups(q, { models = [], sets = [], figs = [], threads = [], docs = [] } = {}, each = EACH) {
  const asked = askedOf(q);
  if (asked.length < 2) return [];
  const groups = [];
  // Builds: a listed model's name first, its maker's name and tags after.
  const builds = ranked(asked, (models || []).filter((m) => m && MODEL.test(String(m.id))), (m) => ({
    name: String(m.name || ""), theme: [String(m.by?.name || m.author || ""), ...(Array.isArray(m.tags) ? m.tags.map(String) : [])],
  }));
  groups.push({ kind: "builds", rank: builds.rank, rows: builds.rows.map((m) => ({
    href: `/m/${m.id}`, name: String(m.name || ""), by: String(m.by?.name || m.author || ""), picture: pictureOf(m),
  })) });
  // Builders: those who made a listed build, whose name or handle says
  // what was typed (no profile is read that is not on a public build:
  // api/people.js peopleFind is for the signed in alone).
  const words = wordsAsked(asked);
  const makers = [];
  for (const m of models || []) {
    const by = m?.by;
    if (!by || !HANDLE.test(String(by.handle || "")) || makers.some((one) => one.handle === by.handle)) continue;
    const named = fold(`${by.name || ""} ${by.handle}`);
    if (words.some((word) => named.includes(word))) makers.push(by);
  }
  const builders = ranked(asked, makers, (by) => ({ name: String(by.name || by.handle), theme: [by.handle] }));
  // A builder's handle or whole name typed is that builder, as a set's
  // number typed is that set: before their builds, which only their name
  // as maker found.
  const whole = fold(asked).replace(/[^\p{L}\p{N}]+/gu, "");
  const named = makers.some((by) => by.handle.replace(/-/g, "") === whole
    || fold(by.name || "").replace(/[^\p{L}\p{N}]+/gu, "") === whole);
  groups.push({ kind: "builders", rank: named ? [0, 0, -1, 0] : builders.rank, rows: builders.rows.map((by) => ({
    href: `/u/${by.handle}`, name: String(by.name || by.handle), handle: by.handle, picture: String(by.picture || ""),
  })) });
  // Sets: in the catalogue's own order (biggest of the best first).
  const catalogue = ranked(asked, (sets || []).filter((m) => m?.library), (m) => ({
    name: String(m.name || ""), theme: [String(m.library.theme || "")], set: String(m.library.set || ""), year: m.library.year,
    parts: m.library.parts,
  }), { keepOrder: true });
  groups.push({ kind: "sets", rank: catalogue.rank, rows: catalogue.rows.map((m) => ({
    href: SET_PAGE.test(String(m.library.page || "")) ? m.library.page : `/library/${m.id}`, name: String(m.name || ""),
    number: String(m.library.set || ""), picture: pictureOf(m),
  })) });
  // Minifigures (collect1): in the catalogue's own order, as the sets.
  const figures = ranked(asked, (figs || []).filter((m) => m?.figure && FIG_PAGE.test(String(m.figure.page || ""))), (m) => ({
    name: String(m.name || ""), theme: [String(m.figure.theme || "")], set: String(m.figure.fig || ""), year: m.figure.year,
  }), { keepOrder: true });
  groups.push({ kind: "figs", rank: figures.rank, rows: figures.rows.map((m) => ({
    href: m.figure.page, name: String(m.name || "").split(",")[0].trim() || String(m.name || ""),
    number: [m.figure.theme, Number(m.figure.year) || ""].filter(Boolean).join(" · "),
    picture: /^\/library\/fig\/fig-[0-9]{6}\.webp$/.test(String(m.figure.picture || "")) ? m.figure.picture : "",
  })) });
  // Talk: a thread's title; Talk found it by its posts too, so one whose
  // title does not say it still comes, after those whose title does.
  const titled = ranked(asked, (threads || []).filter((t) => t && Number(t.id) > 0), (t) => ({ name: String(t.title || "") }));
  const rest = (threads || []).filter((t) => t && Number(t.id) > 0 && !titled.rows.includes(t));
  groups.push({ kind: "talk", rank: titled.rank || (rest.length ? [1, 3, -0.5, 1] : null), rows: [...titled.rows, ...rest].map((t) => ({
    href: threadPath(t), name: String(t.title || ""), replies: Math.max(0, Number(t.replies) || 0),
  })) });
  // The docs: a section's heading, or a page's title, with its page's.
  const read = ranked(asked, (docs || []).filter((row) => row && DOCS.test(String(row.u || ""))), (row) => ({
    name: String(row.h || row.p || ""), theme: [String(row.p || ""), String(row.s || "")],
  }));
  groups.push({ kind: "docs", rank: read.rank, rows: read.rows.map((row) => ({
    href: row.u, name: String(row.h || row.p), page: row.h ? String(row.p || "") : "",
  })) });
  return groups.filter((group) => group.rows.length)
    .sort((a, b) => byRank(a.rank, b.rank) || KINDS.indexOf(a.kind) - KINDS.indexOf(b.kind))
    .map((group) => ({ kind: group.kind, total: group.rows.length, rows: group.rows.slice(0, each) }));
}
