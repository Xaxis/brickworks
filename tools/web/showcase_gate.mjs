// The gate every build the house shares goes through (docs/showcase/BAR.md; owner, 2026-11-30:
// "make sure the new builds you share dont fucking suck"). A model is let out only when
// docs/showcase/GATE.txt has a PASS line for its file: the sha256 of its LDraw text, as the publish
// sends it. A line is written only after the build passed the blind lineup beside real fan MOCs
// and official sets (tools/bench/showcase_gate.py) and the lead looked at its hero, side and back
// and said go. Any other line (FAIL, a comment) lets nothing out.
//
//   import { gateOf, refusedByGate } from "./showcase_gate.mjs";
//   const why = refusedByGate(body.model);     // null when it passed, else the refusal's words
//
// GATE (env SHOWCASE_GATE) names another file, for the tests.
import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

export const GATE = process.env.SHOWCASE_GATE
  || join(dirname(fileURLToPath(import.meta.url)), "../../docs/showcase/GATE.txt");

/// The hash a gate line names: sha256 of the model's LDraw text, hex.
export function fileHash(text) {
  return createHash("sha256").update(String(text), "utf8").digest("hex");
}

/// Every line of the gate file, read now: {verdict, hash, rest} for each "PASS|FAIL <hash> ...".
export function gateLines(path = GATE) {
  if (!existsSync(path)) return [];
  return readFileSync(path, "utf8").split("\n").map((line) => line.trim())
    .map((line) => /^(PASS|FAIL)\s+([0-9a-f]{64})\s*(.*)$/.exec(line))
    .filter(Boolean).map(([, verdict, hash, rest]) => ({ verdict, hash, rest }));
}

/// The gate's word on [text]: its PASS line, else its FAIL line, else null.
export function gateOf(text, path = GATE) {
  const hash = fileHash(text);
  const lines = gateLines(path).filter((line) => line.hash === hash);
  return lines.find((line) => line.verdict === "PASS") || lines.find((line) => line.verdict === "FAIL") || null;
}

/// Null when [text] passed the gate; else why it may not go out.
export function refusedByGate(text, path = GATE) {
  const line = gateOf(text, path);
  if (line?.verdict === "PASS") return null;
  const hash = fileHash(text).slice(0, 12);
  return line
    ? `refused by the showcase gate: it failed (${hash}: ${line.rest.slice(0, 160)})`
    : `refused by the showcase gate: no PASS line for its file ${hash} in ${path} (docs/showcase/BAR.md)`;
}
