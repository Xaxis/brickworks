// Build with what I own, across the whole gallery (2026-10-19,
// supabase/discovery.sql): for a signed-in person with a collection, each
// model's share of its parts they own, by part and colour, as the app's
// one-model check counts it (src/collection/collection.gd).
//
// Two sides, each counted once and kept, so the gallery asks the database
// one join and never reads a file:
//
//   a model's needs   counted from its file when it is published
//                     (api/share.js checkModel: every part it places, through
//                     its sub-models, in the colour it is placed in), kept in
//                     model_needs
//   a person's pool   their loose parts and their sets through the sets'
//                     inventories (tools/collection_data.py's shards, the
//                     app's own), counted the first time the gallery is
//                     asked for their shares after their collection changed
//                     (freshPool), kept in collection_pools. Counted here,
//                     in the share function, because the catalogue's facts
//                     are beside it (_part_facts.json) and nowhere else.
//
// Both are spelled the one way the app compares them (Collection.key_of): a
// part by the number it means today (LDraw retires numbers and keeps a
// stub: PartLibrary.resolve), a colour by the one a shop files it under (a
// Rubber Black tyre is a Black tyre: PartLibrary.plain_code). And, as the
// app lets another moulding of a part stand in for it before anything is
// called short (Collection.family_of, allocate), a mould's letter is left
// off: 3794a and 3794b are both 3794 here. A part the catalogue does not
// know is not one anybody owns (a primitive drawn into a model, a
// sub-model a file names and does not carry), and neither is a sticker, a
// link of a hose drawn link by link, or a piece LDraw draws a bigger part
// with (Collection.ownable): each is left out of what a model needs, as
// the app leaves it out.

import { existsSync, readFileSync } from "node:fs";
import { db } from "./_db.js";

let facts = null;

/// The catalogue's facts these sums need: {known: Set of part numbers,
/// moved: number -> the one it moved to, plain: colour code -> its plain
/// code}. From _part_facts.json beside this file in a deployment
/// (tools/web/part_facts.mjs writes them there with the Technic facts),
/// worked out of the catalogue and the colours in a checkout; none where
/// there are neither, and then every part is counted as it is named.
export function ownedFacts() {
  if (facts) return facts;
  const beside = new URL("./_part_facts.json", import.meta.url);
  if (existsSync(beside)) {
    const raw = JSON.parse(readFileSync(beside, "utf8"));
    if (Array.isArray(raw.known)) {
      facts = factsFrom(raw);
      return facts;
    }
  }
  const catalogue = new URL("../assets/generated/catalogue.json", import.meta.url);
  const colours = new URL("../assets/generated/colors.json", import.meta.url);
  if (existsSync(catalogue) && existsSync(colours)) {
    facts = factsFrom(deriveOwnedFacts(JSON.parse(readFileSync(catalogue, "utf8")),
      JSON.parse(readFileSync(colours, "utf8"))));
    return facts;
  }
  facts = { known: null, moved: new Map(), plain: new Map() };
  return facts;
}

/// These sums' facts from a _part_facts.json named by hand (a tool run in a
/// checkout without the catalogue: tools/web/needs_backfill.mjs --facts).
export function useFacts(raw) {
  facts = factsFrom(raw);
  return facts;
}

/// Whether anybody owns a catalogue part on its own, as Collection.ownable
/// says: not a sticker (it comes on its set's sheet), not a link of a chain
/// or a hose drawn link by link, and not a piece LDraw draws a bigger part
/// with and names with a ~ (a train wheel's axle), unless the ~ only says
/// the number moved or is obsolete. A moved number is judged by the part it
/// means today (deriveOwnedFacts).
export function ownable(part) {
  const name = String(part.name || "");
  if (part.category === "Sticker" || String(part.kind || "").includes("Flexible_Section")) return false;
  return !name.startsWith("~") || Boolean(part.moved_to) || name.includes("(Obsolete)");
}

/// What _part_facts.json holds for these sums, from the catalogue and the
/// colours: the parts anybody owns, the numbers LDraw moved, and the
/// colours a shop files under another.
export function deriveOwnedFacts(catalogue, colours) {
  const known = [];
  const moved = {};
  const byId = new Map((catalogue.parts || []).map((part) => [String(part.id), part]));
  for (const part of catalogue.parts || []) {
    let today = part;
    for (let hop = 0; hop < 8 && today.moved_to && byId.has(String(today.moved_to)); hop++) today = byId.get(String(today.moved_to));
    if (ownable(today)) known.push(String(part.id));
    if (part.moved_to) moved[part.id] = String(part.moved_to);
  }
  const plain = {};
  for (const colour of Array.isArray(colours) ? colours : []) {
    if (Number.isInteger(colour.plain_code) && colour.plain_code !== colour.code) plain[colour.code] = colour.plain_code;
  }
  return { known: known.sort(), moved, plain };
}

function factsFrom(raw) {
  return {
    known: Array.isArray(raw.known) && raw.known.length ? new Set(raw.known) : null,
    moved: new Map(Object.entries(raw.moved || {})),
    plain: new Map(Object.entries(raw.plain || {}).map(([code, to]) => [Number(code), Number(to)])),
  };
}

/// The number a part means today, as PartLibrary.resolve: through LDraw's
/// moves, at most eight, and only to a part the catalogue has.
export function resolvePart(part, given = ownedFacts()) {
  let at = String(part).toLowerCase();
  for (let hop = 0; hop < 8; hop++) {
    const to = given.moved.get(at);
    if (!to || (given.known && !given.known.has(to))) return at;
    at = to;
  }
  return at;
}

export const plainColour = (code, given = ownedFacts()) => given.plain.get(code) ?? code;

/// A part's moulds as one: one more letter on a number is another moulding
/// of the same part (3794a, 3794b, 3660a), as Collection.family_of; a
/// number with more after the letter (3626bp01, a print) is only itself.
const MOULD = /^([ux]?\d+)[a-z]$/;
export const familyOf = (part) => MOULD.exec(part)?.[1] ?? part;

/// A part and colour in the one spelling: {key, part, colour}, or null for
/// a colour that is none, or a part the catalogue does not know when there
/// is a catalogue to ask. With [moulds] (what a person has: a pool), a
/// moulding the catalogue does not name of a part it knows is that part
/// (a set's 3001a, 3010a: Rebrickable lists the mould, LDraw only the
/// part), as the app's Collection.pool keeps it and Collection.allocate
/// lets it stand in (canbuild: dropped here, a Galaxy Explorer's own set
/// built 86% of its model on the site and 94% in the app).
function spelled(rawPart, rawColour, given = ownedFacts(), { moulds = false } = {}) {
  const colour = Number(rawColour);
  if (!Number.isInteger(colour) || colour < 0) return null;
  let id = String(rawPart || "").toLowerCase().replace(/\.dat$/, "");
  if (id && given.known && !given.known.has(id)) {
    const family = familyOf(id);
    if (!moulds || family === id || !given.known.has(family)) return null;
    id = family;
  }
  if (!id) return null;
  const part = familyOf(resolvePart(id, given));
  const code = plainColour(colour, given);
  return { key: `${part}/${code}`, part, colour: code };
}

/// A part and colour's key in the one spelling ("3794/0": a mould's letter
/// off, a colour as a shop files it), or "" for one nobody owns on its own.
/// With [moulds], as a pool spells what a person has (spelled).
export const ownedKey = (part, colour, given = ownedFacts(), { moulds = false } = {}) =>
  spelled(part, colour, given, { moulds })?.key || "";

/// What a person is missing of a parts list (ownedparts): [inventory] is
/// api/_parts.js inventoryOf's or inventoryOfLots' {lots}, each lot {part,
/// colour, count, ...}; [held] how many of each key ([ownedKey]) their pool
/// has. Each lot takes from its key in the list's order, so two lots of one
/// key (3794a and 3794b, a tyre in Rubber Black and one in Black) share what
/// is held, as the app's Collection.allocate shares it, and a part held once
/// is never counted for two lots. {pieces, have, lots: how many lots can be
/// owned, missing: [each lot short, as it is with count the number short,
/// need its whole count and have what it takes], whole: how many lots they
/// have every one of, left: {lots, pieces, keys ("part/colour" as the list
/// names them)} nobody owns on their own (a sticker, a made part), counted
/// in neither}.
export function missingOf(inventory, held, given = ownedFacts()) {
  const left = new Map(held);
  const missing = [];
  let pieces = 0;
  let have = 0;
  let lots = 0;
  let whole = 0;
  const unowned = { lots: 0, pieces: 0, keys: [] };
  for (const lot of inventory?.lots || []) {
    const count = Number(lot.count) || 0;
    const key = count > 0 && !lot.custom ? ownedKey(lot.part, lot.colour, given) : "";
    if (!key) {
      unowned.lots += 1;
      unowned.pieces += Math.max(0, count);
      unowned.keys.push(`${lot.part}/${lot.colour}`);
      continue;
    }
    const there = Math.max(0, Number(left.get(key)) || 0);
    const taken = Math.min(there, count);
    left.set(key, there - taken);
    pieces += count;
    have += taken;
    lots += 1;
    if (taken < count) missing.push({ ...lot, count: count - taken, need: count, have: taken });
    else whole += 1;
  }
  return { pieces, have, lots, whole, missing, left: unowned };
}

/// [lots] ([part, colour, qty] or {part, colour, qty}) in the one spelling,
/// the same key counted once: [{part, colour, qty}]. A part the catalogue
/// does not know is left out, when there is a catalogue to ask; with
/// [moulds] (a pool, poolOf), one that is another moulding of a part it
/// knows is that part (spelled).
export function keyed(lots, given = ownedFacts(), { moulds = false } = {}) {
  const out = new Map();
  for (const lot of lots) {
    const [rawPart, rawColour, rawQty] = Array.isArray(lot) ? lot : [lot.part, lot.colour, lot.qty];
    const qty = Number(rawQty);
    const at = Number.isInteger(qty) && qty >= 1 ? spelled(rawPart, rawColour, given, { moulds }) : null;
    if (!at) continue;
    const held = out.get(at.key);
    if (held) held.qty += qty;
    else out.set(at.key, { part: at.part, colour: at.colour, qty });
  }
  return [...out.values()];
}

/// Which of the 256 shards a set's inventory is in: SetInventories.shard_of
/// and tools/collection_data.py shard_of, the same sum.
export function shardOf(setNumber) {
  let h = 0;
  for (const byte of Buffer.from(String(setNumber).trim().toLowerCase(), "utf8")) h = (h * 31 + byte) % 1000003;
  return h % 256;
}

/// A shard of the sets' inventories: beside the app in a checkout, or the
/// deployment's own /sets/, which deploy.sh fills (a preview's through its
/// protection, with the bypass Vercel gives its functions), or else the
/// site's, which has the same. Null when none has it.
export async function readShard(n, origin) {
  const name = `${String(n).padStart(3, "0")}.json`;
  const local = new URL(`../assets/generated/sets/${name}`, import.meta.url);
  if (existsSync(local)) return JSON.parse(readFileSync(local, "utf8"));
  const bypass = process.env.VERCEL_AUTOMATION_BYPASS_SECRET;
  for (const from of [...new Set([origin, "https://brickworks.diy"].filter(Boolean))]) {
    const reply = await fetch(`${from}/sets/${name}`, { signal: AbortSignal.timeout(15000),
      headers: bypass && from === origin ? { "x-vercel-protection-bypass": bypass } : {} }).catch(() => null);
    const read = reply && reply.ok ? await reply.json().catch(() => null) : null;
    if (read && read.sets) return read;
  }
  return null;
}

/// How many of a set entry's copies a kept "built" says stand built
/// (keptbuilt): a whole number, from none to its copies. Anything else (a
/// string, true, 1.5) is none, as Collection.built_count reads it: one rule
/// for the app, poolOf and the API's ops.
export function builtCount(entry) {
  const value = entry?.built;
  if (entry?.fig === true || typeof value !== "number" || !Number.isInteger(value)) return 0;
  return Math.min(Math.max(1, Number(entry.qty) || 1), Math.max(0, value));
}

/// Everything on hand, as Collection.pool counts it: the loose parts, and
/// each set's parts (its spares too when the person said they kept them)
/// times how many of it, less the copies kept built on a shelf, whose spares
/// stay (keptbuilt), and less the parts marked missing, which come off the
/// copies still apart as far as those hold them (mysets). A set is counted
/// once by its number, all its entries together, so which entry holds a
/// mark changes nothing (kbfix). {lots: [{part, colour, qty}], unknown:
/// [set numbers no inventory has]}. [read] is readShard, or a probe's own.
export async function poolOf(collection, read) {
  const sets = Array.isArray(collection?.sets) ? collection.sets : [];
  const wanted = [...new Set(sets.map((one) => shardOf(one.set)))];
  const shards = new Map();
  for (let at = 0; at < wanted.length; at += 16) {
    const batch = wanted.slice(at, at + 16);
    const read16 = await Promise.all(batch.map((n) => read(n)));
    batch.forEach((n, k) => shards.set(n, read16[k]));
  }
  // Every lot spelled once, here or by setHolds, and summed by its key: a
  // spelling spelled again can lose a part (4697b's family, 4697, is no
  // number the catalogue has).
  const lots = new Map();
  const add = (lot, qty) => {
    if (!(qty >= 1)) return;
    const key = `${lot.part}/${lot.colour}`;
    const had = lots.get(key);
    if (had) had.qty += qty;
    else lots.set(key, { part: lot.part, colour: lot.colour, qty });
  };
  for (const lot of heldLots(Array.isArray(collection?.parts) ? collection.parts : [])) add(lot, lot.qty);
  const unknown = [];
  // Each number's copies, those kept built, those whose spares were kept,
  // and its missing marks, every entry's.
  const numbers = new Map();
  for (const one of sets) {
    const number = String(one.set);
    const held = numbers.get(number) || { copies: 0, built: 0, spares: 0, missing: [] };
    const copies = Math.max(1, Number(one.qty) || 1);
    held.copies += copies;
    held.built += builtCount(one);
    if (one.spares) held.spares += copies;
    for (const lot of Array.isArray(one.missing) ? one.missing : []) if (lot && typeof lot === "object") held.missing.push(lot);
    numbers.set(number, held);
  }
  for (const [number, held] of numbers) {
    const record = shards.get(shardOf(number))?.sets?.[number.toLowerCase()];
    if (!record) {
      unknown.push(number);
      continue;
    }
    const apart = held.copies - held.built;
    // Marked against the inventory's lots, never its spares: what is missing
    // past the apart copies' lots is missing from a copy on the shelf.
    const gone = new Map(heldLots(held.missing).map((lot) => [`${lot.part}/${lot.colour}`, lot.qty]));
    for (const lot of setHolds(record)) {
      const count = lot.qty * apart;
      const key = `${lot.part}/${lot.colour}`;
      const taken = Math.min(count, gone.get(key) || 0);
      if (taken > 0) gone.set(key, gone.get(key) - taken);
      add(lot, count - taken);
    }
    for (const lot of heldLots(record.s || [])) add(lot, lot.qty * held.spares);
  }
  return { lots: [...lots.values()], unknown };
}

/// What a person or a set's box has, in the one spelling (canbuild: one way
/// of counting a set's inventory everywhere): [lots] as keyed spells them,
/// and a moulding the catalogue does not name (a set's 3001a, 3008b, 3010a:
/// Rebrickable lists the mould, LDraw only the part) as the part it stands
/// in for, as the app's Collection.pool keeps it and Collection.allocate
/// lets it stand in. What a model or a set needs is keyed's, without: the
/// app counts no moulding it does not name in what anything needs
/// (Collection.needs_of_ldraw, OwnCounts.set_needs). tests/test_set_holds.py
/// holds every caller to it.
export const heldLots = (lots, given = ownedFacts()) => keyed(lots, given, { moulds: true });

/// What set [record] (a shard's: {p: parts, s: spares}) holds, by heldLots:
/// its parts, and with [spares] its spare pieces too, as a box has them. The
/// one way a set's inventory is counted as what somebody has: a person's
/// pool (poolOf), the alternate builds' index of every set (api/_alts.js
/// indexFrom), a challenge's set (api/admin.js setChallenge, kept with it,
/// and api/_challenges.js setLotsOf, counted again before that was kept).
export const setHolds = (record, { spares = false, given = ownedFacts() } = {}) =>
  heldLots([...(record?.p || []), ...(spares ? record?.s || [] : [])], given);

/// The rule poolOf counts by, kept with each pool (supabase/pool_rule.sql):
/// 1 the sets' parts, 2 less the copies kept built and the parts marked
/// missing (kbfix), 3 with a set's mouldings the catalogue does not name
/// counted as their part (canbuild). A pool kept by an older rule is
/// counted again.
export const POOL_RULE = 3;

const notYet = (trouble) => (/: 404$/.test(String(trouble?.message || "")) ? null : Promise.reject(trouble));

/// [account]'s pool as the gallery counts it, counted again first when
/// their collection changed since it was, when it was counted by an older
/// rule ([POOL_RULE]), or when it never was: {lots, pieces, unknown, rule,
/// at}, or null for nobody with a collection, and before
/// supabase/discovery.sql. A collection deleted takes its pool with it.
export async function freshPool(account, origin) {
  const [kept, rows] = await Promise.all([
    db("rpc/owned_pool_of", { method: "POST", body: { account } }).catch(notYet),
    db(`collections?owner=eq.${account}&select=sets,parts,updated_at`),
  ]);
  const collection = rows && rows[0];
  if (!collection || (!(collection.sets || []).length && !(collection.parts || []).length)) {
    if (kept) await db("rpc/owned_forget_pool", { method: "POST", body: { account } }).catch(() => null);
    return null;
  }
  // A pool with no rule is from before pool_rule.sql was applied, which
  // can tell no rule from another: it is kept as it was.
  const ruled = !kept || kept.rule === undefined || Number(kept.rule) >= POOL_RULE;
  if (kept && ruled && Date.parse(kept.at) >= Date.parse(collection.updated_at)) return kept;
  const { lots, unknown } = await poolOf(collection, (n) => readShard(n, origin));
  const keep = (body) => db("rpc/owned_keep_pool", { method: "POST", body }).catch(notYet);
  const made = await keep({ account, lots, unknown, rule: POOL_RULE }) ?? await keep({ account, lots, unknown });
  return made ? { ...made, unknown, rule: POOL_RULE, at: new Date().toISOString() } : null;
}

/// How many of each of [parts]' keys [account]'s pool holds, as the gallery
/// counts their shares (freshPool first, so a collection changed since is
/// counted again): {held: Map key -> qty, unknown: how many of their sets
/// no inventory has}, or null for nobody with a collection. Only the parts
/// asked for are read (supabase/owned_quantity.sql owned_pool_holds), never
/// the whole pool; before that file, the pool is counted from the
/// collection as a set's page counts it (poolOf).
export async function heldOf(account, origin, parts) {
  const pool = await freshPool(account, origin);
  if (!pool) return null;
  const unknown = Array.isArray(pool.unknown) ? pool.unknown.length : Number(pool.unknown) || 0;
  const asked = [...new Set(parts.filter(Boolean))].slice(0, MOST_HELD_ASKED);
  const rows = asked.length
    ? await db("rpc/owned_pool_holds", { method: "POST", body: { account, parts: asked } }).catch(notYet) : [];
  if (Array.isArray(rows)) return { held: new Map(rows.map(([part, colour, qty]) => [`${part}/${colour}`, Number(qty) || 0])), unknown };
  const found = await db(`collections?owner=eq.${account}&select=sets,parts`);
  const counted = await poolOf(found && found[0], (n) => readShard(n, origin));
  return { held: new Map(counted.lots.map((lot) => [`${lot.part}/${lot.colour}`, lot.qty])), unknown: counted.unknown.length };
}

/// The most parts one ask of owned_pool_holds names: a model's distinct
/// parts, mould letters off (Orthanc's 4,000-odd pieces are 300-odd).
export const MOST_HELD_ASKED = 5000;
