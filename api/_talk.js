// Talk, the builders' forum (2026-11-22, unit talk; supabase/talk.sql,
// docs/SOCIAL.md section 10). api/people.js answers the requests with
// these. Every page here is made by the server whole, so a search engine,
// a chat app's link card and a phone without the script read the talk
// itself; web/talk.js then draws it again as the signed-in reader sees it
// (their blocks, their own hidden posts) and does what they press.
//
//   GET  ?op=talk_page             /talk: the threads of every board, a page
//                                  of 30 at a time, the boards, a search, and
//                                  the talk on models beside them; &board=B
//                                  /talk/b/<board>; &q=Q a search (each
//                                  thread with the words found, marked);
//                                  &sort=latest|new|top|unanswered|unread,
//                                  &in=week|month|year (top's), &page=N
//                                  (talk2.sql; without it talk.sql's one
//                                  page, &before=ISO older threads)
//   GET  ?op=talk_page&thread=N    /talk/t/<n>: a thread, 20 posts a page
//                                  (&page=N, or &post=P: the page post P is
//                                  on), each numbered, its people, its answer
//                                  under the question, the models, steps,
//                                  sets and challenges they link drawn as
//                                  cards, and its schema.org
//                                  DiscussionForumPosting
//   GET  ?op=talk_page&new=1       /talk/new: start a thread (&board=B,
//                                  &model=X: a Show and tell of model X)
//   GET  ?op=talk&board=B&q=Q&sort=S&in=P&page=N   the threads as JSON,
//                                  as the caller sees them (signed in: what
//                                  is new for them, and their visit counted);
//                                  &html=1 drawn, with the pager, for
//                                  web/talk.js
//   GET  ?op=talk_thread&id=N      a thread as the caller sees it, JSON
//                                  (&page=N, &post=P); with &html=1 its
//                                  posts drawn, for web/talk.js
//   GET  ?op=talk_latest&n=4       the newest threads (&html=1 drawn), for
//                                  the homepage's Latest talk (#talk-latest)
//   GET  ?op=talk_rss[&board=B]    /talk.rss, /talk/b/<board>.rss: RSS 2.0
//   GET  ?op=talk_model&id=X       model X's Show and tell thread, if any
//   GET  ?op=talk_photo&id=P       /talk/p/<id>.jpg: a post's photo while the
//                                  post may be seen; &size=card its copy
//   POST ?op=talk_start            (session) {board, title, body, model?,
//                                  photo?}: a thread and its first post
//   POST ?op=talk_reply            (session) {thread, body, answers?, photo?}
//   POST ?op=talk_change           (session) {post, what: edit|remove, body?}
//   POST ?op=talk_follow           (session) {thread, on}
//   POST ?op=talk_read             (session) {thread, post?}: read up to
//                                  now, or up to post (the last of the page
//                                  they saw; talk2.sql), never back
//   POST ?op=talk_view             {thread}: opened by a person, counted
//                                  once a day each (a key made from them,
//                                  never who they are; talk2.sql)
//   POST ?op=talk_answer           (session) {thread, post}: the starter of a
//                                  Help thread marks the reply that answered
//                                  them (post null: none; talk2.sql)
//   POST ?op=talk_photo_start      (session) {type, size}: where the photo is
//                                  sent, as a build's photo is (api/_builds.js)
//   POST ?op=report {post, reason, note?}  (api/people.js report, reportPost)
//
// A post is plain text, as a comment is. A link to this site's model, step,
// set or challenge is drawn as a card under the words; a link to a part on
// Rebrickable or BrickLink as the part's number; any other link stays the
// words it is and is never made a link, so Talk is no place to put one
// (the first thing a spammer wants). @handle names somebody, as in a
// comment. Never empty: the house (Brickworks' own account) writes the first
// threads, each once, dated when first written (HOUSE_THREADS); each
// month's challenge opens its own thread (talk_ensure); and the talk under
// the gallery's models is shown beside the threads.

import { bearer, isTestAccount, verify } from "./_auth.js";
import { db, drawReads, withReads } from "./_db.js";
import { sayBeta } from "./_settings.js";
import {
  PAGE_KEPT, PAGE_SHORT, PAGE_TAGS, SITE_LANGS, STYLES, TESTS_CACHE, forgetPages, keptFor, madeMarked, tagged, Unacceptable, asText,
  escapeHtml,
  fitTitle, inLanguage, sayHtml, siteChrome, siteWords, summary, testsAsked, visitorKey, wordsScript,
} from "./_directory.js";
import { namesTrouble } from "./_names.js";
import { storeRoot } from "./_omr_credit.js";
import { claimFounder } from "./_village.js";
import { unnameable } from "./_blocks.js";
import { withFaces } from "./_faces.js";
import { challengeCards } from "./_challenges.js";
import { PHOTOS, TICKET, UPLOADS, deleteFiles, getFile, putFile, signUpload } from "./_builds.js";
import { MAX_PHOTO_BYTES, PhotoTrouble, TYPES, cleanPhoto } from "./_photo.js";
import { avatarHtml, counted, iconHtml, langAt, mentionPieces, mentionsIn, modellerOf, number, pageHeadHtml, saidUnderTitle, say } from "./_card.js";
import { pagerHtml, pagerLinks, pagesHtml } from "./_pager.js";
import { originOf } from "./_oauth.js";
import {
  ASK_EVERY_S, LIBRARY, NOT_YET as ASKS_NOT_YET, SET, SET_NOT_YET, askHtml, askOf, askPicture, askRefused, asksOn, asksReady,
  pinLineHtml, placesAsked, placesOnAsk, setAsksReady, setDrawing, withAsks,
} from "./_asks.js";
import { byTime, compareTimes } from "./_time_order.js";

export const BOARDS = ["show", "help", "ideas", "challenges", "news"];
export const MOST_CHARACTERS = 4000;
export const MOST_TITLE = 120;
const PER_PAGE = 30;
export const POSTS_PER_PAGE = 20;
/// A list's sorts (talk2.sql talk2_list): Unread is a signed-in reader's
/// too. Top's periods; none is all time.
export const SORTS = ["latest", "new", "top", "unanswered"];
export const PERIODS = ["week", "month", "year"];
const NOT_THERE = /: 404$/;
const NOT_YET = "Talk is not open on Brickworks yet.";
const SHARED_CACHE = PAGE_SHORT;
const SITE_HOSTS = new Set(["brickworks.diy", "www.brickworks.diy"]);
const MODEL = /^[A-Za-z0-9]{10}$/;
const PHOTO = /^[A-Za-z0-9]{12}$/;
const ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789";
// schema.org's types and RSS's head: code, never words to translate.
const PERSON = "Person";
const COMMENT = "Comment";
const QA_PAGE = "QAPage";
const QUESTION = "Question";
const ANSWER = "Answer";
const RSS_HEAD = '<?xml version="1.0" encoding="UTF-8"?>\n<rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom" '
  + 'xmlns:dc="http://purl.org/dc/elements/1.1/">';

// What a refusal from talk.sql says, and its status.
export const WORDS = {
  sign_in: [401, "Sign in to write in Talk: we email you a code, no password. Anyone can read it."],
  ask_first: [422, "Brickworks asks everyone one question first. Sign in again, in the app or on "
    + "brickworks.diy, to answer it, then write your post."],
  under_13: [422, "Talk is for people 13 and over, so you can read it but not write in it."],
  barred: [403, "Brickworks took this account out of the gallery, so it cannot write in Talk."],
  banned: [403, "This account may not write in Talk for now."],
  board: [400, "Choose a board: Show and tell, Help, Ideas or Challenges."],
  news: [403, "Only Brickworks starts a thread in News. Reply to one, or start yours in another board."],
  title: [400, "A title is 3 to 120 characters on one line."],
  body: [400, "A post is 1 to 4,000 characters of plain text."],
  model: [403, "A Show and tell thread can be about one of your own shared models."],
  model_has: [409, "That model has its Show and tell thread already: add to it."],
  no_thread: [404, "That thread is not there any more."],
  no_post: [404, "That post is not there any more."],
  locked: [409, "This thread is locked: it takes no new posts."],
  blocked: [403, "You blocked somebody in this conversation, so you cannot post here."],
  blocked_by: [403, "You cannot post here."],
  not_yours: [403, "That post is somebody else's."],
  not_help: [400, "Only a question in Help has an answer to mark."],
  not_starter: [403, "Only whoever asked marks the answer."],
  again: [409, "You posted those words a moment ago."],
  limit: [429, "That is a lot of posts in a short time: try again in an hour."],
  yours: [400, "That post is yours: edit it or remove it instead."],
};

function refused(code) {
  const [status, words] = WORDS[code] || [400, "That could not be done."];
  return new Unacceptable(words, status);
}

/// An rpc of talk.sql, or [missing]'s answer when the file is not applied.
async function call(name, body, missing) {
  try {
    return await db(`rpc/${name}`, { method: "POST", body });
  } catch (trouble) {
    if (NOT_THERE.test(String(trouble?.message || "")) && missing !== undefined) return missing();
    throw trouble;
  }
}
const notYet = () => {
  throw new Unacceptable(NOT_YET, 503);
};

async function account(request) {
  return (await verify(bearer(request), request)).sub;
}

/// The caller's account when they sent a sign-in, else null.
async function reader(request) {
  return bearer(request) ? account(request) : null;
}

const langOf = (query) => (SITE_LANGS.includes(String(query?.lang || "")) ? String(query.lang) : "en");
const bodyOf = (request) => (request.body && typeof request.body === "object" ? request.body : {});
const whole = (given) => {
  const n = Number(given);
  return Number.isSafeInteger(n) && n > 0 ? n : null;
};

// ---------------------------------------------------------------------------
// Pure: what somebody typed, made plain.

/// A post's words: {text} or {trouble} in words. Line ends kept (three or
/// more made two), every other unprintable character a space, runs of space
/// one, each line's end trimmed; 1 to 4,000 characters as the database
/// counts them; no word the gallery does not show (api/_names.js).
export function cleanPost(given) {
  if (typeof given !== "string") return { trouble: say("Say something first: a post is 1 to 4,000 characters.") };
  // Every space of Unicode's one space (an em space, a no-break or an
  // ideographic one, the BOM), and a line or paragraph separator a line end.
  const text = given.replace(/\r\n?|[\u2028\u2029]/g, "\n")
    .replace(/[\u0000-\u0009\u000b-\u001f\u007f\u200b-\u200f\u202a-\u202e\u2060\u2066-\u2069]+/g, " ")
    .split("\n").map((line) => line.replace(/\s+/g, " ").trimEnd()).join("\n")
    .replace(/\n{3,}/g, "\n\n").trim();
  const length = [...text].length;
  if (length === 0) return { trouble: say("Say something first: a post is 1 to 4,000 characters.") };
  if (length > MOST_CHARACTERS) return { trouble: say("A post is at most 4,000 characters; that is {n}.", { n: number(length) }) };
  if (namesTrouble({ post: [text, "words"] })) return { trouble: say("Your post has a word in it Talk does not show: say it another way.") };
  return { text };
}

/// A thread's title: one line, 3 to 120 characters, checked as a post is.
export function cleanTitle(given) {
  if (typeof given !== "string") return { trouble: say("A title is 3 to 120 characters on one line.") };
  const text = given.replace(/[\u0000-\u001f\u007f\u200b-\u200f\u202a-\u202e\u2060\u2066-\u2069]+/g, " ")
    .replace(/\s+/g, " ").trim();
  const length = [...text].length;
  if (length < 3 || length > MOST_TITLE) return { trouble: say("A title is 3 to 120 characters on one line.") };
  if (namesTrouble({ title: [text, "words"] })) return { trouble: say("Your title has a word in it Talk does not show: say it another way.") };
  return { text };
}

/// "how-do-i-join-two-plates": a thread's title in its address, for a
/// person and a search engine; the number alone finds it.
export function slugOf(title) {
  return String(title || "").normalize("NFKD").replace(/[\u0300-\u036f]/g, "").toLowerCase()
    .replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "").slice(0, 60).replace(/-+$/, "");
}

/// A thread's own address: /talk/t/12/how-do-i-join-two-plates.
export const threadPath = (thread) => {
  const slug = slugOf(thread?.title);
  return `/talk/t/${Number(thread?.id) || 0}${slug ? `/${slug}` : ""}`;
};

const URL_IN = /\bhttps?:\/\/[^\s<>"'`]+/gi;

/// What a link in a post is: {href, kind, ...} for a page of this site
/// ([hosts]: brickworks.diy and the address the page is served at), {kind:
/// "part", part} for a part on Rebrickable or BrickLink, else null (the
/// words stay words). [href] is the link's path on this site, so a card
/// opens where the reader is. Pure.
export function linkOf(raw, hosts = SITE_HOSTS) {
  let url;
  try {
    url = new URL(raw);
  } catch {
    return null;
  }
  const host = url.hostname.toLowerCase();
  if (host === "rebrickable.com" || host === "www.rebrickable.com") {
    const part = url.pathname.match(/^\/parts\/([A-Za-z0-9][A-Za-z0-9._-]{0,29})\/?/);
    return part ? { kind: "part", part: part[1] } : null;
  }
  if (host === "bricklink.com" || host === "www.bricklink.com") {
    const part = url.searchParams.get("P");
    return part && /^[A-Za-z0-9][A-Za-z0-9._-]{0,29}$/.test(part) ? { kind: "part", part } : null;
  }
  if (!hosts.has(host) || (url.protocol !== "https:" && url.protocol !== "http:")) return null;
  // "https://brickworks.diy//elsewhere.example": its path would be a link
  // to another site that looks like ours. Words, then.
  if (/^\/[/\\]/.test(url.pathname)) return null;
  const path = url.pathname.replace(/^\/(?:de|fr|es)(?=\/)/, "");
  const href = `${url.pathname}${url.search}${url.hash}`;
  const n = (given) => (/^[1-9][0-9]{0,8}$/.test(String(given || "")) ? Number(given) : null);
  let found = path.match(/^\/m\/([A-Za-z0-9]{10})(?:\/v\/([1-9][0-9]{0,5}))?\/?$/);
  if (found) {
    const step = n(url.searchParams.get("step"));
    // A version's own page (/m/X/v/N): its card is that version's, with its
    // picture, as a work in progress posts each one (api/_wip.js).
    const version = found[2] ? Number(found[2]) : null;
    return step ? { href, kind: "step", model: found[1], step }
      : { href, kind: "model", model: found[1], ...(version ? { version } : {}) };
  }
  if (path === "/app" && MODEL.test(url.searchParams.get("view") || "")) {
    const step = n(url.searchParams.get("step"));
    const model = url.searchParams.get("view");
    return step ? { href, kind: "step", model, step } : { href, kind: "model", model };
  }
  found = path.match(/^\/library\/set\/([A-Za-z0-9][A-Za-z0-9.-]{0,29})\/?$/);
  if (found) return { href, kind: "set", set: found[1] };
  if (path === "/challenge" || path === "/challenge/") {
    const id = n(url.searchParams.get("id"));
    return id ? { href, kind: "challenge", challenge: id } : { href, kind: "page" };
  }
  found = path.match(/^\/talk\/t\/([1-9][0-9]{0,11})(?:\/[a-z0-9-]*)?\/?$/);
  if (found) return { href, kind: "thread", thread: Number(found[1]) };
  return { href, kind: "page" };
}

/// [text] in pieces: {text} for words, {link, at} for a link of this site
/// or a part (linkOf), as typed in [at]. A link's last full stop, comma or
/// bracket is the sentence's, not the link's. Pure.
export function piecesOf(text, hosts = SITE_HOSTS) {
  const pieces = [];
  let from = 0;
  const words = String(text || "");
  for (const match of words.matchAll(URL_IN)) {
    let raw = match[0];
    for (;;) {
      const opened = (raw.match(/\(/g) || []).length;
      const closed = (raw.match(/\)/g) || []).length;
      if (/[.,;:!?\]}]$/.test(raw) || (raw.endsWith(")") && closed > opened)) raw = raw.slice(0, -1);
      else break;
    }
    const link = linkOf(raw, hosts);
    if (!link) continue;
    if (match.index > from) pieces.push({ text: words.slice(from, match.index) });
    pieces.push({ link, at: raw });
    from = match.index + raw.length;
  }
  if (from < words.length) pieces.push({ text: words.slice(from) });
  return pieces;
}

/// What a post links that is drawn as a card under it, each once, six at
/// most: models, steps, sets, challenges and parts.
export function embedsIn(text, hosts = SITE_HOSTS) {
  const seen = new Set();
  const out = [];
  for (const piece of piecesOf(text, hosts)) {
    const link = piece.link;
    if (!link || !["model", "step", "set", "challenge", "part"].includes(link.kind)) continue;
    const key = JSON.stringify([link.kind, link.model, link.step, link.set, link.challenge, link.part, link.version]);
    if (seen.has(key)) continue;
    seen.add(key);
    out.push(link);
    if (out.length === 6) break;
  }
  return out;
}

/// [text]'s lines in blocks: [{quote, text}], each run of lines begun ">"
/// one quote (its ">" and the one space after it taken off), the lines
/// round a quote without the blank line that sets it apart. Pure.
export function blocksOf(text) {
  const blocks = [];
  for (const line of String(text || "").split("\n")) {
    const quote = /^\s*>/.test(line);
    const words = quote ? line.replace(/^\s*> ?/, "") : line;
    const last = blocks[blocks.length - 1];
    if (last && last.quote === quote) last.text += `\n${words}`;
    else blocks.push({ quote, text: words });
  }
  if (blocks.length === 1) return blocks;
  return blocks.map((one) => ({ ...one, text: one.text.replace(/^\n+|\n+$/g, "") })).filter((one) => one.text.trim() !== "");
}

/// A post's words as HTML: escaped, its lines kept (the page's pre-wrap),
/// each run of lines begun ">" a quote (Quote on a post writes one), each
/// @handle it named ([mentions]) a link to them, each link of this site a
/// link, any other link the words it is. Pure.
export function bodyHtml(text, mentions = [], hosts = SITE_HOSTS) {
  return blocksOf(text).map((one) => (one.quote
    ? `<blockquote class="talk-quote">${inlineHtml(one.text, mentions, hosts)}</blockquote>`
    : inlineHtml(one.text, mentions, hosts))).join("");
}

/// One block of a post's words as HTML (bodyHtml).
function inlineHtml(text, mentions, hosts) {
  let out = "";
  for (const piece of piecesOf(text, hosts)) {
    if (piece.link && piece.link.href) {
      out += `<a href="${escapeHtml(piece.link.href)}">${escapeHtml(piece.at)}</a>`;
      continue;
    }
    if (piece.link) {
      out += escapeHtml(piece.at);
      continue;
    }
    for (const bit of mentionPieces(piece.text, mentions)) {
      out += typeof bit === "string" ? escapeHtml(bit)
        : `<a class="mention" href="${langAt()}/u/${encodeURIComponent(bit.handle)}" title="${escapeHtml(bit.name)}">${escapeHtml(bit.at)}</a>`;
    }
  }
  return out;
}

// ---------------------------------------------------------------------------
// Pure: a list's page and a search's words.

/// What a list's address asks (/talk?sort=top&in=month&page=3): {board,
/// q, sort, period, page}, each one a list knows or its default.
export function listAsked(query = {}) {
  const board = query.board === undefined || query.board === "" ? null : String(query.board);
  // A pasted word's zero-width joins and marks out, so "hin​ge" finds hinge.
  const q = String(query.q || "").replace(/[​-‏⁠﻿]/g, "").replace(/\s+/g, " ").trim().slice(0, 200);
  const given = String(query.sort || "");
  const sort = SORTS.includes(given) || given === "unread" ? given : "latest";
  const period = sort === "top" && PERIODS.includes(String(query.in || "")) ? String(query.in) : null;
  const page = Math.min(100000, whole(query.page) || 1);
  return { board, q, sort, period, page };
}

/// A list's path as asked (no language: talkShell adds it), the page and
/// the sort said only when not the first and not Latest.
export function listPath({ board = null, q = "", sort = "latest", period = null, page = 1, tests = false } = {}) {
  const params = new URLSearchParams();
  if (q) params.set("q", q);
  if (sort && sort !== "latest") params.set("sort", sort);
  if (sort === "top" && period) params.set("in", period);
  if (page > 1) params.set("page", String(page));
  if (tests) params.set("tests", "1");
  const search = params.toString();
  return `/talk${board ? `/b/${board}` : ""}${search ? `?${search}` : ""}`;
}

/// A thread's page's path: its own (threadPath), ?page=N past the first.
export function threadPagePath(thread, page = 1, tests = false) {
  const params = new URLSearchParams();
  if (page > 1) params.set("page", String(page));
  if (tests) params.set("tests", "1");
  const search = params.toString();
  return `${threadPath(thread)}${search ? `?${search}` : ""}`;
}

/// Post [id]'s own link in [thread]: its page found from it (?post=), the
/// page scrolled to it. A link that stays right as the thread grows.
export function postPath(thread, id, tests = false) {
  return `${threadPath(thread)}?post=${Number(id) || 0}${tests ? "&tests=1" : ""}#post-${Number(id) || 0}`;
}

/// The words a search looks for, as talk_query reads them: lower case,
/// letters and digits, at most eight. Pure.
export function searchWords(q) {
  return [...new Set(String(q || "").toLowerCase().match(/[\p{L}\p{N}]+/gu) || [])].slice(0, 8);
}

const escapeRegExp = (text) => text.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");

/// Where [words] are in a text: each as the start of a word, as a search
/// finds them (talk_query: "hing" finds "hinges").
const wordsFound = (words) => new RegExp(`(?<![\\p{L}\\p{N}])(?:${words.map(escapeRegExp).join("|")})[\\p{L}\\p{N}]*`, "giu");

/// [text] escaped, each of [words] found in it marked. Pure.
export function markedHtml(text, words = []) {
  const plain = String(text || "");
  if (!words.length) return escapeHtml(plain);
  let out = "";
  let at = 0;
  for (const found of plain.matchAll(wordsFound(words))) {
    out += `${escapeHtml(plain.slice(at, found.index))}<mark>${escapeHtml(found[0])}</mark>`;
    at = found.index + found[0].length;
  }
  return out + escapeHtml(plain.slice(at));
}

/// [text] on one line, cut to about [size] characters round the first of
/// [words] found, escaped and each found word marked, "…" where it was
/// cut; its start where none is. Pure.
export function excerptHtml(text, words = [], size = 180) {
  const plain = String(text || "").replace(/\s+/g, " ").trim();
  const first = words.length ? plain.search(wordsFound(words)) : -1;
  let from = first > size / 3 ? first - Math.floor(size / 3) : 0;
  if (from > 0) {
    const space = plain.indexOf(" ", from);
    if (space > -1 && space < first) from = space + 1;
  }
  let piece = plain.slice(from, from + size);
  const cut = from + size < plain.length;
  if (cut) piece = piece.replace(/\s+\S*$/, "");
  return `${from > 0 ? "…" : ""}${markedHtml(piece, words)}${cut ? "…" : ""}`;
}

// ---------------------------------------------------------------------------
// Pure: words and pieces of a page.

/// A board's name and what it is for, in the page's language.
export function boardSaid(board) {
  if (board === "show") return { name: say("Show and tell"), about: say("Models you built, photos of real builds and work in progress.") };
  if (board === "help") return { name: say("Help"), about: say("How to build something, the studio, parts and colours.") };
  if (board === "ideas") return { name: say("Ideas"), about: say("Ideas for models, and for Brickworks itself.") };
  if (board === "challenges") return { name: say("Challenges"), about: say("Each month’s challenge has its own thread: ask, show progress, cheer.") };
  if (board === "news") return { name: say("News"), about: say("What is new on Brickworks, from the team.") };
  return { name: say("Latest"), about: say("Every board, newest talk first.") };
}

/// How much of a description a results page shows: about 155 characters.
const ABOUT_MOST = 155;

/// A board's description where a search shows it (seorender: Ideas' and
/// News' were one line of 44 characters): what it is for, then how many
/// threads it holds and the newest by their titles, as many as fit.
export function boardAbout(said, listed) {
  const titles = (listed?.threads || []).map((one) => String(one?.title || "").replace(/\s+/g, " ").trim()).filter(Boolean);
  if (!titles.length) return said.about;
  const threads = counted(Number(listed.total) || titles.length, "thread");
  const line = (shown) => `${said.about} ${say("{threads}, the newest: {titles}.", { threads,
    titles: shown.map((title) => say("“{title}”", { title })).join(", ") })}`;
  let shown = 1;
  while (shown < titles.length && line(titles.slice(0, shown + 1)).length <= ABOUT_MOST) shown += 1;
  const made = line(titles.slice(0, shown));
  // A board of one or two threads: the newest's first words after them.
  const newest = String(listed.threads[0]?.said || "").replace(/\s+/g, " ").trim();
  return summary(made.length < 120 && newest ? `${made} ${newest}` : made, ABOUT_MOST);
}

/// A thread's title, its page [n] past the first said, and the forum's name
/// after it where it fits (fitTitle): a builder's title is never cut.
export function threadTitle(title, n = 1) {
  const own = n > 1 ? `${title} · ${say("page {n}", { n: number(n) })}` : String(title);
  return fitTitle([say("{title} · Brickworks Talk", { title: own }), own]);
}

/// A thread's description where a search shows it (seorender: a thread
/// whose first post repeats its title said one line of 24 characters):
/// its first post, under its title where the post does not begin with it;
/// and while that is short, who started it in which board and how many
/// replied.
export function threadAbout(page) {
  const thread = page.thread;
  const title = String(thread.title || "").replace(/\s+/g, " ").trim();
  const first = page.first || (page.posts || []).find((one) => one.first) || null;
  const body = String(first?.body || "").replace(/\s+/g, " ").trim();
  const said = !body || body === title ? title : body.toLowerCase().startsWith(title.toLowerCase()) ? body : `${title}: ${body}`;
  // Asked from the studio: the model and the parts it asks about, as its
  // head shows them (api/_asks.js askHtml).
  const ask = thread.ask?.name ? say("Asked from the studio about {name}: {parts}.", { name: say("“{title}”", { title: thread.ask.name }),
    parts: (thread.ask.parts || []).map((one) => String(one?.name || one?.part || "")).filter(Boolean).slice(0, 4).join(", ") })
    .replace(/: \.$/, ".") : "";
  const lead = ask ? `${/[.?!…]$/.test(said) ? said : `${said}.`} ${ask}` : said;
  if (lead.length >= 120) return summary(lead, ABOUT_MOST);
  const replies = Number(page.total) > 0 ? Number(page.total) - 1 : (page.posts || []).filter((one) => !one.first).length;
  const named = { who: first?.by || say("A builder"), board: boardSaid(thread.board).name, replies: counted(replies, "reply", "replies") };
  const facts = replies ? say("Started by {who} in {board} on Brickworks Talk, with {replies}.", named)
    : say("Started by {who} in {board} on Brickworks Talk.", named);
  return summary(`${/[.?!…]$/.test(lead) ? lead : `${lead}.`} ${facts}`, ABOUT_MOST);
}

/// A sort's name, as its tab says it.
export function sortSaid(sort) {
  if (sort === "new") return say("New threads");
  if (sort === "top") return say("Top");
  if (sort === "unanswered") return say("Unanswered");
  if (sort === "unread") return say("Unread");
  return say("Latest");
}

/// Top's period, as its pill says it; none is all time.
export function periodSaid(period) {
  if (period === "week") return say("This week");
  if (period === "month") return say("This month");
  if (period === "year") return say("This year");
  return say("All time");
}

/// Each board's icon (web/icons.svg), on its tile and on a thread's row
/// that has no picture of its own (sitebold, 2026-11-23); Latest's is talk.
export const BOARD_ICONS = { show: "camera", help: "help", ideas: "spark", challenges: "award", news: "news" };
const boardIcon = (board) => BOARD_ICONS[board] || "comment";

/// When, as a forum says it: just now, minutes and hours ago, yesterday,
/// then the day. [now] in ms.
export function whenSaid(iso, now = Date.now()) {
  const at = Date.parse(iso || "");
  if (!Number.isFinite(at)) return "";
  const minutes = Math.floor((now - at) / 60000);
  if (minutes < 1) return say("just now");
  if (minutes < 60) return say("{n} min ago", { n: minutes });
  if (minutes < 24 * 60) return say("{n} h ago", { n: Math.floor(minutes / 60) });
  if (minutes < 48 * 60) return say("yesterday");
  const locale = globalThis.brickworksLang?.locale || "en-GB";
  const sameYear = new Date(at).getUTCFullYear() === new Date(now).getUTCFullYear();
  return new Intl.DateTimeFormat(locale, { day: "numeric", month: "short", ...(sameYear ? {} : { year: "numeric" }),
    timeZone: "UTC" }).format(at);
}

const timeHtml = (iso, now) => {
  const at = Date.parse(iso || "");
  return Number.isFinite(at) ? `<time datetime="${new Date(at).toISOString()}">${escapeHtml(whenSaid(iso, now))}</time>` : "";
};

/// A challenge's row tile while it has no picture: its month alone on a
/// calendar's page, in the page's language; the one open now banded in
/// red, the ones to come quieter (sitebold, 2026-11-23: the challenges'
/// board was a column of one icon). Not its year: "2027 / Oct" read as a
/// mistake (the lead, 2026-11-23). "" without a month.
const monthTileHtml = (challenge, now) => {
  const state = challengeState(challenge, now);
  if (!state) return "";
  return `<span class="talk-tile talk-month b-challenges ${state}"><b>${escapeHtml(monthOf(challenge))}</b></span>`;
};

/// Where [challenge] ({starts_on, ends_on}) is at [now]: "soon" before its
/// first day, "ran" after its last, else "open"; "" without days.
export function challengeState(challenge, now = Date.now()) {
  const from = Date.parse(`${challenge?.starts_on || ""}T00:00:00Z`);
  if (!Number.isFinite(from)) return "";
  const to = Date.parse(`${challenge.ends_on || ""}T23:59:59Z`);
  return now < from ? "soon" : Number.isFinite(to) && now > to ? "ran" : "open";
}

/// [challenge]'s month, short, in the page's language: "Dec", "déc".
const monthOf = (challenge) => {
  const from = Date.parse(`${challenge?.starts_on || ""}T00:00:00Z`);
  if (!Number.isFinite(from)) return "";
  const locale = globalThis.brickworksLang?.locale || "en-GB";
  return new Intl.DateTimeFormat(locale, { month: "short", timeZone: "UTC" }).format(from).replace(/\.$/, "");
};

/// Whether [thread], in a list of every board's, goes into its one row of
/// the other months' challenges (foldRowHtml): a month's own thread for a
/// challenge not open at [now], that nobody has replied to.
const folds = (thread, now) => thread?.board === "challenges" && !thread.pinned && Boolean(thread.challenge)
  && ["soon", "ran"].includes(challengeState(thread.challenge, now)) && !(Number(thread.replies) > 0);

/// The other months' challenges' threads [threads] (folds) as the list's
/// foot (sitewalk4, 2026-11-30): eleven threads of next year's challenges,
/// each at "0 replies, 0 views", were Talk's first screen on a phone, and
/// "Oct", "Sept" read as months gone. Not a thread, so not a row of them
/// (uxaudit7: "11 more challenges" stood second in the list with a board's
/// tile, a title and no replies, as a thread nobody answered): one quiet line
/// under the threads, its count a link to the Challenges board, then the
/// next ones by month and name, the soonest first, then the latest that ran.
export function foldRowHtml(threads, { now = Date.now(), tests = false } = {}) {
  const at = langAt();
  const href = `${at}/talk/b/challenges${tests ? "?tests=1" : ""}`;
  const by = (one) => one.challenge?.starts_on;
  const soon = threads.filter((one) => challengeState(one.challenge, now) === "soon").sort(byTime(by));
  const ran = threads.filter((one) => challengeState(one.challenge, now) === "ran").sort(byTime(by, { newest: true }));
  const n = threads.length;
  const title = !ran.length ? say("{n} challenges to come", { n: number(n) })
    : !soon.length ? say("{n} earlier challenges", { n: number(n) }) : say("{n} more challenges", { n: number(n) });
  const names = [...soon, ...ran].slice(0, 6).map((one) => `<span class="talk-fold-one"><span class="talk-fold-month">${escapeHtml(monthOf(one.challenge))}</span>`
    + ` <span lang="en">${escapeHtml(String(one.challenge?.title || one.title || ""))}</span></span>`).join(" · ");
  return `<li class="talk-fold-foot" data-fold="${n}" data-board="challenges">`
    + `<a class="talk-fold-go" href="${href}">${asText(title)}${iconHtml("next")}</a>`
    + `<span class="talk-fold-names">${names}${n > 6 ? " …" : ""}</span></li>`;
}

/// Whether a list of [threads] has its replies and views columns: only once
/// one of them has a reply (oneroom, community1's item 3: six threads at
/// "0 replies" in a column of zeros read as a room nobody answers in). A
/// count is shown once there is one, as no card of the home says 0. Pure.
export const counting = (threads) => (threads || []).some((one) => Number(one?.replies) > 0);

/// [threads] as a list's rows (threadLineHtml): in every board's list and
/// not a search, the other months' challenges nobody has replied to folded
/// into the line at the list's foot (foldRowHtml).
export function rowsHtml(threads, { now = Date.now(), board = null, words = [], tests = false } = {}) {
  const folded = !board && !words.length ? threads.filter((one) => folds(one, now)) : [];
  const fold = folded.length > 1 ? new Set(folded) : new Set();
  return threads.filter((one) => !fold.has(one)).map((one) => threadLineHtml(one, { now, board, words, tests })).join("")
    + (fold.size ? foldRowHtml(folded, { now, tests }) : "");
}

/// A person's name, a link to their page when they have one.
const whoHtml = (who) => (who && who.handle
  ? `<a href="${langAt()}/u/${encodeURIComponent(who.handle)}">${escapeHtml(who.name || who.handle)}</a>`
  : `<b>${escapeHtml(say("A builder"))}</b>`);

/// A model's small picture, as its card shows it.
const modelPicture = (model) => {
  if (!model || !MODEL.test(model.id || "")) return "";
  const version = Date.parse(model.updated_at || "") || 0;
  return model.has_thumb ? `/m/${model.id}.webp?v=${version.toString(36)}` : model.has_image ? `/m/${model.id}.png` : "";
};

/// The pictures of the challenges [threads] are about, as their rows show
/// them (api/_challenges.js challengeCards): looked up once for the list,
/// and only when it holds a challenge's thread. Put on the threads with
/// withChallengeCards.
const challengeCardsIn = (threads, tests) => {
  const ids = [...new Set((threads || []).map((one) => Number(one?.challenge?.id) || 0).filter(Boolean))];
  return ids.length ? challengeCards(ids, tests).catch(() => new Map()) : Promise.resolve(new Map());
};

/// [threads], each challenge's with its picture from [cards] as
/// thread.challenge.card, and the one open now with how many entries it
/// has as thread.challenge.entries. Pure.
const withChallengeCards = (threads, cards) => (threads || []).map((one) => {
  const found = cards.get(Number(one?.challenge?.id));
  if (!found) return one;
  const challenge = { ...one.challenge };
  if (found.card) challenge.card = found.card;
  if (Number.isSafeInteger(found.entries)) challenge.entries = found.entries;
  return { ...one, challenge };
});

/// One row of a list of threads, as a forum lays one out (sitebold,
/// 2026-11-23): the picture of the model it is about, its challenge's
/// (thread.challenge.card, withChallengeCards) or its photo, else a
/// challenge's month (monthTileHtml) or its board's icon on a tile; its title (a link) and first words; who
/// started it and when; then, at the row's end, the starter's avatar with
/// the last replier's over it, how many replied and when the last did, or
/// an invitation to be the first; its marks: pinned, locked, its board,
/// new; and Reply, the composer in the row (feedinline). Never "0 replies"
/// (sitepolish).
export function threadRowHtml(thread, { now = Date.now(), board = null } = {}) {
  const at = langAt();
  const pills = [
    thread.pinned ? `<span class="pill">${asText(say("Pinned"))}</span>` : "",
    thread.locked ? `<span class="pill">${asText(say("Locked"))}</span>` : "",
    board ? "" : `<a class="pill" href="${at}/talk/b/${thread.board}">${asText(boardSaid(thread.board).name)}</a>`,
    thread.unread ? `<span class="pill new">${asText(say("New"))}</span>` : "",
  ].filter(Boolean).join(" ");
  const picture = modelPicture(thread.model) || modelPicture(thread.challenge?.card)
    || (thread.photo && PHOTO.test(thread.photo.id || "") ? `/talk/p/${thread.photo.id}.card.jpg` : "");
  const replies = Number(thread.replies) || 0;
  const href = `${at}${threadPath(thread)}`;
  const last = replies && thread.last_by ? thread.last_by : null;
  const faces = [thread.by?.handle || thread.by?.name ? avatarHtml(thread.by, { size: "small" }) : "",
    last && (last.handle || last.name) && last.handle !== thread.by?.handle ? avatarHtml(last, { size: "small" }) : ""].join("");
  // The site's one row (site.css .list-row): its picture or tile, its
  // title, what it says, who and when, and who replied last at its end.
  // The count carries data-replies, which a reply made in the row (web/composer.js
  // replyInCard, feedinline) counts up; at none it invites the first.
  const lastLine = replies
    ? `<span class="talk-replies" data-replies="${replies}">${escapeHtml(replies === 1 ? say("1 reply") : say("{n} replies", { n: number(replies) }))}</span>`
      + `<small>${last ? `${sayHtml("last from {who}", { who: escapeHtml(last.name || "") })} ` : ""}${timeHtml(thread.last_at, now)}</small>`
    : `<span class="talk-replies talk-first" data-replies="0">${asText(say("Be the first to reply"))}</span>`;
  // Reply, which opens the composer in the row (web/talk.js, feedinline);
  // the thread's own box without a script, on a thread that takes replies.
  const reply = thread.locked ? "" : ` · <a class="talk-row-reply" href="${href}#reply" data-reply-thread="${Number(thread.id)}"`
    + ` aria-expanded="false" aria-label="${asText(say("Reply to {name}", { name: thread.title }))}">${asText(say("Reply"))}</a>`;
  const words = saidUnderTitle(thread.title, thread.said);
  return `<li class="list-row talk-row${thread.pinned ? " pinned" : ""}${picture ? "" : " no-picture"}" data-thread="${Number(thread.id)}" data-board="${thread.board}">`
    + `<a class="row-pic talk-row-pic" href="${href}" tabindex="-1" aria-hidden="true">${picture
      ? `<img src="${escapeHtml(picture)}" alt="" loading="lazy" width="96" height="72">`
      : monthTileHtml(thread.challenge, now) || `<span class="talk-tile b-${thread.board}">${iconHtml(boardIcon(thread.board))}</span>`}</a>`
    + `<div class="row-body talk-row-main"><h3 class="row-title talk-row-title"><a href="${href}">${escapeHtml(thread.title)}</a></h3>`
    + `${words ? `<p class="row-said talk-row-said">${escapeHtml(summary(words, 160))}</p>` : ""}`
    + `<div class="talk-row-foot"><p class="row-meta talk-row-meta">`
    + `<span>${sayHtml("{who} started it", { who: whoHtml(thread.by) })} · ${timeHtml(thread.at, now)}${reply}</span></p>`
    + `${pills ? `<p class="pills">${pills}</p>` : ""}</div></div>`
    + `<div class="row-act talk-row-end"><span class="talk-faces">${faces}</span><span class="talk-last">${lastLine}</span></div></li>`;
}

/// A count as a forum's columns show it: 1,234 up to ten thousand, then
/// 12K (the page's language's own way of shortening it).
export function countShort(n) {
  const value = Number(n) || 0;
  if (value < 10000) return number(value);
  const locale = globalThis.brickworksLang?.locale || "en-GB";
  return new Intl.NumberFormat(locale, { notation: "compact", maximumFractionDigits: 1 }).format(value);
}

/// The picture of a thread's row: the model it is about, its challenge's,
/// its photo, else the first model its first post links ([thread.linked],
/// put on it by linkedModels). "" for none.
const rowPicture = (thread) => modelPicture(thread.model) || modelPicture(thread.challenge?.card)
  || (thread.photo && PHOTO.test(thread.photo.id || "") ? `/talk/p/${thread.photo.id}.card.jpg` : "")
  || modelPicture(thread.linked);

/// One thread in a list of Talk's (talk2, 2026-11-27), as a forum lays
/// one out so a page of thirty reads at a glance: its picture or board's
/// tile; its title (to the first post the reader has not read, when there
/// is one), its marks (pinned, locked, answered, new, how many new) and
/// one line of what it says, or for a search the words found in it,
/// marked; who started it and when, its board where the list is every
/// board's, and Reply (the composer in the row, feedinline); then in
/// columns who is in it, replies, views and when the last post came and
/// whose. On a phone the columns are one line under the words. A count is
/// said once it is one; a list where nobody has replied yet has no replies
/// or views column at all (counting, threadsHtml's .talk-table.quiet).
export function threadLineHtml(thread, { now = Date.now(), board = null, words = [], tests = false } = {}) {
  const at = langAt();
  const path = `${at}${threadPath(thread)}`;
  const firstNew = Number(thread.first_new) || 0;
  const newPosts = Number(thread.new_posts) || 0;
  const fresh = thread.fresh === true;
  const href = firstNew ? `${at}${postPath(thread, firstNew, tests)}` : `${path}${tests ? "?tests=1" : ""}`;
  const replies = Number(thread.replies) || 0;
  const counted = thread.views !== undefined && thread.views !== null;
  const last = replies && thread.last_by ? thread.last_by : null;
  const marks = [
    thread.pinned ? `<span class="pill">${asText(say("Pinned"))}</span>` : "",
    thread.locked ? `<span class="pill">${asText(say("Locked"))}</span>` : "",
    thread.answered ? `<span class="pill answered">${iconHtml("check")}${asText(say("Answered"))}</span>` : "",
    fresh ? `<span class="pill new">${asText(say("New"))}</span>` : "",
    newPosts && firstNew ? `<a class="pill new" href="${escapeHtml(href)}">${escapeHtml(newPosts === 1 ? say("1 new") : say("{n} new", { n: number(newPosts) }))}</a>` : "",
  ].filter(Boolean).join("");
  const picture = rowPicture(thread);
  const hit = thread.hit && thread.hit.body ? thread.hit : null;
  const first = saidUnderTitle(thread.title, thread.said);
  const said = hit ? excerptHtml(hit.body, words, 200) : first ? excerptHtml(first, words, 160) : "";
  const faces = [thread.by?.handle || thread.by?.name ? avatarHtml(thread.by, { size: "small" }) : "",
    last && (last.handle || last.name) && last.handle !== thread.by?.handle ? avatarHtml(last, { size: "small" }) : ""].join("");
  // Reply, after who started it; on a phone at the end of the counts' line
  // instead (talk.css), so neither line wraps. One shown at a time.
  const replyLink = (where) => `<a class="talk-row-reply ${where}" href="${path}${tests ? "?tests=1" : ""}#reply" data-reply-thread="${Number(thread.id)}"`
    + ` aria-expanded="false" aria-label="${asText(say("Reply to {name}", { name: thread.title }))}">${asText(say("Reply"))}</a>`;
  const reply = thread.locked ? "" : `<span class="talk-row-reply-at"> · ${replyLink("in-meta")}</span>`;
  const boardLink = board ? "" : `<a class="talk-row-board b-${thread.board}" href="${at}/talk/b/${thread.board}">${asText(boardSaid(thread.board).name)}</a> · `;
  const unread = fresh || newPosts > 0;
  // The month's challenge with nothing in it yet says how to enter, in one
  // line shown on a phone too, where a row's words are not (sitewalk4): its
  // entries counted by challengeCards (withChallengeCards).
  const enter = !words.length && thread.challenge && thread.challenge.entries === 0 && challengeState(thread.challenge, now) === "open"
    ? `<p class="talk-row-enter">${sayHtml("Build yours, then press {button} in Share.", {
      button: `<b>${asText(say("Enter {title}", { title: String(thread.challenge.title || thread.title || "") }))}</b>` })}</p>` : "";
  return `<li class="list-row talk-row talk-line${unread ? " unread" : ""}${thread.pinned ? " pinned" : ""}${thread.answered ? " answered" : ""}${picture ? "" : " no-picture"}"`
    + ` data-thread="${Number(thread.id)}" data-board="${thread.board}">`
    + `<a class="row-pic talk-row-pic" href="${escapeHtml(href)}" tabindex="-1" aria-hidden="true">${picture
      ? `<img src="${escapeHtml(picture)}" alt="" loading="lazy" width="96" height="72">`
      : monthTileHtml(thread.challenge, now) || `<span class="talk-tile b-${thread.board}">${iconHtml(boardIcon(thread.board))}</span>`}</a>`
    + `<div class="row-body talk-row-main"><h3 class="row-title talk-row-title"><a href="${escapeHtml(href)}">${markedHtml(thread.title, words)}</a>`
    + `${marks ? ` <span class="talk-marks">${marks}</span>` : ""}</h3>`
    + `${said && !enter ? `<p class="row-said talk-row-said">${hit && !hit.first ? `<span class="talk-hit-said">${asText(say("In a reply:"))}</span> ` : ""}${said}</p>` : ""}`
    + `${enter}<p class="row-meta talk-row-meta"><span>${boardLink}${sayHtml("{who} started it", { who: whoHtml(thread.by) })}<span class="talk-row-when"> · ${timeHtml(thread.at, now)}</span>${reply}</span></p></div>`
    + `<div class="row-act talk-row-end talk-stats"><span class="talk-faces">${faces}</span>`
    // Its count once it has one; at none the cell kept empty for its column
    // (composer.js fills <b> and <small> when a reply is made in the row).
    + `<span class="talk-stat talk-replies" data-replies="${replies}">${replies
      ? `<b>${escapeHtml(countShort(replies))}</b> <small>${asText(replies === 1 ? say("reply") : say("replies"))}</small>` : "<b></b> <small></small>"}</span>`
    + `${counted ? `<span class="talk-stat talk-views">${Number(thread.views) > 0
      ? `<b>${escapeHtml(countShort(thread.views))}</b> <small>${asText(Number(thread.views) === 1 ? say("view") : say("views"))}</small>` : ""}</span>` : ""}`
    + `<span class="talk-stat talk-activity">${timeHtml(thread.last_at || thread.at, now)}`
    + ` <small>${last ? sayHtml("last from {who}", { who: escapeHtml(last.name || "") }) : asText(say("started"))}</small></span>`
    + `${thread.locked ? "" : replyLink("in-stats")}</div></li>`;
}

/// The cards under a post, for what it links ([embeds], embedsIn), each
/// as [found] has it: a model's or a step's with its picture and name, a
/// set's and a challenge's by their names, a part by its number.
export function embedsHtml(embeds, found = {}) {
  const at = langAt();
  const items = [];
  for (const one of embeds || []) {
    if (one.kind === "model" || one.kind === "step") {
      const model = found.models?.get(one.model);
      if (!model) continue;
      // A version's card shows that version's small picture (api/share.js
      // op=thumb with n, its big one where none was kept).
      const version = one.kind === "model" && one.version ? Number(one.version) : null;
      const picture = version ? `/m/${model.id}/v/${version}.webp` : modelPicture(model);
      const line = one.kind === "step" ? say("Step {n}: open in the studio", { n: number(one.step) })
        : version ? say("Version {n}: open it", { n: number(version) })
        : model.author ? say("by {name}", { name: model.author }) : say("A model in the gallery");
      const opens = one.kind === "step" ? one.href : version ? `${at}/m/${model.id}/v/${version}` : `${at}/m/${model.id}`;
      items.push(`<li class="talk-embed ${one.kind}${version ? " version" : ""}"><a href="${escapeHtml(opens)}">`
        + `${picture ? `<img src="${escapeHtml(picture)}" alt="" loading="lazy" width="120" height="90">` : ""}`
        + `<span><b>${escapeHtml(model.name || say("A model"))}</b><small>${escapeHtml(line)}</small></span></a></li>`);
    } else if (one.kind === "set") {
      items.push(`<li class="talk-embed set"><a href="${at}/library/set/${encodeURIComponent(one.set)}">`
        + `<span><b>${escapeHtml(say("Set {set}", { set: one.set }))}</b><small>${escapeHtml(say("Its page in the library"))}</small></span></a></li>`);
    } else if (one.kind === "challenge") {
      const challenge = found.challenges?.get(one.challenge);
      if (!challenge) continue;
      items.push(`<li class="talk-embed challenge"><a href="${escapeHtml(one.href)}">`
        + `<span><b>${escapeHtml(challenge.title)}</b><small>${escapeHtml(say("The month’s challenge"))}</small></span></a></li>`);
    } else if (one.kind === "part") {
      items.push(`<li class="talk-embed part"><span><b>${escapeHtml(say("Part {part}", { part: one.part }))}</b>`
        + `<small>${escapeHtml(say("Its number, as Rebrickable and BrickLink list it"))}</small></span></li>`);
    }
  }
  return items.length ? `<ul class="talk-embeds">${items.join("")}</ul>` : "";
}

/// The answer a Help thread's starter marked, under the question (talk2):
/// whose it is and its number, its first words, and a link to it in the
/// thread, as a forum shows a solution where the question is.
export function solutionHtml(answer, thread, { hosts = SITE_HOSTS, tests = false } = {}) {
  if (!answer || !answer.id) return "";
  const who = answer.handle ? { handle: answer.handle, name: answer.by || answer.handle } : null;
  const n = Number(answer.n) || 0;
  return `<aside class="talk-solution" aria-label="${asText(say("The answer"))}"><p class="talk-solution-head">${iconHtml("check")}`
    + ` <b>${asText(say("Answered"))}</b> · ${sayHtml("by {who}", { who: whoHtml(who) })}${n ? ` · ${escapeHtml(say("post {n}", { n: number(n) }))}` : ""}</p>`
    + `<div class="comment-body talk-solution-body">${bodyHtml(summary(answer.body || "", 400), answer.mentions || [], hosts)}</div>`
    + `<p class="talk-solution-go"><a href="${langAt()}${escapeHtml(postPath(thread, answer.id, tests))}">${asText(say("See it in the thread"))}</a></p></aside>`;
}

/// One post: its writer's avatar and name (a link), Official on the
/// house's, Started it on the starter's replies, when, its number in the
/// thread (a link to it that stays right as the thread grows), the post it
/// answers and its first words, its words (quotes set apart), its photo,
/// the cards of what it links, the answer under the question, and what the
/// reader may do (Reply, Quote, Copy link; Mark as the answer for whoever
/// asked a Help question), drawn hidden until web/talk.js wires each.
export function postHtml(post, { posts = new Map(), found = {}, hosts = SITE_HOSTS, now = Date.now(), signedIn = false, locked = false,
  thread = null, answer = null, mayAnswer = false, tests = false } = {}) {
  const who = post.handle ? { handle: post.handle, name: post.by || post.handle } : null;
  const id = Number(post.id);
  const isAnswer = Boolean(answer && Number(answer.id) === id);
  const head = [whoHtml(who)];
  if (post.by_house) head.push(`<span class="pill designer">${asText(say("Official"))}</span>`);
  else if (post.by_starter && !post.first) head.push(`<span class="pill designer">${asText(say("Started the thread"))}</span>`);
  if (isAnswer) head.push(`<span class="pill answered">${iconHtml("check")}${asText(say("Answer"))}</span>`);
  head.push(`<a class="talk-when" href="#post-${id}">${timeHtml(post.at, now)}</a>`
    + `${post.edited_at ? ` · ${asText(say("edited"))}` : ""}`);
  const n = Number(post.n) || 0;
  const own = thread ? `${langAt()}${postPath(thread, id, tests)}` : `#post-${id}`;
  const numberLink = n ? `<a class="talk-n" href="${escapeHtml(own)}" data-post-link title="${asText(say("A link to this post"))}"`
    + ` aria-label="${asText(say("Post {n}: a link to it", { n: String(n) }))}">#${n}</a>` : "";
  const answered = post.answers ? posts.get(Number(post.answers)) : null;
  const photo = post.photo && PHOTO.test(post.photo.id || "") ? post.photo : null;
  const name = post.by || say("A builder");
  const acts = [];
  if (!locked) {
    acts.push(`<button type="button" class="link" data-act="reply" aria-label="${asText(say("Reply to {name}", { name }))}">${asText(say("Reply"))}</button>`);
    acts.push(`<button type="button" class="link" data-act="quote" aria-label="${asText(say("Quote {name}", { name }))}">${asText(say("Quote"))}</button>`);
  }
  acts.push(`<button type="button" class="link" data-act="link">${asText(say("Copy link"))}</button>`);
  if (mayAnswer && !post.first) {
    acts.push(isAnswer ? `<button type="button" class="link" data-act="unmark-answer">${asText(say("Not the answer"))}</button>`
      : `<button type="button" class="link" data-act="mark-answer">${asText(say("Mark as the answer"))}</button>`);
  }
  if (post.mine) {
    if (!locked) acts.push(`<button type="button" class="link" data-act="edit">${asText(say("Edit"))}</button>`);
    acts.push(`<button type="button" class="link" data-act="remove">${asText(say("Remove"))}</button>`);
  } else {
    acts.push(`<button type="button" class="link" data-act="report">${asText(say("Report"))}</button>`);
    if (signedIn && post.handle && !post.by_house) acts.push(`<button type="button" class="link" data-act="block">${asText(say("Block"))}</button>`);
  }
  const hidden = post.hidden ? `<p class="note">${asText(post.hidden_by === "reports"
    ? say("Hidden while the site’s owner looks at what was reported: only you see it.")
    : say("Hidden by the site’s owner: only you see it."))}</p>` : "";
  // The post it answers: its writer and first words when it is on this
  // page, else a link to it wherever it is.
  const answering = answered
    ? `<p class="talk-answers"><a href="#post-${Number(answered.id)}">${asText(say("In reply to {name}", { name: answered.by || say("a builder") }))}</a>`
      + `${answered.body ? ` <q>${escapeHtml(summary(String(answered.body).replace(/^\s*>.*$/gm, " "), 90))}</q>` : ""}</p>`
    : post.answers && thread ? `<p class="talk-answers"><a href="${langAt()}${escapeHtml(postPath(thread, post.answers, tests))}">${asText(say("In reply to an earlier post"))}</a></p>` : "";
  return `<li class="comment talk-post${post.by_starter ? " by-owner" : ""}${post.hidden ? " hidden-one" : ""}${post.pin ? " on-part" : ""}${isAnswer ? " is-answer" : ""}" id="post-${id}"`
    + ` data-post="${id}"${n ? ` data-n="${n}"` : ""}${post.handle ? ` data-handle="${escapeHtml(post.handle)}"` : ""} data-name="${escapeHtml(name)}"${post.mine ? " data-mine" : ""}>`
    + avatarHtml({ handle: post.handle || "", name, picture: post.picture || "" })
    + `<div class="comment-main"><p class="comment-head"><span class="talk-post-who">${head.join(" ")}</span>${numberLink}</p>`
    + answering
    + pinLineHtml(post)
    + `<div class="comment-body">${bodyHtml(post.body, post.mentions || [], hosts)}</div>`
    + `${photo ? `<figure class="talk-photo"><a href="/talk/p/${photo.id}.jpg"><img src="/talk/p/${photo.id}.card.jpg" loading="lazy"`
      + `${photo.width && photo.height ? ` width="${Number(photo.width)}" height="${Number(photo.height)}"` : ""}`
      + ` alt="${asText(say("A photo {name} posted", { name }))}"></a></figure>` : ""}`
    + embedsHtml(post.embeds || [], found)
    + (post.first && thread ? solutionHtml(answer, thread, { hosts, tests }) : "")
    + hidden
    + `<p class="comment-acts" data-acts hidden>${acts.join("")}</p></div></li>`;
}

/// The posts of a thread page ([page], talk2_page's or talk_thread_page's),
/// drawn; [mayAnswer] when the reader asked it (Mark as the answer).
export function postsHtml(page, { found = {}, hosts = SITE_HOSTS, now = Date.now(), signedIn = false, mayAnswer = false, tests = false } = {}) {
  const posts = new Map((page.posts || []).map((one) => [Number(one.id), one]));
  const locked = page.thread?.locked === true;
  const answer = page.answer && page.answer.id ? page.answer : null;
  return (page.posts || []).map((post) => postHtml(post, { posts, found, hosts, now, signedIn, locked, thread: page.thread, answer,
    mayAnswer: mayAnswer && page.thread?.board === "help", tests })).join("");
}

/// The talk under the gallery's models (talk_talking's rows): each its
/// model's picture, large, two to a row (sitebold, 2026-11-23), and who
/// said what under it, a link to the comment on its model's page. With
/// none, the newest models, each a way to start some, with who modelled it
/// and "Say something about it": never that nobody has (oneroom).
export function talkingHtml(rows, models = [], now = Date.now()) {
  const at = langAt();
  const tile = (href, picture, words) => `<li><a href="${escapeHtml(href)}">`
    + `<span class="talk-talking-pic">${picture ? `<img src="${escapeHtml(picture)}" alt="" loading="lazy" width="160" height="120">` : ""}</span>`
    + `<span class="talk-talking-words">${words}</span></a></li>`;
  if (rows.length) {
    return `<ol class="talk-talking">${rows.map((one) => tile(`${at}/m/${encodeURIComponent(one.model)}#comment-${Number(one.comment)}`,
      modelPicture({ id: one.model, has_thumb: one.has_thumb, has_image: one.has_image, updated_at: one.updated_at }),
      `<b>${escapeHtml(one.name || say("a model"))}</b><q>${escapeHtml(summary(one.said, 90))}</q>`
      + `<small>${escapeHtml(one.by?.name || say("A builder"))} · ${escapeHtml(whenSaid(one.at, now))}</small>`)).join("")}</ol>`;
  }
  if (!models.length) return `<p class="note">${asText(say("What builders say under the gallery’s models shows here."))}</p>`;
  return `<p class="note">${asText(say("New in the gallery: tell its builder what you think."))}</p>`
    + `<ol class="talk-talking">${models.map((one) => {
      const who = modellerOf(one) || one.author;
      return tile(`${at}/m/${encodeURIComponent(one.id)}#comments`, modelPicture(one),
        `<b>${escapeHtml(one.name)}</b><small>${escapeHtml(who ? say("by {name}", { name: who }) : say("A model in the gallery"))}</small>`
        + `<span class="talk-say">${asText(say("Say something about it"))}</span>`);
    }).join("")}</ol>`;
}

/// The boards as tabs on the head's foot (talk2, 2026-11-27: sitebold's
/// row of tiles was two rows of a phone's screen before any thread): Latest,
/// then each board with its count of threads, the one shown marked. Each
/// keeps the sort and its period; a search and a page are the board's own.
/// One room while Talk is small (oneroom, community1's item 3): a board has
/// its tab once it holds BOARD_TAB_AT threads (or is the one shown), and
/// with no such board there is no row of tabs, only the one list. Every
/// board stays a link in the aside's list of them (boardsListHtml).
export const BOARD_TAB_AT = 10;
export function boardTabsHtml({ board = null, counts = {}, sort = "latest", period = null, tests = false } = {}) {
  const at = langAt();
  const tab = (id) => {
    const n = id ? Number(counts[id]) || 0 : 0;
    return `<a class="b-${id || "latest"}" href="${at}${escapeHtml(listPath({ board: id, sort, period, tests }))}"${board === id ? ' aria-current="page"' : ""}>`
      + `${asText(id ? boardSaid(id).name : say("All boards"))}${n ? ` <span class="n">${escapeHtml(number(n))}</span>` : ""}</a>`;
  };
  const shown = BOARDS.filter((id) => id === board || (Number(counts[id]) || 0) >= BOARD_TAB_AT);
  if (!shown.length) return "";
  return `<nav class="tabs talk-boards" aria-label="${asText(say("Boards"))}">${tab(null)}${shown.map(tab).join("")}</nav>`;
}

/// How the threads are sorted, as a row of pills over them: Latest, New
/// threads, Top, Unanswered, and Unread (a signed-in reader's, drawn hidden
/// for web/talk.js to show with its count); under Top, its period. Links,
/// each keeping the board and the search.
export function sortsHtml({ board = null, q = "", sort = "latest", period = null, tests = false } = {}) {
  const at = langAt();
  const pill = (one, attrs = "") => `<li${attrs}><a class="pill" href="${at}${escapeHtml(listPath({ board, q, sort: one, period: one === "top" ? period : null, tests }))}"`
    + `${sort === one ? ' aria-current="true"' : ""}>${asText(sortSaid(one))}${one === "unread" ? ' <span class="n" data-unread-n></span>' : ""}</a></li>`;
  const periods = sort === "top"
    ? `<ul class="pills talk-periods" aria-label="${asText(say("Top threads of"))}">${[...PERIODS, null].map((one) => `<li><a class="pill" href="${at}${escapeHtml(listPath({ board, q, sort: "top", period: one, tests }))}"`
      + `${period === one ? ' aria-current="true"' : ""}>${asText(periodSaid(one))}</a></li>`).join("")}</ul>` : "";
  return `<div class="talk-tools"><nav class="talk-sorts" aria-label="${asText(say("Sort the threads"))}"><ul class="pills scroller">`
    + `${SORTS.map((one) => pill(one)).join("")}${pill("unread", sort === "unread" ? " data-unread" : " data-unread hidden")}</ul></nav>${periods}</div>`;
}

/// The way to a thread as schema.org's BreadcrumbList (seoaudit): Talk, its
/// board, the thread at [url]; [at] the page's language's part of an
/// address ("/de"). Escaped for a <script> block, as threadSchema is.
export function threadTrail(thread, origin, at, url) {
  const crumbs = [[say("Talk"), `${origin}${at}/talk`],
    ...(BOARDS.includes(thread?.board) ? [[boardSaid(thread.board).name, `${origin}${at}/talk/b/${thread.board}`]] : []),
    [thread?.title || "Talk", url]];
  return JSON.stringify({ "@context": "https://schema.org", "@type": "BreadcrumbList",
    itemListElement: crumbs.map(([name, item], n) => ({ "@type": "ListItem", position: n + 1, name, item })) })
    .replace(/</g, "\\u003c");
}

/// A thread's schema.org data (Google's forum results): a Help question
/// with a marked answer is a QAPage, its Question's accepted answer the one
/// marked; any other thread a DiscussionForumPosting, its headline, first
/// post, writer, date, how many replied, the replies on this page as
/// comments, and the model it shows. Escaped for a <script> block.
export function threadSchema(page, origin, url) {
  const thread = page.thread || {};
  const posts = page.posts || [];
  const first = page.first || posts.find((one) => one.first) || null;
  const person = (one) => ({ "@type": PERSON, name: one.by || say("A builder"),
    ...(one.handle ? { url: `${origin}/u/${encodeURIComponent(one.handle)}` } : {}) });
  const replies = posts.filter((one) => !one.first);
  const counted = Number(page.total) > 0 ? Number(page.total) - 1 : replies.length;
  if (thread.board === "help" && page.answer?.id && first) {
    const answerOf = (one) => ({ "@type": ANSWER, text: one.body, datePublished: one.at, author: person(one),
      url: `${origin}${postPath(thread, one.id)}`, ...(one.n ? { position: Number(one.n) } : {}) });
    const question = { "@type": QUESTION, name: thread.title, text: first.body, datePublished: thread.at, author: person(first),
      answerCount: counted, acceptedAnswer: answerOf(page.answer),
      suggestedAnswer: replies.filter((one) => Number(one.id) !== Number(page.answer.id)).slice(0, 20).map(answerOf) };
    return JSON.stringify({ "@context": "https://schema.org", "@type": QA_PAGE, "@id": url, url, mainEntity: question })
      .replace(/</g, "\\u003c");
  }
  const data = {
    "@context": "https://schema.org",
    "@type": "DiscussionForumPosting",
    "@id": url,
    url,
    headline: thread.title,
    text: first ? first.body : thread.said || thread.title,
    datePublished: thread.at,
    ...(first?.edited_at ? { dateModified: first.edited_at } : {}),
    author: first ? person(first) : { "@type": PERSON, name: thread.by?.name || say("A builder") },
    isPartOf: { "@type": "CollectionPage", name: boardSaid(thread.board).name, url: `${origin}/talk/b/${thread.board}` },
    interactionStatistic: { "@type": "InteractionCounter", interactionType: "https://schema.org/CommentAction",
      userInteractionCount: counted },
    ...(first?.photo && PHOTO.test(first.photo.id || "") ? { image: `${origin}/talk/p/${first.photo.id}.jpg` } : {}),
    ...(thread.model?.id ? { sharedContent: { "@type": "WebPage", url: `${origin}/m/${thread.model.id}`, headline: thread.model.name } } : {}),
    comment: replies.slice(0, 100).map((one) => ({ "@type": COMMENT, url: `${url}#post-${Number(one.id)}`, text: one.body,
      datePublished: one.at, author: person(one) })),
  };
  return JSON.stringify(data).replace(/</g, "\\u003c");
}

const rssText = (text) => String(text ?? "").replace(/[\u0000-\u0008\u000b\u000c\u000e-\u001f]/g, "")
  .replace(/[&<>]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;" }[c]));

/// RSS 2.0 of [threads] (a board's, or every board's when [board] is
/// null): each thread's title, link, first words, writer, board and day.
export function rssOf(threads, { origin, board = null, lang = "en" }) {
  const said = boardSaid(board);
  const at = lang === "en" ? "" : `/${lang}`;
  const page = `${origin}${at}/talk${board ? `/b/${board}` : ""}`;
  const items = threads.map((one) => {
    const link = `${origin}${at}${threadPath(one)}`;
    return `<item><title>${rssText(one.title)}</title><link>${rssText(link)}</link><guid isPermaLink="true">${rssText(link)}</guid>`
      + `<pubDate>${new Date(Date.parse(one.at) || 0).toUTCString()}</pubDate>`
      + `<dc:creator>${rssText(one.by?.name || say("A builder"))}</dc:creator><category>${rssText(boardSaid(one.board).name)}</category>`
      + `<description>${rssText(summary(one.said || "", 400))}</description></item>`;
  });
  return `${RSS_HEAD}`
    + `<channel><title>${rssText(board ? say("Brickworks Talk: {board}", { board: said.name }) : say("Brickworks Talk"))}</title>`
    + `<link>${rssText(page)}</link><description>${rssText(said.about)}</description><language>${lang}</language>`
    + `<atom:link href="${rssText(`${origin}${at}/talk${board ? `/b/${board}` : ""}.rss`)}" rel="self" type="application/rss+xml"/>`
    + `${items.join("")}</channel></rss>\n`;
}

// ---------------------------------------------------------------------------
// The house's first threads: real ones, by Brickworks' own account, each
// written once (talk_seed), dated the moment Talk is first read with them.
// Never in a test's pool unless a test asks, never by anybody made up.

export const HOUSE_THREADS = [
  { seed: "welcome", board: "news", title: "Welcome to Talk",
    said: "Talk is where builders on Brickworks talk about anything, not only under one model.\n\n"
      + "Show and tell: a model you built, a photo of a real build, something half done.\n"
      + "Help: how to build something, how the studio works, which part does what.\n"
      + "Ideas: for models, and for Brickworks itself.\n"
      + "Challenges: each month's challenge has its own thread.\n"
      + "News: what is new on Brickworks, from us.\n\n"
      + "Paste a link to a model, a step of one, a set or the challenge and it shows as a card. "
      + "Write @ and somebody's handle to tell them. Be kind, keep it about building, and report anything that "
      + "should not be here: https://brickworks.diy/guidelines\n\n"
      + "Say hello below: what do you build, and what are you building now?" },
  { seed: "how-to-ask", board: "help", title: "How to ask for help (and get an answer fast)",
    said: "A few things make a question easy to answer:\n\n"
      + "1. Share the model and paste its link here. A link to the step you are stuck on is even better: open it "
      + "in the viewer at that step and copy the address.\n"
      + "2. Say what you want it to do, and what it does instead.\n"
      + "3. Add a photo if it is a real build.\n"
      + "4. Say whether you are in the app on a computer, a phone or the web.\n\n"
      + "When somebody answers, a reply saying what worked helps the next person with the same question." },
  { seed: "building-now", board: "show", title: "What are you building this week?",
    said: "One thread for whatever is on your table or your screen right now, finished or not. "
      + "Paste a link to the model, add a photo, say what is giving you trouble." },
  { seed: "ideas-for-brickworks", board: "ideas", title: "What should Brickworks do next?",
    said: "Tell us what you would like the studio or the site to do, and what gets in your way. "
      + "We read every post here, and the changelog says what came of them: https://brickworks.diy/changelog" },
  { seed: "news-lists", board: "news", title: "New on the website: Own, Want and your lists",
    said: "Every set in the library, every set's page and every model in the gallery now has one control: Own (a set) "
      + "or Save (a model), with Undo, and a chevron for I want it, how many you own, and lists of your own that hold "
      + "sets and models together. Your lists, in the account menu, orders them, moves things between them and makes "
      + "them public with a page to share. You can bring in sets from Rebrickable, BrickLink or Brickset too.\n\n"
      + "Everything else that changed is in the changelog: https://brickworks.diy/changelog" },
];

const seeded = new Map();

/// The house's threads and each open challenge's, in [tests]'s pool: at
/// most every ten minutes an instance. Production writes the real pool's
/// (a preview never dates them early); a test asks for its own.
async function houseWrites(tests) {
  if (!tests && process.env.VERCEL_ENV !== "production") return;
  const last = seeded.get(tests) || 0;
  if (Date.now() - last < 600000) return;
  seeded.set(tests, Date.now());
  try {
    await call("talk_ensure", { p_tests: tests }, () => 0);
    for (const one of HOUSE_THREADS) {
      await call("talk_seed", { p_seed: one.seed, p_board: one.board, p_title: one.title, p_said: one.said, p_test: tests }, () => null);
    }
  } catch (trouble) {
    seeded.delete(tests);
    console.error(`talk: house: ${String(trouble?.message || trouble).slice(0, 160)}`);
  }
}

// ---------------------------------------------------------------------------
// What the pages need from the database.

/// The models, steps' models and challenges [posts] link, looked up once
/// for the page: {models: Map id -> row, challenges: Map id -> row}.
async function foundFor(posts, hosts, tests) {
  const models = new Set();
  const challenges = new Set();
  for (const post of posts) {
    post.embeds = embedsIn(post.body, hosts);
    for (const one of post.embeds) {
      if (one.model) models.add(one.model);
      if (one.challenge) challenges.add(one.challenge);
    }
  }
  const found = { models: new Map(), challenges: new Map() };
  const ids = [...models].filter((id) => MODEL.test(id)).slice(0, 60);
  if (ids.length) {
    const rows = await db(`shared_models?id=in.(${ids.join(",")})&published=is.true&barred=is.false`
      + "&select=id,name,author,has_image,has_thumb,updated_at").catch(() => []);
    for (const row of rows) found.models.set(row.id, row);
  }
  const numbers = [...challenges].slice(0, 20);
  // Through challenges.sql's own list: its table is no client's to read,
  // the server's key included.
  if (numbers.length) {
    const rows = await call("challenge_list", { tests }, () => []).catch(() => []);
    for (const row of Array.isArray(rows) ? rows : []) {
      if (numbers.map(Number).includes(Number(row.id)) && (tests || !row.test)) found.challenges.set(Number(row.id), row);
    }
  }
  return found;
}

/// Whom each of [posts] named, put on each as [mentions].
async function withMentions(posts) {
  const asked = posts.filter((one) => String(one.body || "").includes("@")).map((one) => Number(one.id));
  if (!asked.length) return posts;
  const rows = await call("talk_mentions_of", { post_ids: asked }, () => []).catch(() => []);
  const named = new Map();
  for (const row of Array.isArray(rows) ? rows : []) {
    named.set(Number(row.post), [...(named.get(Number(row.post)) || []), { handle: row.handle, name: row.name }]);
  }
  for (const post of posts) if (named.has(Number(post.id))) post.mentions = named.get(Number(post.id));
  return posts;
}

/// The hosts whose links are this site's: brickworks.diy, and the address
/// the request came to (a preview, a local relay).
function hostsOf(origin) {
  const hosts = new Set(SITE_HOSTS);
  try {
    hosts.add(new URL(origin).hostname.toLowerCase());
  } catch {
    // brickworks.diy's alone.
  }
  return hosts;
}

/// When a call last found talk2.sql not applied (a 404 from PostgREST is
/// its function not there): asked again five minutes on, so a page turns to
/// it soon after the file goes in. Until then the pages are talk.sql's:
/// one page of threads, a thread whole.
let talk2Missing = 0;

/// A talk2.sql rpc, or null when the file is not applied (or it said null:
/// the pages then ask talk.sql's own, which says the same of a thread that
/// is not there, and is what a world without the file answers).
async function call2(name, body) {
  if (Date.now() - talk2Missing < 300000) return null;
  const said = await call(name, body, () => ({ missing2: true }));
  if (said && said.missing2) {
    talk2Missing = Date.now();
    return null;
  }
  return said;
}

/// The thread page's data for [viewer], page [page] of [per] posts or the
/// page [post] is on: talk2_page's (talk_thread_page's whole thread until
/// talk2.sql is applied, said as one page), its posts' mentions, the faces
/// and what they link; null when it is not there.
async function threadFor(id, tests, viewer, origin, { page: asked = 1, post = null, per = POSTS_PER_PAGE } = {}) {
  let page = await call2("talk2_page", { p_thread: id, p_tests: tests, viewer, p_page: asked, p_per: per, p_post: post });
  if (page === null) {
    page = await call("talk_thread_page", { p_thread: id, p_tests: tests, viewer }, () => ({ missing: true }));
    if (page && !page.missing) {
      const posts = (page.posts || []).map((one, i) => ({ ...one, n: i + 1 }));
      page = { ...page, posts, page: 1, pages: 1, per: Math.max(posts.length, 1), total: posts.length, legacy: true,
        first: posts.find((one) => one.first) || null, last: posts.length ? { ...posts[posts.length - 1], page: 1 } : null };
    }
  }
  if (!page || page.missing) return page;
  // An ask's (talk_asks.sql): the step asked about, and each answer's part.
  await withAsks(page);
  await withMentions(page.posts || []);
  const faced = await withFaces(page);
  const hosts = hostsOf(origin);
  return { page: faced, hosts, found: await foundFor(faced.posts || [], hosts, tests) };
}

/// [threads], each without a picture of its own given the first model its
/// first post links (talk2_item's links) as [linked]: looked up once for
/// the page, only models the gallery shows.
async function linkedModels(threads, hosts) {
  const wanted = new Map();
  // A question asked from the studio or a set's page is about a model
  // (supabase/talk_asks.sql), which its thread draws in 3D: its row and the
  // home's post show that model first (uxaudit7: "How should I build this?"
  // was a board's tile in Talk and a blank card on the home). One read for
  // the list (talk_asks_of, as a thread's page reads its own: withAsks).
  const bare = (threads || []).filter((one) => !(one.model?.id || one.photo?.id || one.challenge?.id))
    .map((one) => Number(one.id)).filter((id) => Number.isSafeInteger(id) && id > 0).slice(0, 60);
  const asked = bare.length && await asksReady().catch(() => false)
    ? await db("rpc/talk_asks_of", { method: "POST", body: { thread_ids: bare } }).catch(() => []) : [];
  for (const row of Array.isArray(asked) ? asked : []) {
    if (MODEL.test(String(row?.ask?.model || ""))) wanted.set(Number(row.thread), String(row.ask.model));
  }
  for (const one of threads || []) {
    if (one.model?.id || one.photo?.id || one.challenge?.id || wanted.has(Number(one.id))) continue;
    for (const url of Array.isArray(one.links) ? one.links : []) {
      const link = linkOf(String(url).replace(/[.,;:!?)\]}]+$/, ""), hosts);
      if (link && (link.kind === "model" || link.kind === "step")) {
        wanted.set(Number(one.id), link.model);
        break;
      }
    }
  }
  const ids = [...new Set(wanted.values())].filter((id) => MODEL.test(id)).slice(0, 40);
  if (!ids.length) return threads;
  const rows = await db(`shared_models?id=in.(${ids.join(",")})&published=is.true&barred=is.false`
    + "&select=id,has_image,has_thumb,updated_at").catch(() => []);
  const found = new Map((Array.isArray(rows) ? rows : []).map((row) => [row.id, row]));
  return threads.map((one) => (found.has(wanted.get(Number(one.id))) ? { ...one, linked: found.get(wanted.get(Number(one.id))) } : one));
}

/// A list's threads as [viewer] sees them, asked as listAsked says:
/// talk2_list's page (signed in, their visit counted first, so "new since
/// you were here" counts from the visit before), else talk.sql's one page
/// ({legacy: true}). Faces, challenges' and linked models' pictures put on.
async function listFor({ board, q, sort, period, page, tests, viewer, before = null, origin = "" }) {
  if (viewer && page === 1) await call2("talk_visit", { account: viewer }).catch(() => null);
  let listed = await call2("talk2_list", { p_board: board, p_tests: tests, viewer, p_sort: sort, p_page: page, p_per: PER_PAGE,
    p_q: q || null, p_in: period });
  let legacy = false;
  if (listed === null) {
    legacy = true;
    listed = await call("talk_threads_of", { p_board: board, p_tests: tests, viewer, p_before: before, p_limit: PER_PAGE, p_q: q || null },
      () => ({ missing: true }));
    if (listed && !listed.missing) listed = { ...listed, before };
  }
  if (!listed || listed.missing) return { missing: true };
  const [faced, cards] = await Promise.all([withFaces({ threads: listed.threads || [] }), challengeCardsIn(listed.threads, tests)]);
  const threads = await linkedModels(withChallengeCards(faced.threads, cards), hostsOf(origin));
  return { listed: { ...listed, threads }, legacy };
}

// ---------------------------------------------------------------------------
// The pages.

function talkCsp() {
  let signIn = "";
  try {
    signIn = new URL(process.env.SUPABASE_URL || "").origin;
  } catch {
    signIn = "";
  }
  // An ask's 3D view (api/_asks.js) reads each part's geometry from the
  // parts store, as a model page's does.
  let store = "";
  try {
    store = new URL(storeRoot()).origin;
  } catch {
    store = "";
  }
  const others = [...new Set([signIn, store].filter(Boolean))].map((one) => ` ${one}`).join("");
  // A search is a form sent here (form-action 'self'); the photo is sent to
  // storage, which the sign-in service's origin is.
  return "default-src 'none'; script-src 'self'; img-src 'self' blob:; style-src 'self' 'unsafe-inline'; "
    + `connect-src 'self'${others}; base-uri 'none'; form-action 'self'; frame-ancestors 'none'`;
}

function sendPage(request, response, status, body, tests) {
  if (response.betaSaid) body = sayBeta(body, response.betaSaid);
  response.setHeader("Content-Type", "text/html; charset=utf-8");
  response.setHeader("Content-Security-Policy", talkCsp());
  response.setHeader("X-Content-Type-Options", "nosniff");
  response.setHeader("Referrer-Policy", "strict-origin-when-cross-origin");
  // Kept minutes when it is there (PAGE_KEPT): a signed-in reader's pages
  // are drawn again as they see them, fresh (web/talk.js load). Never
  // asked with a session (keptFor); filed under "talk", so a post removed,
  // or its account, takes Talk's kept pages with it (forgetPages).
  const long = !tests && status === 200;
  if (long) tagged(response, [PAGE_TAGS.talk]);
  response.setHeader("Cache-Control", tests ? TESTS_CACHE : long ? keptFor(request, PAGE_KEPT) : SHARED_CACHE);
  return response.status(status).end(long ? madeMarked(body) : body);
}

/// A page of Talk in [lang]: the site's header and footer, its head, [main].
function talkShell(origin, { title, about, path, lang, words, robots = "", main, image = "", schema = "", trail = "", rss = "", links = "" }) {
  const { footer, head } = siteChrome(lang);
  // Talk marked in the header's links as the page it is in, as the
  // gallery's page marks Gallery (sitepolish: on Talk none was).
  const header = siteChrome(lang).header.replace(/(<a href="(?:\/(?:de|fr|es))?\/talk")>/g, '$1 aria-current="page">');
  const copy = (code) => `${origin}${["en", "x-default"].includes(code) ? "" : `/${code}`}${path}`;
  const url = copy(lang);
  const alternates = ["en", ...SITE_LANGS, "x-default"].map((code) =>
    `<link rel="alternate" hreflang="${code}" href="${escapeHtml(copy(code))}">`).join("\n");
  const picture = image || `${origin}/share.png`;
  const scriptWords = words ? wordsScript(lang) : "";
  return `<!doctype html>
<html lang="${lang}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>${escapeHtml(title)}</title>
<meta name="description" content="${escapeHtml(about)}">
${robots ? `<meta name="robots" content="${robots}">\n` : ""}<link rel="canonical" href="${escapeHtml(url)}">
${links}
${alternates}
${rss ? `<link rel="alternate" type="application/rss+xml" title="${escapeHtml(rss.title)}" href="${escapeHtml(`${lang === "en" ? "" : `/${lang}`}${rss.href}`)}">\n` : ""}<meta property="og:type" content="website">
<meta property="og:site_name" content="Brickworks">
<meta property="og:title" content="${escapeHtml(title)}">
<meta property="og:description" content="${escapeHtml(about)}">
<meta property="og:url" content="${escapeHtml(url)}">
<meta property="og:image" content="${escapeHtml(picture)}">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="${escapeHtml(title)}">
<meta name="twitter:description" content="${escapeHtml(about)}">
<meta name="twitter:image" content="${escapeHtml(picture)}">
<link rel="icon" href="/icon.svg" type="image/svg+xml">
<link rel="icon" href="/favicon-32.png" sizes="32x32" type="image/png">
${schema ? `<script type="application/ld+json">${schema}</script>\n` : ""}${trail ? `<script type="application/ld+json">${trail}</script>\n` : ""}${scriptWords}${head}
<link rel="stylesheet" href="${STYLES.site}">
<link rel="stylesheet" href="${STYLES.directory}">
<link rel="stylesheet" href="/talk.css">
${main.includes("data-ask") ? '<link rel="stylesheet" href="/view3d.css">\n' : ""}<script src="/talk.js" type="module"></script>
<script src="/follow.js" type="module"></script>
</head>
<body>
<a class="skip" href="#main">${asText(say("Skip to content"))}</a>
${header}
<main id="main">
${main}
</main>
${footer}
</body>
</html>`;
}

/// The threads of a list page, as the server's page and web/talk.js (op=talk
/// &html=1, signed in) draw them alike: for a search how many threads say
/// it and where; the columns' heads; the rows (threadLineHtml); and the
/// site's pager (web/pager.js): which of how many are shown, Show more and
/// a numbered link to every page, so a crawler and a reader with no script
/// get every thread. [listed] talk2_list's; [legacy] talk.sql's alone (one
/// page, then Older threads).
export function threadsHtml({ board = null, q = "", sort = "latest", period = null, page = 1, listed = {}, tests = false,
  signedIn = false, legacy = false, now = Date.now() }) {
  const at = langAt();
  const threads = listed.threads || [];
  const words = searchWords(q);
  const total = Number(listed.total) || 0;
  const per = Number(listed.per) || PER_PAGE;
  const href = (n) => `${at}${listPath({ board, q, sort, period, page: n, tests })}`;
  const quoted = `“${escapeHtml(q)}”`;
  const empty = q ? sayHtml("Nothing in Talk says {words}. Try fewer words, or start a thread about it.", { words: quoted })
    : legacy && listed.before ? asText(say("No older threads."))
    : page > 1 && !legacy ? `${asText(say("There are no threads on this page."))} <a href="${href(1)}">${asText(say("Go to the first page"))}</a>`
    : sort === "unread" ? asText(signedIn ? say("Nothing new since you were last here.") : say("Sign in to see the threads with something new for you."))
    : sort === "unanswered" ? asText(say("Every thread here has a reply."))
    : sort === "top" && period ? asText(say("No thread began in that time."))
    : asText(say("Start a thread here: people who follow this board will see it."));
  const searched = q ? `<p class="talk-searched" role="status">${legacy ? sayHtml("Threads that say {words}", { words: quoted })
    : total === 1 ? sayHtml("1 thread says {words}", { words: quoted }) : sayHtml("{n} threads say {words}", { n: escapeHtml(number(total)), words: quoted })}`
    + `${board ? ` ${sayHtml("in {board}", { board: escapeHtml(boardSaid(board).name) })} · <a href="${at}${escapeHtml(listPath({ q, sort, period, tests }))}">${asText(say("Search every board"))}</a>` : ""}`
    + ` · <a href="${at}${escapeHtml(listPath({ board, sort, period, tests }))}">${asText(say("Clear the search"))}</a></p>` : "";
  // The replies and views columns only once a thread here has a reply (counting).
  const counts = counting(threads);
  const heads = `<div class="talk-heads" aria-hidden="true"><span>${asText(say("Thread"))}</span><span></span>`
    + `${counts ? `<span>${asText(say("Replies"))}</span>${legacy ? "" : `<span>${asText(say("Views"))}</span>`}` : ""}`
    + `<span>${asText(say("Activity"))}</span></div>`;
  const rows = threads.length
    ? `<div class="talk-table${legacy ? " legacy" : ""}${counts ? "" : " quiet"}">${heads}<ol class="list-rows talk-list talk-lines" id="talk-list">`
      + `${rowsHtml(threads, { now, board, words, tests })}</ol></div>`
    : `<p class="state talk-empty">${empty}</p>`;
  if (legacy) {
    const older = listed.more && threads.length
      ? `<p class="pager"><a class="cta ghost pager-more" href="${at}/talk${board ? `/b/${board}` : ""}?before=${encodeURIComponent(threads[threads.length - 1].last_at)}`
        + `${q ? `&q=${encodeURIComponent(q)}` : ""}${tests ? "&tests=1" : ""}">${asText(say("Older threads"))}</a></p>` : "";
    return `${searched}${rows}${older}`;
  }
  const pager = pagerHtml({ id: "talk-list", first: page, last: page, shown: threads.length, pages: Number(listed.pages) || 0,
    total, size: per, noun: ["thread", "threads"], href });
  return `${searched}${pager.earlier}${rows}${pager.after}`;
}

/// /talk and /talk/b/<board>: the boards as tabs, a search seen at once,
/// how the threads are sorted, the threads a page at a time, and beside
/// them the talk on the models and what each board is for.
export function listPageHtml({ board = null, q = "", sort = "latest", period = null, page = 1, listed, counts, talking, models, tests,
  legacy = false, now = Date.now() }) {
  const at = langAt();
  const said = boardSaid(board);
  const start = `${at}/talk/new${board && board !== "news" ? `?board=${board}` : ""}`;
  // The search keeps to the board it is on; its results say so, with a
  // way to search every board.
  const acts = `<form class="talk-search" role="search" action="${at}/talk${board ? `/b/${board}` : ""}" method="get">`
    + `<label class="search">${iconHtml("search")}<span class="visually-hidden">${asText(board ? say("Search {board}", { board: said.name }) : say("Search Talk"))}</span>`
    + `<input id="talk-q" type="search" name="q" maxlength="200" value="${escapeHtml(q || "")}" placeholder="${asText(board ? say("Search {board}", { board: said.name }) : say("Search Talk"))}" enterkeyhint="search"></label>`
    + `${tests ? '<input type="hidden" name="tests" value="1">' : ""}</form>`
    + `<a class="cta" href="${start}" data-start>${asText(say("Start a thread"))}</a>`;
  return `${pageHeadHtml({ title: board ? said.name : say("Talk"), acts, tabs: boardTabsHtml({ board, counts, sort, period, tests }),
    lede: board ? said.about : say("Show what you built, ask for help, share ideas and talk about the month’s challenge with other builders.") })}
<div class="wrap page-body talk-page" data-talk="list"${board ? ` data-board="${board}"` : ""} data-sort="${sort}"${period ? ` data-in="${period}"` : ""} data-page="${page}"${legacy ? " data-legacy" : ""}>
<div class="list-layout">
<section class="list-main talk-threads" aria-labelledby="talk-threads-title">
<h2 class="visually-hidden" id="talk-threads-title">${asText(q ? say("Threads that say it") : say("Threads"))}</h2>
${legacy ? "" : sortsHtml({ board, q, sort, period, tests })}
<div class="talk-found" data-talk-found>${threadsHtml({ board, q, sort, period, page, listed, tests, legacy, now })}</div>
</section>
<aside class="list-aside talk-aside">
<section aria-labelledby="talk-on-models">
<h2 id="talk-on-models">${asText(say("On the models"))}</h2>
${talkingHtml(talking, models, now)}
</section>
${boardsListHtml(board, tests)}
</aside>
</div>
</div>`;
}

/// Talk's boards, each with what it is for, then the guidelines and the
/// feed of [board] (or of all of Talk): beside the threads, and beside a
/// thread's posts, where the column was empty (sitepolish, 2026-11-23).
function boardsListHtml(board, tests = false) {
  const at = langAt();
  return `<section aria-labelledby="talk-boards-title">
<h2 id="talk-boards-title">${asText(say("The boards"))}</h2>
<dl class="talk-board-list">${BOARDS.map((id) => `<dt><a href="${at}/talk/b/${id}${tests ? "?tests=1" : ""}"${id === board ? ' aria-current="page"' : ""}><span class="talk-tile b-${id}">${iconHtml(boardIcon(id))}</span>${asText(boardSaid(id).name)}</a></dt><dd>${asText(boardSaid(id).about)}</dd>`).join("")}</dl>
<p class="note"><a href="${at}/guidelines">${asText(say("Community guidelines"))}</a> · <a href="/talk${board ? `/b/${board}` : ""}.rss">${asText(say("RSS feed"))}</a></p>
</section>`;
}

/// /talk/t/<n>: the thread, its posts, and the box to reply.
/// An ask's thread's answers on parts, numbered in the thread's order, as
/// its 3D view numbers them (web/talk.js): [{id, n, pin, version}].
export function answersOnParts(page) {
  const version = page?.thread?.ask?.version || 1;
  return (page?.posts || []).filter((one) => one.pin).map((one, i) => ({ id: Number(one.id), n: i + 1, pin: one.pin, version,
    said: String(one.body || "").slice(0, 140), by: one.by || "" }));
}

/// What the thread's 3D view starts from, as JSON inside the page: its ask
/// and the answers on parts, "<" written so no word closes the script.
const askData = (page) => JSON.stringify({ ask: page.thread.ask, pins: answersOnParts(page) }).replace(/</g, "\\u003c");

/// /talk/t/<n>: a thread a page of posts at a time (talk2, 2026-11-27).
/// Its head across the page: where it is (Talk › its board), its whole
/// title, its marks (answered, pinned, locked), who started it and when,
/// how many replied, how many looked and when the last post came (a link
/// to it), the people in it, Reply and Follow. Then the posts, each
/// numbered, the answer under the question, the site's pager over and
/// under them (which posts of how many, a numbered link to every page),
/// the box to reply; and beside them where the reader is in the thread
/// (the first post, the answer, the first they have not read, the last),
/// the model it is about and the boards. On a phone the side follows.
export function threadPageHtml({ page, found, hosts, tests, now = Date.now() }) {
  const at = langAt();
  const thread = page.thread;
  const said = boardSaid(thread.board);
  const posts = page.posts || [];
  const total = Number(page.total) || posts.length;
  const replies = Math.max(0, total - 1);
  const shownPage = Number(page.page) || 1;
  const pages = Number(page.pages) || 1;
  const per = Number(page.per) || POSTS_PER_PAGE;
  const href = (n) => `${at}${threadPagePath(thread, n, tests)}`;
  const views = Number(thread.views) || 0;
  const last = page.last && page.last.id ? page.last : null;
  const answer = page.answer && page.answer.id ? page.answer : null;
  const pills = [
    thread.answered ? `<span class="pill answered">${iconHtml("check")}${asText(say("Answered"))}</span>` : "",
    thread.pinned ? `<span class="pill">${asText(say("Pinned"))}</span>` : "",
    thread.locked ? `<span class="pill">${asText(say("Locked"))}</span>` : "",
  ].filter(Boolean).join(" ");
  const facts = [
    `${sayHtml("{who} started it", { who: whoHtml(thread.by) })} ${timeHtml(thread.at, now)}`,
    replies ? `<span class="talk-replies">${escapeHtml(replies === 1 ? say("1 reply") : say("{n} replies", { n: number(replies) }))}</span>` : "",
    thread.views !== undefined ? `<span class="talk-views">${escapeHtml(views === 1 ? say("1 view") : say("{n} views", { n: number(views) }))}</span>` : "",
    last && replies ? `<a href="${at}${escapeHtml(postPath(thread, last.id, tests))}">${sayHtml("last post {when}", { when: timeHtml(last.at, now) })}</a>` : "",
  ].filter(Boolean).join(" · ");
  const people = (page.people || []).filter((one) => one && (one.handle || one.name));
  const peopleN = Number(page.people_n) || people.length;
  const faces = people.length > 1 ? `<p class="talk-people"><span class="talk-faces">${people.slice(0, 8).map((one) => avatarHtml(one, { size: "small" })).join("")}</span>`
    + ` <span>${escapeHtml(peopleN === 1 ? say("1 person") : say("{n} people", { n: number(peopleN) }))}</span></p>` : "";
  const model = thread.model?.id ? `<section class="talk-model-card" aria-label="${asText(say("The model"))}"><a class="talk-model" href="${at}/m/${encodeURIComponent(thread.model.id)}">`
    + `${modelPicture(thread.model) ? `<img src="${escapeHtml(modelPicture(thread.model))}" alt="" width="160" height="120">` : ""}`
    + `<span><small>${asText(say("The model"))}</small><b>${escapeHtml(thread.model.name || "")}</b></span></a></section>` : "";
  const challenge = thread.challenge?.id ? `<span class="talk-challenge"><a class="cta ghost" href="${at}/challenge?id=${Number(thread.challenge.id)}${thread.challenge.test ? "&tests=1" : ""}">`
    + `${asText(say("See the challenge, enter and vote"))}</a></span>` : "";
  const pager = pagerHtml({ id: "talk-posts", first: shownPage, last: shownPage, shown: posts.length, pages, total, size: per,
    noun: ["post", "posts"], href });
  // Where the reader is: the first post, the answer, the first they have
  // not read (web/talk.js, signed in) and the last.
  const first = page.first && page.first.id ? page.first : posts.find((one) => one.first) || null;
  const from = (shownPage - 1) * per + 1;
  const jumps = [
    first ? `<li><a href="${at}${escapeHtml(postPath(thread, first.id, tests))}">${asText(thread.board === "help" ? say("The question") : say("The first post"))}</a></li>` : "",
    answer ? `<li data-jump-answer><a href="${at}${escapeHtml(postPath(thread, answer.id, tests))}">${iconHtml("check")}${asText(say("The answer"))}</a></li>` : "",
    '<li data-first-new hidden><a href="#"></a></li>',
    last && last.n > 1 ? `<li><a href="${at}${escapeHtml(postPath(thread, last.id, tests))}">${sayHtml("The last post, {when}", { when: timeHtml(last.at, now) })}</a></li>` : "",
  ].join("");
  const where = `<section class="talk-where" aria-labelledby="talk-where-title"><h2 id="talk-where-title">${asText(say("In this thread"))}</h2>`
    + `<p class="talk-where-count">${escapeHtml(total > posts.length ? say("Posts {from} to {to} of {n}", { from: number(from), to: number(from + posts.length - 1), n: number(total) })
      : total === 1 ? say("1 post") : say("{n} posts", { n: number(total) }))}</p>`
    + `<ul class="talk-jumps">${jumps}</ul>${pages > 1 ? pagesHtml({ first: shownPage, last: shownPage, pages, href }) : ""}</section>`;
  return `<div class="wrap page-body talk-page talk-thread" data-talk="thread" data-thread="${Number(thread.id)}" data-board="${thread.board}"`
    + ` data-page="${shownPage}" data-pages="${pages}" data-per="${per}"${thread.locked ? " data-locked" : ""}${tests ? " data-tests" : ""}>
<header class="talk-thread-head">
<p class="talk-crumbs"><a href="${at}/talk${tests ? "?tests=1" : ""}">${asText(say("Talk"))}</a> › <a href="${at}/talk/b/${thread.board}${tests ? "?tests=1" : ""}">${asText(said.name)}</a></p>
<h1 class="talk-thread-title">${escapeHtml(thread.title)}</h1>
<p class="talk-thread-meta">${pills ? `${pills} ` : ""}${facts}</p>
<div class="talk-thread-bar">${faces}<div class="actions talk-thread-acts">${thread.locked ? "" : `<a class="cta" href="#reply">${asText(say("Reply"))}</a>`}${challenge}<button class="cta ghost" type="button" data-talk-follow aria-pressed="false" hidden>${asText(say("Follow"))}</button>
<span class="note talk-follow-said" data-talk-follow-said hidden></span></div></div>
<p class="talk-new-since" data-new-since hidden></p>
</header>
<div class="list-layout talk-thread-layout">
<div class="list-main talk-thread-main">
${askHtml(thread.ask)}${thread.ask?.model || thread.ask?.set ? `<script type="application/json" id="talk-ask-data">${askData(page)}</script>` : ""}
${pager.earlier}
<ol class="comment-list talk-posts" id="talk-posts">${postsHtml(page, { found, hosts, now, tests })}</ol>
${pager.after}
<p class="note" data-blocked-some hidden>${asText(say("Some posts here are by people you blocked, so they are not shown."))}</p>
<section class="talk-reply" id="reply" aria-labelledby="talk-reply-title">
<h2 id="talk-reply-title">${asText(say("Reply"))}</h2>
${thread.locked ? `<p class="note">${asText(say("This thread is locked: it takes no new posts."))}</p>` : `<form class="comment-new talk-form" data-reply-form hidden>
<p class="talk-answering" data-answering hidden><span></span> <button type="button" class="cta ghost small" data-act="unanswer">${asText(say("Not an answer to them"))}</button></p>
${thread.ask?.model || thread.ask?.set ? `<p class="talk-answering talk-on-part-chosen" data-on-part hidden><span></span> <button type="button" class="cta ghost small" data-act="off-part">${asText(say("Not on a part"))}</button></p>` : ""}
<label for="talk-reply-words">${asText(say("Your reply"))}</label>
<textarea id="talk-reply-words" name="body" rows="5" required data-most="4000"></textarea>
<p class="note">${asText(say("Plain text. A link to a model, a step, a set or a challenge on Brickworks shows as a card; @handle tells somebody."))}</p>
<p class="talk-photo-chosen" data-photo-chosen hidden></p>
<div class="actions"><button class="cta" type="submit">${asText(say("Post the reply"))}</button>
<label class="cta ghost talk-photo-pick">${asText(say("Add a photo"))}<input type="file" accept="image/jpeg,image/png,image/webp" data-photo hidden></label>
<span class="said" role="status" data-said></span></div>
</form>
<div class="talk-signin" data-signin><p>${asText(say("Sign in to reply: we email you a code, no password. Anyone can read Talk."))}</p>
<button class="cta" type="button" data-act="sign-in" hidden>${asText(say("Sign in to reply"))}</button></div>`}
</section>
</div>
<aside class="list-aside talk-aside talk-thread-side">
${where}
${model}
${boardsListHtml(thread.board, tests)}
</aside>
</div>
</div>`;
}

/// /talk/new: the form to start a thread, [board] chosen and [model] (one
/// of the caller's, checked when it is sent) its Show and tell.
export function newPageHtml({ board, model }) {
  const at = langAt();
  const chosen = BOARDS.includes(board) && board !== "news" ? board : "";
  return `${pageHeadHtml({ title: say("Start a thread"), acts: `<a class="cta ghost" href="${at}/talk">${asText(say("Cancel"))}</a>` })}
<div class="wrap page-body talk-page talk-new" data-talk="new">
<form class="talk-form talk-start" data-start-form hidden>
<fieldset class="talk-board-pick"><legend>${asText(say("Board"))}</legend>
<div class="pills">
${BOARDS.filter((id) => id !== "news").map((id) => `<label class="pill"><input class="visually-hidden" type="radio" name="board" value="${id}" required aria-describedby="talk-board-about-${id}"${(model ? id === "show" : id === chosen) ? " checked" : ""}>${asText(boardSaid(id).name)}</label>`).join("\n")}
</div>
${BOARDS.filter((id) => id !== "news").map((id) => `<p class="note talk-board-about" id="talk-board-about-${id}" data-board="${id}">${asText(boardSaid(id).about)}</p>`).join("\n")}
</fieldset>
${model ? `<p class="talk-about-model" data-model="${escapeHtml(model.id)}">${sayHtml("About your model {name}", { name: `<a href="${at}/m/${encodeURIComponent(model.id)}">${escapeHtml(model.name)}</a>` })}</p>` : ""}
<label for="talk-title">${asText(say("Title"))}</label>
<input id="talk-title" name="title" type="text" required data-most="120" value="${model ? escapeHtml(model.name) : ""}">
<label for="talk-words">${asText(say("What you want to say"))}</label>
<textarea id="talk-words" name="body" rows="8" required data-most="4000"></textarea>
<p class="note">${asText(say("Plain text. A link to a model, a step, a set or a challenge on Brickworks shows as a card; @handle tells somebody."))}</p>
<p class="talk-photo-chosen" data-photo-chosen hidden></p>
<div class="actions"><button class="cta" type="submit">${asText(say("Start the thread"))}</button>
<label class="cta ghost talk-photo-pick">${asText(say("Add a photo"))}<input type="file" accept="image/jpeg,image/png,image/webp" data-photo hidden></label>
<a class="cta ghost" href="${at}/talk">${asText(say("Cancel"))}</a>
<span class="said" role="status" data-said></span></div>
</form>
<div class="talk-signin" data-signin><p>${asText(say("Sign in to start a thread: we email you a code, no password. Anyone can read Talk."))}</p>
<button class="cta" type="button" data-act="sign-in" hidden>${asText(say("Sign in to start a thread"))}</button></div>
<section class="talk-how" aria-labelledby="talk-how-title">
<h2 id="talk-how-title">${asText(say("Before you post"))}</h2>
<ul>
<li>${asText(say("Search first: somebody may have asked it already."))}</li>
<li>${asText(say("Say what you built or what you are stuck on, and paste the model’s link."))}</li>
<li>${asText(say("Be kind and keep it about building. Links to other sites show as words, never as links."))}</li>
<li>${sayHtml("The {guidelines} apply here as everywhere on Brickworks.", { guidelines: `<a href="${at}/guidelines">${asText(say("community guidelines"))}</a>` })}</li>
</ul>
</section>
</div>`;
}

function missingHtml(lang) {
  const at = lang === "en" ? "" : `/${lang}`;
  return `<div class="wrap gone talk-page"><h1>${asText(say("That thread is not here"))}</h1>
<p class="lede">${asText(say("The address may be mistyped, or the thread was removed."))}</p>
<div class="actions"><a class="cta" href="${at}/talk">${asText(say("See what people are talking about"))}</a></div></div>`;
}

/// GET ?op=talk_page: /talk, /talk/b/<board>, /talk/t/<n> and /talk/new,
/// in the language asked (/de/talk ...).
export async function talkPage(request, response, { origin }) {
  return withReads(await talkPageReads(request.query || {}), () => drawnPage(request, response, { origin }));
}

/// What a page of Talk reads, in one round trip (supabase/page_draws.sql,
/// pagedraw): a thread's page, or a list's Latest, as anybody sees them,
/// whose reads went one after another three to five times. null for any
/// other page (a search, another sort, a post's link), read as before.
async function talkPageReads(query) {
  if (query.new !== undefined || query.post !== undefined) return null;
  const tests = testsAsked(query);
  if (query.thread !== undefined) {
    const thread = whole(query.thread);
    return thread ? drawReads("page_talk_thread", { p_thread: thread, p_page: whole(query.page) || 1, p_tests: tests }) : null;
  }
  const { board, q, sort, page } = listAsked(query);
  if (q || sort !== "latest" || query.before !== undefined || (board !== null && !BOARDS.includes(board))) return null;
  return drawReads("page_talk_list", { p_board: board, p_page: page, p_tests: tests });
}

async function drawnPage(request, response, { origin }) {
  const query = request.query || {};
  const tests = testsAsked(query);
  const lang = langOf(query);
  const words = lang === "en" ? null : siteWords(lang);
  const at = lang === "en" ? "" : `/${lang}`;
  const now = Date.now();
  const draw = (fn) => inLanguage(lang, words, fn);
  if (query.new !== undefined) {
    const id = String(query.model || "");
    const model = MODEL.test(id) ? (await db(`shared_models?id=eq.${id}&published=is.true&barred=is.false&select=id,name`).catch(() => []))[0] || null : null;
    const board = String(query.board || "");
    return sendPage(request, response, 200, draw(() => talkShell(origin, { title: say("Start a thread · Brickworks Talk"),
      about: say("Start a thread in Talk, the forum of Brickworks’ builders."), path: "/talk/new", lang, words, robots: "noindex",
      main: newPageHtml({ board, model }) })), tests);
  }
  const thread = whole(query.thread);
  if (query.thread !== undefined) {
    const got = thread ? await threadFor(thread, tests, null, origin, { page: whole(query.page) || 1, post: whole(query.post) }) : null;
    if (got && got.missing) return sendPage(request, response, 503, draw(() => talkShell(origin, { title: say("Talk · Brickworks"), about: NOT_YET,
      path: "/talk", lang, words, robots: "noindex", main: `<div class="wrap gone"><h1>${asText(say(NOT_YET))}</h1></div>` })), tests);
    if (!got) {
      return sendPage(request, response, 404, draw(() => talkShell(origin, { title: say("That thread is not here · Brickworks Talk"),
        about: say("A thread in Talk, the forum of Brickworks’ builders."), path: "/talk", lang, words, robots: "noindex",
        main: missingHtml(lang) })), tests);
    }
    const { page, found, hosts } = got;
    // The page's own address: the thread's, ?page=N past the first (a
    // post's link, ?post=P, is the page it is on).
    const shownPage = Number(page.page) || 1;
    const pages = Number(page.pages) || 1;
    const path = threadPagePath(page.thread, shownPage);
    const first = page.first || (page.posts || []).find((one) => one.first);
    const image = first?.photo && PHOTO.test(first.photo.id || "") ? `${origin}/talk/p/${first.photo.id}.jpg`
      : page.thread.model?.id ? `${origin}${modelPicture(page.thread.model) || "/share.png"}`
      : askPicture(page.thread.ask) ? `${origin}${askPicture(page.thread.ask)}` : "";
    return sendPage(request, response, 200, draw(() => talkShell(origin, {
      title: threadTitle(page.thread.title, shownPage),
      about: threadAbout(page), path, lang, words, image,
      robots: tests || page.thread.hidden ? "noindex" : "",
      links: pagerLinks({ at: shownPage, more: shownPage < pages, href: (n) => `${at}${threadPagePath(page.thread, n, tests)}` }),
      schema: threadSchema(page, origin, `${origin}${at}${path}`), trail: threadTrail(page.thread, origin, at, `${origin}${at}${path}`),
      rss: { title: say("Brickworks Talk: {board}", { board: boardSaid(page.thread.board).name }), href: `/talk/b/${page.thread.board}.rss` },
      main: threadPageHtml({ page, found, hosts, tests, now }) })), tests);
  }
  const asked = listAsked(query);
  const { board, q, sort, period, page } = asked;
  if (board !== null && !BOARDS.includes(board)) {
    return sendPage(request, response, 404, draw(() => talkShell(origin, { title: say("Talk · Brickworks"), about: say("Talk, the forum of Brickworks’ builders."),
      path: "/talk", lang, words, robots: "noindex", main: missingHtml(lang) })), tests);
  }
  const before = Date.parse(String(query.before || "")) ? new Date(Date.parse(String(query.before))).toISOString() : null;
  await houseWrites(tests);
  const [got, counts, talking, models] = await Promise.all([
    listFor({ ...asked, tests, viewer: null, before, origin }),
    call("talk_board_counts", { p_tests: tests }, () => ({})).catch(() => ({})),
    call("talk_talking", { p_tests: tests, viewer: null, p_limit: 8 }, () => []).catch(() => []),
    db(`shared_models?listed=is.true&published=is.true&barred=is.false&test=is.${tests}&order=listed_at.desc&limit=4`
      + "&select=id,name,author,modelled_by,has_image,has_thumb,updated_at").catch(() => []),
  ]);
  if (got.missing) {
    return sendPage(request, response, 503, draw(() => talkShell(origin, { title: say("Talk · Brickworks"), about: NOT_YET, path: "/talk", lang, words,
      robots: "noindex", main: `<div class="wrap gone"><h1>${asText(say(NOT_YET))}</h1></div>` })), tests);
  }
  const facedTalking = await withFaces({ talking: Array.isArray(talking) ? talking : [] });
  const said = boardSaid(board);
  const pages = Number(got.listed.pages) || 1;
  // Each page of a board is its own address and indexed (Latest's alone):
  // a sort, a period or a search is a view of them, never indexed.
  const path = listPath({ board, q, sort, period, page });
  const plain = sort === "latest" && !q && !period && !before;
  return sendPage(request, response, 200, draw(() => talkShell(origin, {
    title: `${board ? say("{board} · Brickworks Talk", { board: said.name }) : say("Talk · the Brickworks builders’ forum")}${page > 1 ? ` · ${say("page {n}", { n: number(page) })}` : ""}`,
    about: boardAbout(board ? said : { about: say("Show what you built, ask for help, share ideas and talk about the month’s challenge with other builders.") },
      got.listed),
    path, lang, words, robots: tests || !plain || page > pages ? "noindex" : "",
    links: got.legacy ? "" : pagerLinks({ at: page, more: page < pages, href: (n) => `${at}${listPath({ board, q, sort, period, page: n, tests })}` }),
    rss: { title: board ? say("Brickworks Talk: {board}", { board: said.name }) : say("Brickworks Talk"), href: `${board ? `/talk/b/${board}` : "/talk"}.rss` },
    main: listPageHtml({ board, q, sort, period, page, listed: got.listed, counts, talking: facedTalking.talking,
      models: Array.isArray(models) ? models : [], tests, legacy: got.legacy, now }) })), tests);
}

// ---------------------------------------------------------------------------
// The answers in JSON.

/// GET ?op=talk: the threads as JSON, as the caller sees them (listAsked's
/// board, q, sort, in and page). Signed in, their visit is counted first
/// and each thread says what is new for them; with html=1 the threads are
/// drawn as the page draws them (threadsHtml), with how many are unread
/// for the Unread tab, for web/talk.js.
export async function talkList(request, response) {
  const query = request.query || {};
  const tests = testsAsked(query);
  const viewer = await reader(request);
  response.setHeader("Cache-Control", viewer || tests ? "private, no-store" : SHARED_CACHE);
  const asked = listAsked(query);
  if (asked.board !== null && !BOARDS.includes(asked.board)) throw new Unacceptable(`board is one of ${BOARDS.join(", ")}`);
  const before = Date.parse(String(query.before || "")) ? new Date(Date.parse(String(query.before))).toISOString() : null;
  await houseWrites(tests);
  const got = await listFor({ ...asked, tests, viewer, before, origin: originOf(request) });
  if (got.missing) notYet();
  const { listed, legacy } = got;
  const unread = viewer && !legacy
    ? Number((await call2("talk2_list", { p_board: asked.board, p_tests: tests, viewer, p_sort: "unread", p_page: 1, p_per: 1 })
      .catch(() => null))?.total) || 0 : 0;
  const answer = { ...asked, threads: listed.threads || [], total: Number(listed.total) || 0, pages: Number(listed.pages) || 0,
    per: Number(listed.per) || PER_PAGE, more: legacy ? listed.more === true : Number(listed.page) < Number(listed.pages),
    legacy, unread, signed_in: Boolean(viewer) };
  if (String(query.html || "") === "1") {
    const lang = langOf(query);
    answer.html = inLanguage(lang, lang === "en" ? null : siteWords(lang), () => threadsHtml({ ...asked, listed, tests,
      signedIn: Boolean(viewer), legacy }));
    answer.rows = inLanguage(lang, lang === "en" ? null : siteWords(lang), () => rowsHtml(listed.threads || [],
      { board: asked.board, words: searchWords(asked.q), tests }));
  }
  return response.status(200).json(answer);
}

/// GET ?op=talk_thread&id=N: the thread as the caller sees it, page
/// &page=N (or the one post &post=P is on) of its posts; with html=1 its
/// posts drawn in the language asked, with where the page is in the
/// thread, the reader's first unread post and the answer, for web/talk.js.
export async function talkThread(request, response, { origin }) {
  const query = request.query || {};
  const tests = testsAsked(query);
  const viewer = await reader(request);
  response.setHeader("Cache-Control", "private, no-store");
  const id = whole(query.id);
  if (!id) throw new Unacceptable("name a thread: ?id=<number>");
  const got = await threadFor(id, tests, viewer, origin, { page: whole(query.page) || 1, post: whole(query.post) });
  if (got && got.missing) notYet();
  if (!got) throw refused("no_thread");
  const { page, found, hosts } = got;
  const you = { signed_in: Boolean(viewer), ...(page.you || {}) };
  const trouble = you.trouble && you.trouble !== "sign_in" ? WORDS[you.trouble]?.[1] || "" : "";
  const standing = you.standing ? WORDS[you.standing]?.[1] || "" : "";
  you.may_write = Boolean(viewer) && !you.trouble && !you.standing && you.pool !== false && !page.thread.locked;
  you.why_not = trouble || standing || (you.pool === false ? WORDS.no_thread[1] : "");
  you.may_answer = you.may_answer === true && Boolean(viewer);
  const where = { page: Number(page.page) || 1, pages: Number(page.pages) || 1, per: Number(page.per) || POSTS_PER_PAGE,
    total: Number(page.total) || (page.posts || []).length, first_new: page.first_new || null, read_at: page.read_at || null,
    answer: page.answer?.id ? { id: page.answer.id, n: page.answer.n, page: page.answer.page } : null,
    last: page.last?.id ? { id: page.last.id, n: page.last.n, page: page.last.page } : null, legacy: page.legacy === true };
  if (String(query.html || "") === "1") {
    const lang = langOf(query);
    const html = inLanguage(lang, lang === "en" ? null : siteWords(lang), () => postsHtml(page, { found, hosts, signedIn: Boolean(viewer),
      mayAnswer: you.may_answer, tests }));
    // The words of the caller's own posts as they typed them, for Edit.
    const mine = (page.posts || []).filter((one) => one.mine).map((one) => ({ id: one.id, body: one.body }));
    return response.status(200).json({ thread: page.thread, html, count: (page.posts || []).length, blocked_some: page.blocked_some === true,
      you, mine, pins: answersOnParts(page), ...where, posts_on_page: (page.posts || []).map((one) => Number(one.id)) });
  }
  return response.status(200).json({ thread: page.thread, posts: page.posts || [], blocked_some: page.blocked_some === true, you, ...where });
}

/// The newest post of [thread] that is not its first, as the home's feed
/// shows a thread's latest reply (homefeed, 2026-11-23): {by, said, at},
/// its words cut to 200 characters; null for none, or when it cannot be
/// read. As the thread's page shows it to somebody signed out.
async function lastReply(thread, tests) {
  if (!(Number(thread.replies) > 0)) return null;
  const page = await call("talk_thread_page", { p_thread: Number(thread.id), p_tests: tests, viewer: null }, () => null)
    .catch(() => null);
  const posts = Array.isArray(page?.posts) ? page.posts.filter((one) => one && !one.first && !one.hidden && one.body) : [];
  const last = posts[posts.length - 1];
  if (!last) return null;
  return { by: last.handle ? { handle: String(last.handle), name: String(last.by || last.handle) } : null,
    said: summary(String(last.body), 200), at: last.at };
}

/// GET ?op=talk_latest&n=4: the newest threads of every board; &html=1
/// drawn in the language asked. With &reply=1 (the home's feed, homefeed,
/// 2026-11-23) each thread also carries its address (path) and its latest
/// reply (reply, feedExtras') and its picture (picture: rowPicture's, else
/// the model a question asks about); with &talking=N as well the newest N comments
/// on the gallery's models (talking, talk_talking's), which the feed's cards
/// show under their models. Signed out, kept by the CDN. The other months'
/// challenges nobody has talked in are left out (folds: Talk's list makes
/// them one row; the home's feed had three of them for posts, sitewalk4).
export async function talkLatest(request, response) {
  const query = request.query || {};
  const tests = testsAsked(query);
  response.setHeader("Cache-Control", tests ? TESTS_CACHE : SHARED_CACHE);
  const n = Math.min(8, Math.max(1, whole(query.n) || 4));
  await houseWrites(tests);
  const now = Date.now();
  // As many as talk_threads_of gives (50): the months folded out grow by one
  // a month as challenges run, and n + 16 would one day leave the home none.
  const read = await call("talk_threads_of", { p_board: null, p_tests: tests, viewer: null, p_before: null, p_limit: 50, p_q: null },
    () => ({ threads: [], missing: true }));
  const listed = { ...read, threads: (read.threads || []).filter((one) => !folds(one, now)).slice(0, n) };
  if (String(query.reply || "") === "1" && String(query.html || "") !== "1") {
    const asked = Math.min(24, whole(query.talking) || 0);
    const [replies, talking, pictured] = await Promise.all([
      Promise.all((listed.threads || []).map((one) => lastReply(one, tests))),
      asked ? call("talk_talking", { p_tests: tests, viewer: null, p_limit: asked }, () => []).catch(() => []) : [],
      linkedModels(listed.threads || [], hostsOf(originOf(request))).catch(() => listed.threads || [])]);
    // Each with its picture as its row in Talk has it (rowPicture: the model
    // it is about or asks about, its challenge's, its photo), for the home's
    // post of it (web/home-feed.js talkPostHtml): "" for none.
    const faced = await withFaces({ threads: pictured.map((one, i) => ({ ...one, path: threadPath(one), reply: replies[i],
      picture: rowPicture(one) })), talking: Array.isArray(talking) ? talking : [] });
    return response.status(200).json({ ready: !listed.missing, threads: faced.threads, talking: faced.talking });
  }
  const threads = (await withFaces({ threads: listed.threads || [] })).threads;
  if (String(query.html || "") === "1") {
    const pictured = withChallengeCards(threads, await challengeCardsIn(threads, tests));
    const lang = langOf(query);
    const html = inLanguage(lang, lang === "en" ? null : siteWords(lang), () => (threads.length
      ? `<ol class="list-rows talk-list talk-strip-list">${pictured.map((one) => threadRowHtml(one, { now })).join("")}</ol>` : ""));
    return response.status(200).json({ ready: !listed.missing, count: threads.length, html });
  }
  return response.status(200).json({ ready: !listed.missing, threads });
}

/// GET ?op=talk_rss[&board=B]: RSS 2.0 of the newest threads.
export async function talkRss(request, response, { origin }) {
  const query = request.query || {};
  const tests = testsAsked(query);
  const board = query.board === undefined || query.board === "" ? null : String(query.board);
  if (board !== null && !BOARDS.includes(board)) throw new Unacceptable(`board is one of ${BOARDS.join(", ")}`);
  const lang = langOf(query);
  await houseWrites(tests);
  const listed = await call("talk_threads_of", { p_board: board, p_tests: tests, viewer: null, p_before: null, p_limit: 30, p_q: null }, notYet);
  // Newest first by when each began: a feed's item is its thread.
  const threads = [...(listed.threads || [])].sort((a, b) => Date.parse(b.at) - Date.parse(a.at));
  response.setHeader("Content-Type", "application/rss+xml; charset=utf-8");
  response.setHeader("X-Content-Type-Options", "nosniff");
  response.setHeader("Cache-Control", tests ? TESTS_CACHE : "public, max-age=0, s-maxage=300, stale-while-revalidate=300");
  return response.status(200).end(inLanguage(lang, lang === "en" ? null : siteWords(lang), () => rssOf(threads, { origin, board, lang })));
}

/// /sitemaps/talk.xml (GET ?op=talk_sitemap): Talk, its boards and every
/// thread a visitor may see (talk_threads_of with nobody signed in, so a
/// hidden thread or a test one is never named), in English and in each
/// language's copy, each with when it last changed. Read a page of 50 at a
/// time by last activity, at most 40 pages. None of Talk was in any sitemap
/// (seoaudit), so a thread was found only through the lists' links. Kept
/// by the CDN an hour, as /sitemap.xml is.
export async function talkSitemap(response, origin) {
  const rows = await talkPages(origin);
  response.setHeader("Content-Type", "application/xml; charset=utf-8");
  response.setHeader("Cache-Control", "public, max-age=0, s-maxage=3600, stale-while-revalidate=600");
  return response.status(200).end(`<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${rows.map((one) => one.xml).join("\n")}
</urlset>
`);
}

/// What /sitemaps/talk.xml lists, each page {loc, when, xml}: one list for
/// the sitemap and IndexNow's daily look (api/_indexnow.js), so search is
/// never told of a thread the sitemap leaves out. With [since] (a time, in
/// ms) the look stops reading once a page's threads all went quiet before
/// it: a day's changes are the newest few.
export async function talkPages(origin, { since = null } = {}) {
  const threads = [];
  let before = null;
  for (let page = 0; page < 40; page++) {
    const listed = await call("talk_threads_of", { p_board: null, p_tests: false, viewer: null, p_before: before, p_limit: 50, p_q: null },
      () => ({ threads: [] }));
    const all = (listed.threads || []).filter((one) => one && one.id);
    threads.push(...all.filter((one) => !one.hidden && !threads.some((kept) => kept.id === one.id)));
    // The next page is everything active before the oldest of this one
    // (the pinned thread leads only the first page, whatever its age).
    const oldest = all.filter((one) => !one.pinned).map((one) => one.last_at).filter(Boolean)
      .reduce((least, one) => (!least || compareTimes(one, least) < 0 ? one : least), "");
    if (!listed.more || !oldest || (since !== null && Date.parse(oldest) < since)) break;
    before = oldest;
  }
  const row = (path, when, often, rank) => ["", ...SITE_LANGS.map((code) => `/${code}`)].map((at) => ({ loc: `${origin}${at}${path}`,
    when: when || "", xml: `  <url><loc>${escapeHtml(`${origin}${at}${path}`)}</loc>`
    + `${when ? `<lastmod>${String(when).slice(0, 10)}</lastmod>` : ""}<changefreq>${often}</changefreq><priority>${at ? "0.3" : rank}</priority></url>` }));
  const newestOf = (list) => list.map((one) => one.last_at || one.at).filter(Boolean)
    .reduce((most, one) => (!most || compareTimes(one, most) > 0 ? one : most), "");
  const newest = newestOf(threads);
  // A board's day is its newest thread's (seoperfect: boards had none).
  return [...row("/talk", newest, "hourly", "0.7"),
    ...BOARDS.flatMap((board) => row(`/talk/b/${board}`, newestOf(threads.filter((one) => one.board === board)), "daily", "0.5")),
    ...threads.flatMap((one) => row(threadPath(one), one.last_at || one.at, "weekly", "0.5"))];
}

/// GET ?op=talk_model&id=X: model X's Show and tell thread, or null.
export async function talkModel(request, response) {
  const query = request.query || {};
  const tests = testsAsked(query);
  response.setHeader("Cache-Control", tests ? TESTS_CACHE : SHARED_CACHE);
  const id = String(query.id || "");
  if (!MODEL.test(id)) throw new Unacceptable("name a model: ?id=<ten characters>");
  const thread = await call("talk_model_thread", { p_model: id, p_tests: tests }, () => null);
  return response.status(200).json({ model: id, thread: thread && thread.id ? { ...thread, path: threadPath(thread) } : null });
}

// ---------------------------------------------------------------------------
// Writing.

/// Whom [text] (post [id] by [who]) names, told: [{handle, name}].
async function mention(who, id, text) {
  const named = mentionsIn(text).slice(0, 12);
  const barred = named.length ? await unnameable(who, named) : new Set();
  const handles = named.filter((handle) => !barred.has(handle));
  if (!handles.length) return [];
  try {
    const said = await call("talk_mention", { account: who, p_post: id, handles }, () => null);
    return Array.isArray(said?.mentioned) ? said.mentioned.map((one) => ({ handle: String(one.handle), name: String(one.name) })) : [];
  } catch (problem) {
    console.error(`talk: mentions: ${String(problem?.message || problem).slice(0, 160)}`);
    return [];
  }
}

const photoName = (id) => `talk-${id}.jpg`;
const photoCard = (id) => `talk-${id}.card.jpg`;

function newPhotoId() {
  const bytes = new Uint8Array(12);
  globalThis.crypto.getRandomValues(bytes);
  return [...bytes].map((byte) => ALPHABET[byte % ALPHABET.length]).join("");
}

/// The photo [ticket] [who] sent (talk_photo_start), made safe and kept
/// beside the build photos as talk-<id>.jpg and its card's copy: {id,
/// width, height}. The original is deleted however it goes.
async function keepPhoto(who, ticket) {
  if (!TICKET.test(String(ticket || ""))) throw new Unacceptable("That is not a photo this server asked for.");
  const original = `${who}/${ticket}`;
  try {
    const sent = await getFile(UPLOADS, original);
    if (!sent) throw new Unacceptable("The photo did not arrive: send it again.", 404);
    const declared = { jpg: "image/jpeg", png: "image/png", webp: "image/webp" }[ticket.split(".").pop()];
    let made;
    try {
      made = await cleanPhoto(sent, declared);
    } catch (trouble) {
      if (trouble instanceof PhotoTrouble) throw new Unacceptable(trouble.message, trouble.status);
      throw trouble;
    }
    const id = newPhotoId();
    await putFile(PHOTOS, photoName(id), made.bytes, "image/jpeg");
    await putFile(PHOTOS, photoCard(id), made.card.bytes, "image/jpeg").catch((trouble) =>
      console.error(`talk: the card copy of ${id} was not kept: ${String(trouble?.message || trouble).slice(0, 120)}`));
    return { id, width: made.width, height: made.height };
  } finally {
    await deleteFiles(UPLOADS, [original]).catch((trouble) =>
      console.error(`talk: the original was not deleted: ${String(trouble?.message || trouble).slice(0, 120)}`));
  }
}

/// The files of [ids], Talk's photos: deleted, as a post that goes takes
/// its photo with it. Never fails what called it.
export async function dropPhotos(ids) {
  const names = (ids || []).filter((id) => PHOTO.test(String(id || ""))).flatMap((id) => [photoName(id), photoCard(id)]);
  if (!names.length) return;
  await deleteFiles(PHOTOS, names).catch((trouble) =>
    console.error(`talk: photos not deleted: ${String(trouble?.message || trouble).slice(0, 120)}`));
}

/// Why [who] may not write now, refused in words, or nothing.
async function mayWrite(who) {
  const trouble = await call("talk_trouble", { account: who }, notYet);
  if (trouble) throw refused(trouble);
}

/// POST ?op=talk_photo_start: where the phone sends a photo, at most 8 MB.
export async function talkPhotoStart(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const who = await account(request);
  const body = bodyOf(request);
  const type = String(body.type || "");
  const size = Number(body.size);
  if (!TYPES[type]) throw new Unacceptable("A photo is a JPEG, a PNG or a WebP.", 415);
  if (!Number.isInteger(size) || size < 1) throw new Unacceptable("say how big the photo is, in bytes");
  if (size > MAX_PHOTO_BYTES) throw new Unacceptable("That photo is too big: at most 8 MB, please.", 413);
  await mayWrite(who);
  const allowed = await db("rpc/may_act", { method: "POST", body: { actor: who, act: "talk_photo", per_hour: 12, per_day: 40 } });
  if (allowed !== true) throw refused("limit");
  const ticket = `${[...globalThis.crypto.getRandomValues(new Uint8Array(16))].map((b) => b.toString(16).padStart(2, "0")).join("")}`
    + `.${{ "image/jpeg": "jpg", "image/png": "png", "image/webp": "webp" }[type]}`;
  const upload = await signUpload(`${who}/${ticket}`);
  return response.status(200).json({ upload, ticket, type, most: MAX_PHOTO_BYTES, key: process.env.SUPABASE_PUBLISHABLE_KEY || "" });
}

/// What a write answers with: the post drawn, in the language asked.
function drawn(request, post, thread, found, hosts) {
  const lang = langOf(request.query);
  return inLanguage(lang, lang === "en" ? null : siteWords(lang),
    () => postHtml(post, { found, hosts, signedIn: true, locked: thread?.locked === true }));
}

/// POST ?op=talk_start: a thread and its first post.
export async function talkStart(request, response, { origin }) {
  response.setHeader("Cache-Control", "no-store");
  const who = await account(request);
  const body = bodyOf(request);
  const board = String(body.board || "");
  if (!BOARDS.includes(board)) throw refused("board");
  const title = cleanTitle(body.title);
  if (title.trouble) throw new Unacceptable(title.trouble);
  const words = cleanPost(body.body);
  if (words.trouble) throw new Unacceptable(words.trouble);
  const model = body.model === undefined || body.model === null || body.model === "" ? null : String(body.model);
  if (model !== null && !MODEL.test(model)) throw new Unacceptable("model is a shared model's ten characters");
  await mayWrite(who);
  const photo = body.photo ? await keepPhoto(who, String(body.photo)) : null;
  const made = await call("talk_start", { account: who, p_board: board, p_title: title.text, p_said: words.text, p_model: model,
    p_photo: photo }, notYet).catch(async (trouble) => {
    if (photo) await dropPhotos([photo.id]);
    throw trouble;
  });
  if (made?.refused) {
    if (photo) await dropPhotos([photo.id]);
    if (made.refused === "model_has" && made.thread) {
      return response.status(409).json({ error: WORDS.model_has[1], thread: made.thread, path: `/talk/t/${Number(made.thread)}` });
    }
    throw refused(made.refused);
  }
  const post = made.post;
  const mentions = await mention(who, post.id, words.text);
  if (mentions.length) post.mentions = mentions;
  const hosts = hostsOf(origin);
  const found = await foundFor([post], hosts, made.thread?.test === true);
  // A post in Talk is a public act: a founding builder's number while one
  // of the first 100 is left (api/_village.js).
  await claimFounder(who, "talk", made.thread?.test === true);
  return response.status(201).json({ thread: made.thread, post, path: threadPath(made.thread),
    html: drawn(request, await withFaces(post), made.thread, found, hosts) });
}

/// POST ?op=talk_reply: a post in a thread, answering one of its posts or not.
export async function talkReply(request, response, { origin }) {
  response.setHeader("Cache-Control", "no-store");
  const who = await account(request);
  const body = bodyOf(request);
  const thread = whole(body.thread);
  if (!thread) throw new Unacceptable("name the thread: thread, a number");
  const answers = body.answers === undefined || body.answers === null || body.answers === "" ? null : whole(body.answers);
  if (body.answers && !answers) throw new Unacceptable("answers is a post's number");
  const words = cleanPost(body.body);
  if (words.trouble) throw new Unacceptable(words.trouble);
  await mayWrite(who);
  // On a part of an ask's model (talk_asks.sql): found in the asked
  // version's file, as a pin's part is, before anything is kept.
  let pin = null;
  if (body.part !== undefined && body.part !== null) {
    if (!(await asksReady())) throw new Unacceptable(ASKS_NOT_YET, 503);
    const ask = await askOf(thread);
    if (!ask?.model && !ask?.set) throw askRefused("not_ask");
    [pin] = await placesOnAsk(ask, [body.part]);
  }
  const photo = body.photo ? await keepPhoto(who, String(body.photo)) : null;
  const made = await call(pin ? "talk_pin_reply" : "talk_reply", { account: who, p_thread: thread, p_said: words.text,
    p_answers: answers, p_photo: photo, ...(pin ? { p_pin: pin } : {}) },
    notYet).catch(async (trouble) => {
    if (photo) await dropPhotos([photo.id]);
    throw trouble;
  });
  if (made?.refused) {
    if (photo) await dropPhotos([photo.id]);
    throw made.refused in WORDS ? refused(made.refused) : askRefused(made.refused);
  }
  const post = made.post;
  const mentions = await mention(who, post.id, words.text);
  if (mentions.length) post.mentions = mentions;
  const hosts = hostsOf(origin);
  const found = await foundFor([post], hosts, true);
  await claimFounder(who, "talk", isTestAccount(await verify(bearer(request), request)));
  return response.status(201).json({ post, mentions, html: drawn(request, await withFaces(post), null, found, hosts) });
}

/// POST ?op=talk_ask: a Help thread about the step open in the studio, of
/// one of the caller's shared models (api/_asks.js).
export async function talkAsk(request, response, { origin }) {
  response.setHeader("Cache-Control", "no-store");
  const who = await account(request);
  const body = bodyOf(request);
  const model = String(body.model || "");
  if (!MODEL.test(model)) throw new Unacceptable("name the model: model, its link's ten characters");
  const step = body.step === undefined || body.step === null || body.step === "" ? null : Number(body.step);
  if (step !== null && (!Number.isInteger(step) || step < 1 || step > 200000)) throw askRefused("step");
  const title = cleanTitle(body.title);
  if (title.trouble) throw new Unacceptable(title.trouble);
  const words = cleanPost(body.body);
  if (words.trouble) throw new Unacceptable(words.trouble);
  if (!(await asksReady())) throw new Unacceptable(ASKS_NOT_YET, 503);
  await mayWrite(who);
  const [own] = await db(`shared_models?id=eq.${model}&select=id,owner,published,barred`);
  if (!own || own.owner !== who || own.published === false || own.barred === true) throw askRefused("model");
  const versions = await db(`share_versions?model=eq.${model}&select=n&order=n.desc&limit=1`);
  const newest = Number(versions?.[0]?.n) || 1;
  const version = body.version === undefined || body.version === null ? newest : Number(body.version);
  if (!Number.isInteger(version) || version < 1 || version > newest) throw askRefused("no_version");
  const parts = await placesAsked(model, version, body.parts);
  const photo = body.photo ? await keepPhoto(who, String(body.photo)) : null;
  const made = await call("talk_ask", { account: who, p_model: model, p_version: version, p_step: step,
    p_parts: parts.length ? parts : null, p_title: title.text, p_said: words.text, p_photo: photo }, notYet)
    .catch(async (trouble) => {
      if (photo) await dropPhotos([photo.id]);
      throw trouble;
    });
  if (made?.refused) {
    if (photo) await dropPhotos([photo.id]);
    throw made.refused in WORDS ? refused(made.refused) : askRefused(made.refused);
  }
  const post = made.post;
  const mentions = await mention(who, post.id, words.text);
  if (mentions.length) post.mentions = mentions;
  const path = threadPath(made.thread);
  return response.status(201).json({ thread: made.thread, post, ask: made.ask, path, url: `${origin}${path}`, every: ASK_EVERY_S });
}

/// GET ?op=talk_asks&model=X: the caller's model's asks and their answers
/// on parts, for the studio (api/_asks.js asksOn), asked every ASK_EVERY_S.
export async function talkAsks(request, response) {
  response.setHeader("Cache-Control", "private, no-store");
  const who = await account(request);
  const model = String(request.query?.model || "");
  if (!MODEL.test(model)) throw new Unacceptable("name the model: ?model=<its link's ten characters>");
  if (!(await asksReady())) return response.status(200).json({ asks: [], open: false, every: ASK_EVERY_S });
  const asks = await asksOn(model, who);
  if (asks === null) throw askRefused("model");
  return response.status(200).json({ asks, open: true, every: ASK_EVERY_S });
}

/// GET ?op=talk_set_asks&set=N: set N's asks (supabase/set_asks.sql), the
/// newest first, as the reader may see them, each saying whether a builder
/// other than its asker answered it; and what its page's step picker offers,
/// the version a step is drawn from ({drawn: {model, version, steps}}, or
/// null for LDraw's file, any step). {open: false} until the file is applied.
export async function talkSetAsks(request, response) {
  const query = request.query || {};
  const set = String(query.set || "").trim().toLowerCase();
  if (!SET.test(set)) throw new Unacceptable("name the set: ?set=<its number>");
  const tests = testsAsked(query);
  const viewer = await reader(request).catch(() => null);
  // Signed out, the same for everybody: kept 20 s, as the set's versions are.
  response.setHeader("Cache-Control", viewer ? "private, no-store" : "public, max-age=0, s-maxage=20, stale-while-revalidate=60");
  if (!(await asksReady()) || !(await setAsksReady())) return response.status(200).json({ asks: [], open: false, drawn: null });
  const [rows, drawn] = await Promise.all([call("talk_set_asks", { p_set: set, p_tests: tests, viewer }, () => []),
    setDrawing(set, tests)]);
  const asks = (Array.isArray(rows) ? rows : []).filter((one) => Number(one?.id) > 0).map((one) => ({
    thread: Number(one.id), title: String(one.title || ""), at: one.at, last_at: one.last_at, by: one.by || null,
    replies: Number(one.replies) || 0, step: Number.isInteger(one.step) && one.step > 0 ? one.step : null,
    answered: one.answered === true, locked: one.locked === true, mine: one.mine === true, path: `/talk/t/${Number(one.id)}` }));
  return response.status(200).json({ asks, open: true, drawn });
}

/// POST ?op=talk_set_ask: a Help thread about a step of a set, asked on its
/// page, every builder of a version of it told (api/_asks.js,
/// supabase/set_asks.sql): {set, library (LDraw's model of it, as its page
/// has it), step?, title, body}.
export async function talkSetAsk(request, response, { origin }) {
  response.setHeader("Cache-Control", "no-store");
  const claims = await verify(bearer(request), request);
  const who = claims.sub;
  const body = bodyOf(request);
  const set = String(body.set || "").trim().toLowerCase();
  const library = String(body.library || "");
  if (!SET.test(set) || !LIBRARY.test(library)) throw askRefused("set");
  const step = body.step === undefined || body.step === null || body.step === "" ? null : Number(body.step);
  if (step !== null && (!Number.isInteger(step) || step < 1 || step > 200000)) throw askRefused("step");
  const title = cleanTitle(body.title);
  if (title.trouble) throw new Unacceptable(title.trouble);
  const words = cleanPost(body.body);
  if (words.trouble) throw new Unacceptable(words.trouble);
  if (!(await asksReady()) || !(await setAsksReady())) throw new Unacceptable(SET_NOT_YET, 503);
  await mayWrite(who);
  // LDraw's model of this very set, as its page opens it.
  const { librarySet } = await import("./_library.js");
  const entry = await librarySet(library);
  if (!entry || String(entry.set || "").toLowerCase() !== set || entry.alternate_of) throw askRefused("set");
  // The step drawn as the set's page offered it: from a version of it, or
  // LDraw's file. A step past a drawn version's last is no step of it.
  const drawn = await setDrawing(set, isTestAccount(claims));
  if (drawn && step !== null && step > drawn.steps) throw askRefused("step");
  const made = await call("talk_set_ask", { account: who, p_set: set, p_library: library, p_drawn: drawn ? drawn.model : null,
    p_version: drawn ? drawn.version : 1, p_step: step, p_title: title.text, p_said: words.text, p_photo: null }, notYet);
  if (made?.refused) throw made.refused in WORDS ? refused(made.refused) : askRefused(made.refused);
  const post = made.post;
  const mentions = await mention(who, post.id, words.text);
  if (mentions.length) post.mentions = mentions;
  const path = threadPath(made.thread);
  return response.status(201).json({ thread: made.thread, post, ask: made.ask, heard: Number(made.heard) || 0, path,
    url: `${origin}${path}` });
}

/// POST ?op=talk_change: its author edits a post or removes it.
export async function talkChange(request, response, { origin }) {
  response.setHeader("Cache-Control", "no-store");
  const who = await account(request);
  const body = bodyOf(request);
  const id = whole(body.post);
  if (!id) throw new Unacceptable("name the post: post, a number");
  const what = String(body.what || "");
  if (what !== "edit" && what !== "remove") throw new Unacceptable("what is edit or remove");
  let text = null;
  if (what === "edit") {
    const words = cleanPost(body.body);
    if (words.trouble) throw new Unacceptable(words.trouble);
    text = words.text;
  }
  const made = await call("talk_change", { account: who, p_post: id, p_what: what, p_said: text }, notYet);
  if (made?.refused) throw refused(made.refused);
  // Talk's pages as the CDN kept them, gone now: a post removed or changed
  // is not shown as it was to the next reader.
  await forgetPages([PAGE_TAGS.talk]);
  const post = made.post;
  if (made.removed && post?.photo?.id) await dropPhotos([post.photo.id]);
  if (what === "edit") {
    const mentions = await mention(who, post.id, text);
    if (mentions.length) post.mentions = mentions;
  }
  const hosts = hostsOf(origin);
  const found = what === "edit" ? await foundFor([post], hosts, true) : {};
  return response.status(200).json({ post, removed: made.removed === true, thread_removed: made.thread_removed === true,
    ...(what === "edit" ? { html: drawn(request, await withFaces(post), null, found, hosts) } : {}) });
}

/// POST ?op=talk_follow: follow a thread, or stop.
export async function talkFollow(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const who = await account(request);
  const body = bodyOf(request);
  const thread = whole(body.thread);
  if (!thread || typeof body.on !== "boolean") throw new Unacceptable("name the thread, and on: true or false");
  const said = await call("talk_follow", { account: who, p_thread: thread, p_on: body.on }, notYet);
  if (said?.refused) throw refused(said.refused);
  return response.status(200).json({ thread, following: said.following === true });
}

/// POST ?op=talk_read: the thread read up to now (its notifications too).
export async function talkRead(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const who = await account(request);
  const body = bodyOf(request);
  const thread = whole(body.thread);
  if (!thread) throw new Unacceptable("name the thread: thread, a number");
  // Up to a post (the last of a page that is not the thread's last): read
  // that far and never back (talk2.sql). Else up to now, as talk.sql reads.
  const post = body.post === undefined || body.post === null || body.post === "" ? null : whole(body.post);
  if (body.post && !post) throw new Unacceptable("post is a post's number");
  const said = post ? (await call2("talk_read_to", { account: who, p_thread: thread, p_post: post })
      || await call("talk_read", { account: who, p_thread: thread }, () => ({ read: false })))
    : await call("talk_read", { account: who, p_thread: thread }, () => ({ read: false }));
  return response.status(200).json({ thread, read: said?.read === true });
}

/// Who opens a thread, as talk_view counts them: the server's key for the
/// person today (api/_directory.js visitorKey: the day, the address and the
/// browser, never kept as they are). A crawler or a link's preview is not
/// a person.
const NOT_A_PERSON = /bot|crawl|spider|slurp|facebookexternalhit|embedly|preview|whatsapp|discord|slack/i;

/// POST ?op=talk_view {thread}: the thread opened by a person, counted
/// once a day each. {views, counted}.
export async function talkView(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const thread = whole(bodyOf(request).thread);
  if (!thread) throw new Unacceptable("name the thread: thread, a number");
  if (NOT_A_PERSON.test(String(request.headers?.["user-agent"] || ""))) return response.status(200).json({ thread, counted: false });
  const said = await call2("talk_view", { p_thread: thread, p_viewer: visitorKey(request, "talk_view") }).catch(() => null);
  return response.status(200).json({ thread, views: Number(said?.views) || 0, counted: said?.counted === true });
}

/// POST ?op=talk_answer {thread, post}: the starter of a Help thread marks
/// the reply that answered them; post null, none. {thread, answer}.
export async function talkAnswer(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const who = await account(request);
  const body = bodyOf(request);
  const thread = whole(body.thread);
  if (!thread) throw new Unacceptable("name the thread: thread, a number");
  const post = body.post === undefined || body.post === null || body.post === "" ? null : whole(body.post);
  if (body.post && !post) throw new Unacceptable("post is a post's number");
  const said = await call2("talk_answer", { account: who, p_thread: thread, p_post: post });
  if (said === null) notYet();
  if (said?.refused) throw refused(said.refused);
  return response.status(200).json({ thread, answer: said?.answer ?? null });
}

/// POST ?op=report {post, reason, note?}: a post reported, signed in or
/// not ([account] null: counted by a visitor's key). Three people's hide it.
export async function reportPost(request, response, { account: who, reasons }) {
  const body = bodyOf(request);
  const post = whole(body.post);
  if (!post) throw new Unacceptable("name the post: post, a number", 400);
  const reason = String(body.reason || "");
  if (!reasons.has(reason)) throw new Unacceptable(`a reason is one of ${[...reasons].join(", ")}`);
  const note = typeof body.note === "string" ? body.note.replace(/[\u0000-\u0008\u000b-\u001f\u007f]+/g, " ").trim().slice(0, 1000) : "";
  const visitor = who ? null : visitorKey(request, "report");
  const said = await call("talk_report", { account: who, p_visitor: visitor, p_post: post, p_reason: reason, p_note: note || null }, notYet);
  if (said?.refused) throw refused(said.refused);
  return response.status(200).json({ reported: true, hidden: said.hidden === true });
}

/// GET ?op=talk_photo&id=P: a post's photo, while the post may be seen.
export async function talkPhoto(request, response) {
  const id = String(request.query?.id || "");
  if (!PHOTO.test(id)) throw new Unacceptable("name a photo: ?id=<twelve characters>");
  const shown = await call("talk_photo_shown", { p_photo: id }, () => false);
  const bytes = shown ? await getFile(PHOTOS, String(request.query?.size || "") === "card" ? photoCard(id) : photoName(id))
    || await getFile(PHOTOS, photoName(id)) : null;
  if (!bytes) {
    response.setHeader("Cache-Control", "no-store");
    throw new Unacceptable("That photo is not here.", 404);
  }
  response.setHeader("Content-Type", "image/jpeg");
  response.setHeader("X-Content-Type-Options", "nosniff");
  response.setHeader("Cache-Control", "public, max-age=0, s-maxage=60");
  return response.status(200).end(bytes);
}

/// Every Talk photo [account] posted, by name, for its deletion
/// (api/_erase.js): their file names in build-photos.
export async function photosOfAccount(accountId) {
  const ids = await call("talk_photos_of", { account: accountId }, () => []);
  return (Array.isArray(ids) ? ids : []).filter((id) => PHOTO.test(String(id || ""))).flatMap((id) => [photoName(id), photoCard(id)]);
}
