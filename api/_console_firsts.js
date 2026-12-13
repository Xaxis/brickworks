// The host's desk (hostdesk, 2026-12-13; docs/ADMIN.md, supabase/hostdesk.sql):
// /admin › People › Firsts, every first public act of a newcomer, each to be
// answered by a person within a day. A reply to a newcomer's first post
// raised the chance they post again from 44% to 56% (Joyce & Kraut 2006).
//
//   firstsRead   GET ?op=firsts[&tests=1]: {ready, firsts, waiting, late}:
//                each account's first comment, Talk post, published model,
//                challenge entry and photo of a build in the last 60 days,
//                oldest waiting first, then the answered (admin_firsts), each
//                with where it is and what a reply to it is: the console's
//                reply box posts it from the owner's own session through the
//                site's API (web/admin-firsts.js), never from here
//   firstMark    POST ?op=first_mark {kind, ref, on}: one answered elsewhere
//                (by mail, in person) marked so, or the mark taken off
//
// Answered is read, not typed: the owner's reply or comment after it where
// its maker hears of it, which the database finds (admin_firsts). Never the
// owner's own firsts, the house's, or the links' account. api/admin.js asks
// these behind its owner check, the mark through audited().

import { db } from "./_db.js";

export const NOT_APPLIED = "Not open yet: supabase/hostdesk.sql is not applied.";
const notYet = (trouble) => /: 404$/.test(String(trouble?.message || ""));
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
export const KINDS = ["comment", "talk", "model", "entry", "photo"];
const REF = /^[A-Za-z0-9:]{1,40}$/;
const MODEL = /^[A-Za-z0-9]{10}$/;
const HOUR = 3600e3;
/// Answered within a day is on time: the clock is green until then.
export const DUE_HOURS = 24;

/// Where [one] is on the site, for the owner to see it in place.
export function placeOf(one) {
  const model = MODEL.test(String(one.model || "")) ? one.model : null;
  switch (one.kind) {
    case "comment": return model ? `/m/${model}#comment-${one.ref}` : null;
    case "talk": return Number.isSafeInteger(Number(one.thread)) ? `/talk/t/${Number(one.thread)}#post-${one.ref}` : null;
    case "model": return model ? `/m/${model}` : null;
    case "entry": return model ? `/m/${model}` : null;
    case "photo": return model ? `/m/${model}#builds` : null;
    default: return null;
  }
}

/// What a reply to [one] is: the site's own op and its body but the words,
/// so its maker hears of it (a reply under their comment; a post in their
/// thread, answering theirs; a comment on their model or entry, or on the
/// photo's model naming them). null where nothing can be said to it here.
export function replyOf(one) {
  const model = MODEL.test(String(one.model || "")) ? one.model : null;
  const version = Number.isInteger(one.version) && one.version >= 1 ? one.version : 1;
  if (one.kind === "comment" && /^\d{1,18}$/.test(String(one.ref))) return { op: "reply", body: { id: Number(one.ref) }, most: 1000 };
  if (one.kind === "talk" && Number.isSafeInteger(Number(one.thread)) && /^\d{1,18}$/.test(String(one.ref))) {
    return { op: "talk_reply", body: { thread: Number(one.thread), ...(one.flag ? {} : { answers: Number(one.ref) }) }, most: 4000 };
  }
  if (model && (one.kind === "model" || one.kind === "entry" || one.kind === "photo")) {
    return { op: "comment", body: { model, version }, most: 1000,
      // The photo's builder is named, or a comment on the model tells only its designer.
      ...(one.kind === "photo" && one.handle ? { starts: `@${one.handle} ` } : {}) };
  }
  return null;
}

/// [row] of admin_firsts as the console draws it, [now] ms.
export function firstSaid(row, now = Date.now()) {
  const at = Date.parse(row.at || "");
  const done = Date.parse(row.answered_at || "");
  const waited = Number.isFinite(at) ? Math.max(0, (Number.isFinite(done) ? done : now) - at) : null;
  return {
    kind: row.kind,
    ref: String(row.ref),
    account: row.account,
    handle: row.handle ?? null,
    name: row.name ?? null,
    joined: row.joined ?? null,
    at: row.at,
    words: row.words ?? null,
    model: row.model ?? null,
    model_name: row.model_name ?? null,
    thread: row.thread ?? null,
    title: row.title ?? null,
    board: row.board ?? null,
    // A comment that is a reply; a post that starts its thread; a model in the gallery.
    flag: row.flag === true,
    answered_at: row.answered_at ?? null,
    answered: row.answered ?? null,
    answer: row.answer ?? null,
    hours: waited === null ? null : Math.round((waited / HOUR) * 10) / 10,
    late: waited !== null && waited > DUE_HOURS * HOUR,
    place: placeOf(row),
    reply: replyOf(row),
  };
}

/// [firsts] (firstSaid's) with each first model that is a house in [tests]'s
/// village ([houses]: village_houses rows {model, plot, test}) said so: its
/// plot, and its place the village's page with it ringed (uxaudit13 #10: the
/// desk said "First model", "My first house", nothing of a house on a plot).
/// Pure.
export function housesMarked(firsts, houses, tests) {
  return firsts.map((one) => {
    const house = one.kind === "model" ? (houses || []).find((row) => row?.model === one.model && Boolean(row.test) === tests) : null;
    return house && Number.isInteger(house.plot)
      ? { ...one, house: house.plot, place: `/village?house=${house.plot}${tests ? "&tests=1" : ""}` } : one;
  });
}

/// GET ?op=firsts: the queue for the console's owner ([claims].sub).
export async function firstsRead(tests, claims, now = Date.now()) {
  const owner = UUID.test(String(claims?.sub || "")) ? claims.sub : null;
  let rows;
  try {
    rows = await db("rpc/admin_firsts", { method: "POST", body: { p_tests: tests, p_owner: owner, p_since: null, p_limit: 200 } });
  } catch (trouble) {
    if (notYet(trouble)) return { ready: false, said: NOT_APPLIED, firsts: [], waiting: 0, late: 0 };
    throw trouble;
  }
  const said = (Array.isArray(rows) ? rows : []).map((row) => firstSaid(row, now));
  // A first model that is a house in the village (uxaudit13 #10). Unread, it stays a model.
  const models = [...new Set(said.filter((one) => one.kind === "model" && MODEL.test(String(one.model || ""))).map((one) => one.model))];
  const houses = models.length ? await db(`village_houses?model=in.(${models.join(",")})&select=model,plot,test`).catch(() => []) : [];
  const firsts = housesMarked(said, houses, tests);
  const waiting = firsts.filter((one) => !one.answered_at);
  return { ready: true, firsts, waiting: waiting.length, late: waiting.filter((one) => one.late).length, due_hours: DUE_HOURS };
}

export class FirstRefusal extends Error {
  constructor(message, status = 400) {
    super(message);
    this.status = status;
  }
}

/// POST ?op=first_mark {kind, ref, on}: {kind, ref, marked}.
export async function firstMark(request, response, claims) {
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const kind = String(body.kind || "");
  const ref = String(body.ref ?? "");
  if (!KINDS.includes(kind) || !REF.test(ref) || typeof body.on !== "boolean") {
    throw new FirstRefusal(`Say which first: {kind: ${KINDS.join(" | ")}, ref, on: true | false}.`, 422);
  }
  try {
    if (body.on) {
      await db("first_marks?on_conflict=kind,ref", { method: "POST", prefer: "resolution=ignore-duplicates,return=minimal",
        body: { kind, ref, by: String(claims?.email || "the owner").slice(0, 320) } });
    } else {
      await db(`first_marks?kind=eq.${kind}&ref=eq.${encodeURIComponent(ref)}`, { method: "DELETE" });
    }
  } catch (trouble) {
    if (notYet(trouble)) throw new FirstRefusal(NOT_APPLIED, 503);
    throw trouble;
  }
  return response.status(200).json({ kind, ref, marked: body.on });
}
