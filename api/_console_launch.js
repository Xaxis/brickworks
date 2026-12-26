// The console's Launch section (/admin#launch, launchboard, 2026-12-23;
// docs/ADMIN.md): the board of everything between today and a full launch,
// each step's status read from real state (api/_launch.js says how), and the
// owner's notes and choices on it (supabase/launch.sql).
//
//   launchRead   GET ?op=launch: the board, with what it was read from
//   launchNote   POST ?op=launch_note {item, note?, choice?}: a note, "I've
//                done my part" (choice "done") or one of the item's choices,
//                kept; item "general" is the note to the lead at the top
//
// api/admin.js asks these behind its owner check, and keeps launchNote in
// the audit. Reads as the service role; never a variable's value.

import { existsSync, readFileSync } from "node:fs";
import { db } from "./_db.js";
import { billingMode } from "./_billing.js";
import { ENV_NAMES, GENERAL, choicesOf, launchBoard } from "./_launch.js";

const notYet = (trouble) => /: 404$/.test(String(trouble?.message || ""));

/// A read that may not be there yet (launch.sql not applied): null then.
const maybe = (promise) => Promise.resolve(promise).catch((trouble) => {
  if (!notYet(trouble)) console.error(`launch: ${String(trouble?.message || trouble).slice(0, 160)}`);
  return null;
});

/// The deployment's own files the board reads: {releases, terms, privacy, license}. Packaged beside the
/// function at deploy (tools/package_api.sh: _launch_site.json), else read from the checkout (a relay, a
/// test). BRICKWORKS_RELEASES_FILE stands in another releases.json for a check (tools/web/launch_stand_in.mjs).
export function siteFiles(env = process.env) {
  let packed = null;
  try {
    const url = new URL("./_launch_site.json", import.meta.url);
    if (existsSync(url)) packed = JSON.parse(readFileSync(url, "utf8"));
  } catch {
    packed = null;
  }
  const read = (path) => {
    try {
      const url = new URL(path, import.meta.url);
      return existsSync(url) ? readFileSync(url, "utf8") : null;
    } catch {
      return null;
    }
  };
  const site = packed || {
    releases: (() => {
      try {
        return JSON.parse(read("../web/releases.json"));
      } catch {
        return null;
      }
    })(),
    terms: read("../web/terms.html") !== null,
    privacy: read("../web/privacy.html") !== null,
    license: (read("../LICENSE") || "").split("\n").map((line) => line.trim()).find(Boolean) || null,
  };
  const instead = String(env.BRICKWORKS_RELEASES_FILE || "").trim();
  if (instead) {
    try {
      site.releases = JSON.parse(readFileSync(instead, "utf8"));
    } catch {
      site.releases = null;
    }
  }
  return site;
}

/// GET /api/admin?op=launch: {ready, board, live, notes...}. [tests]: the checks' own notes.
export async function launchRead(request, tests = false) {
  const [read, counts, releases, weeks, months] = await Promise.all([
    maybe(db("rpc/launch_read", { method: "POST", body: { p_since: null, p_tests: tests } })),
    maybe(db("rpc/launch_counts", { method: "POST", body: {} })),
    maybe(db("rpc/site_releases_list", { method: "POST", body: { p_limit: 1 } })),
    // The live quick builds and monthly challenges, never the checks': whether each is set for the week ahead.
    maybe(db("rpc/prompt_list", { method: "POST", body: { tests: false } })),
    maybe(db("rpc/challenge_list", { method: "POST", body: { tests: false } })),
  ]);
  const days = (rows) => rows.filter((one) => one && !one.test)
    .map((one) => ({ id: one.id, title: one.title, brief: one.brief, starts_on: one.starts_on, ends_on: one.ends_on,
      ended_at: one.ended_at ?? null }));
  const files = siteFiles();
  const live = Array.isArray(releases) && releases[0] ? { tag: releases[0].tag, sha: releases[0].sha, title: releases[0].title,
    live_at: releases[0].live_at } : null;
  const names = Object.fromEntries(ENV_NAMES.map((name) => [name, Boolean(String(process.env[name] ?? "").trim())]));
  const board = launchBoard({
    now: new Date().toISOString(),
    env: { names, how: "this deployment's variables, by name", at: null },
    billing: billingMode(),
    releases: files.releases,
    live,
    counts,
    facts: read?.facts ?? null,
    notes: read?.notes ?? null,
    site: { terms: files.terms, privacy: files.privacy, license: files.license },
    challenges: Array.isArray(weeks) && Array.isArray(months) ? { weeks: days(weeks), months: days(months) } : null,
  });
  return { ready: read !== null, tests, ...board };
}

/// POST /api/admin?op=launch_note {item, note?, choice?}: kept, and the item's board again.
export async function launchNote(request, response, claims) {
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const item = String(body.item || "");
  const allowed = choicesOf(item);
  if (allowed === null) return response.status(422).json({ error: "No such item on the board." });
  const note = String(body.note ?? "").replace(/\r\n?/g, "\n").replace(/[\u0000-\u0008\u000b-\u001f\u007f]+/g, " ").trim();
  const choice = String(body.choice ?? "").trim();
  if (note.length > 4000) return response.status(400).json({ error: "A note is at most 4,000 characters." });
  if (choice && !allowed.includes(choice)) return response.status(422).json({ error: "That is not one of this item's choices." });
  if (!note && !choice) return response.status(400).json({ error: "Write a note, or choose." });
  const tests = String(request.query?.tests || "") === "1";
  let kept;
  try {
    kept = await db("rpc/launch_note_add", { method: "POST", body: { p_item: item, p_note: note || null, p_choice: choice || null,
      p_by: String(claims.email || "the owner").slice(0, 320), p_test: tests } });
  } catch (trouble) {
    if (notYet(trouble)) return response.status(503).json({ error: "Not open yet: supabase/launch.sql is not applied." });
    throw trouble;
  }
  return response.status(200).json({ id: kept?.id ?? null, item, choice: choice || null, at: kept?.at ?? null,
    general: item === GENERAL, test: tests });
}
