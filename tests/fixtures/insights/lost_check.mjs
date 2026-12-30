// A lost studio session's rows as the server keeps them (lostpage, 2026-12-24; lostuse, 2026-12-30): the
// beacon web/tally.js lostSessions sends, through api/_analytics.js eventsOf with the names the code
// counts. What tests/test_insights.py asks of them.
//
//   node tests/fixtures/insights/lost_check.mjs
//
// Prints one JSON object.
import { eventsOf, namesKnown } from "../../../api/_analytics.js";

const sets = await namesKnown();
const out = {};
// One beacon a kind of loss (a beacon keeps 20 load rows; a start tells 4 sessions, 12 rows, at most).
out.kept = [];
for (const how of ["inuse", "held", "away"]) {
  const told = [];
  for (const engine of ["threads", "nothreads"]) {
    told.push(["studio", "load", `studio_lost_${how}_${engine}`, 1, 251234.5, how !== "away"]);
    told.push(["studio", "load", `studio_lost_${how}_${engine}_mb`, 1, 1432, how !== "away"]);
    told.push(["studio", "load", `studio_lost_${how}_${engine}_gap`, 1, 4200, how !== "away"]);
    told.push(["studio", "load", `studio_lost_${how}_${engine}_back`, 1, 4200, how !== "away"]);
  }
  out.kept.push(...eventsOf(told, sets));
}
// Never a name the code does not make, nor one said on the site's surface.
out.refused = eventsOf([["studio", "load", "studio_lost_crash_threads", 1, 10, null],
  ["studio", "load", "studio_lost_inuse_threads_gb", 1, 10, null],
  ["studio", "load", "studio_lost_held_threads_gap_mb", 1, 10, null],
  ["site", "load", "studio_lost_inuse_threads", 1, 10, null],
  ["site", "load", "studio_lost_held_threads", 1, 10, null]], sets);
// A session that ran longer than a day is said as a day (tally.js caps it, and a gap too); past that the
// server lets the time go.
out.day = eventsOf([["studio", "load", "studio_lost_inuse_nothreads", 1, 86400000, true],
  ["studio", "load", "studio_lost_inuse_nothreads", 1, 86400001, true],
  ["studio", "load", "studio_lost_held_threads_gap", 1, 86400001, true]], sets);
console.log(JSON.stringify(out));
