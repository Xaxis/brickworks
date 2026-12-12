// Plans, coming soon (2026-10-28): who would use Pro, from the interest
// form on /plans (web/plans.html, web/plans.js).
//
//   POST /api/plans   {email, plan, billing, note}
//                     plan "pro" (kept as "plus", PLANS below), billing
//                     "monthly" or "yearly", note one line of at most 200
//                     characters, or none. {said}, the same words whether
//                     the address was there already or not: a second entry
//                     for the same plan changes the first
//                     (supabase/plan_interest.sql), and whether somebody
//                     left one is nobody else's to learn.
//   POST /api/plans   {email, forget: true}
//                     every entry of that address deleted ("Take my email
//                     off"). {said}, the same words whether there were any.
//
// 422 with why for anything else; 429 when one place has sent ten in the
// hour; 503 before the file is applied, or when the database cannot be
// asked. Nothing here takes money and nothing is sent to the address: the
// owner writes once, when the plan opens, and until then reads only the
// counts (tools/plan_interest.py). Where a request came from is kept only
// as a key nobody can turn back into the address, for a day, to count it.
//
// And the plans themselves, from Admission (api/_billing.js), only while
// BRICKWORKS_BILLING is test or live; off, a GET is refused as it always
// was:
//
//   GET /api/plans           what Free and Pro offer, and whether Pro is
//                            for sale: {billing, free, pro, forSale}
//   GET /api/plans?op=plan   the signed-in account's own (a session, as
//                            "Authorization: Bearer …"): {billing,
//                            standing, plan, owner, savedModels: {limit,
//                            kept}, commercialUse, subscription,
//                            freshness}:
//                            the most models the plan keeps with the
//                            account (null for no limit) and how many it
//                            keeps now (null when that cannot be read);
//                            nothing of AI, which no plan limits. 401
//                            without one.
//                            &fresh=1 asks Admission again past what is
//                            kept: back from Checkout, until Stripe's word
//                            has reached it.
//
// And the way to pay for Pro (docs/PLANS.md U3), POSTs with an op, asked
// before the interest form's (which has none), again only while billing is
// on; off, each is the interest form's, refused as it always was:
//
//   POST /api/plans?op=checkout  signed in, {interval: "month" or "year",
//                                consent: true, amount}: where to pay,
//                                {url, kind}: Stripe Checkout, or for one
//                                who pays already the portal to change
//                                plan. 422 without the renewal terms agreed
//                                (consent); the agreement is kept before
//                                anything else (supabase/plan_consents.sql),
//                                or nobody goes on. 409 when Pro is not on
//                                sale, the account has Pro without paying,
//                                or [amount], the price the page showed,
//                                is not the price.
//   POST /api/plans?op=portal    signed in, {flow}: Stripe's billing
//                                portal, {url}; [flow] "cancel" or
//                                "payment_method_update" goes straight to
//                                that. 409 for an account that never paid.
//   POST /api/plans?op=webhook   Admission's events, signed with
//                                ADMISSION_WEBHOOK_SECRET (404 without one,
//                                400 for one it did not sign):
//                                customer.updated forgets what is kept of
//                                that account, on every instance, so its
//                                next request reads its new plan.
//
// Checkout and the portal come back to /settings#plan on this site
// (returnOrigin): ?billing=done, cancelled or portal says from where.
//
// And the beta (api/_beta.js, supabase/beta.sql), answered in every mode,
// BRICKWORKS_BETA deciding it:
//
//   GET  /api/plans?op=beta        {beta: off}, or {beta: open, spots, pool,
//                                  early, test, application}: the spots left,
//                                  and signed in, whether you are a tester
//                                  (tester, state, joined_at, welcome) and
//                                  where your month stands (month)
//   POST /api/plans?op=beta        signed in, the form ("tell us about you"):
//                                  kept, and emailed; it joins the testers too
//   POST /api/plans?op=beta_join   signed in, {via}: a tester at once
//   POST /api/plans?op=beta_leave  signed in: not a tester, never welcomed again
//   GET  /api/plans?op=beta_spots  {beta: off} or {beta: open, cap, left},
//                                  signed out and cached a minute
//   GET  /api/plans?op=beta_daily  Vercel's cron (/api/plans/beta-daily),
//                                  feedback's sweep with it
//   GET  /api/plans?op=beta_hub    a tester's: what is new to try, the known
//                                  issues and the early features
//                                  (api/_early.js); 403 for anyone else
//   GET  /api/plans?op=notice      the notice on every page, set from the
//                                  owner's console (console3,
//                                  api/_console_switches.js), or null;
//                                  anybody's, kept a minute at the CDN
//   GET  /api/plans?op=phone       the numbers a phone is warned by before
//                                  the studio opens (api/_phone.js): set in
//                                  the console's Switches, else measured;
//                                  anybody's, kept a minute at the CDN
//   GET  /api/plans?op=social_due  Vercel's cron (/api/plans/social-due,
//                                  every quarter hour): the owner's scheduled
//                                  sends whose time came, and the desk's look
//                                  for what came in (api/_social.js)
//   POST /api/plans?op=social_visit {campaign, nonce, path, source}: a page
//                                  opened from a sent post's link
//                                  (web/theme.js); always 204
//   POST /api/plans?op=tally       a visit's counts (web/tally.js), and GET
//                                  ?op=tally_daily, Vercel's cron
//                                  (/api/plans/tally-daily): api/_analytics.js
//   GET  /api/plans?op=owner_notify Vercel's cron (/api/plans/owner-notify,
//                                  every five minutes): the owner's
//                                  notifications mailed as they set them
//                                  (api/_notify.js)
//   POST /api/plans?op=notify_off  {event, pool, token}: one kind of the
//                                  owner's notifications turned off by a
//                                  mail's one-click link (404 unless the
//                                  pool's own key signed it)
//   GET  /api/plans?op=announce_due Vercel's cron (/api/plans/announce-due):
//                                  the owner's scheduled announcements whose
//                                  time came, and their mail (api/_announce.js)
//   GET  /api/plans?op=weekly_draft Vercel's cron (/api/plans/weekly-draft,
//                                  Mondays): the week's mail drafted for the
//                                  owner's press, never sent (api/_weekly.js)
//   POST /api/plans?op=notice_hide {id}, GET ?op=notice_hidden&id=N: the
//                                  notice hidden by a person signed in, in
//                                  each of their browsers (web/notice.js)
//
// And feedback (api/_feedback.js, supabase/feedback.sql), from anywhere,
// signed in or out:
//
//   POST /api/plans?op=feedback    a report: {id, beta, attached, said}
//   GET  /api/plans?op=feedback    signed in, your own and where each stands
//   POST /api/plans?op=crash       the studio's page, once when its engine
//                                  traps: {id}; 429 past the rate (api/_crash.js)
//
// The desktop app is free (the owner, 2026-11-02, docs/PLANS.md): no plan
// gates a download or a start. Its files are the public release assets
// /releases.json names, and the paid desktop built dark here before (a
// gated download, a signed token the app checked at start) is gone.

import { noted } from "./_noted.js";
import { afterAnswer } from "./_after.js";
import { createHmac } from "node:crypto";
import { AdmissionError, AdmissionUnavailable, verifyWebhook, WebhookError } from "./_admission.js";
import { rawOf } from "./_raw.js";
import { AuthError, bearer, verify } from "./_auth.js";
import {
  admission, agreed, billingMode, charge, currentOffer, entitlementOf, mostModels, reportOwner, returnOrigin,
} from "./_billing.js";
import { betaDaily, betaHub, betaJoin, betaLeave, betaRoute, betaSpots } from "./_beta.js";
import { feedbackRoute } from "./_feedback.js";
import { crashRoute } from "./_crash.js";
import { noticeShown } from "./_console_switches.js";
import { phoneShown } from "./_phone.js";
import { socialDueRoute, socialVisit } from "./_social.js";
import { tallyDaily, tallyRoute } from "./_analytics.js";
import { notifyDueRoute, notifyOffRoute, raise } from "./_notify.js";
import { scopeOf } from "./_settings.js";
import { announceDueRoute, noticeHidden, noticeHide } from "./_announce.js";
import { db, dbConfigured } from "./_db.js";

// Pro is the one paid plan since 2026-10-29 (docs/PLANS.md, section 1).
// The table allows only the two the page first asked about, Plus and
// Creator, and both mean Pro now (section 9), so Pro is kept as 'plus':
// no SQL, and the counts read as they did (tools/plan_interest.py).
export const PLANS = { pro: "plus" };
export const BILLING = ["monthly", "yearly"];
export const NOTE_MOST = 200;
// As api/otp.js takes an address: something, an @, something with a dot.
const EMAIL = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;
export const KEPT = "Thanks. We will write to you once, when it opens, and not before.";
export const GONE = "Done: that address is not on the list for any plan.";

class Refusal extends Error {}

/// What [body] asks for, checked: {email, plan, billing, note}, or
/// {email, forget: true}; a Refusal saying what is wrong in words a person
/// can act on.
export function entryOf(body) {
  const email = typeof body?.email === "string" ? body.email.trim().toLowerCase() : "";
  if (!EMAIL.test(email) || email.length > 320) throw new Refusal("That is not an email address.");
  if (body?.forget === true) return { email, forget: true };
  const asked = String(body?.plan || "");
  if (!Object.hasOwn(PLANS, asked)) throw new Refusal("Choose Pro.");
  const plan = PLANS[asked];
  const billing = String(body?.billing || "");
  if (!BILLING.includes(billing)) throw new Refusal("Choose monthly or yearly.");
  if (body?.note !== undefined && body?.note !== null && typeof body.note !== "string") {
    throw new Refusal("The note is a line of words.");
  }
  // One printable line, its runs of space made one.
  const note = String(body?.note || "").replace(/[\u0000-\u001f\u007f​-‏‪-‮⁦-⁩]+/g, " ")
    .replace(/\s+/g, " ").trim();
  if (note.length > NOTE_MOST) throw new Refusal(`The note is at most ${NOTE_MOST} characters; that is ${note.length}.`);
  return { email, plan, billing, note };
}

/// Where [request] came from, as a key only this server can make, the same
/// all day: the address itself is never kept.
export function placeOf(request, secret = process.env.VIEW_SECRET || process.env.SUPABASE_SECRET_KEY || "") {
  const headers = request.headers || {};
  const address = String(headers["x-real-ip"] || String(headers["x-forwarded-for"] || "").split(",")[0]).trim()
    || request.socket?.remoteAddress || "";
  return createHmac("sha256", `plans:${secret}`).update(address).digest("hex").slice(0, 32);
}

function bodyOf(request) {
  if (typeof request.body !== "string") return request.body || {};
  try {
    return JSON.parse(request.body);
  } catch {
    return {};
  }
}

const say = (response, status, error) => response.status(status).json({ error });
const rpc = (name, body) => db(`rpc/${name}`, { method: "POST", body });

/// The signed-in account's claims, or null with the refusal sent.
async function signedIn(request, response) {
  try {
    return await verify(bearer(request), request);
  } catch (trouble) {
    if (trouble instanceof AuthError) {
      say(response, trouble.status, trouble.message);
      return null;
    }
    throw trouble;
  }
}

/// A GET while billing is on: the offer, or the signed-in account's plan,
/// the owner's reported to Admission first.
async function planned(request, response) {
  const op = String(request.query?.op || "");
  if (op === "") return response.status(200).json(await currentOffer());
  if (op !== "plan") return say(response, 404, "GET /api/plans, or /api/plans?op=plan signed in");
  const claims = await signedIn(request, response);
  if (!claims) return response;
  await reportOwner(claims);
  if (request.query?.fresh === "1") await admission().forget(claims.sub);
  const [e, kept] = await Promise.all([entitlementOf(claims.sub), modelsKept(claims.sub)]);
  return response.status(200).json({ ...e, savedModels: { limit: mostModels(e), kept } });
}

/// How many models [userId] keeps with the account now
/// (supabase/account_models_delete.sql), or null when that cannot be read.
async function modelsKept(userId) {
  try {
    const kept = await db("rpc/account_models_kept", { method: "POST", body: { p_owner: userId } });
    return Number.isInteger(kept?.models) ? kept.models : null;
  } catch {
    return null;
  }
}

export const INTERVALS = ["month", "year"];
const FLOWS = ["cancel", "payment_method_update"];
const PAID = ["checkout", "portal", "webhook"];
const TRY_AGAIN = "Billing cannot be reached just now. Try again in a minute.";
const NOT_FOR_SALE = "Pro is not on sale yet. Try again soon.";
export const NEVER_PAID = "There is no billing to manage: this account has never paid for Pro.";
export const NO_CONSENT = "Tick the box to agree that Pro renews until you cancel.";

/// The agreement could not be kept, so nobody goes on to pay.
class NotKept extends Error {}

/// Where to pay for Pro: Checkout, once the renewal terms are agreed and
/// the agreement kept.
async function checkout(request, response, claims) {
  const body = bodyOf(request);
  const interval = INTERVALS.includes(body?.interval) ? body.interval : null;
  if (!interval) return say(response, 422, "Choose monthly or yearly.");
  if (body?.consent !== true) return say(response, 422, NO_CONSENT);
  // Pro given, or the owner's: nothing to pay for. One who pays already is
  // sent on, and Admission sends them to the portal to change plan.
  const mine = await entitlementOf(claims.sub);
  if (mine.standing === "known" && (mine.owner || mine.plan?.key === "pro") && !mine.subscription) {
    return say(response, 409, "This account has Pro already, with nothing to pay.");
  }
  const offer = await currentOffer();
  const amount = offer.pro.prices[interval];
  if (!offer.forSale || !Number.isInteger(amount)) return say(response, 409, NOT_FOR_SALE);
  if (body.amount !== undefined && body.amount !== amount) {
    return say(response, 409, `The price is ${charge(amount, offer.pro.currency, interval)} now. `
      + "Read the terms again, and agree to that price to go on.");
  }
  try {
    await agreed(claims.sub, interval, amount, offer.pro.currency);
  } catch (trouble) {
    throw new NotKept(String(trouble?.message || trouble));
  }
  const origin = returnOrigin(request);
  const email = String(claims.email || "");
  const { url, kind } = await admission().checkout({
    customerId: claims.sub,
    // Prefills Checkout; an orangecheck account's address is made up.
    ...(email && !/@oc\.brickworks\.diy$/i.test(email) ? { email } : {}),
    plan: "pro",
    interval,
    returnUrl: `${origin}/settings?billing=done#plan`,
    cancelUrl: `${origin}/settings?billing=cancelled#plan`,
  });
  return response.status(200).json({ url, kind });
}

/// Stripe's billing portal, for an account that has paid: the card,
/// invoices, monthly or yearly, cancelling.
async function portal(request, response, claims) {
  const body = bodyOf(request);
  const flow = body?.flow ?? undefined;
  if (flow !== undefined && !FLOWS.includes(flow)) return say(response, 422, "That is not something billing does.");
  const mine = await entitlementOf(claims.sub);
  if (mine.standing === "known" && !mine.subscription) return say(response, 409, NEVER_PAID);
  const { url } = await admission().portal({
    customerId: claims.sub,
    returnUrl: `${returnOrigin(request)}/settings?billing=portal#plan`,
    ...(flow ? { flow } : {}),
  });
  return response.status(200).json({ url });
}

// Events heard on this instance, so one sent twice is acted on once.
// Forgetting twice changes nothing, so an instance that missed the first
// does no harm by acting on the second.
const heardEvents = new Set();

/// Admission's word that something changed (its ADR-0008).
async function webhook(request, response) {
  const secret = String(process.env.ADMISSION_WEBHOOK_SECRET || "").trim();
  if (!secret) return say(response, 404, "This deployment takes no webhook.");
  const raw = await rawOf(request);
  if (raw === null) return say(response, 400, "That is not from Admission.");
  let event;
  try {
    event = await verifyWebhook(raw, String(request.headers?.["admission-signature"] || ""), secret);
  } catch (trouble) {
    if (trouble instanceof WebhookError) return say(response, 400, "That is not from Admission.");
    throw trouble;
  }
  const a = admission();
  const id = String(event?.id || "");
  if (heardEvents.has(id)) return response.status(200).json({ heard: "again" });
  heardEvents.add(id);
  if (heardEvents.size > 1000) heardEvents.delete(heardEvents.values().next().value);
  // The other mode's event is not this deployment's to act on.
  if (event.mode === a.mode && event.type === "customer.updated" && typeof event.data?.customerId === "string") {
    await a.forget(event.data.customerId);
    const told = planTold(event);
    if (told) {
      // After the answer (api/_after.js): Admission never waits on it.
      afterAnswer(() => raise("plan", { scope: scopeOf(request), test: event.mode !== "live", key: id.slice(0, 200),
        account: /^[0-9a-f-]{36}$/.test(event.data.customerId) ? event.data.customerId : null, detail: told }), "plans: webhook");
    }
  }
  return response.status(200).json({ heard: String(event.type || "") });
}

/// What Admission's [event] says for the owner's notifications (api/_notify.js):
/// a plan bought, changed or cancelled, a payment failed, or a plan ended;
/// null for what is not theirs to hear (a renewal, a count, a comp). Read from
/// the customer's answer, as Admission asks: a first event can come before
/// it is paid.
export function planTold(event) {
  const reason = String(event?.data?.reason || "");
  const sub = event?.data?.customer?.subscription || null;
  const plan = String(sub?.plan || event?.data?.customer?.plan?.key || "").slice(0, 40) || null;
  const interval = sub?.interval === "year" || sub?.interval === "month" ? sub.interval : null;
  const status = String(sub?.status || "");
  const base = { plan, interval, mode: event.mode === "live" ? "live" : "test" };
  if (reason === "subscription.grace_ended") return { ...base, how: "grace" };
  if (reason === "subscription.ended") return { ...base, how: "ended" };
  if (reason !== "subscription.created" && reason !== "subscription.changed") return null;
  if (status === "past_due" || status === "unpaid") return { ...base, how: "failed" };
  if (status === "incomplete" || status === "incomplete_expired") return null;
  if (sub?.endsAt) return { ...base, how: "cancelling", ends: String(sub.endsAt).slice(0, 30) };
  return { ...base, how: reason === "subscription.created" ? "bought" : "changed" };
}

/// What went wrong on the way to Stripe, in words a person can act on.
function refusedPaying(response, op, trouble) {
  if (trouble instanceof AdmissionUnavailable) return say(response, 503, TRY_AGAIN);
  if (trouble instanceof NotKept) {
    console.error(`plans: consent: ${trouble.message.slice(0, 120)}`);
    // PostgREST answers 404 for a function that is not there: before the file.
    return say(response, 503, /: 404$/.test(trouble.message) ? "Paying for Pro is not open here yet."
      : "That did not go just now. Try again in a minute.");
  }
  if (trouble instanceof AdmissionError) {
    if (trouble.code === "plan_not_for_sale" || trouble.code === "no_price") return say(response, 409, NOT_FOR_SALE);
    if (trouble.code === "no_stripe_customer") return say(response, 409, NEVER_PAID);
    if (trouble.code === "no_subscription") return say(response, 409, "There is no subscription to cancel.");
    console.error(`billing: ${op}: ${trouble.code}: ${String(trouble.message).slice(0, 120)}`);
    return say(response, 503, TRY_AGAIN);
  }
  throw trouble;
}

/// A POST with one of the ops above while billing is on.
async function paying(request, response, op) {
  if (op === "webhook") return webhook(request, response);
  const claims = await signedIn(request, response);
  if (!claims) return response;
  try {
    return await (op === "checkout" ? checkout : portal)(request, response, claims);
  } catch (trouble) {
    return refusedPaying(response, op, trouble);
  }
}

async function handler(request, response) {
  // Asked only by the site's own page: no cross-origin answer, and nothing
  // kept by any cache.
  response.setHeader("Cache-Control", "no-store");
  const op = String(request.query?.op || "");
  if (op === "beta") return betaRoute(request, response);
  if (op === "beta_join") return betaJoin(request, response);
  if (op === "beta_leave") return betaLeave(request, response);
  if (op === "feedback") return feedbackRoute(request, response, placeOf(request));
  if (op === "crash") return crashRoute(request, response, placeOf(request));
  if (request.method === "GET" && op === "beta_spots") return betaSpots(request, response);
  if (request.method === "GET" && op === "beta_hub") return betaHub(request, response);
  if (request.method === "GET" && op === "beta_daily") return betaDaily(request, response);
  if (request.method === "GET" && op === "notice") return noticeShown(request, response);
  if (request.method === "GET" && op === "phone") return phoneShown(request, response);
  if (request.method === "GET" && op === "social_due") return socialDueRoute(request, response);
  if (request.method === "POST" && op === "social_visit") return socialVisit(request, response);
  // How the site and the studio are used (insights, api/_analytics.js).
  if (op === "tally") return tallyRoute(request, response);
  if (request.method === "GET" && op === "tally_daily") return tallyDaily(request, response);
  if (request.method === "GET" && op === "owner_notify") return notifyDueRoute(request, response);
  if (op === "notify_off") return notifyOffRoute(request, response);
  if (request.method === "GET" && op === "announce_due") return announceDueRoute(request, response);
  // This week's draft (weekly, api/_weekly.js): read only for its own run.
  if (request.method === "GET" && op === "weekly_draft") return (await import("./_weekly.js")).weeklyDraftRoute(request, response);
  if (request.method === "POST" && op === "notice_hide") return noticeHide(request, response);
  if (request.method === "GET" && op === "notice_hidden") return noticeHidden(request, response);
  if (request.method === "GET" && billingMode() !== "off") return planned(request, response);
  if (request.method === "POST" && PAID.includes(op) && billingMode() !== "off") return paying(request, response, op);
  if (request.method !== "POST") return say(response, 405, "POST {email, plan, billing, note} or {email, forget: true}");
  let entry;
  try {
    entry = entryOf(bodyOf(request));
  } catch (trouble) {
    if (trouble instanceof Refusal) return say(response, 422, trouble.message);
    throw trouble;
  }
  if (!dbConfigured()) return say(response, 503, "The form is not open here yet.");
  try {
    if ((await rpc("plan_interest_may", { p_who: placeOf(request) })) !== true) {
      return say(response, 429, "That is a lot from one place in an hour. Try again later.");
    }
    if (entry.forget) {
      await rpc("plan_interest_forget", { p_email: entry.email });
      return response.status(200).json({ said: GONE });
    }
    await rpc("plan_interest_note", { p_email: entry.email, p_plan: entry.plan, p_billing: entry.billing,
      p_note: entry.note });
    return response.status(200).json({ said: KEPT });
  } catch (trouble) {
    const message = String(trouble?.message || trouble);
    console.error(`plans: ${message.slice(0, 120)}`);
    // PostgREST answers 404 for a function that is not there: before the file.
    if (/: 404$/.test(message)) return say(response, 503, "The form is not open yet. Try again soon.");
    return say(response, 503, "That did not go just now. Try again in a minute.");
  }
}

// Each 5xx kept for the owner's server-errors notification (api/_noted.js).
export default noted("plans", handler);
