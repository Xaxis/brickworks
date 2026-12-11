// Share with no account: an unlisted link from this browser (uxfixW, 2026-12-11; uxaudit10's eleventh line,
// the lead's decision; supabase/unlisted_links.sql). In 28 days 163 landed, 17 put a part down, 1 saved and 0
// shared, and 0 of 37 new accounts shared: Share's one button was "Sign in to publish". Now a signed-out press
// publishes the model by link only (api/share.js ?op=unlisted), as an ordinary shared model that is never
// listed, credited to nobody, owned by the one account kept for these links ([linksOwner]); the browser keeps
// a claim key, and a sign-in there adopts its links into the account (?op=adopt). The site's owner lists them
// and takes any down from /admin (api/admin.js unlisted_down).
//
// What is kept of the stranger: nothing personal. The SHA-256 of the claim key on the link (so only that
// browser adopts it), and, for a day, a keyed hash of that key and of the address each link was made from
// (to count them, [mayMake]); never the key, never the address, no name, no email.

import { createHash, createHmac } from "node:crypto";
import { db, reach } from "./_db.js";
import { isTestAccount } from "./_auth.js";

/// How many links with no account one browser (device) and one address may make or update, an hour and a
/// day. A person sharing their first house shares it once or twice; a school's network many times over.
export const LIMITS = { device: { hour: 5, day: 20 }, address: { hour: 20, day: 60 } };
const HOUR_MS = 3600 * 1000;
const DAY_MS = 24 * HOUR_MS;

/// A browser's claim key: 64 hex digits it made itself (src/net/shared_models.gd claim_key).
export const CLAIM = /^[0-9a-f]{64}$/;

/// The refusals of [mayMake], in words a person reads in the share panel.
export const LIMIT_SAID = {
  device_hour: `This browser has made ${LIMITS.device.hour} links in the last hour, the most without an account. `
    + "Try again in an hour, or sign in to share more.",
  device_day: `This browser has made ${LIMITS.device.day} links today, the most without an account. `
    + "Try again tomorrow, or sign in to share more.",
  address_hour: "Many links were made from this network in the last hour. Try again in an hour, or sign in to share.",
  address_day: "Many links were made from this network today. Try again tomorrow, or sign in to share.",
};

/// Said while supabase/unlisted_links.sql is not applied: the panel then offers the sign-in, as before.
export const NOT_YET = "Sharing without an account is not open here yet: sign in to share.";

/// The address the links' own account has: unlisted-links@brickworks.diy, or what UNLISTED_OWNER_EMAIL
/// names (a check's own, at a Resend test address, so what it makes is a test model).
export const ownerEmail = () => String(process.env.UNLISTED_OWNER_EMAIL || "unlisted-links@brickworks.diy")
  .trim().toLowerCase();

/// Whether [user] (a GoTrue user, as the admin API gives one) is the links' own account, which is never a
/// person: its app_metadata says so from the moment it is made ([linksOwner]), and only the server's key
/// can set app_metadata. Left out of every list of people and every count of accounts (api/_console.js
/// allUsers, api/admin.js report, api/_console_people.js person). SQL finds it the same way:
/// auth.users.raw_app_meta_data->>'unlisted_links' = 'true'.
export const isLinksAccount = (user) => user?.app_metadata?.unlisted_links === true;

/// Whether [email] is the links' account's address: no mail is ever sent to it and no code is ever made for
/// it (api/otp.js), whatever a list says ([mailable]).
export const isLinksAddress = (email) => String(email || "").trim().toLowerCase() === ownerEmail();

/// [addresses] (strings, or rows with an email) without the links' account's: what every sender that mails
/// an account's address takes from its list before it sends (api/_announce.js, _comments.js, _beta.js,
/// _oc.js).
export function mailable(addresses) {
  return (addresses || []).filter((one) => !isLinksAddress(typeof one === "string" ? one : one?.email));
}

const keyed = (text) => createHmac("sha256", String(process.env.SUPABASE_SECRET_KEY || "")).update(text).digest("hex");

/// What a link keeps of [claim]: its SHA-256, which nobody turns back into the key.
export const claimHash = (claim) => createHash("sha256").update(`unlisted:${claim}`).digest("hex");
/// The browser, for counting: [claim] keyed with this server's secret.
export const deviceOf = (claim) => keyed(`device:${claim}`);
/// The address a request came from, keyed (Vercel writes x-forwarded-for itself), or "" for none: never the
/// address.
export function addressOf(request) {
  const headers = request.headers || {};
  const said = String(headers["x-real-ip"] || String(headers["x-forwarded-for"] || "").split(",")[0]).trim();
  return said ? keyed(`address:${said}`) : "";
}

/// Whether supabase/unlisted_links.sql is here: asked once an instance, until it answers yes.
let ready = false;
export async function unlistedReady() {
  if (ready) return true;
  try {
    await db("unlisted_links?select=model&limit=1");
    ready = true;
  } catch (trouble) {
    if (!/: 404$|42P01|does not exist/.test(String(trouble?.message || ""))) throw trouble;
  }
  return ready;
}

const authBase = () => `${String(process.env.SUPABASE_URL || "").replace(/\/+$/, "")}/auth/v1`;
const serverHeaders = () => {
  const secret = process.env.SUPABASE_SECRET_KEY || "";
  return { apikey: secret, authorization: `Bearer ${secret}`, "content-type": "application/json" };
};

async function accountAt(email) {
  const reply = await reach("auth GET admin/users", 10,
    `${authBase()}/admin/users?page=1&per_page=50&filter=${encodeURIComponent(email)}`, { headers: serverHeaders() });
  const body = await reply.json().catch(() => ({}));
  return (body.users || []).find((one) => String(one.email || "").toLowerCase() === email) || null;
}

let owner = null;
/// The account that holds the links made with no account: {id, email, test}. Found by its address, or made
/// with the admin API the first time a link is shared (confirmed, no password, nobody signs in as it: a code
/// for its address goes to a mailbox nobody reads), and kept for the life of the instance. Its models are test
/// models when its address is a Resend test address (a check's, UNLISTED_OWNER_EMAIL).
export async function linksOwner() {
  if (owner) return owner;
  const email = ownerEmail();
  let found = await accountAt(email);
  if (!found) {
    const reply = await reach("auth POST admin/users", 10, `${authBase()}/admin/users`, {
      method: "POST", headers: serverHeaders(),
      body: JSON.stringify({ email, email_confirm: true, app_metadata: { unlisted_links: true } }) });
    const made = await reply.json().catch(() => ({}));
    // Made by another instance at the same moment: then it is there to find.
    found = reply.ok && made?.id ? made : await accountAt(email);
  }
  if (!found?.id) throw new Error("unlisted: the links' account could not be found or made");
  owner = { id: found.id, email, test: isTestAccount({ email }) };
  return owner;
}

/// Whether one more link may be made or updated with no account from [device] and [address] now: "ok", and
/// it is counted; or the limit it met ("device_hour", "device_day", "address_hour", "address_day"), and
/// nothing is. Counts older than a day go now and then.
export async function mayMake(device, address) {
  const now = Date.now();
  const dayAgo = new Date(now - DAY_MS).toISOString();
  const whose = address ? `or=(device.eq.${device},address.eq.${address})` : `device=eq.${device}`;
  const rows = await db(`unlisted_shares?${whose}&at=gte.${dayAgo}&select=device,address,at`);
  const within = (row, ms) => Date.parse(row.at) >= now - ms;
  const mine = rows.filter((row) => row.device === device);
  const here = address ? rows.filter((row) => row.address === address) : [];
  if (mine.filter((row) => within(row, HOUR_MS)).length >= LIMITS.device.hour) return "device_hour";
  if (mine.length >= LIMITS.device.day) return "device_day";
  if (here.filter((row) => within(row, HOUR_MS)).length >= LIMITS.address.hour) return "address_hour";
  if (here.length >= LIMITS.address.day) return "address_day";
  await db("unlisted_shares", { method: "POST", body: { device, address } });
  if (Math.random() < 0.05) await db(`unlisted_shares?at=lt.${dayAgo}`, { method: "DELETE" }).catch(() => {});
  return "ok";
}

/// The link [id] if this browser ([claim]) made it and may still update it: not adopted into an account, not
/// taken down. Else null, and its next share makes a link of its own.
export async function ownLink(id, claim) {
  const rows = await db(`unlisted_links?model=eq.${id}&select=model,claim,claimed_at,taken_down_at`);
  const link = rows[0];
  return link && link.claim === claimHash(claim) && !link.claimed_at && !link.taken_down_at ? link : null;
}

/// The links made with no account, newest first, for the console (api/admin.js ?op=unlisted): each with its
/// model's name, parts, whether it is still shared, adopted or taken down. [tests]: the checks' own.
export async function unlistedLinks(tests = false, most = 200) {
  if (!(await unlistedReady())) return { ready: false, links: [] };
  const rows = await db(`unlisted_links?select=model,made_at,claimed_at,taken_down_at&order=made_at.desc&limit=${most}`);
  const ids = rows.map((row) => row.model);
  const models = ids.length ? await db(`shared_models?id=in.(${ids.join(",")})&select=id,name,parts,published,test`) : [];
  const byId = new Map(models.map((one) => [one.id, one]));
  const links = rows.filter((row) => byId.has(row.model) && Boolean(byId.get(row.model).test) === Boolean(tests))
    .map((row) => {
      const model = byId.get(row.model);
      return { id: row.model, name: model.name, parts: model.parts, made_at: row.made_at,
        shared: model.published === true && !row.taken_down_at, adopted: Boolean(row.claimed_at),
        taken_down_at: row.taken_down_at };
    });
  return { ready: true, limits: LIMITS, links };
}
