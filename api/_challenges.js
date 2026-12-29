// Challenges (2026-10-19, supabase/challenges.sql): one building challenge
// at a time, with rules the site checks.
//
//   GET  ?op=challenge            /challenge's: the challenge shown now (open,
//                                 or the next, or the last that ended with
//                                 entries), its rules in words, its entries
//                                 as gallery cards in their two groups, and
//                                 once it ended, the votes and the winners;
//                                 the next one told (next) and the ones that
//                                 ran (past), each with its winners' cards.
//                                 With the sign-in, also the caller's: whom
//                                 they voted for in each group, and whether
//                                 they may vote. Kept by the CDN only when
//                                 asked without a sign-in.
//   GET  ?op=challenge&id=N       challenge N as the same page draws it, once
//                                 it is open, told or ran; 404 else
//   GET  /challenge?id=N          (tools/deploy.sh routes it to /api/people
//                                 ?op=challenge_page) the page itself, its
//                                 title, words, address and picture
//                                 challenge N's own, so a link to it shows
//                                 that challenge where it is shared
//   GET  ?op=challenge_entry&id=X (session) for a model's page: the
//                                 challenge open now, whether X is in it, and
//                                 what its rules say of X. Only X's owner is
//                                 told anything.
//   GET  ?op=challenge_rules      the studio's: the month's challenge open now,
//                                 its rules and its set's parts as kept
//                                 (challengeRules), and the week's quick
//                                 build open now, so the studio ticks the
//                                 rules on the model as it is built
//   POST ?op=enter                (session) {model, way}: X entered, built by
//                                 hand or with the assistant; refused in words
//                                 that name each rule it breaks (422)
//   POST ?op=withdraw             (session) {model}: the entry taken back
//   POST ?op=vote                 (session) {challenge, model}: one vote in
//                                 the model's group
//
// Between months (2026-10-24, supabase/challenge_year.sql): what ran before
// and its winners, and the next one's theme and days once the owner's year
// of themes tells it. Before that file, year is false and neither is said.
//
// Judges and a fan vote (2026-11-22, supabase/challenge_rounds.sql): a
// challenge may run in rounds, entries to entries_until, then a shortlist
// of up to five in each group that the owner or a guest judge named on the
// page chooses (on /admin), then a fan vote from votes_from for the
// shortlist alone. Its winners are This week's pick the week after
// (challenge_settle_rounds), and a cover the owner chose is its picture
// where it is shared (GET ?op=challenge&picture=1, routed from
// /challenge.png, the hub's og:image).
// Before that file every challenge runs in one round, as it always did.
//
// The rules are the database's (challenge_enter, challenge_vote), checked on
// the model as it is stored; what is here is the words. A test account's
// models enter only a test challenge, and it votes only in one: the flows'
// own, which only a page asked with tests=1 shows.

import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { bearer, isTestAccount, verify } from "./_auth.js";
import { COLOUR_NAMES } from "./_colours.js";
import { db, orUnknown } from "./_db.js";
import { withFaces } from "./_faces.js";
import { PAGE_SHORT, PAGE_TAGS, SITE_LANGS, TESTS_CACHE, Unacceptable, cardOf, escapeHtml, fitTitle, forgetPages, inLanguage, siteWords,
  modelledByOf, summary, testsAsked } from "./_directory.js";
import { brokenSaid as brokenWords, madeOf, rangeSaid, rulesSaid, say } from "./_card.js";
import { besideOfMonth, challengeWords, promptAnswer, promptNow, worded } from "./_prompts.js";
import { drawnChallenge } from "./_challenge_page.js";
import { readShard, setHolds, shardOf } from "./_owned.js";
import { byTime } from "./_time_order.js";
import { claimFounder } from "./_village.js";

const ID = /^[A-Za-z0-9]{10}$/;
const DATE = /^\d{4}-\d{2}-\d{2}$/;
export const WAYS = { hand: "Built by hand", assistant: "Built with the assistant" };
/// What /challenge's answer may be kept for, asked without a sign-in.
export const PAGE_CACHE = PAGE_SHORT;

const missing = (trouble) => /: 404$/.test(String(trouble?.message || ""));
const n = (value) => Number(value) || 0;
const count = (value, one, many = `${one}s`) => `${n(value).toLocaleString("en-US")} ${n(value) === 1 ? one : many}`;
const DAY = new Intl.DateTimeFormat("en-GB", { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" });
const dateOf = (iso) => new Date(`${String(iso).slice(0, 10)}T00:00:00Z`);
export const dayOf = (iso) => DAY.format(dateOf(iso));
const colourOf = (code) => COLOUR_NAMES[code] || `colour ${code}`;

const ASK_FIRST = "Brickworks asks everyone one question first. Sign in again, in the app or on brickworks.diy, "
  + "to answer it, then try this again.";

/// Why an entry was refused, in words, with its status.
const ENTER_SAID = {
  no_model: [404, "There is no shared model at that link."],
  not_yours: [403, "Only the designer who shared a model can enter it."],
  under_13: [422, "Challenges are for people 13 and over, so this account cannot enter one. Building, your models "
    + "and sharing them by link are yours all the same."],
  not_asked: [422, ASK_FIRST],
  barred: [422, "This account was taken out of the gallery, so it cannot enter a challenge."],
  not_in_gallery: [422, "Only a model in the gallery with your name on it can enter: share it again with "
    + "Show it in the gallery ticked and your name on it. A work in progress enters once it is finished."],
  no_challenge: [409, "No challenge is open just now."],
  entered: [409, "It is in this challenge already."],
  three: [409, "Three of your models are in this challenge already: that is the most."],
  closed: [409, "Entries to this challenge have closed: the judges are choosing their shortlist."],
};

/// Why a vote was refused, in words, with its status.
const VOTE_SAID = {
  not_open: [409, "Voting is not open in that challenge."],
  under_13: [422, "Voting is for people 13 and over, so this account cannot vote. The entries are here to look at "
    + "all the same."],
  not_asked: [422, ASK_FIRST],
  barred: [422, "This account was taken out of the gallery, so it cannot vote."],
  no_entry: [404, "That model is not in this challenge."],
  own: [422, "You cannot vote for your own model."],
  breaks: [422, "That entry no longer keeps the challenge's rules, so it cannot be voted for."],
  voted: [409, "You have voted in this group already: one vote in each."],
  not_yet: [409, "The fan vote has not opened yet: it opens once the judges have chosen their shortlist."],
  not_shortlisted: [422, "Only the judges' shortlist is voted for, and that entry is not on it."],
};

/// The rules a challenge has, in words (web/card.js rulesSaid), and those a
/// model breaks (brokenSaid), said as a copy of a page says them too.
export { rulesSaid } from "./_card.js";

/// The rules [check] (challenge_check) says a model breaks, each in words:
/// [{rule, said}], each colour a part is short in named (checkSaid).
export function brokenSaid(check) {
  return brokenWords(checkSaid(check));
}

/// [check] with each colour a part is short in named, for a page to say
/// what it breaks in its own language (web/card.js brokenSaid).
export function checkSaid(check) {
  if (!check?.set?.short) return check ?? null;
  return { ...check, set: { ...check.set, short: check.set.short.map((one) => ({ ...one, colour_name: colourOf(one.colour) })) } };
}

/// The caller, from their sign-in: {account, test}.
async function caller(request) {
  const claims = await verify(bearer(request), request);
  return { account: claims.sub, test: isTestAccount(claims) };
}

const body = (request) => (request.body && typeof request.body === "object" ? request.body : {});

/// What a challenge's page says of its rounds (challenge_rounds_of), as
/// the pages are given it: {rounds, entries_until, votes_from, round,
/// shortlisted, judge: {name, handle} | null}. rounds false for one in one
/// round, or before supabase/challenge_rounds.sql.
export function roundsOf(said) {
  if (!said || said.rounds !== true) {
    return { rounds: false, entries_until: null, votes_from: null, round: null, shortlisted: false,
      judge: judgeOf(said?.judge) };
  }
  return { rounds: true, entries_until: said.entries_until, votes_from: said.votes_from,
    round: ["entries", "judging", "vote", "upcoming", "ended"].includes(said.round) ? said.round : null,
    shortlisted: Boolean(said.shortlisted_at), judge: judgeOf(said.judge) };
}

const HANDLE = /^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$/;
/// The guest judge named on the page: their name, and their profile's
/// handle while it is shown in public.
function judgeOf(judge) {
  if (!judge || typeof judge.name !== "string" || !judge.name.trim()) return null;
  return { name: judge.name.trim(), handle: HANDLE.test(String(judge.handle || "")) ? judge.handle : null };
}

/// Challenge [id]'s rounds, judge, shortlist and cover
/// (challenge_rounds_of), or null before supabase/challenge_rounds.sql.
async function roundsAsked(id) {
  if (!id) return null;
  try {
    return await db("rpc/challenge_rounds_of", { method: "POST", body: { challenge_id: id } });
  } catch (trouble) {
    if (missing(trouble)) return null;
    throw trouble;
  }
}

// A challenge's words in other languages (challengeWords, worded) are read
// in api/_prompts.js, where the week's quick build is named with them
// wherever it is told (uxaudit12 #4).
export { challengeWords };

/// A challenge as the pages are given it; [rounds] its
/// challenge_rounds_of (null: one round).
function challengeOf(origin, page, wins = new Map(), rounds = null) {
  const entries = (page.entries || []).filter((one) => one && ID.test(String(one.model || "")) && one.card);
  const won = new Map((page.winners || []).map((one) => [`${one.way}/${one.model}`, n(one.votes)]));
  const listed = new Set((rounds?.shortlist || []).map((one) => one.model));
  const entryOf = (one) => ({ ...cardOf(origin, one.card), way: one.way, entered_at: one.at, keeps: one.keeps === true,
    votes: one.votes === null || one.votes === undefined ? null : n(one.votes),
    winner: won.has(`${one.way}/${one.model}`), won: wins.get(one.model) || [],
    ...(rounds?.rounds ? { shortlisted: listed.has(one.model) } : {}) });
  return {
    id: n(page.id), title: String(page.title), brief: String(page.brief), starts_on: page.starts_on, ends_on: page.ends_on,
    state: page.state, test: page.test === true, settled: page.settled === true,
    rules: { most_parts: page.rules?.most_parts ?? null,
      set: page.rules?.set_number ? { number: page.rules.set_number, name: page.rules.set_name ?? null } : null,
      tested: page.rules?.tested === true },
    rules_said: rulesSaid(page.rules),
    days_said: `${dayOf(page.starts_on)} to ${dayOf(page.ends_on)}`,
    groups: Object.entries(WAYS).map(([way, label]) => ({ way, label,
      entries: entries.filter((one) => one.way === way).map(entryOf) })),
    winners: (page.winners || []).map((one) => ({ way: one.way, label: WAYS[one.way] || one.way, model: one.model,
      votes: n(one.votes) })),
    ...roundsOf(rounds),
    // The cover the owner chose, for a month with no entries yet to show
    // in their place (web/card.js challengeDoor).
    ...(rounds?.cover && rounds.cover.has_image && ID.test(String(rounds.cover.id || ""))
      ? { cover: { id: rounds.cover.id, name: String(rounds.cover.name || ""), picture: `/m/${rounds.cover.id}.png` } } : {}),
  };
}

/// Settles challenge [id] once it has ended: counting the shortlist alone
/// where it ran in rounds, and its winners made the pick
/// (challenge_settle_rounds); before supabase/challenge_rounds.sql, as
/// challenge_settle always did.
async function settle(id) {
  try {
    return await db("rpc/challenge_settle_rounds", { method: "POST", body: { challenge_id: id } });
  } catch (trouble) {
    if (!missing(trouble)) throw trouble;
    return db("rpc/challenge_settle", { method: "POST", body: { challenge_id: id } });
  }
}

/// The challenge page's facts, settling a challenge that has ended and was
/// not yet (challenge_settle): {ready, page}. Challenge [id] when one is
/// asked for (challenge_page_at), else the one shown now.
async function pageOf(tests, id = null) {
  const ask = () => (id ? db("rpc/challenge_page_at", { method: "POST", body: { challenge_id: id, tests } })
    : db("rpc/challenge_page", { method: "POST", body: { tests } }));
  let page;
  try {
    page = await ask();
  } catch (trouble) {
    if (missing(trouble)) return { ready: false, page: null };
    throw trouble;
  }
  if (page && page.state === "ended" && !page.settled) {
    await settle(page.id);
    page = await ask();
  }
  return { ready: true, page };
}

// ---------------------------------------------------------------------------
// A challenge's own link preview.

const pages = new Map();

/// /challenge's page as the site serves it, in [lang]: web/challenge.html,
/// or its copy (web/de/challenge.html, tools/site_lang.py), beside the
/// function as _challenge.html and _challenge_de.html in a deployment.
function challengeFile(lang = "en") {
  if (pages.has(lang)) return pages.get(lang);
  const at = lang === "en" ? "" : `_${lang}`;
  let found = "";
  for (const where of [`./_challenge${at}.html`, `../web/${lang === "en" ? "" : `${lang}/`}challenge.html`]) {
    const url = new URL(where, import.meta.url);
    if (existsSync(url)) {
      found = readFileSync(url, "utf8");
      break;
    }
  }
  pages.set(lang, found);
  return found;
}

/// Challenge [page]'s own picture (challenge_page_at's, with [rounds] its
/// challenge_rounds_of): the cover the owner chose, else the first winner's,
/// else the first shortlisted entry's, else its newest entry's; each only
/// with a picture. Null when it has none of these. Pure.
export function pictureFor(origin, page, rounds = null) {
  const card = coverOf(page, rounds);
  return card ? cardOf(origin, card).image : null;
}

/// The model card pictureFor shows of [page], or null. Pure.
function coverOf(page, rounds = null) {
  if (!page) return null;
  const cards = new Map((page.entries || []).filter((one) => one && one.card && one.card.has_image)
    .map((one) => [one.model, one.card]));
  const newest = [...(page.entries || [])].filter((one) => cards.has(one.model))
    .sort(byTime("at", { newest: true }))[0];
  return (rounds?.cover && rounds.cover.has_image && ID.test(String(rounds.cover.id || "")) ? rounds.cover : null)
    || (page.winners || []).map((one) => cards.get(one.model)).find(Boolean)
    || (rounds?.shortlist || []).map((one) => cards.get(one.model)).find(Boolean)
    || (newest ? cards.get(newest.model) : null);
}

/// The model cards Talk's rows show for challenges [ids] (sitebold,
/// 2026-11-23: a list of challenge threads was a column of one icon): the
/// one open now as its own page pictures it (coverOf), one that ran by its
/// first winner's (challenge_past). A Map of id to {card, entries}: card
/// {id, has_image, has_thumb, updated_at}, or none without a picture; and
/// for the one open now how many entries it has (Talk's row says how to
/// enter while it has none, sitewalk4). Read only: nothing is counted or
/// settled here, and a failure is an empty Map.
export async function challengeCards(ids, tests = false) {
  const wanted = new Set((ids || []).map(n).filter(Boolean));
  const found = new Map();
  if (!wanted.size) return found;
  const [past, page] = await Promise.all([
    db("rpc/challenge_past", { method: "POST", body: { tests } }).catch(() => []),
    db("rpc/challenge_page", { method: "POST", body: { tests } }).catch(() => null)]);
  const keep = (id, card) => {
    if (card && card.has_image && ID.test(String(card.id || "")) && !found.get(id)?.card) {
      found.set(id, { ...found.get(id), card: { id: card.id, has_image: true, has_thumb: card.has_thumb === true, updated_at: card.updated_at || null } });
    }
  };
  if (page && wanted.has(n(page.id)) && Array.isArray(page.entries)) found.set(n(page.id), { entries: page.entries.length });
  if (page && wanted.has(n(page.id))) keep(n(page.id), coverOf(page, await roundsAsked(page.id).catch(() => null)));
  for (const row of Array.isArray(past) ? past : []) {
    if (wanted.has(n(row?.id))) keep(n(row.id), (row.winners || []).map((one) => one && one.card).find((card) => card && card.has_image));
  }
  return found;
}

/// Challenge [page]'s picture where it is shared (challenge_page_at's or
/// prompt_page_at's, with [rounds]): its own card (seorender,
/// api/_challenge_card.js), its title on the site's look beside its
/// model's picture where it has one, in the page's language. Pure.
function imageOf(origin, page, rounds = null, lang = "en", tests = false) {
  return cardAddress(origin, page, lang, rounds, tests);
}

/// The model challenge [page]'s card shows ({id, updated_at, has_image}), as
/// its link showed it before the card: a week's stack, newest entry or
/// template (promptPicture), a month's cover, winner, shortlisted or newest
/// entry (pictureFor); or null. Pure.
function cardModelOf(page, rounds = null) {
  if (page.kind === "prompt") {
    return [page.stack, ...(page.entries || []).map((one) => one && one.card), page.template]
      .find((card) => card && card.has_image && ID.test(String(card.id || ""))) || null;
  }
  return coverOf(page, rounds);
}

/// What challenge [page]'s card says in [lang], in the page's words (call it
/// within inLanguage): {kind, title, days, model}. Pure.
function cardSaid(page, lang = "en", rounds = null) {
  const own = lang !== "en" ? page.words?.[lang] : null;
  return {
    kind: page.kind === "prompt" ? say("Quick build of the week") : say("Building challenge"),
    title: String(own?.title || page.title).replace(/\s+/g, " ").trim(),
    days: rangeSaid(new Intl.DateTimeFormat(lang === "en" ? "en-GB" : lang, { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" }),
      dateOf(page.starts_on), dateOf(page.ends_on)),
    model: cardModelOf(page, rounds),
  };
}

/// What the card's drawing is, so a change to it is a new address.
const CARD_LOOK = "1";

/// Challenge [page]'s card's address in [lang]: /challenge/N.png, or
/// /de/challenge/N.png, with ?v= what it says and shows, so the CDN keeps
/// each a year and a new title or picture is a new address. Pure.
export function cardAddress(origin, page, lang = "en", rounds = null, tests = false) {
  const said = cardSaid(page, lang, rounds);
  const v = createHash("sha256").update(JSON.stringify([CARD_LOOK, lang, said.kind, said.title, said.days,
    said.model?.id || "", said.model?.updated_at || ""])).digest("hex").slice(0, 10);
  return `${origin}${lang === "en" ? "" : `/${lang}`}/challenge/${n(page.id)}.png?v=${v}${tests && page.test ? "&tests=1" : ""}`;
}

/// GET /challenge/N.png (?op=challenge_card&id=N&lang=): challenge N's card
/// (cardAddress), drawn from its title, days and model's picture
/// (api/_challenge_card.js drawCard), kept by the CDN a year; a test one only
/// asked with tests=1. 404 for none; a model's picture that did not come is
/// a card without it, kept five minutes.
export async function challengeCard(request, response, { origin }) {
  const tests = testsAsked(request.query || {});
  const id = Number(request.query?.id);
  if (!(Number.isInteger(id) && id >= 1)) throw new Unacceptable("name a challenge: ?id=<number>");
  const lang = SITE_LANGS.includes(String(request.query?.lang || "")) ? String(request.query.lang) : "en";
  const prompt = await db("rpc/prompt_page_at", { method: "POST", body: { challenge_id: id, tests } }).catch(() => null);
  const page = prompt && prompt.id ? prompt : await db("rpc/challenge_page_at", { method: "POST", body: { challenge_id: id, tests } });
  if (!page || !page.id || (page.test && !tests)) return response.status(404).json({ error: "There is no challenge at that number to show." });
  const found = lang === "en" ? page : worded(page, await challengeWords([page.id]));
  const rounds = page.kind === "prompt" ? null : await roundsAsked(page.id).catch(() => null);
  const said = inLanguage(lang, lang === "en" ? null : siteWords(lang), () => cardSaid(found, lang, rounds));
  const [{ drawCard, pictureOfPng }, { pngOf }] = await Promise.all([import("./_challenge_card.js"), import("./_png.js")]);
  let picture = null;
  if (said.model) {
    const got = await fetch(`${origin}/m/${said.model.id}.png`, { signal: AbortSignal.timeout(8000) }).catch(() => null);
    picture = got && got.ok ? pictureOfPng(Buffer.from(await got.arrayBuffer())) : null;
  }
  const bytes = pngOf(drawCard({ ...said, picture }));
  response.setHeader("Content-Type", "image/png");
  response.setHeader("Cache-Control", tests ? TESTS_CACHE : said.model && !picture ? "public, max-age=0, s-maxage=300"
    : "public, max-age=86400, s-maxage=31536000, immutable");
  return response.status(200).end(bytes);
}

/// [html], /challenge's page, with the head of challenge [page]
/// (challenge_page_at's): its title, its brief and days, its own address
/// and its copies', and its own picture (pictureFor, with [rounds]), for
/// search engines and the cards chat apps draw of a link. In the page's
/// language (say), its address the copy's ([lang]). Pure. [page] null:
/// the page's own.
export function challengeHead(html, origin, page, tests = false, lang = "en", rounds = null) {
  if (!page || !page.id || !page.title) return html;
  // A weekly quick build (api/_prompts.js) is named as one.
  const prompt = page.kind === "prompt";
  // Its own words in the page's language where the console gave them
  // (supabase/challenge_words.sql), else as it was set.
  const own = lang !== "en" ? page.words?.[lang] : null;
  const named = String(own?.title || page.title).replace(/\s+/g, " ").trim();
  // The site's words after its title only where they fit (fitTitle).
  const title = fitTitle([say(prompt ? "{title} · Brickworks quick build" : "{title} · Brickworks challenge", { title: named }), named]);
  const brief = String(own?.brief || page.brief || "").replace(/\s+/g, " ").trim();
  const days = lang === "en" ? daysSaid(page.starts_on, page.ends_on) : rangeSaid(new Intl.DateTimeFormat(lang,
    { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" }), dateOf(page.starts_on), dateOf(page.ends_on));
  const when = prompt ? (page.state === "ended" ? say("Ran {days}: see every entry, and the stack of them all.", { days })
    : say("Open {days}: start from the template in the studio.", { days }))
    : page.state === "ended" ? say("Ran {days}: see who won.", { days })
    : page.state === "upcoming" ? say("From {days}.", { days }) : say("Open {days}.", { days });
  const about = `${summary(brief, 220)} ${when}`.trim();
  const asked = `?id=${n(page.id)}${tests && page.test ? "&tests=1" : ""}`;
  // The page in [code], English's for x-default.
  const copy = (code) => `${origin}${["en", "x-default"].includes(code) ? "" : `/${code}`}/challenge${asked}`;
  const url = copy(lang);
  const image = imageOf(origin, page, rounds, lang, tests);
  const swaps = [
    [/<title>[^<]*<\/title>/, `<title>${escapeHtml(title)}</title>`],
    [/<meta name="description" content="[^"]*">/, `<meta name="description" content="${escapeHtml(about)}">`],
    [/<link rel="canonical" href="[^"]*">/, `<link rel="canonical" href="${escapeHtml(url)}">`],
    [/<meta property="og:title" content="[^"]*">/, `<meta property="og:title" content="${escapeHtml(title)}">`],
    [/<meta property="og:description" content="[^"]*">/, `<meta property="og:description" content="${escapeHtml(about)}">`],
    [/<meta property="og:url" content="[^"]*">/, `<meta property="og:url" content="${escapeHtml(url)}">`],
    [/<meta property="og:image" content="[^"]*">/, `<meta property="og:image" content="${escapeHtml(image)}">`],
    [/<meta name="twitter:title" content="[^"]*">/, `<meta name="twitter:title" content="${escapeHtml(title)}">`],
    [/<meta name="twitter:description" content="[^"]*">/, `<meta name="twitter:description" content="${escapeHtml(about)}">`],
    [/<meta name="twitter:image" content="[^"]*">/, `<meta name="twitter:image" content="${escapeHtml(image)}">`],
    ...["en", ...SITE_LANGS, "x-default"].map((code) => [new RegExp(`<link rel="alternate" hreflang="${code}" href="[^"]*">`),
      `<link rel="alternate" hreflang="${code}" href="${escapeHtml(copy(code))}">`]),
  ];
  // A test challenge's page is never one to find.
  const head = swaps.reduce((made, [find, put]) => made.replace(find, () => put), html);
  return page.test ? head.replace(/<meta name="description"/, () => '<meta name="robots" content="noindex">\n<meta name="description"') : head;
}

/// /challenge?id=N (and /de/challenge?id=N, in [lang]): {html, missing}, the
/// page with challenge N's head when it is there to show (a test one only
/// asked with tests=1), else the page as it is, which says so itself. A
/// language the site has no copy in is English. [missing] when the database
/// answered that there is no challenge N: the page then answers 404 with
/// noindex, so a search engine drops an address that names nothing
/// (seoaudit: it answered 200, a soft 404). A database that did not answer
/// is never missing: [failed] then, and the page as it is answers 503, kept
/// by nobody, so the CDN stands in with the page it had (pagecost: a 200 kept
/// its half minute, the page's own head lost). A function not there yet
/// (404) is the page as it is, as before.
export async function challengePageHtml(origin, id, tests, lang = "en") {
  const code = SITE_LANGS.includes(lang) && challengeFile(lang) ? lang : "en";
  const html = challengeFile(code);
  if (!id) return { html, missing: false, failed: false };
  const UNREAD = Symbol("unread");
  let failed = false;
  const unread = (trouble) => {
    if (!missing(trouble)) failed = true;
    return UNREAD;
  };
  // What its page's script asks for, as a visitor is answered, to draw the
  // page before any script (api/_challenge_page.js); asked beside the head's
  // reads. Not answered: the head alone, as before.
  const answering = challengeAnswer(origin, tests, id).catch(() => null);
  const prompt = await db("rpc/prompt_page_at", { method: "POST", body: { challenge_id: id, tests } }).catch(unread);
  const page = prompt !== UNREAD && prompt && prompt.id ? prompt
    : await db("rpc/challenge_page_at", { method: "POST", body: { challenge_id: id, tests } }).catch(unread);
  const found = page !== UNREAD && page && page.id
    ? (code === "en" ? page : worded(page, await challengeWords([page.id]))) : null;
  const rounds = found ? await roundsAsked(found.id).catch(() => null) : null;
  // (Not named missing: the 404 test above is, and a local of that name
  // would be read before it is set.)
  const absent = !found && prompt !== UNREAD && page !== UNREAD;
  const answer = found ? await answering : null;
  const drawn = answer?.status === 200 ? answer.body : null;
  const made = inLanguage(code, code === "en" ? null : siteWords(code), () => drawnChallenge(
    challengeHead(html, origin, found, tests, code, rounds), drawn, { origin, tests, image: found ? imageOf(origin, found, rounds, code, tests) : "" }));
  return { html: absent ? made.replace(/<meta name="description"/, () => '<meta name="robots" content="noindex">\n<meta name="description"') : made,
    missing: absent, failed };
}

/// A prompt's picture where it is shared: its stack's once made, else its
/// newest entry's, else its template's; each only with a picture. Pure.
export function promptPicture(origin, page) {
  const pictured = [page.stack, ...(page.entries || []).map((one) => one && one.card), page.template]
    .find((card) => card && card.has_image && ID.test(String(card.id || "")));
  return pictured ? `${origin}/m/${pictured.id}.png` : null;
}

/// GET ?op=challenge&picture=1: the card of the challenge /challenge shows
/// now (cardAddress: its title beside its picture, seorender), as a
/// redirect, else the site's own picture; the hub's og:image and
/// twitter:image, so a link to /challenge shows the challenge open now,
/// while the page itself stays a file the CDN serves.
async function pictureRedirect(response, origin, tests) {
  const { page } = await pageOf(tests, null).catch(() => ({ page: null }));
  const rounds = page && page.id ? await roundsAsked(page.id).catch(() => null) : null;
  response.setHeader("Cache-Control", tests ? TESTS_CACHE : "public, max-age=0, s-maxage=300, stale-while-revalidate=600");
  response.setHeader("Location", page && page.id && page.title ? cardAddress(origin, page, "en", rounds, tests) : `${origin}/share.png`);
  return response.status(302).end();
}

/// "1 to 31 October 2026", "28 September to 4 October 2026": a challenge's
/// days, said once each.
export function daysSaid(from, to) {
  const [a, b] = [dayOf(from), dayOf(to)];
  if (a === b) return a;
  const [ay, by] = [a.split(" "), b.split(" ")];
  if (ay[2] !== by[2]) return `${a} to ${b}`;
  return ay[1] === by[1] ? `${ay[0]} to ${b}` : `${ay[0]} ${ay[1]} to ${b}`;
}

/// The next challenge told, after the one shown [after]: {id, title, brief,
/// starts_on, ends_on, days_said}, or null.
async function nextOf(tests, after) {
  const row = await db("rpc/challenge_next", { method: "POST", body: { tests, after } });
  if (!row || !row.id) return null;
  return { id: n(row.id), title: String(row.title), brief: String(row.brief), starts_on: row.starts_on,
    ends_on: row.ends_on, test: row.test === true, days_said: daysSaid(row.starts_on, row.ends_on) };
}

/// The challenges that ran, newest first, but [shown], each with its
/// winners as gallery cards; one that ended and was never counted is
/// counted first (challenge_settle), as its own page would.
async function pastOf(origin, tests, shown) {
  const ask = () => db("rpc/challenge_past", { method: "POST", body: { tests } });
  let rows = (await ask()) || [];
  const unsettled = rows.filter((row) => !row.settled);
  if (unsettled.length) {
    for (const row of unsettled) await settle(row.id);
    rows = (await ask()) || [];
  }
  return rows.filter((row) => n(row.id) !== shown).map((row) => ({
    id: n(row.id), title: String(row.title), starts_on: row.starts_on, ends_on: row.ended_on || row.ends_on,
    test: row.test === true, entries: n(row.entries), days_said: daysSaid(row.starts_on, row.ended_on || row.ends_on),
    winners: (row.winners || []).filter((one) => one && ID.test(String(one.model || "")) && one.card)
      .map((one) => ({ ...cardOf(origin, one.card), way: one.way, label: WAYS[one.way] || one.way, votes: n(one.votes) })),
  }));
}

/// The hub's between months: {year, next, past}; year false before
/// supabase/challenge_year.sql, and neither said.
async function betweenOf(origin, tests, shown) {
  try {
    const [next, past] = await Promise.all([nextOf(tests, shown || null), pastOf(origin, tests, shown)]);
    return { year: true, next, past };
  } catch (trouble) {
    if (missing(trouble)) return { year: false, next: null, past: [] };
    throw trouble;
  }
}

/// The challenge open now that model [id] is entered in, for its page's
/// entry line and its Cheer (cheers, growth1's PLAN § 4): {id, title,
/// ends_on, test, way}, or null when none is open, it is not in the one
/// that is, or before challenges.sql. Read from what /challenge itself shows
/// (challenge_page), [tests] the model's own flag: a test model is in a test
/// challenge alone, and a real one is never asked of one. Read only.
export async function enteredIn(id, tests = false) {
  if (!ID.test(String(id || ""))) return null;
  let page;
  try {
    page = await db("rpc/challenge_page", { method: "POST", body: { tests } });
  } catch (trouble) {
    if (missing(trouble)) return null;
    throw trouble;
  }
  // Open is the database's word, by its days (challenge_today); a page kept
  // past its last day drops the line in the browser (web/model-page.js).
  if (!page || page.state !== "open" || !page.id || !DATE.test(String(page.ends_on || ""))) return null;
  const entry = (page.entries || []).find((one) => one && one.model === id);
  if (!entry) return null;
  return { id: n(page.id), title: String(page.title), ends_on: String(page.ends_on), test: page.test === true,
    way: entry.way === "assistant" ? "assistant" : "hand" };
}

/// What challenges [models] won, by model: Map id -> [{title, way, ends_on}].
/// Empty before challenges.sql.
export async function winsOf(models, tests = false) {
  const ids = [...new Set((models || []).filter((id) => ID.test(String(id || ""))))];
  if (!ids.length) return new Map();
  let rows;
  try {
    rows = await db("rpc/challenge_wins", { method: "POST", body: { models: ids, tests } });
  } catch (trouble) {
    if (missing(trouble)) return new Map();
    throw trouble;
  }
  const out = new Map();
  for (const row of rows || []) {
    if (!ID.test(String(row?.model || ""))) continue;
    if (!out.has(row.model)) out.set(row.model, []);
    out.get(row.model).push({ challenge: n(row.challenge), title: String(row.title), way: row.way, ends_on: row.ends_on,
      votes: n(row.votes) });
  }
  return out;
}

/// What a designer's models won: [{challenge, title, way, ends_on, model,
/// name, votes}], newest first. Empty before challenges.sql.
export async function winsBy(account, tests = false) {
  try {
    return ((await db("rpc/challenge_wins", { method: "POST", body: { owner: account, tests } })) || [])
      .filter((row) => ID.test(String(row?.model || "")));
  } catch (trouble) {
    if (missing(trouble)) return [];
    throw trouble;
  }
}

/// Cards with what each won (card.won: [{title, way, ...}]), for a list.
export async function withWins(cards, tests = false) {
  const wins = (await orUnknown("challenges", winsOf(cards.map((card) => card.id), tests))) || new Map();
  return cards.map((card) => (wins.has(card.id) ? { ...card, won: wins.get(card.id) } : card));
}

/// A card's line for a win: "Won “Small houses”, by hand".
export function wonSaid(win) {
  return say(win.way === "assistant" ? "Won “{title}”, with the assistant" : "Won “{title}”, by hand", { title: win.title });
}

/// The gallery front's line and the home page's tile: the challenge open
/// now, or the next to open, for anybody, with its rounds' days where it
/// runs in rounds (entries_until, votes_from, shortlisted); null when there
/// is none (or before challenges.sql). First, every challenge that ended
/// and was never counted is counted (challenge_settle_due), so its winners
/// are the pick the week after even when nobody opens its page.
let dueMissing = false;
/// /sitemaps/challenges.xml (seoperfect): /challenge, and each month's and
/// week's page that is not a test (the month open now, the next, every
/// one that ran, the weeks prompt_list keeps), in English and each language
/// of the site. None was in any sitemap, and the hub links them only from
/// its script. Each row's lastmod is the last day its page changed: an
/// ended one's last day, an open or a coming one's today, the hub's the
/// newest of theirs. Reads only (challenge_past, never pastOf, which
/// settles). A read that fails leaves its rows out, never the file.
export async function challengeSitemap(response, origin) {
  const rows = await challengePages(origin);
  response.setHeader("Content-Type", "application/xml; charset=utf-8");
  response.setHeader("Cache-Control", "public, max-age=0, s-maxage=3600, stale-while-revalidate=600");
  return response.status(200).end(`<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${rows.map((one) => one.xml).join("\n")}
</urlset>
`);
}

/// What /sitemaps/challenges.xml lists, each page {loc, when, xml}: one list
/// for the sitemap and IndexNow's daily look (api/_indexnow.js), so search
/// is never told of a check's challenge or a week not yet open.
export async function challengePages(origin) {
  const read = (name, body) => db(`rpc/${name}`, { method: "POST", body }).catch(() => null);
  const [now, past, weeks] = await Promise.all([read("challenge_page", { tests: false }), read("challenge_past", { tests: false }),
    read("prompt_list", { tests: false })]);
  const next = await read("challenge_next", { tests: false, after: now && now.id ? now.id : null });
  const today = new Date().toISOString().slice(0, 10);
  const changed = (row) => {
    const last = String(row.ended_on || row.ends_on || "").slice(0, 10);
    return /^\d{4}-\d{2}-\d{2}$/.test(last) && last < today ? last : today;
  };
  const shown = new Map();
  // A week planned ahead is not shown until it opens; the month named next
  // is, on the hub.
  const opened = (Array.isArray(weeks) ? weeks : []).filter((row) => row && String(row.starts_on || "").slice(0, 10) <= today);
  for (const row of [now, next, ...(Array.isArray(past) ? past : []), ...opened]) {
    if (row && Number(row.id) > 0 && row.test !== true && !shown.has(n(row.id))) shown.set(n(row.id), changed(row));
  }
  const newest = [...shown.values()].reduce((most, one) => (one > most ? one : most), "");
  return [["/challenge", newest, "daily", "0.7"], ...[...shown].map(([id, day]) => [`/challenge?id=${id}`, day, "weekly", "0.5"])]
    .flatMap(([path, day, often, rank]) => ["", ...SITE_LANGS.map((code) => `/${code}`)].map((at) => ({ loc: `${origin}${at}${path}`,
      when: day || "", xml: `  <url><loc>${escapeHtml(`${origin}${at}${path}`)}</loc>`
      + `${day ? `<lastmod>${day}</lastmod>` : ""}<changefreq>${often}</changefreq><priority>${at ? "0.3" : rank}</priority></url>` })));
}

export async function challengeLine(tests = false) {
  // Before supabase/challenge_rounds.sql (404) it is not asked again here.
  if (!dueMissing) {
    await db("rpc/challenge_settle_due", { method: "POST", body: { tests } }).catch((trouble) => { dueMissing = missing(trouble); });
  }
  const row = await db("rpc/challenge_shown", { method: "POST", body: { tests } }).catch(() => null);
  if (!row || !row.id) return null;
  const today = new Date().toISOString().slice(0, 10);
  const state = row.ended_at || String(row.ends_on) < today ? "ended" : String(row.starts_on) > today ? "upcoming" : "open";
  if (state === "ended") return null;
  const rounds = DATE.test(String(row.entries_until || "")) && DATE.test(String(row.votes_from || ""));
  return worded({ id: n(row.id), title: String(row.title), brief: String(row.brief || ""), state, starts_on: row.starts_on, ends_on: row.ends_on,
    days_said: `${dayOf(row.starts_on)} to ${dayOf(row.ends_on)}`, test: row.test === true,
    ...(rounds ? { entries_until: row.entries_until, votes_from: row.votes_from, shortlisted: Boolean(row.shortlisted_at) } : {}) },
  await challengeWords([row.id]));
}

/// GET ?op=challenge, and ?op=challenge&id=N.
export async function challenge(request, response, { origin }) {
  const tests = testsAsked(request.query || {});
  const asked = request.query?.id === undefined ? null : Number(request.query.id);
  if (asked !== null && !(Number.isInteger(asked) && asked >= 1)) throw new Unacceptable("name a challenge: ?id=<number>");
  if (String(request.query?.picture || "") === "1") return pictureRedirect(response, origin, tests);
  const who = bearer(request) ? await caller(request) : null;
  response.setHeader("Cache-Control", who || tests ? TESTS_CACHE : PAGE_CACHE);
  const { status, body } = await challengeAnswer(origin, tests, asked, who);
  return response.status(status).json(body);
}

/// What ?op=challenge answers ([asked] null: the hub's; [who] the caller
/// signed in, or null for a visitor): {status, body}. A month's or week's
/// own page draws it into its HTML too (challengePageHtml), as a visitor's.
export async function challengeAnswer(origin, tests, asked, who = null) {
  // A weekly quick build's own page (api/_prompts.js): its template, its
  // entries and its stack; no rules, no vote.
  if (asked) {
    const prompt = await orUnknown("prompts", promptAnswer(origin, asked, tests));
    if (prompt) {
      return { status: 200, body: await withFaces({ ready: true, challenge: null,
        prompt: worded(prompt, await challengeWords([prompt.id])) }) };
    }
  }
  // The hub names the week's quick build beside the month's challenge, in
  // the page's language where it has its words as a challenge does
  // (promptNow brings them).
  const week = asked ? null : await orUnknown("prompts", promptNow(origin, tests));
  const { ready, page } = await pageOf(tests, asked);
  if (!ready) return { status: 200, body: { ready: false, challenge: null, ...(week ? { prompt_now: week } : {}) } };
  if (asked && !page) return { status: 404, body: { error: "There is no challenge at that number to show." } };
  // The hub says what ran before and what comes next; a challenge's own page
  // is that challenge alone. What is beside the challenge asked for (what
  // ran before, what each entry won, your own vote) is left unsaid when it
  // cannot be read (orUnknown), and the challenge still goes out.
  const told = asked ? {} : await orUnknown("challenges", betweenOf(origin, tests, page ? n(page.id) : null));
  // Each challenge said in the page's language where it has its words.
  const said = await challengeWords([page?.id, told?.next?.id, ...(told?.past || []).map((one) => one.id)]);
  const between = told ? { ...told, ...(told.next ? { next: worded(told.next, said) } : {}),
    ...(Array.isArray(told.past) ? { past: told.past.map((one) => worded(one, said)) } : {}) } : told;
  if (!page) {
    return { status: 200, body: await withFaces({ ready: true, challenge: null, ...between,
      ...(week ? { prompt_now: week } : {}), ...(who ? { you: { signed_in: true } } : {}) }) };
  }
  const [wins, rounds] = await Promise.all([
    orUnknown("challenges", winsOf((page.entries || []).map((one) => one.model), tests)).then((said) => said || new Map()),
    orUnknown("challenges", roundsAsked(n(page.id)))]);
  const shown = worded(challengeOf(origin, page, wins, rounds), said);
  // The week written ahead that runs beside it (api/_prompt_plan.js), linked
  // from its page in plain words; nothing said where it cannot be read.
  const beside = shown.state === "ended" ? null : await orUnknown("prompts", besideOfMonth(shown, tests));
  if (beside) shown.beside = beside;
  let you = null;
  if (who) {
    const mine = await orUnknown("challenges", db("rpc/challenge_mine", { method: "POST",
      body: { account: who.account, challenge_id: shown.id } }).then((said) => said || {}));
    // In rounds, votes are cast only in the fan round (supabase/challenge_rounds.sql).
    const open = shown.state === "open" && (!shown.rounds || shown.round === "vote");
    const kind = shown.test === who.test;
    // Not read: signed in, and nothing said of your vote, not "you may not".
    you = mine === null ? { signed_in: true } : { signed_in: true,
      voted: { hand: mine?.voted?.hand ?? null, assistant: mine?.voted?.assistant ?? null },
      entries: mine?.entries || [], may_vote: open && kind && mine?.may_vote === true,
      why_not: !open ? (shown.state === "upcoming" ? "Voting opens with the challenge."
        : shown.state === "open" ? VOTE_SAID.not_yet[1] : "Voting has closed.")
        : !kind ? "A test account votes only in a test challenge."
          : mine?.under_13 ? VOTE_SAID.under_13[1] : mine?.may_vote !== true ? ASK_FIRST : null };
  }
  return { status: 200, body: await withFaces({ ready: true, challenge: shown, ...between,
    ...(week ? { prompt_now: week } : {}), ...(you ? { you } : {}) }) };
}

// ---------------------------------------------------------------------------
// The studio's: the rules of the challenge open now, to tick on the model as
// it is built (unit challengestudio, src/net/challenge_rules.gd).

/// The set's parts kept with challenge [id] when it was set
/// (supabase/challenge_studio.sql challenge_set_lots): [[part, colour, qty]],
/// from: "challenge". Before that file, the set's inventory counted again
/// as /admin counted it (api/admin.js setChallenge), from: "inventory",
/// which the site's check may not match where the inventory changed since.
async function setLotsOf(id, setNumber, origin) {
  try {
    const kept = await db("rpc/challenge_set_lots", { method: "POST", body: { challenge_id: id } });
    return { lots: (Array.isArray(kept) ? kept : []).map((one) => [String(one.part), n(one.colour), n(one.qty)]),
      from: "challenge" };
  } catch (trouble) {
    if (!missing(trouble)) throw trouble;
  }
  const shard = await readShard(shardOf(setNumber), origin).catch(() => null);
  const record = shard?.sets?.[setNumber];
  if (!record) return { lots: [], from: "none" };
  return { lots: setHolds(record, { spares: true }).map((one) => [one.part, one.colour, one.qty]), from: "inventory" };
}

/// GET ?op=challenge_rules: the month's challenge open now and its rules
/// as the studio ticks them, the set's parts with them. A test one only
/// when asked for (tests=1), as the admin's sets it (api/admin.js), and
/// never to a person's sign-in: told to every test account unasked, the
/// challenges check's own week lay over the model in the studio of each
/// check beside it, and drawn found its stack cut off under it (nightly
/// 2026-11-24). Kept by the CDN a minute when asked without a sign-in.
/// {challenge: null} when none is open. The week's quick build is the
/// studio's to name from the copy it has open (?op=prompt_of), so it is
/// not said here.
export async function challengeRules(request, response, { origin }) {
  const who = bearer(request) ? await caller(request).catch(() => null) : null;
  const tests = testsAsked(request.query || {}) && (who ? who.test : true);
  response.setHeader("Cache-Control", who || tests ? TESTS_CACHE : "public, max-age=0, s-maxage=60, stale-while-revalidate=60");
  let row;
  try {
    row = await db("rpc/challenge_open", { method: "POST", body: { tests } });
  } catch (trouble) {
    if (missing(trouble)) return response.status(200).json({ ready: false, challenge: null });
    throw trouble;
  }
  if (!row || !row.id) return response.status(200).json({ ready: true, challenge: null });
  const today = new Date().toISOString().slice(0, 10);
  const rounds = DATE.test(String(row.entries_until || "")) && DATE.test(String(row.votes_from || ""));
  const set = row.set_number ? { number: String(row.set_number), name: row.set_name ? String(row.set_name) : null,
    ...(await setLotsOf(n(row.id), String(row.set_number), origin)) } : null;
  return response.status(200).json({ ready: true, challenge: {
    id: n(row.id), title: String(row.title), brief: String(row.brief || ""), starts_on: row.starts_on, ends_on: row.ends_on,
    entries_until: rounds ? row.entries_until : null, entering: !rounds || String(row.entries_until) >= today,
    test: row.test === true, page: `${origin}/challenge?id=${n(row.id)}${row.test ? "&tests=1" : ""}`,
    rules: { most_parts: row.most_parts ?? null, set, tested: row.tested === true },
    rules_said: rulesSaid({ most_parts: row.most_parts, set_number: row.set_number, set_name: row.set_name, tested: row.tested }) } });
}

/// GET ?op=challenge_entry&id=X: for X's own designer, the challenge open
/// now and X in it; for anybody else, {mine: false}.
export async function challengeEntry(request, response) {
  response.setHeader("Cache-Control", "private, no-store");
  const who = await caller(request);
  const id = String(request.query?.id || "");
  if (!ID.test(id)) throw new Unacceptable("name a link: ?id=<ten characters>");
  const rows = await db(`shared_models?id=eq.${id}&published=is.true&select=id,owner,listed,author,barred,made_with,tags,modelled_by`);
  const model = rows[0];
  if (!model || model.owner !== who.account) return response.status(200).json({ mine: false });
  // How it was made, as its own record says (challengedoor: the page's one
  // tap enters it in that group, not by what this browser has turned on).
  const made = madeOf(model).way;
  // Credited to somebody else (an LDraw Library model's modeller): never
  // offered, as op=enter never takes it.
  if (modelledByOf(model.modelled_by)) return response.status(200).json({ mine: true, ready: true, challenge: null, made });
  let said;
  try {
    said = await db("rpc/challenge_for_model", { method: "POST", body: { account: who.account, model_id: id } });
  } catch (trouble) {
    if (missing(trouble)) return response.status(200).json({ mine: true, ready: false, challenge: null });
    throw trouble;
  }
  if (!said?.challenge) return response.status(200).json({ mine: true, ready: true, challenge: null, made });
  const c = said.challenge;
  // Entries closed (a challenge in rounds, its judges choosing or its fan
  // vote open): nothing to enter, unless this one is in it already.
  const rounds = roundsOf(await roundsAsked(n(c.id)).catch(() => null));
  if (rounds.rounds && rounds.round !== "entries" && !said.entry) {
    return response.status(200).json({ mine: true, ready: true, challenge: null, made });
  }
  return response.status(200).json({ mine: true, ready: true, made,
    challenge: { id: n(c.id), title: String(c.title), starts_on: c.starts_on, ends_on: c.ends_on,
      days_said: `${dayOf(c.starts_on)} to ${dayOf(c.ends_on)}`, rules_said: rulesSaid(c.rules),
      // And as they are, for a page to say in its own language.
      rules: { most_parts: c.rules?.most_parts ?? null, set_number: c.rules?.set_number ?? null,
        set_name: c.rules?.set_name ?? null, tested: c.rules?.tested === true } },
    entry: said.entry ? { way: said.entry.way, label: WAYS[said.entry.way], at: said.entry.at } : null,
    entries: n(said.entries), in_gallery: model.listed === true && model.author !== null && model.barred !== true,
    keeps: said.check?.ok === true, broken: brokenSaid(said.check), check: checkSaid(said.check) });
}

/// After [account]'s publish of [id] in the gallery: the month open now that
/// it may enter in one tap where it was published (challengedoor, 2026-12-27:
/// Share's result and the model's page offer it, so nobody detours through
/// /challenge): {id, title, words?, ends_on, days_said, page} while the
/// month takes entries, the model is not in it, keeps its rules, and its
/// maker has fewer than three in it; null otherwise, and when it cannot be
/// read. Its entry is the one POST ?op=enter, with every check of it.
/// [modelled]: who the publish credited it to (api/share.js modelledBy, an
/// LDraw Library model's modeller): never offered then, asked of nothing.
/// Its round and words are asked side by side once there is a month.
export async function monthOffer(origin, account, id, { modelled = null } = {}) {
  if (modelledByOf(modelled)) return null;
  try {
    const said = await db("rpc/challenge_for_model", { method: "POST", body: { account, model_id: id } });
    const c = said?.challenge;
    if (!c || said.entry || said.check?.ok !== true || n(said.entries) >= 3) return null;
    const [asked, words] = await Promise.all([roundsAsked(n(c.id)).catch(() => null), challengeWords([c.id])]);
    const rounds = roundsOf(asked);
    if (rounds.rounds && rounds.round !== "entries") return null;
    return worded({ id: n(c.id), title: String(c.title), ends_on: c.ends_on, days_said: `${dayOf(c.starts_on)} to ${dayOf(c.ends_on)}`,
      page: `${origin}/challenge` }, words);
  } catch (trouble) {
    if (!missing(trouble)) console.error(`challenges: month offer: ${String(trouble?.message || trouble).slice(0, 160)}`);
    return null;
  }
}

/// The founding builder's number [who]'s entry gave just now, else null (had
/// one already, all hundred given, or not known). founder_claim_said says
/// which call inserted the row, under its lock, so two entries at once never
/// both say it (supabase/founder_claim_said.sql); before that file, the
/// founders read first: a number only when none was read, nothing when the
/// read failed.
async function founderEarned(who) {
  try {
    const said = await db("rpc/founder_claim_said", { method: "POST", body: { p_account: who.account, p_act: "entry", p_test: who.test === true } });
    return said?.new === true && Number.isInteger(said.no) ? said.no : null;
  } catch (trouble) {
    if (!missing(trouble)) {
      console.error(`challenges: founder: ${String(trouble?.message || trouble).slice(0, 160)}`);
      return null;
    }
  }
  const had = await db(`founders?account=eq.${who.account}&select=no`).then((found) => (Array.isArray(found) && found.length ? "yes" : "none"),
    () => "unknown");
  const founder = await claimFounder(who.account, "entry", who.test);
  return founder && had === "none" ? founder : null;
}

/// POST ?op=enter {model, way, challenge?}. [challenge]: the one the person
/// was offered (Share's row, a model's page): an entry that lands in any
/// other (the month turned over between the offer and the press) is taken
/// back and refused, so nobody is told one month and entered in another.
export async function enter(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const who = await caller(request);
  const given = body(request);
  const model = String(given.model || "");
  const way = String(given.way || "");
  if (!ID.test(model)) throw new Unacceptable("name a model by its link's id");
  if (!(way in WAYS)) throw new Unacceptable("say how it was built: way is hand or assistant");
  const offered = given.challenge === undefined || given.challenge === null ? null : Number(given.challenge);
  if (offered !== null && !(Number.isSafeInteger(offered) && offered >= 1)) {
    throw new Unacceptable("name the challenge you were offered by its number, or leave it out");
  }
  // A model credited to somebody else (an LDraw Library model's modeller)
  // is never entered as its sharer's, whatever asks: refused before
  // anything is written (challenge_enter checks the owner, not the credit).
  const rows = await db(`shared_models?id=eq.${model}&select=owner,modelled_by`);
  const modeller = rows[0]?.owner === who.account ? modelledByOf(rows[0].modelled_by) : null;
  if (modeller) {
    return response.status(422).json({ refused: "modelled", error: `It is credited to ${modeller.name}, who modelled it for `
      + "LDraw's library: only a model you built yourself can enter a challenge." });
  }
  // The month turned over between the offer and the press (31 December to
  // 1 January): refused before anything is written, read from the same
  // function that names the month open for this model (challenge_for_model).
  // Never taken back after: challenge_withdraw empties the model's entries
  // in every open challenge, this week's quick build's with them, and there
  // is no narrower way to the table (challengedoor, round 3).
  if (offered !== null) {
    const open = await db("rpc/challenge_for_model", { method: "POST", body: { account: who.account, model_id: model } })
      .catch(() => null);
    const now = open?.challenge ? n(open.challenge.id) : 0;
    if (now && now !== offered) {
      return response.status(409).json({ refused: "moved", challenge: now, title: String(open.challenge.title),
        error: `The challenge you were offered is no longer taking entries, so it was not entered. This month's is `
          + `“${String(open.challenge.title)}”: enter it there if it fits.` });
    }
  }
  const entering = { account: who.account, model_id: model, way };
  const said = await db("rpc/challenge_enter_round", { method: "POST", body: entering }).catch((trouble) => (missing(trouble)
    ? db("rpc/challenge_enter", { method: "POST", body: entering }) : Promise.reject(trouble)));
  // A turn-over in the instant between that read and the entry is kept where
  // it landed and said so: the answer names that challenge and its title,
  // which Share and the model's page show; Take it out is on its page.
  if (said?.entered) {
    // Its page says it is entered, with Cheer (enteredIn): the copy the CDN
    // kept, which said neither, out now.
    await forgetPages([PAGE_TAGS.model(model)]);
    // An entry is a public act: a founding builder's number while one of
    // the first 100 is left (api/_village.js). Said in the answer only when
    // the server knows this entry is what gave it (challengedoor: told at
    // the moment they enter, and nothing the server did not count).
    const founder = await founderEarned(who);
    return response.status(201).json({ entered: true, challenge: n(said.challenge), title: String(said.title), way,
      label: WAYS[way], ...(founder ? { founder } : {}) });
  }
  if (said?.refused === "rules") {
    const broken = brokenSaid(said.check);
    return response.status(422).json({ error: `It does not keep this challenge's rules. ${broken.map((one) => one.said).join(" ")}`,
      refused: "rules", broken, check: checkSaid(said.check) });
  }
  const [status, words] = ENTER_SAID[said?.refused] || [409, "It cannot enter just now."];
  return response.status(status).json({ error: words, refused: said?.refused ?? null });
}

/// POST ?op=withdraw {model}.
export async function withdraw(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const who = await caller(request);
  const model = String(body(request).model || "");
  if (!ID.test(model)) throw new Unacceptable("name a model by its link's id");
  const gone = await db("rpc/challenge_withdraw", { method: "POST", body: { account: who.account, model_id: model } });
  if (gone !== true) return response.status(404).json({ error: "It is not in a challenge that is open." });
  await forgetPages([PAGE_TAGS.model(model)]);
  return response.status(200).json({ model, withdrawn: true });
}

/// POST ?op=vote {challenge, model}.
export async function vote(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const who = await caller(request);
  const given = body(request);
  const model = String(given.model || "");
  const id = Number(given.challenge);
  if (!ID.test(model)) throw new Unacceptable("name a model by its link's id");
  if (!Number.isInteger(id) || id < 1) throw new Unacceptable("name the challenge by its number");
  const voting = { account: who.account, challenge_id: id, model_id: model, tests: who.test };
  const said = await db("rpc/challenge_vote_round", { method: "POST", body: voting }).catch((trouble) => (missing(trouble)
    ? db("rpc/challenge_vote", { method: "POST", body: voting }) : Promise.reject(trouble)));
  if (said?.voted) return response.status(200).json({ voted: true, way: said.way, model: said.model });
  const [status, words] = VOTE_SAID[said?.refused] || [409, "That vote did not count."];
  return response.status(status).json({ error: words, refused: said?.refused ?? null, ...(said?.model ? { model: said.model } : {}) });
}
