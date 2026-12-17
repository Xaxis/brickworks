// Email me when someone opens it or makes their own version (growthA, 2026-12-17; uxaudit14's first fault and
// THE ONE CHANGE; supabase/link_watch.sql). A link made in the studio went to a friend, who opened it and made
// their own version, and the sharer was told nothing: "1 view · 1 remix" was said only in the browser that
// made the link. Under every link the studio makes, one line now asks for an email, through the sign-in door;
// the link becomes the account's (op=adopt's statement, unlisted_adopt) and is watched here.
//
//   GET  /api/share?op=watch&id=X            (session) {id, ready, watching, email}: whether the caller's link X
//                                            mails them; 403 when X is not theirs; ready false before the SQL
//   POST /api/share?op=watch                 (session) {id, on, claim?}: on or off. A link still held by the
//                                            links' account with this browser's claim key is adopted first,
//                                            as op=adopt adopts it. {id, watching, adopted, email}
//   GET  /api/share?op=watch_off&id&a&t      the mail's Unsubscribe: off, and a page that says so
//   POST /api/share?op=watch_off&id&a&t      the same, as a mail client's one click (RFC 8058)
//
// When: the page's view counted (share.js seen, count_view true), or a remix of X published for the first
// time (share.js publishModel). The first such since the last mail sends at once; at most one mail a link a
// day, claimed by one filtered update (mailed_at null or a day old), so two opens at the same moment send one.
// What comes after it in that day waits (waiting), and the hourly knock (api/people.js knock,
// [sendLinkSummaries]) sends one summary once the day is out. The sharer's own look at their page (the browser
// that asked, by [askerKey]) and their own remix are never mailed to them as somebody else's.
//
// Who can ever receive this mail: only the account in link_watch.account, which pressed the ask on a link it
// owns, while it still owns that model (shared_models.owner read at send time) and the watch is not off; the
// address is read from the auth admin API by the account's id at send time; never the links' account
// (api/_unlisted.js mailable); an address at @resend.dev (a check's) is sent through Resend to its test
// inbox; any other address that takes no mail (@oc.brickworks.diy) is recorded "dry", never sent; LINK_MAIL=off
// sends nothing. A barred or unpublished model: nothing.
//
// Every mail made, sent, dry or failed, is a link_mail row: its link, its account, what it told, its subject;
// a failed one also why (Resend's refusal, or the cause of a call that never got through: link_mail.why,
// supabase/link_mail_why.sql, and the function's log). A failed send is tried again: at the next open or the
// hourly knock, up to TRIES times since the last mail, then by the day's summary; never after a sent one.

import { createHmac, timingSafeEqual } from "node:crypto";
import { db, reach } from "./_db.js";
import { STYLES, Unacceptable, escapeHtml, siteChrome } from "./_directory.js";
import { mailOf } from "./_mail_template.js";
import { CLAIM, isLinksAddress } from "./_unlisted.js";

const ID = /^[A-Za-z0-9]{10}$/;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const DAY_MS = 24 * 3600 * 1000;
const SENDER = "Brickworks <noreply@brickworks.diy>";
/// The most summaries one knock sends: the rest go at the next.
export const SUMMARIES_A_KNOCK = 50;

export const NOT_YET = "Email about a link is not open here yet.";
export const NOT_YOURS = "Only the link's owner can ask for its email.";
const WATCH = "model,account,asked_at,off_at,mailed_at,waiting,views_mailed,remixes_mailed,asker";

const secret = () => String(process.env.SUPABASE_SECRET_KEY || "");

/// The unsubscribe token of [account]'s mail about link [id]: only this server makes it.
export function watchToken(id, account, key = secret()) {
  return createHmac("sha256", `link-watch:${key}`).update(`${id}:${account}`).digest("hex");
}

/// Whether [token] is [account]'s for link [id], compared in constant time.
export function tokenOk(id, account, token, key = secret()) {
  const want = Buffer.from(watchToken(id, account, key), "utf8");
  const given = Buffer.from(String(token || ""), "utf8");
  return given.length === want.length && timingSafeEqual(given, want);
}

/// The browser asking, as a key nobody turns back into it: its address and user agent for link [id], through
/// this server's secret. Kept with a watch so the sharer's own look at their page is not mailed to them.
export function askerKey(request, id, key = secret()) {
  const headers = request?.headers || {};
  const address = String(headers["x-real-ip"] || String(headers["x-forwarded-for"] || "").split(",")[0]).trim();
  const agent = String(headers["user-agent"] || "");
  if (!address && !agent) return "";
  return createHmac("sha256", `link-asker:${key}`).update(`${id}\n${address}\n${agent}`).digest("hex");
}

/// Where [account]'s mail about [id] unsubscribes: the page and the one-click POST.
export function offLinks(id, account, origin) {
  const at = `${String(origin || "https://brickworks.diy").replace(/\/+$/, "")}/api/share?op=watch_off&id=${id}&a=${account}`
    + `&t=${watchToken(id, account)}`;
  return { page: at, post: at };
}

/// Who gets the mail about [model] (shared_models: owner, published, barred) for [watch] at [email]: "send",
/// "dry" (recorded, never sent), or why nobody does.
export function whoGets({ watch, model, email, env = process.env }) {
  if (!watch || watch.off_at) return "off";
  if (!model || model.published !== true || model.barred === true) return "gone";
  if (String(model.owner || "") !== String(watch.account || "")) return "not_owner";
  const address = String(email || "").trim().toLowerCase();
  if (!address) return "no_address";
  if (isLinksAddress(address)) return "links_account";
  if (String(env.LINK_MAIL || "") === "off") return "off_here";
  if (/@resend\.dev$/.test(address)) return "send";
  if (/@oc\.brickworks\.diy$/.test(address)) return "dry";
  return "send";
}

const plural = (n, one, many) => `${n} ${n === 1 ? one : many}`;

/// What came since the last mail: {opens, versions}, never under 0.
export function since(watch, counts) {
  return { opens: Math.max(0, (Number(counts?.views) || 0) - (Number(watch?.views_mailed) || 0)),
    versions: Math.max(0, (Number(counts?.remixes) || 0) - (Number(watch?.remixes_mailed) || 0)) };
}

/// The mail's kind for [event] ("opened" or "remixed") with [came] ({opens, versions}) since the last: the
/// event's own when it is all that came, else "summary".
export function kindOf(event, came) {
  return (came.opens + came.versions) > 1 ? "summary" : event;
}

/// The mail ({subject, text, html, kind}) about link [id] named [name], of [kind] with [came] since the last,
/// to unsubscribe at [off] (offLinks).
/// [first]: no mail went before (the first failed and is sent again with what came since): "Since you
/// asked", not "Since our last email".
export function mailWords({ kind, id, name, picture = "", came = { opens: 0, versions: 0 }, origin, off, first = false }) {
  const site = String(origin || "https://brickworks.diy").replace(/\/+$/, "");
  const title = String(name || "").trim() || "your model";
  const page = `${site}/m/${id}`;
  let subject;
  let lines;
  if (kind === "opened") {
    subject = `Someone opened “${title}”`;
    lines = [`Someone opened the link to “${title}” you shared.`,
      "If they make their own version of it, we will tell you too."];
  } else if (kind === "remixed") {
    subject = `Someone made their own version of “${title}”`;
    lines = [`Someone made their own version of “${title}” and shared it.`,
      "Its page shows every version made from yours."];
  } else {
    const opened = came.opens === 1 ? "once" : `${came.opens} times`;
    const made = came.versions === 1 ? "someone made their own version" : `${came.versions} people made their own versions`;
    const more = first ? "" : "more ";
    subject = `“${title}”: ${[came.opens ? plural(came.opens, `${more}open`, `${more}opens`) : "",
      came.versions ? plural(came.versions, "own version", "own versions") : ""].filter(Boolean).join(", ")}`;
    const lead = first ? "Since you asked" : "Since our last email";
    lines = [came.opens && came.versions ? `${lead}, “${title}” was opened ${opened}, and ${made} of it.`
      : came.opens ? `${lead}, “${title}” was opened ${opened}.`
        : `${lead}, ${made} of “${title}”.`];
  }
  const blocks = [...lines.map((text) => ({ type: "paragraph", text })),
    { type: "model", name: title, href: page, picture },
    { type: "button", label: "See its page", href: page }];
  const { html, text } = mailOf({ subject, preheader: lines[0], blocks, origin: site,
    foot: { why: "You asked for this when you made the link. At most one a day.", unsubscribe: off?.page || "" } });
  return { subject, text, html, kind };
}

// ---------------------------------------------------------------------------
// The database, and what the mail is sent through: [DEPS], which a test replaces.

const authBase = () => `${String(process.env.SUPABASE_URL || "").replace(/\/+$/, "")}/auth/v1`;

/// The address of [account], read from the auth admin API, or "".
async function emailOf(account) {
  if (!UUID.test(String(account || ""))) return "";
  const key = secret();
  const reply = await reach("auth GET admin/users/id", 10, `${authBase()}/admin/users/${account}`,
    { headers: { apikey: key, authorization: `Bearer ${key}` } });
  if (!reply.ok) return "";
  const user = await reply.json().catch(() => ({}));
  return String(user?.email || "");
}

/// Why a send failed, in a line: Resend's refusal (its status, name and message), or a call that never got
/// an answer and its cause. growthA's one failed mail logged only "fetch failed": node's fetch puts the
/// reason (a refused connection, a name not found, a reset) on the error's cause, which was dropped.
export function whyFailed({ reply = null, said = null, trouble = null }) {
  if (reply) {
    const name = said && typeof said === "object" && said.name ? ` ${String(said.name)}` : "";
    const message = said && typeof said === "object" && said.message ? `: ${String(said.message)}` : "";
    return `Resend ${reply.status}${name}${message}`.slice(0, 300);
  }
  if (trouble?.name === "TimeoutError" || trouble?.name === "AbortError") return "unanswered: no answer from Resend in 10 s";
  const cause = trouble?.cause;
  const why = cause ? [cause.code, cause.message].filter(Boolean).join(" ") : "";
  return `unreached: ${String(trouble?.message || trouble || "no reason")}${why ? ` (${why})` : ""}`.slice(0, 300);
}

/// One mail through Resend from the site's own address, with its one-click unsubscribe: {state, why}, state
/// "sent" or "failed", why the failure's own words ([whyFailed]).
async function sendMail({ to, subject, html, text, off }) {
  const key = process.env.RESEND_API_KEY;
  if (!key) return { state: "failed", why: "no RESEND_API_KEY here" };
  try {
    const reply = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: { authorization: `Bearer ${key}`, "content-type": "application/json" },
      body: JSON.stringify({ from: process.env.EMAIL_FROM || SENDER, to: [to], subject, html, text,
        headers: { "List-Unsubscribe": `<${off.post}>`, "List-Unsubscribe-Post": "List-Unsubscribe=One-Click" },
        tags: [{ name: "kind", value: "link" }] }),
      signal: AbortSignal.timeout(10000),
    });
    if (reply.ok) return { state: "sent", why: "" };
    const why = whyFailed({ reply, said: await reply.json().catch(() => null) });
    console.error(`link watch: Resend refused a mail: ${why}`);
    return { state: "failed", why };
  } catch (trouble) {
    const why = whyFailed({ trouble });
    console.error(`link watch: a mail did not go: ${why}`);
    return { state: "failed", why };
  }
}

export const DEPS = { db, emailOf, sendMail, now: () => Date.now() };

let ready = false;
/// Whether supabase/link_watch.sql is here: asked once an instance, until it answers yes.
export async function watchReady(d = DEPS) {
  if (ready && d === DEPS) return true;
  try {
    await d.db("link_watch?select=model&limit=1");
    if (d === DEPS) ready = true;
    return true;
  } catch (trouble) {
    if (!/: 404$|42P01|does not exist/.test(String(trouble?.message || ""))) throw trouble;
    return false;
  }
}

/// The link's opens and published own versions now: {views, remixes}.
export async function countsOf(id, d = DEPS) {
  const [stats, remixes] = await Promise.all([
    d.db(`model_stats?model=eq.${id}&select=views`).catch(() => []),
    d.db(`shared_models?remixed_from=eq.${id}&published=is.true&select=id`).catch(() => []),
  ]);
  return { views: Number(stats?.[0]?.views) || 0, remixes: (remixes || []).length };
}

const modelOf = async (id, d) => (await d.db(`shared_models?id=eq.${id}&select=id,name,owner,published,barred,has_thumb,has_image`))?.[0]
  || null;

/// The day's one mail of link [id] claimed: the watch as it was before (its counts at the last mail) with
/// claimed_at, the time the claim wrote; or null where a mail went in the last day, the watch is off, or
/// another claim came first.
async function claimDay(watch, counts, d) {
  const now = d.now();
  const dayAgo = new Date(now - DAY_MS).toISOString();
  const at = new Date(now).toISOString();
  // The time quoted inside or=(…), whose dots and colons PostgREST otherwise reads as its own.
  const rows = await d.db(`link_watch?model=eq.${watch.model}&off_at=is.null&or=(mailed_at.is.null,mailed_at.lt."${dayAgo}")`, {
    method: "PATCH", prefer: "return=representation",
    body: { mailed_at: at, waiting: false, views_mailed: counts.views, remixes_mailed: counts.remixes } });
  return Array.isArray(rows) && rows.length ? { ...watch, claimed_at: at } : null;
}

/// Tries of one mail: a failed send gives its day back this many times, then the news waits for the day's
/// summary ([giveBack]).
export const TRIES = 3;

/// A mail that did not go gives back what its claim took (polishC, 2026-12-17). growthA's one failed mail
/// (a call to Resend that never got through) had claimed the link's day and marked its opens as told: the
/// next opens only waited, and the summary a day on counted from after the lost one, so the sharer never
/// heard of it. Now the counts are as before the claim and the news waiting, and while fewer than [TRIES]
/// sends of it have failed since the last mail, the day too: the next open, or the hourly knock, sends it
/// again. After that the day stays taken and the summary sends it once the day is out. Only a failed send
/// gives back: a sent one keeps its day, so nothing is mailed twice. Only the claim this send made: the
/// update is filtered by the time it wrote.
async function giveBack(watch, d) {
  // Times as the database gives them carry a "+00:00", which a query must not read as a space.
  const since = encodeURIComponent(watch.mailed_at || watch.asked_at || new Date(0).toISOString());
  const failed = await d.db(`link_mail?model=eq.${watch.model}&state=eq.failed&at=gt.${since}&select=id`).catch(() => null);
  const back = { waiting: true, views_mailed: Number(watch.views_mailed) || 0, remixes_mailed: Number(watch.remixes_mailed) || 0 };
  if ((Array.isArray(failed) ? failed.length : TRIES) < TRIES) back.mailed_at = watch.mailed_at ?? null;
  await d.db(`link_watch?model=eq.${watch.model}&mailed_at=eq.${encodeURIComponent(watch.claimed_at)}`,
    { method: "PATCH", body: back });
  return "mailed_at" in back ? "again" : "summary";
}

/// The mail of [kind] about [watch]'s link, made, sent or recorded, and kept as a link_mail row: its state.
/// One that failed says why in its row (and the function's log), and gives its claim back ([giveBack]).
async function mailOne(watch, event, counts, origin, d) {
  const model = await modelOf(watch.model, d);
  const email = model && model.owner === watch.account ? await d.emailOf(watch.account) : "";
  const who = whoGets({ watch, model, email });
  if (who !== "send" && who !== "dry") return { state: who };
  const came = since(watch, counts);
  const kind = kindOf(event, came);
  const site = String(origin || "https://brickworks.diy").replace(/\/+$/, "");
  const off = offLinks(watch.model, watch.account, site);
  const picture = model.has_thumb ? `${site}/m/${watch.model}.webp` : model.has_image ? `${site}/m/${watch.model}.png` : "";
  // A summary with no mail sent before it (the first failed, and is sent again with what came since) says
  // "since you asked", never "since our last email".
  const told = kind === "summary" ? await d.db(`link_mail?model=eq.${watch.model}&account=eq.${watch.account}`
    + "&state=in.(sent,dry)&select=id&limit=1").catch(() => [{}]) : [{}];
  const words = mailWords({ kind, id: watch.model, name: model.name, picture, came, origin: site, off,
    first: Array.isArray(told) && told.length === 0 });
  const { state, why = "" } = who === "dry" ? { state: "dry" } : await d.sendMail({ to: email, ...words, off });
  const row = { model: watch.model, account: watch.account, kind, state, subject: words.subject };
  const logged = (trouble) => console.error(`link watch: link_mail: ${String(trouble?.message || trouble).slice(0, 120)}`);
  // Its why where supabase/link_mail_why.sql has made the column; before, the row as it was.
  await d.db("link_mail", { method: "POST", body: why ? { ...row, why } : row })
    .catch((trouble) => (why ? d.db("link_mail", { method: "POST", body: row }) : Promise.reject(trouble)))
    .catch(logged);
  const next = state === "failed" && watch.claimed_at ? await giveBack(watch, d).catch((trouble) => {
    logged(trouble);
    return "";
  }) : "";
  return { state, kind, subject: words.subject, ...(why ? { why } : {}), ...(next ? { next } : {}) };
}

/// Something happened to link [id]: [event] "opened" (its page's view counted, by the browser [asker]) or
/// "remixed" (an own version published, by account [by]). Mails its watcher now if no mail went in the last
/// day, else marks it waiting for the knock's summary. {state}: none, own, waiting, sent, dry, failed, or why
/// nobody was mailed. Never throws.
export async function linkNews(id, event, { origin = "", asker = "", by = "", deps = DEPS } = {}) {
  try {
    if (!ID.test(String(id || "")) || !(await watchReady(deps))) return { state: "none" };
    const [watch] = await deps.db(`link_watch?model=eq.${id}&select=${WATCH}`);
    if (!watch || watch.off_at) return { state: "none" };
    // The sharer's own look, or their own version: counted, never news to them.
    if ((event === "opened" && asker && watch.asker && asker === watch.asker)
      || (event === "remixed" && by && String(by) === String(watch.account))) {
      const bump = event === "opened" ? { views_mailed: (Number(watch.views_mailed) || 0) + 1 }
        : { remixes_mailed: (Number(watch.remixes_mailed) || 0) + 1 };
      await deps.db(`link_watch?model=eq.${id}`, { method: "PATCH", body: bump });
      return { state: "own" };
    }
    const counts = await countsOf(id, deps);
    const claimed = await claimDay(watch, counts, deps);
    if (!claimed) {
      await deps.db(`link_watch?model=eq.${id}&off_at=is.null`, { method: "PATCH", body: { waiting: true } });
      return { state: "waiting" };
    }
    return await mailOne(claimed, event, counts, origin, deps);
  } catch (trouble) {
    console.error(`link watch: ${event}: ${String(trouble?.message || trouble).slice(0, 160)}`);
    return { state: "failed" };
  }
}

/// The hourly knock's part (api/people.js knock): each watch with something waiting and its last mail a day
/// old gets one summary. {links: [{id, state}]}.
export async function sendLinkSummaries({ origin = "", deps = DEPS } = {}) {
  const done = [];
  if (!(await watchReady(deps).catch(() => false))) return { links: done };
  const dayAgo = new Date(deps.now() - DAY_MS).toISOString();
  // Never mailed too: a first mail that failed gave its day back ([giveBack]) and waits here for its next try.
  const due = await deps.db(`link_watch?waiting=is.true&off_at=is.null&or=(mailed_at.is.null,mailed_at.lt."${dayAgo}")`
    + `&select=${WATCH}&order=mailed_at.asc&limit=${SUMMARIES_A_KNOCK}`).catch(() => []);
  for (const watch of Array.isArray(due) ? due : []) {
    try {
      const counts = await countsOf(watch.model, deps);
      const came = since(watch, counts);
      if (came.opens + came.versions === 0) {
        await deps.db(`link_watch?model=eq.${watch.model}`, { method: "PATCH", body: { waiting: false } });
        done.push({ id: watch.model, state: "nothing" });
        continue;
      }
      const claimed = await claimDay(watch, counts, deps);
      if (!claimed) continue;
      // Never mailed before (its first mail failed): that one's own words, an open or a version, not "since
      // our last email" (kindOf makes it a summary all the same where more than one came).
      const event = watch.mailed_at ? "summary" : came.versions ? "remixed" : "opened";
      const sent = await mailOne(claimed, event, counts, origin, deps);
      done.push({ id: watch.model, state: sent.state });
    } catch (trouble) {
      console.error(`link watch: summary: ${String(trouble?.message || trouble).slice(0, 160)}`);
      done.push({ id: watch.model, state: "failed" });
    }
  }
  return { links: done };
}

// ---------------------------------------------------------------------------
// The ops (api/share.js routes them).

/// GET ?op=watch&id=X (session, [claims]).
export async function watchRead(request, response, { claims }) {
  response.setHeader("Cache-Control", "private, no-store");
  const id = String(request.query?.id || "");
  if (!ID.test(id)) throw new Unacceptable("name a link: ?id=<ten characters>");
  if (!(await watchReady())) return response.status(200).json({ id, ready: false, watching: false, email: claims.email || "" });
  const [model] = await db(`shared_models?id=eq.${id}&select=owner`);
  if (!model) throw new Unacceptable("No model at that link.", 404);
  if (model.owner !== claims.sub) throw new Unacceptable(NOT_YOURS, 403);
  const [watch] = await db(`link_watch?model=eq.${id}&select=account,off_at`);
  return response.status(200).json({ id, ready: true,
    watching: Boolean(watch && !watch.off_at && watch.account === claims.sub), email: claims.email || "" });
}

/// POST ?op=watch {id, on, claim?} (session, [claims]); [adopt](account, claim) adopts this browser's links
/// as op=adopt does, answering the ids it moved.
export async function watchWrite(request, response, { claims, adopt }) {
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const id = String(body.id || "");
  if (!ID.test(id)) throw new Unacceptable("name a link: id, ten characters");
  if (typeof body.on !== "boolean") throw new Unacceptable("say on: true or on: false");
  if (!(await watchReady())) throw new Unacceptable(NOT_YET, 503);
  let [model] = await db(`shared_models?id=eq.${id}&select=owner`);
  if (!model) throw new Unacceptable("No model at that link.", 404);
  let adopted = [];
  const claim = String(body.claim || "");
  if (model.owner !== claims.sub && CLAIM.test(claim)) {
    adopted = await adopt(claims.sub, claim);
    [model] = await db(`shared_models?id=eq.${id}&select=owner`);
  }
  if (!model || model.owner !== claims.sub) throw new Unacceptable(NOT_YOURS, 403);
  const [watch] = await db(`link_watch?model=eq.${id}&select=${WATCH}`);
  if (body.on) {
    // From now: what came before the ask is not news.
    const counts = await countsOf(id);
    const fresh = { account: claims.sub, off_at: null, waiting: false, mailed_at: null,
      views_mailed: counts.views, remixes_mailed: counts.remixes, asker: askerKey(request, id) };
    if (!watch) await db("link_watch", { method: "POST", body: { model: id, asked_at: new Date().toISOString(), ...fresh } });
    else if (watch.off_at || watch.account !== claims.sub) await db(`link_watch?model=eq.${id}`, { method: "PATCH", body: fresh });
    else await db(`link_watch?model=eq.${id}`, { method: "PATCH", body: { asker: askerKey(request, id) } });
  } else if (watch && !watch.off_at) {
    await db(`link_watch?model=eq.${id}`, { method: "PATCH", body: { off_at: new Date().toISOString(), waiting: false } });
  }
  return response.status(200).json({ id, watching: body.on, adopted, email: claims.email || "" });
}

/// GET or POST ?op=watch_off&id=X&a=ACCOUNT&t=TOKEN: the mail's unsubscribe. GET answers a page saying so;
/// POST (a mail client's one click) a line of JSON. HEAD unsubscribes nobody.
export async function watchOff(request, response, { origin }) {
  response.setHeader("Cache-Control", "no-store");
  response.setHeader("X-Robots-Tag", "noindex");
  const id = String(request.query?.id || "");
  const account = String(request.query?.a || "");
  const ok = ID.test(id) && UUID.test(account) && tokenOk(id, account, request.query?.t);
  const page = request.method === "GET" || request.method === "HEAD";
  if (!ok) {
    if (!page) return response.status(400).json({ error: "This unsubscribe link is not whole." });
    return response.status(400).setHeader("Content-Type", "text/html; charset=utf-8")
      .send(offPage({ origin, said: "This unsubscribe link is not whole. Copy all of it from the email, or turn the email "
        + "off from Share in the studio." }));
  }
  const [model] = await db(`shared_models?id=eq.${id}&select=name`).catch(() => []);
  const name = String(model?.name || "").trim() || "your model";
  if (request.method !== "HEAD" && (await watchReady())) {
    await db(`link_watch?model=eq.${id}&account=eq.${account}&off_at=is.null`, { method: "PATCH",
      body: { off_at: new Date().toISOString(), waiting: false } });
  }
  if (!page) return response.status(200).json({ id, watching: false });
  return response.status(200).setHeader("Content-Type", "text/html; charset=utf-8")
    .send(offPage({ origin, said: `You will get no more email about “${name}”.`, id }));
}

function offPage({ origin, said, id = "" }) {
  const { header, footer, head } = siteChrome("en");
  const site = String(origin || "").replace(/\/+$/, "");
  return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<meta name="robots" content="noindex">
<title>Email about a link · Brickworks</title>
<link rel="icon" href="/icon.svg" type="image/svg+xml">
${head}
<link rel="stylesheet" href="${STYLES.site}">
<link rel="stylesheet" href="${STYLES.directory}">
<script src="/follow.js" type="module"></script>
</head>
<body>
${header}
<main id="main" class="wrap">
<h1>${escapeHtml(said)}</h1>
<p>${id ? "Your link still works, and anyone with it can still open it. To be told again, open Share on it in the studio "
    + "and press Email me." : ""}</p>
${id ? `<p><a href="${escapeHtml(`${site}/m/${id}`)}">See its page</a></p>` : ""}
</main>
${footer}
</body>
</html>`;
}
