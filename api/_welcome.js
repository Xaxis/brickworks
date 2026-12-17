// The welcome note (hostdesk, 2026-12-13; COMMUNITY.txt item 6, docs/ADMIN.md,
// supabase/hostdesk.sql welcome_notes): one plain mail from the owner, by
// name, the day after someone makes an account. "What are you building? Just
// reply." Its replies go to the owner's inbox (BETA_REPLY_TO). Sent once to
// each account, never again, and never marketing.
//
// BUILT OFF. It is real mail to people, so it goes only once the owner turns
// it on in /admin › Switches, in their words: site_settings welcome_note
// "on" where the console is open. Never set is off. While it is off,
// sendWelcomes reads nothing else and sends nothing.
//
//   welcomeRead     what Switches shows: on or off, the words and the draft,
//                   where replies go, and a preview of the mail
//   welcomeSwitch   POST ?op=welcome_switch {on}: the owner's yes, or no
//   welcomeWords    POST ?op=welcome_words {words}: the note in their words
//   sendWelcomes    the daily cron (/api/plans/beta-daily): while on, each
//                   account made 20 to 48 hours before, not yet sent one, is
//                   claimed (welcome_notes, one row an account) and sent it
//
// The checks' own accounts (resend.dev) are sent theirs only on the checks'
// own pool's scope, and an orangecheck account's made-up address, the links'
// account and the owner never (api/_beta.js resend's own guards, and here).

import { isMaster } from "./_auth.js";
import { resend } from "./_beta.js";
import { db, reach } from "./_db.js";
import { setSetting, settingOf } from "./_settings.js";
import { isLinksAccount } from "./_unlisted.js";

/// The draft the owner starts from: theirs to change before it is turned on.
export const DRAFT = "I'm Bill. I made Brickworks. What are you building? Just reply to this email: it comes straight to me, "
  + "and I read every one.";
/// The words are kept as a setting, so at most this many characters.
export const MOST = 200;
const HOUR = 3600e3;
/// Who is sent it: accounts made between these many hours before.
export const FROM_HOURS = 20;
export const TO_HOURS = 48;
const notYet = (trouble) => /: 404$/.test(String(trouble?.message || ""));
const isTestAddress = (email) => /@resend\.dev$/i.test(String(email || "").trim());

/// Every account, a thousand a page, at most ten pages, never the links'
/// account: as api/_console.js allUsers reads them. Not imported from there,
/// which would bring the console's every read into the daily cron's function
/// (tests/test_packaged_facts.py).
async function everyAccount() {
  const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
  const secret = process.env.SUPABASE_SECRET_KEY;
  const users = [];
  for (let page = 1; page <= 10; page += 1) {
    const reply = await reach("server GET users", 15, `${base}/auth/v1/admin/users?page=${page}&per_page=1000`,
      { headers: { apikey: secret, authorization: `Bearer ${secret}` } });
    if (!reply.ok) throw new Error(`server GET users: ${reply.status}`);
    const listed = (await reply.json()).users || [];
    users.push(...listed);
    if (listed.length < 1000) break;
  }
  return users.filter((user) => !isLinksAccount(user));
}

/// Whether the note is on where [request] was made: only "on" is on.
export async function welcomeOn(request) {
  return (await settingOf("welcome_note", request))?.value === "on";
}

/// The note's words where [request] was made: the owner's, else the draft.
export async function welcomeWordsOf(request) {
  const set = (await settingOf("welcome_note_words", request))?.value;
  return typeof set === "string" && set.trim() ? set : DRAFT;
}

/// The mail itself, plain text: {subject, text}. [name] the person's, or none.
export function welcomeMail({ name = "", words = DRAFT, origin = "https://brickworks.diy" } = {}) {
  const hello = String(name || "").trim() ? `Hi ${String(name).trim().slice(0, 40)},` : "Hi,";
  return {
    subject: "Welcome to Brickworks",
    text: [hello, "", String(words).trim(), "", "Bill", `Brickworks · ${origin}`, "",
      "You get this note once, the day after you made your account. It is not a newsletter."].join("\n"),
  };
}

/// GET (part of ?op=switches): {on, set_by, set_at, words, draft, most, reply_to, preview, ready}.
export async function welcomeRead(request) {
  const [set, words] = await Promise.all([settingOf("welcome_note", request), welcomeWordsOf(request)]);
  let sent = null;
  try {
    const rows = await db("welcome_notes?select=account&state=eq.sent&limit=1000");
    sent = Array.isArray(rows) ? rows.length : null;
  } catch (trouble) {
    if (!notYet(trouble)) console.error(`welcome: ${String(trouble?.message || trouble).slice(0, 120)}`);
  }
  return {
    on: set?.value === "on",
    set_by: set?.set_by ?? null,
    set_at: set?.set_at ?? null,
    words,
    draft: DRAFT,
    most: MOST,
    reply_to: String(process.env.BETA_REPLY_TO || "").trim() || null,
    preview: welcomeMail({ name: "Ada", words }),
    sent,
    ready: sent !== null,
  };
}

export class WelcomeRefusal extends Error {
  constructor(message, status = 400) {
    super(message);
    this.status = status;
  }
}

/// POST ?op=welcome_switch {on}: {on, was, scope}.
export async function welcomeSwitch(request, response, claims) {
  const body = request.body && typeof request.body === "object" ? request.body : {};
  if (typeof body.on !== "boolean") throw new WelcomeRefusal("Say on: true or on: false.", 422);
  if (body.on && !String(process.env.BETA_REPLY_TO || "").trim()) {
    throw new WelcomeRefusal("Set BETA_REPLY_TO in Vercel first: the note asks people to reply, and their replies go there.", 409);
  }
  const made = await setSetting("welcome_note", body.on ? "on" : "off", request, claims.email).catch((trouble) => {
    if (notYet(trouble)) throw new WelcomeRefusal("Not open yet: supabase/console.sql is not applied.", 503);
    throw trouble;
  });
  return response.status(200).json({ on: body.on, was: made.was ?? null, scope: made.scope });
}

/// POST ?op=welcome_words {words}: {words, scope}. One line or a few, at most MOST characters.
export async function welcomeWords(request, response, claims) {
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const words = String(body.words ?? "").normalize("NFKC").replace(/[\u200b-\u200d\u2060\ufeff]/g, "").replace(/\r\n?/g, "\n")
    .replace(/[\u0000-\u0009\u000b-\u001f\u007f]+/g, " ")
    .replace(/\n{3,}/g, "\n\n").trim();
  if (!words) throw new WelcomeRefusal("Give the note its words.", 422);
  if ([...words].length > MOST) throw new WelcomeRefusal(`The note is at most ${MOST} characters.`, 422);
  const made = await setSetting("welcome_note_words", words, request, claims.email).catch((trouble) => {
    if (notYet(trouble)) throw new WelcomeRefusal("Not open yet: supabase/console.sql is not applied.", 503);
    throw trouble;
  });
  return response.status(200).json({ words, scope: made.scope });
}

/// The daily cron: {on, sent, failed, claimed}. Off: nothing read, nothing
/// sent. [send] is api/_beta.js resend (a test gives its own).
export async function sendWelcomes({ request, origin = "https://brickworks.diy", now = Date.now(), send = resend, tests = false } = {}) {
  if (!(await welcomeOn(request))) return { on: false, sent: 0, failed: 0, claimed: 0 };
  const words = await welcomeWordsOf(request);
  const due = (await everyAccount()).filter((user) => {
    const made = Date.parse(user.created_at || "");
    return Number.isFinite(made) && made <= now - FROM_HOURS * HOUR && made >= now - TO_HOURS * HOUR
      && isTestAddress(user.email) === tests && !isMaster({ email: user.email }) && user.email;
  }).slice(0, 100);
  const names = new Map();
  if (due.length) {
    try {
      for (const one of await db(`people?account=in.(${due.map((u) => u.id).join(",")})&select=account,name`)) names.set(one.account, one.name);
    } catch { /* no profile read: "Hi," */ }
  }
  const outcome = { on: true, sent: 0, failed: 0, claimed: 0 };
  for (const user of due) {
    // Claimed before it is sent: a second run, or two at once, never sends it twice.
    let claimed;
    try {
      claimed = await db("welcome_notes?on_conflict=account", { method: "POST", prefer: "resolution=ignore-duplicates,return=representation",
        body: { account: user.id } });
    } catch (trouble) {
      if (notYet(trouble)) return { ...outcome, said: "supabase/hostdesk.sql is not applied" };
      throw trouble;
    }
    // One that did not go is claimed again while the account is still in its hours (mailcause): only where
    // Resend refused it or was never reached, never where its answer did not come (it may have gone).
    if (!Array.isArray(claimed) || !claimed.length) {
      claimed = await db(`welcome_notes?account=eq.${user.id}&state=eq.failed&said=not.like.unanswered*`, { method: "PATCH",
        prefer: "return=representation", body: { state: "claimed", said: null } }).catch(() => []);
    }
    if (!Array.isArray(claimed) || !claimed.length) continue;
    outcome.claimed += 1;
    const went = await send(user.email, welcomeMail({ name: names.get(user.id), words, origin }), "welcome note", "welcome");
    const ok = went?.state === "sent" || went?.state === "dry";
    outcome[ok ? "sent" : "failed"] += 1;
    // Failed, why: Resend's words or why it was never asked (api/_mail.js), as the next run reads them.
    await db(`welcome_notes?account=eq.${user.id}`, { method: "PATCH", body: { state: ok ? "sent" : "failed",
      said: ok ? null : String(went?.why || "not sent").slice(0, 300) } }).catch(() => null);
  }
  return outcome;
}
