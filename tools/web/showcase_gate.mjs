// The gate every build the house shares goes through (docs/showcase/BAR.md; owner, 2026-11-30:
// "make sure the new builds you share dont fucking suck"): api/_showcase.js, which the server
// reads too (featuring), so the tools and the site read docs/showcase/GATE.txt one way.
//
//   import { gateOf, refusedByGate } from "./showcase_gate.mjs";
//   const why = refusedByGate(body.model);     // null when it passed, else the refusal's words
//
// GATE (env SHOWCASE_GATE) names another file, for the tests.
export * from "../../api/_showcase.js";
