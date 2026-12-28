// The deployment's functions on this machine, for proving them without a
// deploy: /api/<name> runs api/<name>.js.
//
//   set -a; . ./.env; set +a; node tools/web/relay_server.mjs 8790
//
// Wraps the real handlers in the few response helpers Vercel gives them, and
// talks to the real database, so what it proves is the code that ships.
// src/dev/connector_probe.gd drives the relay (api/mcp.js) from both ends: a
// tab answering, and Claude asking. src/dev/account_probe.gd drives sign-in
// (api/account.js, api/otp.js, api/admin.js) from the app's side, with
// BRICKWORKS_API=http://127.0.0.1:8790. tools/web/oauth_probe.mjs drives
// Claude's sign-in (api/oauth.js).
//
// And the paths the deployment maps onto functions and pages (deploy.sh's
// routes), so Claude's sign-in is found here where it is found there: the
// OAuth metadata under /.well-known/, /oauth/register, /oauth/token and
// /oauth/revoke, and /oauth/authorize, which is the page web/authorize.html;
// and a shared model's /m/<id>, /m/<id>.png, /m/<id>.webp and /m/<id>/embed,
// and an older version's /m/<id>/v/<n> and /m/<id>/v/<n>.png
// (api/share.js), a profile's /u/<handle> and a collection's /c/<id>
// (api/people.js), an LDraw set's /library/<id> with its pictures, file,
// parts and scene, and every set's /library/set/<n> with its pictures, so
// the library's pages are seen here with every picture they have live.
// Other files in web/ are served as they are. Its functions read the parts
// bucket through this machine's copy of it (storage_mirror.mjs), each object
// once; --real-store reads the bucket itself.
//
// No client address is passed on, so api/otp.js's per-address limit has
// nothing to count here; its per-email limit, the one a probe checks, does.
//
// With --static=DIR it also serves a web export from DIR, with the two
// headers the threaded build needs, so a local build talks to these same
// functions as it would on Vercel: tools/web/freeze_check.mjs drives one
// over the connector this way. The export is at / and, as on a deployment,
// at /app (its address kept).
//
//   node tools/web/relay_server.mjs 8790 --static=build/web
//
// --hold=model_builds,build_photos,report_photos holds supabase/builds.sql's
// tables and its two storage buckets here, and takes the upload a page sends
// straight to storage at /__held_storage/upload/... (tools/web/builds_flow.mjs).
//
// With --trust-stand-in it answers supabase/trust.sql's functions itself,
// in memory, until that file is applied to the project
// (tools/web/trust_stand_in.mjs): the age question and the report digest's
// dry run, for tools/web/age_flow.mjs and digest_flow.mjs.
//
// --hold=model_comments holds supabase/comments.sql the same way: its
// tables are reachable only through its functions, so those are what is
// answered here, and the column it adds to reports
// (tools/web/comments_stand_in.mjs), for tools/web/comments_flow.mjs.
//
// --hold=follows,model_comments holds supabase/follows.sql: its functions
// answered from memory, the feed read from what holds each thing, and the
// day's email telling of the feed (tools/web/follows_stand_in.mjs), for
// tools/web/follows_flow.mjs.
//
// --hold=gallery_picks holds supabase/discovery.sql: this week's pick, the
// owner's choices of it, and the gallery's Top builds, answered from memory
// over the real project's models and builds
// (tools/web/discovery_stand_in.mjs), for tools/web/discovery_flow.mjs.
//
// --hold=model_opens holds supabase/designers.sql: a designer's page and
// their own numbers, answered from the real project's models, builds,
// remixes, comments, photos and model_views (tools/web/designers_stand_in.mjs),
// for tools/web/designers_flow.mjs.
//
// --hold=profile_shows holds supabase/profile_shows.sql: what a profile
// shows besides its name (links, a banner, pinned models), its upserts and
// its refusals, for tools/web/profile_flow.mjs.
//
// --hold=challenges holds supabase/challenges.sql: its tables in memory and
// its functions answered over the real project's models, Tested marks and
// trust (tools/web/challenges_stand_in.mjs), for tools/web/challenges_flow.mjs.
//
// --hold=notifications holds supabase/notifications.sql: its marks in
// memory, its functions answered over the project's feed_rows and likes
// (tools/web/notifications_stand_in.mjs), for tools/web/notifications_flow.mjs
// and follows_flow.mjs as they will be once the file is applied.
//
// --instructions=none answers Claude's initialize with no instructions, as a
// client that shows a server none would have it: the bound on claude.ai,
// where whether they are shown was never measured (tools/bench/realset.py
// --via relay --instructions none).
//
// --hold=replies holds supabase/replies.sql: which comment each reply
// answers kept here, the replies written to the project as the comments
// they are, and the functions the API asks answered over the live ones
// (tools/web/replies_stand_in.mjs), for tools/web/comments_flow.mjs.
//
// --hold=pins holds supabase/comment_pins.sql: each pin's part and when it
// was resolved kept here, the pins written to the project as the comments
// they are, and the functions the API asks answered over the live ones
// (tools/web/pins_stand_in.mjs), for tools/web/partpins_flow.mjs.
//
// --hold=feedback holds supabase/feedback.sql and beta.sql in a Postgres of
// this machine's own, the files themselves answering every beta_* and
// feedback_* function, and the 'feedback' bucket in memory
// (tools/web/feedback_stand_in.mjs), for tools/web/feedback_flow.mjs.
//
// --ways-stand-in answers Google's and GitHub's token and address calls and
// orangecheck's Connect itself, with keys of its own (tools/web/ways_stand_in.mjs),
// so tools/web/ways_check.mjs and ways_flow.mjs sign in with Google and
// GitHub, and have the orangecheck account made around each sign-in, with
// no client of either and no real orangecheck account; /__ways/state says
// what each was asked, POST /__ways/oc {mode: up | down | slow} sets
// Connect's answer. A browser whose requests carry x-ways-who signs in at
// the stand-in's own Google and GitHub pages, /__ways/authorize/<way>, and
// never goes near the providers'. --owner=EMAIL is the console's owner here (MASTER_EMAIL),
// a throwaway, never the owner's own account.
//
// --hold=launch holds supabase/launch.sql (and console.sql's audit) in a
// Postgres of this machine's own: the console's Launch board, its notes and
// the box's facts, and /__held/launch to set the variables and the
// releases.json it reads (tools/web/launch_stand_in.mjs, launch_flow.mjs).
//
// --hold=talk holds supabase/talk.sql in a Postgres of this machine's own,
// the file itself answering every talk_* function and the console's audit,
// a person's Notifications joined with their Talk (tools/web/talk_stand_in.mjs),
// for tools/web/talk_flow.mjs. With --talk-crowd as well, a busy Talk there
// (tests/fixtures/talk/crowd.mjs: Help's 500 threads, one of 200 posts), for
// tools/web/talk_pages_check.mjs.
import http from "node:http";
import { AsyncLocalStorage } from "node:async_hooks";
import { Readable } from "node:stream";
import { existsSync, readFileSync, statSync } from "node:fs";
import { extname, join, normalize } from "node:path";
import { standIn, standInRoute } from "./trust_stand_in.mjs";

const port = Number(process.argv[2] || 8790);
const site = (process.argv.find((a) => a.startsWith("--static=")) || "").slice(9);
const withheld = process.argv.includes("--instructions=none");
// --live-db: the functions here talk to the live database, so a write
// through them is a write to production (2026-12-12: personfixB's
// first_build run on a relay made https://brickworks.diy/m/SJyGdQQ56K under
// the production links' account, and it stayed up). Without it the relay
// only reads: any function asked anything but GET, HEAD or OPTIONS answers
// 403 and says why, once. With it, a link made with no account belongs to
// an account of this relay's own at a Resend test address (a test model),
// deleted with everything of it when the relay ends; one a killed relay
// left is deleted by the next relay's start. The live site itself stays
// refused to every flow unless --live (live_guard.mjs).
const liveDb = process.argv.includes("--live-db");
const READ_ONLY = "this relay only reads: it talks to the live database, and was not started --live-db "
  + "(tools/web/relay_server.mjs), so nothing is written";
let readOnlySaid = false;
// The links account's end, awaited by every way the relay ends (the signal
// handlers below the storage mirror). 12-16 (uxaudit14): a TERM handler that
// exited at once cut its delete short, and the account and its three links
// stayed up on the live database.
let linksEnd = async () => {};
const relayLinks = liveDb ? await ownLinksAccount() : "";

/// The links' own account for this relay, unless UNLISTED_OWNER_EMAIL already
/// names a Resend test address: one of its own, set before any function is
/// loaded, and erased with its models, files and links at the relay's end.
/// Earlier relays' that outlived their process are erased first.
async function ownLinksAccount() {
  const { createHash, randomBytes } = await import("node:crypto");
  const { hostname } = await import("node:os");
  if (/@resend\.dev$/i.test(String(process.env.UNLISTED_OWNER_EMAIL || "").trim())) return "";
  const machine = createHash("sha256").update(hostname()).digest("hex").slice(0, 6);
  const mine = `delivered+bw-relaylinks-${machine}-${process.pid}-${randomBytes(3).toString("hex")}@resend.dev`;
  process.env.UNLISTED_OWNER_EMAIL = mine;
  const alive = (pid) => { try { process.kill(Number(pid), 0); return true; } catch { return false; } };
  const left = (await relayLinksAccounts()).filter((u) => {
    const named = /^delivered\+bw-relaylinks-([0-9a-f]{6})-(\d+)-[0-9a-f]+@resend\.dev$/i.exec(u.email || "");
    return named && (Date.now() - Date.parse(u.created_at) > 86400000 || (named[1] === machine && !alive(named[2])));
  });
  for (const user of left) await eraseAccount(user.id);
  if (left.length) console.log(`erased ${left.length} links account(s) earlier relays left`);
  let ending = null;
  const end = () => (ending ||= (async () => {
    const user = (await relayLinksAccounts()).find((u) => (u.email || "").toLowerCase() === mine.toLowerCase());
    if (user) console.log(`links account ${await eraseAccount(user.id) ? "erased" : "deleted (its files kept)"}`);
  })());
  linksEnd = end;
  process.on("beforeExit", end);
  return mine;
}

/// The account [id] erased as Delete account erases one (api/_erase.js): its models, their files and links,
/// then the account. Deleting the account alone left a killed relay's links up until a later start swept it.
/// True when erased; otherwise the account alone is deleted.
async function eraseAccount(id) {
  const { erase } = await import(new URL("../../api/_erase.js", import.meta.url).href);
  const said = await erase(id).catch(() => null);
  if (said?.status === 200) return true;
  await dropAccount(id);
  return false;
}

async function relayLinksAccounts() {
  const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
  const key = process.env.SUPABASE_SECRET_KEY || "";
  if (!base || !key) return [];
  const reply = await fetch(`${base}/auth/v1/admin/users?page=1&per_page=1000&filter=bw-relaylinks`,
    { headers: { apikey: key, authorization: `Bearer ${key}` } }).catch(() => null);
  const users = reply?.ok ? (await reply.json()).users || [] : [];
  return users.filter((u) => /^delivered\+bw-relaylinks-/i.test(u.email || ""));
}

async function dropAccount(id) {
  const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
  const key = process.env.SUPABASE_SECRET_KEY || "";
  await fetch(`${base}/auth/v1/admin/users/${id}`, { method: "DELETE",
    headers: { apikey: key, authorization: `Bearer ${key}` } }).catch(() => null);
}
// --arrivals: when each request reached this server (unix ms, this box's
// clock, the one a page's Date.now() reads), at /__arrived?since=MS, for
// tools/web/framefetch_flow.mjs: a page says when it asked for a send, and
// the difference is how long the send waited before it left the page.
const arrivals = process.argv.includes("--arrivals") ? [] : null;
// Tables the live project does not have yet, kept in this process
// (tools/web/held_tables.mjs): --hold=share_versions proves the code that
// uses supabase/versions.sql before the file is applied. What they hold is
// at /__held/<table>, on this machine only, and a check may POST a row there.
const holding = (process.argv.find((a) => a.startsWith("--hold=")) || "").slice(7).split(",").filter(Boolean);
const tables = holding.filter((name) => !["model_comments", "follows", "gallery_picks", "model_opens", "challenges",
  "notifications", "replies", "pins", "feedback", "announce", "talk", "owned_shares", "launch"].includes(name));
const heldTables = tables.length ? await import("./held_tables.mjs") : null;
if (heldTables) {
  heldTables.hold(tables, { origin: `http://127.0.0.1:${port}` });
  console.log(`holding ${tables.join(", ")} here, not in the project`);
}
// Inside the trust stand-in, so a report's digest reads which comment it
// names through it.
const heldComments = holding.includes("model_comments") ? await import("./comments_stand_in.mjs") : null;
if (heldComments) heldComments.hold();
// Inside the trust stand-in too, and outside the comments it reads.
const heldFollows = holding.includes("follows") ? await import("./follows_stand_in.mjs") : null;
if (heldFollows) heldFollows.hold(heldComments);
// Outermost: its Top builds asks the list of whatever is held inside it.
const heldDiscovery = holding.includes("gallery_picks") ? await import("./discovery_stand_in.mjs") : null;
if (heldDiscovery) heldDiscovery.hold();
// Outside them all: a designer's numbers read what every one of them holds.
const heldDesigners = holding.includes("model_opens") ? await import("./designers_stand_in.mjs") : null;
if (heldDesigners) heldDesigners.hold();
// And the challenges, which read only the project's own tables.
const heldChallenges = holding.includes("challenges") ? await import("./challenges_stand_in.mjs") : null;
if (heldChallenges) heldChallenges.hold();
// Outermost: it reads the project's feed_rows and likes, and asks no other.
const heldNotifications = holding.includes("notifications") ? await import("./notifications_stand_in.mjs") : null;
if (heldNotifications) heldNotifications.hold();
// Outermost of all: it reads the project's comments and notifications.
const heldReplies = holding.includes("replies") ? await import("./replies_stand_in.mjs") : null;
if (heldReplies) heldReplies.hold();
// Over that: it reads the project's comments (and the replies' held list).
const heldPins = holding.includes("pins") ? await import("./pins_stand_in.mjs") : null;
if (heldPins) heldPins.hold();
// --hold=owned_shares holds supabase/canbuild.sql: owned_shares_of counted
// read-only by its own sums (tools/web/canbuild_stand_in.mjs), for
// tools/web/canbuild_flow.mjs, until the lead applies the file.
const heldShares = holding.includes("owned_shares") ? await import("./canbuild_stand_in.mjs") : null;
if (heldShares) heldShares.hold();
// Apart from the rest: its functions and bucket are no other stand-in's.
const heldFeedback = holding.includes("feedback") ? await import("./feedback_stand_in.mjs") : null;
if (heldFeedback) await heldFeedback.hold();
// Apart too: announce.sql's functions and tables, and a person's
// Notifications with what it holds for them (announce_stand_in.mjs).
const heldAnnounce = holding.includes("announce") ? await import("./announce_stand_in.mjs") : null;
if (heldAnnounce) await heldAnnounce.hold();
// Apart too: talk.sql's functions and tables, a block as the project makes
// it, and a person's Notifications with their Talk (talk_stand_in.mjs).
const heldTalk = holding.includes("talk") ? await import("./talk_stand_in.mjs") : null;
if (heldTalk) await heldTalk.hold();
// Apart too: launch.sql with console.sql's audit, the console's Launch board (launch_stand_in.mjs).
const heldLaunch = holding.includes("launch") ? await import("./launch_stand_in.mjs") : null;
if (heldLaunch) await heldLaunch.hold();
const stoodIn = process.argv.includes("--trust-stand-in");
if (stoodIn) standIn();
const waysStoodIn = process.argv.includes("--ways-stand-in") ? await import("./ways_stand_in.mjs") : null;
if (waysStoodIn) waysStoodIn.standInWays();
// A page drawn in one read (supabase/page_draws.sql: page_model,
// page_talk_thread, page_talk_list, page_profile, page_list) asks the
// project's own function, which reads the project's tables, never what is
// held here: with talk held, /talk listed the project's checks' pool and a
// thread page drew the project's thread of the held one's number (reds8,
// 12-22: "her post, drawn as hers" never came). While anything is held they
// answer 404 here, as before the file was applied (api/_db.js drawReads),
// so each page is drawn by its own reads, which reach what is held.
if (holding.length || stoodIn || waysStoodIn) {
  const beyond = globalThis.fetch;
  const DRAW = /\/rest\/v1\/rpc\/page_(?:model|talk_thread|talk_list|profile|list)$/;
  globalThis.fetch = (url, init) => (DRAW.test(String(url).split("?")[0])
    ? Promise.resolve(new Response(JSON.stringify({ message: "held here: drawn by its own reads" }), { status: 404, headers: { "content-type": "application/json" } }))
    : beyond(url, init));
}
const ownerHere = (process.argv.find((a) => a.startsWith("--owner=")) || "").slice(8);
if (ownerHere) process.env.MASTER_EMAIL = ownerHere;
const routes = new Map();
const web = new URL("../../web/", import.meta.url);
// The docs pages that moved (docs-site/_moved.json), old name to new, as
// deploy.sh routes them: a "page#anchor" is the old page's to send on.
const DOCS_MOVED = Object.fromEntries(Object.entries(JSON.parse(readFileSync(new URL("../../docs-site/_moved.json",
  import.meta.url), "utf8"))).filter(([from]) => !from.startsWith("$") && !from.includes("#")));

// As deploy.sh writes them for Vercel.
const MAPPED = [
  [/^\/\.well-known\/oauth-protected-resource(\/.*)?$/, "oauth", "resource"],
  [/^\/\.well-known\/oauth-authorization-server(\/.*)?$/, "oauth", "metadata"],
  [/^\/oauth\/register\/?$/, "oauth", "register"],
  [/^\/oauth\/token\/?$/, "oauth", "token"],
  [/^\/oauth\/revoke\/?$/, "oauth", "revoke"],
  // Sign in with Google or GitHub (api/_ways.js), and their way back.
  [/^\/auth\/(google|github)\/?$/, "otp", "way_start"],
  [/^\/auth\/callback\/(google|github)\/?$/, "otp", "way_back"],
  // A shared model's link, its picture and its card, as /m/<id>.
  [/^\/m\/([A-Za-z0-9]{10})\/?$/, "share", "page"],
  [/^\/m\/([A-Za-z0-9]{10})[.]png$/, "share", "image"],
  [/^\/m\/([A-Za-z0-9]{10})[.]cutout[.]png$/, "share", "cutout"],
  // The page's picture at the screen's size (api/_cutout.js), ?w= and ?at= its own.
  [/^\/m\/([A-Za-z0-9]{10})()[.]cutout[.](webp)$/, "share", "cutout"],
  [/^\/m\/([A-Za-z0-9]{10})[.]webp$/, "share", "thumb"],
  // Its clip, the model turning (supabase/model_clips.sql): its ?v= kept.
  [/^\/m\/([A-Za-z0-9]{10})()[.](mp4|webm)$/, "share", "clip"],
  [/^\/m\/([A-Za-z0-9]{10})\/embed\/?$/, "share", "embed"],
  // What oEmbed asks of a model's link (?url=), as /oembed.
  [/^\/oembed\/?$/, "share", "oembed"],
  // An older version of it, and that version's picture.
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})\/?$/, "share", "page"],
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})[.]png$/, "share", "image"],
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})[.]cutout[.]png$/, "share", "cutout"],
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})[.]cutout[.](webp)$/, "share", "cutout"],
  // A version's small picture (the page's Log, Talk's cards): ?n=, not ?v=.
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})[.]webp$/, "share", "thumb_version"],
  // Its file to download, and its parts list as JSON, a BrickLink wanted
  // list and a Rebrickable CSV, of the newest version or an older one.
  [/^\/m\/([A-Za-z0-9]{10})[.]mpd$/, "share", "file"],
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})[.]mpd$/, "share", "file"],
  [/^\/m\/([A-Za-z0-9]{10})()\/parts[.](json|xml|csv)$/, "share", "parts"],
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})\/parts[.](json|xml|csv)$/, "share", "parts"],
  [/^\/m\/([A-Za-z0-9]{10})()\/parts-(pab|pab-[1-9][0-9]{0,2})[.]csv$/, "share", "parts"],
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})\/parts-(pab|pab-[1-9][0-9]{0,2})[.]csv$/, "share", "parts"],
  // The model packed for its page's 3D view, newest or older.
  [/^\/m\/([A-Za-z0-9]{10})\/scene[.]json$/, "share", "scene"],
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})\/scene[.]json$/, "share", "scene"],
  [/^\/m\/([A-Za-z0-9]{10})\/room[.]json$/, "share", "room"],
  // What a remix changed, for its 3D view (api/_remix.js).
  [/^\/m\/([A-Za-z0-9]{10})\/changes[.]json$/, "share", "changes"],
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})\/room[.]json$/, "share", "room"],
  // A person's profile and a public collection (api/people.js).
  [/^\/u\/([a-z0-9-]{3,24})\/?$/, "people", "page"],
  [/^\/c\/([A-Za-z0-9]{10})\/?$/, "people", "list_page"],
  // Talk, the builders' forum (api/_talk.js), as deploy.sh routes it.
  [/^\/(?:(de|fr|es)\/)?talk\/?$/, "people", "talk_route"],
  [/^\/(?:(de|fr|es)\/)?talk[.]rss$/, "people", "talk_route"],
  [/^\/(?:(de|fr|es)\/)?talk\/new\/?$/, "people", "talk_route"],
  [/^\/(?:(de|fr|es)\/)?talk\/b\/(show|help|ideas|challenges|news)\/?$/, "people", "talk_route"],
  [/^\/(?:(de|fr|es)\/)?talk\/b\/(show|help|ideas|challenges|news)[.]rss$/, "people", "talk_route"],
  [/^\/(?:(de|fr|es)\/)?talk\/t\/([1-9][0-9]{0,11})(?:\/[a-z0-9-]{0,80})?\/?$/, "people", "talk_route"],
  [/^\/talk\/p\/([A-Za-z0-9]{12})(?:[.](card))?[.]jpg$/, "people", "talk_route"],
  // The sitemap, with every listed model in it (api/share.js).
  [/^\/sitemap\.xml$/, "share", "sitemap"],
  // Every set in the catalogue (api/_sets.js): its page, its parts, its
  // own picture (a card's, and its page's), the one drawn of its parts, and
  // the sitemaps of the sets' pages.
  // Every minifigure (collect1): its page, and its pictures.
  [/^\/library\/fig\/(fig-[0-9]{6})[.](page)[.]webp$/, "share", "fig_photo"],
  [/^\/library\/fig\/(fig-[0-9]{6})[.]webp$/, "share", "fig_photo"],
  [/^\/library\/fig\/(fig-[0-9]{6})\/?$/, "share", "catalog_fig"],
  [/^\/(de|fr|es)\/library\/fig\/(fig-[0-9]{6})\/?$/, "share", "catalog_fig_lang"],
  [/^\/library\/set\/([A-Za-z0-9][A-Za-z0-9.-]{0,29})\/parts[.](json|xml|csv)$/, "share", "catalog_parts"],
  [/^\/library\/set\/([A-Za-z0-9][A-Za-z0-9.-]{0,29})[.]jpg$/, "share", "catalog_picture"],
  [/^\/library\/set\/([A-Za-z0-9][A-Za-z0-9.-]{0,29})[.](page)[.]webp$/, "share", "catalog_photo"],
  [/^\/library\/set\/([A-Za-z0-9][A-Za-z0-9.-]{0,29})[.]webp$/, "share", "catalog_photo"],
  [/^\/library\/set\/([A-Za-z0-9][A-Za-z0-9.-]{0,29})\/?$/, "share", "catalog_set"],
  [/^\/(de|fr|es)\/library\/set\/([A-Za-z0-9][A-Za-z0-9.-]{0,29})\/?$/, "share", "catalog_set_lang"],
  // A set of the LDraw library: its page, its pictures (the card's, the
  // page's and the app's cover, api/share.js set_cover), its file, its parts
  // and its scene, from the store as the deployment serves them.
  [/^\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})\/?$/, "share", "set"],
  [/^\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})[.]webp$/, "share", "set_cover"],
  [/^\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})()[.](cutout|cover)[.]webp$/, "share", "set_cover"],
  [/^\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})[.]mpd$/, "share", "set_file"],
  [/^\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})()\/parts[.](json|xml|csv)$/, "share", "set_parts"],
  // Its LEGO® Pick a Brick list, which its page links as a model's does
  // (api/share.js partsSection): unrouted, every one was a 404 (pagerend).
  [/^\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})()\/parts-(pab|pab-[1-9][0-9]{0,2})[.]csv$/, "share", "set_parts"],
  [/^\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})\/scene[.]json$/, "share", "set_scene"],
  [/^\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})\/room[.]json$/, "share", "set_room"],
  [/^\/sitemaps\/index[.]xml$/, "share", "sitemap_index"],
  [/^\/sitemaps\/sets-([1-9][0-9]{0,2})[.]xml$/, "share", "sitemap_sets"],
  [/^\/sitemaps\/sets-(de|fr|es)-([1-9][0-9]{0,2})[.]xml$/, "share", "sitemap_sets_lang"],
  // A model's page in a language (/de/m/<id>, /de/m/<id>/v/<n>); its sitemap.
  [/^\/(de|fr|es)\/m\/([A-Za-z0-9]{10})(?:\/v\/([1-9][0-9]{0,5}))?\/?$/, "share", "page_lang"],
  // Its card for another site's page, a person's page and a set of the LDraw
  // library's, each in a language too (/de/m/<id>/embed, /de/u/<handle>,
  // /de/library/<id>).
  [/^\/(de|fr|es)\/m\/([A-Za-z0-9]{10})\/embed\/?$/, "share", "embed_lang"],
  [/^\/(de|fr|es)\/u\/([a-z0-9-]{3,24})\/?$/, "people", "page_lang"],
  [/^\/(de|fr|es)\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})\/?$/, "share", "set_lang"],
  // A public collection in a language (/de/c/<id>).
  [/^\/(de|fr|es)\/c\/([A-Za-z0-9]{10})\/?$/, "people", "list_page_lang"],
  [/^\/sitemaps\/models-(de|fr|es)[.]xml$/, "share", "sitemap_models_lang"],
  // The minifigures' sitemaps and Talk's (seoaudit), as deploy.sh routes them.
  [/^\/sitemaps\/figs-([1-9][0-9]{0,2})[.]xml$/, "share", "sitemap_figs"],
  [/^\/sitemaps\/figs-(de|fr|es)-([1-9][0-9]{0,2})[.]xml$/, "share", "sitemap_figs_lang"],
  [/^\/sitemaps\/talk[.]xml$/, "people", "talk_sitemap"],
  // /challenge and each month's and week's page (seoperfect).
  [/^\/sitemaps\/challenges[.]xml$/, "people", "challenge_sitemap"],
  // Each month's and week's card where its link is shared (seorender).
  [/^\/(?:(de|fr|es)\/)?challenge\/([1-9][0-9]{0,15})[.]png$/, "people", "challenge_card"],
  // Each theme's own page (seo2).
  [/^\/sitemaps\/themes[.]xml$/, "share", "sitemap_themes"],
  // A model's or a set's steps on a page of their own (api/_steps_page.js):
  // the model page links them, so a check that followed the link met a 404 here.
  [/^\/m\/([A-Za-z0-9]{10})\/steps\/?$/, "share", "steps"],
  [/^\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})\/steps\/?$/, "share", "set_steps"],
  [/^\/(de|fr|es)\/m\/([A-Za-z0-9]{10})\/steps\/?$/, "share", "steps_lang"],
  [/^\/(de|fr|es)\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})\/steps\/?$/, "share", "set_steps_lang"],
  // The daily cron's clean-up of files no published row owns.
  [/^\/api\/share\/sweep$/, "share", "sweep"],
  // The village (api/_village.js): its page, its 3D scene, its picture and
  // a house's ringed one, as deploy.sh routes them; without them a check
  // that put a house in through a relay could not open /village (village2).
  [/^\/village\/?$/, "share", "village_page"],
  [/^\/village\/scene[.]json$/, "share", "village_scene"],
  [/^\/village[.]png$/, "share", "village_picture"],
  [/^\/village\/([1-9][0-9]{0,5})[.]png$/, "share", "village_house_picture"],
  [/^\/(de|fr|es)\/village\/?$/, "share", "village_page_lang"],
];
// And the site's pages at their bare names, as deploy.sh serves them.
const PAGES = [[/^\/oauth\/authorize\/?$/, "authorize.html"], [/^\/gallery\/?$/, "gallery.html"],
  [/^\/profile\/?$/, "profile.html"], [/^\/settings\/?$/, "settings.html"],
  // A build being watched (buildlive), its name read by the page itself.
  [/^\/live\/[A-Za-z0-9]{12}\/?$/, "live.html"],
  // A Build together link's own page (invitepage), its secret read by the page.
  [/^\/together\/[A-Za-z0-9_-]{32}\/?$/, "together.html"]];
// .mjs as the host serves it: a module script, which a browser refuses as
// anything else (orangecheck's button, web/oc-button.mjs).
// robots.txt as the host types it (seoperfect: as octet-stream here, the
// audit read no rule of it and called every address open).
const TYPES = { html: "text/html; charset=utf-8", js: "text/javascript", mjs: "text/javascript", svg: "image/svg+xml",
  png: "image/png", webp: "image/webp", json: "application/json", css: "text/css", mp4: "video/mp4", txt: "text/plain; charset=utf-8",
  xml: "application/xml" };

const FILE_TYPES = {
  ".html": "text/html", ".js": "text/javascript", ".mjs": "text/javascript", ".wasm": "application/wasm",
  ".pck": "application/octet-stream", ".png": "image/png", ".json": "application/json",
  ".svg": "image/svg+xml", ".ico": "image/x-icon", ".css": "text/css",
  // A sitemap the site writes as a file (/sitemaps/docs.xml), as the host types it.
  ".xml": "application/xml", ".txt": "text/plain; charset=utf-8",
};

// A file of the export, or false when there is none by that name.
function serveFile(pathname, outgoing) {
  if (!site) return false;
  // The documentation as deploy.sh serves it: /docs is docs.html, /docs/<name>
  // docs/<name>.html (tools/docs_site.py writes them into the site). Without
  // it every docs link a site check followed here was a 404 (seoaudit).
  const docs = /^\/docs(\/[a-z0-9_-]+)?\/?$/.exec(pathname);
  if (docs) pathname = `/docs${docs[1] || ""}.html`;
  const file = normalize(join(site, decodeURIComponent(pathname === "/" ? "/index.html" : pathname)));
  if (!file.startsWith(normalize(site)) || !existsSync(file) || !statSync(file).isFile()) return false;
  outgoing.writeHead(200, {
    "content-type": FILE_TYPES[extname(file)] || "application/octet-stream",
    "cross-origin-opener-policy": "same-origin",
    "cross-origin-embedder-policy": "require-corp",
    "cache-control": "no-store",
  });
  outgoing.end(readFileSync(file));
  return true;
}

async function route(name) {
  if (!/^[a-z]+$/.test(name)) return null;
  if (!routes.has(name)) {
    const file = new URL(`../../api/${name}.js`, import.meta.url);
    routes.set(name, existsSync(file) ? (await import(file)).default : null);
  }
  return routes.get(name);
}

/// A file of web/, or null.
function page(pathname) {
  // A page's copy in a language (tools/site_lang.py) at /de/<page>, the
  // consent page's at /de/oauth/authorize, as deploy.sh serves them.
  const lang = /^\/(de|fr|es)(\/.*)?$/.exec(pathname);
  if (lang) {
    const rest = (lang[2] || "/").replace(/\/$/, "") || "/";
    const copy = rest === "/" ? "index.html" : rest === "/oauth/authorize" ? "oauth/authorize.html"
      : /^\/live\/[A-Za-z0-9]{12}$/.test(rest) ? "live.html"
      : /^\/together\/[A-Za-z0-9_-]{32}$/.test(rest) ? "together.html"
      : /^\/[a-z0-9_-]+\.[a-z]+$/.test(rest) ? rest.slice(1) : `${rest.slice(1)}.html`;
    if (!/^(?:oauth\/)?[a-z0-9_-]+\.[a-z]+$/.test(copy)) return null;
    // A site put together as the deploy does it (--static=DIR, tools/site.py
    // and home_shelf.mjs) serves its own copy, as Vercel does: its home's
    // first posts written in its language. The checkout's copy has none, so
    // /de showed the feed's skeletons where the deploy shows German posts
    // (sitefix325, 2026-11-23).
    const built = site ? join(site, lang[1], copy) : "";
    const file = built && existsSync(built) ? built : new URL(`${lang[1]}/${copy}`, web);
    return existsSync(file) ? { body: readFileSync(file), type: TYPES[copy.split(".").pop()] || "application/octet-stream" } : null;
  }
  const named = PAGES.find(([pattern]) => pattern.test(pathname));
  // Any other page at its bare name, as deploy.sh serves them: /admin,
  // /takedown, /download. And the home at /, as /de/ is the German one: a
  // plain relay answered / with nothing, so a check of the home there
  // waited for a page that never came (checkdrift, 2026-11-23).
  const bare = /^\/([a-z0-9-]+)\/?$/.exec(pathname);
  const name = pathname === "/" ? "index.html" : named ? named[1]
    : bare && existsSync(new URL(`${bare[1]}.html`, web)) ? `${bare[1]}.html` : pathname.slice(1);
  // And a file in one of web/'s folders, as a deployment serves it: the
  // home's hero poster and loop (web/img/hero/), a minifigure avatar's
  // layers and the maker's parts (web/minifig/, figmaker2). Only top-level
  // files were, so the home here drew its poster broken, its alt text the
  // loop's height, and a check of the home measured that (sitereds390).
  // Each folder's name begins with a letter or digit: never "..".
  if (!/^(?:[a-z0-9][a-z0-9_.-]*\/)*[a-z0-9_-]+(?:\.[a-z0-9]+)+$/.test(name)) return null;
  // A site put together as the deploy does it (--static=DIR) serves its own
  // English page too, as the copies above: what deploy.sh writes into a page
  // after tools/site.py (the gallery's first cards, the stylesheets' hashed
  // names, the first screen's CSS inline) is what a check here reads (seo2).
  const built = site && name.endsWith(".html") ? join(site, name) : "";
  const file = built && existsSync(built) ? built : new URL(name, web);
  if (!existsSync(file) || !statSync(file).isFile()) return null;
  return { body: readFileSync(file), type: TYPES[name.split(".").pop()] || "application/octet-stream" };
}

// --egress: what each op read from Supabase, in bytes (bodies and their
// headers, held tables' answers too, as the project would have sent them),
// at /__egress, for tools/web/live_flow.mjs's bytes per watcher-minute.
// Installed last, over every held table, so it counts what the handlers ask.
const egress = process.argv.includes("--egress") ? {} : null;
const asking = new AsyncLocalStorage();
if (egress) {
  const inner = globalThis.fetch;
  const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
  globalThis.fetch = async (input, init) => {
    const reply = await inner(input, init);
    const address = String(input?.url || input);
    if (base && address.startsWith(base)) {
      const body = await reply.clone().arrayBuffer().catch(() => new ArrayBuffer(0));
      let head = 0;
      reply.headers.forEach((value, name) => { head += name.length + value.length + 4; });
      const one = (egress[asking.getStore() || "other"] ||= { calls: 0, bytes: 0, sent: 0 });
      one.calls += 1;
      one.bytes += body.byteLength + head;
      one.sent += String(init?.body || "").length;
    }
    return reply;
  };
}

// The parts bucket (PARTS_URL: set and minifigure pictures, part geometry,
// set files) as this machine's copy of it serves it (storage_mirror.mjs),
// for the functions here as for the browsers our scripts start: each object
// read from Supabase once, not once a request, as a deployment's CDN keeps
// them for its visitors. --egress (which counts what the bucket sends each
// op) and --real-store read the bucket itself. The copy's tally is said when
// the relay ends, stopped by a signal too.
if (!egress && !process.argv.includes("--real-store")) {
  const { serve } = await import("./storage_mirror.mjs");
  const at = await serve();
  if (at) process.env.PARTS_URL = at;
}
// Stopped by a signal, the relay first ends its links account (--live-db),
// for at most 60 s; a second signal does not wait.
let stopping = false;
for (const signal of ["SIGINT", "SIGTERM", "SIGHUP"]) {
  process.on(signal, () => {
    if (stopping) process.exit(0);
    stopping = true;
    Promise.race([linksEnd(), new Promise((done) => setTimeout(done, 60000).unref())])
      .catch(() => {}).finally(() => process.exit(0));
  });
}

http.createServer(async (incoming, outgoing) => {
  const url = new URL(incoming.url, "http://127.0.0.1");
  if (egress && url.pathname === "/__egress") {
    outgoing.writeHead(200, { "content-type": "application/json", "cache-control": "no-store" });
    return outgoing.end(JSON.stringify(egress));
  }
  if (arrivals && url.pathname === "/__arrived") {
    const since = Number(url.searchParams.get("since") || 0);
    outgoing.writeHead(200, { "content-type": "application/json", "cache-control": "no-store" });
    return outgoing.end(JSON.stringify(arrivals.filter((one) => one.at >= since)));
  }
  if (arrivals) {
    arrivals.push({ at: Date.now(), method: incoming.method, path: url.pathname, search: url.search });
    if (arrivals.length > 5000) arrivals.splice(0, 1000);
  }
  // The Launch board's stand-in: what it holds, its variables and releases.json, and PostgREST for the box's scripts.
  if (heldLaunch && url.pathname.startsWith("/__held/launch")) return heldLaunch.serve(incoming, outgoing, url);
  const asked = (heldTables || heldComments || heldFollows || heldDiscovery || heldDesigners || heldChallenges
    || heldNotifications || heldReplies || heldPins || heldFeedback || heldAnnounce || heldTalk)
    && /^\/__held\/([a-z_]+)$/.exec(url.pathname);
  // A row a check puts in a held table (tools/web/adminclaude_flow.mjs's
  // hostile reply), as the server would write it: through the table's own
  // checks, never the project.
  if (asked && incoming.method === "POST" && heldTables?.rowsOf(asked[1])) {
    const chunks = [];
    for await (const chunk of incoming) chunks.push(chunk);
    const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
    const said = await fetch(`${base}/rest/v1/${asked[1]}`, { method: "POST", body: Buffer.concat(chunks).toString(),
      headers: { "content-type": "application/json" } });
    outgoing.writeHead(said.status, { "content-type": "application/json" });
    return outgoing.end(await said.text());
  }
  if (asked) {
    const rows = heldTables?.rowsOf(asked[1]) ?? heldComments?.rowsOf(asked[1]) ?? heldFollows?.rowsOf(asked[1])
      ?? heldDiscovery?.rowsOf(asked[1]) ?? heldDesigners?.rowsOf(asked[1]) ?? heldChallenges?.rowsOf(asked[1])
      ?? heldNotifications?.rowsOf(asked[1]) ?? heldReplies?.rowsOf(asked[1]) ?? heldPins?.rowsOf(asked[1])
      ?? (heldFeedback ? await heldFeedback.rowsOf(asked[1]) : null)
      ?? (heldAnnounce ? await heldAnnounce.rowsOf(asked[1]) : null)
      ?? (heldTalk ? await heldTalk.rowsOf(asked[1]) : null) ?? null;
    outgoing.writeHead(rows ? 200 : 404, { "content-type": "application/json" });
    return outgoing.end(JSON.stringify(rows));
  }
  // The held buckets (supabase/builds.sql): a page's signed upload, and
  // what a check reads of them.
  if (heldTables && url.pathname.startsWith("/__held_storage/")) {
    const chunks = [];
    for await (const chunk of incoming) chunks.push(chunk);
    const said = heldTables.storageRoute(url, incoming.method, incoming.headers, Buffer.concat(chunks));
    if (said) {
      // A page sends the upload with headers of its own, as to Supabase.
      outgoing.writeHead(said.status, { "content-type": said.type, "cache-control": "no-store" });
      return outgoing.end(said.body);
    }
  }
  const query = Object.fromEntries(url.searchParams);
  if (stoodIn && url.pathname.startsWith("/__stand_in/")) {
    const chunks = [];
    for await (const chunk of incoming) chunks.push(chunk);
    let body = {};
    try {
      body = JSON.parse(Buffer.concat(chunks).toString() || "{}");
    } catch {
      body = {};
    }
    const said = (await standInRoute(url, incoming.method, body)) || { status: 404, value: { error: "not found" } };
    outgoing.writeHead(said.status, { "content-type": "application/json" });
    return outgoing.end(JSON.stringify(said.value));
  }
  if (waysStoodIn && url.pathname.startsWith("/__ways/")) {
    const chunks = [];
    for await (const chunk of incoming) chunks.push(chunk);
    let body = {};
    try {
      body = JSON.parse(Buffer.concat(chunks).toString() || "{}");
    } catch {
      body = {};
    }
    const said = waysStoodIn.waysRoute(url, incoming.method, body, incoming.headers) || { status: 404, value: { error: "not found" } };
    if (said.location) {
      outgoing.writeHead(said.status, { location: said.location, "cache-control": "no-store" });
      return outgoing.end();
    }
    outgoing.writeHead(said.status, { "content-type": "application/json", "cache-control": "no-store" });
    return outgoing.end(JSON.stringify(said.value));
  }
  let handler = null;
  const found = /^\/api\/([a-z]+)\/?$/.exec(url.pathname);
  if (found) handler = await route(found[1]);
  const mapped = MAPPED.find(([pattern]) => pattern.test(url.pathname));
  if (mapped) {
    handler = await route(mapped[1]);
    query.op = mapped[2];
    const captured = mapped[0].exec(url.pathname);
    if (captured[1] && mapped[1] === "share") query.id = captured[1];
    if (captured[2] && mapped[1] === "share") query.v = captured[2];
    if (captured[3] && mapped[1] === "share") query.as = captured[3];
    if (mapped[2] === "thumb_version") Object.assign(query, { op: "thumb", n: captured[2], v: undefined });
    if (captured[1] && mapped[1] === "otp") query.with = captured[1];
    if (captured[1] && mapped[2] === "page" && mapped[1] === "people") query.handle = captured[1];
    if (mapped[2] === "page_lang" && mapped[1] === "people") Object.assign(query, { op: "page", lang: captured[1], handle: captured[2] });
    if (captured[1] && mapped[2] === "list_page") query.id = captured[1];
    if (captured[1] && mapped[2].startsWith("catalog_")) {
      Object.assign(query, { set: captured[1], as: captured[2] || (mapped[2] === "catalog_photo" ? "card" : "json") });
    }
    if (captured[1] && mapped[2] === "sitemap_sets") query.n = captured[1];
    // A minifigure's page and pictures (collect1), in a language too.
    if (mapped[2] === "fig_photo") Object.assign(query, { fig: captured[1], as: captured[2] || "card", id: undefined, v: undefined });
    if (mapped[2] === "catalog_fig") Object.assign(query, { fig: captured[1], id: undefined, set: undefined, as: undefined });
    if (mapped[2] === "catalog_fig_lang") {
      Object.assign(query, { op: "catalog_fig", lang: captured[1], fig: captured[2], id: undefined, v: undefined, set: undefined, as: undefined });
    }
    // A set's page in a language: /de/library/set/<n>; its sitemaps.
    if (mapped[2] === "catalog_set_lang") Object.assign(query, { op: "catalog_set", lang: captured[1], set: captured[2], as: undefined });
    if (mapped[2] === "sitemap_sets_lang") Object.assign(query, { op: "sitemap_sets", lang: captured[1], n: captured[2], id: undefined, v: undefined });
    // A model's page in a language, and its sitemap.
    if (mapped[2] === "page_lang" && mapped[1] === "share") {
      Object.assign(query, { op: "page", lang: captured[1], id: captured[2], as: undefined });
      if (captured[3]) query.v = captured[3];
      else delete query.v;
    }
    if (mapped[2] === "sitemap_models_lang") Object.assign(query, { op: "sitemap_models", lang: captured[1], id: undefined });
    if (mapped[2] === "sitemap_figs") Object.assign(query, { n: captured[1], id: undefined });
    if (mapped[2] === "sitemap_figs_lang") Object.assign(query, { op: "sitemap_figs", lang: captured[1], n: captured[2], id: undefined, v: undefined });
    if (mapped[2] === "steps_lang" || mapped[2] === "set_steps_lang") {
      Object.assign(query, { op: mapped[2].replace("_lang", ""), lang: captured[1], id: captured[2], v: undefined });
    }
    if (mapped[2] === "embed_lang") Object.assign(query, { op: "embed", lang: captured[1], id: captured[2], v: undefined });
    if (mapped[2] === "set_lang") Object.assign(query, { op: "set", lang: captured[1], id: captured[2], v: undefined });
    if (mapped[2] === "list_page_lang") Object.assign(query, { op: "list_page", lang: captured[1], id: captured[2] });
    if (mapped[2] === "village_house_picture") Object.assign(query, { op: "village_picture", house: captured[1], id: undefined });
    if (mapped[2] === "challenge_card") Object.assign(query, { id: captured[2] }, captured[1] ? { lang: captured[1] } : {});
    if (mapped[2] === "village_page_lang") Object.assign(query, { op: "village_page", lang: captured[1], id: undefined });
    if (mapped[2] === "talk_route") {
      const path = url.pathname.replace(/^\/(de|fr|es)\//, "/");
      const photo = /^\/talk\/p\//.test(path);
      Object.assign(query, { op: photo ? "talk_photo" : /[.]rss$/.test(path) ? "talk_rss" : "talk_page" },
        !photo && captured[1] ? { lang: captured[1] } : {},
        photo ? { id: captured[1], ...(captured[2] ? { size: "card" } : {}) } : {},
        /^\/talk\/new\/?$/.test(path) ? { new: "1" } : {},
        /^\/talk\/b\//.test(path) ? { board: captured[2] } : {},
        /^\/talk\/t\//.test(path) ? { thread: captured[2] } : {});
    }
  }
  // /challenge?id=N, and its copies, are that challenge's page with its own
  // head, as deploy.sh routes them.
  const challenged = /^\/(?:(de|fr|es)\/)?challenge\/?$/.exec(url.pathname);
  if (!handler && challenged && /^[1-9][0-9]{0,15}$/.test(query.id || "")) {
    handler = await route("people");
    Object.assign(query, { op: "challenge_page" }, challenged[1] ? { lang: challenged[1] } : {});
  }
  // /library?theme=<name>, and its copies, are that theme's own page (seo2),
  // drawn by the function, as deploy.sh routes them.
  const themed = /^\/(?:(de|fr|es)\/)?library\/?$/.exec(url.pathname);
  if (!handler && themed && query.theme) {
    handler = await route("share");
    Object.assign(query, { op: "library_hub" }, themed[1] ? { lang: themed[1] } : {});
  }
  // /challenge.png: the picture of the challenge shown now (challengehonours).
  if (!handler && url.pathname === "/challenge.png") {
    handler = await route("people");
    Object.assign(query, { op: "challenge", picture: "1" });
  }
  // /collections, and its copies, moved to the directory's Lists (lists2a):
  // deploy.sh routes them to the people op that sends them on, so
  // collections_flow's old addresses land here as on a deployment.
  const listsMoved = /^\/(?:(de|fr|es)\/)?collections(?:[.]html)?\/?$/.exec(url.pathname);
  if (!handler && listsMoved) {
    handler = await route("people");
    Object.assign(query, { op: "moved", to: "gallery-lists" }, listsMoved[1] ? { lang: listsMoved[1] } : {});
  }
  // A docs page that moved is sent on with a 308, in each language too.
  const docsMoved = /^\/(?:(de|fr|es)\/)?docs\/([a-z0-9-]+)(?:\/|[.]html)?$/.exec(url.pathname);
  if (!handler && docsMoved && Object.hasOwn(DOCS_MOVED, docsMoved[2])) {
    outgoing.writeHead(308, { location: `${docsMoved[1] ? `/${docsMoved[1]}` : ""}/docs/${DOCS_MOVED[docsMoved[2]]}`,
      "cache-control": "no-store" });
    return outgoing.end();
  }
  // The app is at /app, which the deployment answers with the build's page,
  // the address kept with its query (?view=<id>, ?copy=<id>): deploy.sh's
  // route. Sent on to / here, the app's own sign-in screen sent the site
  // then=/?copy=…, which /profile rightly follows only to /app, and the
  // person was left on /profile (fmfin, 2026-11-23).
  if (site && url.pathname === "/app/") {
    outgoing.writeHead(302, { location: `/app${url.search}` });
    return outgoing.end();
  }
  // A site put together with a web export beside it (challengedoor_run.sh:
  // the home's Start into the studio on one origin) keeps the export's page
  // as app.html, the site's home being its index.html; else the export's own.
  if (site && url.pathname === "/app" && serveFile(existsSync(join(site, "app.html")) ? "/app.html" : "/index.html", outgoing)) return;
  if (!handler && !found && !mapped && serveFile(url.pathname, outgoing)) return;
  if (!handler) {
    const file = incoming.method === "GET" ? page(url.pathname) : null;
    if (!file) {
      outgoing.writeHead(404);
      return outgoing.end();
    }
    outgoing.writeHead(200, { "content-type": file.type, "cache-control": "no-store" });
    return outgoing.end(file.body);
  }
  // A write whose every row is held here (the Launch board's note: launch_stand_in.mjs) never reaches the project.
  if (!liveDb && !["GET", "HEAD", "OPTIONS"].includes(incoming.method) && !heldLaunch?.writesHeld(url)) {
    if (!readOnlySaid) console.log(`relay: ${incoming.method} ${url.pathname} refused: ${READ_ONLY}`);
    readOnlySaid = true;
    outgoing.writeHead(403, { "content-type": "application/json", "cache-control": "no-store" });
    return outgoing.end(JSON.stringify({ error: READ_ONLY }));
  }
  const chunks = [];
  for await (const chunk of incoming) chunks.push(chunk);
  const raw = Buffer.concat(chunks).toString();
  // Parsed as Vercel parses it: JSON and form bodies become objects.
  let body;
  const type = String(incoming.headers["content-type"] || "");
  if (type.includes("application/x-www-form-urlencoded")) {
    body = Object.fromEntries(new URLSearchParams(raw));
  } else {
    try {
      body = raw ? JSON.parse(raw) : undefined;
    } catch {
      body = raw;
    }
  }
  // And its bytes to read again as data, as Vercel's helpers leave them
  // (@vercel/node restoreBody): a signed webhook is checked against them.
  const request = Object.assign(Readable.from([Buffer.from(raw)]), {
    method: incoming.method,
    query,
    headers: incoming.headers,
    body,
  });

  const response = {
    statusCode: 200,
    status(code) { this.statusCode = code; return this; },
    setHeader(name, value) { outgoing.setHeader(name, value); return this; },
    json(value) {
      if (withheld && found && found[1] === "mcp" && body && body.method === "initialize" && value?.result) {
        delete value.result.instructions;
      }
      // A handler that answers twice (a long poll answered by its timer and
      // then by what it waited for) is an error in its log on Vercel, not a
      // server that stops: said here, and the second answer dropped.
      if (outgoing.headersSent) {
        console.log(`${url.pathname}: answered again after its answer; dropped`);
        return this;
      }
      outgoing.writeHead(this.statusCode, { "content-type": "application/json" });
      outgoing.end(JSON.stringify(value));
      return this;
    },
    end(text) {
      if (!outgoing.headersSent) outgoing.writeHead(this.statusCode);
      outgoing.end(text);
      return this;
    },
    // And a stream's, as Vercel streams one (api/_claude.js's answers).
    write(chunk) {
      if (!outgoing.headersSent) outgoing.writeHead(this.statusCode);
      return outgoing.write(chunk);
    },
    flushHeaders() {
      if (!outgoing.headersSent) outgoing.writeHead(this.statusCode);
      outgoing.flushHeaders();
    },
    on(event, then) {
      outgoing.on(event, then);
      return this;
    },
    get writableEnded() { return outgoing.writableEnded; },
    get writableFinished() { return outgoing.writableFinished; },
    get destroyed() { return outgoing.destroyed; },
    // As Vercel's response has it: a streaming poll's line told by its
    // channel (api/together.js say) sets its type only before the first
    // line. Without it every told pointer set a header after the lines had
    // begun, which threw from the channel's message and took the relay down
    // in together_flow's pointer timing (invitepage, 12-09).
    get headersSent() { return outgoing.headersSent; },
  };
  // A check's browser signing in with Google or GitHub goes to the
  // stand-in's page on this relay, never the provider's (ways_stand_in.mjs
  // keepHere, signin5).
  if (waysStoodIn && mapped && mapped[2] === "way_start") waysStoodIn.keepHere(response, incoming.headers);
  try {
    await asking.run(String(url.searchParams.get("op") || url.pathname), () => handler(request, response));
  } catch (trouble) {
    // Thrown after it began answering (headers sent): the answer ends there,
    // as Vercel ends it, and the server goes on serving everyone else.
    console.log(`${url.pathname}: ${String(trouble?.stack || trouble).split("\n").slice(0, 2).join(" ")}`);
    if (!outgoing.headersSent) outgoing.writeHead(500);
    outgoing.end(String(trouble));
  }
}).listen(port, "127.0.0.1", () => {
  console.log(`the deployment's functions on http://127.0.0.1:${port}/api/`);
  console.log(liveDb ? `writing to the live database (--live-db)${relayLinks ? `; links made with no account belong to ${relayLinks}, erased with its links at the end` : ""}`
    : "reading only: start it --live-db to let its functions write to the live database");
  if (withheld) console.log("initialize answered with no instructions (--instructions=none)");
});
