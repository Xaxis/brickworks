// The stand-in's site at a secure origin, as every deployment's is. A page on
// plain http is no secure context, so crypto.subtle is not there, and the
// sign-in's challenge (web/sign-in.js takeChallenge) threw on /account and
// /beta signed out: script errors no person's browser meets (designreds,
// 12-09; a launch flag to call http secure is not heeded by Playwright's
// Chromium). Routed by Playwright, so no certificate is asked for, as
// postkit_flow.mjs has it. Imported first, before design_stand_in.mjs reads
// STAND_IN_ORIGIN; a run that names its own origin keeps it.
process.env.STAND_IN_ORIGIN ||= "https://design.test";
