// Comments on a shared model, and on one step of it (2026-10-18,
// supabase/comments.sql). api/people.js answers the requests with these.
//
//   GET  ?op=comments&id=X&v=N    the comments on model X, oldest first,
//                                 each saying its step and version as it
//                                 is shown on version N (the newest when
//                                 none is asked), the comment it answers
//                                 (parent: a reply, 2026-10-22), and what
//                                 the caller may do (with a session:
//                                 whether they may write, and why not in
//                                 words); replies: true once replies.sql
//                                 is applied
//   POST ?op=comment              (session) {model, version, step?, body}:
//                                 a comment on the model, or on that step
//                                 of that version
//   POST ?op=reply                (session) {id, body}: a reply to comment
//                                 id, on its step and version; to a reply,
//                                 in its thread (supabase/replies.sql)
//   POST ?op=pin                  (session) {model, version, step?, body,
//                                 part: {part, colour, at}}: a comment on a
//                                 part of that version (partpins,
//                                 supabase/comment_pins.sql), the part
//                                 found in the version's own file by its
//                                 number, colour and place (at, LDraw's
//                                 coordinates), which keeps it as a pin
//   POST ?op=pin_resolve          (session) {id, resolved}: the model's
//                                 owner done with a pin, or not
//   POST ?op=comment_change       (session) {id, what, body?}: its author
//                                 edits it (edit, with body) or removes it
//                                 (remove); the model's owner hides it or
//                                 shows it again (hide, show)
//   POST ?op=comments_open&id=X   (session) {open}: its owner turns
//                                 comments on model X on or off
//   POST ?op=mail                 (session) {comments, models, versions,
//                                 photos, remixes}, any of them: whether to
//                                 email the caller, at most once a day, of
//                                 new comments on their models and of their
//                                 feed's rows of each kind (supabase/
//                                 follows.sql). Each off until they say
//                                 (/profile)
//
// Who may write is the database's to say (comment_trouble), and it says
// it again whatever writes (its trigger): a signed-in account that
// answered the age question 13 or over, not taken out of the gallery, on
// a model open to comments; 10 an hour and 50 a day (may_act). What only
// this side can do is checked here first: the words a stranger may not be
// shown (api/_names.js), and the text made plain — line ends kept,
// anything else unprintable taken out. Nothing anybody wrote is ever put
// on a page as markup: the pages set it as text.
//
// A comment on a step belongs to the version it was written on. Shown on
// another version, it is on the same step there only while no version
// between changed that step or one before it (share_versions'
// first_changed, which keeps a builder's place the same way): otherwise
// it is still listed, and says which step of which version it was about,
// but is on no step of this one.
//
// Until comments.sql is applied its functions are not there (404): the
// list says there are none and comments are not open yet, and nothing
// can be written. Everything else works as before. Until replies.sql is,
// the list says replies: false and a reply is refused as not open yet.
//
// A reply is a comment, under every rule of one (the same limits count
// it); it lives under its comment and is shown only where that is.
//
// A comment or reply may name people, @their-handle (2026-10-30,
// supabase/comment_mentions.sql): read from its words here, as written or
// edited, and kept by the database for those it may name (a profile shown
// in public, 13 or over, not its writer; three a comment), who are told in
// Notifications. Each comment says whom it named (mentions: [{handle,
// name}]), which the page links; an @handle nobody was told of stays
// words. Before the file a comment names nobody, and goes as ever.
//
// A pin (2026-11-23, supabase/comment_pins.sql, partpins) is a comment on a
// part, under every rule of one; each comment says its part (pin: {part,
// colour, at, section, line, near, full}, or null) and whether its model's
// owner resolved it (resolved). Which part of the version shown it is on is
// the page's and the app's to work out, by one rule (web/card.js pinPlace),
// from that version's parts. The server keeps only what it read in the
// file: a part the page names that the version's file does not have where
// it says is refused. Before the file, the list says pins: false and a pin
// is refused as not open yet; a notification, a push and the day's email
// say "on a part" of one (pinnedAmong).
//
// A block (2026-11-19, supabase/block.sql, api/_blocks.js): the comments of
// somebody a model's owner blocked are hidden on it from everybody but
// their writer, who sees them as before; whoever you blocked, their
// comments are hidden from you on every model; a comment's replies go with
// it. Neither of two people one of whom blocked the other comments on the
// other's models, answers the other's comments, or names the other: the
// one who blocked is told why, the one blocked only that it cannot be done.

import { bearer, verify } from "./_auth.js";
import { db } from "./_db.js";
import { withFaces } from "./_faces.js";
import { Unacceptable, count } from "./_directory.js";
// Who a comment names, read as the page reads it (web/card.js).
import { mentionsIn } from "./_card.js";
import { namesTrouble } from "./_names.js";
import { feedSaid } from "./_follows.js";
import { noticeSaid } from "./_notifications.js";
import { blockedHandles, blockedModels, commentsShown, hiddenComments, refuseFor, rowsWithout, standing, unnameable }
  from "./_blocks.js";
import { PIN, pinOf, pinPart, pinTurn } from "./_card.js";
import { getFile } from "./_builds.js";
import { mailOf } from "./_mail_template.js";
import { sendMail } from "./_mail.js";
import { mailable } from "./_unlisted.js";
import { createHmac, timingSafeEqual } from "node:crypto";

export const MOST_CHARACTERS = 1000;
// How often, as comments.sql counts it (may_act): [an hour, a day].
export const LIMITS = { comment: [10, 50], edit: [20, 100], hide: [60, 300], settings: [30, 100] };
const ID = /^[A-Za-z0-9]{10}$/;
const VERSION = /^[1-9][0-9]{0,5}$/;
const NOT_THERE = /: 404$/;
const NOT_YET = "Comments are not open on Brickworks yet.";
const REPLIES_NOT_YET = "Replies are not open on Brickworks yet: add a comment of your own.";
const PINS_NOT_YET = "Comments on a part are not open on Brickworks yet: add a comment on the model.";

// What a refusal from comments.sql says, and its status.
export const WORDS = {
  sign_in: [401, "Sign in to add a comment: we email you a code, no password. Anyone can read them."],
  ask_first: [422, "Brickworks asks everyone one question first. Sign in again, in the app or on "
    + "brickworks.diy, to answer it, then add your comment."],
  under_13: [422, "Comments are for people 13 and over, so you can read them here but not add one. "
    + "Building, your models and sharing by link are all yours."],
  barred: [403, "Brickworks took this account out of the gallery, so it cannot add comments."],
  closed: [409, "Comments are off on this model."],
  no_model: [404, "There is no shared model at that link."],
  no_version: [404, "That model has no such version."],
  no_step: [400, "That version has no such step."],
  body: [400, "A comment is 1 to 1,000 characters of plain text."],
  limit: [429, "That is a lot of comments in a short time: try again in an hour."],
  no_comment: [404, "That comment is not there any more, so it cannot be answered."],
  not_yours: [403, "That comment is somebody else's."],
  not_owner: [403, "Only the model's builder can do that."],
  place: [400, "Say which part: its number, its colour and where it stands."],
  no_part: [409, "That part is not in this version of the model: press the part again."],
};

function refused(code) {
  const [status, words] = WORDS[code] || [400, "That could not be done."];
  return new Unacceptable(words, status);
}

/// An rpc of comments.sql, or [missing]'s answer when the file is not applied.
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

// ---------------------------------------------------------------------------
// Pure: what a comment says, and where it shows.

/// What somebody typed, made plain: {text}, or {trouble} in words. Line
/// ends kept (three or more made two), every other unprintable character
/// a space, runs of space one, each line's end trimmed; 1 to 1,000
/// characters as the database counts them; no word the gallery does not
/// show.
export function cleanComment(given) {
  if (typeof given !== "string") return { trouble: "A comment is text." };
  const text = given.replace(/\r\n?/g, "\n")
    .replace(/[\u0000-\u0009\u000b-\u001f\u007f​-‏‪-‮⁦-⁩]+/g, " ")
    .split("\n").map((line) => line.replace(/[  ]+/g, " ").trimEnd()).join("\n")
    .replace(/\n{3,}/g, "\n\n").trim();
  const length = [...text].length;
  if (length === 0) return { trouble: "Say something first: a comment is 1 to 1,000 characters." };
  if (length > MOST_CHARACTERS) {
    return { trouble: `A comment is at most 1,000 characters; that is ${length.toLocaleString("en-US")}.` };
  }
  const words = namesTrouble({ "Your comment": [text, "words"] });
  if (words) return { trouble: words };
  return { text };
}

/// The step of version [asked] that [comment] ({version, step}) is on, or
/// null: one on the whole model, or on a step that a version between the
/// two changed (or one before it), or that [asked] does not have.
/// [versions] are the link's, [{n, steps, first_changed}].
export function stepIn(comment, asked, versions) {
  const step = comment.step;
  if (step === null || step === undefined) return null;
  const known = new Map(versions.map((one) => [one.n, one]));
  if (comment.version !== asked) {
    const low = Math.min(comment.version, asked);
    const high = Math.max(comment.version, asked);
    for (let n = low + 1; n <= high; n += 1) {
      const one = known.get(n);
      if (!one) return null;
      if (one.first_changed !== null && one.first_changed !== undefined && one.first_changed <= step) return null;
    }
  }
  const steps = known.get(asked)?.steps;
  if (steps && step > steps) return null;
  return step;
}

/// Where it was said, in words: "on step 7 of version 2", "on version 2"
/// for the whole model, and ", an older version" after either when a newer
/// one is out.
export function saidWhere(comment, newest) {
  const where = comment.step ? `on step ${comment.step} of version ${comment.version}` : `on version ${comment.version}`;
  return comment.version < newest ? `${where}, an older version` : where;
}

/// A comment as an answer gives it, shown on version [asked].
export function commentSaid(comment, asked, newest, versions) {
  return {
    id: comment.id, version: comment.version, step: comment.step ?? null,
    on_step: stepIn(comment, asked, versions), body: comment.body, at: comment.at,
    edited_at: comment.edited_at ?? null, by: comment.by ?? null, handle: comment.handle ?? null,
    by_owner: comment.by_owner === true, mine: comment.mine === true, hidden: comment.hidden === true,
    older: comment.version < newest, said: saidWhere(comment, newest),
    parent: Number.isInteger(comment.parent) ? comment.parent : null,
    pin: pinShown(comment.pin), resolved: Boolean(comment.resolved_at) && Boolean(comment.pin),
    resolved_at: comment.pin && comment.resolved_at ? comment.resolved_at : null,
  };
}

// ---------------------------------------------------------------------------
// Pure: a comment's part.

const point = (given) => (Array.isArray(given) && given.length === 3 && given.every((v) => Number.isFinite(Number(v)))
  && given.every((v) => Math.abs(Number(v)) < 1e7) ? given.map(Number) : null);

/// A kept pin as an answer gives it, or null for none or one not read.
export function pinShown(pin) {
  if (!pin || typeof pin !== "object") return null;
  const at = point(pin.at);
  if (!at || typeof pin.part !== "string" || !Number.isFinite(Number(pin.colour))) return null;
  return { part: pin.part.slice(0, 64), colour: Number(pin.colour), at, turn: pinTurn(pin.turn),
    section: String(pin.section ?? "").slice(0, 255), line: Number.isInteger(pin.line) && pin.line >= 0 ? pin.line : 0,
    near: (Array.isArray(pin.near) ? pin.near : []).map(point).filter(Boolean).slice(0, PIN.most), full: pin.full !== false,
    with: (Array.isArray(pin.with) ? pin.with : []).filter((one) => Array.isArray(one) && typeof one[0] === "string"
      && Number.isFinite(Number(one[1]))).slice(0, 16).map((one) => [one[0].slice(0, 64), Number(one[1])]) };
}

/// The part a page says was pressed ({part, colour, at, turn?}), read at
/// this edge: {part} or {trouble} in words. Nothing of it is kept but what
/// the version's file says (pinFrom); its turn only tells apart parts of
/// one kind that stand in one place.
export function cleanPart(given) {
  if (!given || typeof given !== "object") return { trouble: WORDS.place[1] };
  const part = typeof given.part === "string" ? given.part.trim() : "";
  const colour = Number(given.colour);
  const at = point(given.at);
  if (!part || part.length > 64 || /[\u0000-\u001f\u007f"<>\\]/.test(part) || !Number.isInteger(colour) || colour < 0
    || colour > 0x7fffffff || !at) {
    return { trouble: WORDS.place[1] };
  }
  return { part: { part, colour, at, turn: pinTurn(given.turn) } };
}

/// The pin for [given] ({part, colour, at, turn}) among [places] (placesOf,
/// a version's parts): the part of that colour standing within PIN.slack
/// of where it says, of its number (turned nearest as it says, where several
/// stand there), or (a number the page knows the part by, LDraw having
/// moved it) the one part of that colour there. Null where the file has
/// none.
export function pinFrom(places, given) {
  const want = pinPart(given.part);
  let best = -1;
  let bestOff = Infinity;
  let other = -1;
  let others = 0;
  places.forEach((one, i) => {
    if (Number(one.colour) !== given.colour) return;
    const off = Math.hypot(one.at[0] - given.at[0], one.at[1] - given.at[1], one.at[2] - given.at[2]);
    if (off > PIN.slack) return;
    if (pinPart(one.part) === want) {
      // Nearest, and of two in one place the one turned as the page says.
      const turned = given.turn && one.turn ? Math.max(...one.turn.map((v, k) => Math.abs(v - given.turn[k]))) : 0;
      if (off + turned * 10 < bestOff) [best, bestOff] = [i, off + turned * 10];
    } else {
      others += 1;
      other = i;
    }
  });
  const index = best >= 0 ? best : others === 1 ? other : -1;
  if (index < 0) return null;
  // By the number the page knows it by: the one every page and the app
  // compare (web/card.js pinPlace).
  return { ...pinOf(places, index), part: given.part };
}

// ---------------------------------------------------------------------------
// The requests.

/// The people [who]'s comment [id] names in [text], told and kept
/// (comment_mention): [{handle, name}], every one it names now. Nobody
/// before comment_mentions.sql, nor when it could not be asked: the comment
/// is kept whatever this says.
async function mention(who, id, text) {
  const named = mentionsIn(text).slice(0, 12);
  // Nobody who blocked the writer, nor whom the writer blocked, is named.
  const barred = named.length ? await unnameable(who, named) : new Set();
  const handles = named.filter((handle) => !barred.has(handle));
  if (!handles.length) return [];
  try {
    const said = await call("comment_mention", { account: who, comment_id: id, handles }, () => null);
    return Array.isArray(said?.mentioned) ? said.mentioned.map((one) => ({ handle: String(one.handle), name: String(one.name) })) : [];
  } catch (problem) {
    console.error(`comments: mentions: ${String(problem?.message || problem).slice(0, 160)}`);
    return [];
  }
}

/// Whom each of [comments] named, on each as [mentions] (only those that
/// name somebody, and only when one has an @ in it). When it could not be
/// asked, the comments go without: their words are all there.
async function withMentions(comments) {
  const asked = comments.filter((one) => String(one.body || "").includes("@")).map((one) => one.id);
  if (!asked.length) return comments;
  let rows = [];
  try {
    rows = await call("comment_mentions_of", { comment_ids: asked }, () => []);
  } catch (problem) {
    console.error(`comments: mentions of: ${String(problem?.message || problem).slice(0, 160)}`);
  }
  const named = new Map();
  for (const row of Array.isArray(rows) ? rows : []) {
    named.set(Number(row.comment), [...(named.get(Number(row.comment)) || []), { handle: row.handle, name: row.name }]);
  }
  return comments.map((one) => (named.has(one.id) ? { ...one, mentions: named.get(one.id) } : one));
}

/// The link's versions as comments need them: [{n, steps, first_changed}],
/// newest first. A link with none is its version 1.
export async function versionsOf(id) {
  const rows = await db(`share_versions?model=eq.${id}&select=n,steps,first_changed&order=n.desc&limit=100`);
  return rows.length ? rows.map((one) => ({ n: one.n, steps: one.steps ?? null, first_changed: one.first_changed ?? null }))
    : [{ n: 1, steps: null, first_changed: null }];
}

/// What [who] may do on [id]: {signed_in, may_write, why_not, owner}.
async function youOn(id, who, owner) {
  if (!who) return { signed_in: false, may_write: false, why_not: WORDS.sign_in[1], owner: false };
  const [trouble, block] = await Promise.all([call("comment_trouble", { account: who, model_id: id }, () => "not_yet"),
    owner ? null : standing(who, { model: id })]);
  if (trouble === "not_yet") return { signed_in: true, may_write: false, why_not: NOT_YET, owner };
  if (!trouble && block) {
    try {
      refuseFor(block, "comment");
    } catch (refusal) {
      return { signed_in: true, may_write: false, why_not: refusal.message, owner };
    }
  }
  return { signed_in: true, may_write: !trouble, why_not: trouble ? WORDS[trouble]?.[1] || "" : "", owner };
}

export async function listComments(request, response) {
  const who = bearer(request) ? await account(request) : null;
  response.setHeader("Cache-Control", who ? "private, no-store" : "no-store");
  const id = String(request.query?.id || "");
  if (!ID.test(id)) throw new Unacceptable("name a link: ?id=<ten characters>");
  const given = request.query?.v;
  if (given !== undefined && given !== "" && !VERSION.test(String(given))) {
    throw new Unacceptable("v is a version's number, from 1");
  }
  const on = await call("comments_on", { model_id: id, asker: who }, () => ({ missing: true }));
  if (on && on.missing) {
    return response.status(200).json({ model: id, ready: false, open: false, pins: false, comments: [], version: 1, newest: 1,
      you: { signed_in: Boolean(who), may_write: false, why_not: NOT_YET, owner: false } });
  }
  // Said so in so many words (gone): a page the CDN kept of a model taken
  // down since goes to its notice on this alone (web/model-page.js), never
  // on any 404 on the way.
  if (!on) return response.status(404).json({ error: WORDS.no_model[1], gone: true });
  const versions = await versionsOf(id);
  const newest = versions[0].n;
  const asked = given ? Number(given) : newest;
  if (!versions.some((one) => one.n === asked)) throw refused("no_version");
  // Without those a block hides from the caller, and their threads' replies.
  const [hidden, counts] = await Promise.all([hiddenComments(id, who), countsOf(id)]);
  const comments = await withMentions(commentsShown((on.comments || []).map((one) => commentSaid(one, asked, newest, versions)), hidden));
  return response.status(200).json(await withFaces({ model: id, ready: true, version: asked, newest, open: on.open === true,
    replies: on.threads === true, pins: on.pins === true, count: comments.length, comments,
    ...(counts ? { counts } : {}), you: await youOn(id, who, on.owner === true) }));
}

/// The model's likes and builds as they are now, as its page counts them
/// (directory_model reads model_stats): the page is kept by the CDN
/// minutes (api/_directory.js PAGE_KEPT), and draws these over its own.
/// Null where they could not be read: the page keeps what it said.
async function countsOf(id) {
  try {
    const rows = await db(`model_stats?model=eq.${id}&select=likes,builds`);
    const row = rows[0] || {};
    return { likes: Number(row.likes) || 0, builds: Number(row.builds) || 0 };
  } catch {
    return null;
  }
}

/// A new comment. Its model's owner, if they asked to be emailed and no
/// email has gone to them today, is told now (sendCommentDigests); a
/// test's is a dry run, said back as told. Whoever hears of it on a device is
/// pushed it by brickworks.diy, which the database knocks on as it is written
/// (supabase/push.sql, api/_push.js): never by the deployment it was made on.
export async function addComment(request, response, { origin }) {
  response.setHeader("Cache-Control", "no-store");
  const who = await account(request);
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const id = String(body.model || "");
  if (!ID.test(id)) throw new Unacceptable("name the model: model, its link's ten characters");
  const version = body.version === undefined || body.version === null ? null : Number(body.version);
  if (!Number.isInteger(version) || version < 1 || version > 100000) {
    throw new Unacceptable("say which version it is on: version, a number from 1");
  }
  const step = body.step === undefined || body.step === null || body.step === "" ? null : Number(body.step);
  if (step !== null && (!Number.isInteger(step) || step < 1 || step > 200000)) {
    throw new Unacceptable("step is a step's number, from 1, or none for the whole model");
  }
  const { text, trouble } = cleanComment(body.body);
  if (trouble) throw new Unacceptable(trouble);
  refuseFor(await standing(who, { model: id }), "comment");
  const made = await call("add_comment", { account: who, model_id: id, at_version: version, at_step: step, said: text },
    notYet);
  if (made?.refused) throw refused(made.refused);
  const versions = await versionsOf(id);
  const comment = commentSaid(made.comment, version, versions[0].n, versions);
  const mentions = await mention(who, comment.id, text);
  if (mentions.length) comment.mentions = mentions;
  let told = { state: "none" };
  try {
    if (made.owner && made.owner !== who) {
      const sent = await sendCommentDigests({ origin, owner: made.owner });
      if (sent.digests[0]) told = { state: sent.digests[0].state, id: sent.digests[0].id };
    }
  } catch (problem) {
    // Kept, and told in the next: no reason to say the comment did not go.
    console.error(`comments: digest: ${String(problem?.message || problem).slice(0, 160)}`);
  }
  return response.status(201).json({ comment, ...(told.state === "dry" ? { told } : {}) });
}

/// A reply to a comment (supabase/replies.sql): on its comment's model,
/// version and step. The model's owner is told as of a comment
/// (sendCommentDigests); whoever is in the thread, by their notifications.
export async function addReply(request, response, { origin }) {
  response.setHeader("Cache-Control", "no-store");
  const who = await account(request);
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const id = Number(body.id);
  if (!Number.isInteger(id) || id < 1) throw new Unacceptable("name the comment it answers: id, a number");
  const { text, trouble } = cleanComment(body.body);
  if (trouble) throw new Unacceptable(trouble);
  refuseFor(await standing(who, { comment: id }), "reply");
  const made = await call("add_reply", { account: who, comment_id: id, said: text }, () => {
    throw new Unacceptable(REPLIES_NOT_YET, 503);
  });
  if (made?.refused) throw refused(made.refused);
  // As said on its own version, as a comment written there is.
  const versions = await versionsOf(made.model);
  const comment = commentSaid(made.comment, made.comment.version, versions[0].n, versions);
  const mentions = await mention(who, comment.id, text);
  if (mentions.length) comment.mentions = mentions;
  let told = { state: "none" };
  try {
    if (made.owner && made.owner !== who) {
      const sent = await sendCommentDigests({ origin, owner: made.owner });
      if (sent.digests[0]) told = { state: sent.digests[0].state, id: sent.digests[0].id };
    }
  } catch (problem) {
    console.error(`comments: digest: ${String(problem?.message || problem).slice(0, 160)}`);
  }
  return response.status(201).json({ comment, ...(told.state === "dry" ? { told } : {}) });
}

/// A version's own file, as text: [id]'s version [n] of [newest]
/// (api/share.js keeps the newest as <id>.mpd and each before it as
/// <id>.v<n>.mpd), or null where it is not there.
async function versionText(id, n, newest) {
  const file = await getFile("shared-models", n === newest ? `${id}.mpd` : `${id}.v${n}.mpd`);
  return file ? file.toString("utf8") : null;
}

// A version's parts, read once a while (a person pins a few parts of a
// version in a row): id:n:newest -> placesOf's.
const placesKept = new Map();
const PLACES_KEPT = 8;

export async function placesFor(id, n, newest) {
  const key = `${id}:${n}:${newest}`;
  if (placesKept.has(key)) return placesKept.get(key);
  const text = await versionText(id, n, newest);
  // Read only here: every other request of api/people.js starts without it.
  const { placesOf } = await import("./_parts.js");
  const places = text === null ? null : placesOf(text);
  placesKept.set(key, places);
  if (placesKept.size > PLACES_KEPT) placesKept.delete(placesKept.keys().next().value);
  return places;
}

/// A comment on a part (op=pin): as a comment (addComment), with the part
/// pressed, found in the version's file and kept as its pin.
export async function addPin(request, response, { origin }) {
  response.setHeader("Cache-Control", "no-store");
  const who = await account(request);
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const id = String(body.model || "");
  if (!ID.test(id)) throw new Unacceptable("name the model: model, its link's ten characters");
  const version = body.version === undefined || body.version === null ? null : Number(body.version);
  if (!Number.isInteger(version) || version < 1 || version > 100000) {
    throw new Unacceptable("say which version it is on: version, a number from 1");
  }
  const step = body.step === undefined || body.step === null || body.step === "" ? null : Number(body.step);
  if (step !== null && (!Number.isInteger(step) || step < 1 || step > 200000)) {
    throw new Unacceptable("step is a step's number, from 1, or none for the whole model");
  }
  const { text, trouble } = cleanComment(body.body);
  if (trouble) throw new Unacceptable(trouble);
  const { part, trouble: wrong } = cleanPart(body.part);
  if (wrong) throw new Unacceptable(wrong);
  refuseFor(await standing(who, { model: id }), "comment");
  // Who may write first, so a refusal reads no file.
  const why = await call("comment_trouble", { account: who, model_id: id }, notYet);
  if (why) throw refused(why);
  let versions = await versionsOf(id);
  if (!versions.some((one) => one.n === version)) throw refused("no_version");
  let places = await placesFor(id, version, versions[0].n);
  if (places === null) {
    // A version published since: its file was the newest's.
    versions = await versionsOf(id);
    places = versions.some((one) => one.n === version) ? await placesFor(id, version, versions[0].n) : null;
  }
  if (places === null) throw refused("no_version");
  const pin = pinFrom(places, part);
  if (!pin) throw refused("no_part");
  const made = await call("add_pin", { account: who, model_id: id, at_version: version, at_step: step, said: text,
    place: pin }, () => {
    throw new Unacceptable(PINS_NOT_YET, 503);
  });
  if (made?.refused) throw refused(made.refused);
  const comment = commentSaid(made.comment, version, versions[0].n, versions);
  const mentions = await mention(who, comment.id, text);
  if (mentions.length) comment.mentions = mentions;
  let told = { state: "none" };
  try {
    if (made.owner && made.owner !== who) {
      const sent = await sendCommentDigests({ origin, owner: made.owner });
      if (sent.digests[0]) told = { state: sent.digests[0].state, id: sent.digests[0].id };
    }
  } catch (problem) {
    console.error(`comments: digest: ${String(problem?.message || problem).slice(0, 160)}`);
  }
  return response.status(201).json({ comment, ...(told.state === "dry" ? { told } : {}) });
}

/// The model's owner done with a pin (resolved true), or not (false).
export async function resolvePin(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const who = await account(request);
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const id = Number(body.id);
  if (!Number.isInteger(id) || id < 1) throw new Unacceptable("name the comment: id, a number");
  if (typeof body.resolved !== "boolean") throw new Unacceptable("say resolved: true or resolved: false");
  const done = await call("resolve_pin", { account: who, comment_id: id, done: body.resolved }, () => {
    throw new Unacceptable(PINS_NOT_YET, 503);
  });
  if (done?.refused) throw refused(done.refused);
  const one = done.comment;
  return response.status(200).json({ comment: commentSaid(one, one.version, one.version,
    [{ n: one.version, steps: null, first_changed: null }]) });
}

/// Which of [rows] (each with its comment's id at [key]) are pins: each
/// such row marked pinned, in place; [rows] as they were when that cannot
/// be asked (before comment_pins.sql, or the database not answering).
export async function pinnedAmong(rows, key = "comment") {
  const ids = [...new Set((Array.isArray(rows) ? rows : []).map((row) => Number(row?.[key]))
    .filter((n) => Number.isInteger(n) && n > 0))];
  if (!ids.length) return rows;
  let pins = [];
  try {
    pins = await call("comment_pins_of", { comment_ids: ids.slice(0, 1000) }, () => []);
  } catch (problem) {
    console.error(`comments: pins of: ${String(problem?.message || problem).slice(0, 160)}`);
  }
  const pinned = new Set((Array.isArray(pins) ? pins : []).map((one) => Number(one?.comment)));
  for (const row of rows) if (row && pinned.has(Number(row[key]))) row.pinned = true;
  return rows;
}

export async function changeComment(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const who = await account(request);
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const id = Number(body.id);
  if (!Number.isInteger(id) || id < 1) throw new Unacceptable("name the comment: id, a number");
  const what = String(body.what || "");
  if (!["edit", "remove", "hide", "show"].includes(what)) throw new Unacceptable("what is edit, remove, hide or show");
  let text = null;
  if (what === "edit") {
    const clean = cleanComment(body.body);
    if (clean.trouble) throw new Unacceptable(clean.trouble);
    text = clean.text;
  }
  const changed = await call("change_comment", { account: who, comment_id: id, what, said: text }, notYet);
  if (changed?.refused) throw refused(changed.refused);
  // As said on its own version: a page that shows it on another asks the
  // list again.
  const one = changed.comment;
  const comment = commentSaid(one, one.version, one.version, [{ n: one.version, steps: null, first_changed: null }]);
  // An edit names whoever it adds (at most three a comment, ever); the
  // page links only those its words still name.
  const mentions = what === "edit" ? await mention(who, comment.id, text) : (await withMentions([comment]))[0].mentions || [];
  if (mentions.length) comment.mentions = mentions;
  return response.status(200).json({ removed: changed.removed === true, comment });
}

export async function setCommentsOpen(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const who = await account(request);
  const id = String(request.query?.id || "");
  if (!ID.test(id)) throw new Unacceptable("name a link: ?id=<ten characters>");
  const open = request.body?.open;
  if (typeof open !== "boolean") throw new Unacceptable("say open: true or open: false");
  const set = await call("set_comments", { account: who, model_id: id, open }, notYet);
  if (set?.refused) throw refused(set.refused);
  return response.status(200).json({ id, open: set.open === true });
}

/// The kinds the daily email can tell of: comments on the caller's models
/// (comments.sql), and since follows.sql the feed's (api/_follows.js).
export const MAIL_KINDS = ["comments", "models", "versions", "photos", "remixes"];

/// What the caller wants emailed: {comments, models, versions, photos,
/// remixes, ready, kinds}. All off until they say. [chosen] ({kind: true or
/// false}) is kept first. Before follows.sql only comments can be chosen
/// (kinds false), and before comments.sql nothing (ready false).
export async function mailChoice(who, chosen = null) {
  const asked = chosen && Object.keys(chosen).length ? chosen : null;
  const kinds = await call("mail_kinds", { account: who, chosen: asked }, () => null);
  if (kinds) return { ...Object.fromEntries(MAIL_KINDS.map((kind) => [kind, kinds[kind] === true])), ready: true, kinds: true };
  if (asked && Object.keys(asked).some((kind) => kind !== "comments")) {
    throw new Unacceptable("Email of the feed is not open on Brickworks yet.", 503);
  }
  const said = await call("mail_choice", { account: who, comments: asked ? asked.comments : null },
    () => ({ comments: false, missing: true }));
  return { ...Object.fromEntries(MAIL_KINDS.map((kind) => [kind, kind === "comments" && said?.comments === true])),
    ready: !said?.missing, kinds: false };
}

export async function chooseMail(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const who = await account(request);
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const chosen = {};
  for (const [kind, on] of Object.entries(body)) {
    if (!MAIL_KINDS.includes(kind)) throw new Unacceptable(`say any of ${MAIL_KINDS.join(", ")}, each true or false`);
    if (typeof on !== "boolean") throw new Unacceptable(`say ${kind}: true or ${kind}: false`);
    chosen[kind] = on;
  }
  if (Object.keys(chosen).length === 0) throw new Unacceptable("say comments: true or comments: false");
  const said = await mailChoice(who, chosen);
  if (!said.ready) throw new Unacceptable(NOT_YET, 503);
  return response.status(200).json(Object.fromEntries(MAIL_KINDS.map((kind) => [kind, said[kind]])));
}

/// The model a comment anybody may report is on, or null.
export async function commentModel(id) {
  if (!Number.isInteger(id) || id < 1) return null;
  return call("comment_model", { comment_id: id }, () => null);
}

// ---------------------------------------------------------------------------
// Telling a model's owner, at most once a day.

function short(text, most) {
  const line = String(text ?? "").replace(/[\u0000-\u001f\u007f]+/g, " ").replace(/\s+/g, " ").trim();
  return line.length > most ? `${line.slice(0, most - 1)}…` : line;
}

// ---------------------------------------------------------------------------
// The day's email's one-press stop (commfixA, uxaudit16 #1): every mail has
// it, as news mail does (api/_announce.js), signed with the same secret
// (NEWS_UNSUB_SECRET) but for this mail alone, so a news link never stops
// it nor it news.

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
const stopToken = (key, account) => createHmac("sha256", key).update(`digest-stop:${account}`).digest("base64url").slice(0, 32);

/// Where [account] stops the day's email: the mail client's one click (POST,
/// RFC 8058) and the page a person opens from the mail's words; null where
/// this deployment has no secret to sign with (the foot then says Settings).
export function digestStopLinks(account, origin) {
  const key = process.env.NEWS_UNSUB_SECRET || "";
  if (!key || !UUID.test(String(account || ""))) return null;
  const t = stopToken(key, account);
  return { post: `${origin}/api/people?op=digest_stop&a=${account}&t=${t}`,
    page: `${origin}/settings?stop=${account}.${t}#email-part` };
}

function stopHolds(account, token) {
  const key = process.env.NEWS_UNSUB_SECRET || "";
  if (!key || !UUID.test(String(account)) || typeof token !== "string") return false;
  const given = Buffer.from(token);
  const want = Buffer.from(stopToken(key, account));
  return want.length === given.length && timingSafeEqual(want, given);
}

/// POST ?op=digest_stop (a, t): no more of the day's email, at once, with no
/// sign-in (supabase/responses_reach.sql digest_stop). GET (the link opened
/// in a browser) goes to Settings, which asks with a POST: a link checker
/// that only looks never stops anybody's mail.
export async function digestStop(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const q = request.query || {};
  const a = String(q.a ?? body.a ?? "").toLowerCase();
  const t = String(q.t ?? body.t ?? "");
  if (request.method === "GET" || request.method === "HEAD") {
    return response.status(303).setHeader("Location", stopHolds(a, t) ? `/settings?stop=${a}.${t}#email-part` : "/settings#email-part").end();
  }
  if (!stopHolds(a, t)) return response.status(400).json({ error: "This link to stop the emails is not one of ours, or it was cut short." });
  const said = await call("digest_stop", { p_account: a }, () => ({ missing: true }));
  if (said?.missing) return response.status(503).json({ error: "Stopping them here is not open yet: turn them off in Settings." });
  if (said?.refused) return response.status(404).json({ error: "That account is not here any more: it gets no mail." });
  return response.status(200).json({ stopped: true });
}

/// The email for a digest ({comments, more, feed, feed_more, notices,
/// notices_more}): {subject, text, html}. Each comment's model, where it was
/// said, by whom, its first words, and a link to it on the model's page;
/// then each row of the feed of the kinds chosen (follows.sql), in the
/// words the feed says it, with its link; then each notification of the
/// kinds chosen by email in Settings (notification_prefs.sql: a reply, a
/// mention, likes, Talk, a challenge, a result, a level), in the words
/// Notifications says it, with its link. [stop] (digestStopLinks): its
/// one-press stop, in its words, its foot and its List-Unsubscribe headers.
export function renderCommentDigest(digest, origin, stop = null) {
  const comments = Array.isArray(digest?.comments) ? digest.comments : [];
  const feed = (Array.isArray(digest?.feed) ? digest.feed : []).map((row) => feedSaid(row, origin));
  const notices = (Array.isArray(digest?.notices) ? digest.notices : []).map((row) => {
    const said = noticeSaid(row, origin);
    return { kind: row.kind, line: String(said.line || "").replace("{who}", said.who || ""), said: said.said || "",
      link: said.link, name: short(row.kind === "remix" ? row.of_name : row.name || row.title || "", 80) };
  });
  const n = comments.length;
  const m = feed.length;
  const k = notices.length;
  const more = Number(digest?.more) || 0;
  const feedMore = Number(digest?.feed_more) || 0;
  const noticesMore = Number(digest?.notices_more) || 0;
  const things = (j) => (j === 1 ? "something new" : `${j} new things`);
  const before = n === 0 && m === 0 ? ""
    : m === 0 ? (n === 1 ? "Brickworks: a comment on your model" : `Brickworks: ${n} comments on your models`)
      : n === 0 ? `Brickworks: ${things(m)} in your feed`
        : `Brickworks: ${count(n, "comment")} on your models, and ${things(m)} in your feed`;
  const subject = k === 0 ? before
    : before ? `${before}, and ${k === 1 ? "one more thing" : `${k} more things`} for you`
      : `Brickworks: ${k === 1 ? "something new" : `${k} new things`} for you`;
  const items = comments.map((one) => ({
    name: short(one.name || "your model", 80),
    where: one.pinned ? (one.step ? `a part, step ${one.step} of version ${one.version}` : `a part of version ${one.version}`)
      : one.step ? `step ${one.step} of version ${one.version}` : `version ${one.version}`,
    by: one.by ? short(one.by, 40) : "a builder",
    body: short(one.body, 280),
    link: `${origin}/m/${one.model}#comment-${one.id}`,
  }));
  const since = n === 0 ? "" : n === 1 ? "Somebody commented on a model you shared." : `${count(n, "comment")} on models you shared.`;
  const behind = more ? `${more} more wait for tomorrow's email.` : "";
  const feedHead = m === 0 ? "" : "In your feed since the last email:";
  const feedBehind = feedMore ? `${feedMore} more are in your feed: ${origin}/feed` : "";
  const noticesHead = k === 0 ? "" : "For you since the last email:";
  const noticesBehind = noticesMore ? `${noticesMore} more are in your notifications: ${origin}/notifications` : "";
  const off = stop ? `You asked for these, at most one a day. Stop them in one press: ${stop.page}\n`
    + `Or choose what they tell of at ${origin}/settings#email-part.`
    : `You asked for these at ${origin}/settings#email-part, at most one a day. Turn them off there.`;
  const told = (one) => `${one.name ? `“${one.name}”: ` : ""}${one.line}${one.said ? `: “${one.said}”` : ""}`;
  const line = (row) => `${row.who} ${row.did} “${row.name}”${row.said ? `: “${row.said}”` : ""}`;
  const text = [...(since ? [since, ""] : []),
    ...items.flatMap((item, at) => [`${at + 1}. “${item.name}”, on ${item.where}, by ${item.by}:`,
      `   “${item.body}”`, `   ${item.link}`, ""]),
    ...(behind ? [behind, ""] : []),
    ...(feedHead ? [feedHead, ""] : []),
    ...feed.flatMap((row) => [`- ${line(row)}`, `  ${row.link}`, ""]),
    ...(feedBehind ? [feedBehind, ""] : []),
    ...(noticesHead ? [noticesHead, ""] : []),
    ...notices.flatMap((one) => [`- ${told(one)}`, `  ${one.link}`, ""]),
    ...(noticesBehind ? [noticesBehind, ""] : []), off].join("\n");
  // In the site's one template (api/_mail_template.js); the plain part is
  // the words above, as they were.
  const blocks = [
    ...(since ? [{ type: "paragraph", text: since }] : []),
    ...items.map((item) => ({ type: "card", title: item.name, meta: `on ${item.where}, by ${item.by}`, quote: item.body, href: item.link,
      label: "See it on the model's page" })),
    ...(behind ? [{ type: "note", text: behind }] : []),
    ...(feedHead ? [{ type: "heading", level: 2, text: feedHead }] : []),
    ...feed.map((row) => ({ type: "card", text: `${row.who} ${row.did} ${row.name}`, quote: row.said || "", href: row.link })),
    ...(feedBehind ? [{ type: "note", text: feedBehind }] : []),
    ...(noticesHead ? [{ type: "heading", level: 2, text: noticesHead }] : []),
    ...notices.map((one) => ({ type: "card", kind: one.kind, title: one.name || "", text: one.line, quote: one.said || "", href: one.link })),
    ...(noticesBehind ? [{ type: "note", text: noticesBehind }] : []),
  ];
  const { html } = mailOf({ subject, preheader: since || feedHead || noticesHead, blocks, origin,
    foot: stop ? { why: "You asked for these, at most one a day.", unsubscribe: stop.page,
      links: [{ label: "Choose what they tell of", href: `${origin}/settings#email-part` }] }
      : { why: `You asked for these in Settings, at most one a day.`, links: [{ label: "Turn them off", href: `${origin}/settings#email-part` }] } });
  return { subject, text, html,
    ...(stop ? { headers: { "List-Unsubscribe": `<${stop.post}>`, "List-Unsubscribe-Post": "List-Unsubscribe=One-Click" } } : {}) };
}

/// Send the emails that are due: to [owner], or to every owner who chose
/// them (the hourly knock). A test account's is a dry run: rendered,
/// recorded, never sent. COMMENT_MAIL=off sends nothing to anybody, and
/// leaves what waits for a server that can. {digests: [{id, owner,
/// state}]}.
/// [digest] (claim_comment_digest's) without what its owner's blocks leave
/// out of the page (supabase/block.sql): the comments hidden on their
/// models, and the feed's rows by whom they blocked or about a model of
/// theirs. A comment written just before the block is not mailed after it.
async function digestShown(digest) {
  const comments = Array.isArray(digest?.comments) ? digest.comments : [];
  const feed = Array.isArray(digest?.feed) ? digest.feed : [];
  const notices = Array.isArray(digest?.notices) ? digest.notices : [];
  const owner = digest?.owner || null;
  const handles = owner ? await blockedHandles(owner) : new Set();
  if (!handles.size) return { ...digest, comments, feed, notices };
  const models = [...new Set(comments.map((one) => String(one?.model || "")).filter(Boolean))];
  const hidden = new Set((await Promise.all(models.map((model) => hiddenComments(model, owner)))).flatMap((ids) => [...ids]));
  const gone = await blockedModels(owner, [...feed, ...notices].map((row) => row?.model));
  return { ...digest, comments: comments.filter((one) => !hidden.has(Number(one?.id))), feed: rowsWithout(feed, handles, gone),
    notices: rowsWithout(notices, handles, gone) };
}

export async function sendCommentDigests({ origin, owner = null }) {
  const due = await call("claim_comment_digest", { for_owner: owner }, () => []);
  const done = [];
  for (const claimed of Array.isArray(due) ? due : []) {
    const digest = await digestShown(claimed);
    // A pin is said to be on a part.
    await pinnedAmong(digest.comments, "id");
    const email = renderCommentDigest(digest, origin, digestStopLinks(digest.owner, origin));
    const finish = (outcome) => db("rpc/finish_comment_digest", { method: "POST", body: {
      one: digest.digest, outcome, said_subject: email.subject, said_body: email.text, said_html: email.html } });
    // A test account's, or an orangecheck account's (api/orangecheck.js): its
    // address is made up, at a domain that takes no mail. Recorded, never sent.
    // Or one whose every line came from somebody its owner blocked since.
    // And the account that holds the links made with no account
    // (api/_unlisted.js), which is nobody: recorded, never sent.
    if (digest.test === true || /@(resend\.dev|oc\.brickworks\.diy)$/i.test(String(digest.email || ""))
      || mailable([digest.email]).length === 0
      || (!digest.comments.length && !digest.feed.length && !digest.notices.length)) {
      await finish("dry");
      done.push({ id: digest.digest, owner: digest.owner, state: "dry" });
      continue;
    }
    const key = process.env.RESEND_API_KEY;
    if (!digest.email || !key || process.env.COMMENT_MAIL === "off") {
      await finish("failed");
      done.push({ id: digest.digest, owner: digest.owner, state: "failed" });
      continue;
    }
    // Failed, its lines go in the next round's digest (claim_comment_digest).
    const sent = (await sendMail("comment digest", { to: [digest.email], subject: email.subject, html: email.html,
      text: email.text, ...(email.headers ? { headers: email.headers } : {}), tags: [{ name: "kind", value: "digest" }] })).state === "sent";
    await finish(sent ? "sent" : "failed");
    done.push({ id: digest.digest, owner: digest.owner, state: sent ? "sent" : "failed" });
  }
  return { digests: done };
}
