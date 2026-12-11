// The owner's mail desk (mailer1, 2026-12-09; docs/ANNOUNCE.md § The desk,
// supabase/mail_desk.sql): an announcement's email designed in blocks, in the
// site's one template (api/_mail_template.js), previewed as it is sent, tried
// on the owner's own address, and sent to an audience or to people picked by
// name, handle or email. Built on the announcements (api/_announce.js), never
// beside them: the press on the exact words (whose hash covers the design),
// the day's most, the fixed reach, and news mailed only to those who chose
// it, paced, with the daily most and the quota's stop.
//
//   POST /api/admin?op=announce_mail_view   {title, body, link, mail}: the mail as
//                                           it is sent, drawn now (not audited:
//                                           a preview is asked as the owner types)
//   POST /api/admin?op=announce_test        {id}: the kept draft's mail to the
//                                           owner's own address (the checks'
//                                           pool: Resend's test inbox), 10 an hour
//   POST /api/admin?op=announce_picture     {type, data}: a picture uploaded for
//                                           a mail, kept by its hash; its address
//   GET  /api/admin?op=announce_people&q=   people to pick, by name, handle or email
//   GET  /api/admin?op=announce_model&link= a model's card, by its link

import { createHash } from "node:crypto";
import { AuthError } from "./_auth.js";
import { db, reach, reachStorage } from "./_db.js";
import { cardOf } from "./_directory.js";
import { hrefOf, siteOrigin } from "./_mail_template.js";

/// The most a design holds, as mail_desk.sql's check (24,000 bytes) allows.
export const MOST_BLOCKS = 30;
export const MOST_PICKED = 500;
const MOST = { subject: 150, preheader: 200, heading: 200, paragraph: 2000, label: 60, alt: 200, caption: 200 };
const TYPES = ["heading", "paragraph", "button", "picture", "model", "divider"];
const MODEL_ID = /^[A-Za-z0-9_-]{4,40}$/;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
const PICTURE = { "image/png": "png", "image/jpeg": "jpg", "image/webp": "webp", "image/gif": "gif" };
const MOST_PICTURE = 2 * 1024 * 1024;
const BUCKET = "mail-pictures";
export const TESTS_AN_HOUR = 10;

const project = () => String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
const lengthOf = (words) => [...String(words ?? "")].length;

const chars = (...codes) => codes.map((code) => String.fromCharCode(code)).join("");
// Zero-width spaces and joiners, the word joiner, a byte-order mark and a
// soft hyphen; and the line ends a keyboard or a paste can make.
const INVISIBLE = new RegExp(`[${chars(0x200b, 0x200c, 0x200d, 0x2060, 0xfeff, 0xad)}]`, "g");
const LINE_ENDS = new RegExp(`\\r\\n?|[${chars(0x2028, 0x2029, 0x85)}]`, "g");

/// Words as kept: one form of each letter, no invisible characters, line
/// ends as \n; [one] on a single line.
function plain(given, one = false) {
  const words = String(given ?? "").normalize("NFC").replace(INVISIBLE, "")
    .replace(LINE_ENDS, "\n").replace(/[\u0000-\u0008\u000b-\u001f\u007f]/g, "");
  return one ? words.replace(/\s+/g, " ").trim() : words.split("\n").map((line) => line.replace(/[ \t]+/g, " ").trimEnd())
    .join("\n").replace(/\n{3,}/g, "\n\n").trim();
}

function words(given, most, what, { one = true, need = true } = {}) {
  if (given !== undefined && given !== null && typeof given !== "string") throw new AuthError(`${what} is to be words.`, 400);
  const kept = plain(given, one);
  if (need && !kept) throw new AuthError(`Give the ${what} its words, or take the block out.`, 400);
  if (lengthOf(kept) > most) throw new AuthError(`The ${what} is ${lengthOf(kept)} characters: at most ${most}.`, 400);
  return kept;
}

/// Where a mail may take a picture from: this site, or its own storage.
export function pictureOf(given, origin = siteOrigin()) {
  const typed = plain(given, true);
  const href = hrefOf(typed, origin);
  if (!href) throw new AuthError("A picture is a path on this site (/img/...), or an address of the site's own storage.", 400);
  const url = new URL(href);
  const own = [new URL(origin).host, project() ? new URL(project()).host : ""].filter(Boolean);
  if (!own.includes(url.host)) throw new AuthError("Pictures come from the site or its own storage: upload it, or use the site's address.", 400);
  return typed.startsWith("/") ? typed : href;
}

/// A link a button or a picture goes to: a path here, or https.
function linkOf(given, what) {
  const typed = plain(given, true);
  if (!typed) throw new AuthError(`Give the ${what} a link.`, 400);
  if (!hrefOf(typed, "https://brickworks.diy") || typed.startsWith("mailto:")) {
    throw new AuthError(`The ${what}'s link is a path here (/gallery) or an address that starts https://.`, 400);
  }
  return typed;
}

/// A model's id from what was typed: its link (brickworks.diy/m/ID) or the id.
export function modelIdOf(given) {
  const typed = plain(given, true);
  const id = /\/m\/([A-Za-z0-9_-]{4,40})(?:[?#/.]|$)/.exec(typed)?.[1] || (MODEL_ID.test(typed) ? typed : "");
  if (!MODEL_ID.test(id)) throw new AuthError("Name the model by its link, as brickworks.diy/m/AbCd1234.", 400);
  return id;
}

/// Model [id]'s card for a mail, as the gallery has it: {id, name, by, parts,
/// picture, href}; refused when it is not published, or was taken out.
export async function modelCard(id, origin = siteOrigin()) {
  const rows = await db(`shared_models?id=eq.${encodeURIComponent(id)}&published=is.true&barred=is.false&select=card:directory_card`);
  const card = Array.isArray(rows) && rows[0]?.card ? cardOf(origin, rows[0].card) : null;
  if (!card) throw new AuthError("No published model has that link.", 404);
  return { id: card.id, name: String(card.name || "A model").slice(0, 120), by: card.by?.handle || null, parts: Number(card.parts) || 0,
    picture: card.image ? `/m/${card.id}.png` : null, href: `/m/${card.id}` };
}

/// The owner's design as it is kept: {subject, preheader, blocks}, each
/// block checked, its words never cut (refused, with what is wrong), each
/// model read again from the gallery; null for none.
export async function designOf(given, origin = siteOrigin()) {
  if (given === undefined || given === null) return null;
  if (typeof given !== "object" || Array.isArray(given)) throw new AuthError("The mail's design is {subject, preheader, blocks}.", 400);
  const subject = words(given.subject, MOST.subject, "subject", { need: false });
  const preheader = words(given.preheader, MOST.preheader, "preview text", { need: false });
  const given_ = Array.isArray(given.blocks) ? given.blocks : [];
  if (given_.length > MOST_BLOCKS) throw new AuthError(`A mail holds at most ${MOST_BLOCKS} blocks.`, 400);
  const blocks = [];
  for (const [at, one] of given_.entries()) {
    const type = TYPES.includes(one?.type) ? one.type : null;
    const n = `block ${at + 1}`;
    if (!type) throw new AuthError(`${n} is not one the desk makes: ${TYPES.join(", ")}.`, 400);
    if (type === "heading") blocks.push({ type, text: words(one.text, MOST.heading, `heading (${n})`), ...(Number(one.level) === 2 ? { level: 2 } : {}) });
    else if (type === "paragraph") blocks.push({ type, text: words(one.text, MOST.paragraph, `paragraph (${n})`, { one: false }), rich: true });
    else if (type === "button") blocks.push({ type, label: words(one.label, MOST.label, `button (${n})`), href: linkOf(one.href, `button (${n})`) });
    else if (type === "picture") {
      blocks.push({ type, src: pictureOf(one.src, origin), alt: words(one.alt, MOST.alt, `picture's words for those who see no pictures (${n})`),
        ...(one.href ? { href: linkOf(one.href, `picture (${n})`) } : {}),
        ...(one.caption ? { caption: words(one.caption, MOST.caption, `caption (${n})`, { need: false }) } : {}) });
    } else if (type === "model") {
      const card = await modelCard(modelIdOf(one.id || one.href || one.link), origin);
      blocks.push({ type, ...card });
    } else blocks.push({ type: "divider" });
  }
  if (!blocks.length && !subject && !preheader) return null;
  return { subject, preheader, blocks };
}

/// People to pick: GET op=announce_people&q=WORDS.
export async function peopleRead(request, tests) {
  const q = plain(request.query?.q, true).slice(0, 80);
  if (lengthOf(q) < 2) return { people: [], q };
  try {
    return { q, people: (await db("rpc/mail_desk_people", { method: "POST", body: { p_q: q, p_test: tests, p_limit: 12 } })) || [] };
  } catch (trouble) {
    if (/: 404$/.test(String(trouble?.message || ""))) return { q, people: [], said: "Not open yet: supabase/mail_desk.sql is not applied." };
    throw trouble;
  }
}

/// The picked accounts of [audience] by name, for a kept draft opened again.
export async function pickedOf(audience, tests) {
  if (audience?.kind !== "picked") return [];
  return (await db("rpc/mail_desk_picked", { method: "POST", body: { p_accounts: audience.accounts, p_test: tests } }).catch(() => [])) || [];
}

/// A picked audience as kept: {kind: "picked", accounts}, each a real
/// account's id, none twice, 1 to 500.
export function pickedAudience(given) {
  const accounts = [...new Set((Array.isArray(given?.accounts) ? given.accounts : []).map((one) => String(one).toLowerCase()))];
  if (!accounts.length) throw new AuthError("Pick at least one person.", 400);
  if (accounts.length > MOST_PICKED) throw new AuthError(`At most ${MOST_PICKED} people are picked by hand: choose a group instead.`, 400);
  if (accounts.some((one) => !UUID.test(one))) throw new AuthError("Pick people from the list: one of them is not an account.", 400);
  return { kind: "picked", accounts: accounts.sort() };
}

/// GET op=announce_model&link=: the card a model block shows.
export async function modelRead(request) {
  return { model: await modelCard(modelIdOf(request.query?.link)) };
}

/// POST op=announce_picture {type, data (base64)}: kept in the public
/// mail-pictures bucket under its bytes' hash; {src} to put in a block.
export async function pictureUpload(request, response) {
  const b = typeof request.body === "string" ? JSON.parse(request.body || "{}") : request.body || {};
  const ext = PICTURE[String(b.type || "")];
  if (!ext) throw new AuthError("A picture is a PNG, JPEG, WebP or GIF.", 400);
  if (typeof b.data !== "string" || !/^[A-Za-z0-9+/=\s]+$/.test(b.data)) throw new AuthError("Send the picture's bytes as base64.", 400);
  const bytes = Buffer.from(b.data, "base64");
  if (!bytes.length) throw new AuthError("That picture is empty.", 400);
  // The bytes are what they say they are, so nothing but a picture is ever
  // served from the site's /mail/p/.
  const head = bytes.subarray(0, 12);
  const is = { png: head.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])),
    jpg: head[0] === 0xff && head[1] === 0xd8 && head[2] === 0xff, gif: head.subarray(0, 4).toString("latin1") === "GIF8",
    webp: head.subarray(0, 4).toString("latin1") === "RIFF" && head.subarray(8, 12).toString("latin1") === "WEBP" };
  if (bytes.length > MOST_PICTURE) throw new AuthError(`That picture is ${(bytes.length / 1048576).toFixed(1)} MB: at most 2 MB.`, 413);
  if (!is[ext]) throw new AuthError(`That file is not the ${ext.toUpperCase()} picture it says it is.`, 400);
  const name = `${createHash("sha256").update(bytes).digest("hex").slice(0, 32)}.${ext}`;
  const key = process.env.SUPABASE_SECRET_KEY;
  const answer = await reach(`storage POST ${BUCKET}`, 30, `${project()}/storage/v1/object/${BUCKET}/${name}`, {
    method: "POST", headers: { apikey: key, authorization: `Bearer ${key}`, "content-type": b.type, "x-upsert": "true",
      "cache-control": "public, max-age=31536000, immutable" }, body: bytes });
  if (!answer.ok) {
    if (answer.status === 404 || answer.status === 400) throw new AuthError("The mail's pictures have no place yet: supabase/mail_desk.sql is not applied.", 503);
    throw new AuthError(`The picture was not kept: storage said ${answer.status}.`, 502);
  }
  return response.status(200).json({ src: `/mail/p/${name}`, bytes: bytes.length });
}

/// GET /mail/p/NAME (people.js ?op=mail_picture): a picture the owner put in
/// a mail, read from storage and served from the site's own address, so a
/// mail's pictures are the site's (its policy shows no other host's) and the
/// CDN keeps each a year: storage is read once an edge, however many open it.
export async function mailPicture(request, response) {
  const name = String(request.query?.name || "");
  const match = /^[0-9a-f]{32}\.(png|jpg|webp|gif)$/.exec(name);
  if (!match) return response.status(404).json({ error: "no such picture" });
  const answer = await reachStorage(`storage GET ${BUCKET}`, 20, `${project()}/storage/v1/object/public/${BUCKET}/${name}`, {});
  if (!answer.ok) {
    response.setHeader("Cache-Control", "public, max-age=60");
    return response.status(404).json({ error: "no such picture" });
  }
  const type = Object.keys(PICTURE).find((key) => PICTURE[key] === match[1]);
  response.setHeader("Content-Type", type);
  response.setHeader("Cache-Control", "public, max-age=31536000, s-maxage=31536000, immutable");
  response.setHeader("X-Content-Type-Options", "nosniff");
  return response.status(200).send(Buffer.from(await answer.arrayBuffer()));
}
