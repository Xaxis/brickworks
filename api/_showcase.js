// The showcase gate (docs/showcase/BAR.md; owner, 2026-11-30: "make sure the
// new builds you share dont fucking suck"), read by the server and the tools
// alike (tools/web/showcase_gate.mjs is this). Its file, docs/showcase/GATE.txt,
// has a line per model file judged:
//
//   PASS [FEATURED] <sha256 of the file> <link id> "<name>" (<account>): numbers; why
//   FAIL <sha256> <link id> ...
//   OWN <link id> (<account>): why
//   AUDIT PASS|FAIL <sha256> <link id or file>: the physical check's counts (src/dev/roof_audit.gd --gate)
//
// A file is published or listed only with a PASS line and an AUDIT PASS line (refusedByGate), and
// owner_publish asks the Share panel's Tested to have passed all four as well (refusedByTested).
//
// Two tiers. PASS alone is LISTED: the build may be in the gallery (its share
// in the blind lineup at or above the references' less the judge's own
// spread, above the official sets of its subject in most trials, and the
// lead's look). PASS FEATURED is that and the judge's "front page" yes in at
// least half the trials: only such a build may be this week's pick, today's
// featured model or the first build of the home's feed.
//
// Two gates read it:
// - publishing (tools/web/owner_publish.mjs, tools/web/gallery_seed.mjs): a
//   model's file goes out only with a PASS line for its sha256
//   (refusedByGate). A changed byte is a new file, with no line.
// - featuring: a model of the house's or BrickManBill's (SHOWCASE_HANDLES)
//   that another did not model (a library set's modelled_by) is featured only
//   when the last line naming its link is PASS FEATURED (gateOfModel,
//   refusedToFeature). Each of our models is published through the first
//   gate, so its link's newest line is its newest file's. An OWN line names
//   a build on BrickManBill the owner made themselves, not the house: it is
//   put first on its own merits, as anybody's is.
//
// A deployment has the file beside this module (_gate.txt, tools/package_api.sh);
// a checkout reads docs/showcase/GATE.txt. SHOWCASE_GATE names another, for tests.
import { createHash } from "node:crypto";
import { existsSync, readFileSync, statSync } from "node:fs";
import { fileURLToPath } from "node:url";

const beside = fileURLToPath(new URL("./_gate.txt", import.meta.url));
export const GATE = process.env.SHOWCASE_GATE
  || (existsSync(beside) ? beside : fileURLToPath(new URL("../docs/showcase/GATE.txt", import.meta.url)));

/// The accounts whose builds are the house's to show: Brickworks' own and the
/// owner's, BrickManBill, which the house publishes for (owner_publish.mjs).
export const SHOWCASE_HANDLES = new Set(["brickworks", "brickmanbill"]);

const LINE = /^(PASS|FAIL)(?:\s+(FEATURED))?\s+([0-9a-f]{64})\s*(.*)$/;
const OWN = /^OWN\s+(\S+)\s*(.*)$/;
// The physical check's verdict on a file (owner, 12-07: "the roofs don't physically work nor sit flat"):
// src/dev/roof_audit.gd --gate prints it, keyed by the file's sha256 as the judge's lines are:
//   AUDIT PASS <sha256> <link id or file>: 0 faults, stands
//   AUDIT FAIL <sha256> <link id or file>: ridge gap 1
// A picture that passed the judge is not a build that holds together: a file goes out only with both.
const AUDIT = /^AUDIT\s+(PASS|FAIL)\s+([0-9a-f]{64})\s*(.*)$/;

/// The hash a gate line names: sha256 of the model's LDraw text, hex.
export function fileHash(text) {
  return createHash("sha256").update(String(text), "utf8").digest("hex");
}

const read = new Map();

/// Every verdict line of the gate file, in its order: {verdict, tier, hash, id,
/// rest}, tier "FEATURED" or "LISTED" for a PASS and null for a FAIL or an
/// OWN (whose hash is ""). Read again whenever the file changed.
export function gateLines(path = GATE) {
  if (!existsSync(path)) return [];
  const at = statSync(path).mtimeMs;
  const kept = read.get(path);
  if (kept && kept.at === at) return kept.lines;
  const lines = [];
  for (const text of readFileSync(path, "utf8").split("\n")) {
    const found = LINE.exec(text.trim());
    const own = !found && OWN.exec(text.trim());
    if (found) {
      const [, verdict, featured, hash, rest] = found;
      lines.push({ verdict, tier: verdict === "PASS" ? (featured ? "FEATURED" : "LISTED") : null, hash, rest,
        id: /^\S+/.exec(rest)?.[0] || "" });
    } else if (own) {
      lines.push({ verdict: "OWN", tier: null, hash: "", rest: own[2], id: own[1] });
    }
  }
  read.set(path, { at, lines });
  return lines;
}

/// The gate's word on [text]: its PASS line, else its FAIL line, else null.
export function gateOf(text, path = GATE) {
  const hash = fileHash(text);
  const lines = gateLines(path).filter((line) => line.hash === hash);
  return lines.find((line) => line.verdict === "PASS") || lines.find((line) => line.verdict === "FAIL") || null;
}

/// Every AUDIT line of the gate file, in its order: {verdict, hash, rest}.
export function auditLines(path = GATE) {
  if (!existsSync(path)) return [];
  const lines = [];
  for (const text of readFileSync(path, "utf8").split("\n")) {
    const found = AUDIT.exec(text.trim());
    if (found) lines.push({ verdict: found[1], hash: found[2], rest: found[3] });
  }
  return lines;
}

/// The physical check's word on [text]: the newest AUDIT line for its file, or null. The newest, so a
/// check made stricter since can take back an old PASS with a FAIL line under it.
export function auditOf(text, path = GATE) {
  const hash = fileHash(text);
  const lines = auditLines(path).filter((line) => line.hash === hash);
  return lines.length ? lines[lines.length - 1] : null;
}

/// Null when [text] passed the gate: a PASS line from the judge and the lead, and an AUDIT PASS line from
/// the physical check; else why it may not go out.
export function refusedByGate(text, path = GATE) {
  const line = gateOf(text, path);
  const hash = fileHash(text).slice(0, 12);
  if (line?.verdict !== "PASS") {
    return line
      ? `refused by the showcase gate: it failed (${hash}: ${line.rest.slice(0, 160)})`
      : `refused by the showcase gate: no PASS line for its file ${hash} in ${path} (docs/showcase/BAR.md)`;
  }
  const audit = auditOf(text, path);
  if (audit?.verdict === "PASS") return null;
  return audit
    ? `refused by the physical check: roof_audit failed it (${hash}: ${audit.rest.slice(0, 160)})`
    : `refused by the physical check: no AUDIT PASS line for its file ${hash} in ${path} (run `
      + "godot --headless --path . --script src/dev/roof_audit.gd -- --gate FILE; docs/showcase/BAR.md)";
}

/// Null when the app's Tested finding [tested] ({tests: {whole, stands, parts, steps}}, as the Share panel
/// sends it) passed all four; else why not, in words.
export function refusedByTested(tested) {
  const tests = tested?.tests;
  if (!tests || typeof tests !== "object") return "refused: it carries no Tested finding (the Share panel's four tests)";
  const failed = ["whole", "stands", "parts", "steps"].filter((name) => tests[name]?.ok !== true);
  return failed.length
    ? `refused: Tested did not pass ${failed.join(", ")} (${failed.map((name) => String(tests[name]?.why || "not run")
      .slice(0, 80)).join("; ")})`
    : null;
}

/// The gate's newest line naming link [id], or null.
function lastOfLink(id, path = GATE) {
  const lines = gateLines(path).filter((line) => line.id === String(id || ""));
  return lines.length ? lines[lines.length - 1] : null;
}

/// The tier the gate's newest line naming link [id] gave: "FEATURED", "LISTED"
/// or null (a FAIL, an OWN, or no line).
export function tierOfLink(id, path = GATE) {
  return lastOfLink(id, path)?.tier ?? null;
}

/// Whether link [id] may be put first, as one of the house's own builds:
/// its newest line is PASS FEATURED, or OWN (the owner's own build).
function mayLead(id, path = GATE) {
  const last = lastOfLink(id, path);
  return last?.tier === "FEATURED" || last?.verdict === "OWN";
}

/// A model's tier as featuring reads it ([model] a card or a row: id,
/// by.handle or handle, modelled_by): "featured" or "listed" for one of the
/// house's own builds, null for anybody else's (and a set the library's
/// modellers made, which the house only shares, and the owner's own builds
/// the gate names OWN).
export function gateOfModel(model, path = GATE) {
  const handle = model?.by?.handle ?? model?.handle;
  if (!SHOWCASE_HANDLES.has(String(handle || "")) || model?.modelled_by) return null;
  if (lastOfLink(model.id, path)?.verdict === "OWN") return null;
  return mayLead(model.id, path) ? "featured" : "listed";
}

/// Null when [model] may be this week's pick, today's featured model or the
/// feed's first build; else why not, in words.
export function refusedToFeature(model, path = GATE) {
  return gateOfModel(model, path) === "listed" ? heldSaid(model.id, path) : null;
}

/// Why link [id], one of the house's own builds, is not put first, in words.
export function heldSaid(id, path = GATE) {
  const last = lastOfLink(id, path);
  const its = last?.tier === "LISTED" ? "its line is PASS (listed) only"
    : last?.verdict === "FAIL" ? "its line is FAIL" : "it has no line";
  return `${id} is one of the house's own builds (Brickworks' or BrickManBill's), and only one with a PASS FEATURED `
    + `line in the showcase gate is put first: ${its} (docs/showcase/BAR.md: the judge's "front page" yes in at `
    + "least half its trials too)";
}

/// The links of the house's own builds in the gallery that may not be featured:
/// listed, the house's or BrickManBill's, modelled by nobody else, and neither
/// a PASS FEATURED line nor an OWN one. [db] is api/_db.js's (or a test's).
export async function heldFromFeaturing(db, path = GATE) {
  const people = await db(`people?handle=in.(${[...SHOWCASE_HANDLES].join(",")})&select=account,handle`);
  const owners = (people || []).map((one) => one.account).filter(Boolean);
  if (!owners.length) return new Set();
  const rows = await db(`shared_models?owner=in.(${owners.join(",")})&listed=is.true&published=is.true`
    + "&modelled_by=is.null&select=id");
  return new Set((rows || []).map((row) => row.id).filter((id) => !mayLead(id, path)));
}
