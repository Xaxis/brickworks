// The directory of shared models (2026-10-13): what the gallery's list,
// a model's page and publishing share about it. supabase/directory.sql has
// the columns and the functions behind it; api/share.js is the endpoint.
//
// Every word here that a page shows was typed by a stranger — a name, a
// credit, a description, a tag — so each is checked at this edge (one
// printable line, or for a description printable lines, all capped), and
// escaped by whatever puts it on a page.

import { createHash, createHmac } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { ASSISTANT_TAGS, MADE_WITH, madePublic, motionsHtml, say } from "./_card.js";
import { SMALL, fold, readQuery, stem } from "./_search.js";
import { gateOfModel } from "./_showcase.js";

/// The kinds of model the gallery filters by. The same ids, in the same
/// order, as src/net/model_kinds.gd, which guesses one from a model's name
/// and tags with the subject vocabulary (SubjectWords) for its owner to
/// change in the Share panel; share_probe holds the two lists together.
export const KINDS = [
  { id: "castle", label: "Castles and fantasy" },
  { id: "space", label: "Space" },
  { id: "vehicle", label: "Vehicles" },
  { id: "town", label: "Town and buildings" },
  { id: "architecture", label: "Architecture" },
  { id: "mechanism", label: "Mechanisms" },
  { id: "robot", label: "Robots and machines" },
  { id: "nature", label: "Animals and nature" },
  { id: "figure", label: "Figures and characters" },
  { id: "art", label: "Art and mosaics" },
  { id: "other", label: "Something else" },
];
const KIND_IDS = new Set(KINDS.map((k) => k.id));
export const kindLabel = (id) => (KINDS.find((k) => k.id === id) || {}).label || "";

/// What a model's owner may let others do with it, chosen in the Share
/// panel; CC BY unless they choose otherwise. A model shared before there
/// was a choice has none (null), and its page says so rather than say it
/// is licensed.
export const LICENCES = {
  "cc-by-4.0": {
    name: "CC BY 4.0",
    url: "https://creativecommons.org/licenses/by/4.0/",
    says: "Anyone may share it, change it and build on it, for any purpose, as long as they credit",
  },
  "cc-by-sa-4.0": {
    name: "CC BY-SA 4.0",
    url: "https://creativecommons.org/licenses/by-sa/4.0/",
    says: "Anyone may share it, change it and build on it, as long as they credit it and share what they make under the same licence. Credit",
  },
  "all-rights-reserved": {
    name: "All rights reserved",
    url: "",
    says: "Look at it and build it for yourself; ask before sharing a copy or a version of it. Made by",
  },
  // Somebody else's model from LDraw's Official Model Repository, under
  // its own licence: LDraw's CCAL 2.0 is CC BY 2.0 (its CAreadme.txt).
  // Not offered in the Share panel; the house's shelf from the LDraw
  // library is shared under it (supabase/modelled_by.sql).
  "cc-by-2.0": {
    name: "CC BY 2.0",
    url: "https://creativecommons.org/licenses/by/2.0/",
    says: "Anyone may share it, change it and build on it, for any purpose, as long as they credit",
  },
};

/// Where a model somebody else made comes from, as the app's library
/// credits it (src/net/model_library.gd FROM), and where its page is.
export const LDRAW_FROM = "LDraw's Official Model Repository";
const LDRAW_PAGE = "https://library.ldraw.org/";

/// Who modelled a model its sharer did not make, as kept with its row
/// (supabase/modelled_by.sql), found in the app's own Library, never taken
/// from the file (api/_omr_credit.js): {name, page}, and changed: true when
/// its sharer changed it; null for a model they made.
export function modelledByOf(said) {
  if (!said || typeof said !== "object") return null;
  const name = typeof said.name === "string" ? said.name.replace(/\s+/g, " ").trim() : "";
  const page = typeof said.page === "string" && said.page.startsWith(LDRAW_PAGE) && said.page.length <= 200
    ? said.page : "";
  if (!name || name.length > 80 || !page) return null;
  return { name, page, ...(said.changed === true ? { changed: true } : {}) };
}

/// The gallery's sizes, by part count.
export const SIZES = {
  small: { most: 199, label: "Small, under 200 parts" },
  medium: { least: 200, most: 999, label: "Medium, 200 to 999 parts" },
  large: { least: 1000, label: "Large, 1,000 parts or more" },
};
export const SORTS = {
  newest: "Newest", views: "Most viewed", likes: "Most liked", remixes: "Most remixed",
  // Built to the last step, once per device (supabase/builds.sql).
  builds: "Most built",
  // By SCORE (supabase/discovery.sql gallery_score).
  top: "Top builds",
};

/// Top's time windows (docs/SOCIAL.md D6): the builds finished and the
/// remixes listed in the past [days], with the Tested mark, as this week's
/// pick weighs its week (supabase/gallery_tabs.sql gallery_models). All
/// time is none.
export const WINDOWS = { week: { days: 7, label: "This week" }, month: { days: 30, label: "This month" } };

/// How a model was made (D7): as its app said when it was published
/// (supabase/made_with.sql, web/card.js madeOf), and for a model whose app
/// did not, as its tags say: with the assistant or Brickify (web/card.js
/// ASSISTANT_TAGS, the same two the SQL reads), or by hand, every other;
/// only where its owner chose to show it (supabase/made_with_shown.sql):
/// a model they did not say of is in Hand-built, never told apart.
export const MADES = { hand: "Hand-built", assistant: "With the assistant" };
export { ASSISTANT_TAGS };

/// The sorts only a signed-in person with a collection is offered (the list
/// asked with mine=1): the largest share of its parts they own first
/// (supabase/discovery.sql directory_models, api/_owned.js).
export const MINE_SORTS = { owned: "Parts I own" };

/// The share of a model's pieces the gallery's "I can build now" asks the
/// asker's collection to hold (canbuild, can=1): nine in ten, the rest a
/// few bricks to find or buy, which the model's page lists.
export const CAN_BUILD = 0.9;

/// Whether a card's share ([owned]: {pieces, have}) is one "I can build
/// now" lists.
export const canBuild = (owned) => Boolean(owned) && Number(owned.pieces) > 0
  && Number(owned.have) >= CAN_BUILD * Number(owned.pieces);

/// What Top builds and this week's pick weigh: a build finished, a remix,
/// the Tested mark. supabase/discovery.sql gallery_score is the sum; these
/// are its weights, for the page to say, and tests/test_discovery.py holds
/// the two together.
export const SCORE = { builds: 3, remixes: 2, tested: 5 };

/// How many cards the small builds' shelf shows (op=shelves). The shelf is
/// the Size filter's Small, SIZES.small: one meaning of small on the page.
export const SHELF = 8;

export const MAX_DESCRIPTION = 1000;
export const MAX_TAGS = 8;
const MAX_TAG = 24;
const MAX_QUERY = 100;

export class Unacceptable extends Error {
  constructor(message, status = 400) {
    super(message);
    this.status = status;
  }
}

// ---------------------------------------------------------------------------
// What an owner says about a model.

/// A description: printable lines, at most MAX_DESCRIPTION characters,
/// runs of blank lines made one; null for none.
export function cleanDescription(given) {
  if (given === undefined) return undefined;
  if (given === null || given === "") return null;
  if (typeof given !== "string") throw new Unacceptable("a description is text");
  const text = given.replace(/\r\n?/g, "\n")
    .replace(/[\u0000-\u0008\u000b-\u001f\u007f​-‏‪-‮⁦-⁩]+/g, " ")
    .split("\n").map((line) => line.replace(/\s+/g, " ").trim()).join("\n")
    .replace(/\n{3,}/g, "\n\n").trim();
  if (text.length > MAX_DESCRIPTION) {
    throw new Unacceptable(`a description is at most ${MAX_DESCRIPTION} characters; this one is ${text.length}`);
  }
  return text || null;
}

/// One tag: lower case, letters, digits, spaces and hyphens, 2 to 24
/// characters; "" when nothing of it is left.
export function cleanTag(given) {
  return String(given).toLowerCase().normalize("NFC")
    .replace(/[^\p{L}\p{N} -]+/gu, " ").replace(/\s+/g, " ").replace(/^[ -]+|[ -]+$/g, "")
    .slice(0, MAX_TAG).replace(/[ -]+$/g, "");
}

/// Tags, given as a list or as words between commas: each cleaned, the
/// same one once, at most MAX_TAGS.
export function cleanTags(given) {
  if (given === undefined) return undefined;
  if (given === null || given === "") return [];
  const list = typeof given === "string" ? given.split(",") : given;
  if (!Array.isArray(list) || list.some((tag) => typeof tag !== "string")) {
    throw new Unacceptable("tags are a list of words, or words between commas");
  }
  const tags = [...new Set(list.map(cleanTag).filter((tag) => tag.length >= 2))];
  if (tags.length > MAX_TAGS) throw new Unacceptable(`at most ${MAX_TAGS} tags; that is ${tags.length}`);
  return tags;
}

export function cleanKind(given) {
  if (given === undefined) return undefined;
  if (given === null || given === "") return null;
  if (typeof given !== "string" || !KIND_IDS.has(given)) {
    throw new Unacceptable(`a kind is one of ${[...KIND_IDS].join(", ")}`);
  }
  return given;
}

export function cleanLicence(given) {
  if (given === undefined) return undefined;
  if (typeof given !== "string" || !Object.hasOwn(LICENCES, given)) {
    throw new Unacceptable(`a licence is one of ${Object.keys(LICENCES).join(", ")}`);
  }
  return given;
}

// ---------------------------------------------------------------------------
// What a model is, read from its file: which of its parts are Technic, and
// which make it move.

let facts = null;

/// From the catalogue the app is built with: every Technic part, and the
/// parts that make a mechanism — gears, worms, differentials, motors,
/// actuators, chains. The sub-parts a part is drawn from (names starting
/// "~") are neither.
export function derivePartFacts(catalogue) {
  const technic = [];
  const mechanism = [];
  const MOVES = /\b(gear|gears|worm|differential|turntable|motor|crankshaft|chain link|gearbox|actuator|pneumatic|pump)\b/i;
  const moved = [];
  for (const part of catalogue.parts || []) {
    const name = String(part.name || "");
    // A number LDraw retired for another still names that part in older
    // files: 3648 is the 24-tooth gear, 3648b now.
    if (part.moved_to) moved.push([part.id, String(part.moved_to)]);
    if (name.startsWith("~") || /sticker/i.test(String(part.category || ""))) continue;
    const category = String(part.category || "");
    if (category === "Technic") technic.push(part.id);
    if ((category === "Technic" || category === "Electric") && MOVES.test(name)) mechanism.push(part.id);
  }
  const isTechnicPart = new Set(technic);
  const moves = new Set(mechanism);
  for (const [from, to] of moved) {
    if (isTechnicPart.has(to)) technic.push(from);
    if (moves.has(to)) mechanism.push(from);
  }
  return { technic: technic.sort(), mechanism: mechanism.sort() };
}

/// The part facts: beside this file in a deployment (deploy.sh writes them
/// with tools/web/part_facts.mjs), worked out from the catalogue in a
/// checkout, and none at all where there is neither — then nothing is
/// said to be Technic, rather than everything said not to be.
export function partFacts() {
  if (facts) return facts;
  for (const [where, derive] of [["./_part_facts.json", false], ["../assets/generated/catalogue.json", true]]) {
    const url = new URL(where, import.meta.url);
    if (!existsSync(url)) continue;
    const raw = JSON.parse(readFileSync(url, "utf8"));
    const made = derive ? derivePartFacts(raw) : raw;
    facts = { known: true, technic: new Set(made.technic), mechanism: new Set(made.mechanism) };
    return facts;
  }
  facts = { known: false, technic: new Set(), mechanism: new Set() };
  return facts;
}

/// Whether a model is Technic or a mechanism, from how many of its parts
/// are which: two or more parts that make it move, or Technic for a
/// quarter of it and ten parts at least. Null when the catalogue is not
/// here to say.
export function isTechnic(parts, technicParts, movingParts) {
  if (!partFacts().known) return null;
  return movingParts >= 2 || (technicParts >= 10 && technicParts * 4 >= parts);
}

// ---------------------------------------------------------------------------
// The gallery's question.

/// One word of a search as a tsquery's prefix: its singular ("castles"
/// finds a castle), at most 30 letters.
function prefixOf(word) {
  let one = word;
  if (one.length > 4 && /(ses|xes|zes|ches|shes)$/.test(one)) one = one.slice(0, -2);
  else if (one.length > 3 && /s$/.test(one) && !/ss$/.test(one)) one = one.slice(0, -1);
  return `${one.slice(0, 30)}:*`;
}

/// What a search box's words ask, as a tsquery over directory_words: each
/// word of two letters or more a prefix, all of them wanted but the small
/// ones (api/_search.js SMALL: "the", "lego"). A plural
/// asks for its singular ("castles" finds a castle), and nothing but
/// letters and digits ever reaches the query.
///
/// With [vocabulary] (the catalogue's words, api/_search.js indexOf), each
/// is as forgiving as the library's search (search, 2026-10-30): a word
/// without its accents too ("pokemon"), two words run together as written
/// apart ("spaceship" finds space ship), two written apart as one ("fire
/// truck" finds firetruck), and a word no set has as the word it nearly is
/// ("milenium" finds millennium).
export function searchWords(given, vocabulary = null) {
  const text = String(given || "").slice(0, MAX_QUERY).toLowerCase().normalize("NFC");
  const all = [...new Set((text.match(/[\p{L}\p{N}]+/gu) || []).filter((word) => word.length >= 2))];
  // Small words narrow nothing ("the", "lego"), unless there is nothing else.
  const words = (all.some((word) => !SMALL.has(word)) ? all.filter((word) => !SMALL.has(word)) : all).slice(0, 8);
  if (!words.length) return null;
  const terms = words.map((word) => {
    const ways = new Set([prefixOf(word)]);
    const plain = fold(word);
    if (/^[\p{L}\p{N}]+$/u.test(plain)) ways.add(prefixOf(plain));
    if (vocabulary) {
      const [slot] = readQuery(vocabulary, plain).slots;
      const apart = slot?.apart || slot?.split;
      if (apart) ways.add(`(${apart.said.split(" ").map((one) => one.slice(0, 30)).join(" <-> ")}:*)`);
      if (slot?.nearly) ways.add(prefixOf(slot.nearly));
    }
    return [...ways];
  });
  const one = (ways) => (ways.length > 1 ? `(${ways.join(" | ")})` : ways[0]);
  // Two written apart that the catalogue has as one word.
  const said = [];
  for (let at = 0; at < words.length; at += 1) {
    const joined = fold(`${words[at]}${words[at + 1] || ""}`);
    if (vocabulary && at + 1 < words.length && vocabulary.ids.has(stem(joined)) && /^[\p{L}\p{N}]+$/u.test(joined)) {
      said.push(`((${one(terms[at])} & ${one(terms[at + 1])}) | ${prefixOf(joined)})`);
      at += 1;
    } else {
      said.push(one(terms[at]));
    }
  }
  return said.join(" & ");
}

const YES = new Set(["1", "true", "yes", "on"]);

/// Whether a list is asked for with test models in it (?tests=1): what a
/// test account published, which no visitor is shown
/// (supabase/test_models.sql). Only the probes ask.
export function testsAsked(query) {
  const value = String(query?.tests ?? "").toLowerCase();
  if (!value || value === "0" || value === "false") return false;
  if (!YES.has(value)) throw new Unacceptable("tests is 1 or left out");
  return true;
}

/// What the CDN may keep of an answer with test models in it: nothing. The
/// parameter is part of the address the CDN keeps an answer under, so a
/// visitor's list is never one asked with it; and an answer that has test
/// models in it is not kept at all.
export const TESTS_CACHE = "private, no-store";

/// What the CDN may keep of a page every visitor is shown alike (a model's,
/// a person's, Talk's), when it is there (200): five minutes, and after
/// that it is given at once while it is asked again, for a day (pagecache,
/// 2026-12-05). With half a minute and half a minute more, a profile's
/// first byte after a quiet minute was 1.94 s and a model's 0.93 s: every
/// page a function call. What changes on it is the page's to ask for
/// itself: a model's page reads its counts and its newest version with
/// its comments, which are never kept (web/model-page.js), and goes to
/// the newest or to its notice when it is taken down; a Follow button its
/// followers; Talk its threads (web/talk.js). A page that is not there
/// (404, 410) keeps the half minute: a link opened before its model was
/// published is not missing for minutes after. And while a draw fails (the
/// database slow or down: the handler answers 5xx, kept by nobody), the copy
/// it kept, for a week (pagecost, 12-22): both windows start when the copy
/// goes stale, so one no longer than the day of asking again would stand in
/// for nothing that day does not; a page nobody asked for in a day was the
/// error. A taken-down page leaves by its tags (forgetPages) or as the 404 or
/// 410 its next draw answers, which no stale copy stands in for.
export const PAGE_KEPT = "public, max-age=0, s-maxage=300, stale-while-revalidate=86400, stale-if-error=604800";

/// What the CDN may keep of a page every visitor is shown alike for half a
/// minute (a list's, a page that is not there, a challenge's): asked again
/// for half a minute more, and its copy standing in for a day while a draw
/// fails (a day, as pictures' api/_db.js STALE_IF_ERROR; written out here, which
/// imports nothing of the database), never the error.
export const PAGE_SHORT = "public, max-age=0, s-maxage=30, stale-while-revalidate=30, stale-if-error=86400";

/// [response] as a draw that failed ([status], 503 unless said): kept by
/// nobody, whatever the draw had set before it failed, and asked again in half
/// a minute. The CDN gives the copy it kept instead (PAGE_KEPT's and
/// PAGE_SHORT's stale-if-error); a visitor it has none for gets this, and a
/// crawler comes back rather than keeping it.
export function unDrawn(response, status = 503) {
  response.setHeader("Cache-Control", "no-store");
  response.setHeader("Retry-After", "30");
  return response.status(status);
}

/// What the CDN may keep of [kept], an answer every visitor is shown alike,
/// given to [request]: nothing when the request carries a session (an
/// Authorization header: sessions ride no cookie here), whatever it was
/// answered with. The CDN does not keep such an answer anyway (it says
/// BYPASS for one, 2026-12-06); this says so in the answer itself.
export function keptFor(request, kept) {
  return request?.headers?.authorization ? TESTS_CACHE : kept;
}

/// The tags a kept page is filed under at the CDN (Vercel-Cache-Tag), so
/// what takes a model, a person or a post down takes its pages with it at
/// once (forgetPages), not when five minutes and a day of asking again run
/// out: m-<link> a model's page and picture, a-<account> everything of one
/// account's, "gallery" the gallery's lists, "talk" Talk's pages, "sets"
/// every set's page (/library/set/N, an LDraw set's /library/<id> and its
/// steps), kept a day or a week, so a change to them all reaches the CDN in
/// one purge (crawlcut, 2026-12-20).
export const PAGE_TAGS = {
  model: (id) => `m-${id}`,
  account: (account) => `a-${account}`,
  gallery: "gallery",
  talk: "talk",
  sets: "sets",
};

/// [response] filed under [tags] at the CDN (PAGE_TAGS).
export function tagged(response, tags) {
  const named = [...new Set(tags.filter((tag) => typeof tag === "string" && /^[\w-]{1,80}$/.test(tag)))];
  if (named.length) response.setHeader("Vercel-Cache-Tag", named.join(","));
}

/// Every page the CDN keeps under [tags] taken out of it now (Vercel's
/// purge, through the request's own context: what @vercel/functions'
/// dangerouslyDeleteByTag calls), so the next visit is drawn fresh: "purged",
/// "none" where there is no CDN (a checkout's server, a test), or "failed".
/// Never throws: what was taken down is down in the database either way,
/// and its page then leaves at its five minutes, as a 404 or a 410 the CDN
/// keeps over the copy it had.
export async function forgetPages(tags) {
  const named = [...new Set(tags.filter((tag) => typeof tag === "string" && /^[\w-]{1,80}$/.test(tag)))];
  const purge = globalThis[Symbol.for("@vercel/request-context")]?.get?.()?.purge;
  if (!named.length || typeof purge?.dangerouslyDeleteByTag !== "function") return "none";
  try {
    // Sixteen at a time: what Vercel's purge takes in one call.
    for (let at = 0; at < named.length; at += 16) await purge.dangerouslyDeleteByTag(named.slice(at, at + 16));
    return "purged";
  } catch (trouble) {
    console.error(`forgetPages: ${String(trouble?.message || trouble).slice(0, 160)}`);
    return "failed";
  }
}

/// [body], a page kept as PAGE_KEPT says, marked with when it was made
/// (<meta name="made">, ms): the person whose page it is asks it anew when
/// the copy they were given is older than a minute (web/fresh.js), so
/// what they changed shows to them at once.
export function madeMarked(body) {
  return String(body).replace("</head>", `<meta name="made" content="${Date.now()}">\n</head>`);
}

/// The site's two stylesheets as a deployment serves them: under names that
/// say their bytes (tools/site.py hashed_names, which writes
/// _styles.json beside each function, tools/package_api.sh), kept by
/// browsers for a year, as the pages tools/site.py writes name them; here,
/// where no deployment named them (a checkout's server), their plain names.
export const STYLES = (() => {
  const named = { site: "/site.css", directory: "/directory.css" };
  try {
    const url = new URL("./_styles.json", import.meta.url);
    if (!existsSync(url)) return named;
    const said = JSON.parse(readFileSync(url, "utf8"));
    for (const key of Object.keys(named)) {
      if (typeof said[key] === "string" && /^\/[a-z]+[.][0-9a-f]{10}[.]css$/.test(said[key])) named[key] = said[key];
    }
  } catch { /* the plain names */ }
  return named;
})();

/// The list's query string, checked: {asked, said}. asked is what
/// gallery_models (or directory_models) takes; said is the query as
/// understood, for the answer. [signedIn]: asked with a sign-in, which
/// Following needs; asked.following is then true, for the caller to make
/// the account's.
export function listQuery(query, perPage, mostPages, { mine = false, signedIn = false, vocabulary = null } = {}) {
  const page = Number(query.page ?? 1);
  if (!Number.isInteger(page) || page < 1 || page > mostPages) {
    throw new Unacceptable(`page is a whole number from 1 to ${mostPages}`);
  }
  const said = { page };
  const asked = { size: perPage + 1, skip: (page - 1) * perPage };
  const q = String(query.q ?? "").trim();
  if (q.length > MAX_QUERY) throw new Unacceptable(`a search is at most ${MAX_QUERY} characters`);
  if (q) {
    said.q = q;
    asked.words = searchWords(q, vocabulary);
  }
  const kind = String(query.kind ?? "");
  if (kind) {
    if (!KIND_IDS.has(kind)) throw new Unacceptable(`kind is one of ${[...KIND_IDS].join(", ")}`);
    said.kind = asked.kind = kind;
  }
  const size = String(query.size ?? "");
  if (size) {
    if (!(size in SIZES)) throw new Unacceptable(`size is one of ${Object.keys(SIZES).join(", ")}`);
    said.size = size;
    if (SIZES[size].least) asked.least = SIZES[size].least;
    if (SIZES[size].most) asked.most = SIZES[size].most;
  }
  for (const [name, column] of [["instructions", "own_steps"], ["technic", "technic"], ["tested", "tested"]]) {
    const value = String(query[name] ?? "").toLowerCase();
    if (!value || value === "0" || value === "false") continue;
    if (!YES.has(value)) throw new Unacceptable(`${name} is 1 or left out`);
    said[name] = true;
    asked[column] = true;
  }
  const made = String(query.made ?? "");
  if (made) {
    if (!(made in MADES)) throw new Unacceptable(`made is one of ${Object.keys(MADES).join(", ")}`);
    said.made = asked.made = made;
  }
  // The models of the people the asker follows, credited to them.
  const followed = String(query.following ?? "").toLowerCase();
  if (followed && followed !== "0" && followed !== "false") {
    if (!YES.has(followed)) throw new Unacceptable("following is 1 or left out");
    if (!signedIn) throw new Unacceptable("sign in, and ask with mine=1, to see the models of the people you follow", 401);
    said.following = asked.following = true;
  }
  const tag = query.tag === undefined ? "" : cleanTag(query.tag);
  if (query.tag !== undefined && String(query.tag) !== "") {
    if (tag.length < 2) throw new Unacceptable("a tag is two letters or more");
    said.tag = tag;
    // The tags that say how a model was made are its owner's to show
    // (supabase/made_with_shown.sql): asked by one, the list is of those
    // whose owner chose to say it, as With the assistant's is.
    if (ASSISTANT_TAGS.includes(tag)) said.made = asked.made = "assistant";
    else asked.tag = tag;
  }
  const sort = String(query.sort ?? "newest") || "newest";
  const sorts = mine ? { ...SORTS, ...MINE_SORTS } : SORTS;
  if (!(sort in sorts)) {
    throw new Unacceptable(sort in MINE_SORTS ? "sign in, and ask with mine=1, to sort by what you own"
      : `sort is one of ${Object.keys(sorts).join(", ")}`, sort in MINE_SORTS ? 401 : 400);
  }
  said.sort = asked.sort = sort;
  const span = String(query.window ?? "");
  if (span) {
    if (!(span in WINDOWS)) throw new Unacceptable(`window is one of ${Object.keys(WINDOWS).join(", ")}`);
    if (sort !== "top") throw new Unacceptable("a window is Top's: ask it with sort=top");
    said.window = span;
    asked.days = WINDOWS[span].days;
  }
  // What the asker can build now (canbuild): CAN_BUILD of its pieces or
  // more in their collection, the most complete first. Asked of the list
  // in the order of what they own (gallery_models' "owned", the largest
  // share first), which the caller cuts where a share falls under it.
  const can = String(query.can ?? "").toLowerCase();
  if (can && can !== "0" && can !== "false") {
    if (!YES.has(can)) throw new Unacceptable("can is 1 or left out");
    if (!mine) throw new Unacceptable("sign in, and ask with mine=1, to see what you can build now", 401);
    if (said.window) throw new Unacceptable("a window is Top's: ask what you can build without it");
    said.can = true;
    said.sort = asked.sort = "owned";
  }
  // Only what the asker can build now, every piece in their collection.
  const ready = String(query.ready ?? "").toLowerCase();
  if (ready && ready !== "0" && ready !== "false") {
    if (!YES.has(ready)) throw new Unacceptable("ready is 1 or left out");
    if (!mine) throw new Unacceptable("sign in, and ask with mine=1, to see what you can build now", 401);
    said.ready = asked.buildable = true;
  }
  // Built from a real set, as counted (altbuilds, api/_alts.js,
  // supabase/alt_builds.sql): alt=N, every part from set N or N one of the
  // fewest sets that hold every part; from_one_set=1, every part from one
  // set, whichever it is. For the feed and the gallery to ask.
  const alt = String(query.alt ?? "").trim();
  if (alt) {
    if (!ALT_SET.test(alt)) throw new Unacceptable("alt is a set's number, as on its box, like 31009-1");
    const number = alt.toLowerCase();
    said.alt = asked.alt = number.includes("-") ? number : `${number}-1`;
  }
  const oneSet = String(query.from_one_set ?? "").toLowerCase();
  if (oneSet && oneSet !== "0" && oneSet !== "false") {
    if (!YES.has(oneSet)) throw new Unacceptable("from_one_set is 1 or left out");
    said.from_one_set = asked.one_set = true;
  }
  if (testsAsked(query)) said.tests = asked.tests = true;
  return { asked, said };
}

/// A set's number as alt= takes it: api/_sets.js SET_NUMBER, which imports
/// this file.
const ALT_SET = /^[A-Za-z0-9][A-Za-z0-9.-]{0,29}$/;

/// What can move in a model, as the app finds it from the model's joints
/// when it is published (src/assembly/playable.gd: Playable.KINDS), in the
/// order said: its card says them ("Moves: steering, boom"), and the
/// "Technic or mechanism" filter takes any but doors as a mechanism
/// (supabase/play.sql, which lists the same words).
export const MOVES = ["steering", "turntable", "boom", "doors", "gears", "pneumatics", "actuator", "rack"];

/// The moves a client is given: the known words, in their order.
export function movesOf(given) {
  if (!Array.isArray(given)) return [];
  const said = new Set(given.map(String));
  return MOVES.filter((word) => said.has(word));
}

/// A model's own motions (docs/MOTIONS.md), by name, as its file carries
/// them: `0 !BRICKWORKS MOTION "Open the dome" AFTER "" SECONDS 3` and its
/// track or driver lines (src/assembly/motions.gd). Each name once, in the
/// order the file first names it, only a motion that moves something (a
/// track or a driver), at most MOST_MOTIONS of MOTION_NAME characters: read
/// from the text published, for its card ("Moves: open the dome, extend the
/// telescope") and for a session to play (supabase/motions.sql).
export const MOST_MOTIONS = 12;
export const MOTION_NAME = 60;
const MOTION_LINE = /^0\s+!BRICKWORKS\s+(MOTION|MOTION_TRACK|MOTION_DRIVER|MOTION_KEY)\s+"([^"]*)"/;

export function motionsIn(text) {
  const named = new Map();
  for (const raw of String(text || "").split(/\r?\n/)) {
    const found = MOTION_LINE.exec(raw.trim());
    if (!found) continue;
    const name = motionName(found[2]);
    if (!name) continue;
    const key = name.toLowerCase();
    if (!named.has(key)) named.set(key, { name, moves: false });
    if (found[1] === "MOTION_TRACK" || found[1] === "MOTION_DRIVER") named.get(key).moves = true;
  }
  return [...named.values()].filter((one) => one.moves).map((one) => one.name).slice(0, MOST_MOTIONS);
}

/// A motion's name as it is kept: its spaces made single, nothing that is
/// not a printing character, at most MOTION_NAME long; "" for none.
function motionName(given) {
  return String(given ?? "").replace(/[\u0000-\u001f\u007f]/g, " ").replace(/\s+/g, " ").trim()
    .slice(0, MOTION_NAME).trim();
}

/// The motions' names a client is given: a list of names, each as kept.
export function motionsOf(given) {
  if (!Array.isArray(given)) return [];
  return given.map(motionName).filter(Boolean).slice(0, MOST_MOTIONS);
}

/// What a page says moves in a model, as HTML: its motions' names as a
/// card says them (web/card.js motionsHtml: "open the dome, extend the
/// telescope", the builder's own marked lang="", the app's in the page's
/// language), else Playable's words ("steering, boom"); "" for neither.
/// [most] names at most, and how many more.
export function movesHtml(card, most = MOST_MOTIONS) {
  const motions = motionsOf(card?.motions);
  if (motions.length) return motionsHtml(motions, most);
  return escapeHtml(movesOf(card?.moves).map((word) => say(word)).join(", "));
}

/// A card as a client is given it: what directory_card read, and where its
/// page and pictures are.
export function cardOf(origin, given) {
  // How it was made, only where its owner chose to say (web/card.js
  // madePublic, supabase/made_with_shown.sql).
  const row = madePublic(given);
  const url = `${origin}/m/${row.id}`;
  const version = Date.parse(row.updated_at || "") || 0;
  // One of the house's own builds: the showcase gate's tier, "listed" or
  // "featured" (api/_showcase.js); only a featured one leads the home's feed.
  const gate = gateOfModel(row);
  return {
    ...(gate ? { gate } : {}),
    id: row.id, name: row.name, author: row.author, parts: row.parts, listed_at: row.listed_at,
    kind: row.kind ?? null, tags: row.tags || [], licence: row.licence ?? null,
    steps: row.steps ?? null, own_steps: row.own_steps === true, technic: row.technic === true,
    // Its newest version passed the app's four tests (supabase/tested.sql).
    tested: row.tested === true,
    // Still being built, shared as work in progress (supabase/wip.sql).
    wip: row.wip === true,
    // Who laid its parts, as its app said (supabase/made_with.sql), where
    // its owner chose to show it; null where it did not, and its tags say.
    made_with: MADE_WITH.includes(row.made_with) ? row.made_with : null,
    made_with_shown: row.made_with_shown === true,
    // Who modelled it, when its sharer did not: the app's Library's model
    // it is (api/_omr_credit.js, supabase/modelled_by.sql); null for most.
    modelled_by: modelledByOf(row.modelled_by),
    views: Number(row.views) || 0, likes: Number(row.likes) || 0, remixes: Number(row.remixes) || 0,
    // How many have built it to the last step (supabase/builds.sql).
    builds: Number(row.builds) || 0,
    // What was said about it that anybody may read (supabase/gallery_tabs.sql);
    // none before.
    comments: Number(row.comments) || 0,
    // What moves in it, as its app found (supabase/play.sql); none before.
    moves: movesOf(row.moves),
    // Its own motions, by name, read from the text published
    // (supabase/motions.sql); none before.
    motions: motionsOf(row.motions),
    by: row.by && typeof row.by === "object" ? { handle: row.by.handle, name: row.by.name,
      // Their own picture, once api/_faces.js gave it (supabase/avatars.sql).
      ...(typeof row.by.picture === "string" ? { picture: row.by.picture } : {}) } : null,
    url, image: row.has_image ? `${url}.png` : null,
    thumb: row.has_thumb ? `${url}.webp?v=${version.toString(36)}` : null,
  };
}

/// A model file's fingerprint: its SHA-256, line endings and the space at
/// its ends made the same, so the file a model was taken out of the gallery
/// with is known again at any link (supabase/moderation.sql barred_models).
export function modelHash(text) {
  const plain = String(text || "").replace(/^\uFEFF/, "").replace(/\r\n?/g, "\n")
    .split("\n").map((line) => line.trim()).filter(Boolean).join("\n");
  return createHash("sha256").update(plain, "utf8").digest("hex");
}

// ---------------------------------------------------------------------------
// Counting a view: once per visitor per day, never a bot's.

// What says it is not a person: crawlers, link previews, monitors, command
// lines and headless browsers — a test's too.
const BOT = /bot\b|bot\/|crawl|spider|slurp|preview|fetch|curl|wget|python|httpclient|http-client|okhttp|axios|undici|node|go-http|java\/|libwww|headless|lighthouse|pingdom|monitor|uptime|scan|facebookexternalhit|embedly|whatsapp|telegram|discord|slack|skype|vkshare|quora|pinterest|bing|yandex|baidu|duckduck|semrush|ahrefs|phantom|selenium|playwright|puppeteer/i;

/// Whether a request to count a view is a person's, as far as can be told:
/// a browser's fetch from one of this site's own pages (the Fetch Metadata
/// every current browser sends, which a page elsewhere cannot fake), with
/// a user agent that does not say it is a robot.
export function looksLikePerson(request) {
  const headers = request.headers || {};
  const agent = String(headers["user-agent"] || "");
  if (agent.length < 20 || BOT.test(agent)) return false;
  return String(headers["sec-fetch-site"] || "") === "same-origin";
}

/// Who is looking, as a key nobody can turn back into them: the day, the
/// model, the address and the browser, through an HMAC with a secret only
/// this server has. Another day, another key, so no visitor can be
/// followed from one day to the next, nor from one model to another.
export function visitorKey(request, id, day = new Date().toISOString().slice(0, 10)) {
  const headers = request.headers || {};
  const address = String(headers["x-real-ip"] || String(headers["x-forwarded-for"] || "").split(",")[0]).trim();
  const agent = String(headers["user-agent"] || "");
  const secret = process.env.VIEW_SECRET || process.env.SUPABASE_SECRET_KEY || "";
  return createHmac("sha256", `views:${secret}`).update(`${day}\n${id}\n${address}\n${agent}`)
    .digest("hex").slice(0, 32);
}

// ---------------------------------------------------------------------------
// A page of the site, made here: the site's own header and footer.

export const escapeHtml = (text) => String(text).replace(/[&<>"']/g, (c) => ({
  "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));

/// A link into the studio, as crawlers never see where it goes (web/card.js).
export { studioAttrs } from "./_card.js";

/// [text] as a page's description (meta description, og:description): on
/// one line, and where it is longer than [most], cut after a whole word
/// with "…", never mid-word as a search result would show it ("The collec").
/// A model's link card picture (og:image, twitter:image) from its picture's
/// address [image]: the picture at the size a head says, 1200 x 630,
/// whatever size its app sent (/m/X.png?w=1200, api/share.js op=image;
/// searchreach). An app sends 800 x 420 when its 1200 x 630 PNG is over what
/// a publish takes (src/ui/share_panel.gd _png_under), and /m/S2rNeEU8c4's
/// page and its maker's said 1200 x 630 of an 800 x 420. Any other address
/// is as it was.
export function linkPicture(image) {
  return /\/m\/[A-Za-z0-9]{10}\.png$/.test(String(image || "")) ? `${image}?w=${LINK_PICTURE.width}` : image;
}
/// The link card picture's size, and whether a head may say [image] is
/// that size: a model's link card picture or the site's share.png, never a
/// model's own /m/X.png, whose size is what its app sent.
export const LINK_PICTURE = { width: 1200, height: 630 };
export function linkPictureSized(image) {
  return /\/m\/[A-Za-z0-9]{10}\.png\?w=1200$|\/share\.png$/.test(String(image || ""));
}

export function summary(text, most = 160) {
  const line = String(text ?? "").replace(/\s+/g, " ").trim();
  if (line.length <= most) return line;
  const space = line.lastIndexOf(" ", most - 1);
  const kept = (space > most / 2 ? line.slice(0, space) : line.slice(0, most - 1)).replace(/[\s,;:–—-]+$/, "");
  return `${kept}…`;
}

/// How much of a page's title a results page shows: about 60 characters.
export const TITLE_MOST = 60;

/// A page's title: the first of [titles] (said fullest first, each shorter
/// than the one before by words every page of its kind shares, "—
/// Brickworks", "in the LDraw library", never by its own name) that fits in
/// [most] characters, else the shortest, its own words whole (seorender:
/// 754 titles were cut in results, a theme's or a set's own name kept
/// whole ahead of 30 characters of the site's).
export function fitTitle(titles, most = TITLE_MOST) {
  const said = titles.filter(Boolean).map((one) => String(one).replace(/\s+/g, " ").trim());
  return said.find((one) => one.length <= most) || said[said.length - 1] || "";
}

// The LEGO Group's Fair Play policy asks for this on any page that names
// its mark (docs/TRADEMARKS.md); tests/test_trademarks.py holds it here.
export const NOTICE = "LEGO® is a trademark of the LEGO Group of companies which does not sponsor, authorize or endorse this site.";

const chromes = new Map();

// What every page's <head> carries before the site's stylesheet
// (web/_shell.html): the browser bar's colour in each theme, and the script
// that sets the theme the person chose before the page is drawn.
const THEME_HEAD = '<meta name="theme-color" content="#0b0c0e" media="(prefers-color-scheme: dark)">\n'
  + '<meta name="theme-color" content="#fbfbfa" media="(prefers-color-scheme: light)">\n'
  + '<script src="/theme.js"></script>\n'
  + '<link rel="manifest" href="/site.webmanifest">\n'
  + '<link rel="apple-touch-icon" href="/favicon-180.png">\n'
  + '<meta name="apple-mobile-web-app-title" content="Brickworks">';

/// The languages the site's pages are in besides English (web/theme.js
/// CODES, tools/site_lang.py LANGUAGES).
export const SITE_LANGS = ["de", "fr", "es"];

/// The header and footer every page of the site has, and the theme's lines
/// for its <head>, taken from the gallery's own page (web/gallery.html:
/// beside this file as _site.html in a deployment, where deploy.sh puts
/// it), so a page made here changes when the site's do; in [code], the
/// gallery's copy in that language (web/<code>/gallery.html, _site_<code>.html).
/// Nothing is marked as the page being looked at. A plain header and
/// footer, with the notice, if the page is not there.
export function siteChrome(code = "en") {
  if (chromes.has(code)) return chromes.get(code);
  const english = code === "en";
  let page = "";
  for (const where of english ? ["./_site.html", "../web/gallery.html"] : [`./_site_${code}.html`, `../web/${code}/gallery.html`]) {
    const url = new URL(where, import.meta.url);
    if (existsSync(url)) {
      page = readFileSync(url, "utf8");
      break;
    }
  }
  if (!english && !page) return siteChrome();
  const header = (page.match(/<header class="site-head">[\s\S]*?<\/header>/) || [""])[0];
  const footer = (page.match(/<footer class="site-foot">[\s\S]*?<\/footer>/) || [""])[0];
  // With what installs the site after it (homescreen: tools/site_shell.py HEAD).
  const head = (page.match(/(?:<meta name="theme-color"[^>]*>\n)+<script src="\/theme\.js"><\/script>(?:\n<link rel="manifest"[^>]*>)?(?:\n<link rel="apple-touch-icon"[^>]*>)?(?:\n<meta name="apple-mobile-web-app-title"[^>]*>)?/) || [""])[0];
  const plain = (html) => html.replace(/\s+aria-current="page"/g, "");
  // A copy's footer says the notice in its language, the mark with it.
  const noticed = footer && (english ? footer.includes(NOTICE.slice(0, 40)) : footer.includes("LEGO®"));
  const made = {
    head: head || THEME_HEAD,
    header: header ? plain(header) : `<header class="site-head"><div class="wrap bar">`
      + `<a class="mark" href="/"><span class="chip" aria-hidden="true"></span>Brickworks</a>`
      + `<nav class="nav" aria-label="Main"><a href="/gallery">Gallery</a>`
      + `<a class="cta" href="/app">Open the studio</a></nav></div></header>`,
    footer: noticed ? plain(footer) : `<footer class="site-foot"><div class="wrap legal"><p>${NOTICE}</p></div></footer>`,
  };
  chromes.set(code, made);
  return made;
}

const words = new Map();

/// The words the site's scripts say in [code] (tools/site_lang.py's
/// web/<code>/words.json, beside this file as _words_<code>.json in a
/// deployment), for a page made here in that language; null for English
/// or a language with none.
export function siteWords(code) {
  if (!SITE_LANGS.includes(code)) return null;
  if (!words.has(code)) {
    let found = null;
    for (const where of [`./_words_${code}.json`, `../web/${code}/words.json`]) {
      const url = new URL(where, import.meta.url);
      if (existsSync(url)) {
        found = JSON.parse(readFileSync(url, "utf8"));
        break;
      }
    }
    words.set(code, found);
  }
  return words.get(code);
}

const wordsAsked = new Map();

/// The tag that gives a page made here in [code] its scripts' words: the
/// language's one file, /<code>/words.js (tools/site_lang.py, beside this
/// file as _words_<code>.js in a deployment), named by its bytes as the
/// copies name it (words_at), so a browser keeps it a year (tools/deploy.sh)
/// and every page in the language shares it. Deferred: it runs before the
/// page's own scripts after it, and holds nothing up before. "" for English
/// or a language with none.
export function wordsScript(code) {
  if (!SITE_LANGS.includes(code)) return "";
  if (!wordsAsked.has(code)) {
    let tag = "";
    for (const where of [`./_words_${code}.js`, `../web/${code}/words.js`]) {
      const url = new URL(where, import.meta.url);
      if (existsSync(url)) {
        const version = createHash("sha256").update(readFileSync(url)).digest("hex").slice(0, 10);
        tag = `<script defer src="/${code}/words.js?v=${version}"></script>\n`;
        break;
      }
    }
    wordsAsked.set(code, tag);
  }
  return wordsAsked.get(code);
}

/// What [draw] makes, in [code]'s words ([said], siteWords): the site's
/// say(), counted() and number() (web/card.js) speak it while it runs, as a
/// copy's page does in the browser. [draw] runs to its end at once, so no
/// other page is made in its language meanwhile.
export function inLanguage(code, said, draw) {
  if (!said) return draw();
  const before = globalThis.brickworksLang;
  globalThis.brickworksLang = { code, locale: code, say: (english) => said[english] ?? english };
  try {
    return draw();
  } finally {
    if (before === undefined) delete globalThis.brickworksLang;
    else globalThis.brickworksLang = before;
  }
}

/// Words said in a page, made safe in its text or a quoted attribute: an
/// apostrophe is left as it is written, so an English page reads as before.
export const asText = (words) => words.replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));

/// [english] said in the page's language (say), each {name} in it filled
/// from [html], markup made here.
export const sayHtml = (english, html) => asText(say(english)).replace(/\{(\w+)\}/g, (all, name) => (name in html ? html[name] : all));

/// "1,234 parts".
export function count(n, one, many = `${one}s`) {
  const value = Number(n) || 0;
  return `${value.toLocaleString("en-US")} ${value === 1 ? one : many}`;
}
