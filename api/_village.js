// The Brickworks village (village, 2026-12-13; community1's COMMUNITY.txt,
// items 1 and 5; supabase/village.sql, supabase/founders.sql).
//
// Every first build becomes a house in one shared, growing scene: the
// guide's end card (src/ui/first_build.gd) has Put it in the village, which
// publishes the house by link to the person's account, as Share it does,
// and places it here on the next plot. A collective build is whole with
// three people (Moonbase, the WBI Quilt), everyone already builds the same
// house, and it gives a newcomer a place, neighbours and a page about them
// to send.
//
//   POST /api/share?op=village_place {model}  (session) the account's house
//                         is its published model [model], placed on the next
//                         plot (or the plot it has): {plot, again, founder,
//                         page}; a house over its plot refused with why (422)
//   POST /api/share?op=village_try {model}  (no session) the village's picture
//                         with [model], a house not in it, on the next free
//                         plot, marked out: {plot, picture} for the guide's
//                         door to show before it asks for the account
//   GET  /api/share?op=village               the village as the home's row and
//                         the feed's moved-in cards read it: {count, houses}
//                         (newest first, at most NEWEST), {founders}
//   GET  /api/share?op=village_mine          (session) {plot} of the
//                         account's house, or {plot: null}: Find my house
//   /village (?house=N)   its page (op=village_page): the picture, ringed
//                         round house N when asked, 3D on a press, every
//                         house credited, the founding builders
//   /village/scene.json   the whole village packed for the 3D view
//   /village.png, /village/N.png   its picture, N's house ringed: the
//                         share card a /village?house=N link unfurls with
//
// Laid out as plots in rows of COLS along a road, each plot a 16 x 16
// baseplate with its house standing in the middle and a plate of road in
// front of it, so the street grows a plot at a time. The street is never an
// empty room (villageseed, community1's COMMUNITY.txt): it is drawn at
// least a row long, and always through the next plot, which waits for the
// next house marked out in white ("Plot no. N is waiting for your house").
// Each house is its own sub-model, credited to its maker
// in the file, as the quick build's stack credits its entries
// (api/_prompts.js stackText). A house wider than MOST_ACROSS or taller
// than MOST_TALL is refused with why: the plot is the rule, and the rule
// is checked, so nobody's house covers a neighbour's.
//
// Founding builders (claimFounder): the first 100 who make something
// public (a house here, a model in the gallery, an entry, a post in Talk)
// carry "Founding builder · no. N" for good.

import { createHash } from "node:crypto";
import { STALE_IF_ERROR, db } from "./_db.js";
import { isTestAccount } from "./_auth.js";
import { publicTrouble } from "./_trust.js";
import { placedOf, partsTable, sceneTable } from "./_parts.js";
import { sectionsOf } from "./_prompts.js";
import {
  SITE_LANGS, STYLES, TESTS_CACHE, asText, escapeHtml, inLanguage, sayHtml, siteChrome, siteWords, testsAsked, wordsScript,
} from "./_directory.js";
import { HOUSE_HANDLE, iconHtml, say } from "./_card.js";

const ID = /^[A-Za-z0-9]{10}$/;
const n = (value) => Number(value) || 0;
const missing = (trouble) => /: 404$/.test(String(trouble?.message || ""));

/// A plot, in LDU: a 16 x 16 baseplate.
export const PLOT = 320;
/// The road in front of each row of plots: a plate 8 studs deep.
export const ROAD = 160;
/// Plots in a row.
export const COLS = 5;
/// The most a house may be across its plot, either way (14 studs: a stud's
/// ground left round it), and tall (20 bricks).
export const MOST_ACROSS = 280;
export const MOST_TALL = 480;
/// The newest houses the home's row and the feed are told of.
export const NEWEST = 8;
/// The founding builders there will ever be.
export const FOUNDERS = 100;
/// The plot's ground and the road's colours: green, dark bluish grey.
const GRASS = 2;
const STREET = 72;
const PLATE_16 = "3867.dat";
const ROAD_PLATE = "92438.dat";

// ---------------------------------------------------------------------------
// The layout. Pure.

/// The middle of plot [plot] (numbered from 1), in LDraw's x and z: rows of
/// COLS from the left, each row behind the last with its road between.
export function plotAt(plot) {
  const k = Math.max(0, n(plot) - 1);
  return { x: (k % COLS) * PLOT, z: Math.floor(k / COLS) * (PLOT + ROAD) };
}

/// The last plot the street is drawn through when [next] is the plot the
/// next house gets: a whole row while it is short, and always the next.
export const streetEnd = (next) => Math.max(COLS, n(next) || 1);

/// The LDraw box a waiting plot ([at], plotAt's) is marked out by
/// (markOut): its ground at its studs' tops, two studs in from its edge.
export const waitingBox = (at) => ({ x0: at.x - PLOT / 2 + 40, x1: at.x + PLOT / 2 - 40,
  z0: at.z - PLOT / 2 + 40, z1: at.z + PLOT / 2 - 40, y0: -4, y1: -4 });

/// Whether [one] (villageHouses') is the house's own (the site's account,
/// handle brickworks: web/card.js HOUSE_HANDLE): plot no. 1, put there
/// first so the village never opens empty (villageseed). It is credited to
/// Brickworks, never counted among the builders who have moved in.
export const isHouses = (one) => String(one?.handle || one?.by?.handle || "") === HOUSE_HANDLE;

/// Whether [part] (a name of the parts table) is ground a model stands on
/// (a baseplate): left out of a house, which stands on its plot's own.
export function isGround(part, given = partsTable()) {
  const row = given?.parts?.[part];
  return Boolean(row && given.categories?.[row[1]] === "Baseplate");
}

/// The box round the parts of [placed] (placedOf's) that are not ground, in
/// LDraw's own frame (y down): {x0, x1, y0, y1, z0, z1}, or null with none.
/// From each part's box in the scene table (in the app's frame: y and z
/// turned over), turned and moved as the part is.
export function houseBox(placed, given = partsTable(), table = sceneTable()) {
  let box = null;
  for (const one of placed) {
    if (isGround(one.part, given)) continue;
    const row = table?.parts?.[one.part];
    const b = row && row.length >= 6 ? row.slice(0, 6) : [-10, -24, -10, 10, 0, 10];
    const m = one.m;
    for (const cx of [b[0], b[3]]) {
      for (const cy of [-b[1], -b[4]]) {
        for (const cz of [-b[2], -b[5]]) {
          const x = m[0] + m[3] * cx + m[4] * cy + m[5] * cz;
          const y = m[1] + m[6] * cx + m[7] * cy + m[8] * cz;
          const z = m[2] + m[9] * cx + m[10] * cy + m[11] * cz;
          if (!box) box = { x0: x, x1: x, y0: y, y1: y, z0: z, z1: z };
          box.x0 = Math.min(box.x0, x); box.x1 = Math.max(box.x1, x);
          box.y0 = Math.min(box.y0, y); box.y1 = Math.max(box.y1, y);
          box.z0 = Math.min(box.z0, z); box.z1 = Math.max(box.z1, z);
        }
      }
    }
  }
  return box;
}

/// Why a house of [box] (houseBox's) cannot have a plot, in words, or null
/// when it fits. The studs it measures are whole ones, rounded up.
export function houseTrouble(box) {
  if (!box) return "There is nothing in it to put on a plot yet: build your house first.";
  const studs = (ldu) => Math.ceil(Math.round(ldu) / 20);
  const across = Math.max(box.x1 - box.x0, box.z1 - box.z0);
  if (across > MOST_ACROSS + 0.5) {
    return `Your house is ${studs(across)} studs across, and a plot takes ${studs(MOST_ACROSS)}: make it smaller to put it in the village.`;
  }
  const tall = box.y1 - box.y0;
  if (tall > MOST_TALL + 4.5) {
    return `Your house is ${Math.ceil(tall / 24)} bricks tall, and a plot takes ${MOST_TALL / 24}: make it lower to put it in the village.`;
  }
  return null;
}

const slug = (words, or) => String(words || "").toLowerCase().normalize("NFKD").replace(/[^a-z0-9]+/g, "-")
  .replace(/^-+|-+$/g, "").slice(0, 40) || or;

/// [lines] with each sub-model line's file renamed by [renamed] (a lower-cased name to the new one).
function moved(lines, renamed) {
  return lines.map((line) => {
    const fields = /^(\s*1(?:\s+\S+){13}\s+)(.+?)\s*$/.exec(line);
    const to = fields && renamed.get(fields[2].toLowerCase());
    return to ? `${fields[1]}${to}` : line;
  });
}

/// The village's file: [houses] ([{plot, model, name, by, text, box}], box
/// houseBox's of its text) each a sub-model of its own on its plot, its
/// ground left out, standing in the middle of the plot's baseplate, with a
/// road in front of every row; and [through], the plots up to it with no
/// house laid as ground waiting (streetEnd's). {text, plots: [{plot, x, z,
/// top}], waiting: [{plot, x, z}]}, top the LDraw y of the house's highest
/// point as placed. Pure.
export function villageText(houses, origin = "https://brickworks.diy", given = partsTable(), { through = 0 } = {}) {
  const main = "brickworks-village.ldr";
  const credits = houses.map((one) => `House no. ${one.plot}: ${one.name || "a house"} by ${one.by || "a builder"}, ${origin}/m/${one.model}`);
  const head = [`0 FILE ${main}`, "0 The Brickworks village", `0 Name: ${main}`, "0 Author: The builders of Brickworks",
    "0 Every house is someone's first build, each on its own plot, credited to its maker.", ...credits.map((line) => `0 ${line}`)];
  const body = [];
  const files = [];
  const plots = [];
  // Its ground, and the road in front of it: the street grows a plot at a time.
  const lay = (at) => body.push(`1 ${GRASS} ${at.x} 0 ${at.z} 1 0 0 0 1 0 0 0 1 ${PLATE_16}`,
    `1 ${STREET} ${at.x} 0 ${at.z + PLOT / 2 + ROAD / 2} 1 0 0 0 1 0 0 0 1 ${ROAD_PLATE}`);
  const built = new Set(houses.map((one) => n(one.plot)));
  const waiting = [];
  for (let plot = 1; plot <= n(through); plot += 1) {
    if (built.has(plot)) continue;
    const at = plotAt(plot);
    lay(at);
    waiting.push({ plot, x: at.x, z: at.z });
  }
  for (const one of houses) {
    const at = plotAt(one.plot);
    lay(at);
    const sections = sectionsOf(one.text || "");
    if (!sections.length || !one.box) continue;
    const prefix = `h${String(one.plot).padStart(3, "0")}-`;
    const renamed = new Map();
    sections.forEach((section, k) => {
      const name = k === 0 ? `${prefix}${slug(one.name, "house")}.ldr` : `${prefix}${section.name}`;
      if (section.name) renamed.set(section.name.toLowerCase(), name);
      section.file = name;
    });
    // Its own ground left out of its main model: it stands on the plot's.
    const ground = (line) => {
      const fields = /^\s*1(?:\s+\S+){13}\s+(.+?)\s*$/.exec(line);
      return fields ? isGround(fields[1].replace(/\.dat$/i, "").toLowerCase(), given) : false;
    };
    const dx = at.x - (one.box.x0 + one.box.x1) / 2;
    const dz = at.z - (one.box.z0 + one.box.z1) / 2;
    const dy = -one.box.y1;
    const round = (v) => Math.round(v * 1000) / 1000;
    body.push(`1 16 ${round(dx)} ${round(dy)} ${round(dz)} 1 0 0 0 1 0 0 0 1 ${sections[0].file}`);
    plots.push({ plot: n(one.plot), x: at.x, z: at.z, top: round(one.box.y0 + dy), across: round(one.box.x1 - one.box.x0),
      deep: round(one.box.z1 - one.box.z0) });
    sections.forEach((section, k) => {
      const lines = moved(section.lines.filter((line) => !/^\s*0\s+(FILE|NOFILE)\b/i.test(line)), renamed);
      files.push(`0 FILE ${section.file}`, ...(k === 0 ? lines.filter((line) => !ground(line)) : lines), "0 NOFILE");
    });
  }
  return { text: `${[...head, ...body, "0 NOFILE", ...files].join("\n")}\n`, plots, waiting };
}

/// The LDraw box the picture rings for a house as [placed] by villageText
/// ({plot, x, z, top, across, deep}): the house where it stands, from the
/// ground to its top, with two studs of its plot round it.
export const plotBox = (placed) => ({ x0: placed.x - placed.across / 2 - 40, x1: placed.x + placed.across / 2 + 40,
  z0: placed.z - placed.deep / 2 - 40, z1: placed.z + placed.deep / 2 + 40, y0: Math.min(placed.top, -24), y1: 0 });

// ---------------------------------------------------------------------------
// What the database holds.

/// The houses shown in [tests]'s village, by plot: {houses, next}, each
/// house {plot, model, at, account, name (the model's), by (the maker's
/// shown name, or null), handle, founder, thumb, version}, and [next] the
/// plot the next house gets (one past the highest given, shown or hidden,
/// as supabase/village.sql village_place gives it). A house is shown while
/// its model is published and not barred, and no open report hides it.
/// None, and plot 1 next, before village.sql.
export async function villageHouses(tests) {
  let rows;
  try {
    rows = await db(`village_houses?test=is.${tests === true}&select=plot,model,account,placed_at,hidden_by,reports(resolution)`
      + "&order=plot.asc&limit=500");
  } catch (trouble) {
    if (missing(trouble) || /: 400$/.test(String(trouble?.message || ""))) return { houses: [], next: 1 };
    throw trouble;
  }
  const next = rows.reduce((most, row) => Math.max(most, n(row.plot)), 0) + 1;
  return { houses: await shownHouses(rows), next };
}

/// The houses of [rows] (village_houses') that are shown, as villageHouses says them.
async function shownHouses(rows) {
  const shown = rows.filter((row) => ID.test(String(row.model)) && (row.hidden_by === null || row.reports?.resolution === "dismissed"));
  if (!shown.length) return [];
  const ids = [...new Set(shown.map((row) => row.model))];
  const accounts = [...new Set(shown.map((row) => row.account))];
  const list = (values) => values.map((one) => `"${one}"`).join(",");
  const [models, people, barred, founders] = await Promise.all([
    db(`shared_models?id=in.(${list(ids)})&published=is.true&barred=is.false&select=id,name,has_thumb,has_image,updated_at`),
    db(`people?account=in.(${list(accounts)})&select=account,handle,name`).catch(() => []),
    db(`barred_accounts?account=in.(${list(accounts)})&select=account`).catch(() => []),
    db(`founders?account=in.(${list(accounts)})&select=account,no`).catch(() => []),
  ]);
  const model = new Map(models.map((row) => [row.id, row]));
  const person = new Map(people.map((row) => [row.account, row]));
  const out = new Set(barred.map((row) => row.account));
  const founder = new Map(founders.map((row) => [row.account, n(row.no)]));
  return shown.filter((row) => model.has(row.model) && !out.has(row.account)).map((row) => {
    const m = model.get(row.model);
    const who = person.get(row.account);
    const version = Date.parse(m.updated_at || "") || 0;
    return {
      plot: n(row.plot), model: row.model, at: row.placed_at, account: row.account, name: m.name,
      by: who ? who.name : null, handle: who ? who.handle : null, founder: founder.get(row.account) || null,
      thumb: m.has_thumb ? `/m/${row.model}.webp?v=${version.toString(36)}` : m.has_image ? `/m/${row.model}.png` : null,
      version,
    };
  });
}

/// The number the next founding builder gets, as founder_claim gives it (one
/// past the highest given, supabase/founders.sql), from [rows] ({no}); null
/// once the hundred are given. Pure.
export const founderNext = (rows) => {
  const next = (Array.isArray(rows) ? rows : []).reduce((most, row) => Math.max(most, n(row?.no)), 0) + 1;
  return next <= FOUNDERS ? next : null;
};

/// The founding builders of [tests]'s numbering shown on the wall: {no,
/// name, handle} for each who has a profile, by number; how many there
/// are in all; and [next], the number the next one gets (founderNext), null
/// once they are all given. Before founders.sql, none, and nothing next.
export async function foundersShown(tests) {
  let rows;
  try {
    rows = await db(`founders?test=is.${tests === true}&select=account,no&order=no.asc&limit=${FOUNDERS}`);
  } catch (trouble) {
    if (missing(trouble) || /: 400$/.test(String(trouble?.message || ""))) return { count: 0, wall: [], next: null };
    throw trouble;
  }
  if (!rows.length) return { count: 0, wall: [], next: founderNext(rows) };
  const list = rows.map((row) => `"${row.account}"`).join(",");
  const [people, barred] = await Promise.all([
    db(`people?account=in.(${list})&select=account,handle,name`).catch(() => []),
    db(`barred_accounts?account=in.(${list})&select=account`).catch(() => []),
  ]);
  const person = new Map(people.map((row) => [row.account, row]));
  const out = new Set(barred.map((row) => row.account));
  return { count: rows.length, next: founderNext(rows), wall: rows.filter((row) => person.has(row.account) && !out.has(row.account))
    .map((row) => ({ no: n(row.no), name: person.get(row.account).name, handle: person.get(row.account).handle })) };
}

/// [account]'s founding number, given now by [act] ("house", "model",
/// "entry", "talk") if it has none and fewer than FOUNDERS are given; null
/// when the hundred are, for the house's account, and before founders.sql.
/// A check's account ([test], api/_auth.js isTestAccount) is numbered among
/// the checks' own. Never in the way of the act that earned it: a failure
/// is said in the log and is null.
export async function claimFounder(account, act, test = false) {
  if (!account) return null;
  try {
    const no = await db("rpc/founder_claim", { method: "POST", body: { p_account: account, p_act: act, p_test: test === true } });
    return Number.isInteger(no) ? no : null;
  } catch (trouble) {
    if (!missing(trouble)) console.error(`village: founder ${act}: ${String(trouble?.message || trouble).slice(0, 160)}`);
    return null;
  }
}

/// The number the next founding builder of [tests]'s numbering gets
/// (founderNext), or null: all hundred given, or before founders.sql.
export async function founderNextOf(tests) {
  try {
    return founderNext(await db(`founders?test=is.${tests === true}&select=no&order=no.desc&limit=1`));
  } catch {
    return null;
  }
}

/// [account]'s founding number, or null.
export async function founderOf(account) {
  if (!account) return null;
  try {
    const rows = await db(`founders?account=eq.${account}&select=no`);
    return rows[0] ? n(rows[0].no) : null;
  } catch {
    return null;
  }
}

// ---------------------------------------------------------------------------
// The answers. [deps] from api/share.js: getFile(name) (a stored file),
// signedIn(request) -> claims, storeBytes(path), storeRoot(), sceneOf,
// drawModel, pngOf, paletteOf.

const NO_STORE = "no-store";
// While a draw fails, the copy kept for a day (STALE_IF_ERROR), as every
// kept page (pagecost).
const KEPT = `public, max-age=0, s-maxage=120, stale-while-revalidate=600, ${STALE_IF_ERROR}`;

/// POST ?op=village_place {model}: the signed-in account's published model
/// [model] is its house, placed. Refused (422) when it is over its plot, with
/// why; (403) when the account may not show things in public yet.
export async function villagePlace(request, response, { origin, claims, getFile }) {
  response.setHeader("Cache-Control", NO_STORE);
  const account = claims.sub;
  const model = String(request.body?.model || "");
  if (!ID.test(model)) return response.status(400).json({ error: "name the model: {model: <its link's id>}" });
  const row = (await db(`shared_models?id=eq.${model}&owner=eq.${account}&published=is.true&select=id,name,barred`))[0];
  if (!row || row.barred) return response.status(404).json({ error: "That is not one of your published models.", refused: "not_yours" });
  const young = await publicTrouble(account, { listing: true });
  if (young) return response.status(403).json({ error: young, refused: "age" });
  const file = await getFile(`${model}.mpd`);
  if (!file) return response.status(410).json({ error: "That model is no longer shared.", refused: "gone" });
  const why = houseTrouble(houseBox(placedOf(file.toString("utf8"))));
  if (why) return response.status(422).json({ error: why, refused: "too_big" });
  let placed;
  try {
    placed = await db("rpc/village_place", { method: "POST", body: { p_account: account, p_model: model, p_test: isTestAccount(claims) } });
  } catch (trouble) {
    if (/not_yours/.test(String(trouble?.message || ""))) {
      return response.status(404).json({ error: "That is not one of your published models.", refused: "not_yours" });
    }
    if (missing(trouble)) return response.status(503).json({ error: "The village is not open on this site yet.", refused: "closed" });
    throw trouble;
  }
  const plot = n(placed?.plot);
  // The name the plot shows (the profile's): null for a new account with no
  // profile, whose studio then asks it (uxaudit13 #3: "by a builder").
  const [founder, person] = await Promise.all([claimFounder(account, "house", isTestAccount(claims)),
    db(`people?account=eq.${account}&select=name`).catch(() => [])]);
  const by = String(person?.[0]?.name || "").trim() || null;
  return response.status(placed?.again ? 200 : 201).json({ plot, again: placed?.again === true, founder, by,
    page: `${origin}/village?house=${plot}${isTestAccount(claims) ? "&tests=1" : ""}` });
}

/// GET ?op=village_mine (session): {plot} of the account's house, or null.
export async function villageMine(request, response, { claims }) {
  response.setHeader("Cache-Control", "private, no-store");
  try {
    const rows = await db(`village_houses?account=eq.${claims.sub}&select=plot,test`);
    return response.status(200).json({ plot: rows[0] ? n(rows[0].plot) : null, test: rows[0]?.test === true });
  } catch (trouble) {
    if (missing(trouble)) return response.status(200).json({ plot: null });
    throw trouble;
  }
}

/// A house as the home's row and the feed's cards are told it. Pure.
export const houseSaid = (one) => ({ plot: one.plot, model: one.model, name: one.name, at: one.at,
  by: one.by && one.handle ? { name: one.by, handle: one.handle } : null, founder: one.founder, thumb: one.thumb });

/// GET ?op=village: {count (the builders who have a house: the house's own
/// not counted), houses (newest first, NEWEST of them), next (the plot the
/// next house gets), founders (how many founding builders there are),
/// founder_next (the number the next one gets, null once the hundred are)}.
/// The home's village row and a new profile's first card say the two
/// numbers as they are (uxaudit16 #7, #8).
export async function villageList(request, response) {
  const tests = testsAsked(request.query || {});
  const [{ houses, next }, founders] = await Promise.all([villageHouses(tests), foundersShown(tests)]);
  const newest = [...houses].sort((a, b) => (Date.parse(b.at) || 0) - (Date.parse(a.at) || 0)).slice(0, NEWEST);
  response.setHeader("Cache-Control", tests ? TESTS_CACHE : KEPT);
  return response.status(200).json({ count: houses.filter((one) => !isHouses(one)).length, houses: newest.map(houseSaid),
    next: n(next) || null, founders: founders.count, founder_next: founders.next ?? null });
}

/// Each house of [houses] with its file's text and box, read from the
/// store a few at a time; a house whose file is gone is left out.
async function withTexts(houses, getFile) {
  const out = [];
  for (let k = 0; k < houses.length; k += 8) {
    const read = await Promise.all(houses.slice(k, k + 8).map(async (one) => {
      const file = await getFile(`${one.model}.mpd`).catch(() => null);
      if (!file) return null;
      const text = file.toString("utf8");
      return { ...one, text, box: houseBox(placedOf(text)) };
    }));
    out.push(...read.filter((one) => one && one.box));
  }
  return out;
}

/// The village's file as it is now, for [tests]: villageText's answer, its
/// street through the next plot (streetEnd), with [next].
async function villageNow(tests, origin, getFile) {
  const { houses, next } = await villageHouses(tests);
  return { ...villageText(await withTexts(houses, getFile), origin, partsTable(), { through: streetEnd(next) }), next };
}

/// /village/scene.json: the village packed for the 3D view.
export async function villageScene(request, response, { origin, getFile, storeRoot, sceneOf }) {
  const tests = testsAsked(request.query || {});
  const root = storeRoot();
  const { text } = await villageNow(tests, origin, getFile);
  let scene = null;
  try {
    scene = root ? sceneOf(text, root, "village") : null;
  } catch {
    scene = null;
  }
  if (!scene) return response.status(503).setHeader("Cache-Control", NO_STORE).json({ error: "This site cannot draw the village in 3D just now." });
  response.setHeader("Cache-Control", tests ? TESTS_CACHE : KEPT);
  return response.status(200).json(scene);
}

/// [r, g, b] laid [cover] (0 to 1) over the RGBA pixel at [at] of [data]: as
/// it was on an opaque picture, and on a clear one's empty pixel the stroke
/// alone, as much as it covers.
function blend(data, at, r, g, b, cover) {
  const was = data[at + 3] / 255;
  const now = was * (1 - cover) + cover;
  [r, g, b].forEach((v, k) => {
    data[at + k] = now > 0 ? Math.round((data[at + k] * was * (1 - cover) + v * cover) / now) : 0;
  });
  data[at + 3] = Math.round(now * 255);
}

/// A ring round [box] (an {x0, y0, x1, y1} on the picture) drawn into
/// [picture] ({width, height, data} RGBA): two rounded strokes, the
/// site's yellow over a dark edge, so it shows on grass, road and sky.
export function ring(picture, box) {
  const { width, height, data } = picture;
  const cx = (box.x0 + box.x1) / 2;
  const cy = (box.y0 + box.y1) / 2;
  const rx = Math.max(18, (box.x1 - box.x0) / 2 * 1.18);
  const ry = Math.max(18, (box.y1 - box.y0) / 2 * 1.18);
  const thick = Math.max(4, Math.round(Math.min(width, height) / 110));
  const paint = (r, g, b, outer) => {
    for (let y = Math.max(0, Math.floor(cy - ry - outer - 1)); y <= Math.min(height - 1, Math.ceil(cy + ry + outer + 1)); y += 1) {
      for (let x = Math.max(0, Math.floor(cx - rx - outer - 1)); x <= Math.min(width - 1, Math.ceil(cx + rx + outer + 1)); x += 1) {
        // How far from the ellipse, in pixels, roughly: its own scale.
        const d = (Math.hypot((x - cx) / rx, (y - cy) / ry) - 1) * Math.min(rx, ry);
        // Softened over its last pixel, so its edge is smooth.
        const cover = Math.max(0, Math.min(1, outer + 0.5 - Math.abs(d)));
        if (cover <= 0) continue;
        blend(data, (y * width + x) * 4, r, g, b, cover);
      }
    }
  };
  paint(30, 32, 38, thick / 2 + 2);
  paint(255, 207, 26, thick / 2);
}

/// A plot marked out on the ground, drawn into [picture] ({width, height,
/// data} RGBA) round [corners] (four points on the picture, in order round
/// it): a dashed line in white over a dark edge, as a lot waiting to be
/// built on is marked, and as the home's row draws its empty plots
/// (web/index.html .village-strip .plot, dashed). A house asked for is
/// ringed whole in the site's yellow (ring); a plot waiting is never.
export function markOut(picture, corners) {
  const { width, height, data } = picture;
  const thick = Math.max(3, Math.round(Math.min(width, height) / 160));
  const dash = thick * 3.2;
  // Each side with how far round the outline it starts, so the dashes run on round its corners.
  const sides = [];
  let round = 0;
  corners.forEach((from, k) => {
    const to = corners[(k + 1) % corners.length];
    const long = Math.hypot(to[0] - from[0], to[1] - from[1]);
    sides.push({ from, to, long, start: round });
    round += long;
  });
  const paint = (r, g, b, outer) => {
    for (const { from, to, long, start } of sides) {
      if (long < 1) continue;
      const [ux, uy] = [(to[0] - from[0]) / long, (to[1] - from[1]) / long];
      for (let y = Math.max(0, Math.floor(Math.min(from[1], to[1]) - outer - 1)); y <= Math.min(height - 1, Math.ceil(Math.max(from[1], to[1]) + outer + 1)); y += 1) {
        for (let x = Math.max(0, Math.floor(Math.min(from[0], to[0]) - outer - 1)); x <= Math.min(width - 1, Math.ceil(Math.max(from[0], to[0]) + outer + 1)); x += 1) {
          const along = Math.max(0, Math.min(long, (x - from[0]) * ux + (y - from[1]) * uy));
          if (Math.floor((start + along) / dash) % 2) continue;
          const d = Math.hypot(x - (from[0] + ux * along), y - (from[1] + uy * along));
          const cover = Math.max(0, Math.min(1, outer + 0.5 - d));
          if (cover <= 0) continue;
          blend(data, (y * width + x) * 4, r, g, b, cover);
        }
      }
    }
  };
  paint(30, 32, 38, thick / 2 + 1.5);
  paint(255, 255, 255, thick / 2);
}

/// The ground corners of a box drawModel marked ([marked].corners, its
/// eight in x, y, z order), in order round it at its top: markOut's.
export const groundOf = (marked) => [0, 4, 5, 1].map((k) => marked.corners[k]);

/// /village.png and /village/N.png: the village's picture, N's house ringed
/// (the share card of /village?house=N), else the next plot marked out as
/// waiting (markOut): never an empty picture, nor none, with no house yet.
/// 404 for a plot with no house shown.
export async function villagePicture(request, response, { origin, getFile, storeBytes, storeRoot, drawModel, pngOf, paletteOf }) {
  const tests = testsAsked(request.query || {});
  const asked = n(request.query?.house);
  const { text, plots, waiting, next } = await villageNow(tests, origin, getFile);
  const placedHouse = asked ? plots.find((one) => one.plot === asked) : null;
  if (asked && !placedHouse) return response.status(404).setHeader("Cache-Control", NO_STORE).json({ error: "There is no house on that plot." });
  const table = partsTable();
  const placed = await withMeshes(placedOf(text, table), storeBytes, storeRoot);
  if (!placed.some((one) => one.bytes)) return response.status(503).setHeader("Cache-Control", NO_STORE).json({ error: "This site cannot draw the village just now." });
  const plotNext = asked ? null : waiting.find((one) => one.plot === next);
  // A house's picture is its share card: framed on it, about half the
  // picture's height, its neighbours at the sides (uxaudit13 #6: the whole
  // street left it some 20 px of a chat's card).
  // ?ground=none: no ground behind the street, for the page's frame, which
  // is the theme's (uxaudit14 #10: a bright box on the dark page). A chat's
  // card asks without it, and gets the ground.
  const picture = drawModel(placed, paletteOf(table), { mark: placedHouse ? plotBox(placedHouse) : plotNext ? waitingBox(plotNext) : null,
    fit: placedHouse ? { box: plotBox(placedHouse), share: 0.5, around: PLOT * 1.2 } : null, clear: request.query?.ground === "none" });
  if (placedHouse && picture.marked) ring(picture, picture.marked);
  if (plotNext && picture.marked) markOut(picture, groundOf(picture.marked));
  response.setHeader("Content-Type", "image/png");
  response.setHeader("Cache-Control", tests ? TESTS_CACHE : KEPT);
  response.setHeader("X-Content-Type-Options", "nosniff");
  return response.status(200).end(pngOf(picture));
}

/// Each part of [placed] (placedOf's) given its geometry's bytes from the
/// store, read once a mesh; null where the store has none.
/// [asked] goes to storeBytes ({seconds}); past [until] (a Date.now()), nothing more is fetched.
async function withMeshes(placed, storeBytes, storeRoot, asked = undefined, until = Infinity) {
  const root = storeRoot();
  const meshes = new Map();
  for (const one of placed) {
    if (!meshes.has(one.mesh)) {
      const bytes = root && Date.now() < until ? await storeBytes(`${one.mesh}.lbm`, asked).catch(() => null) : null;
      meshes.set(one.mesh, bytes ? bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.length) : null);
    }
    one.bytes = meshes.get(one.mesh);
  }
  return placed;
}

/// The most a house tried on a plot (villageTry) may be: its text, and its
/// parts. The guide's house is 9 parts in some 2 KB; a house built on for an
/// afternoon stays well under both. A picture is drawn for each ask, so what
/// one ask can make the function draw is bounded here.
export const TRY_MOST_TEXT = 64 * 1024;
export const TRY_MOST_PARTS = 400;
/// The tried picture's size: the door's, wider than a share card, so the
/// street reads across a phone's sheet at a third of its height.
export const TRY_WIDTH = 960;
export const TRY_HEIGHT = 440;

/// [text] (a house not in the village yet) as a house on plot [next], as
/// villageText lays one (withTexts'), its box null with nothing in it. Pure.
export function triedHouse(next, text, given = partsTable()) {
  return { plot: n(next), model: "", name: "your house", by: null, text, box: houseBox(placedOf(text, given), given) };
}

/// The parts of [house] (triedHouse's) as villageText stands it on its plot,
/// without the plot's ground and road: what villageTry lays over the street.
export function standingOn(house, given = partsTable()) {
  const laid = villageText([house], "", given);
  const plates = new Set([PLATE_16, ROAD_PLATE].map((name) => name.replace(/\.dat$/, "")));
  return { placed: placedOf(laid.text, given).filter((one) => !plates.has(one.part)), at: laid.plots[0] || null };
}

/// [over] (a picture drawn clear, with its alpha) laid over [under] (one the
/// same size), each pixel as much as it covers.
export function laidOver(under, over) {
  for (let at = 0; at < over.data.length; at += 4) {
    const cover = over.data[at + 3] / 255;
    if (cover > 0) blend(under.data, at, over.data[at], over.data[at + 1], over.data[at + 2], cover);
  }
  return under;
}

/// The ground the tried house stands on, marked out round it (villageTry):
/// its footprint with two studs of its plot round it, at the studs' tops, as
/// plotBox rings a placed house's. Pure.
export const triedGround = (placed) => ({ ...plotBox(placed), y0: -4, y1: -4 });

/// What one sender may have drawn (villageTry), by its address (no account
/// asks): a person presses Put it in the village once or twice. And what all
/// senders together may, an hour and a day: the most the drawing can cost,
/// whoever asks (the owner's cost rule: a script on many addresses stops
/// here). Counted by supabase/moderation.sql may_act, as clips and follows are.
export const TRY_PER_ADDRESS = { per_hour: 10, per_day: 30 };
export const TRY_ALL = { per_hour: 300, per_day: 1500 };
/// Said when a limit is reached; the door then asks in its own words.
export const TRY_LIMIT_SAID = {
  address: "Many houses were tried on a plot from this network in the last hour. Sign in to put yours in.",
  all: "Many houses were tried on a plot in the last hour. Sign in to put yours in.",
};
/// A picture drawn is kept this long, the last TRY_KEPT_MOST of them, by its
/// house's text: the same house asked again (a second press, Not now and the
/// press again) is answered without drawing or counting. In the instance's
/// memory: a cold instance draws once more, which the limits count.
export const TRY_KEPT_MS = 2 * 60 * 1000;
export const TRY_KEPT_MOST = 32;
/// How long one ask may spend: each part's geometry fetched at most this long,
/// and nothing drawn once the fetches have taken the whole budget.
export const TRY_FETCH_S = 5;
export const TRY_BUDGET_MS = 9000;
/// The street drawn round the tried plot: the plots this far either way along
/// its row, and the rows before and behind it. The picture shows about a plot
/// either side; parts farther off are not drawn, however long the street grows.
const NEAR_X = 3 * PLOT;
const NEAR_Z = 2 * (PLOT + ROAD);

const kept = new Map();

/// The key a tried house is kept by: its text, in the test village or not. Pure.
export const triedKey = (text, tests) => createHash("sha256").update(`${tests ? "tests" : "people"}\n${text}`).digest("hex");

/// The answer kept for [key], or null when there is none or it is older than TRY_KEPT_MS.
export function keptTry(key, now = Date.now()) {
  const one = kept.get(key);
  if (!one || now - one.at > TRY_KEPT_MS) {
    kept.delete(key);
    return null;
  }
  return one.body;
}

/// [body] kept for [key], the oldest let go past TRY_KEPT_MOST.
export function keepTry(key, body, now = Date.now()) {
  kept.delete(key);
  kept.set(key, { at: now, body });
  while (kept.size > TRY_KEPT_MOST) kept.delete(kept.keys().next().value);
}

/// Whether [address] may have a house drawn now: "ok", else "address" (its own
/// limit) or "all" (everyone's). [mayAct] (actor, act, {per_hour, per_day}) is
/// may_act's: true, and counted, when under both. Its own limit is asked first,
/// so one sender's refused asks never spend everyone's.
export async function mayTry(address, mayAct, limits = { address: TRY_PER_ADDRESS, all: TRY_ALL }) {
  if (!(await mayAct(`village_try:${address || "unknown"}`, "village_try", limits.address))) return "address";
  if (!(await mayAct("village_try:all", "village_try_all", limits.all))) return "all";
  return "ok";
}

/// The parts of [placed] (placedOf's, as villageText lays the street) near the
/// plot [at] (plotAt's): what the tried picture can show. Pure.
export const nearTried = (placed, at) => placed.filter((one) => Math.abs(one.m[0] - at.x) <= NEAR_X
  && Math.abs(one.m[2] - at.z) <= NEAR_Z);

/// POST ?op=village_try {model}: the village's picture with [model] (the
/// LDraw text of a house that is not in it: a signed-out person's first
/// house, from the guide's end card) standing on the next free plot, the plot
/// marked out round it as a plot waiting is (markOut), framed on it with its
/// neighbours at the sides (villagedoor, docs/APP_UX16.md F3: the door asked
/// for an account and showed nothing of the plot). {plot, picture (a JPEG,
/// base64), width, height}. The plot is the next one as the database says it
/// now, never held: another house may take it first, and village_place then
/// gives the one after. Kept nowhere and by no cache: drawn, answered, gone.
/// Asks no session: the door shows it before there is one. A house over its
/// plot answers 422 with why, as village_place would; too much to draw, 413.
export async function villageTry(request, response, { origin, getFile, storeBytes, storeRoot, drawModel, jpegOf, paletteOf,
  address = "", mayAct, housesOf = villageHouses, limits = undefined, now = Date.now }) {
  response.setHeader("Cache-Control", NO_STORE);
  const began = now();
  const text = request.body?.model;
  if (typeof text !== "string" || !text.trim()) return response.status(400).json({ error: "send the house: {model: <its LDraw text>}" });
  if (text.length > TRY_MOST_TEXT) return response.status(413).json({ error: "That is too big to try on a plot.", refused: "too_much" });
  const table = partsTable();
  if (placedOf(text, table).length > TRY_MOST_PARTS) {
    return response.status(413).json({ error: "That is too big to try on a plot.", refused: "too_much" });
  }
  const tests = testsAsked(request.query || {});
  // The same house asked again within TRY_KEPT_MS: the picture it had, nothing drawn or counted.
  const key = triedKey(text, tests);
  const again = keptTry(key, began);
  if (again) return response.status(200).json({ ...again, kept: true });
  // Counted before anything is read or drawn: a refused ask costs one count.
  const may = mayAct ? await mayTry(address, mayAct, limits) : "address";
  if (may !== "ok") return response.status(429).json({ error: TRY_LIMIT_SAID[may], refused: may });
  const { houses, next } = await housesOf(tests);
  const tried = triedHouse(next, text, table);
  const why = houseTrouble(tried.box);
  if (why) return response.status(422).json({ error: why, refused: "too_big", plot: n(next) });
  // The street as it is near the next plot, laid and waiting; then the house on it.
  const at = plotAt(next);
  const near = houses.filter((one) => {
    const there = plotAt(one.plot);
    return Math.abs(there.x - at.x) <= NEAR_X && Math.abs(there.z - at.z) <= NEAR_Z;
  });
  const street = villageText(await withTexts(near, getFile), origin, table, { through: streetEnd(next) });
  const own = standingOn(tried, table);
  // Its parts' geometry first (what the door is about), then the street's, each fetch bounded, none begun past the budget.
  const fetching = { seconds: TRY_FETCH_S };
  const until = began + TRY_BUDGET_MS;
  const standing = await withMeshes(own.placed, storeBytes, storeRoot, fetching, until);
  const placed = await withMeshes(nearTried(placedOf(street.text, table), at), storeBytes, storeRoot, fetching, until);
  if (!own.at || !placed.some((one) => one.bytes) || !standing.some((one) => one.bytes) || now() - began > TRY_BUDGET_MS) {
    return response.status(503).json({ error: "This site cannot draw the village just now.", plot: n(next) });
  }
  // Both drawn framed on the same box, so they meet: the street with the
  // house's ground marked out, then the house over it, which a line on the
  // ground never crosses. Framed as a placed house's card is (villagePicture),
  // a little nearer, as the door shows it small: the house some 60% of the
  // picture's height, a neighbour's house half in at the side.
  const palette = paletteOf(table);
  const fit = { box: plotBox(own.at), share: 0.6, around: PLOT * 0.9 };
  const picture = drawModel(placed, palette, { width: TRY_WIDTH, height: TRY_HEIGHT, mark: triedGround(own.at), fit });
  if (picture.marked) markOut(picture, groundOf(picture.marked));
  laidOver(picture, drawModel(standing, palette, { width: TRY_WIDTH, height: TRY_HEIGHT, fit, clear: true }));
  const body = { plot: n(next), picture: Buffer.from(jpegOf(picture)).toString("base64"), width: picture.width,
    height: picture.height };
  keepTry(key, body, now());
  return response.status(200).json(body);
}

// ---------------------------------------------------------------------------
// The page.

const langOf = (query) => (SITE_LANGS.includes(String(query?.lang || "")) ? String(query.lang) : "en");
const DAY = (code) => new Intl.DateTimeFormat(code === "en" ? "en-GB" : code, { day: "numeric", month: "short", timeZone: "UTC" });

/// "Founding builder · no. 7" as a chip. Pure.
export function founderChipHtml(no) {
  if (!Number.isInteger(no) || no < 1) return "";
  return `<span class="pill new founder-chip" title="${escapeHtml(say("One of the first {n} builders to make something public on Brickworks",
    { n: FOUNDERS }))}">${asText(say("Founding builder · no. {n}", { n: no }))}</span>`;
}

/// One house's card on the page. Pure.
export function houseCardHtml(one, { lit = false, newest = false, at = "", lang = "en" } = {}) {
  const who = one.by && one.handle
    ? `<a href="${at}/u/${escapeHtml(one.handle)}">${asText(one.by)}</a>` : asText(say("a builder"));
  const day = Date.parse(one.at) ? DAY(lang).format(Date.parse(one.at)) : "";
  return `<li class="house${lit ? " lit" : ""}" id="house-${one.plot}" data-plot="${one.plot}">
<a class="house-pic" href="${at}/m/${escapeHtml(one.model)}">${one.thumb
  ? `<img src="${escapeHtml(one.thumb)}" alt="" width="320" height="240" loading="lazy" decoding="async">` : ""}</a>
<div class="house-words">
<p class="house-no">${asText(say("House no. {n}", { n: one.plot }))}${newest ? ` <span class="house-new">${asText(say("Newest"))}</span>` : ""}</p>
<p class="house-name"><a href="${at}/m/${escapeHtml(one.model)}">${asText(one.name || say("A house"))}</a></p>
<p class="house-by">${sayHtml("by {who}", { who })}${day ? ` · <time datetime="${escapeHtml(String(one.at))}">${asText(say("moved in {day}", { day }))}</time>` : ""}</p>
${founderChipHtml(one.founder)}
<button type="button" class="pill house-report" data-report-house="${escapeHtml(one.model)}">${asText(say("Report"))}</button>
</div>
</li>`;
}

/// The page's main: [houses] by plot, [founders] {count, wall}, the
/// [house] asked for (a plot number, or 0), and [next], the plot the next
/// house gets. Never an empty room (villageseed): the street's picture is
/// there with no house yet, its next plot marked out, and says so. Pure.
export function villageMainHtml({ houses, founders, house = 0, tests = false, lang = "en", next = 1 }) {
  const at = lang === "en" ? "" : `/${lang}`;
  // The guide's house, in the page's language. The app is /app alone in
  // every language (tools/deploy.sh routes no /de/app: uxaudit13 #2, a 404).
  const tour = lang === "en" ? "/app?tour" : `/app?lang=${lang}&amp;tour`;
  const q = tests ? "?tests=1" : "";
  const asked = house ? houses.find((one) => one.plot === house) : null;
  const newestAt = houses.reduce((most, one) => Math.max(most, Date.parse(one.at) || 0), 0);
  // With no ground of its own: its frame's is the theme's (village.css).
  const picture = `${asked ? `/village/${asked.plot}.png` : "/village.png"}?ground=none${tests ? "&tests=1" : ""}`;
  // The house's own is not a builder moving in.
  const builders = houses.filter((one) => !isHouses(one)).length;
  const lede = builders > 1 ? say("Every house here is someone's first build. {n} builders have moved in.", { n: builders })
    : builders ? say("Every house here is someone's first build. One builder has moved in so far: yours could be next door.")
      : houses.length ? say("Brickworks built the first house, the one the guide teaches. Every house after it is someone's first build: yours moves in next door.")
        : say("Every house here is someone's first build. Build yours in two minutes and it moves in on the next plot.");
  const ringed = asked ? `<p class="village-ringed" role="status">${asText(say("House no. {n} is ringed: {name}", {
    n: asked.plot, name: asked.by ? say("{house}, by {who}", { who: asked.by, house: asked.name || say("A house") }) : asked.name || say("a builder's house") }))}</p>`
    : `<p class="village-waiting" data-plot="${Math.max(1, n(next))}"><span class="village-lot" aria-hidden="true"></span><span>${asText(say("Plot no. {n} is waiting for your house.",
      { n: Math.max(1, n(next)) }))} <a href="${tour}">${asText(say("Build your house"))}</a></span></p>`;
  const wall = founders.wall.length
    ? `<ol class="founders-wall">${founders.wall.map((one) => `<li><a href="${at}/u/${escapeHtml(one.handle)}"><span class="founder-no">${
      asText(say("no. {n}", { n: one.no }))}</span> ${asText(one.name)}</a></li>`).join("")}</ol>` : "";
  const left = FOUNDERS - founders.count;
  // Never "0 of 100": the count only once ten are taken.
  const foundersLine = founders.count >= 10 && left > 0
    ? say("{left} of the first {n} places are left. Make anything public to take one: a house here, a model in the gallery, a challenge entry or a post in Talk.", { left, n: FOUNDERS })
    : left > 0 ? say("The first {n} builders to make something public carry the mark for good: a house here, a model in the gallery, a challenge entry or a post in Talk.", { n: FOUNDERS })
      : say("All {n} places are taken: these are the builders who were here first.", { n: FOUNDERS });
  return `<div class="wrap wide village">
<header class="village-head">
<p class="eyebrow">${asText(say("Community"))}</p>
<h1 id="village-h">${asText(say("The Brickworks village"))}</h1>
<p class="lede">${asText(lede)}</p>
<div class="village-acts">
<a class="cta start" href="${tour}" data-press="village_build">${asText(say("Build your house"))} <span class="arrow" aria-hidden="true">→</span></a>
<a class="cta ghost" id="village-mine" href="${at}/village${q}" data-press="village_find" hidden>${asText(say("Find my house"))}</a>
<button type="button" class="cta ghost" id="village-share" data-press="village_share" aria-haspopup="dialog" aria-controls="share-sheet" hidden>${iconHtml("share")}${asText(say("Share your house"))}</button>
</div>
<p class="note">${asText(say("Two minutes, no account to start. The guide's last card puts your house on the next plot, with your name on it."))}</p>
</header>
<figure class="village-view">
<a class="big" href="${tour}" data-scene="/village/scene.json${q}" aria-label="${escapeHtml(say("View {name} in 3D", { name: say("The Brickworks village") }))}">
<img src="${escapeHtml(picture)}" alt="${escapeHtml(asked ? say("The Brickworks village, house no. {n} ringed", { n: asked.plot }) : say("The Brickworks village"))}" width="1200" height="630" decoding="async" fetchpriority="high">
</a>
${ringed}
</figure>
${houses.length ? `<section class="village-houses" aria-labelledby="houses-h">
<h2 id="houses-h">${asText(say("The houses"))}</h2>
<ol class="houses">${[...houses].reverse().map((one) => houseCardHtml(one, { lit: asked?.plot === one.plot,
    newest: (Date.parse(one.at) || 0) === newestAt, at, lang })).join("\n")}</ol>
</section>` : ""}
<section class="village-founders" aria-labelledby="founders-h">
<h2 id="founders-h">${asText(say("Founding builders"))}</h2>
<p>${asText(foundersLine)}</p>
${wall}
</section>
</div>`;
}

function villageCsp(storeRoot) {
  let store = "";
  try {
    store = new URL(storeRoot()).origin;
  } catch {
    store = "";
  }
  let signIn = "";
  try {
    signIn = new URL(process.env.SUPABASE_URL || "").origin;
  } catch {
    signIn = "";
  }
  const others = [...new Set([signIn, store].filter(Boolean))].map((one) => ` ${one}`).join("");
  return "default-src 'none'; script-src 'self'; img-src 'self' blob: data:; style-src 'self' 'unsafe-inline'; "
    + `connect-src 'self'${others}; worker-src 'self' blob:; base-uri 'none'; form-action 'self'; frame-ancestors 'none'`;
}

/// /village (?house=N): the page.
export async function villagePage(request, response, { origin, storeRoot }) {
  const query = request.query || {};
  const tests = testsAsked(query);
  const lang = langOf(query);
  const words = lang === "en" ? null : siteWords(lang);
  const house = /^[1-9][0-9]{0,5}$/.test(String(query.house || "")) ? Number(query.house) : 0;
  const [{ houses, next }, founders] = await Promise.all([villageHouses(tests), foundersShown(tests)]);
  const asked = house ? houses.find((one) => one.plot === house) : null;
  const html = inLanguage(lang, words, () => {
    // A house's link unfurls with its maker's name (uxaudit13 #6).
    const title = !asked ? say("The Brickworks village")
      : isHouses(asked) ? say("The first house in the Brickworks village")
        : asked.by ? say("{name}'s first house in the Brickworks village", { name: asked.by })
          : say("House no. {n} in the Brickworks village", { n: asked.plot });
    const about = asked
      ? say("{who} built a house in the Brickworks village, where every house is someone's first build. Build yours in two minutes, no account to start.",
        { who: asked.by || say("A builder") })
      : say("Every house in the Brickworks village is someone's first build, each on its own plot with its maker's name. Build yours in two minutes, no account to start.");
    const path = `/village${asked ? `?house=${asked.plot}` : ""}`;
    const copy = (code) => `${origin}${["en", "x-default"].includes(code) ? "" : `/${code}`}${path}`;
    const url = copy(lang);
    // The street as its card too, houses or none: its next plot marked out.
    const image = asked ? `${origin}/village/${asked.plot}.png` : `${origin}/village.png`;
    const { header, footer, head } = siteChrome(lang);
    const alternates = ["en", ...SITE_LANGS, "x-default"].map((code) =>
      `<link rel="alternate" hreflang="${code}" href="${escapeHtml(copy(code))}">`).join("\n");
    return `<!doctype html>
<html lang="${lang}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>${escapeHtml(`${title} · Brickworks`)}</title>
<meta name="description" content="${escapeHtml(about)}">
${tests ? '<meta name="robots" content="noindex">\n' : ""}<link rel="canonical" href="${escapeHtml(url)}">
${alternates}
<meta property="og:type" content="website">
<meta property="og:site_name" content="Brickworks">
<meta property="og:title" content="${escapeHtml(title)}">
<meta property="og:description" content="${escapeHtml(about)}">
<meta property="og:url" content="${escapeHtml(url)}">
<meta property="og:image" content="${escapeHtml(image)}">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:image:alt" content="${escapeHtml(asked ? say("The Brickworks village, house no. {n} ringed", { n: asked.plot }) : say("The Brickworks village"))}">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="${escapeHtml(title)}">
<meta name="twitter:description" content="${escapeHtml(about)}">
<meta name="twitter:image" content="${escapeHtml(image)}">
<link rel="icon" href="/icon.svg" type="image/svg+xml">
<link rel="icon" href="/favicon-32.png" sizes="32x32" type="image/png">
${words ? wordsScript(lang) : ""}${head}
<link rel="stylesheet" href="${STYLES.site}">
<link rel="stylesheet" href="${STYLES.directory}">
<link rel="stylesheet" href="/view3d.css">
<link rel="stylesheet" href="/village.css">
<script src="/village-page.js" type="module"></script>
<script src="/follow.js" type="module"></script>
</head>
<body>
<a class="skip" href="#main">${asText(say("Skip to content"))}</a>
${header}
<main id="main">
${villageMainHtml({ houses, founders, house: asked ? asked.plot : 0, tests, lang, next })}
</main>
${footer}
</body>
</html>`;
  });
  return sendPage(response, house && !asked ? 404 : 200, html, villageCsp(storeRoot), tests);
}

/// [html] sent as the page, with its policy and how long it is kept.
function sendPage(response, status, html, policy, tests) {
  response.setHeader("Content-Type", "text/html; charset=utf-8");
  response.setHeader("Content-Security-Policy", policy);
  response.setHeader("X-Content-Type-Options", "nosniff");
  response.setHeader("Referrer-Policy", "strict-origin-when-cross-origin");
  // A house not there yet is never kept: asked again a moment after it moves
  // in (the guide's See it in the village), it is there.
  response.setHeader("Cache-Control", tests ? TESTS_CACHE : status === 200 ? KEPT : NO_STORE);
  return response.status(status).end(html);
}
