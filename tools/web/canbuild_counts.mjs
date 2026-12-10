// The site's count of what a collection of sets owns of models and of sets
// (canbuild, 2026-12-10), for src/dev/canbuild_probe.gd to hold to the
// app's own (Collection.coverage, SetRanking.rank): one way of counting
// everywhere.
//
//   node tools/web/canbuild_counts.mjs --sets=10183-1,5891-1,928-1 --files=a.ldr,b.mpd --of=6080-1,10183-1
//
// No database, no network: what the site keeps is counted here by its own
// code from the same inputs.
//   a model   its needs as a share keeps them (api/share.js checkModel, then
//             api/_owned.js keyed: model_needs' rows), against the pool
//             (api/_owned.js poolOf over the set inventories in
//             assets/generated/sets: collection_pools' rows), by the sums
//             supabase/canbuild.sql owned_shares_of and gallery_models count
//             with: have, each part and colour's least of need and held;
//             shaped, each part's in any colour
//   a set     its page's count (api/share.js op=catalog_owned: api/_sets.js
//             ownedOf of its inventory against the pool)
// Prints {pool: {lots, pieces, unknown}, models: [{file, pieces, have,
// shaped}], sets: [{set, pieces, have}]} as JSON.
import { existsSync, readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { checkModel } from "../../api/share.js";
import { keyed, poolOf, shardOf } from "../../api/_owned.js";
import { ownedOf } from "../../api/_sets.js";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || ""];
}));
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const SHARDS = path.join(root, "assets/generated/sets");
const list = (value) => String(value || "").split(",").map((one) => one.trim()).filter(Boolean);
const read = (n) => {
  const file = path.join(SHARDS, `${String(n).padStart(3, "0")}.json`);
  return existsSync(file) ? JSON.parse(readFileSync(file, "utf8")) : null;
};

const sets = list(args.sets);
const pool = await poolOf({ sets: sets.map((set) => ({ set, qty: 1 })), parts: [] }, read);
const held = new Map(pool.lots.map((lot) => [`${lot.part}/${lot.colour}`, lot.qty]));
const heldByPart = new Map();
for (const lot of pool.lots) heldByPart.set(lot.part, (heldByPart.get(lot.part) || 0) + lot.qty);

const models = [];
for (const file of list(args.files)) {
  const needs = keyed(checkModel(readFileSync(path.resolve(root, file), "utf8")).needs || []);
  let pieces = 0;
  let have = 0;
  const byPart = new Map();
  for (const lot of needs) {
    pieces += lot.qty;
    have += Math.min(lot.qty, held.get(`${lot.part}/${lot.colour}`) || 0);
    byPart.set(lot.part, (byPart.get(lot.part) || 0) + lot.qty);
  }
  let shaped = 0;
  for (const [part, need] of byPart) shaped += Math.min(need, heldByPart.get(part) || 0);
  models.push({ file, pieces, have, shaped: Math.max(shaped, have) });
}

const one = (lot) => keyed([lot])[0] || null;
const counted = [];
for (const set of list(args.of)) {
  const record = read(shardOf(set))?.sets?.[set.toLowerCase()];
  if (!record) {
    counted.push({ set, pieces: null, have: null });
    continue;
  }
  const { pieces, have } = ownedOf(record.p || [], pool.lots, one);
  counted.push({ set, pieces, have });
}

process.stdout.write(`${JSON.stringify({ pool: { lots: pool.lots.length, pieces: pool.lots.reduce((n, lot) => n + lot.qty, 0),
  unknown: pool.unknown }, models, sets: counted })}\n`);
