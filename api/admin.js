// What the owner's account can see, and nobody else can: who has an
// account, when each last signed in, and whose Claude connectors there
// are.
//
// Everything here reads as the service role, which can see every row in
// the database regardless of the policies that keep one person out of
// another's. That is the whole risk of the file: the check that this is
// the owner's account is the only thing between a signed-in stranger and
// a list of everybody's email addresses.
//
// So it is the first thing that happens, it is done against a verified
// token rather than anything the caller supplies, and it fails closed —
// MASTER_EMAIL unset means nobody rather than everybody. There is nothing
// about an account to change from here. The writes are the gallery's: a
// model listed there that should not be (2026-10-13) is taken out, and
// barred, so its owner cannot list it again — and since the directory's
// moderation (supabase/moderation.sql), neither can anybody list the same
// file again at another link; and an account can be taken out whole, every
// model of it, so that publishing again does not dodge it. Links still
// work; taking those down is their owners'. What visitors reported is here
// to act on, or to let go.
//
// Comments (2026-10-18, supabase/comments.sql): the newest are listed with
// the reported ones, each with its model, where it was said and by whom,
// and Remove takes one off every page for good. It is kept, shown to
// nobody, and what was reported about it is settled. Taking a model or an
// account out settles what was reported about that model, not about the
// comments on it, which are still on its page.
//
//   GET /api/admin                       accounts, sign-ins, connectors, the
//                                        email sender, the gallery's models,
//                                        open reports, accounts taken out
//   POST /api/admin?op=unlist&id=X       take model X out of the gallery for good
//   POST /api/admin?op=bar&id=X          take the account that shares X out of it
//   POST /api/admin?op=unbar&account=U   let account U list again
//   POST /api/admin?op=dismiss&report=N  let report N go: nothing wrong
//   POST /api/admin?op=untest&id=X&v=N   clear the Tested mark of version N
//                                        of model X (the newest without v):
//                                        the app's finding, which the server
//                                        cannot check (supabase/tested.sql)
//   POST /api/admin?op=list_down&id=X    take list X's name and description
//                                        down (lists1, supabase/lists.sql):
//                                        private, and never public again; still
//                                        its owner's, with everything in it;
//                                        the reports about it settled
//   POST /api/admin?op=uncomment&comment=N  remove comment N, for good
//   GET  /api/admin?op=launch[&tests=1]  the Launch board: everything between
//                                        today and a full launch, each step's
//                                        status read from real state, and the
//                                        owner's notes (api/_console_launch.js)
//   POST /api/admin?op=launch_note      {item, note?, choice?}: a note, "I've
//                                        done my part" or a choice, kept
//                                        (supabase/launch.sql)
//   GET  /api/admin?op=talk[&q=words]   Talk's open reports, threads and bans
//                                        (api/_console_talk.js)
//   POST /api/admin?op=talk_act          {act, thread?, post?, account?, board?,
//                                        until?, reason?}: pin, lock, move, hide,
//                                        show or remove a thread or a post, ban
//                                        or unban from Talk, dismiss reports
//   POST /api/admin?op=remove_photo&photo=P  take photo P of a build out: its
//                                        file deleted from storage, that one
//                                        file only, its reports settled
//                                        (supabase/builds.sql)
//   GET  /api/admin?op=photo&photo=P     photo P, hidden or not, to look at
//                                        before taking it out
//   POST /api/admin?op=remove_avatar&handle=H  take the picture profile H
//                                        shows as its avatar out: its file
//                                        deleted, the avatar made from the
//                                        handle shown again, the reports
//                                        about the profile settled
//                                        (supabase/avatars.sql)
//   POST /api/admin?op=pick&id=X&days=N  make model X this week's pick for N
//                                        days (7 without days, 1 to 31), in
//                                        place of the one worked out
//                                        (supabase/discovery.sql)
//   POST /api/admin?op=unpick&pick=N     end choice N: back to the pick
//                                        worked out from the past seven days
//   POST /api/admin?op=challenge         {title, brief, starts_on, ends_on,
//                                        most_parts?, set_number?, tested?}:
//                                        a challenge set, one at a time
//                                        (supabase/challenges.sql); &tests=1
//                                        makes it a test one, which only a
//                                        page asked with tests=1 shows
//   POST /api/admin?op=end_challenge&challenge=N  challenge N ended now
//   POST /api/admin?op=challenge_rounds&challenge=N  {entries_until,
//                                        votes_from, judge_name, judge_handle,
//                                        cover}: its rounds, guest judge and
//                                        cover (supabase/challenge_rounds.sql)
//   POST /api/admin?op=shortlist&challenge=N  {models}: the judges'
//                                        shortlist, up to five in each group
//   POST /api/admin?op=challenge_words&challenge=N  {words: {de: {title,
//                                        brief}, fr, es}}: its title and brief
//                                        in other languages, the pages' in
//                                        each (supabase/challenge_words.sql)
//   GET  /api/admin?op=beta[&status=S][&tests=1]  the beta's applications,
//                                        with what was read of each, and its
//                                        spots (api/_beta.js, supabase/beta.sql)
//   POST /api/admin?op=beta_decide&account=U  {decision: approve | decline,
//                                        note}: decided, recorded with who and
//                                        when; approved, the next spot and its
//                                        month of Pro; and the email
//   POST /api/admin?op=beta_grant        every month still to give, given at
//                                        Admission: what runs once Pro launches
//   GET  /api/admin?op=beta_testers[&tests=1]  every tester, who left and who
//                                        said Not now, each with its month's
//                                        place (supabase/beta_join.sql)
//   GET  /api/admin?op=feedback[&kind=K][&beta=1|0][&status=S][&tests=1]
//                                        the feedback inbox: every report,
//                                        newest first, with what was attached
//                                        and the answers (api/_feedback.js,
//                                        supabase/feedback.sql)
//   GET  /api/admin?op=feedback_file&id=N&file=picture|model  a report's file
//   POST /api/admin?op=feedback_triage&id=N  {status, note}: where it stands
//                                        (new, seen, planned, fixed,
//                                        wont_fix), and a note only the owner
//                                        reads
//   POST /api/admin?op=feedback_reply&id=N  {words}: emailed to its sender
//                                        from BETA_REPLY_TO, and kept with it
//   GET  /api/admin?op=crashes[&tests=1][&limit=N]  the studio's crashes as
//                                        its pages told them, newest first
//                                        (api/_crash.js, supabase/app_crashes.sql)
//   POST /api/admin?op=plan              {themes: [{month: "2026-11", title,
//                                        brief}]}: a year of themes at once, up
//                                        to twelve, each its whole month, told
//                                        to visitors a month before it opens
//                                        (supabase/challenge_year.sql); all or
//                                        none; &tests=1 as for one
//   GET  /api/admin?op=overview[&tests=1]  the console's Overview: what needs
//                                        the owner now and how things stand
//                                        (api/_console.js)
//   GET  /api/admin?op=people[&tests=1]  every account, with its profile,
//                                        models, connectors, beta and plan
//   GET  /api/admin?op=person&account=U  one account whole, with the acts
//                                        of the audit on it
//   GET  /api/admin?op=audit[&before=N][&act=OP][&kind=K&target=T][&q=W][&tests=1]
//                                        every act of the owner's, newest
//                                        first (supabase/console.sql)
//   GET  /api/admin?op=switches          the beta's switch where this is
//                                        open, billing's mode, the mail
//   POST /api/admin?op=beta_switch       {mode: open | off}: the beta's switch
//                                        here (on brickworks.diy the site's,
//                                        on a preview that preview's)
//   POST /api/admin?op=sign_in_switch    {with: google | github, on}: Sign in
//                                        with it here, on only with its keys
//   POST /api/admin?op=beta_waitlist&account=U  {note}: a new application
//                                        on the waitlist, by hand
//   GET  /api/admin?op=plans             the plans and what each includes,
//                                        the customers, comps, revenue by
//                                        month and Admission's events, read
//                                        from Admission (api/_console_plans.js)
//   GET  /api/admin?op=mail[&days=N][&tests=1]  every mail sent, by kind and
//                                        day, with what Resend said of each
//                                        (api/_console_mail.js)
//   GET  /api/admin?op=connector[&account=U][&tests=1]  the Claude
//                                        connector's accounts and
//                                        conversations (api/_console_connector.js)
//   GET  /api/admin?op=site              the releases, the crons' last runs
//                                        and the backend's health
//                                        (api/_console_site.js)
//
// Part C (console3, 2026-11-13; docs/ADMIN.md), the rest of what the owner
// manages:
//   GET  /api/admin?op=switches          as above, with every variable by
//                                        name (here or not, Vercel's
//                                        environments, never a value), the
//                                        settings and the notice
//                                        (api/_console_switches.js)
//   GET  /api/admin?op=data              the catalogue, the library, the
//                                        OMR's finds and the project's
//                                        usage (api/_console_data.js)
//   GET  /api/admin?op=find&q=W          accounts, people, models, lists,
//                                        reports and acts holding W
//                                        (api/_console_people.js)
//   GET  /api/admin?op=challenge_view&challenge=N  one challenge whole: its
//                                        entries by group, what fails its
//                                        rules, what visitors see
//                                        (api/_console_challenges.js)
//   POST /api/admin?op=unbar_model&id=X  a model taken out let back: its
//                                        owner may list it again
//   POST /api/admin?op=notice_set        {words: {en, de?, fr?, es?}, tone}:
//                                        a notice on every page here
//   POST /api/admin?op=notice_clear      the notice taken down
//   POST /api/admin?op=phone_rules       {phone_parts?, phone_start_s?}: the
//                                        numbers a phone is warned by
//                                        (phonetruth, api/_phone.js), here
//   POST /api/admin?op=phone_engine      {on: true | false}: iPhones and
//                                        iPads start the engine without
//                                        threads here, or not (nothreads,
//                                        api/_phone.js)
//   POST /api/admin?op=run_cron&job=J    a safe cron run now, with
//                                        CRON_SECRET, on the server
//   POST /api/admin?op=export&account=U  every row of the account, as JSON
//   POST /api/admin?op=delete_account&account=U  {confirm: its address,
//                                        reason}: deleted at its person's
//                                        request, as they would (api/_erase.js)
//   POST /api/admin?op=sign_out&account=U  every session and Claude of it ended
//
// The social desk (socialdesk, 2026-11-18; api/_social.js, docs/SOCIAL_DESK.md):
//   GET  /api/admin?op=social[&tests=1]  each network, the inbox, every send
//                                        with its results and visits
//   GET  /api/admin?op=social_rules&provider=reddit&community=C  a
//                                        community's rules, and the owner's notes
//   POST /api/admin?op=social_connect    {provider}: where to let the desk in
//   POST /api/admin?op=social_connected  {provider, code, state}: the tokens kept
//   POST /api/admin?op=social_disconnect {provider}: taken back and forgotten
//   POST /api/admin?op=social_sync       what came in and how sent posts do, read
//   POST /api/admin?op=social_mark       {provider, external_id, read} or {all}
//   POST /api/admin?op=social_draft      {id?, provider, kind, community?, parent?,
//                                        title, body, link?}: kept as a draft
//   POST /api/admin?op=social_drop       {id}: a draft thrown away
//   POST /api/admin?op=social_send       {id, hash, at?}: the owner's press of
//                                        Send or Schedule on those exact words
//   POST /api/admin?op=social_unschedule {id}
//   POST /api/admin?op=social_posted     {id, url}: posted by hand, its address
//   POST /api/admin?op=social_notes      {provider, community, notes}
//
// Claude in the console (adminclaude, 2026-11-18; api/_claude.js, docs/ADMIN_CLAUDE.md):
//   GET  /api/admin?op=claude, claude_models  the settings and the key's models
//   POST /api/admin?op=claude_key, claude_check, claude_forget, claude_settings
//   POST /api/admin?op=claude_chat       the answer, streamed; audited by itself
//
// The owner's notifications (ownernotify, 2026-11-18; api/_notify.js,
// docs/OWNER_NOTIFY.md), each for this deployment's pool (&tests=1: the
// checks' own, mailed only to Resend's test inbox):
//   GET  /api/admin?op=notify[&mail=ID]  the settings, what waits, the
//                                        mails sent and their audit; or one
//                                        mail's words
//   POST /api/admin?op=notify_set        {tz?, quiet?, digest_at?, cap?, paused?,
//                                        events?: {name: {on?, when?, threshold?}}}
//   POST /api/admin?op=notify_address    {address}: a code mailed there first;
//                                        empty: back to the account's own
//   POST /api/admin?op=notify_confirm    {code}: the new address's code
//   POST /api/admin?op=notify_test       {event?}: a test mailed now
//   POST /api/admin?op=notify_flush      the cron's run, now (Check now)
//
// Part B (console2, 2026-11-12): those four read, and are not audited, as
// no read is; none of them changes anything anywhere.
//
// The console (2026-11-12, docs/ADMIN.md): every POST above is kept in the
// audit (api/_console.js audited), whatever came of it, before it answers.
//
// Challenges (2026-10-19, supabase/challenges.sql): GET lists them, newest
// first, with their entries, votes and winners (&tests=1: the flows' test
// ones too). A set's rule keeps the set's parts with the challenge, read
// from its inventory (api/_owned.js) as the gallery reads a collection's.
//
// This week's pick (2026-10-19, supabase/discovery.sql): GET says what a
// visitor's gallery shows as the pick now, chosen or worked out, the
// choices still open, and the week's best five with their numbers.
//
// Restored 2026-10-11 with accounts, without the tiers and the design
// budget the first one managed: those belonged to the proxy that spent
// the project's key, which has not come back.

import { noted } from "./_noted.js";
import { AuthError, authConfigured, bearer, isMaster, standingOf, verify } from "./_auth.js";
import { db, reach, reachStorage } from "./_db.js";
import { PAGE_TAGS, forgetPages, modelHash } from "./_directory.js";
import { isLinksAccount } from "./_unlisted.js";
import { heldFromFeaturing, heldSaid } from "./_showcase.js";
import { dayOf, mondayOf, tellMaker } from "./_featured.js";
import { promptAnswer } from "./_prompts.js";
import { BuildRefusal, photoFileForAdmin, photosReported, removePhoto } from "./_builds.js";
import { AvatarRefusal, removeAvatar } from "./_avatars.js";
import { facesOf, pictureAt } from "./_faces.js";
import { readShard, setHolds, shardOf } from "./_owned.js";
import { originOf } from "./_oauth.js";
import { betaDecide, betaGrant, betaQueue, betaSwitchRoute, betaTesters, betaWaitlist } from "./_beta.js";
import { audited, auditRoute, overview, people, person, switches } from "./_console.js";
import { feedbackFile, feedbackInbox, feedbackReply, feedbackTriage } from "./_feedback.js";
import { crashList } from "./_crash.js";
import { forgetSettings } from "./_settings.js";
import { plansRead } from "./_console_plans.js";
import { mailRead } from "./_console_mail.js";
import { connectorRead } from "./_console_connector.js";
import { siteRead, supabaseHealth } from "./_console_site.js";
import { noticeClear, noticeSet, signInSwitch, switchesRead } from "./_console_switches.js";
import { phoneEngineSet, phoneSet } from "./_phone.js";
import { dataRead, runCron, withRunNow } from "./_console_data.js";
import { deleteAccount, exportAccount, findRead, personMore, signOut } from "./_console_people.js";
import { challengeRounds, challengeShortlist, challengeView, challengeWordsAsked, challengeWordsSet } from "./_console_challenges.js";
import { TalkRefusal, talkAct, talkRead } from "./_console_talk.js";
import { FirstRefusal, firstMark, firstsRead } from "./_console_firsts.js";
import { WelcomeRefusal, welcomeSwitch, welcomeWords } from "./_welcome.js";
import { launchNote, launchRead } from "./_console_launch.js";
import { socialConnect, socialConnected, socialDisconnect, socialDraft, socialDrop, socialMark, socialNotes, socialPosted,
  socialRead, socialRules, socialSend, socialSync, socialUnschedule } from "./_social.js";
import { SocialRefusal } from "./_social_reddit.js";
import { analyticsRead } from "./_analytics.js";
import { loopRead } from "./_loop.js";
import { CLAUDE_ACTS, claudeChat, claudeModels, claudeRead } from "./_claude.js";
import { withClaudeMarks } from "./_claude_social.js";
import { notifyAddress, notifyConfirm, notifyFlush, notifyRead, notifySet, notifyTest } from "./_notify.js";
import { announceDrop, announceEdit, announceKeep, announceLimit, announceMailAddress, announceMailMost, announceMailView,
  announcePreview, announceRead, announceSend, announceTest, announceUnschedule, announceWithdraw, testsOf } from "./_announce.js";
import { modelRead, peopleRead, pictureUpload } from "./_mail_desk.js";
import { byTime, compareTimes } from "./_time_order.js";

const ID = /^[A-Za-z0-9]{10}$/;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
// The console's acts that end an account or change how anybody signs in:
// each asks a code of the last five minutes too (stepUp, below).
const STEP_UP = new Set(["delete_account", "sign_in_switch"]);

function project() {
  return (process.env.SUPABASE_URL || "").replace(/\/+$/, "");
}

/// As the service role. Every call here is one.
async function asServer(path) {
  const secret = process.env.SUPABASE_SECRET_KEY;
  if (!secret) throw new AuthError("accounts are not configured here", 503);
  const reply = await reach(`server GET ${path.split("?")[0]}`, 10, `${project()}${path}`, {
    headers: { apikey: secret, authorization: `Bearer ${secret}` },
  });
  if (!reply.ok) throw new AuthError(`the database said ${reply.status}`, 502);
  return reply.json();
}

async function handler(request, response) {
  if (request.method === "OPTIONS") {
    return response
      .status(204)
      .setHeader("Access-Control-Allow-Origin", "*")
      .setHeader("Access-Control-Allow-Headers", "content-type, authorization")
      .setHeader("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
      .end();
  }
  response.setHeader("Access-Control-Allow-Origin", "*");
  // Never cached, anywhere. This is somebody's account list.
  response.setHeader("Cache-Control", "no-store");

  if (!authConfigured()) {
    return response.status(503).json({ error: "accounts are not configured here" });
  }

  let claims;
  try {
    claims = await verify(bearer(request), request);
  } catch (error) {
    const status = error instanceof AuthError ? error.status : 401;
    // The sign-in service out of reach: whose fault, and where it is put
    // right (Supabase refused every request for its spend cap, 2026-11-12).
    // Anybody can read the same from Supabase's own address.
    if (status === 503) {
      const health = await supabaseHealth().catch(() => null);
      if (health && !health.ok) return response.status(503).json({ error: health.fix, health: health.restricted ? "restricted" : "down" });
    }
    return response.status(status).json({ error: error.message });
  }
  if (!isMaster(claims)) {
    // Deliberately the same answer as a route that does not exist. A
    // 403 here would confirm to anyone signed in that there is an admin
    // surface and that they are simply not it.
    return response.status(404).json({ error: "not found" });
  }
  // And only to a sign-in by a code to that address (signin4, F8): this
  // console moves money and data, so never to a session Google, GitHub or
  // orangecheck started, which a provider account taken over could start.
  // Google and GitHub refuse the owner's address (api/_ways.js); this holds
  // a session of theirs made before the address was the owner's, and one
  // orangecheck started, linked or not. Asked of the session as it is now
  // (standingOf), never a held answer, and only a code's opens it: one gone,
  // or that nothing says is a code's, does not (signin6).
  let standing;
  try {
    standing = await standingOf(claims);
  } catch (trouble) {
    console.error(`admin: the sign-in was not read: ${String(trouble?.message || trouble).slice(0, 120)}`);
    return response.status(503).json({ error: "Brickworks could not check your sign-in just now. Try again in a minute." });
  }
  if (!standing.exists) return response.status(401).json({ error: "You were signed out. Sign in again." });
  if (standing.by !== "code") {
    return response.status(403).json({ error: "The console opens only when you sign in with a code we email you. "
      + "Sign out, then sign in with a code.", code_only: true });
  }
  // The owner reads the switches as they are now. An instance keeps a
  // reading a few seconds (api/_settings.js), and the owner's next request
  // may land on another instance than the one that flipped it: the console
  // then drew Open just after Off was pressed (console1, 2026-11-12).
  forgetSettings();
  const op = String(request.query?.op || "");
  const acts = { unlist, bar, unbar, dismiss, untest, uncomment, remove_photo: takePhotoOut,
    // A link made with no account taken down (uxfixW, api/_unlisted.js).
    unlisted_down: unlistedDown,
    remove_avatar: takeAvatarOut, pick, unpick, challenge: setChallenge, end_challenge: endChallenge, plan: planYear,
    // A challenge's rounds, guest judge, cover and shortlist (challengehonours, api/_console_challenges.js).
    challenge_rounds: challengeRounds, shortlist: challengeShortlist, challenge_words: challengeWordsSet,
    beta_decide: betaDecide, beta_grant: betaGrant, beta_waitlist: betaWaitlist, beta_switch: betaSwitchRoute,
    feedback_triage: feedbackTriage, feedback_reply: feedbackReply,
    // A reported list's name and words taken down (lists1, docs/ADMIN.md).
    list_down: takeListDown,
    // Part C (console3).
    unbar_model: unbarModel, notice_set: noticeSet, notice_clear: noticeClear, run_cron: runCron, export: exportAccount,
    delete_account: deleteAccount, sign_out: signOut,
    // The numbers a phone is warned by (phonetruth), and the engine an
    // iPhone or iPad starts (nothreads).
    phone_rules: phoneSet, phone_engine: phoneEngineSet,
    // Sign in with Google and GitHub, each on or off here (signin3, api/_ways.js).
    sign_in_switch: signInSwitch,
    // The social desk (socialdesk, api/_social.js; docs/SOCIAL_DESK.md). Of
    // these, only social_send sends anything anywhere, and only what the
    // owner pressed it on.
    social_connect: socialConnect, social_connected: socialConnected, social_disconnect: socialDisconnect,
    social_sync: socialSync, social_mark: socialMark, social_draft: socialDraft, social_drop: socialDrop,
    social_send: socialSend, social_unschedule: socialUnschedule, social_posted: socialPosted, social_notes: socialNotes,
    // The owner's notifications (ownernotify, api/_notify.js). Only
    // notify_test, notify_address and notify_flush mail anything, and only
    // to the pool's own address.
    notify_set: notifySet, notify_address: notifyAddress, notify_confirm: notifyConfirm, notify_test: notifyTest,
    notify_flush: notifyFlush,
    // Announcements (announce, api/_announce.js): only announce_send sends, and only the words it was pressed on.
    announce_keep: announceKeep, announce_send: announceSend, announce_unschedule: announceUnschedule, announce_edit: announceEdit,
    announce_withdraw: announceWithdraw, announce_drop: announceDrop, announce_limit: announceLimit,
    announce_mail_most: announceMailMost, announce_mail_address: announceMailAddress,
    // The mail desk (mailer1, api/_mail_desk.js): a test to the owner's own address, and a picture kept for a mail.
    announce_test: announceTest, announce_picture: pictureUpload,
    // Talk, the builders' forum (api/_console_talk.js, supabase/talk.sql).
    talk_act: talkAct,
    // The host's desk (hostdesk, api/_console_firsts.js): a first answered elsewhere, marked so.
    first_mark: firstMark,
    // The welcome note (api/_welcome.js): built off; the owner's yes, and their words.
    welcome_switch: welcomeSwitch, welcome_words: welcomeWords,
    // The Launch board (launchboard, api/_console_launch.js): the owner's note or choice on a step.
    launch_note: launchNote, ...CLAUDE_ACTS };
  // Claude's answer streams as it comes, so it writes its own audit row (api/_claude.js).
  if (op === "claude_chat") return claudeChat(request, response, claims);
  // A read with a body too long for an address: the mail desk's preview,
  // asked as the owner types, changes nothing and is not an act to audit.
  if (op === "announce_mail_view") {
    if (request.method !== "POST") return response.status(405).json({ error: "POST ?op=announce_mail_view, with the words" });
    try {
      return await announceMailView(request, response, claims);
    } catch (error) {
      return response.status(error instanceof AuthError ? error.status : 502).json({ error: error.message });
    }
  }
  // An op is one of these tables' own names, never one Object's prototype
  // lends them: ?op=constructor, __proto__ or hasOwnProperty is an op
  // nobody made, answered 404 and never audited as an act (c3review).
  const act = Object.hasOwn(acts, op) ? acts[op] : null;
  // Ending an account, and turning a way to sign in on or off for everyone,
  // pass the one rule (api/_oc.js stepUp, signin7) besides the console's
  // own: a code of the last five minutes, so a session of the owner's left
  // open, or its refresh copied, cannot do either.
  if (request.method === "POST" && act && STEP_UP.has(op)) {
    const { stepUp } = await import("./_oc.js");
    const may = await stepUp(claims);
    if (may.status) {
      return response.status(may.status).json(may.status === 403 ? { error: "Confirm it is you first: sign out, then sign in "
        + "again with a code we email you, and press this within five minutes.", fresh: false } : may.body);
    }
  }
  if (request.method === "POST" && act) {
    return audited(op, act, request, response, claims, (error) => (error instanceof AuthError
      || error instanceof BuildRefusal || error instanceof AvatarRefusal || error instanceof SocialRefusal
      || error instanceof TalkRefusal || error instanceof FirstRefusal || error instanceof WelcomeRefusal ? error.status : 502));
  }
  const tests = String(request.query?.tests || "") === "1";
  const reads = {
    overview: () => overview(request, tests, claims),
    // Everything between today and a full launch (launchboard, api/_console_launch.js).
    launch: () => launchRead(request, tests),
    people: () => people(tests),
    switches: async () => switchesRead(request, await switches(request)),
    plans: () => plansRead(),
    mail: () => mailRead(request, tests),
    connector: () => connectorRead(tests, request.query?.account ? String(request.query.account).toLowerCase() : null),
    site: async () => withRunNow(await siteRead()),
    data: () => dataRead(),
    social: async () => withClaudeMarks(await socialRead(request), tests),
    claude: () => claudeRead(request),
    claude_models: () => claudeModels(request),
    social_rules: () => socialRules(request),
    // How the site and the studio are used (insights, api/_analytics.js).
    analytics: () => analyticsRead(request, tests),
    // The loop, step by step, this range against the one before (api/_loop.js).
    loop: () => loopRead(request, tests),
    notify: () => notifyRead(request, tests),
    announce: () => announceRead(request),
    announce_preview: () => announcePreview(request),
    // The mail desk: people to pick, and a model's card for a block.
    // The announcements' own pool (a preview's is the checks' own, as its announcements are).
    announce_people: () => peopleRead(request, testsOf(request)),
    announce_model: () => modelRead(request),
    find: () => findRead(String(request.query?.q || ""), tests),
    talk: () => talkRead(request, tests),
    // The host's desk: every newcomer's first public act, and whether the owner answered it.
    firsts: () => firstsRead(tests, claims),
    // The links made with no account, newest first (uxfixW, Gallery › Links).
    unlisted: () => import("./_unlisted.js").then((part) => part.unlistedLinks(tests)),
    challenge_view: () => {
      const id = Number(request.query?.challenge);
      if (!Number.isInteger(id) || id < 1) throw new AuthError("name a challenge: ?challenge=<number>", 400);
      return challengeView(id, tests).then((one) => {
        if (!one) throw new AuthError("no such challenge", 404);
        return one;
      });
    },
  };
  const readable = Object.hasOwn(reads, op);
  const routes = ["person", "audit", "beta", "beta_testers", "feedback", "feedback_file", "crashes", "photo"];
  if (op && !act && !readable && !routes.includes(op)) {
    return response.status(404).json({ error: `unknown op ${op.slice(0, 40)}` });
  }
  if (request.method !== "GET") {
    return response.status(405).json({ error: `GET, or POST ?op=${Object.keys(acts).join(", ")}` });
  }
  // An act asked by GET is not done, nor answered with the report.
  if (act && !readable && !routes.includes(op)) return response.status(405).json({ error: `POST ?op=${op}, not GET` });
  if (readable || op === "person" || op === "audit") {
    try {
      if (op === "audit") return await auditRoute(request, response);
      if (op === "person") {
        const one = await person(String(request.query?.account || ""), tests);
        return one ? response.status(200).json({ ...one, ...(await personMore(one.id)) })
          : response.status(404).json({ error: "no such account" });
      }
      const read = await reads[op]();
      return read === null ? response.status(404).json({ error: "no such account" }) : response.status(200).json(read);
    } catch (error) {
      return response.status(error instanceof AuthError ? error.status : 502).json({ error: error.message });
    }
  }
  if (op === "beta" || op === "beta_testers") {
    try {
      return await (op === "beta" ? betaQueue : betaTesters)(request, response);
    } catch (error) {
      return response.status(502).json({ error: error.message });
    }
  }
  if (op === "feedback" || op === "feedback_file") {
    try {
      return await (op === "feedback" ? feedbackInbox : feedbackFile)(request, response);
    } catch (error) {
      return response.status(error instanceof AuthError ? error.status : 502).json({ error: error.message });
    }
  }
  if (op === "crashes") {
    try {
      return await crashList(request, response);
    } catch (error) {
      return response.status(502).json({ error: error.message });
    }
  }
  if (op === "photo") {
    const file = await photoFileForAdmin(String(request.query?.photo || "")).catch(() => null);
    if (!file) return response.status(404).json({ error: "no photo there" });
    response.setHeader("Content-Type", "image/jpeg");
    response.setHeader("X-Content-Type-Options", "nosniff");
    return response.status(200).end(file);
  }

  try {
    return response.status(200).json(await report(String(request.query?.tests || "") === "1"));
  } catch (error) {
    const status = error instanceof AuthError ? error.status : 500;
    return response.status(status).json({ error: error.message });
  }
}

/// The model's file as published, for its fingerprint: null when its
/// files went (taken down by its owner).
async function modelText(id) {
  const secret = process.env.SUPABASE_SECRET_KEY;
  const reply = await reachStorage("storage GET mpd", 20, `${project()}/storage/v1/object/shared-models/${id}.mpd`, {
    headers: { apikey: secret, authorization: `Bearer ${secret}` },
  });
  return reply.ok ? reply.text() : null;
}

/// The file's fingerprint kept, so that the same model published again at
/// another link, by anybody, cannot be listed (api/share.js).
async function barFile(id) {
  const text = await modelText(id);
  if (text === null) return false;
  await db("barred_models?on_conflict=hash", { method: "POST",
    body: { hash: modelHash(text), model: id }, prefer: "resolution=ignore-duplicates" });
  return true;
}

/// What was reported about [where] (a PostgREST filter), settled.
async function settle(where, resolution) {
  await db(`reports?${where}&resolved_at=is.null`, { method: "PATCH",
    body: { resolved_at: new Date().toISOString(), resolution } });
}

/// What was reported about a model itself, settled: not what was reported
/// about a comment on it. Before comments.sql there is no such column, and
/// every report is about the model.
async function settleModel(where, resolution) {
  try {
    await settle(`${where}&comment=is.null`, resolution);
  } catch (trouble) {
    if (!/: 400$/.test(String(trouble?.message || ""))) throw trouble;
    await settle(where, resolution);
  }
}

/// A comment off every page for good: kept, shown to nobody, and what was
/// reported about it settled as taken out.
async function uncomment(request, response) {
  const comment = Number(request.query?.comment);
  if (!Number.isInteger(comment) || comment < 1) {
    return response.status(400).json({ error: "name a comment: ?comment=<number>" });
  }
  const removed = await db("rpc/admin_remove_comment", { method: "POST", body: { comment_id: comment } });
  if (removed !== true) return response.status(404).json({ error: "no such comment" });
  await settle(`comment=eq.${comment}`, "taken_out");
  return response.status(200).json({ comment, removed: true });
}

/// A list a stranger named or described as nobody should read, taken down
/// (lists1): made private, and kept so (taken_down_at; the database refuses
/// it public again, supabase/lists.sql), so its name and words are shown to
/// nobody but its owner, who keeps it and everything in it. What was
/// reported about it is settled.
async function takeListDown(request, response) {
  const id = String(request.query?.id || "");
  if (!ID.test(id)) return response.status(400).json({ error: "name a list: ?id=<ten characters>" });
  const rows = await db(`model_collections?id=eq.${id}`, { method: "PATCH",
    body: { public: false, taken_down_at: new Date().toISOString() }, prefer: "return=representation" });
  if (!Array.isArray(rows) || rows.length === 0) return response.status(404).json({ error: "no list at that id" });
  await settle(`collection=eq.${id}`, "taken_out");
  return response.status(200).json({ id, public: false, taken_down: true });
}

/// The lists [ids] reported, as the owner reads a report of one: its name,
/// its words, whose and whether it is shown; none before lists.sql's
/// columns, or a list gone.
async function listsReported(ids) {
  if (!ids.length) return new Map();
  try {
    const rows = await asServer(`/rest/v1/model_collections?id=in.(${ids.filter((id) => ID.test(id)).join(",")})`
      + "&select=id,name,description,kind,public,owner,taken_down_at");
    return new Map((rows || []).map((row) => [row.id, row]));
  } catch {
    return new Map();
  }
}

/// Out of the gallery, and barred from it: listed false, and a republish
/// with the box ticked refused (api/share.js), at this link or with the
/// same file at any other. The row and its files are untouched, so the
/// link goes on working.
async function unlist(request, response) {
  const id = String(request.query?.id || "");
  if (!ID.test(id)) return response.status(400).json({ error: "name a link: ?id=<ten characters>" });
  const rows = await db(`shared_models?id=eq.${id}`, {
    method: "PATCH", body: { listed: false, listed_at: null, barred: true },
    prefer: "return=representation" });
  if (!Array.isArray(rows) || rows.length === 0) return response.status(404).json({ error: "no model at that link" });
  const file = await barFile(id);
  await settleModel(`model=eq.${id}`, "taken_out");
  // Its page and the gallery's lists as the CDN kept them, gone now: the
  // page is drawn again kept nowhere (api/share.js), the lists without it.
  await forgetPages([PAGE_TAGS.model(id), PAGE_TAGS.gallery]);
  return response.status(200).json({ id, listed: false, barred: true, file_barred: file });
}

/// A link made with no account taken down (?op=unlisted_down&id=X): its
/// model unpublished as its owner's Unpublish does, its page saying it is
/// no longer shared, and the link marked so its browser's next Share makes
/// a new one (api/share.js takeUnlistedDown).
async function unlistedDown(request, response) {
  const id = String(request.query?.id || "");
  if (!ID.test(id)) return response.status(400).json({ error: "name a link: ?id=<ten characters>" });
  const { takeUnlistedDown, Refusal } = await import("./share.js");
  try {
    return response.status(200).json(await takeUnlistedDown(id));
  } catch (trouble) {
    if (trouble instanceof Refusal) return response.status(trouble.status).json({ error: trouble.message });
    throw trouble;
  }
}

/// The account that shares a model, or one named, out of the gallery: none
/// of its models listed or listable, its profile not shown, and the files
/// of what it had listed barred too, so a new account cannot list them.
async function bar(request, response) {
  const id = String(request.query?.id || "");
  let account = String(request.query?.account || "");
  if (ID.test(id)) {
    const rows = await db(`shared_models?id=eq.${id}&select=owner`);
    if (!rows.length) return response.status(404).json({ error: "no model at that link" });
    account = rows[0].owner;
  }
  if (!UUID.test(account)) return response.status(400).json({ error: "name a model (?id=) or an account (?account=)" });
  const reason = String(request.body?.reason || "").slice(0, 200) || null;
  await db("barred_accounts?on_conflict=account", { method: "POST", body: { account, reason },
    prefer: "resolution=ignore-duplicates" });
  const listed = await db(`shared_models?owner=eq.${account}&listed=is.true&select=id&limit=500`);
  let files = 0;
  for (const model of listed) if (await barFile(model.id)) files += 1;
  await db(`shared_models?owner=eq.${account}&listed=is.true`, { method: "PATCH",
    body: { listed: false, listed_at: null, barred: true } });
  const models = (await db(`shared_models?owner=eq.${account}&select=id`)).map((m) => m.id);
  for (let at = 0; at < models.length; at += 100) {
    await settleModel(`model=in.(${models.slice(at, at + 100).join(",")})`, "account_barred");
  }
  const person = await db(`people?account=eq.${account}&select=handle`);
  if (person.length) await settle(`handle=eq.${person[0].handle}`, "account_barred");
  // Everything of the account's the CDN kept (its models' pages, its
  // profile), and the lists and Talk pages it was on, gone now.
  await forgetPages([PAGE_TAGS.account(account), PAGE_TAGS.gallery, PAGE_TAGS.talk]);
  return response.status(200).json({ account, barred: true, unlisted: listed.length, files_barred: files });
}

/// An account let back: it may list again. What it had listed stays out
/// (each model still barred); the owner of this page lists them again by
/// hand if they should be.
async function unbar(request, response) {
  const account = String(request.query?.account || "");
  if (!UUID.test(account)) return response.status(400).json({ error: "name an account: ?account=<id>" });
  await db(`barred_accounts?account=eq.${account}`, { method: "DELETE" });
  return response.status(200).json({ account, barred: false });
}

/// A model taken out let back (console3): its owner may list it again, and
/// its file is no longer refused at another link. Not listed again here: its
/// owner lists it, if its account is not taken out too.
async function unbarModel(request, response) {
  const id = String(request.query?.id || "");
  if (!ID.test(id)) return response.status(400).json({ error: "name a link: ?id=<ten characters>" });
  const rows = await db(`shared_models?id=eq.${id}`, { method: "PATCH", body: { barred: false },
    prefer: "return=representation" });
  if (!Array.isArray(rows) || rows.length === 0) return response.status(404).json({ error: "no model at that link" });
  await db(`barred_models?model=eq.${id}`, { method: "DELETE" });
  await forgetPages([PAGE_TAGS.model(id)]);
  const out = await db(`barred_accounts?account=eq.${rows[0].owner}&select=account`);
  return response.status(200).json({ id, barred: false, account_out: out.length > 0 });
}

async function dismiss(request, response) {
  const report = Number(request.query?.report);
  if (!Number.isInteger(report) || report < 1) return response.status(400).json({ error: "name a report: ?report=<number>" });
  await db(`reports?id=eq.${report}&resolved_at=is.null`, { method: "PATCH",
    body: { resolved_at: new Date().toISOString(), resolution: "dismissed" } });
  return response.status(200).json({ report, resolution: "dismissed" });
}

/// A Tested mark cleared: the app said it passed, and the site's owner says
/// it should not be shown. Kept, with when and why, so it is not shown
/// again; the model's next version is tested afresh.
async function untest(request, response) {
  const id = String(request.query?.id || "");
  if (!ID.test(id)) return response.status(400).json({ error: "name a link: ?id=<ten characters>" });
  let n = Number(request.query?.v || 0);
  if (!n) {
    const newest = await db(`share_versions?model=eq.${id}&select=n&order=n.desc&limit=1`);
    n = newest[0]?.n ?? 0;
  }
  if (!Number.isInteger(n) || n < 1) return response.status(404).json({ error: "no version of that model" });
  const why = String(request.query?.why || "").replace(/[\u0000-\u001f\u007f]+/g, " ").trim().slice(0, 280)
    || "Cleared by Brickworks";
  const rows = await db(`share_tests?model=eq.${id}&n=eq.${n}`, { method: "PATCH",
    body: { cleared_at: new Date().toISOString(), cleared_why: why }, prefer: "return=representation" });
  if (!Array.isArray(rows) || rows.length === 0) return response.status(404).json({ error: "that version is not tested" });
  return response.status(200).json({ id, version: n, cleared: true, why });
}

/// A photo of a build taken out (supabase/builds.sql): not shown anywhere
/// again, its file deleted from storage — that photo's file and no other —
/// and what was reported about it settled.
async function takePhotoOut(request, response) {
  const photo = String(request.query?.photo || "");
  if (!ID.test(photo)) return response.status(400).json({ error: "name a photo: ?photo=<ten characters>" });
  const why = String(request.query?.why || request.body?.why || "").replace(/[\u0000-\u001f\u007f]+/g, " ")
    .trim().slice(0, 200) || "Taken out by Brickworks";
  return response.status(200).json(await removePhoto(photo, why));
}

/// The picture a profile shows as its avatar taken out (supabase/avatars.sql):
/// its file deleted, the row kept to say so, the avatar made from the
/// handle shown again, and what was reported about the profile settled.
async function takeAvatarOut(request, response) {
  const handle = String(request.query?.handle || "").toLowerCase();
  if (!/^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$/.test(handle)) return response.status(400).json({ error: "name a profile: ?handle=<handle>" });
  const person = (await db(`people?handle=eq.${handle}&select=account`))[0];
  if (!person) return response.status(404).json({ error: "nobody has that handle" });
  const why = String(request.query?.why || request.body?.why || "").replace(/[\u0000-\u001f\u007f]+/g, " ")
    .trim().slice(0, 200) || "Taken out by Brickworks";
  return response.status(200).json({ handle, ...(await removeAvatar(person.account, why)) });
}

/// Model X this week's pick for N days, in place of the one worked out
/// (supabase/discovery.sql gallery_choose_pick): refused for a model the
/// gallery does not show, and for one of the house's own builds with no PASS
/// FEATURED line in the showcase gate (api/_showcase.js; gatefix, 2026-11-30).
async function pick(request, response) {
  const id = String(request.query?.id || "");
  if (!ID.test(id)) return response.status(400).json({ error: "name a link: ?id=<ten characters>" });
  const days = request.query?.days === undefined ? 7 : Number(request.query.days);
  if (!Number.isInteger(days) || days < 1 || days > 31) {
    return response.status(400).json({ error: "a pick is for 1 to 31 days: ?days=<number>" });
  }
  if ((await heldFromFeaturing(db)).has(id)) {
    return response.status(422).json({ error: heldSaid(id) });
  }
  // Two sentences why (oneroom, supabase/pick_notes.sql): checked before
  // anything is chosen, so a note too long chooses nothing.
  const note = pickNote(request.body?.note ?? request.query?.note);
  if (note === false) return response.status(400).json({ error: `A pick's note is at most ${PICK_NOTE_MOST} characters: two sentences why.` });
  const made = await db("rpc/gallery_choose_pick", { method: "POST", body: { model_id: id, days } });
  if (made?.refused) {
    return response.status(422).json({ error: "Only a model in the gallery can be the pick: this one is not listed, "
      + "or was taken out." });
  }
  const told = note ? await notePick(made.pick, id, note) : null;
  // Its maker told in their bell, once (api/_featured.js tellMaker): never
  // the house's own, nor a test model; the pick stands whatever it says.
  const maker = await tellMaker(db, "pick", id, mondayOf(dayOf()));
  return response.status(200).json({ pick: made.pick, id: made.model, chosen_at: made.chosen_at, until: made.until,
    maker_told: maker.made, ...(told ? told : {}) });
}

/// The most a pick's note says (supabase/pick_notes.sql's check).
export const PICK_NOTE_MOST = 400;

/// A pick's note as given: its words on one line, or "" for none, or false
/// when it says more than PICK_NOTE_MOST. Pure.
export function pickNote(given) {
  const words = String(given ?? "").replace(/[\u0000-\u001f\u007f]+/g, " ").replace(/\s+/g, " ").trim();
  return words.length > PICK_NOTE_MOST ? false : words;
}

/// The note on the pick the owner just chose ([pick], model [id]) kept
/// (gallery_pick_note_set), and its maker's note drafted under
/// Announcements to them alone, no email, for the owner's press, as every
/// announcement is: {note, told: {announcement, handle} | null}, or
/// {note_error} when pick_notes.sql is not applied (the pick stands).
async function notePick(pick, id, note) {
  try {
    await db("rpc/gallery_pick_note_set", { method: "POST", body: { p_pick: pick, p_note: note } });
  } catch (trouble) {
    return { note_error: /: 404$/.test(String(trouble?.message || "")) ? "The note is kept once supabase/pick_notes.sql is applied."
      : "The note was not kept just now: the pick stands." };
  }
  const shown = await db("rpc/gallery_pick", { method: "POST", body: { tests: true } }).catch(() => null);
  const handle = shown?.card?.id === id ? String(shown.card.by?.handle || "") : "";
  if (!handle) return { note, told: null };
  const name = String(shown.card.name || "your model").slice(0, 120);
  const said = await db("rpc/announce_keep", { method: "POST", body: { p_id: null, p_test: false,
    p_title: `${name} is this week's pick`.slice(0, 120), p_body: note, p_link: `/m/${id}`,
    p_audience: { kind: "person", handle }, p_email: false, p_by: "the week's pick", p_scope: null } }).catch(() => null);
  return { note, told: said?.announcement?.id ? { announcement: said.announcement.id, handle } : null };
}

/// Choice N ended: the pick is the one worked out again, unless another
/// choice is still open.
async function unpick(request, response) {
  const choice = Number(request.query?.pick);
  if (!Number.isInteger(choice) || choice < 1) return response.status(400).json({ error: "name a choice: ?pick=<number>" });
  const ended = await db("rpc/gallery_end_pick", { method: "POST", body: { pick: choice } });
  if (ended !== true) return response.status(404).json({ error: "no open choice by that number" });
  return response.status(200).json({ pick: choice, ended: true });
}

// ---------------------------------------------------------------------------
// The monthly challenge (supabase/challenges.sql).

const DATE = /^\d{4}-\d{2}-\d{2}$/;
const line = (given, limit) => String(given ?? "").replace(/[\u0000-\u001f\u007f]+/g, " ").replace(/\s+/g, " ").trim()
  .slice(0, limit).trim();

/// The challenges, the ones not yet ended first (open, then upcoming by
/// their first day), then the ended ones, the one that ended last first, at most 24
/// (supabase/challenge_list_order.sql); null before challenges.sql.
async function challengesListed(tests) {
  try {
    return (await db("rpc/challenge_list", { method: "POST", body: { tests } })) || [];
  } catch (trouble) {
    if (/: 404$/.test(String(trouble?.message || ""))) return null;
    throw trouble;
  }
}

/// Whether a year of themes can be set: supabase/challenge_year.sql applied.
async function yearReady() {
  try {
    await db("rpc/challenge_next", { method: "POST", body: { tests: false } });
    return true;
  } catch (trouble) {
    if (/: 404$/.test(String(trouble?.message || ""))) return false;
    throw trouble;
  }
}

/// A brief as the owner typed it: its lines kept, at most 600 characters.
const briefOf = (given) => String(given ?? "").replace(/\r\n?/g, "\n").replace(/[\u0000-\u0008\u000b-\u001f\u007f]+/g, " ")
  .replace(/\n{3,}/g, "\n\n").trim().slice(0, 600).trim();

/// What the owner's form says, checked, before the database checks it again.
function challengeAsked(given) {
  const title = line(given.title, 80);
  const brief = briefOf(given.brief);
  if (!title) return { error: "Give it a title." };
  if (!brief) return { error: "Give it a brief: a line or two of what to build." };
  const starts = String(given.starts_on || "");
  const ends = String(given.ends_on || "");
  if (!DATE.test(starts) || !DATE.test(ends) || Number.isNaN(Date.parse(starts)) || Number.isNaN(Date.parse(ends))) {
    return { error: "Give the first and the last day." };
  }
  const days = (Date.parse(ends) - Date.parse(starts)) / 864e5;
  if (days < 0) return { error: "The last day comes after the first." };
  if (days > 62) return { error: "A challenge runs at most 63 days." };
  let most = null;
  if (given.most_parts !== undefined && given.most_parts !== null && given.most_parts !== "") {
    most = Number(given.most_parts);
    if (!Number.isInteger(most) || most < 1 || most > 200000) return { error: "At most how many parts: a whole number from 1." };
  }
  let set = null;
  if (given.set_number !== undefined && given.set_number !== null && String(given.set_number).trim() !== "") {
    set = String(given.set_number).trim().toLowerCase();
    if (!/-\d+$/.test(set)) set = `${set}-1`;
    if (!/^[0-9a-z][0-9a-z.-]{0,30}$/.test(set)) return { error: "A set is its number, as 6080 or 6080-1." };
  }
  return { title, brief, starts_on: starts, ends_on: ends, most_parts: most, set_number: set, tested: given.tested === true };
}

const CHALLENGE_REFUSED = {
  past: "It would end before today.",
  set_empty: "That set's inventory has no parts in it.",
};

/// The weekly quick builds (supabase/challenge_prompts.sql prompt_list),
/// beside the month's; null before that file.
/// The quick build open now among [prompts] (promptsListed') and its
/// people's entries, newest first, each {id, name, picture, by}, for the
/// week's pick's form to choose from in one press (uxaudit13 #10: a pasted
/// link only); null with none open, or before challenge_prompts.sql.
async function weekEntries(prompts, tests) {
  const open = (prompts || []).find((one) => one?.state === "open" && Boolean(one.test) === tests);
  if (!open) return null;
  const shown = await promptAnswer("", Number(open.id), tests);
  if (!shown) return null;
  return { id: shown.id, title: shown.title, ends_on: shown.ends_on,
    entries: shown.entries.filter((one) => !one.example).map((one) => ({ id: one.id, name: one.name,
      picture: one.thumb || one.image || null, by: one.by ? { name: one.by.name, handle: one.by.handle } : null })) };
}

async function promptsListed(tests) {
  try {
    return (await db("rpc/prompt_list", { method: "POST", body: { tests } })) || [];
  } catch (trouble) {
    if (/: 404$/.test(String(trouble?.message || ""))) return null;
    throw trouble;
  }
}

const PROMPT_REFUSED = {
  past: "It would end before today.",
  days: "A quick build runs a week, two at most, and ends after it starts.",
  no_template: "There is no published model at that link to be its template.",
};

/// A weekly quick build set (the form's kind): a title, a brief, its days
/// (a week from the first unless said) and a template, a published model's
/// link, or none for the house's 8x8 plate, published within the hour
/// (api/_prompts.js). Refused, in words, for one sharing a day with another.
async function setPrompt(request, response, given) {
  // Its words as typed, a zero-width or odd space made a plain one, and
  // refused when too long rather than cut.
  const plain = (words) => String(words ?? "").normalize("NFKC")
    .replace(/[\u00ad\u061c\u180e\u200b-\u200f\u2028-\u202f\u2060-\u206f\ufeff]+/g, " ");
  const title = line(plain(given.title), 1000);
  const brief = plain(given.brief).replace(/\r\n?/g, "\n").replace(/[\u0000-\u0008\u000b-\u001f\u007f]+/g, " ")
    .replace(/[ \t]+/g, " ").replace(/\n{3,}/g, "\n\n").trim();
  if (!title) return response.status(400).json({ error: "Give it a title." });
  if (title.length > 80) return response.status(400).json({ error: `A title is at most 80 characters: this is ${title.length}.` });
  // Its words in other languages, given with it (supabase/challenge_words.sql).
  const worded = challengeWordsAsked(given.words);
  if (worded.error) return response.status(400).json({ error: worded.error });
  if (!brief) return response.status(400).json({ error: "Give it a brief: a line or two of what to build." });
  if (brief.length > 600) return response.status(400).json({ error: `A brief is at most 600 characters: this is ${brief.length}.` });
  const starts = String(given.starts_on || "");
  const ends = given.ends_on ? String(given.ends_on) : null;
  if (!DATE.test(starts) || Number.isNaN(Date.parse(starts)) || (ends && (!DATE.test(ends) || Number.isNaN(Date.parse(ends))))) {
    return response.status(400).json({ error: "Give the first day, and the last if not a week on." });
  }
  const template = given.template ? String(given.template).trim().replace(/^.*\/m\/([A-Za-z0-9]{10}).*$/, "$1") : null;
  if (template && !ID.test(template)) return response.status(400).json({ error: "The template is a model's link, as brickworks.diy/m/AbCdEfGhIj." });
  const tests = String(request.query?.tests || "") === "1";
  let made;
  try {
    made = await db("rpc/prompt_set", { method: "POST", body: { title, brief, starts_on: starts, ends_on: ends, template,
      seed: null, test: tests } });
  } catch (trouble) {
    if (/: 404$/.test(String(trouble?.message || ""))) {
      return response.status(503).json({ error: "Quick builds are not open yet: supabase/challenge_prompts.sql is not applied." });
    }
    throw trouble;
  }
  if (made?.refused === "overlap") {
    return response.status(409).json({ error: `One a week: “${made.with?.title}” has a day of these. End it first, or `
      + "choose other days." });
  }
  if (made?.refused) return response.status(422).json({ error: PROMPT_REFUSED[made.refused] || "That was refused." });
  const words = await wordsKept(made.challenge, worded.words);
  return response.status(200).json({ challenge: made.challenge, kind: "prompt", starts_on: made.starts_on,
    ends_on: made.ends_on, template: template || null, test: tests, ...(words ? { words } : {}) });
}

/// Challenge [id]'s [words] in other languages kept (challenge_words_set),
/// once it is set: "kept", "refused", "not_open" before
/// supabase/challenge_words.sql (the challenge stands), "failed"; null for none given.
async function wordsKept(id, words) {
  if (!id || !Object.keys(words || {}).length) return null;
  return db("rpc/challenge_words_set", { method: "POST", body: { challenge_id: id, words } })
    .then((said) => (said?.set ? "kept" : "refused"), (trouble) => (/: 404$/.test(String(trouble?.message || "")) ? "not_open" : "failed"));
}

/// A challenge set: refused, in words, for one sharing a day with another.
/// A weekly quick build when the form's kind says so (setPrompt).
async function setChallenge(request, response) {
  const given = request.body && typeof request.body === "object" ? request.body : {};
  if (given.kind === "prompt") return setPrompt(request, response, given);
  const asked = challengeAsked(given);
  if (asked.error) return response.status(400).json({ error: asked.error });
  // Its words in other languages, given with it (supabase/challenge_words.sql).
  const worded = challengeWordsAsked(given.words);
  if (worded.error) return response.status(400).json({ error: worded.error });
  let setName = null;
  let setParts = null;
  if (asked.set_number) {
    const shard = await readShard(shardOf(asked.set_number), originOf(request));
    const record = shard?.sets?.[asked.set_number];
    if (!record) {
      return response.status(422).json({ error: `No inventory here knows set ${asked.set_number}: check its number.` });
    }
    setName = String(record.n || asked.set_number).slice(0, 200);
    // Its spares too: they come in the box. Counted as every set's box is
    // (api/_owned.js setHolds).
    setParts = setHolds(record, { spares: true });
  }
  const tests = String(request.query?.tests || "") === "1";
  let made;
  try {
    made = await db("rpc/challenge_set", { method: "POST", body: { title: asked.title, brief: asked.brief,
      starts_on: asked.starts_on, ends_on: asked.ends_on, most_parts: asked.most_parts, set_number: asked.set_number,
      set_name: setName, set_parts: setParts, tested: asked.tested, test: tests } });
  } catch (trouble) {
    if (/: 404$/.test(String(trouble?.message || ""))) {
      return response.status(503).json({ error: "Challenges are not open yet: supabase/challenges.sql is not applied." });
    }
    throw trouble;
  }
  if (made?.refused === "overlap") {
    return response.status(409).json({ error: `One at a time: “${made.with?.title}” has a day of these. End it first, or `
      + "choose other days." });
  }
  if (made?.refused) return response.status(422).json({ error: CHALLENGE_REFUSED[made.refused] || "That was refused." });
  // Its words in other languages, once it is there; before that file the
  // challenge stands, and the answer says they were not kept.
  const words = await wordsKept(made.challenge, worded.words);
  return response.status(200).json({ challenge: made.challenge, starts_on: made.starts_on, ends_on: made.ends_on,
    set: setName ? { number: asked.set_number, name: setName, lots: setParts.length } : null, test: tests,
    ...(words ? { words } : {}) });
}

const MONTH = /^(\d{4})-(\d{2})$/;
const MONTH_SAID = new Intl.DateTimeFormat("en-GB", { month: "long", year: "numeric", timeZone: "UTC" });

/// A year of themes, each its whole month and told a month before it opens:
/// refused whole, in words that name the month.
async function planYear(request, response) {
  const given = request.body && typeof request.body === "object" ? request.body : {};
  const asked = Array.isArray(given.themes) ? given.themes : [];
  if (!asked.length) return response.status(400).json({ error: "Give at least one month a theme." });
  if (asked.length > 12) return response.status(400).json({ error: "A year is twelve themes at most." });
  const themes = [];
  for (const one of asked) {
    const [, year, month] = MONTH.exec(String(one?.month || "")) || [];
    if (!year || Number(month) < 1 || Number(month) > 12) {
      return response.status(400).json({ error: "Each theme names its month, as 2026-11." });
    }
    const said = MONTH_SAID.format(Date.UTC(Number(year), Number(month) - 1, 1));
    const title = line(one.title, 80);
    const brief = briefOf(one.brief);
    if (!title || !brief) return response.status(400).json({ error: `${said}: give it a title and a brief.` });
    const last = new Date(Date.UTC(Number(year), Number(month), 0)).toISOString().slice(0, 10);
    themes.push({ said, title, brief, starts_on: `${year}-${month}-01`, ends_on: last });
  }
  const tests = String(request.query?.tests || "") === "1";
  let made;
  try {
    made = await db("rpc/challenge_plan", { method: "POST", body: { lead_days: 31, test: tests,
      themes: themes.map(({ title, brief, starts_on: starts, ends_on: ends }) => ({ title, brief, starts_on: starts, ends_on: ends })) } });
  } catch (trouble) {
    if (/: 404$/.test(String(trouble?.message || ""))) {
      return response.status(503).json({ error: "A year of themes is not open yet: supabase/challenge_year.sql is not applied." });
    }
    throw trouble;
  }
  if (made?.refused) {
    const month = themes[Number(made.at)]?.said || "A month";
    const words = { none: "Give at least one month a theme.",
      words: `${month}: a title of up to 80 characters and a brief of up to 600.`,
      past: `${month} has ended already.`,
      overlap: made.with ? `${month} shares days with “${made.with.title}”: end it first, or leave ${month} out.`
        : `Two themes share ${month}.` }[made.refused] || "That was refused.";
    return response.status(made.refused === "overlap" ? 409 : 422).json({ error: words, refused: made.refused });
  }
  return response.status(200).json({ planned: made.planned || [], test: tests });
}

/// Challenge N ended now: its winners are counted the next time it is shown.
async function endChallenge(request, response) {
  const id = Number(request.query?.challenge);
  if (!Number.isInteger(id) || id < 1) return response.status(400).json({ error: "name a challenge: ?challenge=<number>" });
  const ended = await db("rpc/challenge_end", { method: "POST", body: { challenge_id: id } });
  if (ended !== true) return response.status(404).json({ error: "no challenge by that number that has not ended" });
  return response.status(200).json({ challenge: id, ended: true });
}

/// This week's pick as a visitor's gallery shows it, the owner's choices
/// still open, and the week's best five; none of it before
/// supabase/discovery.sql. A model of the house's the showcase gate holds
/// from being put first carries [held], why in words (api/_showcase.js).
async function picks() {
  try {
    const [now, choices, week, held] = await Promise.all([
      db("rpc/gallery_pick", { method: "POST", body: { tests: false } }),
      db("rpc/gallery_choices", { method: "POST", body: {} }),
      db("rpc/gallery_week", { method: "POST", body: { tests: false, size: 5 } }),
      // Unread, the panel still opens: Make it the pick asks again, and refuses (pick).
      heldFromFeaturing(db).catch(() => new Set()),
    ]);
    const heldOf = (id) => (held.has(id) ? { held: heldSaid(id) } : {});
    const card = (one) => (one ? { id: one.id, name: one.name, parts: one.parts, builds: one.builds,
      remixes: one.remixes, tested: one.tested === true, ...heldOf(one.id) } : null);
    return {
      now: now && now.card ? { pick: now.pick ?? null, chosen: now.chosen === true, until: now.until ?? null,
        week: now.week, model: card(now.card) } : null,
      choices: (choices || []).map((one) => ({ ...one, ...heldOf(one.model) })),
      week: (week || []).map((one) => ({ week: one.week, model: card(one.card) })),
    };
  } catch (trouble) {
    if (/: 404$/.test(String(trouble?.message || ""))) return null;
    throw trouble;
  }
}

/// Every Tested mark showing, newest first, with its model's name; none
/// while supabase/tested.sql is not applied.
async function marks() {
  try {
    const rows = await db("share_tests?passed=is.true&cleared_at=is.null&select=model,n,at,app,parts,steps"
      + "&order=at.desc&limit=200");
    const ids = [...new Set(rows.map((row) => row.model))];
    const names = ids.length ? await db(`shared_models?id=in.(${ids.join(",")})&select=id,name,published`) : [];
    const named = new Map(names.map((one) => [one.id, one]));
    return rows.filter((row) => named.get(row.model)?.published)
      .map((row) => ({ ...row, name: named.get(row.model)?.name ?? null }));
  } catch {
    return [];
  }
}

/// The comments to show: the newest, and those reported, as
/// admin_comments gives them. None before comments.sql.
async function commentsShown(reported) {
  try {
    const [newest, named] = await Promise.all([
      db("rpc/admin_comments", { method: "POST", body: { wanted: null } }),
      reported.length ? db("rpc/admin_comments", { method: "POST", body: { wanted: reported } }) : [],
    ]);
    const all = new Map();
    for (const one of [...(named || []), ...(newest || [])]) all.set(one.id, one);
    return [...all.values()].sort(byTime("at", { newest: true }));
  } catch (trouble) {
    if (/: 404$/.test(String(trouble?.message || ""))) return [];
    throw trouble;
  }
}

// Oldest first (console3): Moderation's one queue is worked from its oldest.
const REPORTS = "/rest/v1/reports?resolved_at=is.null&select=id,model,handle,collection,reason,note,contact,at,"
  + "shared_models(name,owner,listed,published)&order=at.asc&limit=300";

async function report(tests = false) {
  const [listed, tabs, gallery, reports, barred, tested, pickNow, challenges, year] = await Promise.all([
    asServer("/auth/v1/admin/users?page=1&per_page=1000"),
    asServer("/rest/v1/relay_tabs?select=owner,seen_at,open&owner=not.is.null"),
    // What strangers can see in /gallery right now, and whose it is.
    asServer("/rest/v1/shared_models?listed=is.true&published=is.true"
      + "&select=id,owner,name,author,parts,listed_at&order=listed_at.desc&limit=500"),
    // What visitors said should not be there, still to act on; which
    // comment, once comments.sql has the column.
    asServer(REPORTS.replace("contact,at,", "contact,at,comment,")).catch(() => asServer(REPORTS)),
    asServer("/rest/v1/barred_accounts?select=account,at,reason&order=at.desc&limit=200"),
    marks(),
    picks(),
    challengesListed(tests),
    yearReady(),
  ]);
  const prompts = await promptsListed(tests);
  const quickBuild = await weekEntries(prompts, tests).catch(() => null);
  // The models taken out one by one (console3), each with since when its
  // file has been refused, for Moderation's Taken out and its Let back in.
  const barredModels = await asServer(`/rest/v1/shared_models?barred=is.true&select=id,name,owner,created_at&order=created_at.desc`
    + `&limit=200${tests ? "&test=is.true" : "&test=is.false"}`).catch(() => asServer("/rest/v1/shared_models?barred=is.true"
    + "&select=id,name,owner,created_at&order=created_at.desc&limit=200")).catch(() => []);
  const barredAt = barredModels.length ? await asServer(`/rest/v1/barred_models?model=in.(${barredModels.map((m) => m.id)
    .filter((id) => ID.test(id)).join(",")})&select=model,at`).catch(() => []) : [];
  const since = new Map(barredAt.map((one) => [one.model, one.at]));
  // Every person's account; never the one holding the links made with no
  // account (api/_unlisted.js), which is nobody: its links are under Gallery › Links.
  const users = (listed.users || []).filter((user) => !isLinksAccount(user));
  const emails = new Map(users.map((user) => [user.id, user.email || null]));
  const comments = await commentsShown([...new Set(reports.map((one) => one.comment).filter(Boolean))]);
  const commentsById = new Map(comments.map((one) => [one.id, one]));
  // Which reports are about a photo of a build, and that photo.
  const photos = await photosReported(reports.map((one) => one.id)).catch(() => new Map());
  // The picture each reported profile shows as its avatar, if one of its own.
  const faces = await facesOf(reports.map((one) => one.handle).filter(Boolean));
  // Each reported list as it is (lists1).
  const listsAbout = await listsReported([...new Set(reports.map((one) => one.collection).filter(Boolean))]);

  // Whose connectors, and when each was last heard from.
  const connectors = new Map();
  for (const tab of tabs) {
    const mine = connectors.get(tab.owner) || { count: 0, seen: null };
    mine.count += 1;
    if (!mine.seen || compareTimes(tab.seen_at, mine.seen) > 0) mine.seen = tab.seen_at;
    connectors.set(tab.owner, mine);
  }

  const week = Date.now() - 7 * 24 * 3600 * 1000;
  const people = users
    .map((user) => ({
      id: user.id,
      email: user.email || null,
      joined: user.created_at || null,
      last_sign_in: user.last_sign_in_at || null,
      connectors: connectors.get(user.id)?.count || 0,
      connector_seen: connectors.get(user.id)?.seen || null,
    }))
    .sort(byTime("last_sign_in", { newest: true }));

  return {
    accounts: people.length,
    signed_in_this_week: people.filter((p) => p.last_sign_in && Date.parse(p.last_sign_in) > week).length,
    connectors: tabs.length,
    // Asked of the configuration, not of the last send: each function is
    // its own instance, and what api/otp.js saw last is not visible here.
    email: {
      sender: process.env.EMAIL_FROM || "Brickworks <noreply@brickworks.diy>",
      // Only ever set while the proper domain waits on its DNS records,
      // so its presence is the signal that codes go out under another
      // product's name.
      borrowing: process.env.EMAIL_FROM_FALLBACK || null,
    },
    people,
    gallery: gallery.map((model) => ({
      id: model.id, name: model.name, author: model.author, parts: model.parts,
      listed_at: model.listed_at, email: emails.get(model.owner) || null,
    })),
    // Each open report with what it is about; the reporter is never named.
    reports: reports.map((report) => ({
      kind: reportKind(report, photos.has(report.id)),
      id: report.id, model: report.model, handle: report.handle, collection: report.collection,
      reason: report.reason, note: report.note, contact: report.contact, at: report.at,
      name: report.shared_models?.name ?? null, listed: report.shared_models?.listed ?? null,
      email: report.shared_models ? emails.get(report.shared_models.owner) || null : null,
      comment: report.comment ? commentOf(commentsById.get(report.comment), emails) ?? { id: report.comment } : null,
      photo: photos.has(report.id) ? (({ id, words, at, hidden_at: hidden, removed_at: removed, account }) => ({
        id, words, at, hidden: Boolean(hidden), removed: Boolean(removed), email: emails.get(account) || null,
      }))(photos.get(report.id)) : null,
      picture: report.handle && faces.has(report.handle) ? pictureAt(faces.get(report.handle)) : null,
      list: report.collection && listsAbout.has(report.collection) ? (({ name, description, kind, public: shown, owner, taken_down_at: down }) => ({
        name, description, wishlist: kind === "want", public: Boolean(shown), down: Boolean(down), email: emails.get(owner) || null,
      }))(listsAbout.get(report.collection)) : null,
    })),
    // The newest comments and the reported ones, newest first; who wrote
    // each, for the owner of this page alone.
    comments: comments.map((one) => commentOf(one, emails)),
    barred: barred.map((one) => ({ account: one.account, at: one.at, reason: one.reason,
      email: emails.get(one.account) || null })),
    barred_models: barredModels.map((one) => ({ id: one.id, name: one.name, at: since.get(one.id) ?? null,
      email: emails.get(one.owner) || null, account: one.owner })),
    tested,
    // This week's pick (supabase/discovery.sql); null before it.
    picks: pickNow,
    // The monthly challenges (supabase/challenges.sql); null before it.
    challenges,
    prompts,
    // The quick build open now and its people's entries, for the week's pick (weekEntries).
    week: quickBuild,
    // Whether a year of themes can be set (supabase/challenge_year.sql).
    year,
  };
}

/// What a report is about, as Moderation's queue sorts its acts (console3):
/// model, comment, photo, profile, list, or a takedown request from /takedown
/// (a copyright notice, signed, or a counter-notice). A new kind is a word
/// here and an entry in web/admin-moderation.js KINDS.
export function reportKind(report, isPhoto = false) {
  const note = String(report.note || "");
  if (report.comment) return "comment";
  if (isPhoto) return "photo";
  if (/^Counter-notice\b/.test(note)) return "counter_notice";
  if (report.reason === "copied" && /\bSigned:/.test(note)) return "takedown";
  if (report.handle) return "profile";
  if (report.collection) return "list";
  return "model";
}

function commentOf(one, emails) {
  if (!one) return null;
  return { id: one.id, model: one.model, name: one.name, version: one.version, step: one.step ?? null,
    body: one.body, at: one.at, edited_at: one.edited_at ?? null, hidden: Boolean(one.hidden_at),
    removed: Boolean(one.removed_at), removed_by: one.removed_by ?? null, handle: one.handle ?? null,
    email: emails.get(one.author) || null };
}

// Each 5xx kept for the owner's server-errors notification (api/_noted.js).
export default noted("admin", handler);
