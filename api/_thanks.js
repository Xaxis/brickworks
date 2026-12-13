// A remix's thanks line (hostdesk, 2026-12-13; supabase/hostdesk.sql
// remix_thanks, COMMUNITY.txt item 7): one line its maker writes, "Thanks to
// @sam for the roof", kept with the remix, shown under its credit and in the
// original's Remixes tree (api/_remix.js thanksHtml, treeOf), and told to the
// original's maker with the remix (api/_notifications.js). Credit a person
// writes nearly doubled the warm answers to a remix on Scratch; automatic
// credit changed little (CHI 2011).
//
// Its own module, needing only the database: Notifications, which many
// functions import, lays it in without api/_remix.js and the parts tables
// that file brings (tests/test_packaged_facts.py).

import { db } from "./_db.js";

const ID = /^[A-Za-z0-9]{10}$/;

/// The most a thanks line says.
export const THANKS_MOST = 140;

/// [given] as a thanks line: one line, its spaces made plain, at most
/// THANKS_MOST characters; "" for none. {words} or {error}.
export function thanksWords(given) {
  if (given === undefined || given === null) return { words: "" };
  if (typeof given !== "string") return { error: "thanks is a line of words" };
  const words = given.normalize("NFKC").replace(/[\u0000-\u001f\u007f\u200b-\u200d\u2060\ufeff]+/g, " ").replace(/\s+/g, " ").trim();
  if ([...words].length > THANKS_MOST) return { error: `A thanks line is at most ${THANKS_MOST} characters.` };
  return { words };
}

/// The thanks lines of remixes [ids]: Map(id -> words); empty before hostdesk.sql.
export async function thanksOf(ids) {
  const wanted = [...new Set((ids || []).filter((id) => ID.test(id || "")))].slice(0, 200);
  if (!wanted.length) return new Map();
  try {
    const rows = await db(`remix_thanks?model=in.(${wanted.join(",")})&select=model,words`);
    return new Map((rows || []).map((row) => [row.model, row.words]));
  } catch (trouble) {
    if (!/: 404$/.test(String(trouble?.message || ""))) console.error(`remix: thanks: ${String(trouble?.message || trouble).slice(0, 120)}`);
    return new Map();
  }
}

/// Remix [id]'s thanks line kept as [words] (thanksWords'): a new one in
/// place of the one before; "" keeps the one there. Throws where the
/// database fails; before hostdesk.sql, nothing is kept.
export async function keepThanks(id, words) {
  if (!ID.test(id || "") || !words) return false;
  try {
    await db("remix_thanks?on_conflict=model", { method: "POST", prefer: "resolution=merge-duplicates,return=minimal",
      body: { model: id, words, at: new Date().toISOString() } });
    return true;
  } catch (trouble) {
    if (/: 404$/.test(String(trouble?.message || ""))) return false;
    throw trouble;
  }
}

/// Notification rows of remixes ([rows], each {kind: "remix", model}) with
/// each one's thanks line laid in as [thanks], told with it.
export async function thanksAmong(rows) {
  if (!rows?.length) return;
  const thanks = await thanksOf(rows.map((row) => String(row?.model || "")));
  for (const row of rows) if (thanks.has(String(row?.model))) row.thanks = thanks.get(String(row.model));
}
