// A shared model's parts list (2026-10-26, site278): what a builder would
// have to buy, read from the stored .mpd here, so every model already shared
// has one without its owner publishing again.
//
// It is the app's own list (src/assembly/inventory.gd Inventory.of, as
// count_of_text reads a file), so the page and the app say one count and the
// same lots: sub-models expanded, a colour 16 part in the colour it is placed
// in; a sticker counted; a hose, a tube, a flexible axle or a string a
// Brickworks file lays as segments counted once, as the straight part nearest
// its length (Flex.real_part); an LDCad hose (`0 !LDCAD GENERATED`) one
// flexible part of its own (CustomParts' skin), its end pieces as themselves;
// a part the file carries counted as a made one; and a ~ piece LDraw draws a
// bigger part with, a primitive placed in the model and a reference to
// nothing known, none. A lot is a part in a colour.
//
// What it needs of the catalogue, every part's name and kind, LDraw's moves,
// the shops' numbers and each colour's, is a table (deriveTable), written
// beside the share function at deploy as _parts_table.json
// (tools/web/part_facts.mjs) and worked out of assets/generated in a checkout,
// so the two cannot say different things.
//
// The exports are the three the app makes (src/assembly/shop_lists.gd): a
// BrickLink wanted list (BrickLink's XML: ITEMTYPE, ITEMID, COLOR, MINQTY in
// <INVENTORY>), a Rebrickable parts list (its CSV import: Part, Color,
// Quantity), a lot left off where the shop has no number for its colour, and
// a made part, which no shop sells; and the LEGO® Pick a Brick list (its upload:
// elementId, quantity), a lot with no element number known left off and
// counted, never guessed. A part in a direct colour (0x2RRGGBB) is listed in
// the nearest colour still made, as the app lists it (standIn).

import { existsSync, readFileSync } from "node:fs";
import { createHash } from "node:crypto";
import { deflateSync } from "node:zlib";
import { directOf, isDirect } from "./_colours.js";
// A sub-file's name as LDraw compares it (LdrModel._key).
import { afterFields, keyOf, sectionKey, stemOf } from "./_subfiles.js";
import { pinTurn } from "./_card.js";

let table = null;

/// The catalogue's facts this list needs, read once: from _parts_table.json
/// beside this file in a deployment, or out of the catalogue in a checkout.
/// Null where there are neither.
export function partsTable() {
  if (table) return table;
  const beside = new URL("./_parts_table.json", import.meta.url);
  if (existsSync(beside)) {
    table = JSON.parse(readFileSync(beside, "utf8"));
    return table;
  }
  const at = (name) => new URL(`../assets/generated/${name}`, import.meta.url);
  if (existsSync(at("catalogue.json")) && existsSync(at("colors.json"))) {
    const elements = existsSync(at("elements.json")) ? JSON.parse(readFileSync(at("elements.json"), "utf8")) : {};
    table = deriveTable(JSON.parse(readFileSync(at("catalogue.json"), "utf8")),
      JSON.parse(readFileSync(at("colors.json"), "utf8")), elements);
    return table;
  }
  return null;
}

/// A table named by hand (a check run where the checkout has no catalogue).
export function useTable(given) {
  table = given;
  return table;
}

const names = new Map();

/// The names a language [code] (de, fr, es) gives parts, colours and
/// categories, as the app says them (src/dev/write_part_names.gd: the
/// parts bin's own words, PartWords, and the po's), so a parts list on the
/// site and in the app name a part alike: {parts: {id: name}, colours:
/// {code: name}, categories: {name: name}}, read once, from
/// _part_names_<code>.json beside this file in a deployment, or in a
/// checkout from its own web build's (build/web/part_names, export.sh).
/// Null where there is neither: the list then says LDraw's names.
export function partNames(code) {
  if (!/^[a-z]{2}$/.test(String(code))) return null;
  if (names.has(code)) return names.get(code);
  let found = null;
  for (const at of [new URL(`./_part_names_${code}.json`, import.meta.url),
    new URL(`../build/web/part_names/part_names_${code}.json`, import.meta.url)]) {
    if (!existsSync(at)) continue;
    found = JSON.parse(readFileSync(at, "utf8"));
    break;
  }
  names.set(code, found);
  return found;
}

/// A language's names given by hand (a check run).
export function useNames(code, given) {
  names.set(code, given);
  return given;
}

/// [lot]'s part, colour and category as [given] (partNames) says them:
/// {said, colour_said, category_said}, each only where it has words for
/// it. A made part is what its maker called it, but a file's own copy of
/// a catalogue part (copy_of) is that part.
export function namesOf(lot, given) {
  if (!given) return {};
  const part = lot.custom ? lot.copy_of : lot.part;
  const named = { said: part ? given.parts?.[part] : undefined, colour_said: given.colours?.[String(lot.colour)],
    category_said: given.categories?.[lot.category] };
  return Object.fromEntries(Object.entries(named).filter(([, one]) => typeof one === "string" && one));
}

/// The flexible parts a Brickworks file lays as pieces (Flex.KINDS): each
/// kind's pieces, how it is measured and the name of the part it is sold as.
const KINDS = {
  ribbed_hose: { family: "pitched", real: "Technic Ribbed Hose", segment: "71944k02", end: "71944k01", pitch: 6.25, tip: 2.5 },
  pneumatic_tube: { family: "scaled", real: "Technic Pneumatic Tube", middle: "71533k03", end: "71533k02", native: 1.0, along: "y" },
  flex_hose: { family: "scaled", real: "Technic Flex-System Hose", middle: "77", end: "u9053", native: 1.0, along: "y" },
  flex_axle: { family: "scaled", real: "Technic Axle Flexible 26", middle: "u9012", native: 360.0, along: "x",
    ends: ["u9011", "u9010"], rigid: [60.0, 116.0], overlap: 10.0 },
  string: { family: "pitched", real: "String Braided", segment: "71149k02", end: "71149k01", pitch: 6.0, along: "x" },
  chain: { family: "links", link: "3711" },
  tread: { family: "links", link: "3873" },
};
const PIECE_KIND = new Map();
for (const [kind, spec] of Object.entries(KINDS)) {
  for (const key of ["segment", "end", "middle", "link"]) if (spec[key]) PIECE_KIND.set(spec[key], kind);
  for (const part of spec.ends || []) PIECE_KIND.set(part, kind);
}

/// What the table holds, from the catalogue, the colours and the elements
/// (assets/generated): every part as [name, category index, flags (1: a
/// Flexible_Section), moved to, BrickLink's number, Rebrickable's number,
/// the hash its geometry is named by], trailing blanks left off; every
/// colour as [name, hex, the LEGO Group's name for it, Rebrickable's number,
/// BrickLink's number, plain code, alpha 0-255]; the element to
/// order for each part in a plain colour; and the straight parts each
/// flexible kind is sold as, shortest first (Flex.lengths_of).
export function deriveTable(catalogue, colours, elements = {}) {
  const categories = [];
  const categoryOf = new Map();
  const parts = {};
  // The shop's name in any case, as LDraw's authors write it ("Bricklink
  // 3010pb029" on 8,704 parts), as PartLibrary.shop_part reads it.
  const shop = (part, name) => {
    const prefix = `${name.toLowerCase()} `;
    const word = (part.keywords || []).find((one) => one.toLowerCase().startsWith(prefix)
      && one.split(" ").length === 2);
    return word ? word.split(" ")[1] : "";
  };
  for (const part of catalogue.parts || []) {
    const category = String(part.category || "");
    if (!categoryOf.has(category)) {
      categoryOf.set(category, categories.length);
      categories.push(category);
    }
    const row = [String(part.name || ""), categoryOf.get(category),
      String(part.kind || "").includes("Flexible_Section") ? 1 : 0, String(part.moved_to || ""),
      shop(part, "BrickLink"), shop(part, "Rebrickable"), String(part.mesh || "")];
    while (row.length > 2 && (row[row.length - 1] === "" || row[row.length - 1] === 0)) row.pop();
    parts[String(part.id)] = row;
  }
  const colourRows = {};
  for (const colour of Array.isArray(colours) ? colours : []) {
    const hex = (colour.rgb || [255, 0, 255]).map((n) => Number(n).toString(16).padStart(2, "0")).join("");
    colourRows[colour.code] = [String(colour.name || ""), hex, String(colour.lego_name || ""),
      Number.isInteger(colour.rebrickable_id) ? colour.rebrickable_id : -1,
      Number.isInteger(colour.bricklink) ? colour.bricklink : -1,
      Number.isInteger(colour.plain_code) ? colour.plain_code : colour.code,
      Number.isInteger(colour.alpha) ? colour.alpha : 255,
      finishOf(String(colour.finish || "solid"), String(colour.name || ""), String(colour.material?.kind || ""))];
  }
  const flex = {};
  for (const [kind, spec] of Object.entries(KINDS)) {
    if (spec.family === "links") continue;
    const found = [];
    for (const part of catalogue.parts || []) {
      const name = String(part.name || "");
      if (!name.startsWith(spec.real) || part.moved_to || name.startsWith("~") || name.includes("Bulges")
        || name.includes("Segment")) continue;
      if (kind === "pneumatic_tube" && !String(part.id).endsWith("-f1")) continue;
      if (kind === "string" && !name.includes("End Studs")) continue;
      found.push([String(part.id), Math.max(...(part.size_ldu || [0, 0, 0]).map(Number))]);
    }
    found.sort((a, b) => (Math.abs(a[1] - b[1]) > 1e-5 ? a[1] - b[1] : a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : 0));
    flex[kind] = found;
  }
  // The colours a direct colour stands in as on a shop's list
  // (PartLibrary.stand_in_codes): solid, opaque, its own plain colour, with
  // a BrickLink number, made now. In code order.
  const standIns = (Array.isArray(colours) ? colours : [])
    .filter((colour) => colour.group === "solid" && (colour.alpha ?? 255) === 255
      && (colour.plain_code ?? colour.code) === colour.code && Number.isInteger(colour.bricklink)
      && colour.bricklink >= 0 && colour.current === true)
    .map((colour) => colour.code).sort((a, b) => a - b);
  return { categories, parts, colours: colourRows, elements: elements.pairs || {}, flex, stand_ins: standIns };
}

/// CIE L*a*b* of "rrggbb" (D65), as HiddenColours.lab works it.
function labOf(hex) {
  const linear = [0, 2, 4].map((at) => {
    const c = Number.parseInt(hex.slice(at, at + 2), 16) / 255;
    return c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
  });
  const x = (0.4124 * linear[0] + 0.3576 * linear[1] + 0.1805 * linear[2]) / 0.95047;
  const y = 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2];
  const z = (0.0193 * linear[0] + 0.1192 * linear[1] + 0.9505 * linear[2]) / 1.08883;
  const f = (t) => (t > 0.008856 ? t ** (1 / 3) : 7.787 * t + 16 / 116);
  return [116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z))];
}

/// CIEDE2000 between two L*a*b* colours, as HiddenColours.de2000 works it.
function de2000(one, two) {
  const POW25_7 = 6103515625;
  const rad = (deg) => (deg * Math.PI) / 180;
  const deg = (r) => (r * 180) / Math.PI;
  const posmod = (v, m) => ((v % m) + m) % m;
  const c1 = Math.sqrt(one[1] * one[1] + one[2] * one[2]);
  const c2 = Math.sqrt(two[1] * two[1] + two[2] * two[2]);
  const cm = ((c1 + c2) / 2) ** 7;
  const g = 0.5 * (1 - Math.sqrt(cm / (cm + POW25_7)));
  const a1 = (1 + g) * one[1];
  const a2 = (1 + g) * two[1];
  const c1p = Math.sqrt(a1 * a1 + one[2] * one[2]);
  const c2p = Math.sqrt(a2 * a2 + two[2] * two[2]);
  const h1 = posmod(deg(Math.atan2(one[2], a1)), 360);
  const h2 = posmod(deg(Math.atan2(two[2], a2)), 360);
  const both = c1p * c2p !== 0;
  let dh = 0;
  if (both) {
    dh = h2 - h1;
    if (dh > 180) dh -= 360;
    else if (dh < -180) dh += 360;
  }
  const dl = two[0] - one[0];
  const dc = c2p - c1p;
  const dhh = 2 * Math.sqrt(c1p * c2p) * Math.sin(rad(dh) / 2);
  const lm = (one[0] + two[0]) / 2;
  const cpm = (c1p + c2p) / 2;
  let hm = h1 + h2;
  if (both) {
    if (Math.abs(h1 - h2) <= 180) hm = (h1 + h2) / 2;
    else if (h1 + h2 < 360) hm = (h1 + h2 + 360) / 2;
    else hm = (h1 + h2 - 360) / 2;
  }
  const t = 1 - 0.17 * Math.cos(rad(hm - 30)) + 0.24 * Math.cos(rad(2 * hm))
    + 0.32 * Math.cos(rad(3 * hm + 6)) - 0.2 * Math.cos(rad(4 * hm - 63));
  const theta = 30 * Math.exp(-(((hm - 275) / 25) ** 2));
  const cp7 = cpm ** 7;
  const rc = 2 * Math.sqrt(cp7 / (cp7 + POW25_7));
  const l50 = (lm - 50) * (lm - 50);
  const x = dl / (1 + 0.015 * l50 / Math.sqrt(20 + l50));
  const y = dc / (1 + 0.045 * cpm);
  const z = dhh / (1 + 0.015 * cpm * t);
  return Math.sqrt(Math.max(0, x * x + y * y + z * z - Math.sin(rad(2 * theta)) * rc * y * z));
}

/// The catalogue colour a shop's list orders a part of direct colour [code]
/// in, as the app chooses it (PartLibrary.catalogue_nearest): the nearest by
/// CIEDE2000 of the table's stand_ins, the lowest code of two as near; -1
/// for a palette code or a table with none.
export function standIn(code, given = partsTable()) {
  if (!isDirect(code) || !given) return -1;
  const here = labOf(directOf(code).hex);
  let best = -1;
  let gap = Infinity;
  for (const choice of given.stand_ins || []) {
    const row = given.colours[choice];
    if (!row) continue;
    const apart = de2000(here, labOf(row[1]));
    if (apart < gap) {
      gap = apart;
      best = choice;
    }
  }
  return best;
}

/// How a colour's plastic is drawn, as the app's number for it
/// (PartLibrary.finish_for, BrickColor.Finish): the GLB a model is placed in
/// a room with gives each its finish as Export does (MeshExport.material_for).
export const FINISH = { PLASTIC: 0, CHROME: 1, METAL: 2, PEARL: 3, SPECKLE: 4, GLITTER: 5, OPAL: 6, GLOW: 7,
  FLUORESCENT: 8, RUBBER: 9, FABRIC: 10, MILKY: 11 };
function finishOf(finish, name, materialKind) {
  const named = { chrome: "CHROME", metal: "METAL", pearlescent: "PEARL", speckle: "SPECKLE", glitter: "GLITTER",
    opalescent: "OPAL", glow: "GLOW", rubber: "RUBBER", fabric: "FABRIC" }[finish];
  if (named) return FINISH[named];
  if (materialKind === "glitter") return FINISH.GLITTER;
  if (materialKind === "speckle") return FINISH.SPECKLE;
  if (name.includes("Neon")) return FINISH.FLUORESCENT;
  if (name.includes("Milky")) return FINISH.MILKY;
  return FINISH.PLASTIC;
}

// ---------------------------------------------------------------------------
// The file, read as the app reads it (LdrModel.parse).

const fileOf = (path) => path.slice(path.lastIndexOf("/") + 1);
const baseOf = (name) => (name.lastIndexOf(".") > 0 ? name.slice(0, name.lastIndexOf(".")) : name);

/// A colour token: a palette number, or 0x2RRGGBB kept as the number it is;
/// null for one nobody can read (LdrModel._colour).
function colourOf(token) {
  if (/^[+-]?\d+$/.test(token)) return Number(token);
  if (/^0x2[0-9a-f]{6}$/i.test(token)) return parseInt(token.slice(2), 16);
  return null;
}

const NUMBER = /^[-+]?(\d+\.?\d*|\.\d+)([eE][-+]?\d+)?$/;

const declaresPart = (lines) => lines.slice(0, 16)
  .some((raw) => raw.trim().startsWith("0 !LDRAW_ORG") && raw.trim().toLowerCase().includes("part"));

/// Whether a section says it is one of a library's files, not a model: a
/// part, a shortcut, a primitive (LdrModel.declares_library_file).
const declaresLibraryFile = (lines) => {
  const org = lines.slice(0, 16).map((raw) => raw.trim()).find((line) => line.startsWith("0 !LDRAW_ORG"));
  return org !== undefined && !org.toLowerCase().includes("model");
};

/// The number [word] says on a `0 !BRICKWORKS COPY n` line, its own or one of
/// copiesSaid's: 1 to 9 digits and nothing else, else 0, none. The app reads
/// it by the same rule (LdrModel.copy_number).
const copyNumber = (word) => (/^[0-9]{1,9}$/.test(word) ? Number(word) : 0);

/// The numbers a `0 !BRICKWORKS COPY n` line's [words] after its own number
/// say of the copies inside that copy, "Wing#2=3" each (LdrModel.copies_said):
/// path -> number.
function copiesSaid(words) {
  const out = new Map();
  for (const word of words) {
    const at = word.lastIndexOf("=");
    const number = at > 0 ? copyNumber(word.slice(at + 1)) : 0;
    if (number <= 0) continue;
    try {
      out.set(decodeURIComponent(word.slice(0, at)), number);
    } catch {
      // A word no writer of this app made: it says nothing.
    }
  }
  return out;
}

/// [text] as its sub-models, the parts it carries and its LDCad-generated
/// sections: {main, submodels: key -> {name, title, placements}, carried:
/// file name -> text, sections: name -> text, generated: Set of keys}, each
/// sub-model by its name as LDraw compares it (keyOf), the first block of a
/// name the one a reference means, as LDView reads it, and a later one read
/// as nothing (LdrModel.parse). Each placement {part, ref, colour, m, copy,
/// copiesIn, within}: [ref] what it names (keyOf), [copy] the copy of a
/// sub-model a reference is (`0 !BRICKWORKS COPY n` before it, 0 where none
/// says), [copiesIn] the numbers that line says of the copies inside it
/// (copiesSaid), [within] the copy built in its sub-model's steps it is in
/// (`0 !BRICKWORKS IN path`, to the next or the step's end), as
/// LdrModel.parse reads them.
function parse(text) {
  const submodels = new Map();
  const implicit = { name: "model", title: "", placements: [] };
  submodels.set("model", implicit);
  let main = implicit;
  let current = implicit;
  let currentKey = "model";
  let mainKey = "model";
  let firstFile = true;
  let section = "";
  const sections = new Map();
  const blocks = new Map();
  let inData = false;
  const generated = new Set();
  let author = "";
  let copyNext = 0;
  let copiesNext = new Map();
  let within = "";
  // Where each part's line is (placesOf): its section's name as the FILE
  // line gives it ("" for a file with none) and its line in that section,
  // the FILE line being 0.
  let sectionName = "";
  let lineIn = 0;
  // The author's step each part is put down in, counted in its section
  // (authoredSteps): a STEP after no part opens none.
  let stepIn = 0;
  let stepped = false;
  for (const raw of text.split("\n")) {
    lineIn += 1;
    const line = raw.trim();
    if (inData) {
      if (line.startsWith("0 !:")) continue;
      inData = false;
    }
    if (line.startsWith("0 !DATA ") || line.startsWith("0 !DATA\t")) {
      section = "";
      inData = true;
      continue;
    }
    const spaced = line.split(/\s+/).filter(Boolean);
    const fileLine = spaced.length >= 2 && spaced[0] === "0" && /^(FILE|NOFILE|!DATA)$/i.test(spaced[1]);
    if (section && !fileLine) sections.get(section).push(raw.replace(/\r$/, ""));
    if (line === "") continue;
    const tokens = line.split(/\s+/);
    if (tokens[0] === "0") {
      if (tokens.length < 2) continue;
      const keyword = tokens[1].toUpperCase();
      if (keyword === "NOFILE") section = "";
      if (keyword === "FILE") {
        const name = afterFields(raw, 2);
        sectionName = name;
        lineIn = 0;
        stepIn = 0;
        stepped = false;
        currentKey = sectionKey(name, blocks);
        section = currentKey;
        sections.set(section, []);
        current = { name, title: "", placements: [] };
        within = "";
        if (firstFile) {
          main = current;
          mainKey = currentKey;
          submodels.delete("model");
          firstFile = false;
        }
        if (!currentKey.includes("\n")) submodels.set(currentKey, current);
      } else if (keyword === "STEP" || keyword === "ROTSTEP") {
        // Steps say nothing of what is in it, but end a copy built in them.
        within = "";
        if (stepped) stepIn += 1;
        stepped = false;
      } else if (keyword === "!BRICKWORKS" && tokens[2] === "COPY" && tokens.length > 3) {
        copyNext = copyNumber(tokens[3]);
        copiesNext = copiesSaid(tokens.slice(4));
      } else if (keyword === "!BRICKWORKS" && tokens[2] === "IN") {
        within = line.slice(line.toUpperCase().indexOf(keyword) + keyword.length).trim().slice(2).trim();
      } else if (keyword === "!LDCAD" && tokens[2] === "GENERATED" && !generated.has(currentKey)) {
        generated.add(currentKey);
      } else if (keyword === "AUTHOR:" && !author && current === main && current.placements.length === 0
        && stepIn === 0) {
        // Whose the file is: its own model's head says, never a sub-model's
        // (LdrModel.parse). A file an older build wrote whole for someone
        // else's with no Author line headed each sub-model "Author:
        // Brickworks", and roomOf stood it as the app's own where the app says
        // someone else's (the looseask recheck).
        author = tokens.slice(2).join(" ");
      } else if (!current.title && current.placements.length === 0 && !keyword.startsWith("!") && keyword !== "BFC"
        && keyword !== "NAME:" && keyword !== "NOFILE" && !tokens[1].startsWith("//")) {
        current.title = tokens.slice(1).join(" ").trim();
      }
      continue;
    }
    if (tokens[0] !== "1" || tokens.length < 15) continue;
    const colour = colourOf(tokens[1]);
    if (colour === null) continue;
    if (!tokens.slice(2, 14).every((t) => NUMBER.test(t))) continue;
    const numbers = tokens.slice(2, 14).map(Number);
    const named = afterFields(raw, 14);
    let part = fileOf(named.replace(/\\/g, "/").toLowerCase());
    if (part.endsWith(".dat") || part.endsWith(".ldr")) part = part.slice(0, -4);
    current.placements.push({ part, ref: keyOf(named), colour, m: numbers, copy: copyNext, copiesIn: copiesNext,
      within, section: sectionName, line: lineIn, step: stepIn });
    stepped = true;
    copyNext = 0;
    copiesNext = new Map();
  }
  const carried = new Map();
  const texts = new Map();
  for (const [name, lines] of sections) {
    if (name === mainKey || name.includes("\n")) continue;
    texts.set(name, lines.join("\n").trim() + "\n");
    if (declaresLibraryFile(lines) && submodels.has(name)) submodels.get(name).libraryFile = true;
    if (!declaresPart(lines)) continue;
    const key = name.endsWith(".dat") ? name : `${name}.dat`;
    if (fileOf(key) === key || !carried.has(fileOf(key))) carried.set(fileOf(key), texts.get(name));
    submodels.delete(name);
  }
  return { main, submodels, carried, sections: texts, generated, author };
}

// ---------------------------------------------------------------------------
// The catalogue, as the app's library answers it.

function makeLibrary(given) {
  const custom = new Map();     // id -> {name, category, custom: true}
  const info = (id) => {
    const made = custom.get(id);
    if (made) return made;
    const row = given.parts[id];
    if (!row) return null;
    return { name: row[0], category: given.categories[row[1]] || "", flexible: row[2] === 1,
      moved: row[3] || "", bricklink: row[4] || "", rebrickable: row[5] || "", mesh: row[6] || "", custom: false };
  };
  const has = (id) => custom.has(id) || Object.prototype.hasOwnProperty.call(given.parts, id);
  /// The number a part means today (PartLibrary.resolve).
  const resolve = (id) => {
    let at = id;
    for (let hop = 0; hop < 8; hop += 1) {
      const one = info(at);
      if (!one || !one.moved || !has(one.moved)) return at;
      at = one.moved;
    }
    return at;
  };
  const colour = (code) => {
    const row = given.colours[code];
    if (row) return { name: row[0], hex: row[1], lego: row[2], rebrickable: row[3], bricklink: row[4], plain: row[5] };
    // A direct colour is its own RGB, in no shop's or palette's numbers.
    if (isDirect(code)) return { ...directOf(code), lego: "", rebrickable: -1, bricklink: -1, plain: code };
    return { name: `Unknown ${code}`, hex: "ff00ff", lego: "", rebrickable: -1, bricklink: -1, plain: code };
  };
  return { custom, info, has, resolve, colour };
}

/// Whether a part is a piece a builder takes out of the box (Inventory.is_piece).
function isPiece(library, id) {
  if (PIECE_KIND.has(id)) return true;
  const info = library.info(library.resolve(id));
  if (!info) return true;
  if (info.category === "Sticker") return true;
  if (info.flexible) return false;
  return !info.name.startsWith("~") || Boolean(info.moved) || info.name.includes("(Obsolete)");
}

/// The parts the file carries join the library, and each LDCad-generated
/// hose becomes one flexible part in its sub-model (CustomParts.take_into).
function takeInto(library, model) {
  // The skins first, judged against the library as it was.
  const pieces = new Map();
  // A sub-model of the file of the name before a part of its number, as the
  // open reads it (CustomParts._is_piece).
  const piece = (key, depth = 0) => {
    if (pieces.has(key)) return pieces.get(key);
    let found = false;
    const number = stemOf(key);
    if (model.generated.has(key) && model.submodels.has(key)) found = true;
    else if (model.submodels.has(key)) {
      pieces.set(key, false);
      found = depth < 16 && model.submodels.get(key).placements.some((one) => piece(refOf(one), depth + 1));
    } else if (library.has(number) || model.carried.has(`${number}.dat`)) found = true;
    pieces.set(key, found);
    return found;
  };
  const skins = [];
  for (const key of model.generated) {
    const sub = model.submodels.get(key);
    if (!sub) continue;
    const body = model.sections.get(key) || "";
    let faces = 0;
    for (const raw of body.split("\n")) {
      const line = raw.trim();
      if (!line) continue;
      const kind = line.length === 1 || line[1] === " " || line[1] === "\t" ? line[0] : "";
      if (kind === "1") {
        const words = line.replace(/\t/g, " ").split(" ").filter(Boolean);
        if (words.length < 15) continue;
        if (piece(keyOf(afterFields(line, 14)))) continue;
        faces += 1;
      } else if (kind === "3" || kind === "4") faces += 1;
    }
    if (faces > 0) skins.push([key, sub]);
  }
  // The carried parts not the catalogue's own.
  for (const [fileName, text] of model.carried) {
    const id = baseOf(fileName);
    const known = library.info(id);
    if (known && !known.custom) continue;
    if (id.startsWith("bl_")) {
      const plain = library.info(id.slice(3));
      if (plain && !plain.custom) continue;
    }
    let name = "";
    for (const raw of text.split("\n")) {
      const line = raw.trim();
      if (!line) continue;
      if (line.startsWith("0")) name = line.slice(1).trim();
      break;
    }
    // The catalogue's part it is a copy of, which it goes by (copy_of: a
    // list in a language names it as the catalogue does, api/_parts.js
    // namesOf): one its title names, or as the LDraw model repository names
    // one ("8880 - 168315i", CustomParts.read_as_copy, where its drawing is
    // the part's, as it is).
    let copyOf = "";
    const named = library.info(name.trim());
    if (named && !named.custom && name.trim() !== id) [name, copyOf] = [named.name, name.trim()];
    const number = id.lastIndexOf(" - ") >= 0 ? id.slice(id.lastIndexOf(" - ") + 3).trim() : "";
    const copied = number ? library.info(number) : null;
    if (copied && !copied.custom) [name, copyOf] = [copied.name, number];
    library.custom.set(id, { name, category: text.includes("\n0 !CATEGORY Flexible\n") ? "Flexible" : "Custom",
      flexible: false, moved: "", bricklink: "", rebrickable: "", custom: true, copy_of: copyOf });
  }
  for (const [key, sub] of skins) {
    const id = `${stemOf(key)}-flex`;
    const title = sub.title || stemOf(sub.name);
    library.custom.set(id, { name: `${title} (flexible)`, category: "Flexible", flexible: false, moved: "",
      bricklink: "", rebrickable: "", custom: true });
    sub.placements = [...sub.placements.filter((one) => piece(refOf(one))),
      { part: id, colour: 16, m: [0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1] }];
  }
}

/// What a placement names (keyOf): its line's reference, or for one the open
/// put in (a skin) its part's file name.
const refOf = (one) => one.ref || keyOf(`${one.part}.dat`);

/// The sub-model of the file placement [one] places, or undefined where it
/// places a part: the FILE of the name it gives, the file's before the
/// library's, but not one that says it is a library's file (a shortcut)
/// under a number [library] has, which is that part (LdrModel.sub_model_of):
/// 10251-1's door is 60797c02, not two parts of no number.
function subModelOf(model, one, library) {
  const nested = model.submodels.get(refOf(one));
  if (nested && nested.libraryFile && library && library.has(one.part)) return undefined;
  return nested;
}

/// [a] then [b], as LDraw's twelve numbers: x y z and a row-major 3 x 3.
function compose(a, b) {
  const out = new Array(12);
  for (let r = 0; r < 3; r += 1) {
    out[r] = a[r] + a[3 + r * 3] * b[0] + a[4 + r * 3] * b[1] + a[5 + r * 3] * b[2];
    for (let c = 0; c < 3; c += 1) {
      out[3 + r * 3 + c] = a[3 + r * 3] * b[3 + c] + a[4 + r * 3] * b[6 + c] + a[5 + r * 3] * b[9 + c];
    }
  }
  return out;
}
const IDENTITY = [0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1];

/// Every part placed, through the sub-models (LdrModel.flatten): {part,
/// colour, m, unit}, [unit] the copy of the sub-model it is placed in.
function flatten(model, library) {
  const out = [];
  let copies = 0;
  // Each by the sub-model, not its name: a block of the model's own name is
  // another (MAIN_KEY).
  const inline = (sub, at, colour, visiting, depth, unit) => {
    if (depth > 32 || visiting.has(sub)) return;
    const inside = new Set(visiting).add(sub);
    for (const one of sub.placements) {
      // A sub-model where the file has a FILE of the name, whatever part its
      // stem numbers, unless it says it is the library's (subModelOf).
      const nested = subModelOf(model, one, library);
      const placedIn = one.colour === 16 ? colour : one.colour;
      if (nested) {
        copies += 1;
        inline(nested, compose(at, one.m), placedIn, inside, depth + 1, `${copies}`);
        continue;
      }
      // In a frame that reflects (LdrModel._inline's mirrored): a mirrored
      // copy's part, which the app builds as its other hand.
      out.push({ part: one.part, colour: placedIn, m: compose(at, one.m), unit, mirrored: det(at) < 0,
        section: one.section ?? "", line: one.line ?? 0 });
    }
  };
  if (model.main) inline(model.main, IDENTITY, 0, new Set(), 0, "");
  return out;
}

/// The determinant of LDraw's twelve numbers' turn.
const det = (m) => m[3] * (m[7] * m[11] - m[8] * m[10]) - m[4] * (m[6] * m[11] - m[8] * m[9])
  + m[5] * (m[6] * m[10] - m[7] * m[9]);

/// Every part [text] places, through its sub-models, as a pin knows a part
/// (web/card.js pinOf, api/_comments.js): {part, colour, at, turn,
/// section, line}, [at] where it stands in LDraw's coordinates (LDU), [turn]
/// how it is turned (pinTurn), [section] and [line] the line that places it. Read without the catalogue: a
/// sub-model is the file's own FILE of the name.
export function placesOf(text) {
  const model = parse(String(text).replace(/^\uFEFF/, ""));
  return flatten(model, null).map((one) => ({ part: one.part, colour: one.colour,
    at: [one.m[0], one.m[1], one.m[2]], turn: pinTurn(one.m.slice(3, 12)), section: one.section, line: one.line }));
}

/// The flexible items a Brickworks file lays (Flex.items_among): each copy
/// of a sub-model whose parts are all one kind's pieces. unit -> {kind, bricks}.
function itemsAmong(bricks) {
  const found = new Map();
  const notItems = new Set();
  for (const brick of bricks) {
    const kind = PIECE_KIND.get(brick.part);
    if (!kind || !brick.unit) continue;
    const item = found.get(brick.unit);
    if (!item) found.set(brick.unit, { kind, bricks: [brick] });
    else {
      if (item.kind !== kind) notItems.add(brick.unit);
      item.bricks.push(brick);
    }
  }
  if (!found.size) return found;
  for (const brick of bricks) {
    if (!PIECE_KIND.has(brick.part) && brick.unit && found.has(brick.unit)) notItems.add(brick.unit);
  }
  for (const unit of notItems) found.delete(unit);
  return found;
}

/// How long an item is along its pieces (Flex.item_length).
function itemLength(kind, bricks) {
  const spec = KINDS[kind];
  let run = 0;
  if (spec.family === "scaled") {
    for (const brick of bricks) {
      if (brick.part !== spec.middle) continue;
      const m = brick.m;
      const column = spec.along === "x" ? [m[3], m[6], m[9]] : [m[4], m[7], m[10]];
      run += Math.hypot(...column) * spec.native;
    }
    if (spec.ends) run += spec.rigid[0] + spec.rigid[1] - spec.overlap * 2;
  } else if (spec.family === "pitched") {
    const segments = bricks.filter((brick) => brick.part === spec.segment).length;
    run = kind === "string" ? segments * spec.pitch + 28 : (segments + 1) * spec.pitch + spec.tip * 2;
  }
  return run;
}

/// The part a shop sells an item as: its kind's straight part nearest its
/// length (Flex.real_part); "" for a chain or a tread, sold as its links.
function realPart(given, kind, bricks) {
  if (KINDS[kind].family === "links") return "";
  const run = itemLength(kind, bricks);
  let found = "";
  let nearest = Infinity;
  for (const [id, length] of given.flex[kind] || []) {
    const off = Math.abs(length - run);
    if (off < nearest) {
      nearest = off;
      found = id;
    }
  }
  return found;
}

/// The number a shop lists a part under (PartLibrary.shop_part): the one
/// LDraw records for it, else LDraw's own less a formed shape's "-f1".
function shopPart(info, id, which) {
  if (info && info[which]) return info[which];
  const formed = id.lastIndexOf("-f");
  if (formed > 0 && /^\d+$/.test(id.slice(formed + 2))) return id.slice(0, formed);
  return id;
}

/// A part's name as the app says it (PartWords.english): LDraw's padding to
/// columns closed up, and its marks at a name's start (= an alias, ~ a part
/// not used alone, _ one in a fixed colour, |) dropped. The app has dropped
/// them since 11-22; the page kept them, so a model's page listed
/// "~Slope Brick 45 ..." and sorted every ~ name after Z (parts_page, rel-m371).
/// And each size as builders write it, a slope called a slope (words2,
/// 12-08): "Brick 2×4" and "Slope 45 2×2", as the app's tile and list say,
/// not the page's "Brick 2 x 4".
const tidy = (raw) => String(raw).trim().replace(/^[=~_|]+/, "").trim().replace(/ {2,}/g, " ")
  .replace(/(\d) [x×] (?=\d)/g, "$1×").replaceAll("Slope Brick ", "Slope ");

/// A part's name in a file the page writes as Export writes it
/// (MeshExport._name_of): LDraw's own, its padding closed up, nothing else
/// changed. A GLB's node and mesh names are the file's data, as the app keeps
/// them (tests/test_one_part_name.py), not words on the page: since tidy took
/// builders' sizes (words2) the room's GLB named "3001 Brick 2×4" what
/// Export names "3001 Brick 2 x 4" (direct_colour's arview_check, 12-10).
const fileName = (raw) => String(raw).split(" ").filter((word) => word).join(" ");

/// The parts list of a model file: {pieces, lots}, each lot {part, name,
/// category, colour, colour_name, hex, lego_colour, count, element, custom,
/// bricklink, bricklink_colour, rebrickable, rebrickable_colour, mesh (the
/// hash the app's geometry for it is named by, "" for a made part)}, ordered as
/// the app orders its list: by how many of a part there are, its colours
/// together. [given] is partsTable()'s.
export function inventoryOf(text, given = partsTable()) {
  if (!given) throw new Error("there is no parts table here");
  const model = parse(String(text).replace(/^﻿/, ""));
  const library = makeLibrary(given);
  takeInto(library, model);
  const bricks = [];
  for (const placed of flatten(model, library)) {
    const studio = placed.part.startsWith("bl_") && !library.has(placed.part) && library.has(placed.part.slice(3))
      ? placed.part.slice(3) : placed.part;
    const part = library.resolve(studio);
    if (!library.has(part)) continue;
    bricks.push({ ...placed, part });
  }
  const { add, done } = lotMaker(library, given);
  const inItems = new Set();
  for (const item of itemsAmong(bricks).values()) {
    const real = realPart(given, item.kind, item.bricks);
    if (!real) continue;
    const tally = new Map();
    for (const brick of item.bricks) tally.set(brick.colour, (tally.get(brick.colour) || 0) + 1);
    let colour = item.bricks[0].colour;
    for (const [code, n] of tally) if (n > tally.get(colour)) colour = code;
    add(real, colour);
    for (const brick of item.bricks) inItems.add(brick);
  }
  for (const brick of bricks) {
    if (inItems.has(brick) || !isPiece(library, brick.part)) continue;
    add(brick.part, brick.colour);
  }
  return done();
}

/// What makes a list's lots, as inventoryOf and inventoryOfLots both make
/// them: add(part, colour, n) counts n of a part in a colour into its lot,
/// done() is {pieces, lots} in the app's order (by how many of a part
/// there are, its colours together).
function lotMaker(library, given) {
  const lots = [];
  const byKey = new Map();
  let pieces = 0;
  // A part's LEGO element number in a colour (PartLibrary.element_for): its
  // plain colour's (a tyre in Rubber Black is sold as a Black one), and
  // cloth's by its flat number; "" where none is known.
  const elementOf = (part, code) => {
    const plain = library.colour(code).plain;
    const found = given.elements[`${part}/${plain}`] || "";
    const info = library.info(part);
    if (!found && info && info.name.includes("(Formed") && /c\d\d$/.test(part)) {
      return given.elements[`${part.slice(0, -3)}/${plain}`] || "";
    }
    return found;
  };
  const add = (part, code, n = 1) => {
    const key = `${part}:${code}`;
    let lot = byKey.get(key);
    if (!lot) {
      const info = library.info(part);
      const colour = library.colour(code);
      const plain = library.colour(colour.plain);
      lot = {
        part, name: tidy(info ? info.name : part) + (info && info.custom ? " (custom element)" : ""),
        category: info ? info.category : "", colour: code, colour_name: colour.name, hex: colour.hex,
        lego_colour: plain.lego, count: 0, element: elementOf(part, code), custom: Boolean(info && info.custom),
        copy_of: (info && info.copy_of) || "",
        bricklink: shopPart(info, part, "bricklink"), bricklink_colour: plain.bricklink,
        rebrickable: shopPart(info, part, "rebrickable"), rebrickable_colour: plain.rebrickable,
        mesh: (info && info.mesh) || "", stand_in: null,
      };
      // A direct colour no shop sells: the colour a shop's list orders the
      // part in instead (Inventory.Lot.stand_in), and says so.
      const instead = standIn(code, given);
      if (instead >= 0) {
        const stood = library.colour(instead);
        lot.stand_in = { colour: instead, name: stood.name, bricklink: stood.bricklink, rebrickable: stood.rebrickable,
          element: elementOf(part, instead) };
      }
      byKey.set(key, lot);
      lots.push(lot);
    }
    lot.count += n;
    pieces += n;
  };
  const done = () => {
    const perPart = new Map();
    for (const lot of lots) perPart.set(lot.part, (perPart.get(lot.part) || 0) + lot.count);
    const before = (a, b) => (a < b ? -1 : a > b ? 1 : 0);
    lots.sort((a, b) => perPart.get(b.part) - perPart.get(a.part)
      || (a.part !== b.part ? (a.name !== b.name ? before(a.name, b.name) : before(a.part, b.part)) : 0)
      || b.count - a.count || before(a.colour_name, b.colour_name));
    return { pieces, lots };
  };
  return { add, done };
}

/// How many rows a parts list shows before Show all (web/model-page.js
/// LOTS_SHOWN), and each row's height, which web/directory.css gives every
/// row: a model's page and a set's keep the space the list will take
/// before it comes, so nothing under it moves.
export const LOTS_SHOWN = 12;
export const LOT_ROW = 60;

/// The rows [lots] make in a parts list as web/model-page.js first draws
/// it, by colour: a row a colour with its lots under it. Show all is
/// decided by these, not by the lots: 8 lots in 6 colours are 14 rows, the
/// last 2 hidden until it is pressed (checkdrift, 2026-11-23: a set's page
/// left them out, its Show all there only past 12 lots).
export function listRows(lots) {
  return lots.length + new Set(lots.map((lot) => lot.colour)).size;
}

/// A set's parts list from its inventory (tools/collection_data.py's
/// shards: [[part, colour, qty]], already in LDraw's numbers), in the lots a
/// model's list has, so a set's page draws and exports it as a model's page
/// does (sets364). A part the catalogue has moved is listed as the part it
/// means today; one it does not know keeps its number and has no picture.
export function inventoryOfLots(rows, given = partsTable()) {
  if (!given) throw new Error("there is no parts table here");
  const library = makeLibrary(given);
  const { add, done } = lotMaker(library, given);
  for (const row of Array.isArray(rows) ? rows : []) {
    const [part, colour, qty] = row;
    const n = Number(qty);
    const code = Number(colour);
    if (typeof part !== "string" || !part || !Number.isInteger(n) || n < 1 || !Number.isInteger(code)) continue;
    add(library.has(part) ? library.resolve(part) : part, code, n);
  }
  return done();
}

// ---------------------------------------------------------------------------
// The shops' lists (ShopLists).

const xml = (text) => String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

/// A lot in a direct colour as a list names it: "#FF0000 as Reddish Orange"
/// (ShopLists._note), each once.
function noteStandIn(standIns, lot) {
  const said = `${lot.colour_name} as ${lot.stand_in.name}`;
  if (!standIns.includes(said)) standIns.push(said);
}

/// A BrickLink wanted list, to upload under Wanted › Upload: {text, lots,
/// left_out, stand_ins}. A made part and a colour BrickLink has no number
/// known for are left off, never guessed. A part in a direct colour is listed
/// in the colour it stands in as, with a REMARKS saying so (ShopLists.
/// bricklink_xml), and named in stand_ins.
export function wantedList(inventory) {
  const lines = ["<INVENTORY>"];
  let left = 0;
  const standIns = [];
  for (const lot of inventory.lots) {
    const colour = lot.stand_in ? lot.stand_in.bricklink : lot.bricklink_colour;
    if (lot.custom || colour < 0) {
      left += 1;
      continue;
    }
    lines.push("  <ITEM>", "    <ITEMTYPE>P</ITEMTYPE>", `    <ITEMID>${xml(lot.bricklink)}</ITEMID>`,
      `    <COLOR>${colour}</COLOR>`, `    <MINQTY>${lot.count}</MINQTY>`);
    if (lot.stand_in) {
      lines.push(`    <REMARKS>${xml(`Brickworks: drawn in ${lot.colour_name}, an LDraw direct colour no shop sells; listed in the nearest, ${lot.stand_in.name}`)}</REMARKS>`);
      noteStandIn(standIns, lot);
    }
    lines.push("  </ITEM>");
  }
  lines.push("</INVENTORY>");
  return { text: `${lines.join("\n")}\n`, lots: inventory.lots.length - left, left_out: left, stand_ins: standIns };
}

/// Rebrickable's parts-list import: Part, Color, Quantity, in its numbers; a
/// part in a direct colour in the colour it stands in as, named in stand_ins.
export function rebrickableCsv(inventory) {
  const rows = ["Part,Color,Quantity"];
  let left = 0;
  const standIns = [];
  for (const lot of inventory.lots) {
    const colour = lot.stand_in ? lot.stand_in.rebrickable : lot.rebrickable_colour;
    if (lot.custom || colour < 0) {
      left += 1;
      continue;
    }
    if (lot.stand_in) noteStandIn(standIns, lot);
    const part = /[",\n]/.test(lot.rebrickable) ? `"${lot.rebrickable.replace(/"/g, '""')}"` : lot.rebrickable;
    rows.push(`${part},${colour},${lot.count}`);
  }
  return { text: `${rows.join("\n")}\n`, lots: inventory.lots.length - left, left_out: left, stand_ins: standIns };
}

/// LEGO® Pick a Brick takes up to 400 lines a file, and up to 999 of an
/// element (ShopLists.PICK_A_BRICK_LINES, PICK_A_BRICK_MOST).
export const PICK_A_BRICK_LINES = 400;
export const PICK_A_BRICK_MOST = 999;

/// The LEGO® Pick a Brick list (ShopLists.pick_a_brick), word for word the
/// app's: `elementId,quantity` as the LEGO Group's own template writes it, line ends
/// and all, a line an element, in files of PICK_A_BRICK_LINES lines:
/// {files, lines, pieces, lots, missing, over, stand_ins}. A lot with no
/// element number known, or a made part, is not on it: [missing] holds those
/// lots, counted, never guessed. Two lots of one element (a tyre in Rubber
/// Black and one in Black) are one line. An element wanted more than
/// PICK_A_BRICK_MOST times is asked for that many, and the rest is in
/// [over]: {element: how many more}. A part in a direct colour is the
/// element of the part in the colour it stands in as, named in [stand_ins].
export function pickABrick(inventory) {
  const wanted = new Map();
  const missing = [];
  const standIns = [];
  let pieces = 0;
  for (const lot of inventory.lots) {
    const element = lot.stand_in ? lot.stand_in.element : lot.element;
    if (lot.custom || !element) {
      missing.push(lot);
      continue;
    }
    if (lot.stand_in) noteStandIn(standIns, lot);
    wanted.set(element, (wanted.get(element) || 0) + lot.count);
    pieces += lot.count;
  }
  const files = [];
  const over = {};
  const elements = [...wanted.keys()];
  for (let start = 0; start < elements.length; start += PICK_A_BRICK_LINES) {
    const rows = ["elementId,quantity"];
    for (const element of elements.slice(start, start + PICK_A_BRICK_LINES)) {
      const count = wanted.get(element);
      if (count > PICK_A_BRICK_MOST) over[element] = count - PICK_A_BRICK_MOST;
      rows.push(`${element},${Math.min(count, PICK_A_BRICK_MOST)}`);
    }
    files.push(rows.join("\r\n"));
  }
  return { files, lines: elements.length, pieces, lots: inventory.lots.length - missing.length, missing, over,
    stand_ins: standIns };
}

/// What a page needs to draw each lot's picture itself (web/part-pictures.js,
/// site304): every colour a surface of a part may be moulded in, as
/// {code: "rrggbb"}, "rrggbbaa" for one you can see through. Each lot says
/// its part's geometry (mesh) and its own colour (hex); a surface of colour
/// 16 takes the lot's, any other its own from here.
///
/// Rebrickable's photos, which the list showed until rel-m180, had every
/// visitor's browser ask a third party for a part on every page, where
/// Brickworks asks Rebrickable at most once a day. These are drawn from the
/// geometry the app draws the part from, in the bucket the app reads it from.
export function paletteOf(given = partsTable()) {
  if (!given) return {};
  if (palettes.has(given)) return palettes.get(given);
  const palette = {};
  for (const [code, row] of Object.entries(given.colours)) {
    const alpha = Number.isInteger(row[6]) ? row[6] : 255;
    palette[code] = alpha < 255 ? `${row[1]}${alpha.toString(16).padStart(2, "0")}` : row[1];
  }
  palettes.set(given, palette);
  return palette;
}
const palettes = new WeakMap();

// ---------------------------------------------------------------------------
// The model in 3D, for a page to turn (viewer369): every part the file
// places, packed as the app packs its model for the viewer Claude shows
// (src/net/model_scene.gd, read by tools/viewer/scene.js), so the page's 3D
// view and that viewer draw from one format and one store.

let shapes = null;

/// What packing needs of each part beyond the parts table: its box, in the
/// app's axes (+Y up, LDU), how many triangles it is drawn with, and the
/// colours it is moulded in apart from the one it is placed in (a printed
/// face, a tyre). {parts: id -> [min x y z, max x y z, triangles, fixed...]}.
/// Apart from the parts table, which every page of the share function
/// reads, since only a 3D view asks for it.
export function deriveSceneTable(catalogue) {
  // To the thousandth the catalogue gives, as the app reads it
  // (PartInfo.bounds): the room's GLB stands the model on the ground by
  // them, as the app does (web/glb.js liftOf).
  const round = (v) => Math.round(Number(v) * 1000) / 1000;
  const parts = {};
  // Where a retired number's part goes for one placed at the identity
  // (PartLibrary.moved_by's each hop): a stub that turns its part, LDraw's
  // twelve numbers. A file's 3464 wheel centres stand turned as 3464b.
  const moved = {};
  // And the colour a stub draws its part in, where it gives one
  // (PartLibrary.moved_colour): 86037a's 4548064a white whatever the line
  // says. What a compare of two files reads a part as (comparedParts).
  const tints = {};
  for (const part of catalogue.parts || []) {
    const low = part.bounds_min || [-10, -24, -10];
    const high = part.bounds_max || [10, 0, 10];
    parts[String(part.id)] = [...low.map(round), ...high.map(round), Number(part.triangles) || 0,
      ...(part.fixed_colors || []).map(Number).filter(Number.isInteger)];
    const by = (part.moved_by || []).map(Number);
    if (part.moved_to && by.length === 12 && by.some((v, k) => Math.abs(v - IDENTITY[k]) > 1e-9)) moved[String(part.id)] = by;
    if (part.moved_to && Number.isInteger(part.moved_colour) && part.moved_colour >= 0) tints[String(part.id)] = part.moved_colour;
  }
  return { parts, moved, tints };
}

/// The scene table: _scene_table.json beside this file in a deployment
/// (tools/web/part_facts.mjs --scene), else worked out of the catalogue in a
/// checkout. Null where there is neither.
export function sceneTable() {
  if (shapes) return shapes;
  const beside = new URL("./_scene_table.json", import.meta.url);
  if (existsSync(beside)) {
    shapes = JSON.parse(readFileSync(beside, "utf8"));
    return shapes;
  }
  const at = new URL("../assets/generated/catalogue.json", import.meta.url);
  if (existsSync(at)) {
    shapes = deriveSceneTable(JSON.parse(readFileSync(at, "utf8")));
    return shapes;
  }
  return null;
}

/// A row of LDraw's twelve numbers in the app's axes (LdrModel.to_transform:
/// conjugated by the flip diag(1, -1, -1)) as a place and a turn, the turn a
/// unit quaternion [x, y, z, w]. What is not a turn (a hose segment
/// stretched, a part mirrored) is drawn as the turn nearest it, as the app's
/// own packing draws it.
function placeOf(m) {
  const place = [m[0], -m[1], -m[2]];
  // Row-major, flipped on both sides.
  let r = [m[3], -m[4], -m[5], -m[6], m[7], m[8], -m[9], m[10], m[11]];
  // Each column a unit, and a mirror undone across x.
  for (let c = 0; c < 3; c += 1) {
    const n = Math.hypot(r[c], r[3 + c], r[6 + c]) || 1;
    for (let k = 0; k < 3; k += 1) r[k * 3 + c] /= n;
  }
  const det = r[0] * (r[4] * r[8] - r[5] * r[7]) - r[1] * (r[3] * r[8] - r[5] * r[6]) + r[2] * (r[3] * r[7] - r[4] * r[6]);
  if (det < 0) r = [-r[0], r[1], r[2], -r[3], r[4], r[5], -r[6], r[7], r[8]];
  const [a, b, c, d, e, f, g, h, i] = r;
  const trace = a + e + i;
  let q;
  if (trace > 0) {
    const s = Math.sqrt(trace + 1) * 2;
    q = [(h - f) / s, (c - g) / s, (d - b) / s, s / 4];
  } else if (a > e && a > i) {
    const s = Math.sqrt(1 + a - e - i) * 2;
    q = [s / 4, (b + d) / s, (c + g) / s, (h - f) / s];
  } else if (e > i) {
    const s = Math.sqrt(1 + e - a - i) * 2;
    q = [(b + d) / s, s / 4, (f + h) / s, (c - g) / s];
  } else {
    const s = Math.sqrt(1 + i - a - e) * 2;
    q = [(c + g) / s, (f + h) / s, s / 4, (d - b) / s];
  }
  const n = Math.hypot(...q) || 1;
  return { place, turn: q.map((v) => v / n) };
}

/// The catalogue part [id] is drawn as, with its geometry in the store:
/// {part, info}, or null for one with none (a part the file carries, one
/// nobody knows). BrickLink Studio's name for a part, and a copy of a
/// catalogue part carried in the file and named for it as LDraw's model
/// repository names one ("42100 - 4185a"), are drawn as that part
/// (CustomParts.read_as_copy), and a retired number as the one it became.
function drawnAs(library, id, table = null) {
  const copy = id.lastIndexOf(" - ");
  const carried = library.custom.get(id);
  const studio = carried?.copy_of && library.has(carried.copy_of) ? carried.copy_of
    : library.has(id) ? id
      : id.startsWith("bl_") && library.has(id.slice(3)) ? id.slice(3)
        : copy > 0 && library.has(id.slice(copy + 3).trim()) ? id.slice(copy + 3).trim() : id;
  const part = library.resolve(studio);
  const info = library.info(part);
  if (!info || !/^[0-9a-f]{8,64}$/.test(info.mesh)) return null;
  // Turned as its stub turns it (PartLibrary.moved_by), on every hop.
  let by = IDENTITY;
  let at = studio;
  for (let hop = 0; hop < 8 && at !== part; hop += 1) {
    const turn = table?.moved?.[at];
    if (turn) by = compose(by, turn);
    at = library.info(at)?.moved || part;
  }
  return { part, info, by: by === IDENTITY ? null : by };
}

/// The model in [text] packed as ModelScene.packed packs one: {v, of, root,
/// step, origin, meshes, colours, count, bricks, triangles}, [root] where
/// each part's geometry is (root + hash + ".lbm"). Every part the catalogue
/// draws is in it, through the sub-models; a part the file carries, or one
/// nobody knows, is left out, having no geometry in the store. [of] says
/// what it is of. Null where there is no table to pack with.
/// Every part of the model in [text] the catalogue draws, through the
/// sub-models, as the 3D view places it (sceneOf): {mesh, colour, hex, m},
/// [m] its LDraw matrix (x y z, then the rows), turned as its stub turns it.
/// [hex] as paletteOf says a colour ("rrggbbaa" for one you can see
/// through). What api/_flatlay.js drawModel draws a published model's
/// picture from.
export function placedOf(text, given = partsTable(), table = sceneTable()) {
  if (!given || !table) return [];
  const library = makeLibrary(given);
  const out = [];
  for (const one of flatten(parse(String(text).replace(/^﻿/, "")), library)) {
    const drawn = drawnAs(library, one.part, table);
    if (!drawn) continue;
    const direct = isDirect(one.colour) ? directOf(one.colour) : null;
    out.push({ mesh: drawn.info.mesh, colour: one.colour, part: drawn.part,
      hex: direct ? direct.hex : paletteOf(given)[one.colour] || "a0a5a9",
      m: drawn.by ? compose(one.m, drawn.by) : one.m });
  }
  return out;
}

/// The parts of [text] built by its page [step], counted as sceneOf's [only]
/// counts them (each part it draws, in turn), from the steps the app carried
/// in it (carriedSteps): a Set, or null where it carries none that can be
/// trusted, so a step is never drawn with the wrong parts. Ask the
/// builders' thread draws its step so (api/_asks.js). Pure.
export function stepParts(text, step, given = partsTable(), table = sceneTable()) {
  if (!Number.isInteger(step) || step < 1) return null;
  const carried = carriedSteps(text, given, table);
  if (!carried || (carried.steps < step && carried.steps !== carried.said)) return null;
  const kept = new Set();
  carried.at.forEach((page, index) => { if (page >= 1 && page <= step) kept.add(index); });
  return kept;
}

/// The steps the app carried in [text] (src/net/shared_pages.gd: each
/// page's "b", the parts it adds, and "k", its copies', indexes in the app's
/// order), as the page each part sceneOf draws is first put down on, in
/// sceneOf's order: {steps, said, at}, [at] an Int32Array (0 for a part no
/// page puts down), [said] the steps its head says it has. Null when the
/// file carries none, they are not of this text, or the app's order is not
/// the parts this draws in turn (its "order", the parts and colours it
/// counted in, said again here and compared). The steps page draws a
/// model's steps so (api/_steps_page.js), the studio's own. Pure.
export function carriedSteps(text, given = partsTable(), table = sceneTable()) {
  const plain = String(text || "").replace(/^﻿/, "");
  const at = plain.search(/^0\s+!BRICKWORKS\s+PAGES\s+\{/m);
  if (at < 0 || !given || !table) return null;
  const lines = plain.slice(at).split("\n");
  let head;
  try {
    head = JSON.parse(lines[0].trim().replace(/^0\s+!BRICKWORKS\s+PAGES\s+/, ""));
  } catch {
    return null;
  }
  if (!head || head.v !== 1) return null;
  const library = makeLibrary(given);
  // The app's order (ModelStore.open_text): each part its library knows,
  // in turn, named by its Studio number made LDraw's and by the number
  // LDraw moved it to; the same part's place among those this draws.
  const names = [[], [], []];
  const drawnAt = [];
  // And a part the file carries (a sticker made in the app, its own
  // section): the app knows it, this draws none of it.
  const carriedParts = new Set();
  for (const found of plain.matchAll(/^0\s+FILE\s+(.+?)\s*$/gim)) {
    const name = found[1].replace(/\\/g, "/").toLowerCase();
    if (name.endsWith(".dat")) carriedParts.add(name.slice(0, -4));
  }
  let k = 0;
  for (const one of flatten(parse(plain), library)) {
    const copy = one.part.lastIndexOf(" - ");
    const carried = library.custom.get(one.part);
    const studio = carried?.copy_of && library.has(carried.copy_of) ? carried.copy_of
      : library.has(one.part) ? one.part
        : one.part.startsWith("bl_") && library.has(one.part.slice(3)) ? one.part.slice(3)
          : copy > 0 && library.has(one.part.slice(copy + 3).trim()) ? one.part.slice(copy + 3).trim()
            : carriedParts.has(one.part) ? one.part : null;
    const drawn = drawnAs(library, one.part, table);
    if (studio !== null) {
      names[0].push(`${one.part}:${one.colour}`);
      names[1].push(`${studio}:${one.colour}`);
      names[2].push(`${library.has(studio) ? library.resolve(studio) : studio}:${one.colour}`);
      drawnAt.push(drawn ? k : -1);
    }
    if (drawn) k += 1;
  }
  const order = String(head.order || "");
  if (drawnAt.length !== Number(head.parts) || !names.some((list) => sha256Hex(list.join("|")) === order)) return null;
  const first = new Int32Array(k);
  let page = 0;
  for (const line of lines) {
    const found = /^0\s+!BRICKWORKS\s+PAGE\s+(\{.*\})\s*$/.exec(line.trim());
    if (!found) continue;
    page += 1;
    let said;
    try {
      said = JSON.parse(found[1]);
    } catch {
      return null;
    }
    const lists = [said?.b, ...(Array.isArray(said?.k) ? said.k : [])];
    for (const list of lists) {
      for (const index of Array.isArray(list) ? list : []) {
        if (!Number.isInteger(index) || index < 0 || index >= drawnAt.length || drawnAt[index] < 0) continue;
        if (first[drawnAt[index]] === 0) first[drawnAt[index]] = page;
      }
    }
  }
  return { steps: page, said: Number(head.steps), at: first };
}

/// The author's own steps in [text], as its STEP lines say them, for a file
/// that carries none of the app's (an LDraw library set's): each part sceneOf
/// draws given its step, in sceneOf's order, {steps, at}. A sub-model is
/// built in its own steps before the step that first puts it on, as a
/// booklet builds it on the side, and every later copy of it comes whole in
/// the step that puts it on. Steps that put down nothing drawn are left out,
/// so every step shows a part. Null where there is no table. Pure.
export function authoredSteps(text, given = partsTable(), table = sceneTable()) {
  if (!given || !table) return null;
  const model = parse(String(text || "").replace(/^﻿/, ""));
  const library = makeLibrary(given);
  if (!model.main) return { steps: 0, at: new Int32Array(0) };
  // Each sub-model built once: its own steps, numbered in turn, each after
  // what the sub-models it puts on take.
  let counter = 0;
  const plans = new Map();
  const plan = (sub, visiting, depth) => {
    if (depth > 32 || visiting.has(sub) || plans.has(sub)) return;
    const local = new Map();
    plans.set(sub, local);
    const inside = new Set(visiting).add(sub);
    const bySteps = new Map();
    for (const one of sub.placements) {
      const s = Number(one.step) || 0;
      if (!bySteps.has(s)) bySteps.set(s, []);
      bySteps.get(s).push(one);
    }
    for (const [s, list] of [...bySteps].sort((a, b) => a[0] - b[0])) {
      for (const one of list) {
        const nested = subModelOf(model, one, library);
        if (nested) plan(nested, inside, depth + 1);
      }
      counter += 1;
      local.set(s, counter);
    }
  };
  plan(model.main, new Set(), 0);
  // Then each part put down in flatten's order with its step: the copy
  // built in its own steps, every other in the step that puts it on whole.
  const steps = [];
  const built = new Set([model.main]);
  const walk = (sub, whole, visiting, depth) => {
    if (depth > 32 || visiting.has(sub)) return;
    const inside = new Set(visiting).add(sub);
    const local = plans.get(sub) || new Map();
    for (const one of sub.placements) {
      const mine = whole ?? (local.get(Number(one.step) || 0) || 0);
      const nested = subModelOf(model, one, library);
      if (nested) {
        if (whole === null && !built.has(nested)) {
          built.add(nested);
          walk(nested, null, inside, depth + 1);
        } else {
          walk(nested, mine, inside, depth + 1);
        }
        continue;
      }
      steps.push(mine);
    }
  };
  walk(model.main, null, new Set(), 0);
  const placed = flatten(model, library);
  if (placed.length !== steps.length) return null;
  const drawn = [];
  placed.forEach((one, k) => { if (drawnAs(library, one.part, table)) drawn.push(steps[k]); });
  // Numbered again from 1, without the steps that show nothing.
  const used = [...new Set(drawn)].sort((a, b) => a - b);
  const number = new Map(used.map((s, n) => [s, n + 1]));
  return { steps: used.length, at: Int32Array.from(drawn, (s) => number.get(s)) };
}

const sha256Hex = (text) => createHash("sha256").update(text, "utf8").digest("hex");

/// What the light viewer draws parts [ids] in colours [codes] with, as
/// sceneOf's meshes and colours say them, by part and by colour: {meshes:
/// {id: [hash, name, min x, min y, min z, max x, max y, max z, ...the
/// colours it is moulded in]}, colours: {code: [name, "rrggbb", alpha]}}.
/// A part the catalogue does not draw (one made in the app) has no hash,
/// and its box stands in. For a watched session (api/together.js, buildlive),
/// whose parts come as the app places them, by the library's own ids.
export function meshRowsOf(ids, codes = [], given = partsTable(), table = sceneTable()) {
  const meshes = {};
  const colours = {};
  if (!given || !table) return { meshes, colours };
  const library = makeLibrary(given);
  const wanted = new Set(codes.filter(Number.isInteger));
  for (const id of new Set(ids)) {
    const drawn = drawnAs(library, String(id), table);
    const row = table.parts[drawn ? drawn.part : id] || [];
    const box = row.length >= 6 ? row.slice(0, 6) : [-10, -24, -10, 10, 0, 10];
    const fixed = row.slice(7).filter(Number.isInteger);
    for (const code of fixed) wanted.add(code);
    meshes[id] = [drawn ? drawn.info.mesh : "", tidy(drawn ? drawn.info.name : library.info(id)?.name || id), ...box, ...fixed];
  }
  for (const code of wanted) {
    const row = given.colours[code];
    const direct = isDirect(code) ? directOf(code) : null;
    colours[code] = [direct ? direct.name : row ? String(row[0]).replace(/_/g, " ") : `Colour ${code}`,
      direct ? direct.hex : row ? row[1] : "ff00ff", !direct && row && Number.isInteger(row[6]) ? row[6] : 255];
  }
  return { meshes, colours };
}

export function sceneOf(text, root, of = "", given = partsTable(), table = sceneTable(), only = null) {
  if (!given || !table) return null;
  const model = parse(String(text).replace(/^﻿/, ""));
  const library = makeLibrary(given);
  const placed = [];
  // With [only] (a Set), just the parts of those indexes in the whole
  // model's packing: a remix's taken-away parts, drawn as ghosts over it
  // (api/_remix_changes.js).
  let k = 0;
  for (const one of flatten(model, library)) {
    const drawn = drawnAs(library, one.part, table);
    if (!drawn) continue;
    if (!only || only.has(k)) placed.push({ ...drawn, colour: one.colour, ...placeOf(drawn.by ? compose(one.m, drawn.by) : one.m) });
    k += 1;
  }
  const n = placed.length;
  const meshes = [];
  const meshOf = new Map();
  const colours = [];
  const colourOf = new Map();
  const colourIndex = (code) => {
    if (colourOf.has(code)) return colourOf.get(code);
    const row = given.colours[code];
    const direct = isDirect(code) ? directOf(code) : null;
    const hex = direct ? direct.hex : row ? row[1] : "ff00ff";
    colourOf.set(code, colours.length);
    colours.push([code, direct ? direct.name : row ? String(row[0]).replace(/_/g, " ") : `Colour ${code}`,
      hex, !direct && row && Number.isInteger(row[6]) ? row[6] : 255]);
    return colourOf.get(code);
  };
  let triangles = 0;
  const low = [Infinity, Infinity, Infinity];
  const high = [-Infinity, -Infinity, -Infinity];
  for (const one of placed) {
    for (let k = 0; k < 3; k += 1) {
      low[k] = Math.min(low[k], one.place[k]);
      high[k] = Math.max(high[k], one.place[k]);
    }
  }
  const origin = n ? low.map((v, k) => Math.round((v + high[k]) / 2)) : [0, 0, 0];
  const reach = n ? Math.max(...high.map((v, k) => Math.abs(v - origin[k])), ...low.map((v, k) => Math.abs(origin[k] - v))) : 0;
  let step = 0.25;
  while (reach / step > 32000) step *= 2;
  const raw = Buffer.alloc(n * 4 + n * 2 + n * 2 + n + (n % 2) + n * 6 + n * 8);
  const atMesh = n * 4;
  const atColour = atMesh + n * 2;
  const atFlags = atColour + n * 2;
  const atPlace = atFlags + n + (n % 2);
  const atTurn = atPlace + n * 6;
  const clamp = (v) => Math.max(-32767, Math.min(32767, Math.round(v)));
  placed.forEach((one, k) => {
    raw.writeUInt32LE(1, k * 4);
    if (!meshOf.has(one.part)) {
      const row = table.parts[one.part] || [];
      const box = row.length >= 6 ? row.slice(0, 6) : [-10, -24, -10, 10, 0, 10];
      meshOf.set(one.part, { at: meshes.length, triangles: Number(row[6]) || 0 });
      meshes.push([one.part, one.info.mesh, tidy(one.info.name), ...box]);
      for (const fixed of row.slice(7)) colourIndex(fixed);
    }
    const mesh = meshOf.get(one.part);
    triangles += mesh.triangles;
    raw.writeUInt16LE(mesh.at, atMesh + k * 2);
    raw.writeUInt16LE(colourIndex(one.colour), atColour + k * 2);
    for (let axis = 0; axis < 3; axis += 1) {
      raw.writeInt16LE(clamp((one.place[axis] - origin[axis]) / step), atPlace + (axis * n + k) * 2);
    }
    for (let c = 0; c < 4; c += 1) raw.writeInt16LE(clamp(one.turn[c] * 32767), atTurn + (c * n + k) * 2);
  });
  return { v: 1, of, root, step, origin, meshes, colours, count: n,
    bricks: deflateSync(raw).toString("base64"), triangles };
}

/// Every part [text] puts down, read as the app's Compare reads a file
/// (src/parts/model_diff.gd ModelDiff.parts_of_text), in the order the app
/// puts them down (flatten): [{part, colour, m, scene, mirrored}], [m]
/// LDraw's twelve numbers where it stands and [scene] its index in
/// sceneOf's packing of the same text (-1 for a part that packs none, having
/// no geometry in the store). As the app reads a part: BrickLink Studio's
/// "bl_" name as LDraw's number where the library has it
/// (ModelStore.studio_part); a retired number as the part it became, where
/// its stub puts it and in the colour its stub draws it in
/// (ModelStore.as_moved); and a part LDraw draws in one colour only, kept
/// for old files, as the part it draws in that colour
/// (PartLibrary.current_colour; [current], currentTable). A part in a
/// mirrored copy stays as the file places it: the app builds its other hand
/// (Assemblies.unmirror), which takes its geometry. A line that places
/// nothing (no size) is left out, as LdrModel.parse leaves it. Null where
/// there is no parts table.
export function comparedParts(text, given = partsTable(), table = sceneTable(), current = currentTable()) {
  if (!given) return null;
  const model = parse(String(text).replace(/^﻿/, ""));
  const library = makeLibrary(given);
  const out = [];
  let drawn = 0;
  for (const one of flatten(model, library)) {
    const scene = table && drawnAs(library, one.part, table) ? drawn++ : -1;
    if (Math.abs(det(one.m)) <= 1e-6) continue;
    let part = one.part;
    let colour = one.colour;
    let m = one.m;
    if (part.startsWith("bl_") && !library.has(part) && library.has(part.slice(3))) part = part.slice(3);
    const real = library.resolve(part);
    if (real !== part) {
      // Each hop's turn, and the last stub's colour (PartLibrary.moved_by,
      // moved_colour).
      let by = IDENTITY;
      let tint = -1;
      for (let hop = 0, at = part; hop < 8; hop += 1) {
        const info = library.info(at);
        if (!info || !info.moved || !library.has(info.moved)) break;
        const turn = table?.moved?.[at];
        if (turn) by = compose(by, turn);
        if (Number.isInteger(table?.tints?.[at])) tint = table.tints[at];
        at = info.moved;
      }
      if (!one.mirrored) m = compose(m, by);
      if (tint >= 0) colour = tint;
      part = real;
    }
    const fixed = current?.[part];
    if (Array.isArray(fixed) && typeof fixed[0] === "string" && Number.isInteger(fixed[1])) [part, colour] = fixed;
    out.push({ part, colour, m, scene, mirrored: one.mirrored });
  }
  return out;
}

let currents;

/// The parts LDraw draws in one colour only, kept for old files, as the app
/// places each (PartLibrary.current and current_colour): {id: [part, colour]},
/// 303923 as ["3039", 1]. Written by the app's own library beside each web
/// build (src/dev/write_part_names.gd, part_current.json), which
/// tools/package_api.sh puts beside the share function as _part_current.json;
/// read once, from there, or in a checkout from its own web build's. Null
/// where there is neither: such a part is then read as its own number.
export function currentTable() {
  if (currents !== undefined) return currents;
  currents = null;
  for (const at of [new URL("./_part_current.json", import.meta.url),
    new URL("../build/web/part_names/part_current.json", import.meta.url)]) {
    if (!existsSync(at)) continue;
    const read = JSON.parse(readFileSync(at, "utf8"));
    currents = read && typeof read.parts === "object" ? read.parts : null;
    break;
  }
  return currents;
}

/// The table given by hand (a check run).
export function useCurrent(given) {
  currents = given;
  return currents;
}

// ---------------------------------------------------------------------------
// The model in a room (APP_UX5 #13, arview): what a model's page needs to
// write the GLB the app's Export writes of it (src/parts/mesh_export.gd,
// MeshExport._gltf), which web/glb.js writes in the visitor's browser from
// each part's geometry in the store, and an AR viewer places at real size.

/// What each sub-model's assembly is called (LdrModel._assembly_names): its
/// title, or its file name where it has none, and the file name too where
/// two share a title; never with a "/" or a "#", which a path uses.
function assemblyNames(model) {
  // One with no title by its file name's stem, and two of one stem by their
  // names whole (LdrModel._assembly_names).
  const stems = new Map();
  for (const key of model.submodels.keys()) stems.set(stemOf(key), (stems.get(stemOf(key)) || 0) + 1);
  const plain = (key) => (stems.get(stemOf(key)) === 1 ? stemOf(key) : key);
  const byTitle = new Map();
  for (const [key, sub] of model.submodels) {
    const title = (sub.title || plain(key)).replace(/\//g, "-").replace(/#/g, "").trim();
    if (!byTitle.has(title)) byTitle.set(title, []);
    byTitle.get(title).push(key);
  }
  const out = new Map();
  for (const [title, keys] of byTitle) {
    for (const key of keys) {
      out.set(key, keys.length === 1 ? title : `${title} (${plain(key).replace(/\//g, "-").replace(/#/g, "")})`);
    }
  }
  return out;
}

/// Every part placed, through the sub-models, with the assembly it is in,
/// as the app's LdrModel.flatten paths it ("House#1/Window#3"): each copy
/// of a sub-model its own, numbered as the file says (COPY) where that
/// number is still free, else the next after the highest; a copy built in
/// its parent's steps (IN) by the path the file gives it. {part, colour,
/// m, unit}.
function flattenUnits(model, library) {
  const out = [];
  const names = assemblyNames(model);
  const copies = new Map();
  // The number a copy the file numbers [number] is asked to have by the
  // copies' numbers in force round it (LdrModel._asked): [number, those for
  // the copies inside it]. [said]: [table, path in it or null], outermost first.
  const asked = (kind, number, said) => {
    if (said.length === 0) return [number, said];
    const below = new Array(said.length);
    let known = true;
    for (let k = said.length - 1; k >= 0; k--) {
      const [table, at] = said[k];
      if (!known || number <= 0 || at === null) {
        known = false;
        below[k] = [table, null];
        continue;
      }
      const key = at ? `${at}/${kind}#${number}` : `${kind}#${number}`;
      below[k] = [table, key];
      if (table.has(key)) number = table.get(key);
    }
    return [number, below];
  };
  const numbered = (kind, asked) => {
    let number = (copies.get(kind) || 0) + 1;
    if (asked > 0 && !copies.has(`${kind}#${asked}`)) number = asked;
    copies.set(kind, Math.max(copies.get(kind) || 0, number));
    copies.set(`${kind}#${number}`, true);
    return `${kind}#${number}`;
  };
  // The path of the copy [within] names, in the steps of the copy at [unit]
  // (LdrModel._built_within): the same for every line of one copy ([made]).
  const builtWithin = (within, unit, made, numbers) => {
    let path = unit;
    let said = "";
    let inner = numbers;
    for (const segment of within.split("/").filter(Boolean)) {
      said = said ? `${said}/${segment}` : segment;
      if (made.has(said)) {
        [path, inner] = made.get(said);
        continue;
      }
      const kind = segment.split("#")[0].trim();
      const [number, below] = asked(kind,
        segment.includes("#") ? Number.parseInt(segment.split("#")[1], 10) || 0 : 0, inner);
      const copy = numbered(kind, number);
      path = path ? `${path}/${copy}` : copy;
      inner = below;
      made.set(said, [path, inner]);
    }
    return [path, inner];
  };
  const inline = (sub, at, colour, visiting, depth, unit, said) => {
    if (depth > 32 || visiting.has(sub)) return;
    const inside = new Set(visiting).add(sub);
    const made = new Map();
    for (const one of sub.placements) {
      const nested = subModelOf(model, one, library);
      const [ownUnit, ownSaid] = one.within ? builtWithin(one.within, unit, made, said) : [unit, said];
      const placedIn = one.colour === 16 ? colour : one.colour;
      if (nested) {
        const kind = names.get(keyOf(nested.name)) || keyOf(nested.name);
        const [number, below] = asked(kind, one.copy || 0, ownSaid);
        const copy = numbered(kind, number);
        inline(nested, compose(at, one.m), placedIn, inside, depth + 1, ownUnit ? `${ownUnit}/${copy}` : copy,
          one.copiesIn?.size ? [...below, [one.copiesIn, ""]] : below);
        continue;
      }
      out.push({ part: one.part, colour: placedIn, m: compose(at, one.m), unit: ownUnit });
    }
  };
  if (model.main) inline(model.main, IDENTITY, 0, new Set(), 0, "", []);
  return out;
}

/// An assembly's name in the tree (Assemblies.label): "Wing", or "Wing
/// (copy 2)" for its second copy.
function unitLabel(path) {
  const leaf = path.slice(path.lastIndexOf("/") + 1);
  const at = leaf.indexOf("#");
  const copy = at < 0 ? 1 : Math.max(Number.parseInt(leaf.slice(at + 1), 10) || 0, 1);
  const kind = at < 0 ? leaf : leaf.slice(0, at);
  return copy === 1 ? kind : `${kind} (copy ${copy})`;
}

/// A row of LDraw's twelve numbers as the app places a part
/// (LdrModel.to_transform, conjugated by diag(1, -1, -1)): its basis by
/// columns, then its origin in LDU, each turn's noise put back to the 0 it
/// was meant as (MeshExport._matrix).
function appPlace(m) {
  const [x, y, z, a, b, c, d, e, f, g, h, i] = m;
  return [a, -d, -g, -b, e, h, -c, f, i, x, -y, -z]
    .map((v) => (Math.abs(v) < 1e-9 ? 0 : Number(v.toPrecision(10))));
}

/// The model in [text] as the GLB Export writes takes it: {v, of, root,
/// foreign, meshes: [[part, hash, name, min x y z, max x y z, baseplate]],
/// colours: [[code, name, hex, alpha, finish]],
/// units: [[name, parent]], parts: [[mesh, colour, unit, 12 numbers]],
/// left_out: {part: count}, triangles, shape_triangles}. Each part placed, in the order the
/// file places it (the app's brick ids), drawn as the catalogue part the
/// app draws it as (drawnAs), in the assembly it is in (units[0] is the
/// model; each other is [its name, its parent's index], made as a part in it
/// first comes, as MeshExport._path_node makes its node); its place by the
/// app's axes (appPlace). [root] is where each part's geometry is (root +
/// hash + ".lbm"). A part with no geometry in the store (one the file
/// carries, one nobody knows) is left out and counted, as the page's 3D view
/// leaves it out. [triangles]: the parts' triangles, every copy's, as a
/// viewer draws them (sceneTable's counts); [shape_triangles], each shape's
/// once, which its GLB's size goes by (web/glb.js guessBytes). Each mesh's box (the
/// catalogue's, in the app's axes) and whether it is a baseplate, and
/// whether another tool wrote the file ([foreign]: its author is not
/// Brickworks), are what the app stands a model on the ground by as it
/// opens (ModelStore.lift_for), which web/glb.js does too. Null where there
/// is no table.
export function roomOf(text, root, of = "", given = partsTable(), table = sceneTable()) {
  if (!given) return null;
  const model = parse(String(text).replace(/^﻿/, ""));
  const library = makeLibrary(given);
  // The parts the file carries, each a copy of the catalogue's it is drawn
  // as where it is one, and an LDCad hose its own part (CustomParts.take_into),
  // left out as the 3D view leaves it, and counted.
  takeInto(library, model);
  const meshes = [];
  const meshOf = new Map();
  const colours = [];
  const colourOf = new Map();
  const units = [["", -1]];
  const unitOf = new Map([["", 0]]);
  const unitIndex = (path) => {
    if (unitOf.has(path)) return unitOf.get(path);
    const parent = unitIndex(path.includes("/") ? path.slice(0, path.lastIndexOf("/")) : "");
    unitOf.set(path, units.length);
    units.push([unitLabel(path), parent]);
    return unitOf.get(path);
  };
  const colourIndex = (code) => {
    if (colourOf.has(code)) return colourOf.get(code);
    const row = given.colours[code];
    const direct = isDirect(code) ? directOf(code) : null;
    const hex = direct ? direct.hex : row ? row[1] : "ff00ff";
    colourOf.set(code, colours.length);
    colours.push([code, direct ? direct.name : row ? String(row[0]) : `Unknown ${code}`, hex,
      !direct && row && Number.isInteger(row[6]) ? row[6] : 255, !direct && row && Number.isInteger(row[7]) ? row[7] : FINISH.PLASTIC]);
    return colourOf.get(code);
  };
  const parts = [];
  const leftOut = {};
  let triangles = 0;
  let shapeTriangles = 0;
  for (const one of flattenUnits(model, library)) {
    const drawn = drawnAs(library, one.part, table);
    if (!drawn) {
      leftOut[one.part] = (leftOut[one.part] || 0) + 1;
      continue;
    }
    if (!meshOf.has(drawn.part)) {
      meshOf.set(drawn.part, meshes.length);
      const row = table?.parts?.[drawn.part] || [];
      meshes.push([drawn.part, drawn.info.mesh, `${drawn.part} ${fileName(drawn.info.name)}`,
        ...(row.length >= 6 ? row.slice(0, 6).map(Number) : [-10, -24, -10, 10, 0, 10]), drawn.info.category === "Baseplate" ? 1 : 0]);
      // The colours it is moulded in besides the one it is placed in (a
      // printed face, a tyre), which its own surfaces name.
      for (const fixed of (table?.parts?.[drawn.part] || []).slice(7)) colourIndex(Number(fixed));
      shapeTriangles += Number(row[6]) || 0;
    }
    triangles += Number(table?.parts?.[drawn.part]?.[6]) || 0;
    parts.push([meshOf.get(drawn.part), colourIndex(one.colour), unitIndex(one.unit),
      ...appPlace(drawn.by ? compose(one.m, drawn.by) : one.m)]);
  }
  return { v: 1, of, root, foreign: String(model.author || "").trim() !== "Brickworks", meshes, colours, units, parts,
    left_out: leftOut, triangles, shape_triangles: shapeTriangles };
}
