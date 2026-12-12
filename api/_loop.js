// The loop measured on real people (loopmetrics, 2026-11-23; docs/ANALYTICS.md
// "The loop", docs/MASTERPLAN.md): discover, open, change, share, hear back,
// come back, each step this range against the one before. /admin ›
// Analytics › Funnels' third card reads it; tools/loop_read.mjs prints it.
//
//   GET /api/admin?op=loop&from=&to=   (api/admin.js, after its owner check)
//                                      the same range and filters as
//                                      ?op=analytics (askedOf)
//
// Nothing new is counted about anybody (docs/SOCIAL.md D13): the steps are
// read from the counter's own rows and the social tables, by
// supabase/loop_funnel.sql's insights_loop.

import { accountsOf, askedOf } from "./_analytics.js";
import { db } from "./_db.js";

// What counts as each of the first four steps: [step, surface, kind, name],
// each a name the counter keeps (api/_insights_names.js); tools/insights_names.py
// --check refuses a line whose name it does not keep. Hearing back and coming
// back are read from what the social tables and each account's days keep, in
// supabase/loop_funnel.sql. A name may stand under more than one step.
//
// A unit that adds an act to the loop adds its own block of lines at the end,
// named for it, and changes no other block: nothing else is needed, no SQL,
// no deploy of the database.
export const LOOP = [
  // loopmetrics (2026-11-23): the loop as the site counted it that day.
  // Discovered: a view of the home, the gallery, the library and a set, a
  // model, Talk, a profile, a collection, the builds, the feed, the challenge.
  ["discovered", "site", "view", "/"],
  ["discovered", "site", "view", "/gallery"],
  ["discovered", "site", "view", "/library"],
  ["discovered", "site", "view", "/library/set/:n"],
  ["discovered", "site", "view", "/library/:id"],
  ["discovered", "site", "view", "/m/:id"],
  ["discovered", "site", "view", "/m/:id/v/:n"],
  ["discovered", "site", "view", "/talk"],
  ["discovered", "site", "view", "/talk/b/:board"],
  ["discovered", "site", "view", "/talk/t/:n"],
  ["discovered", "site", "view", "/u/:handle"],
  ["discovered", "site", "view", "/c/:id"],
  ["discovered", "site", "view", "/gallery-lists"],
  ["discovered", "site", "view", "/builds"],
  ["discovered", "site", "view", "/feed"],
  ["discovered", "site", "view", "/challenge"],
  // Opened: a model's page, the studio opened (its viewer and Build it are
  // /app?view=), the step player.
  ["opened", "site", "view", "/m/:id"],
  ["opened", "site", "view", "/m/:id/v/:n"],
  ["opened", "studio", "view", "/app"],
  ["opened", "studio", "panel", "step_playback"],
  // Changed: a part put down in the studio.
  ["changed", "studio", "part", "placed"],
  ["changed", "studio", "milestone", "first_part"],
  // Shared, as the page saw it: Publish pressed in the studio, a model shared
  // from a file on the site, a comment or a reply, a build photo, a Talk
  // thread or post, a challenge entry. The social tables add what the page
  // never sees (a model published from the studio, its photo...).
  ["shared", "studio", "press", "share_publish"],
  ["shared", "site", "act", "share.post"],
  ["shared", "site", "act", "people.comment"],
  ["shared", "site", "act", "people.reply"],
  ["shared", "site", "act", "people.photo"],
  ["shared", "site", "act", "people.talk_start"],
  ["shared", "site", "act", "people.talk_reply"],
  ["shared", "site", "act", "people.enter"],
  // firstshare (2026-12-09, growth1's PLAN § 2): Share it at the end of the
  // first build, and in the bell at a model's first save, each publishing the
  // model by link in the press (Main.share_it).
  ["shared", "studio", "press", "first_build_share"],
  ["shared", "studio", "press", "notice_act_share_offer"],
  // trystudio (2026-12-09, growth1's PLAN § 1): the studio open to all, a
  // stranger building before any account; a part put down and a model kept
  // on the device by somebody signed out (web/tally.js), and the save's
  // offer of the account pressed.
  ["changed", "studio", "act", "studio.guest_part"],
  ["changed", "studio", "act", "studio.guest_kept"],
  ["changed", "studio", "press", "notice_act_keep_offer"],
  // invitepage (2026-12-09, growth1's PLAN § 3): a Build together link's own
  // page shown on a live invitation (web/together-invite.js), and somebody
  // in a session that is not theirs (web/tally.js, the studio).
  ["discovered", "site", "act", "together.invite_open"],
  ["opened", "studio", "run", "together_joined"],
  // cheers (2026-12-09, growth1's PLAN § 4): Share your entry, pressed once a
  // model is entered in a challenge, its link's words asking for cheers
  // (web/share-sheet.js saidAct). A cheer itself is a like (people.like),
  // which hearing back reads from the likes kept.
  ["shared", "site", "act", "share.entry"],
  // reds10 (2026-12-10): Build it with a friend at the end of the first
  // build, a Build together session started on the house and its link
  // copied to send, in the press (Main.build_with_friend).
  ["shared", "studio", "press", "first_build_friend"],
  // loop1 (2026-12-11): a person's unnamed build kept by a name at a pause
  // (src/ui/keep_by_name.gd), which brings the first save's offer (Share
  // it, or a guest's Sign in to keep it) without a Save nobody pressed.
  ["changed", "studio", "act", "studio.kept_by_name"],
  // loop2 (2026-12-11): the person a shared link reaches. Make your own
  // version pressed on its page, the copy on the studio's plate as theirs,
  // changed, that change kept, and their own version shared (web/tally.js
  // PAGE_ACTS and STUDIO_ACTS).
  ["opened", "site", "act", "model.make_own"],
  ["opened", "studio", "act", "studio.copy_opened"],
  ["changed", "studio", "act", "studio.copy_changed"],
  ["changed", "studio", "act", "studio.copy_kept"],
  ["shared", "studio", "act", "studio.copy_shared"],
];

export const STEPS = ["discovered", "opened", "changed", "shared", "heard_back", "came_back"];

/// GET /api/admin?op=loop: the loop for the range asked and the one before.
export async function loopRead(request, tests) {
  const { from, to, filters } = askedOf(request.query || {});
  const accounts = await accountsOf(tests, { unhashed: true });
  let read;
  try {
    read = await db("rpc/insights_loop", { method: "POST", seconds: 20, body: { p_from: from, p_to: to, p_tests: tests,
      p_filters: filters, p_accounts: accounts.map(({ h, id, plan }) => ({ h, id, plan })), p_steps: LOOP } });
  } catch (trouble) {
    // Before supabase/loop_funnel.sql there is no loop to read.
    if (/: 404$/.test(String(trouble?.message || ""))) return { ready: false, tests, from, to, filters };
    throw trouble;
  }
  return { ready: true, tests, from, to, filters, hashed: Boolean(process.env.VIEW_SECRET || process.env.SUPABASE_SECRET_KEY), accounts: accounts.length, ...read };
}
