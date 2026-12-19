// Following a person, and the feed (2026-10-18, supabase/follows.sql).
// api/people.js answers the requests with these.
//
//   GET  ?op=follows&handle=X     X's counts (followers, following), and
//                                 with the session whether the caller
//                                 follows them, and may (why not, in words)
//   POST ?op=follow               (session) {handle, on}: follow X, or let
//                                 them go
//   GET  ?op=following&handle=X   whom X follows, when they chose to show
//                                 it; nobody's followers, ever
//   POST ?op=follow_choice        (session) {shows}: whether the caller's
//                                 profile shows whom they follow
//   GET  ?op=feed&before=ISO      (session) a page of the caller's feed,
//                                 newest first, each row with its words,
//                                 its link, its model's card and a photo's
//                                 picture; the first page counts as the
//                                 feed opened, which clears its count, and
//                                 says whom the caller follows
//   GET  ?op=latest               anybody: the newest models in the gallery,
//                                 the newest photos of real builds of them,
//                                 and designers to follow, by Top builds
//                                 (what the feed shows when it has nothing
//                                 of its own, docs/SOCIAL.md U9)
//
// Since supabase/notifications.sql the feed is what the people you follow
// made; what happened to your own models is Notifications, and the count
// is api/_notifications.js's. Since supabase/collection_follows.sql, also
// what was put in the collections you follow (api/_lists.js). Since
// supabase/feed_self.sql, also your own work in the gallery, said "You
// ...", marked mine, never New and never counted.
//
// Who may follow and who may be followed is the database's to say
// (follow_trouble), and its trigger says it again whatever writes: an
// account 13 or over, not taken out, following a profile shown in public,
// 60 an hour and 300 a day (may_act). Following tells the person followed
// nothing and opens no way to write to them. Who follows whom is answered
// only as counts; a list only of whom somebody chose to show.
//
// A block (supabase/block.sql, api/_blocks.js) ends every follow between
// two people, both ways, and neither may follow the other while it stands:
// the person who blocked is told so (you_block, and why_not), the person
// blocked only that the profile can't be followed, once they ask; what the
// people blocked made, and their models in collections followed, leave the
// feed of whoever blocked them.
//
// Until follows.sql is applied its functions are not there (404): a
// profile shows no counts and no Follow, the feed says it is not open yet,
// and the count is nothing. Everything else works as before.

import { bearer, verify } from "./_auth.js";
import { db } from "./_db.js";
import { withFaces } from "./_faces.js";
import { SCORE, TESTS_CACHE, Unacceptable, cardOf, inLanguage, siteWords, testsAsked } from "./_directory.js";
import { HOUSE_HANDLE, photoUrls, say } from "./_card.js";
import { photosWhere } from "./_builds.js";
import { shownPublicly } from "./_trust.js";
import { WORDS as BLOCK_WORDS, blockedHandles, blockedModels, refuseFor, rowsWithout, standingWith, withoutBlocked }
  from "./_blocks.js";

const HANDLE = /^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$/;
const ID = /^[A-Za-z0-9]{10}$/;
const NOT_THERE = /: 404$/;
// Kept briefly by the CDN, as the gallery's list is.
const SHARED_CACHE = "public, max-age=0, s-maxage=30, stale-while-revalidate=30";
export const NOT_YET = "Following and the feed are not open on Brickworks yet.";
// The rows of a page of the feed.
const FEED_PAGE = 30;

// What a refusal from follows.sql says, and its status.
export const WORDS = {
  sign_in: [401, "Sign in to follow people: we email you a code, no password."],
  nobody: [404, "Nobody here has that handle."],
  yourself: [409, "That is you."],
  barred: [403, "Brickworks took this account out of the gallery, so it cannot follow anybody."],
  ask_first: [422, "Brickworks asks everyone one question first. Sign in again, in the app or on "
    + "brickworks.diy, to answer it, then follow."],
  under_13: [422, "Following people is for people 13 and over, because a follow is counted in public. "
    + "Building, your models and sharing by link are all yours."],
  limit: [429, "That is a lot of following in a short time: try again in an hour."],
};

function refused(code) {
  const [status, words] = WORDS[code] || [400, "That could not be done."];
  return new Unacceptable(words, status);
}

/// An rpc of follows.sql, or [missing]'s answer when the file is not applied.
async function call(name, body, missing) {
  try {
    return await db(`rpc/${name}`, { method: "POST", body });
  } catch (trouble) {
    if (NOT_THERE.test(String(trouble?.message || "")) && missing !== undefined) return missing();
    throw trouble;
  }
}

const who = async (request) => (bearer(request) ? (await verify(bearer(request), request)).sub : null);
const handleOf = (given) => {
  const handle = String(given ?? "").trim().toLowerCase();
  return HANDLE.test(handle) && !handle.includes("--") ? handle : "";
};

// ---------------------------------------------------------------------------
// Pure: what a feed row says, and where it goes.

const quoted = (text, most) => {
  const line = String(text ?? "").replace(/[\u0000-\u001f\u007f]+/g, " ").replace(/\s+/g, " ").trim();
  return line.length > most ? `${line.slice(0, most - 1)}…` : line;
};

/// A feed row as a person reads it, the same on the page and in the email:
/// {kind, at, who, did, name, said, link, by, line}. [who] is the name of
/// whoever did it (or "A builder", with no profile); [did] what, up to the
/// model's name; [after] the rest of the line, if any (only a challenge's,
/// which no email tells of); [list] the collection it was put in, {id,
/// name, link} (only a collection's, which no email tells of either);
/// [said] their words, if any; [link] the thing itself. [line] is the
/// whole of it as the page says it, in the language it is asked in
/// (feed's ?lang=, web/card.js say): {who}, {name} and {list} where their
/// links go, {of} and {title} where the model remixed and the challenge
/// are named, each in quotes (web/feed.js), the rest said here.
export function feedSaid(row, origin = "") {
  const said = othersSaid(row, origin);
  return row.mine === true ? { ...said, mine: true, line: ownLine(row) || said.line } : said;
}

/// A row of the reader's own work (supabase/feed_self.sql own_rows, marked
/// mine) as the page says it: "You ...", with {name}, {title} and {n} as
/// the others' lines have them. A model listed without their name says
/// where it is not, as the studio's Share says before it is listed.
function ownLine(row) {
  const n = (said, values) => said.replace(/\{n\}/g, String(values.n));
  if (row.kind === "model" && row.wip === true) return say("You shared work in progress: {name}");
  if (row.kind === "model") {
    return row.credited === false ? say("You listed {name} without your name: it is not on your profile or in your followers’ feeds")
      : say("You shared a new model {name}");
  }
  if (row.kind === "version" && row.finished === true) {
    return n(say("You finished {name}: version {n} is the finished one"), { n: Number(row.version) });
  }
  if (row.kind === "version" && row.wip === true) return n(say("You shared progress on {name}: version {n}"), { n: Number(row.version) });
  if (row.kind === "version") return n(say("You shared version {n} of {name}"), { n: Number(row.version) });
  if (row.kind === "photo") return say("You posted a photo of your build of {name}");
  if (row.kind === "challenge") {
    return row.way === "assistant" ? say("You entered {name} in the challenge {title}, built with the assistant")
      : say("You entered {name} in the challenge {title}, built by hand");
  }
  return null;
}

function othersSaid(row, origin) {
  const name = quoted(row.name || say("a model"), 80);
  const by = row.by && row.by.handle ? { handle: row.by.handle, name: quoted(row.by.name, 40),
    url: `${origin}/u/${row.by.handle}` } : null;
  const base = { kind: row.kind, at: row.at, who: by ? by.name : say("A builder"), by, name, said: "" };
  const line = (said, values = {}) => said.replace(/\{(n|step)\}/g, (all, key) => (key in values ? String(values[key]) : all));
  // Work in progress (supabase/wip.sql follow_rows: wip, finished): its
  // first version shared while still building, each one after, and the
  // version that finished it, whether published so or marked on its page.
  if (row.kind === "model" && row.wip === true) {
    return { ...base, did: "shared work in progress:", wip: true, link: `${origin}/m/${row.model}`,
      line: say("{who} shared work in progress: {name}") };
  }
  if (row.kind === "version" && row.finished === true) {
    return { ...base, did: `finished, as version ${Number(row.version)}:`, finished: true,
      said: row.later ? "" : quoted(row.note, 280), link: `${origin}/m/${row.model}/v/${Number(row.version)}`,
      line: line(say("{who} finished {name}: version {n} is the finished one"), { n: Number(row.version) }) };
  }
  if (row.kind === "version" && row.wip === true) {
    return { ...base, did: `shared progress, version ${Number(row.version)}, on`, wip: true, said: quoted(row.note, 280),
      link: `${origin}/m/${row.model}/v/${Number(row.version)}`,
      line: line(say("{who} shared progress on {name}: version {n}"), { n: Number(row.version) }) };
  }
  if (row.kind === "model") {
    return { ...base, did: "shared a new model", link: `${origin}/m/${row.model}`, line: say("{who} shared a new model {name}") };
  }
  if (row.kind === "version") {
    return { ...base, did: `shared version ${Number(row.version)} of`, said: quoted(row.note, 280),
      link: `${origin}/m/${row.model}/v/${Number(row.version)}`,
      line: line(say("{who} shared version {n} of {name}"), { n: Number(row.version) }) };
  }
  if (row.kind === "photo") {
    return { ...base, did: row.yours ? "posted a photo of their build of your model" : "posted a photo of their build of",
      said: quoted(row.words, 140), link: `${origin}/m/${row.model}#photo-${row.photo}`,
      line: row.yours ? say("{who} posted a photo of their build of your model {name}") : say("{who} posted a photo of their build of {name}") };
  }
  if (row.kind === "comment") {
    const where = row.step ? `step ${Number(row.step)} of your model` : "your model";
    return { ...base, did: `commented on ${where}`, said: quoted(row.said, 240),
      link: `${origin}/m/${row.model}#comment-${row.comment}`,
      line: row.step ? line(say("{who} commented on step {step} of your model {name}"), { step: Number(row.step) })
        : say("{who} commented on your model {name}") };
  }
  if (row.kind === "remix") {
    const of = quoted(row.of_name || say("a model"), 80);
    return { ...base, did: `remixed your model “${of}” as`, of, link: `${origin}/m/${row.model}`,
      line: say("{who} remixed your model {of} as {name}") };
  }
  // A model put in a collection the reader follows (supabase/collection_follows.sql):
  // whose collection, and which, a link of its own.
  if (row.kind === "collection") {
    return { ...base, did: "added", link: `${origin}/m/${row.model}`, line: say("{who} added {name} to their list {list}"),
      list: { id: String(row.collection || ""), name: quoted(row.list_name || say("a list"), 80), link: `${origin}/c/${row.collection}` } };
  }
  if (row.kind === "challenge") {
    const title = quoted(row.title || say("this month’s challenge"), 80);
    return { ...base, did: "entered",
      after: `in the challenge “${title}”, built ${row.way === "assistant" ? "with the assistant" : "by hand"}`, title,
      link: `${origin}/m/${row.model}`, line: row.way === "assistant" ? say("{who} entered {name} in the challenge {title}, built "
        + "with the assistant") : say("{who} entered {name} in the challenge {title}, built by hand") };
  }
  return { ...base, did: "did something with", link: `${origin}/m/${row.model}`, line: say("{who} did something with {name}") };
}

// ---------------------------------------------------------------------------
// Following.

/// [handle]'s follows as [asker] sees them: {ready, followers, following,
/// shows, you_follow, mine, may, why_not}, or null for nobody shown.
export async function followsOf(handle, asker = null, { blocks = true } = {}) {
  const [state, block] = await Promise.all([
    call("follow_state", { asker, wanted: handle }, () => ({ missing: true })),
    // [blocks] false: the caller left out whoever a block stands between.
    asker && blocks ? standingWith(asker, handle) : null,
  ]);
  if (state && state.missing) return { ready: false, followers: 0, following: 0, shows: false, you_follow: false,
    mine: false, may: false, why_not: NOT_YET };
  return state ? blockSaid(stateSaid(state), block) : null;
}

/// [said] as the asker stands with them: you_block when the asker blocked
/// them, and Follow not theirs to press, with why. Said only to the person
/// who blocked; the person blocked is answered as anybody, and refused in
/// neutral words only when they press Follow (follow).
function blockSaid(said, block) {
  return block === "blocked" ? { ...said, you_block: true, you_follow: false, may: false, why_not: BLOCK_WORDS.you_follow[1] }
    : { ...said, you_block: false };
}

/// follow_state's answer, as the pages are given it.
function stateSaid(state) {
  const trouble = state.trouble || null;
  return { ready: true, followers: Number(state.followers) || 0, following: Number(state.following) || 0,
    shows: state.shows === true, you_follow: state.you_follow === true, mine: state.mine === true,
    may: !trouble, why_not: trouble ? WORDS[trouble]?.[1] || "" : "" };
}

/// Whom [handle] follows, when they chose to show it: [{handle, name}];
/// empty otherwise, or before the file is applied.
export async function followingOf(handle) {
  const said = await call("follow_list", { wanted: handle }, () => null);
  return said && said.shows === true && Array.isArray(said.people) ? said.people : [];
}

export async function getFollows(request, response) {
  const asker = await who(request);
  response.setHeader("Cache-Control", "private, no-store");
  const handle = handleOf(request.query?.handle);
  if (!handle) throw refused("nobody");
  const state = await followsOf(handle, asker);
  if (!state) throw refused("nobody");
  return response.status(200).json({ handle, ...state, signed_in: Boolean(asker) });
}

export async function follow(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const asker = await who(request);
  if (!asker) throw refused("sign_in");
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const handle = handleOf(body.handle);
  if (!handle) throw refused("nobody");
  if (typeof body.on !== "boolean") throw new Unacceptable("say on: true or on: false");
  // Neither of two people one of whom blocked the other follows the other.
  const block = body.on ? await standingWith(asker, handle) : null;
  refuseFor(block, "follow");
  const said = await call("follow_person", { account: asker, wanted: handle, following: body.on },
    () => ({ missing: true }));
  if (said && said.missing) throw new Unacceptable(NOT_YET, 503);
  if (!said || said.refused) throw refused(said?.refused || "nobody");
  return response.status(200).json({ handle, ...blockSaid(stateSaid(said), null), signed_in: true });
}

/// Whom [account] follows, for them alone and whatever they chose to show:
/// [{handle, name}], the newest first; null before supabase/account.sql.
async function followingMine(account) {
  const said = await call("follow_list_mine", { account }, () => null);
  return Array.isArray(said) ? said : null;
}

/// ?op=following&handle=X: whom X follows, when they show it. With no
/// handle and a sign-in: whom you follow, for you alone (your account
/// page), never kept by the CDN.
export async function getFollowing(request, response) {
  const handle = handleOf(request.query?.handle);
  if (!handle && !request.query?.handle) {
    response.setHeader("Cache-Control", "private, no-store");
    const asker = await who(request);
    if (!asker) throw refused("sign_in");
    // Before account.sql: not the list, only that it is not there yet
    // (ready: false), and the page says how many from follow_state.
    const mine = await followingMine(asker);
    return response.status(200).json(await withFaces({ mine: true, ready: mine !== null, following: mine || [] }));
  }
  response.setHeader("Cache-Control", "public, max-age=0, s-maxage=30, stale-while-revalidate=30");
  if (!handle) throw refused("nobody");
  return response.status(200).json(await withFaces({ handle, following: await followingOf(handle) }));
}

export async function followChoice(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const asker = await who(request);
  if (!asker) throw refused("sign_in");
  const given = request.body?.shows;
  if (given !== undefined && typeof given !== "boolean") throw new Unacceptable("say shows: true or shows: false");
  const said = await call("follow_choice", { account: asker, shows: given ?? null }, () => ({ missing: true }));
  if (said && said.missing) throw new Unacceptable(NOT_YET, 503);
  return response.status(200).json({ shows_follows: said?.shows_follows === true });
}

/// What the caller chose of follows, for /profile: {ready, shows_follows}.
export async function followChoiceOf(account) {
  const said = await call("follow_choice", { account, shows: null }, () => ({ missing: true }));
  return { ready: !said?.missing, shows_follows: said?.shows_follows === true };
}

// ---------------------------------------------------------------------------
// The feed.

export async function feed(request, response, { origin }) {
  response.setHeader("Cache-Control", "private, no-store");
  // Each row's line in the language the page asks in (?lang=).
  const lang = String(request.query?.lang || "en");
  const asker = await who(request);
  if (!asker) throw new Unacceptable("Sign in to see your feed: we email you a code, no password.", 401);
  const given = request.query?.before;
  let before = null;
  if (given !== undefined && given !== "") {
    // As the row gave it, to the microsecond: made a millisecond's time, a
    // row in the same millisecond as the last one shown would be skipped.
    before = String(given);
    if (!/^[0-9][0-9T:.+\-Z ]{9,39}$/.test(before) || !Number.isFinite(Date.parse(before))) {
      throw new Unacceptable("before is a time, as a row of the feed gives it");
    }
  }
  // The first page is the feed opened: the count clears. What the people
  // you follow made (supabase/notifications.sql follow_page); before that
  // file, the feed of before, with your models' news in it too.
  const asked = { viewer: asker, before, size: FEED_PAGE, mark: before === null };
  // And the caller's own work beside it (supabase/feed_self.sql own_page):
  // a build they listed is in their feed at once, as on any social site,
  // where its absence read as "it didn't work" (sitewalk3). Nothing before
  // the file is applied.
  const [page, own] = await Promise.all([
    call("follow_page", asked, () => call("feed_of", asked, () => ({ missing: true }))),
    call("own_page", { viewer: asker, before, size: FEED_PAGE }, () => null).catch(() => null),
  ]);
  if (page && page.missing) return response.status(200).json({ ready: false, rows: [], more: false, seen_at: null });
  const seen = page?.seen_at ? Date.parse(page.seen_at) : null;
  const together = withOwn(page, own, FEED_PAGE);
  // Nothing by somebody they blocked, nor a model of theirs put in a
  // collection the caller follows (api/_blocks.js).
  const rowsRead = together.rows;
  const handles = await blockedHandles(asker);
  const gone = handles.size ? await blockedModels(asker, rowsRead.map((row) => row.model)) : new Set();
  const found = rowsWithout(rowsRead, handles, gone);
  // What each row shows (docs/SOCIAL.md U9): its model's card, a photo's
  // picture; and, with the first page, whom the caller follows, so the page
  // knows a feed empty for want of anybody followed and leaves them out of
  // the designers it suggests.
  const [cards, photos, following, followed] = await Promise.all([
    cardsOf(found.map((row) => row.model), origin),
    photosOf(found.filter((row) => row.kind === "photo").map((row) => row.photo), origin),
    before === null ? followingMine(asker) : null,
    // When each follow began (supabase/feed_new_rows.sql), null before it.
    call("feed_followed_at", { viewer: asker }, () => null).catch(() => null),
  ]);
  const rows = inLanguage(lang, siteWords(lang), () => found.map((row) => ({ ...feedSaid(row, origin), model: row.model,
    new: isNew(row, seen, followed), card: cards.get(row.model) || null,
    ...(row.kind === "photo" ? { photo: photos.get(row.photo) || null } : {}) })));
  return response.status(200).json({ ready: true, rows: await withFaces(rows), more: together.more, seen_at: page?.seen_at ?? null,
    // Whether New is reckoned from each follow too, or (before the file)
    // from the last look alone.
    since_follows: Boolean(followed),
    ...(before === null ? { following: following ? following.map((one) => one.handle) : null } : {}) });
}

/// Whether a feed row is New: it came after the feed was last opened
/// ([seen], ms; null never opened) and after the follow that brought it
/// ([followed], feed_followed_at's answer, or null before
/// supabase/feed_new_rows.sql), as feed_new_count counts it: a collection's
/// row by when the collection was followed, any other by when its maker
/// was. A new follow's backlog is in the feed to read and none of it is
/// new: a new account that followed the house saw its day-old versions
/// marked New (walk256, W7). A row no follow brought is new by the look
/// alone. Pure.
export function isNew(row, seen, followed) {
  // Your own work is never New to you, nor counted (feed_new_count).
  if (row?.mine === true) return false;
  const at = Date.parse(row?.at);
  if (seen !== null && !(at > seen)) return false;
  const began = row?.kind === "collection" ? followed?.collections?.[String(row.collection || "")]
    : followed?.people?.[String(row?.by?.handle || "")];
  const since = began ? Date.parse(began) : NaN;
  return !Number.isFinite(since) || at > since;
}

/// A row's time to the microsecond, as Postgres gives it ("...:22.646853+00:00"):
/// Date.parse keeps only the milliseconds, and two rows a microsecond
/// apart would sort as one.
function microsOf(at) {
  const ms = Date.parse(String(at || ""));
  if (!Number.isFinite(ms)) return -Infinity;
  const finer = /\.\d{3}(\d{1,3})/.exec(String(at))?.[1] || "";
  return ms * 1000 + Number(finer.padEnd(3, "0"));
}

/// A page of the feed from follow_page's [theirs] and own_page's [own]
/// (either {rows, more}, own null before supabase/feed_self.sql): the
/// newest [size] of the two together, newest first, and whether there is
/// more. What one page leaves out is older than all it shows, so the next
/// page, asked before its last row, has it. Pure.
export function withOwn(theirs, own, size = FEED_PAGE) {
  const all = [...(theirs?.rows || []), ...(own?.rows || [])].sort((a, b) => microsOf(b.at) - microsOf(a.at));
  return { rows: all.slice(0, size), more: all.length > size || theirs?.more === true || own?.more === true };
}

/// The cards of the models [ids], as the gallery gives them: id -> card.
/// directory_card read as a column of shared_models (PostgREST takes a
/// function of the row as one), so a feed's card is the gallery's to the
/// letter. Only models still up.
async function cardsOf(ids, origin) {
  const wanted = [...new Set(ids.map(String))].filter((id) => ID.test(id));
  if (!wanted.length) return new Map();
  const rows = await db(`shared_models?id=in.(${wanted.join(",")})&published=is.true&barred=is.false&select=card:directory_card`);
  return new Map(rows.filter((row) => row.card && row.card.id).map((row) => [row.card.id, cardOf(origin, row.card)]));
}

/// The pictures of the photos [ids] a feed has rows of (follow_rows shows
/// only what may be shown): id -> {id, url, width, height}.
async function photosOf(ids, origin) {
  const wanted = [...new Set(ids.map(String))].filter((id) => ID.test(id));
  if (!wanted.length) return new Map();
  const rows = await db(`build_photos?id=in.(${wanted.join(",")})&select=id,width,height`);
  return new Map(rows.map((row) => [row.id, { id: row.id, ...photoUrls(origin, row.id),
    width: Number(row.width) || null, height: Number(row.height) || null }]));
}

// ---------------------------------------------------------------------------
// Latest on Brickworks: the feed for somebody signed out, following nobody,
// or followed people who made nothing in 90 days (docs/SOCIAL.md U9, D12).

/// How many of each it shows: models, photos, designers.
export const LATEST = { models: 8, photos: 6, designers: 8 };
// How many of Top builds' first models the designers are read from: the
// list's one page, its most.
const TOP_READ = 49;

/// Designers to follow, from the cards of Top builds' list: each credited
/// designer whose profile is shown in public (a card's by, which only such
/// a one has: D1), most first by what their models earned as Top builds
/// weighs it (a build finished, a remix, the Tested mark), then by builds,
/// then the newest listed. Each: {handle, name, score, builds, models:
/// [{id, name}], their best first}. Never the house's own account
/// (HOUSE_HANDLE): its models are LDraw's sets and the site's seeds, and
/// listed as a builder it was half of every list (uxaudit16 #4). Pure.
export function designersFrom(cards, most = LATEST.designers) {
  const by = new Map();
  for (const card of cards) {
    const handle = String(card?.by?.handle || "");
    if (!HANDLE.test(handle) || handle === HOUSE_HANDLE) continue;
    const one = by.get(handle) || { handle, name: quoted(card.by.name || handle, 40), score: 0, builds: 0, newest: 0, models: [] };
    const builds = Number(card.builds) || 0;
    one.score += builds * SCORE.builds + (Number(card.remixes) || 0) * SCORE.remixes + (card.tested === true ? SCORE.tested : 0);
    one.builds += builds;
    one.newest = Math.max(one.newest, Date.parse(card.listed_at || "") || 0);
    one.models.push({ id: String(card.id), name: quoted(card.name, 80) });
    by.set(handle, one);
  }
  return [...by.values()].sort((a, b) => b.score - a.score || b.builds - a.builds || b.newest - a.newest)
    .slice(0, most).map(({ newest, ...one }) => one);
}

/// The gallery's list asked [query]: gallery_models, or directory_models
/// before supabase/gallery_tabs.sql.
const listed = (query) => call("gallery_models", { query }, () => db("rpc/directory_models", { method: "POST", body: { query } }));

/// The newest photos of real builds of models in the gallery, of builders
/// shown in public, at most [most]: as a profile's builds give them.
async function newestPhotos(origin, tests, most) {
  const photos = await photosWhere("hidden_at=is.null", shownPublicly, { limit: most * 2 });
  const ids = [...new Set(photos.map((one) => one.model))].filter((id) => ID.test(String(id)));
  const models = ids.length ? await db(`shared_models?id=in.(${ids.join(",")})&published=is.true&listed=is.true`
    + "&barred=is.false&select=id,name,test") : [];
  const names = new Map(models.filter((one) => tests || !one.test).map((one) => [one.id, one.name]));
  return photos.filter((one) => names.has(one.model)).slice(0, most).map((one) => ({ id: one.id, model: one.model,
    model_name: quoted(names.get(one.model), 80), words: one.words ? quoted(one.words, 140) : null,
    width: Number(one.width) || null, height: Number(one.height) || null, at: one.at,
    by: one.by ? { handle: one.by.handle, name: quoted(one.by.name, 40) } : null,
    ...photoUrls(origin, one.id), page: `${origin}/m/${one.model}#photo-${one.id}` }));
}

/// ?op=latest: {models, photos, designers}, the same for everybody, so
/// kept by the CDN; asked with tests=1 (a probe), test models too, never
/// kept. Asked with mine=1 and a session (the feed's rail and First steps),
/// without what the people they blocked made or photographed, nor photos of
/// those people's models (api/_blocks.js), and never kept: a URL of its own,
/// so no answer kept for everybody is given in its place, nor one person's
/// to another.
export async function latest(request, response, { origin }) {
  const tests = testsAsked(request.query || {});
  const flag = tests ? { tests: true } : {};
  const mine = ["1", "true"].includes(String(request.query?.mine ?? "").toLowerCase());
  const asker = mine ? await who(request).catch(() => null) : null;
  const handles = asker ? await blockedHandles(asker) : new Set();
  // Read twice as many when some may be left out, so the rail stays full.
  const more = handles.size ? 2 : 1;
  const [newest, top, photos] = await Promise.all([
    listed({ sort: "newest", size: LATEST.models * more, skip: 0, ...flag }),
    listed({ sort: "top", size: TOP_READ, skip: 0, ...flag }),
    newestPhotos(origin, tests, LATEST.photos * more),
  ]);
  const gone = handles.size ? await blockedModels(asker, [...(newest || []), ...(top || []), ...photos.map((one) => ({ id: one.model }))]
    .map((one) => one.id)) : new Set();
  const cards = (rows) => withoutBlocked((rows || []).map((row) => cardOf(origin, row)), gone, handles);
  response.setHeader("Cache-Control", mine ? "private, no-store" : tests ? TESTS_CACHE : SHARED_CACHE);
  return response.status(200).json(await withFaces({ models: cards(newest).slice(0, LATEST.models),
    photos: rowsWithout(photos, handles, gone).slice(0, LATEST.photos), designers: designersFrom(cards(top)) }));
}
