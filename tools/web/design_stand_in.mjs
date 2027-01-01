// A whole Brickworks, with no deployment behind it, for the site's design
// check (tools/web/design_flow.mjs), which visits every page signed out and
// signed in.
//
// Three things, from one set of fixtures:
//
// - apiAnswer: a request a page's script makes, to ORIGIN/api/... or to the
//   sign-in service at DB/auth/v1/..., answered as the deployment answers
//   it, so every page draws all of its controls. The flow routes the
//   browser's requests here and fulfils them with what comes back; null is
//   "not mine" (a picture, or something unknown), which the flow serves
//   itself.
// - serverPage: a page the server makes (/m/<id>, /m/<id>/v/<n>,
//   /m/<id>/embed, /u/<handle>, /c/<id>), made by the real api/share.js and
//   api/people.js of whichever api/ directory the flow names, in this
//   process, called as tools/web/relay_server.mjs calls them. Their
//   database is reached by fetch, so fetch is wrapped once: PostgREST
//   (DB/rest/v1/...) and storage (DB/storage/v1/...) are answered from the
//   fixtures, and anything else goes out as before.
// - signedInStorage: what the browser keeps when it is signed in as EMAIL.
//
// And serveSite, all three put together in a browser context: the site as
// deploy.sh serves it, for design_flow.mjs and theme_flow.mjs. The LDraw
// library's list (/api/share?op=library) there is the real handler's, from
// this checkout's catalogue, as a set's page is.
//
//   import { ORIGIN, apiAnswer, serverPage, signedInStorage } from "./design_stand_in.mjs";
//   const said = apiAnswer({ url: new URL(request.url()), method, body, state });
//   const { status, html } = await serverPage(`${checkout}/api`, "/m/DesignAbc1");
//
// Who is who. EMAIL is Sam Okafor (@sam-builds): two models of their own,
// two collections, favourites and a feed. HANDLE is Robin Castell, a
// designer with four models in the gallery; MODEL_ID is Robin's, this
// week's pick, with two versions, comments and photos of builds. Sam is not
// its owner, so its page offers Sam the comment box, the photo form and
// Follow. state.admin makes Sam the site's owner, for /admin.
//
// The model on its page is the one on the gallery's card, its comments are
// the ones its script lists, and a designer's numbers add up to their
// cards'. Dates and counts are fixed, so two runs draw the same pages. A
// POST answers as if it went, and nothing is kept: the next read is as
// before.
//
// The connector's sign-in page (/oauth/authorize) is checked as the
// deployment checks it: response_type=code, code_challenge_method=S256 and
// a code_challenge of 43 base64url characters, or it shows its refusal.

import { execFileSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import path, { join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { TYPES } from "./static_server.mjs";
// What a notification says and how they are grouped (docs/SOCIAL.md U7):
// pure, so the stand-in answers as the API does.
import { noticeGroups } from "../../api/_notifications.js";
// Designers to follow, read from Top builds' cards as the API reads them
// (docs/SOCIAL.md U9): pure too.
import { LATEST, designersFrom, feedSaid } from "../../api/_follows.js";
// More like a designer: the order the API puts them in.
import { alikeOf, closestDesigners } from "../../api/_alike.js";
// The console's crons and Admission's pages, as its Site and Plans read them.
import { CRONS } from "../../api/_console_site.js";
import { AT_ADMISSION } from "../../api/_console_plans.js";
// Part C's: each variable by name, Run now's crons, a report's kind.
import { VARIABLES, WHERE } from "../../api/_console_switches.js";
// The host's desk (hostdesk): a first as the console draws it, pure.
import { firstSaid } from "../../api/_console_firsts.js";
// The welcome note's draft and mail (hostdesk): built off, as Switches shows it.
import { DRAFT as WELCOME_DRAFT, welcomeMail } from "../../api/_welcome.js";
import { withRunNow } from "../../api/_console_data.js";
import { reportKind } from "../../api/admin.js";
// The console's Launch board (launchboard), worked out by its own list from a fixed state.
import { launchBoard } from "../../api/_launch.js";
// What a handle may not be, as the API says it (a new account's First steps).
import { handleTrouble } from "../../api/_names.js";
// What a featured model's card says (gallery362).
import { featuredSaid } from "../../api/_featured.js";
// The interest form on /plans, checked as the API checks it, and its words.
import { GONE, KEPT, entryOf } from "../../api/plans.js";
import { Refusal as BetaRefusal, applicationOf } from "../../api/_beta.js";
import { sayBeta } from "../../api/_settings.js";
import { EARLY, KNOWN, NEW } from "../../api/_early.js";
// What a person earned (docs/SOCIAL.md U13), worked out as the server works it out.
import { NAMED_MOST, achievementsOf, namedOf, peopleRanked } from "../../api/people.js";
import { inLanguage, siteWords } from "../../api/_directory.js";
// Whose picture is beside their name (supabase/avatars.sql), given as the
// API gives it; and the pictures themselves, made here.
import { facesOn, pictureAt } from "../../api/_faces.js";
import { encode as encodeJpeg } from "../../api/_jpeg.js";
// A photo's card copy (?op=photo_file&size=card), made as the server makes it.
import { cardOf } from "../../api/_photo.js";
// What a model is based on (supabase/model_bases.sql): a designer's list
// checked, and said, as the API checks and says it.
import { basesAsked, basesSaid } from "../../api/_bases.js";
// Who a comment names (@handle), read as the API reads it.
import { madeOf as madeSaid, mentionsIn } from "../../web/card.js";
// Times put in order as the API puts them: as times, never as text.
import { byTime, compareTimes } from "../../web/time-order.js";
// A model's parts as the API counts them (api/models.js), for Sam's own.
import { partsIn } from "../../api/models.js";
import { createHash } from "node:crypto";
import { gzipSync } from "node:zlib";

// The site's origin; STAND_IN_ORIGIN=https://design.test for a flow whose
// page needs a secure one (WebCodecs, which a kit's turn is recorded with:
// tools/web/postkit_flow.mjs). Read when this is first imported.
export const ORIGIN = process.env.STAND_IN_ORIGIN || "http://design.test";
export const DB = "https://stub.supabase.test";
export const MODEL_ID = "DesignAbc1";
// A Build together link the stand-in answers op=invite for (invitepage): a
// small tower of three colours, invited by a designer with a shown name.
export const INVITE_SECRET = "DesignInviteLink0123456789abcdef";
const INVITE_AT = (x, y, z) => [1, 0, 0, 0, 1, 0, 0, 0, 1, x, y, z];
const INVITE = { title: "Harbour crane", by: "Ada Brickwell", you: "", parts: 9,
  bricks: Array.from({ length: 9 }, (_, n) => ["3001", [4, 1, 14][n % 3], INVITE_AT((n % 3) * 80 - 80, 24 * Math.floor(n / 3), 0)]),
  meshes: {}, colours: { 4: ["Red", "c91a09", 255], 1: ["Blue", "0055bf", 255], 14: ["Yellow", "f2cd37", 255] }, root: "" };
export const HANDLE = "design-tester";
export const LIST_ID = "ListAbcde1";
export const EMAIL = "designer@example.com";

// The keys the pages and the handlers are given: nothing checks them.
const PUBLISHABLE = "stub-publishable";
const SECRET = "stub";
// 2100-01-01, as seconds and as milliseconds: a sign-in that never ends.
const FOREVER = 4102444800;

// ---------------------------------------------------------------------------
// The people.

const ROBIN = "11111111-1111-4111-8111-111111111111";
const SAM = "22222222-2222-4222-8222-222222222222";
const JO = "33333333-3333-4333-8333-333333333333";
const MIKA = "44444444-4444-4444-8444-444444444444";
const PRIYA = "55555555-5555-4555-8555-555555555555";
// An account with no profile, and one the site's owner took out.
const NOBODY = "66666666-6666-4666-8666-666666666666";
const SPAMMER = "77777777-7777-4777-8777-777777777777";
// Who is signed in.
const ME = SAM;

const PEOPLE = [
  { account: ROBIN, handle: HANDLE, name: "Robin Castell", email: "robin@example.com",
    bio: "I design castles and small mechanisms, built to be built. Every model here passed the app's tests before it went up.",
    created_at: "2026-03-02T10:00:00Z", last_sign_in: "2026-10-18T20:41:00Z" },
  { account: SAM, handle: "sam-builds", name: "Sam Okafor", email: EMAIL,
    bio: "Weekend builder: trams, trains and the town around them.",
    created_at: "2026-05-11T09:00:00Z", last_sign_in: "2026-10-19T08:12:00Z" },
  { account: JO, handle: "jo-bricks", name: "Jo Lindqvist", email: "jo@example.com",
    bio: "Mostly other people's castles, built in my own colours.", created_at: "2026-06-20T18:30:00Z",
    last_sign_in: "2026-10-17T21:05:00Z" },
  { account: MIKA, handle: "mika-mocs", name: "Mika Tanaka", email: "mika@example.com",
    bio: "Small mechs and starter sets.", created_at: "2026-04-08T12:00:00Z", last_sign_in: "2026-10-16T07:55:00Z" },
  { account: PRIYA, handle: "priya-plays", name: "Priya Raman", email: "priya@example.com",
    bio: "Space, rovers and anything with a turntable.", created_at: "2026-07-01T15:20:00Z",
    last_sign_in: "2026-10-18T11:30:00Z" },
];
const NO_PROFILE = [
  { account: NOBODY, email: "new-builder@example.com", created_at: "2026-10-12T10:00:00Z", last_sign_in: "2026-10-12T10:02:00Z" },
  { account: SPAMMER, email: "cheap-bricks@example.com", created_at: "2026-09-30T03:00:00Z", last_sign_in: "2026-10-01T03:10:00Z" },
];
// Who follows whom, and who shows whom they follow.
const FOLLOWS = [
  { follower: JO, followed: ROBIN, at: "2026-09-01T10:00:00Z" },
  { follower: PRIYA, followed: ROBIN, at: "2026-09-14T10:00:00Z" },
  { follower: MIKA, followed: ROBIN, at: "2026-10-02T10:00:00Z" },
  { follower: ROBIN, followed: MIKA, at: "2026-08-11T10:00:00Z" },
  { follower: ROBIN, followed: PRIYA, at: "2026-09-20T10:00:00Z" },
  { follower: SAM, followed: MIKA, at: "2026-09-12T10:00:00Z" },
  { follower: SAM, followed: PRIYA, at: "2026-10-01T10:00:00Z" },
  { follower: JO, followed: SAM, at: "2026-10-03T10:00:00Z" },
];
const SHOWS_FOLLOWS = new Set([ROBIN]);
// Who follows which collection (supabase/collection_follows.sql): Sam, Jo
// and Priya follow Robin's castles.
const LIST_FOLLOWS = [
  { follower: SAM, collection: "ListAbcde1", at: "2026-10-12T10:00:00Z" },
  { follower: JO, collection: "ListAbcde1", at: "2026-10-13T10:00:00Z" },
  { follower: PRIYA, collection: "ListAbcde1", at: "2026-10-14T09:00:00Z" },
];

// ---------------------------------------------------------------------------
// The models. Each as shared_models keeps it, with what is left out filled
// in: listed, published, a picture and a small one, CC BY.

function model(row) {
  return { has_image: true, has_thumb: true, published: true, listed: true, barred: false, test: false,
    remixed_from: null, description: null, tags: [], licence: "cc-by-4.0", kind: null, own_steps: true,
    technic: false, bytes: row.parts * 117, created_at: row.listed_at || row.updated_at, listed_at: null, ...row };
}

const MODELS = [
  // Its motions (supabase/motions.sql): two named by Robin, in English, and
  // one the app offered and Robin kept, which a copy says in its language
  // (web/card.js APP_MOTIONS, sitelang11).
  model({ id: MODEL_ID, owner: ROBIN, name: "Riverside Watchtower", author: "Robin Castell", parts: 412, steps: 6,
    kind: "castle", tags: ["castle", "tower", "medieval"], remixed_from: "DesignPar1",
    motions: ["Raise the portcullis", "Open the doors", "Hoist the banner on the top"],
    listed_at: "2026-09-28T09:05:00Z", updated_at: "2026-10-15T18:20:00Z",
    description: "A three-storey watchtower on a riverbank, with a portcullis that opens and a banner on top.\n\n"
      + "Built to be built: every step stands on its own, and the walls go up in the order you would lay them. "
      + "About an evening's build." }),
  model({ id: "DesignGea1", owner: ROBIN, name: "Two-Speed Gearbox", author: "Robin Castell", parts: 88, steps: 12,
    kind: "mechanism", technic: true, tags: ["gearbox", "technic", "mechanism"], licence: "cc-by-sa-4.0",
    listed_at: "2026-08-20T16:00:00Z", updated_at: "2026-08-22T09:30:00Z",
    description: "A compact two-speed gearbox you shift by hand, with a clutch gear between." }),
  model({ id: "DesignFox1", owner: ROBIN, name: "Little Red Fox", author: "Robin Castell", parts: 64, steps: 8,
    kind: "nature", tags: ["animal", "fox"], own_steps: false, has_thumb: false,
    listed_at: "2026-07-14T12:00:00Z", updated_at: "2026-07-14T12:00:00Z" }),
  model({ id: "DesignBrg1", owner: ROBIN, name: "Stone Footbridge", author: "Robin Castell", parts: 230, steps: 10,
    kind: "architecture", tags: ["bridge", "stone", "modular"], licence: "all-rights-reserved",
    has_image: false, has_thumb: false, listed_at: "2026-06-30T08:00:00Z", updated_at: "2026-06-30T08:00:00Z" }),
  model({ id: "GoneModel1", owner: ROBIN, name: "Old Keep", author: "Robin Castell", parts: 300, steps: 9,
    kind: "castle", published: false, listed: false, listed_at: "2026-04-01T10:00:00Z", updated_at: "2026-05-01T10:00:00Z" }),
  model({ id: "DesignPar1", owner: MIKA, name: "Gatehouse Starter", author: "Mika Tanaka", parts: 156, steps: 7,
    kind: "castle", tags: ["castle", "gate", "starter"], remixed_from: "MikaDraft1",
    listed_at: "2026-05-03T10:00:00Z", updated_at: "2026-05-03T10:00:00Z",
    description: "A small gatehouse to start a castle from." }),
  model({ id: "MikaDraft1", owner: MIKA, name: "Gatehouse sketch", author: "Mika Tanaka", parts: 120, steps: 5,
    kind: "castle", listed: false, updated_at: "2026-04-20T10:00:00Z" }),
  model({ id: "MikaRobot1", owner: MIKA, name: "Pocket Mech", author: "Mika Tanaka", parts: 120, steps: 9,
    kind: "robot", tags: ["mech", "robot"], listed_at: "2026-10-01T17:00:00Z", updated_at: "2026-10-01T17:00:00Z" }),
  model({ id: "MikaTram01", owner: MIKA, name: "Night Tram", author: "Mika Tanaka", parts: 352, steps: 14,
    kind: "vehicle", tags: ["tram", "night"], remixed_from: "SamModel01",
    listed_at: "2026-10-13T12:00:00Z", updated_at: "2026-10-13T12:00:00Z" }),
  model({ id: "DesignRmx1", owner: JO, name: "Watchtower at Dusk", author: "Jo Lindqvist", parts: 430, steps: 6,
    kind: "castle", tags: ["castle", "night"], remixed_from: MODEL_ID,
    listed_at: "2026-10-10T19:00:00Z", updated_at: "2026-10-10T19:00:00Z",
    description: "The watchtower in dark stone, with lamps lit." }),
  model({ id: "JoDraft001", owner: JO, name: "Watchtower, winter", author: "Jo Lindqvist", parts: 418, steps: 6,
    kind: "castle", listed: false, remixed_from: MODEL_ID, updated_at: "2026-10-11T19:00:00Z" }),
  model({ id: "PriyaDrft1", owner: PRIYA, name: "Tower test", author: null, parts: 405, steps: 6,
    kind: "castle", listed: false, remixed_from: MODEL_ID, updated_at: "2026-10-12T19:00:00Z" }),
  model({ id: "PriyaSpc01", owner: PRIYA, name: "Lunar Rover", author: "Priya Raman", parts: 1240, steps: 32,
    kind: "space", technic: true, tags: ["space", "rover", "moon"], listed_at: "2026-10-16T07:00:00Z",
    updated_at: "2026-10-16T07:00:00Z", description: "Six-wheeled, with a turntable mast and working suspension." }),
  model({ id: "SamModel01", owner: SAM, name: "Harbour Tram", author: "Sam Okafor", parts: 340, steps: 14,
    kind: "vehicle", tags: ["tram", "train", "town"], listed_at: "2026-09-12T10:00:00Z",
    updated_at: "2026-09-12T10:00:00Z", description: "A two-car harbour tram with a pantograph.",
    // Laid with the assistant, as its app said, and not shown (made_with_shown.sql).
    made_with: "assistant", made_with_shown: false }),
  model({ id: "SamModel02", owner: SAM, name: "Corner Bakery", author: null, parts: 610, steps: 22, kind: "town",
    tags: ["town", "modular"], listed: false, updated_at: "2026-10-08T10:00:00Z" }),
];

// [views, likes, builds], as model_stats counts them.
const STATS = {
  [MODEL_ID]: [1284, 96, 37], DesignGea1: [640, 51, 22], DesignFox1: [410, 33, 14], DesignBrg1: [220, 12, 4],
  DesignPar1: [890, 70, 41], MikaDraft1: [12, 0, 0], MikaRobot1: [300, 25, 11], MikaTram01: [80, 6, 1],
  DesignRmx1: [150, 18, 3], JoDraft001: [9, 0, 0], PriyaDrft1: [4, 0, 0], PriyaSpc01: [760, 88, 12],
  SamModel01: [512, 40, 9], SamModel02: [34, 0, 0],
};
// Whose newest version passed the app's four tests.
const TESTED = new Set([MODEL_ID, "DesignGea1", "DesignPar1", "PriyaSpc01", "SamModel01"]);

// A profile's page (api/people.js profilePage, supabase/profile_shows.sql):
// what Robin chose to show (two links, the watchtower across the top, three
// models pinned); Alex, new, with nothing yet; the house account,
// credited "Brickworks" as the live
// gallery's seven models are, which chose nothing; and Ines, with 60 models,
// every one of which her page reaches. The house's and Ines's are test
// models, which only a page asked with tests=1 shows: the gallery here is
// as it was.
const HOUSE = "88888888-8888-4888-8888-888888888888";
const INES = "99999999-9999-4999-8999-999999999999";
const ALEX = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa";
PEOPLE.push(
  { account: ALEX, handle: "new-here", name: "Alex Moreau", email: "alex@example.com", bio: null,
    created_at: "2026-10-21T09:00:00Z", last_sign_in: "2026-10-21T09:05:00Z" },
  { account: HOUSE, handle: "brickworks", name: "Brickworks", email: "house@example.com", bio: null,
    created_at: "2026-10-11T09:00:00Z", last_sign_in: "2026-10-13T09:00:00Z" },
  { account: INES, handle: "ines-many", name: "Ines Ferreira", email: "ines@example.com",
    bio: "Sixty small builds, one a week, each under a hundred parts.", created_at: "2025-11-02T09:00:00Z",
    last_sign_in: "2026-10-19T09:00:00Z" });
for (const [at, [name, kind, parts]] of [["Wizard's Tower", "castle", 9541], ["Sports Car", "vehicle", 412],
  ["Harbour Crane", "mechanism", 980], ["Lighthouse", "architecture", 640], ["Market Stall", "town", 210],
  ["Space Shuttle", "space", 1320], ["Steam Train", "vehicle", 760]].entries()) {
  MODELS.push(model({ id: `HouseMod0${at + 1}`, owner: HOUSE, name, author: "Brickworks", parts, steps: 12 + at, kind,
    tags: ["ai-designed"], test: true, listed_at: `2026-10-1${at}T10:00:00Z`, updated_at: `2026-10-1${at}T10:00:00Z`,
    description: "One of the studio's own models.",
    // The second's owner chose to say how it was made (made_with_shown.sql);
    // the rest say nothing of it.
    made_with_shown: at === 1 }));
}
for (let at = 1; at <= 60; at++) {
  const day = new Date(Date.UTC(2025, 10, 2) + at * 7 * 864e5).toISOString();
  MODELS.push(model({ id: `InesMod${String(at).padStart(3, "0")}`, owner: INES, name: `Small build ${at}`,
    author: "Ines Ferreira", parts: 20 + at, steps: 4, kind: "nature", test: true, has_thumb: at % 2 === 0,
    listed_at: day, updated_at: day }));
}
const SHOWS = [
  { account: ROBIN, links: ["https://robin-castell.example/castles", "https://www.flickr.com/photos/robin-castell"],
    banner: MODEL_ID, pins: ["DesignGea1", MODEL_ID, "DesignFox1"], updated_at: "2026-10-20T10:00:00Z" },
  { account: INES, links: [], banner: null, pins: ["InesMod003", "InesMod059"], updated_at: "2026-10-20T10:00:00Z" },
];

// The watchtower's two versions; every other model is its version 1.
const VERSIONS = [
  { model: MODEL_ID, n: 2, at: "2026-10-15T18:20:00Z", note: "A portcullis that opens, and a sixth step for the banner.",
    parts: 412, steps: 6, bytes: 48204, has_image: true, first_changed: 5, remixed_from_version: 1,
    changes: { added: [{ part: "3001", colour: 71, count: 8 }, { part: "2453b", colour: 72, count: 6 },
      { part: "4589", colour: 4, count: 2 }], removed: [{ part: "3004", colour: 71, count: 2 }],
    added_count: 16, removed_count: 2, added_in: [5, 6], removed_from: [5], steps_added: [6], steps_removed: [],
    steps_changed: [5], first: 5, compared: true, parts: 412, steps: 6 } },
  { model: MODEL_ID, n: 1, at: "2026-09-28T09:05:00Z", note: null, parts: 398, steps: 5, bytes: 46566,
    has_image: true, first_changed: null, remixed_from_version: 1, changes: null },
];

// Photos of real builds.
const PHOTOS = [
  { id: "PhotoAaa01", model: MODEL_ID, account: JO, words: "Built it with my own bricks, one swap in step 4.",
    width: 1200, height: 900, at: "2026-10-12T17:30:00Z" },
  { id: "PhotoBbb02", model: MODEL_ID, account: PRIYA, words: "Two evenings, and the portcullis really opens.",
    width: 1080, height: 1080, at: "2026-10-16T20:10:00Z" },
  { id: "PhotoCcc03", model: "DesignGea1", account: SAM, words: "Geared down one more step, for a slower crank.",
    width: 1200, height: 800, at: "2026-10-09T15:00:00Z" },
  { id: "PhotoDdd04", model: "PriyaSpc01", account: ROBIN, words: "The rover, with its wheels in tan.",
    width: 1200, height: 900, at: "2026-10-17T10:00:00Z" },
  { id: "PhotoEee05", model: "SamModel01", account: JO, words: "Ran it round the whole layout.",
    width: 1200, height: 675, at: "2026-10-14T19:10:00Z" },
].map((photo) => ({ hidden_at: null, removed_at: null, ...photo }));

// Comments, as model_comments keeps them.
const COMMENTS = [
  { id: 101, model: MODEL_ID, version: 1, step: 3, author: JO, at: "2026-10-02T14:12:00Z",
    body: "The arch in step 3 is lovely. I used a dark tan plate under it and it still lines up." },
  { id: 102, model: MODEL_ID, version: 2, step: null, author: ROBIN, at: "2026-10-15T19:02:00Z",
    body: "Thank you all. Version 2 adds the portcullis; step 6 is new, and step 5 moved two bricks." },
  { id: 103, model: MODEL_ID, version: 2, step: 5, author: PRIYA, at: "2026-10-17T08:40:00Z", edited_at: "2026-10-17T08:52:00Z",
    body: "Step 5 had me stuck for a minute: the hinge goes under the wall, not over. Lovely once it clicks." },
  { id: 104, model: "DesignGea1", version: 1, step: 2, author: JO, at: "2026-09-03T11:00:00Z",
    body: "Runs smoothly with the 8-tooth gear swapped for a 12. @sam-builds, your tram's bogies could use the same.",
    mentions: [SAM] },
  { id: 105, model: "SamModel01", version: 1, step: 2, author: PRIYA, at: "2026-10-16T09:30:00Z",
    body: "The pantograph is a clever trick." },
  { id: 106, model: "DesignRmx1", version: 1, step: null, author: NOBODY, at: "2026-10-18T02:00:00Z",
    body: "Cheap bricks, best prices, link in my profile" },
  { id: 107, model: MODEL_ID, version: 2, step: null, author: SPAMMER, at: "2026-10-16T03:00:00Z",
    body: "Buy bricks here", removed_at: "2026-10-16T09:00:00Z", removed_by: "admin" },
  // Replies (supabase/replies.sql): on their comment's version and step.
  { id: 108, model: MODEL_ID, version: 1, step: 3, author: ROBIN, at: "2026-10-03T08:20:00Z", parent: 101,
    body: "Dark tan under it is a good idea: I may put it in the next version." },
  { id: 109, model: MODEL_ID, version: 2, step: 5, author: ROBIN, at: "2026-10-17T09:05:00Z", parent: 103,
    body: "Thank you, Priya. I will add an arrow to step 5's page so nobody else gets stuck." },
  { id: 110, model: MODEL_ID, version: 2, step: 5, author: JO, at: "2026-10-17T12:30:00Z", parent: 103,
    body: "Same here, @priya-plays. Under, then it clicks.", mentions: [PRIYA] },
].map((comment) => ({ edited_at: null, hidden_at: null, removed_at: null, removed_by: null, parent: null, ...comment }));

// Collections, newest first, each with its models in the order they were added (newest first).
const LISTS = [
  { id: LIST_ID, owner: ROBIN, name: "Castles worth a weekend", public: true, updated_at: "2026-10-14T10:00:00Z",
    description: "Castles that take an evening or two, each tested to its last step.",
    models: [MODEL_ID, "DesignRmx1", "DesignPar1"] },
  { id: "ListSmall1", owner: ROBIN, name: "Small and quick", public: true, updated_at: "2026-10-01T10:00:00Z",
    description: null, models: ["DesignFox1", "MikaRobot1"] },
  { id: "SamListAa1", owner: SAM, name: "Castles to build", public: true, updated_at: "2026-10-17T10:00:00Z",
    description: "For the winter.", models: [MODEL_ID, "DesignBrg1", "DesignPar1"] },
  { id: "SamListBb2", owner: SAM, name: "Ideas for later", public: false, updated_at: "2026-10-10T10:00:00Z",
    description: null, models: ["PriyaSpc01", "MikaTram01"] },
];
const LIKES = [[SAM, "DesignGea1"], [SAM, "PriyaSpc01"], [JO, MODEL_ID], [PRIYA, MODEL_ID],
  // Robin shows on their profile which models they liked (CHOICES).
  [ROBIN, "PriyaSpc01"], [ROBIN, "MikaRobot1"], [ROBIN, "DesignPar1"]];
// When each was liked, newest last: the Likes tab is newest first.
const LIKED_AT = (at) => `2026-10-${String(10 + at).padStart(2, "0")}T12:00:00Z`;

// Pictures of their own as their avatars (supabase/avatars.sql): Robin and
// Priya chose one; everybody else's is made from their handle. Each a JPEG
// made here, a face-sized pattern of its own.
const AVATARS = [
  { account: ROBIN, id: "FaceRobin1", side: 200, colours: [[196, 78, 42], [242, 205, 55]] },
  { account: PRIYA, id: "FacePriya1", side: 200, colours: [[24, 96, 160], [87, 201, 126]] },
].map((one) => ({ ...one, bytes: Buffer.from(avatarPicture(one.side, one.colours)), was: "jpeg",
  at: "2026-10-20T10:00:00Z", removed_at: null, removed_why: null }));
// Who chose to show the models they liked.
const CHOICES = [{ account: ROBIN, shows_likes: true, updated_at: "2026-10-20T10:00:00Z" }];

/// A round head on a ground of two colours: what a person's picture of
/// themselves looks like at 24 px, enough to tell from the tile.
function avatarPicture(side, [ground, face]) {
  const data = new Uint8Array(side * side * 4);
  for (let y = 0; y < side; y++) {
    for (let x = 0; x < side; x++) {
      const at = (y * side + x) * 4;
      const head = Math.hypot(x - side / 2, y - side * 0.42) < side * 0.2;
      const shoulders = y > side * 0.68 && Math.hypot(x - side / 2, y - side * 1.05) < side * 0.42;
      const shade = 0.75 + 0.25 * (y / side);
      const [r, g, b] = head || shoulders ? face : ground.map((c) => Math.round(c * shade));
      data.set([r, g, b, 255], at);
    }
  }
  return encodeJpeg({ data, width: side, height: side }, 90).data;
}
/// A picture somebody might choose for their avatar: wider than it is tall,
/// a person a little off its middle, for the circle to be placed on.
export const PORTRAIT = (() => {
  const [w, h] = [720, 540];
  const data = new Uint8Array(w * h * 4);
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const head = Math.hypot(x - w * 0.58, y - h * 0.4) < h * 0.17;
      const body = y > h * 0.62 && Math.hypot(x - w * 0.58, y - h * 1.08) < h * 0.4;
      const sky = [70 + (x / w) * 60, 120 + (y / h) * 60, 190];
      data.set([...(head ? [233, 190, 160] : body ? [40, 60, 90] : sky.map(Math.round)), 255], (y * w + x) * 4);
    }
  }
  return Buffer.from(encodeJpeg({ data, width: w, height: h }, 90).data);
})();

/// handle -> avatar id, of those shown in public.
const facesNow = () => new Map(AVATARS.filter((one) => !one.removed_at && !ADMIN.barred.some((b) => b.account === one.account))
  .map((one) => [personOf(one.account)?.handle, one.id]).filter(([handle]) => handle));
const FAVOURITES = [[SAM, MODEL_ID], [SAM, "DesignGea1"], [SAM, "PriyaSpc01"]];

// What Sam's collection holds of each model, part for part ("Build with what
// I own"), and the collection itself.
const OWNED = { [MODEL_ID]: 301, DesignGea1: 70, DesignFox1: 64, DesignBrg1: 120, DesignPar1: 0, MikaRobot1: 120,
  MikaTram01: 330, DesignRmx1: 290, PriyaSpc01: 410, SamModel01: 340 };
const POOL = { lots: 214, pieces: 3120, unknown: 1 };
// What the stand-in's account owns (api/collection.js GET), which POOL counts.
const OWNED_SETS = { sets: [{ set: "10305-1", qty: 1, spares: 0 }, { set: "42115-1", qty: 1, spares: 0 }, { set: "60337-1", qty: 2, spares: 0 }],
  parts: [{ part: "3001", colour: 4, qty: 24 }], updated_at: "2026-10-17T09:30:00Z" };
// Its Claude connections (api/oauth.js ?op=connections).
const CONNECTIONS = [{ id: "5f0c7a52-8d0e-4f53-9b7e-2d1f3c4b5a69", client: "Claude", since: "2026-10-12T18:04:00Z",
  last_used: "2026-10-19T21:40:00Z" }];

// This week's pick, worked out (not chosen) from the past seven days.
const PICK = { model: MODEL_ID, week: { builds: 9, remixes: 1, tested: true, score: 34 } };
/// The owner's note on the pick, for a run that asks for it with
/// STAND_IN_PICK_NOTE=1 (oneroom's pictures): the pick then chosen by the owner.
const PICK_NOTED = () => process.env.STAND_IN_PICK_NOTE === "1";
const PICK_NOTE = "The tower's spiral stair is built from hinge plates nobody thinks of for that. Build it once and you will use the trick everywhere.";
// Today's featured model on the gallery's front (gallery362).
const FEATURED = "DesignPar1";
const WEEK = [
  { model: MODEL_ID, week: { builds: 9, remixes: 1, tested: true, score: 34 } },
  { model: "PriyaSpc01", week: { builds: 5, remixes: 0, tested: true, score: 20 } },
  { model: "DesignPar1", week: { builds: 4, remixes: 0, tested: true, score: 17 } },
  { model: "SamModel01", week: { builds: 2, remixes: 1, tested: true, score: 13 } },
  { model: "MikaRobot1", week: { builds: 3, remixes: 0, tested: false, score: 9 } },
];

// The past 30 days, as Top over this month weighs them: the week's, and
// what was built or remixed earlier in the month.
const MONTH = [
  ...WEEK,
  { model: "DesignGea1", week: { builds: 6, remixes: 0, tested: true, score: 23 } },
  { model: "DesignRmx1", week: { builds: 2, remixes: 0, tested: false, score: 6 } },
];

// A crowd of plain models behind the fixtures' (crowd(N), for
// gallery_flow.mjs): enough for the gallery to page and page again. None
// unless asked, so every other check draws the pages it always did.
let CROWD = [];
const CROWD_OWNERS = [ROBIN, MIKA, JO, PRIYA];
const CROWD_KINDS = ["castle", "space", "vehicle", "town", "robot", "nature"];
export function crowd(n) {
  CROWD = Array.from({ length: n }, (_, at) => model({ id: `Crowd${String(at + 1).padStart(5, "0")}`,
    owner: CROWD_OWNERS[at % CROWD_OWNERS.length], name: `Crowd model ${at + 1}`,
    author: personOf(CROWD_OWNERS[at % CROWD_OWNERS.length]).name, parts: 40 + at * 7, steps: 4,
    kind: CROWD_KINDS[at % CROWD_KINDS.length], tags: at % 5 === 0 ? ["ai-designed"] : [],
    // Every tenth's owner chose to say it was made with the assistant
    // (made_with_shown.sql); the other ai-designed half say nothing of it.
    made_with_shown: at % 10 === 0,
    listed_at: new Date(Date.parse("2026-06-01T12:00:00Z") - at * 3600 * 1000).toISOString(),
    updated_at: "2026-06-01T12:00:00Z" }));
}

// Whether supabase/gallery_tabs.sql is applied (applied(false): as before
// it is): gallery_models answers, and the list offers Top's windows, Made
// and Following.
let APPLIED = true;
export function applied(yes) {
  APPLIED = Boolean(yes);
}

// The gallery as brickworks.diy had it on 2026-10-22, with the house's
// profile as supabase/house.sql writes it, held here and nowhere else
// (liveCommunity(true), for first_steps_flow.mjs): the studio's seven
// models, credited Brickworks and described as live, and nobody else's;
// no likes, builds or photos yet. None unless asked.
let LIVE = false;
const LIVE_MODELS = [
  ["o3dLMc5A3Z", "A sports car, and its driver", "vehicle", ["car", "racing", "minifigure"], 187, 5, "2026-10-13T13:37:34Z",
    "A red sports car with white racing stripes and a black rear wing, and beside it its driver with a trophy and a nameplate."],
  ["cGHqpHnEFZ", "A small modular corner shop", "town", ["modular", "shop", "street", "minifigures"], 774, 57, "2026-10-13T13:37:37Z",
    "A corner building with a shop under a striped awning, a flat above and a cornice round the roof."],
  ["B6FhDpMowd", "A three-core heavy-lift rocket", "space", ["rocket", "launch pad", "minifigure"], 350, 9, "2026-10-13T13:37:39Z",
    "A heavy-lift rocket of three cores side by side on its launch mount, with the strongback tower beside it."],
  ["uoRqCfPWYJ", "A barn owl", "nature", ["owl", "bird", "sculpture"], 1037, 3, "2026-10-13T13:37:41Z",
    "A barn owl perched on a post, its white face and tan wings shaped in layers of bricks and slopes."],
  ["kfpYMjke5U", "A castle, from one sentence", "castle", ["castle", "medieval", "moat"], 2438, 72, "2026-10-13T13:37:44Z",
    "A stone castle with four corner towers, a gatehouse and a paved courtyard, ringed by a moat."],
  ["EzEXhtXE2C", "Wizard's Tower", "castle", ["tower", "wizard", "minifigures", "display"], 9541, 1324, "2026-10-13T13:37:46Z",
    "A black tower of four clustered piers, banded in grey and crowned with curved horns, with furnished rooms inside."],
  ["8eb6GRvnSV", "Orrery of the Sun and eight planets", "mechanism", ["orrery", "gears", "planets", "crank"], 494, 27, "2026-10-14T06:27:39Z",
    "A working orrery: one crank turns all eight planets round the Sun, each through a gear train of its own."],
].map(([id, name, kind, tags, parts, steps, at, description]) => model({ id, owner: HOUSE, name, author: "Brickworks", parts, steps,
  // house.sql's step 2: ai-designed on the end of each one's tags.
  kind, tags: [...tags, "ai-designed"], listed_at: at, updated_at: at, description }));
const LIVE_IDS = new Set(LIVE_MODELS.map((one) => one.id));
// What supabase/house.sql gives the house: its words, the castle across
// the top, three pinned; and each of the seven tagged ai-designed.
const HOUSE_SAYS = { bio: "The Brickworks studio's own account: its own models, and the collection From the LDraw library, real sets as LDraw's builders modelled them, each credited to them. Open one to build it step by step.",
banner: "kfpYMjke5U", pins: ["EzEXhtXE2C", "8eb6GRvnSV", "cGHqpHnEFZ"] };
export function liveCommunity(yes) {
  LIVE = Boolean(yes);
  const house = personOf(HOUSE);
  house.bio = LIVE ? HOUSE_SAYS.bio : null;
  for (let at = MODELS.length - 1; at >= 0; at -= 1) if (LIVE_IDS.has(MODELS[at].id)) MODELS.splice(at, 1);
  for (let at = SHOWS.length - 1; at >= 0; at -= 1) if (SHOWS[at].account === HOUSE) SHOWS.splice(at, 1);
  if (LIVE) {
    MODELS.push(...LIVE_MODELS);
    SHOWS.push({ account: HOUSE, links: [], banner: HOUSE_SAYS.banner, pins: HOUSE_SAYS.pins, updated_at: "2026-10-22T10:00:00Z" });
  }
}

// Sam's feed, as feed_of keeps its rows, newest first, and when it was last opened.
const FEED = [
  { kind: "comment", at: "2026-10-16T09:30:00Z", by: PRIYA, model: "SamModel01", name: "Harbour Tram", step: 2,
    comment: 105, said: "The pantograph is a clever trick." },
  { kind: "photo", at: "2026-10-16T20:10:00Z", by: PRIYA, model: MODEL_ID, name: "Riverside Watchtower", photo: "PhotoBbb02",
    words: "Two evenings, and the portcullis really opens.", yours: false },
  { kind: "model", at: "2026-10-16T07:00:00Z", by: PRIYA, model: "PriyaSpc01", name: "Lunar Rover" },
  { kind: "challenge", at: "2026-10-15T08:00:00Z", by: PRIYA, model: "PriyaSpc01", name: "Lunar Rover",
    title: "Off-world October", way: "assistant" },
  { kind: "photo", at: "2026-10-14T19:10:00Z", by: JO, model: "SamModel01", name: "Harbour Tram", photo: "PhotoEee05",
    words: "Ran it round the whole layout.", yours: true },
  // Put in a collection Sam follows (supabase/collection_follows.sql list_rows).
  { kind: "collection", at: "2026-10-14T10:00:00Z", by: ROBIN, model: "DesignPar1", name: "Gatehouse Starter",
    collection: LIST_ID, list_name: "Castles worth a weekend" },
  { kind: "remix", at: "2026-10-13T12:00:00Z", by: MIKA, model: "MikaTram01", name: "Night Tram", of_name: "Harbour Tram" },
  { kind: "version", at: "2026-10-05T16:00:00Z", by: MIKA, model: "DesignPar1", name: "Gatehouse Starter", version: 1,
    note: "Stronger hinges on the gate." },
  { kind: "model", at: "2026-10-01T17:00:00Z", by: MIKA, model: "MikaRobot1", name: "Pocket Mech" },
];
const FEED_SEEN = "2026-10-14T00:00:00Z";

// Sam's notifications (supabase/notifications.sql notification_list): what
// happened to the tram and the bakery, newest first; the tram's group
// opened since its photo, so only its newer rows are unread. And a level
// reached (supabase/achievements.sql), its group not opened yet; and the
// challenges (supabase/challenge_notices.sql): who won September's, which
// Sam voted in, read, and October's opening, not opened yet.
const NOTICES = [
  { kind: "achievement", at: "2026-10-16T12:00:00Z", on: null, track: "designer", level: 2, of: 6, reached: 3, next: 10,
    read: false },
  { kind: "likes", at: "2026-10-16T11:40:00Z", on: "SamModel01", model: "SamModel01", name: "Harbour Tram", likes: 12,
    day: "2026-10-16" },
  { kind: "comment", at: "2026-10-16T09:30:00Z", on: "SamModel01", by: PRIYA, model: "SamModel01", name: "Harbour Tram",
    step: 2, comment: 105, said: "The pantograph is a clever trick." },
  { kind: "mention", at: "2026-10-15T08:00:00Z", on: "DesignGea1", by: JO, model: "DesignGea1", name: "Two-Speed Gearbox",
    step: 2, parent: null, comment: 104,
    said: "Runs smoothly with the 8-tooth gear swapped for a 12. @sam-builds, your tram's bogies could use the same." },
  { kind: "photo", at: "2026-10-14T19:10:00Z", on: "SamModel01", by: JO, model: "SamModel01", name: "Harbour Tram",
    photo: "PhotoEee05", words: "Ran it round the whole layout.", yours: true },
  { kind: "remix", at: "2026-10-13T12:00:00Z", on: "SamModel01", by: MIKA, model: "MikaTram01", name: "Night Tram",
    of: "SamModel01", of_name: "Harbour Tram" },
  // The gallery made the bakery the week's pick (supabase/featured_notices.sql;
  // featuredtell): told once, under the bakery, read with it.
  { kind: "featured", at: "2026-10-05T00:07:00Z", on: "SamModel02", model: "SamModel02", name: "Corner Bakery",
    slot: "pick", day: "2026-10-05" },
  { kind: "result", at: "2026-10-02T09:00:00Z", on: "SamModel02", model: "SamModel02", name: "Corner Bakery", challenge: 3,
    title: "Main Street September", way: "hand", won: true, votes: 9 },
  { kind: "likes", at: "2026-10-01T20:15:00Z", on: "SamModel02", model: "SamModel02", name: "Corner Bakery", likes: 1,
    day: "2026-10-01" },
  { kind: "challenge_won", at: "2026-10-01T09:00:00Z", on: null, challenge: 2, title: "Castle September", ends_on: "2026-09-30",
    test: false, picked: false, read: true },
  { kind: "challenge_open", at: "2026-10-01T00:00:00Z", on: null, challenge: 3, title: "Off-world October", ends_on: "2026-10-31",
    test: false, read: false },
];
/// Sam's notifications with the tram featured today first, for a flow that
/// asks for it (state.featured_today: featured_flow.mjs), the day it runs:
/// every other flow's pages stay the same from run to run.
const noticesOf = (state) => (state?.featured_today !== true ? NOTICES : [
  { kind: "featured", at: new Date(Math.floor(Date.now() / 864e5) * 864e5 + 7 * 6e4).toISOString(), on: "SamModel01",
    model: "SamModel01", name: "Harbour Tram", slot: "featured", day: new Date().toISOString().slice(0, 10) },
  ...NOTICES]);

// This month's challenge (supabase/challenges.sql), open, two entries in
// each group. Sam voted for the rover with the assistant, so /challenge
// shows Vote for it, Your vote and You voted in this group; Sam's tram is
// not in it, so its page offers Sam the entry and its dialog.
const CHALLENGE = { id: 3, title: "Off-world October", brief: "Build something that goes where there are no roads, in under 1,500 parts.",
  starts_on: "2026-10-01", ends_on: "2026-10-31", state: "open", test: false, settled: false,
  rules: { most_parts: 1500, set: null, tested: true },
  entries: [[MODEL_ID, "hand"], ["MikaRobot1", "hand"], ["PriyaSpc01", "assistant"], ["DesignGea1", "assistant"]],
  you: { voted: { hand: null, assistant: "PriyaSpc01" }, entries: [] },
  // Its words in each language, as the console gives them (supabase/challenge_words.sql):
  // the pages say it in the visitor's; September's has none, and stays English, marked.
  words: {
    de: { title: "Oktober auf fremden Welten", brief: "Baue etwas, das dorthin fährt, wo es keine Straßen gibt, mit weniger als 1.500 Teilen." },
    fr: { title: "Octobre hors de ce monde", brief: "Construisez un engin qui va là où il n’y a pas de routes, en moins de 1 500 pièces." },
    es: { title: "Octubre en otros mundos", brief: "Construye algo que llegue adonde no hay carreteras, con menos de 1.500 piezas." },
  } };
// Between months (supabase/challenge_year.sql): what ran before, September's
// won by Robin's watchtower by hand, August's that nobody entered, and
// November's theme, told a month ahead from the owner's year of themes.
const PAST = [
  { id: 2, title: "Castle September", starts_on: "2026-09-01", ends_on: "2026-09-30", entries: 5,
    winners: [[MODEL_ID, "hand", 7]], rules: { most_parts: null, set_number: "6080-1", set_name: "King's Castle", tested: false },
    brief: "Build a castle from the parts of one set: King's Castle, 6080." },
  { id: 1, title: "Small and quick", starts_on: "2026-08-01", ends_on: "2026-08-31", entries: 0, winners: [],
    rules: { most_parts: 200, set_number: null, set_name: null, tested: false }, brief: "Anything at all, in 200 parts or fewer." },
];
const NEXT = { id: 4, title: "Winter village", brief: "A street of houses under snow: a bakery, a station, lights in the windows.",
  starts_on: "2026-11-01", ends_on: "2026-11-30", announced_at: "2026-10-01T00:00:00Z",
  words: {
    de: { title: "Winterdorf", brief: "Eine Straße mit Häusern unter Schnee: eine Bäckerei, ein Bahnhof, Licht in den Fenstern." },
    fr: { title: "Village d’hiver", brief: "Une rue de maisons sous la neige : une boulangerie, une gare, de la lumière aux fenêtres." },
    es: { title: "Pueblo de invierno", brief: "Una calle de casas bajo la nieve: una panadería, una estación, luces en las ventanas." },
  } };
const CHALLENGES_LISTED = [
  { id: NEXT.id, title: NEXT.title, test: false, starts_on: NEXT.starts_on, ends_on: NEXT.ends_on, announced_at: NEXT.announced_at,
    state: "upcoming", settled: false, rules: { most_parts: null, set_number: null, set_name: null, tested: false },
    entries: { hand: 0, assistant: 0 }, votes: { hand: 0, assistant: 0 }, winners: [] },
  { id: 5, title: "Ships and harbours", test: false, starts_on: "2026-12-01", ends_on: "2026-12-31",
    announced_at: "2026-10-31T00:00:00Z", state: "upcoming", settled: false,
    rules: { most_parts: null, set_number: null, set_name: null, tested: false },
    entries: { hand: 0, assistant: 0 }, votes: { hand: 0, assistant: 0 }, winners: [] },
  { id: 3, title: CHALLENGE.title, test: false, starts_on: CHALLENGE.starts_on, ends_on: CHALLENGE.ends_on, state: "open",
    settled: false, rules: { most_parts: 1500, set_number: null, set_name: null, tested: true },
    entries: { hand: 2, assistant: 2 }, votes: { hand: 5, assistant: 3 }, winners: [] },
  { id: 2, title: "Castle September", test: false, starts_on: "2026-09-01", ends_on: "2026-09-30", state: "ended",
    settled: true, rules: { most_parts: null, set_number: "6080-1", set_name: "King's Castle", tested: false },
    entries: { hand: 4, assistant: 1 }, votes: { hand: 11, assistant: 2 },
    winners: [{ way: "hand", model: MODEL_ID, name: "Riverside Watchtower", votes: 7 }] },
];

// How Sam's own models did in the last 30 days, for their eyes only
// (designer_mine). What is in all is read from the rest of the world.
const DESIGNS = { days: 30, since: "2026-09-20", counted_from: "2026-10-19",
  recent: { SamModel01: { opens: 128, builds: 4, remixes: 1, comments: 1 }, SamModel02: { opens: 6, builds: 0, remixes: 0, comments: 0 } } };

// The site's owner's page: what only /admin shows.
const ADMIN = {
  accounts: 128, signed_in_this_week: 41, connectors: 17,
  connectors_of: { [ROBIN]: [2, "2026-10-18T20:44:00Z"], [SAM]: [1, "2026-10-19T08:15:00Z"] },
  reports: [
    { id: 41, model: "DesignBrg1", reason: "copied", at: "2026-10-18T21:14:00Z", contact: "set-owner@example.com",
      note: "This looks like the bridge from a set I own; the steps are copied page for page." },
    { id: 42, model: "DesignRmx1", comment: 106, reason: "spam", at: "2026-10-18T06:30:00Z", note: null, contact: null },
    { id: 43, model: MODEL_ID, photo: "PhotoBbb02", reason: "personal", at: "2026-10-17T12:00:00Z",
      note: "There is a name on a box in the background.", contact: null },
    { id: 44, handle: "mika-mocs", reason: "trademark", at: "2026-10-16T09:00:00Z", note: "The bio names a company's mark.", contact: null },
    { id: 45, collection: "ListSmall1", reason: "spam", at: "2026-10-15T09:00:00Z", note: null, contact: null },
  ],
  barred: [{ account: SPAMMER, at: "2026-10-02T10:00:00Z", reason: "Spam listings, three times" }],
  choices: [{ pick: 7, model: "SamModel02", chosen_at: "2026-10-18T10:00:00Z", until: "2026-10-25T10:00:00Z", test: false }],
};

// ---------------------------------------------------------------------------
// Reading the world, as the database's functions read it.

// supabase/achievements.sql's ladders, in its order, and the weekly quick
// build's streak (supabase/challenge_prompts.sql).
const LADDERS = [["designer", [1, 3, 10, 25, 50, 100]], ["built", [1, 10, 50, 100, 500, 1000]],
  ["builder", [1, 5, 10, 25, 50]], ["remixed", [1, 5, 25, 100]], ["tested", [1, 5, 10, 25]], ["challenger", [1, 3, 6, 12]],
  ["streak", [2, 4, 8, 13, 26, 52]]];

const ID = /^[A-Za-z0-9]{10}$/;
const personOf = (account) => PEOPLE.find((one) => one.account === account) || null;
/// Whom [text], written by [writer], names among the stand-in's people, as
/// comment_mention keeps them: profiles, not its writer, at most three.
const namedIn = (text, writer) => mentionsIn(text).map((handle) => PEOPLE.find((one) => one.handle === handle))
  .filter((one) => one && one.account !== writer).slice(0, 3).map((one) => one.account);
const personNamed = (handle) => PEOPLE.find((one) => one.handle === String(handle || "").toLowerCase()) || null;
const modelOf = (id) => MODELS.find((one) => one.id === id) || CROWD.find((one) => one.id === id) || null;
const shownModel = (id) => {
  const found = modelOf(id);
  return found && found.published && !found.barred ? found : null;
};
const emailOf = (account) => [...PEOPLE, ...NO_PROFILE].find((one) => one.account === account)?.email || null;
const named = (account) => {
  const one = personOf(account);
  return one ? { handle: one.handle, name: one.name } : null;
};
const remixesOf = (id) => MODELS.filter((one) => one.remixed_from === id && one.published);
const statsOf = (id) => STATS[id] || [0, 0, 0];
const newestOf = (id) => Math.max(1, ...VERSIONS.filter((one) => one.model === id).map((one) => one.n));
const scoreOf = (m) => statsOf(m.id)[2] * 3 + remixesOf(m.id).length * 2 + (TESTED.has(m.id) ? 5 : 0);
const likedBy = (account, id) => LIKES.some(([who, what]) => who === account && what === id);
/// The models [account] liked that the gallery shows, newest like first.
const likedOf = (account, tests = false) => LIKES.map(([who, id], at) => ({ who, m: modelOf(id), at: LIKED_AT(at) }))
  .filter(({ who, m }) => who === account && m && m.published && m.listed && !m.barred && (tests || !m.test))
  .sort(newestFirst("at")).map(({ m }) => m);
const keptBy = (account, id) => FAVOURITES.some(([who, what]) => who === account && what === id);
const listOf = (id) => LISTS.find((one) => one.id === id) || null;
const newestFirst = (key) => byTime(key, { newest: true });

/// directory_card: a model as every list gives it.
function card(m) {
  const [views, likes, builds] = statsOf(m.id);
  const owner = personOf(m.owner);
  return { id: m.id, name: m.name, author: m.author, parts: m.parts, has_image: m.has_image, has_thumb: m.has_thumb,
    listed_at: m.listed_at, updated_at: m.updated_at, kind: m.kind, tags: m.tags, licence: m.licence,
    steps: m.steps, own_steps: m.own_steps, technic: m.technic, views, likes, builds,
    remixes: remixesOf(m.id).length, by: m.author !== null && owner ? { handle: owner.handle, name: owner.name } : null,
    tested: TESTED.has(m.id), ...(APPLIED ? { comments: commentsOn(m.id) } : {}),
    // What moves in it and its motions' names, as motions.sql's card gives them.
    moves: m.moves ?? null, motions: m.motions ?? null,
    ...(m.made_with !== undefined ? { made_with: m.made_with } : {}),
    ...(m.made_with_shown !== undefined ? { made_with_shown: m.made_with_shown } : {}) };
}

/// How many comments a visitor may read on [id]'s page (gallery_tabs.sql
/// directory_card): not removed, not hidden, by nobody taken out.
const commentsOn = (id) => COMMENTS.filter((one) => one.model === id && !one.removed_at && !one.hidden_at
  && !ADMIN.barred.some((barred) => barred.account === one.author)).length;

/// How a model was made: as its app said (made_with.sql), else as its tags
/// say (web/card.js madeOf); with the assistant only where its owner chose
/// to say so (made_with_shown.sql), by hand every other.
const madeOf = (m) => (m.made_with_shown === true && (m.made_with ? m.made_with !== "hand"
  : (m.tags || []).some((tag) => tag === "ai-designed" || tag === "brickify")) ? "assistant" : "hand");

/// directory_model: a model's page, with the line it came from and its listed remixes.
function modelPage(id) {
  const m = modelOf(id);
  if (!m || !m.published) return null;
  const from = [];
  for (let up = modelOf(m.remixed_from); up && up.published && from.length < 8; up = modelOf(up.remixed_from)) {
    from.push(up.listed && !up.barred ? { id: up.id, name: up.name, author: up.author } : { id: null, by_link: true });
  }
  const remixes = remixesOf(id).filter((one) => one.listed && !one.barred).sort(newestFirst("listed_at"));
  return { ...card(m), description: m.description, listed: m.listed, from, remixes_listed: remixes.map(card) };
}

// What each remix changed from the version it was copied from
// (supabase/remix_changes.sql), as api/_remix.js keeps it: the watchtower at
// dusk against the watchtower's version 1. A row a publish or a flow
// writes is kept until the stand-in stops, as the table keeps it.
const REMIX_CHANGES = [
  { model: "DesignRmx1", n: 1, against: MODEL_ID, against_n: 1, inferred: false, added: 36, removed: 4, moved: 2,
    recoloured: 120, turned: 1, parts_was: 398, parts_now: 430, shown: null, at: "2026-10-10T19:00:05Z" },
];
const remixCounts = (id) => {
  const r = REMIX_CHANGES.find((one) => one.model === id);
  return r ? { added: r.added, removed: r.removed, moved: r.moved, recoloured: r.recoloured, turned: r.turned,
    parts_was: r.parts_was, parts_now: r.parts_now, n: r.n, against: r.against, against_n: r.against_n, inferred: r.inferred,
    drawn: r.shown !== null && r.shown !== undefined } : null;
};

/// remix_tree: what a model came from and what was remixed from it, three
/// levels down, each with its changes (supabase/remix_changes.sql).
function remixTree(id) {
  const m = modelOf(id);
  if (!m || !m.published) return null;
  const up = [];
  for (let at = m, depth = 1; at && at.published && at.remixed_from && depth <= 8; depth += 1) {
    const p = modelOf(at.remixed_from);
    if (!p || !p.published) break;
    const g = modelOf(p.remixed_from);
    up.push(p.listed && !p.barred ? { id: p.id, name: p.name, author: p.author, depth, has_image: p.has_image,
      has_thumb: p.has_thumb, updated_at: p.updated_at, changes: remixCounts(p.id),
      from: g ? (g.published && g.listed && !g.barred ? { id: g.id, name: g.name, author: g.author } : { id: null, by_link: true }) : null }
      : { id: null, by_link: true, depth });
    at = p;
  }
  const shown = (c) => c.published && c.listed && !c.barred && (!c.test || m.test) && c.id !== m.id;
  const down = [];
  let level = remixesOf(id).filter(shown).sort(newestFirst("listed_at")).slice(0, 24).map((c) => ({ c, parent: id }));
  for (let depth = 1; depth <= 3 && level.length; depth += 1) {
    for (const { c, parent } of level) down.push({ ...card(c), parent, depth, changes: remixCounts(c.id) });
    level = level.flatMap(({ c }) => remixesOf(c.id).filter(shown).sort(newestFirst("listed_at")).slice(0, 12).map((k) => ({ c: k, parent: c.id })));
  }
  return { changes: remixCounts(id), up, down };
}

/// Who a flow's own models are by (addModel).
export const OWNERS = { ROBIN, SAM, JO, MIKA, PRIYA };

/// A model a flow adds for itself (tools/web/remix_flow.mjs), as the
/// fixtures' are; and the file it shares (useFileOf).
export function addModel(row) {
  const made = model(row);
  MODELS.push(made);
  return made;
}

/// A fixture's name changed for a while (tools/web/model_page_flow.mjs: a
/// long one wraps its title to two lines); gives back the name it had.
export function renameModel(id, name) {
  const row = MODELS.find((one) => one.id === id);
  const was = row.name;
  row.name = name;
  return was;
}

/// What a remix changed, as kept here (a flow reads it back).
export const remixChangesOf = (id) => REMIX_CHANGES.find((one) => one.model === id) || null;

/// What a search's words find: each word the start of one of the model's.
function wordsMatch(m, words) {
  const own = `${m.name} ${m.author || ""} ${(m.tags || []).join(" ")} ${m.description || ""}`.toLowerCase()
    .split(/[^\p{L}\p{N}]+/u);
  return words.every((word) => own.some((one) => one.startsWith(word)));
}

/// directory_models: a page of cards, as the query asks (api/_directory.js listQuery).
function listModels(query = {}) {
  const hidden = query.private === true;
  let rows;
  if (query.collection) rows = (listOf(query.collection)?.models || []).map(modelOf);
  else if (query.favourites) rows = FAVOURITES.filter(([who]) => who === query.favourites).map(([, id]) => modelOf(id));
  else rows = [...MODELS, ...CROWD].filter((one) => !query.owner || (one.owner === query.owner && one.author !== null));
  rows = rows.filter((one) => one && one.published && !one.barred && (one.listed || hidden) && (!one.test || query.tests)
    && (!LIVE || LIVE_IDS.has(one.id)));
  const words = String(query.words || "").split("&").map((one) => one.trim().replace(/:\*$/, "")).filter(Boolean);
  if (words.length) rows = rows.filter((one) => wordsMatch(one, words));
  if (query.kind) rows = rows.filter((one) => one.kind === query.kind);
  if (query.least) rows = rows.filter((one) => one.parts >= query.least);
  if (query.most) rows = rows.filter((one) => one.parts <= query.most);
  if (query.own_steps) rows = rows.filter((one) => one.own_steps);
  if (query.technic) rows = rows.filter((one) => one.technic);
  if (query.tested) rows = rows.filter((one) => TESTED.has(one.id));
  if (query.tag) rows = rows.filter((one) => (one.tags || []).includes(query.tag));
  const owned = (one) => ({ pieces: one.parts, have: Math.min(OWNED[one.id] || 0, one.parts) });
  if (query.buildable) rows = rows.filter((one) => owned(one).have >= one.parts);
  if (query.made) rows = rows.filter((one) => madeOf(one) === query.made);
  if (query.following) {
    const followed = new Set(FOLLOWS.filter((one) => one.follower === query.following).map((one) => one.followed));
    rows = rows.filter((one) => followed.has(one.owner) && one.author !== null);
  }
  const sort = query.sort || "newest";
  // Top over a time: what the week's or the month's builds and remixes
  // say, the rest left out (gallery_tabs.sql gallery_models).
  if (query.days && sort === "top") {
    const span = new Map((query.days <= 7 ? WEEK : MONTH).map((one) => [one.model, one.week.score]));
    rows = rows.filter((one) => span.has(one.id)).sort((a, b) => span.get(b.id) - span.get(a.id));
    const skip = Number(query.skip) || 0;
    return rows.slice(skip, skip + (Number(query.size) || 25)).map((one) => ({ ...card(one), ...(query.pool ? { owned: owned(one) } : {}) }));
  }
  const counted = { views: 0, likes: 1, builds: 2 };
  if (sort === "newest") rows.sort(newestFirst("listed_at"));
  else if (sort in counted) rows.sort((a, b) => statsOf(b.id)[counted[sort]] - statsOf(a.id)[counted[sort]]);
  else if (sort === "remixes") rows.sort((a, b) => remixesOf(b.id).length - remixesOf(a.id).length);
  else if (sort === "top") rows.sort((a, b) => scoreOf(b) - scoreOf(a) || compareTimes(b.listed_at, a.listed_at));
  else if (sort === "owned") rows.sort((a, b) => owned(b).have / b.parts - owned(a).have / a.parts);
  const skip = Number(query.skip) || 0;
  const size = Number(query.size) || 25;
  return rows.slice(skip, skip + size).map((one) => ({ ...card(one), ...(query.pool ? { owned: owned(one) } : {}) }));
}

function collectionCount(id, hidden) {
  return (listOf(id)?.models || []).map(modelOf)
    .filter((one) => one && one.published && !one.barred && (one.listed || hidden) && !one.test).length;
}

/// collection_page: a list, and who made it.
function collectionPage(id) {
  const list = listOf(id);
  if (!list) return null;
  return { id: list.id, name: list.name, description: list.description, public: list.public, owner: list.owner,
    updated_at: list.updated_at, by: named(list.owner), count: collectionCount(id, false), all: collectionCount(id, true) };
}

/// profile_page: a profile's counts and its public lists.
function profilePage(handle, tests = false) {
  const person = personNamed(handle);
  if (!person) return null;
  const theirs = listModels({ owner: person.account, size: 1000, tests });
  return { handle: person.handle, name: person.name, bio: person.bio, since: person.created_at,
    models: theirs.length, likes: theirs.reduce((sum, one) => sum + one.likes, 0),
    collections: LISTS.filter((list) => list.owner === person.account && list.public).sort(newestFirst("updated_at"))
      .map((list) => ({ id: list.id, name: list.name, description: list.description, count: collectionCount(list.id, false) })) };
}

/// The photos that may be shown, newest first.
const photosWhere = (test) => PHOTOS.filter((one) => !one.removed_at && !one.hidden_at && !LIVE && test(one)).sort(newestFirst("at"));

/// achievement_levels: [account]'s number and level on each track, as
/// designer_page counts them; challenges entered are this month's and
/// those whose winner is theirs. [] for nobody and one taken out.
function achievementLevels(account, tests = false) {
  const person = personOf(account);
  if (!person || ADMIN.barred.some((one) => one.account === account)) return [];
  const earned = designerPage(person.handle, tests);
  const entered = new Set([...CHALLENGE.entries.filter(([model]) => modelOf(model)?.owner === account).map(() => CHALLENGE.id),
    ...PAST.filter((one) => one.winners.some(([model]) => modelOf(model)?.owner === account)).map((one) => one.id)]);
  const numbers = { designer: earned.models, built: earned.builds, remixed: earned.remixes, tested: earned.tested,
    builder: photosWhere((one) => one.account === account && shownModel(one.model)?.listed).length, challenger: entered.size,
    streak: 0 };
  return LADDERS.map(([track, steps]) => {
    const n = numbers[track];
    const level = steps.filter((step) => step <= n).length;
    return { track, n, level, of: steps.length, reached: level ? steps[level - 1] : null, next: steps[level] ?? null };
  });
}

/// designer_page: what a designer's models earned, for anybody.
function designerPage(handle, tests = false) {
  const person = personNamed(handle);
  if (!person) return null;
  const theirs = listModels({ owner: person.account, size: 1000, tests });
  const ids = new Set(theirs.map((one) => one.id));
  const comments = COMMENTS.filter((one) => ids.has(one.model) && !one.removed_at && !one.hidden_at && one.author !== person.account);
  const photos = photosWhere((one) => ids.has(one.model) && one.account !== person.account);
  const cards = {};
  for (const one of comments) cards[one.model] = { comments: (cards[one.model]?.comments || 0) + 1 };
  return { models: theirs.length, builds: theirs.reduce((sum, one) => sum + one.builds, 0),
    remixes: theirs.reduce((sum, one) => sum + one.remixes, 0), comments: comments.length,
    tested: theirs.filter((one) => one.tested).length, likes: theirs.reduce((sum, one) => sum + one.likes, 0),
    builders: new Set(photos.map((one) => one.account)).size, cards,
    photos: photos.slice(0, 12).map((one) => ({ id: one.id, model: one.model, model_name: modelOf(one.model).name,
      words: one.words, width: one.width, height: one.height, at: one.at, by: named(one.account) })) };
}

/// follow_state: a profile's follows, as [asker] sees them. [askAge]: the
/// asker has not answered the age question yet.
function followState(asker, handle, askAge = false) {
  const person = personNamed(handle);
  if (!person) return null;
  const mine = asker === person.account;
  const trouble = !asker ? "sign_in" : mine ? "yourself" : askAge ? "ask_first" : null;
  return { handle: person.handle, followers: FOLLOWS.filter((one) => one.followed === person.account).length,
    following: FOLLOWS.filter((one) => one.follower === person.account).length, shows: SHOWS_FOLLOWS.has(person.account),
    you_follow: Boolean(asker) && FOLLOWS.some((one) => one.follower === asker && one.followed === person.account),
    mine, trouble };
}

/// list_follow_state: a public collection's follows, as [asker] sees them.
function listFollowState(asker, id, askAge = false) {
  const list = listOf(id);
  if (!list || !list.public) return null;
  const mine = asker === list.owner;
  const trouble = !asker ? "sign_in" : mine ? "yourself" : askAge ? "ask_first" : null;
  return { id: list.id, followers: LIST_FOLLOWS.filter((one) => one.collection === id).length,
    you_follow: Boolean(asker) && LIST_FOLLOWS.some((one) => one.follower === asker && one.collection === id), mine, trouble };
}

/// collection_directory (supabase/collection_directory.sql): a page of the
/// public collections with a model in the gallery, the one updated last
/// first (its models' times are not kept here), or the most followed.
function collectionDirectory({ sort = "recent", page = 1, size = 24 } = {}) {
  const shown = LISTS.filter((list) => list.public && collectionCount(list.id, false) > 0)
    .map((list) => ({ id: list.id, name: list.name, description: list.description, count: collectionCount(list.id, false),
      followers: LIST_FOLLOWS.filter((one) => one.collection === list.id).length, added: list.updated_at, by: named(list.owner) }))
    .sort((a, b) => (sort === "followed" ? b.followers - a.followers : 0) || compareTimes(b.added, a.added));
  const size_ = Math.min(Math.max(Number(size) || 24, 1), 48);
  const page_ = Math.max(Number(page) || 1, 1);
  return { sort: sort === "followed" ? "followed" : "recent", page: page_, size: size_, total: shown.length,
    rows: shown.slice((page_ - 1) * size_, page_ * size_) };
}

/// model_lists: the public collections a model in the gallery is in, the
/// one it was put in last first (the newest-updated list, here).
function modelLists(id, most = 12) {
  const m = shownModel(id);
  const lists = m && m.listed ? LISTS.filter((list) => list.public && list.models.includes(id)).sort(newestFirst("updated_at")) : [];
  return { count: lists.length, lists: lists.slice(0, most).map((list) => ({ id: list.id, name: list.name,
    count: collectionCount(list.id, false), by: named(list.owner) })) };
}

/// follow_list: whom a profile follows, when it chose to show it.
function followList(handle) {
  const person = personNamed(handle);
  if (!person) return null;
  const shows = SHOWS_FOLLOWS.has(person.account);
  return { shows, people: shows ? FOLLOWS.filter((one) => one.follower === person.account).sort(newestFirst("at"))
    .map((one) => named(one.followed)).filter(Boolean) : [] };
}

/// share_tests: the mark each tested model's newest version passed.
function testRows() {
  return [...TESTED].map((id) => {
    const m = modelOf(id);
    const newest = newestOf(id);
    const version = VERSIONS.find((one) => one.model === id && one.n === newest);
    return { model: id, n: newest, at: version?.at || m.updated_at, app: "0.9.4", parts: version?.parts || m.parts,
      steps: version?.steps || m.steps, passed: true, cleared_at: null, cleared_why: null,
      tests: { stands: { ok: true, why: "every step stands on the ground plate" },
        steps: { ok: true, why: "each step can be reached from the one before" },
        parts: { ok: true, why: "every part is made in the colour it is placed in" },
        whole: { ok: true, why: "every part touches the model" } } };
  });
}

// ---------------------------------------------------------------------------
// The database, as PostgREST answers the handlers (server side).

const TABLES = {
  shared_models: () => MODELS,
  people: () => PEOPLE.map(({ email, last_sign_in, ...row }) => row),
  share_versions: () => VERSIONS,
  share_tests: testRows,
  build_photos: () => PHOTOS,
  model_stats: () => Object.entries(STATS).map(([id, [views, likes, builds]]) => ({ model: id, views, likes, builds })),
  model_collections: () => LISTS.map(({ models, ...row }) => row),
  model_collection_items: () => LISTS.flatMap((list) => list.models.map((id) => ({ collection: list.id, model: id }))),
  collection_sets: () => [],
  model_likes: () => LIKES.map(([account, id]) => ({ account, model: id })),
  model_favourites: () => FAVOURITES.map(([account, id]) => ({ account, model: id })),
  model_comments: () => COMMENTS,
  follows: () => FOLLOWS,
  barred_models: () => [],
  barred_accounts: () => ADMIN.barred,
  profile_shows: () => SHOWS,
  profile_avatars: () => AVATARS.map(({ bytes: file, colours, ...row }) => ({ ...row, bytes: file.length })),
  profile_choices: () => CHOICES,
  remix_changes: () => REMIX_CHANGES,
  // The village and its founding builders (supabase/village.sql,
  // founders.sql): empty until a flow asks for the street (useVillage).
  village_houses: () => VILLAGE,
  founders: () => FOUNDERS_ROWS,
  // A remix's thanks line (hostdesk, supabase/hostdesk.sql): Jo's watchtower thanks Robin, on both pages.
  remix_thanks: () => [{ model: "DesignRmx1", words: "Thanks to @robin-castell for the arches: I only added the night.", at: "2026-10-10T19:00:00Z" }],
};

// ---------------------------------------------------------------------------
// The village (api/_village.js), for tools/web/village_flow.mjs: five first
// houses, each the guide's eight parts with its own roof, published by link
// (not listed, so no gallery list or profile count changes), four by people
// with profiles and one by somebody with none ("a builder"); three of them
// founding builders. Asked for by useVillage, so no other flow's fixtures move.
const VILLAGE = [];
const FOUNDERS_ROWS = [];
/// The guide's house (src/ui/first_build.gd HOUSE) with a roof of [roof], on
/// the baseplate the studio laid under it (which the village leaves out).
export const HOUSE_TEXT = (roof) => ["0 FILE my-first-house.ldr", "0 My first house", "0 Name: my-first-house.ldr",
  "1 2 0 4 0 1 0 0 0 1 0 0 0 1 3811.dat", "1 15 0 -20 0 1 0 0 0 1 0 0 0 1 3001.dat", "1 15 0 -20 40 1 0 0 0 1 0 0 0 1 3001.dat",
  "1 15 -10 -44 20 0 0 1 0 1 0 -1 0 0 3001.dat", "1 15 30 -44 20 0 0 1 0 1 0 -1 0 0 3001.dat",
  `1 ${roof} -10 -68 10 1 0 0 0 1 0 0 0 1 3039.dat`, `1 ${roof} 30 -68 10 1 0 0 0 1 0 0 0 1 3039.dat`,
  `1 ${roof} -10 -68 30 -1 0 0 0 1 0 0 0 -1 3039.dat`, `1 ${roof} 30 -68 30 -1 0 0 0 1 0 0 0 -1 3039.dat`, ""].join("\n");
export const VILLAGE_HOUSES = [
  { id: "VillHouse1", owner: SAM, roof: 4, at: "2026-12-08T10:00:00Z", founder: 1 },
  { id: "VillHouse2", owner: JO, roof: 1, at: "2026-12-09T15:30:00Z", founder: 2 },
  { id: "VillHouse3", owner: NOBODY, roof: 14, at: "2026-12-10T09:10:00Z", founder: 3 },
  { id: "VillHouse4", owner: MIKA, roof: 2, at: "2026-12-11T18:45:00Z", founder: null },
  { id: "VillHouse5", owner: PRIYA, roof: 25, at: "2026-12-12T08:20:00Z", founder: null },
];
// The house's own first house (villageseed): plot no. 1, put there by the
// site's account before anyone moved in, so the village never opens empty.
export const HOUSES_FIRST = { id: "VillHouse0", owner: HOUSE, roof: 4, at: "2026-12-07T09:00:00Z" };
const housesModel = () => {
  if (modelOf(HOUSES_FIRST.id)) return;
  MODELS.push(model({ id: HOUSES_FIRST.id, owner: HOUSE, name: "The first house", author: "Brickworks", parts: 8, steps: 8,
    listed: false, listed_at: null, updated_at: HOUSES_FIRST.at, created_at: HOUSES_FIRST.at }));
  FILES.set(HOUSES_FIRST.id, HOUSE_TEXT(HOUSES_FIRST.roof));
};
/// The village a flow asks for: "street" (the five houses above), "house"
/// (only the house's own on plot no. 1) or "empty" (nobody yet: the street
/// still drawn, its first plot waiting). Asked again, the village is that one.
export function useVillage(mode = "street") {
  VILLAGE.length = 0;
  FOUNDERS_ROWS.length = 0;
  if (mode === "house") {
    housesModel();
    VILLAGE.push({ id: 1, plot: 1, account: HOUSE, model: HOUSES_FIRST.id, test: false, placed_at: HOUSES_FIRST.at, hidden_by: null });
    return;
  }
  if (mode !== "street") return;
  VILLAGE_HOUSES.forEach((one, k) => {
    if (!modelOf(one.id)) {
      MODELS.push(model({ id: one.id, owner: one.owner, name: "My first house", author: null, parts: 8, steps: 8,
        listed: false, listed_at: null, updated_at: one.at, created_at: one.at }));
      FILES.set(one.id, HOUSE_TEXT(one.roof));
    }
    VILLAGE.push({ id: k + 1, plot: k + 1, account: one.owner, model: one.id, test: false, placed_at: one.at, hidden_by: null });
    if (one.founder) FOUNDERS_ROWS.push({ account: one.owner, no: one.founder, act: "house", test: false, earned_at: one.at });
  });
}

/// /api/share?op=village as api/_village.js villageList answers it, from the
/// street above (the browser's ask: the home's row and the feed's posts).
function villageSaid() {
  const shown = VILLAGE.filter((row) => row.hidden_by === null && modelOf(row.model)?.published);
  const houses = shown.map((row) => {
    const who = PEOPLE.find((one) => one.account === row.account);
    const no = FOUNDERS_ROWS.find((one) => one.account === row.account)?.no || null;
    return { plot: row.plot, model: row.model, name: modelOf(row.model).name, at: row.placed_at,
      by: who ? { name: who.name, handle: who.handle } : null, founder: no, thumb: `/m/${row.model}.webp?v=1` };
  }).sort((a, b) => Date.parse(b.at) - Date.parse(a.at));
  // The builders who have a house: the house's own not counted (villageseed);
  // the plot the next house takes and the founding number next (uxaudit16 #7).
  return { count: houses.filter((one) => one.by?.handle !== "brickworks").length, houses: houses.slice(0, 8),
    next: VILLAGE.reduce((top, row) => Math.max(top, Number(row.plot) || 0), 0) + 1,
    founders: FOUNDERS_ROWS.length, founder_next: founderNextHere() };
}

/// The number the next founding builder gets, as api/_village.js founderNext
/// reads it: one past the highest given, null past 100.
function founderNextHere() {
  const most = FOUNDERS_ROWS.filter((one) => !one.test).reduce((top, one) => Math.max(top, Number(one.no) || 0), 0);
  return most < 100 ? most + 1 : null;
}

// What the watchtower is based on (supabase/model_bases.sql): a set built
// from, and work elsewhere changed, under its remix line. A list its
// designer saves here is kept until the stand-in stops, as the table
// keeps it, so the page the server makes says it after.
const BASES = [
  { model: MODEL_ID, n: 1, how: "alternate", set_number: "6080-1", url: null, title: null, author: null, licence: null },
  { model: MODEL_ID, n: 2, how: "changed", set_number: null, url: "https://example.org/river-tower",
    title: "A river tower, with its water gate", author: "Mira Holm", licence: "CC BY 4.0" },
];

// Talk's threads (supabase/talk.sql talk_threads_of), newest first.
const TALK_THREADS = [
  { id: 41, board: "show", title: "Riverside Watchtower, my first castle", said: "Built it over a weekend: the gate opens and the drawbridge folds.",
    by: { name: "Robin Castell", handle: HANDLE }, at: "2026-11-20T10:00:00Z", replies: 3, last_at: "2026-11-21T09:00:00Z",
    last_by: { name: "Sam Ortiz", handle: "sam-builds" }, model: { id: MODEL_ID, name: "Riverside Watchtower", has_image: true, has_thumb: true, updated_at: "2026-10-01T00:00:00Z" } },
  { id: 40, board: "help", title: "How do I hinge a roof at 45 degrees?", said: "Every hinge I try leaves a gap at the ridge.",
    by: { name: "Sam Ortiz", handle: "sam-builds" }, at: "2026-11-19T10:00:00Z", replies: 1, last_at: "2026-11-19T12:00:00Z",
    last_by: { name: "Robin Castell", handle: HANDLE } },
  { id: 39, board: "ideas", title: "A train that runs on the gallery's tracks", said: "",
    by: { name: "Robin Castell", handle: HANDLE }, at: "2026-11-18T10:00:00Z", replies: 0, last_at: "2026-11-18T10:00:00Z" },
];

// The functions the handlers call (rpc/<name>), each with what it was sent.
const RPC = {
  // supabase/model_bases.sql
  model_bases_of: ({ model_ids }) => BASES.filter((row) => (model_ids || []).includes(row.model)),
  set_based: ({ set_number }) => [...new Set(BASES.filter((row) => String(row.set_number).toLowerCase()
    === String(set_number).toLowerCase()).map((row) => row.model))].map((id) => ({ ...card(modelOf(id)),
    based: BASES.find((row) => row.model === id).how })),
  directory_model: ({ model_id }) => modelPage(model_id),
  // supabase/remix_changes.sql
  remix_tree: ({ model_id }) => remixTree(model_id),
  // supabase sitemap_pages: every listed model's page (people and
  // collections have none here).
  sitemap_pages: () => ({ models: MODELS.filter((m) => m.published && m.listed && !m.barred && !m.test)
    .map((m) => ({ id: m.id, updated_at: m.updated_at })), people: [], collections: [] }),
  directory_models: ({ query }) => listModels(query || {}),
  gallery_models: ({ query }) => listModels(query || {}),
  profile_page: ({ wanted, tests }) => profilePage(wanted, tests === true),
  collection_page: ({ list }) => collectionPage(list),
  collection_count: ({ list, private: hidden }) => collectionCount(list, hidden === true),
  designer_page: ({ wanted, tests }) => designerPage(wanted, tests === true),
  // supabase/achievements.sql: nothing new is reached here, so none is told.
  achievement_levels: ({ account, tests }) => achievementLevels(account, tests === true),
  achievement_mark: () => 0,
  achievement_read: () => ({ read: 0 }),
  // supabase/challenge_notices.sql
  challenge_read: () => ({ read: true }),
  // supabase/challenge_words.sql: each asked for that has words.
  challenge_words: ({ ids }) => Object.fromEntries([CHALLENGE, NEXT].filter((one) => (ids || []).map(Number).includes(one.id))
    .map((one) => [String(one.id), one.words])),
  // The challenge shown now (challenge_page), which a model's page reads to
  // say it is entered, with Cheer (cheers, api/_challenges.js enteredIn):
  // this month's, kept open three weeks past today's date so its line has
  // days left, and its entries but the watchtower, whose page
  // model_page_flow reads with Like as it always was. The pages' own
  // /api/people?op=challenge is answered by challengePage, not by this.
  challenge_page: ({ tests }) => (tests ? {} : { id: CHALLENGE.id, title: CHALLENGE.title, brief: CHALLENGE.brief,
    starts_on: CHALLENGE.starts_on, ends_on: new Date(Date.now() + 21 * 864e5).toISOString().slice(0, 10), state: "open",
    test: false, settled: false, winners: [],
    entries: CHALLENGE.entries.filter(([id]) => id !== MODEL_ID).map(([model, way], at) => ({ model, way,
      at: `2026-10-0${at + 2}T10:00:00Z`, keeps: true, votes: null, card: null })) }),
  // A challenge's own head for /challenge?id=N (api/_challenges.js
  // challengePageHtml): this month's, or one that ran.
  challenge_page_at: ({ challenge_id }) => {
    const one = [CHALLENGE, ...PAST].find((it) => it.id === Number(challenge_id));
    return one ? { id: one.id, title: one.title, brief: one.brief, starts_on: one.starts_on, ends_on: one.ends_on,
      state: one === CHALLENGE ? CHALLENGE.state : "ended", test: false, entries: [], winners: [] } : {};
  },
  follow_state: ({ asker, wanted }) => followState(asker || null, wanted),
  follow_list: ({ wanted }) => followList(wanted),
  // supabase/collection_follows.sql
  list_follow_state: ({ asker, list }) => listFollowState(asker || null, list),
  // supabase/collection_directory.sql
  collection_directory: (query) => collectionDirectory(query || {}),
  // supabase/lists.sql (lists1): a list's items in its order (its models as
  // kept here, no sets), their cards, and the directory counting sets too.
  list_items: ({ list, private: hidden }) => (listOf(list)?.models || []).map(modelOf)
    .filter((m) => m && m.published && !m.barred && (m.listed || hidden === true) && !m.test)
    .map((m) => ({ kind: "model", key: m.id, at: m.updated_at, position: null })),
  list_model_cards: ({ list, models, private: hidden }) => (models || []).map(modelOf)
    .filter((m) => m && (listOf(list)?.models || []).includes(m.id) && m.published && !m.barred && (m.listed || hidden === true))
    .map(card),
  list_directory: (query) => {
    const said = collectionDirectory(query || {});
    return { ...said, rows: said.rows.map((row) => ({ ...row, models: row.count, sets: 0 })) };
  },
  model_lists: ({ model, most }) => modelLists(model, most || 12),
  follow_choice: ({ account }) => ({ shows_follows: SHOWS_FOLLOWS.has(account) }),
  shown_publicly: ({ account }) => !ADMIN.barred.some((one) => one.account === account),
  // supabase/trust.sql: everybody here said 13 or over (age_of); a test
  // account is a Resend test address.
  trust_may_go_public: () => true,
  trust_is_test_account: ({ account }) => /@resend\.dev$/i.test(emailOf(account) || ""),
  is_barred: ({ account }) => ADMIN.barred.some((one) => one.account === account),
  model_tested: ({ model_id }) => TESTED.has(model_id),
  // supabase/avatars.sql
  avatars_of: ({ handles }) => [...facesNow()].filter(([handle]) => (handles || []).includes(handle))
    .map(([handle, avatar]) => ({ handle, avatar })),
  profile_likes: ({ whose, size = 25, skip = 0, tests = false }) => likedOf(whose, tests).slice(skip, skip + size).map(card),
  profile_likes_count: ({ whose, tests = false }) => likedOf(whose, tests).length,
  age_of: () => ({ ask: false, over_13: true, asked_at: "2026-10-18T10:00:00Z" }),
  may_act: () => true,
  may_publish: () => true,
  may_list: () => true,
  count_view: () => true,
  gallery_pick: () => ({ pick: null, chosen: false, until: null, week: PICK.week, card: card(modelOf(PICK.model)) }),
  // supabase/pick_notes.sql (oneroom): the owner's note on a pick they
  // chose, only for a run that asks for it (PICK_NOTED), so every other
  // page is as it was: the pick worked out, with no note.
  gallery_pick_note_now: () => (PICK_NOTED() ? { pick: 1, model: PICK.model, name: modelOf(PICK.model)?.name || "", note: PICK_NOTE,
    chosen_at: "2026-12-11T09:00:00Z", until: "2099-12-18T09:00:00Z", owner: ROBIN } : null),
  gallery_pick_note_of: ({ p_model }) => (PICK_NOTED() && p_model === PICK.model ? { pick: 1, note: PICK_NOTE, until: "2099-12-18T09:00:00Z" } : null),
  // supabase/talk.sql: Talk's boards, a page of threads (Show and tell's
  // about the stand-in's model, with its picture), and what is said under
  // the models (listkit: Talk's pages drawn here, for layout_audit.mjs).
  talk_threads_of: ({ p_board }) => ({ more: true, threads: TALK_THREADS.filter((one) => !p_board || one.board === p_board) }),
  talk_board_counts: () => ({ show: 2, help: 1, ideas: 1, challenges: 0, news: 0 }),
  talk_talking: () => [],
  // Last month's winner (CHALLENGES_LISTED), on its card and its designer's page.
  challenge_wins: ({ owner, models }) => (owner === ROBIN || (models || []).includes(MODEL_ID)
    ? [{ challenge: 2, title: "Castle September", ends_on: "2026-09-30", way: "hand", model: MODEL_ID,
      name: "Riverside Watchtower", votes: 7 }] : []),
};

/// A JSON answer, as fetch gives it.
const reply = (status, value) => new Response(value === undefined ? null : JSON.stringify(value),
  { status, headers: { "content-type": "application/json" } });

// What was asked that is not here: said once each, as the database says it
// of a table or a function that is not there (404), which the handlers read
// as a file not applied yet.
const unknown = new Set();
function notHere(what) {
  if (!unknown.has(what)) {
    unknown.add(what);
    console.warn(`design stand-in: nothing holds ${what}; answered 404, as for a table not there`);
  }
  return reply(404, { code: "PGRST205", message: `Could not find ${what}` });
}

/// Two column values as Postgres ranks them: numbers as numbers, a
/// timestamptz or a date as the moment it is, and other text as text.
const STAMP = /^\d{4}-\d{2}-\d{2}([T ]\d{2}:\d{2}(:\d{2}(\.\d+)?)?)?(Z|[+-]\d{2}(:?\d{2})?)?$/;
function ranked(x, y) {
  if (typeof x === "number" && typeof y === "number") return x - y;
  if (STAMP.test(String(x ?? "")) && STAMP.test(String(y ?? ""))) return compareTimes(x, y);
  return String(x ?? "").localeCompare(String(y ?? ""));
}

/// One PostgREST filter (eq., in., is., gte., not.is. ...) on one value.
function passes(value, filter) {
  if (filter.startsWith("not.")) return !passes(value, filter.slice(4));
  const at = filter.indexOf(".");
  const op = filter.slice(0, at);
  const arg = filter.slice(at + 1);
  const text = value === null || value === undefined ? null : String(value);
  const compare = () => (Number.isFinite(Number(value)) && Number.isFinite(Number(arg))
    ? Number(value) - Number(arg) : ranked(text, arg));
  if (op === "eq") return text === arg;
  if (op === "neq") return text !== arg;
  if (op === "in") return arg.replace(/^\(|\)$/g, "").split(",").map((one) => one.replace(/^"|"$/g, "")).includes(text);
  if (op === "is") return arg === "null" ? text === null : text === arg;
  if (op === "gt") return text !== null && compare() > 0;
  if (op === "gte") return text !== null && compare() >= 0;
  if (op === "lt") return text !== null && compare() < 0;
  if (op === "lte") return text !== null && compare() <= 0;
  return true;
}

/// Rows of a table as a query string asks for them: filtered, ordered, cut
/// short and only the columns named. An embedded table (name(columns)) is
/// left out.
function chosen(rows, params) {
  const words = new Set(["select", "order", "limit", "offset", "on_conflict"]);
  let out = rows.filter((row) => [...params].every(([key, filter]) => words.has(key) || passes(row[key], filter)));
  const order = params.get("order");
  if (order) {
    const keys = order.split(",").map((one) => one.split("."));
    out = [...out].sort((a, b) => {
      for (const [key, way] of keys) {
        const diff = ranked(a[key], b[key]);
        if (diff) return way === "desc" ? -diff : diff;
      }
      return 0;
    });
  }
  const offset = Number(params.get("offset")) || 0;
  out = out.slice(offset, params.has("limit") ? offset + Number(params.get("limit")) : undefined);
  const select = params.get("select");
  if (!select || select === "*") return out;
  const columns = [];
  let depth = 0;
  let word = "";
  for (const c of `${select},`) {
    if (c === "(") depth += 1;
    if (c === ")") depth -= 1;
    if (c === "," && depth === 0) {
      if (!word.includes("(")) columns.push(word.trim());
      word = "";
    } else {
      word += c;
    }
  }
  return out.map((row) => Object.fromEntries(columns.map((key) => [key, row[key] ?? null])));
}

function rest(where, init) {
  const path = where.pathname.slice("/rest/v1/".length);
  const method = String(init.method || "GET").toUpperCase();
  if (path.startsWith("rpc/")) {
    const run = RPC[path.slice(4)];
    if (!run || (path === "rpc/gallery_models" && !APPLIED)) return notHere(path);
    let body = {};
    try {
      body = init.body ? JSON.parse(init.body) : {};
    } catch {
      body = {};
    }
    const said = run(body || {});
    return reply(200, said === undefined ? null : said);
  }
  const table = TABLES[path];
  if (!table) return notHere(path);
  if (method === "GET" || method === "HEAD") {
    // A visitor's read (the publishable key alone): row security shows only
    // what is published.
    const visitor = !new Headers(init.headers || {}).get("authorization");
    const rows = table().filter((row) => !(visitor && path === "shared_models" && !row.published));
    return reply(200, chosen(rows, where.searchParams));
  }
  // What a remix changed: kept, by its model, as the table keeps it.
  if (path === "remix_changes" && method === "POST") {
    const row = JSON.parse(init.body || "{}");
    const at = REMIX_CHANGES.findIndex((one) => one.model === row.model);
    if (at >= 0) REMIX_CHANGES[at] = { ...REMIX_CHANGES[at], ...row };
    else REMIX_CHANGES.push(row);
    return reply(201, undefined);
  }
  if (path === "remix_changes" && method === "DELETE") {
    const gone = chosen(REMIX_CHANGES, where.searchParams);
    for (const row of gone) REMIX_CHANGES.splice(REMIX_CHANGES.indexOf(row), 1);
    return new Response(null, { status: 204 });
  }
  // A write: taken as done, and kept nowhere.
  const asked = String(new Headers(init.headers || {}).get("prefer") || "");
  if (method === "POST") return reply(201, asked.includes("return=representation") ? [JSON.parse(init.body || "{}")] : undefined);
  return new Response(null, { status: 204 });
}

// The pictures and the files the buckets hold: a pixel of each kind, and a
// model of three bricks, for any model that has them.
const PIXEL_PNG = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=";
const PIXEL_WEBP = "UklGRiQAAABXRUJQVlA4IBgAAAAwAQCdASoBAAEAAwA0JaQAA3AA/vuUAAA=";
export const BRICKS = "0 FILE model.ldr\n0 Author: Brickworks\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n0 STEP\n"
  + "1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\n0 STEP\n1 1 0 -48 0 1 0 0 0 1 0 0 0 1 3003.dat\n0 STEP\n";

// What every shared model's file is: the three bricks, or a real model a
// flow names (tools/web/arview_flow.mjs, the room's GLB of the example car).
let modelText = BRICKS;
export function useModelFile(text) {
  modelText = String(text || BRICKS);
}
// A file of a model's own, by its link (or "<link>.v<n>" for an older
// version), where a flow gives one (tools/web/remix_flow.mjs): a remix and
// its original are two files.
const FILES = new Map();
export function useFileOf(name, text) {
  FILES.set(name, String(text));
}

// The LDraw library's shelf as the store keeps it (api/_omr_credit.js
// storeIndex): one set, King's Castle, modelled for LDraw's Official Model
// Repository, its file the three bricks, its pictures a pixel.
const LDRAW_SHELF = { models: [{ id: "omr-6080-1", set: "6080-1", name: "King's Castle", theme: "Castle", year: 1984, parts: 3,
  box: 0, file: "library/omr/6080-1.mpd", cover: "library/covers/omr-6080-1.webp", author: "Stefan Frenz",
  licence: "CCAL 2.0", page: "https://library.ldraw.org/omr/sets/9" }] };

function storage(where, init) {
  const method = String(init.method || "GET").toUpperCase();
  // A part's geometry, as the store keeps it: this checkout's own, for the
  // pictures the server draws from parts (the village's, api/_village.js).
  const mesh = /^\/storage\/v1\/object\/public\/parts\/([0-9a-f]{20})\.lbm$/.exec(where.pathname);
  if (mesh && method === "GET") {
    const file = fileURLToPath(new URL(`../../assets/generated/parts/${mesh[1]}.lbm`, import.meta.url));
    return existsSync(file) ? new Response(readFileSync(file), { status: 200 }) : new Response("", { status: 404 });
  }
  const shelved = /^\/storage\/v1\/object\/public\/parts\/(library\/[A-Za-z0-9/._-]+)$/.exec(where.pathname);
  if (shelved && method === "GET") {
    const [, path] = shelved;
    if (path === "library/index.json") return new Response(JSON.stringify(LDRAW_SHELF), { status: 200, headers: { "content-type": "application/json" } });
    if (path === LDRAW_SHELF.models[0].file) return new Response(BRICKS, { status: 200, headers: { "content-type": "text/plain" } });
    if (path.endsWith(".webp")) return new Response(Buffer.from(PIXEL_WEBP, "base64"), { status: 200, headers: { "content-type": "image/webp" } });
    return new Response("", { status: 404 });
  }
  const face = /^\/storage\/v1\/object\/avatars\/([A-Za-z0-9]{10})\.jpg$/.exec(where.pathname);
  if (face) {
    const one = AVATARS.find((row) => row.id === face[1] && !row.removed_at);
    return method === "GET" && one ? new Response(one.bytes, { status: 200, headers: { "content-type": "image/jpeg" } })
      : reply(400, { error: "not_found", message: "Object not found" });
  }
  const found = /^\/storage\/v1\/object\/([a-z-]+)\/([A-Za-z0-9]{10})(\.v\d+)?\.(png|webp|mpd)$/.exec(where.pathname);
  if (method !== "GET" || !found || !modelOf(found[2])?.published) return reply(400, { error: "not_found", message: "Object not found" });
  const [, , id, older, kind] = found;
  const m = modelOf(id);
  if ((kind === "png" && !m.has_image) || (kind === "webp" && !m.has_thumb)) return reply(400, { error: "not_found" });
  const own = FILES.get(`${id}${older || ""}`) ?? FILES.get(id);
  const bytes = kind === "mpd" ? Buffer.from(own ?? modelText) : Buffer.from(kind === "png" ? PIXEL_PNG : PIXEL_WEBP, "base64");
  return new Response(bytes, { status: 200, headers: { "content-type": { png: "image/png", webp: "image/webp", mpd: "text/plain" }[kind] } });
}

let realFetch = null;

/// The database answered from here, for this process, once.
function standIn() {
  if (realFetch) return;
  realFetch = globalThis.fetch;
  globalThis.fetch = async (input, init = {}) => {
    const asked = typeof input === "string" || input instanceof URL ? String(input) : input.url;
    if (asked.startsWith(`${DB}/rest/v1/`)) return rest(new URL(asked), init);
    if (asked.startsWith(`${DB}/storage/v1/`)) return storage(new URL(asked), init);
    return realFetch(input, init);
  };
}

// ---------------------------------------------------------------------------
// The pages the server makes.

// As relay_server.mjs's MAPPED, which is as deploy.sh writes them for Vercel.
const PAGES = [
  [/^\/m\/([A-Za-z0-9]{10})\/?$/, "share", "page"],
  [/^\/m\/([A-Za-z0-9]{10})[.]png$/, "share", "image"],
  [/^\/m\/([A-Za-z0-9]{10})[.]cutout[.]png$/, "share", "cutout"],
  [/^\/m\/([A-Za-z0-9]{10})()[.]cutout[.](webp)$/, "share", "cutout"],
  [/^\/m\/([A-Za-z0-9]{10})[.]webp$/, "share", "thumb"],
  [/^\/m\/([A-Za-z0-9]{10})\/embed\/?$/, "share", "embed"],
  [/^\/oembed\/?$/, "share", "oembed"],
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})\/?$/, "share", "page"],
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})[.]png$/, "share", "image"],
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})[.]cutout[.]png$/, "share", "cutout"],
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})[.]cutout[.](webp)$/, "share", "cutout"],
  [/^\/m\/([A-Za-z0-9]{10})[.]mpd$/, "share", "file"],
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})[.]mpd$/, "share", "file"],
  [/^\/m\/([A-Za-z0-9]{10})()\/parts[.](json|xml|csv)$/, "share", "parts"],
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})\/parts[.](json|xml|csv)$/, "share", "parts"],
  [/^\/m\/([A-Za-z0-9]{10})()\/parts-(pab|pab-[1-9][0-9]{0,2})[.]csv$/, "share", "parts"],
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})\/parts-(pab|pab-[1-9][0-9]{0,2})[.]csv$/, "share", "parts"],
  [/^\/m\/([A-Za-z0-9]{10})\/scene[.]json$/, "share", "scene"],
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})\/scene[.]json$/, "share", "scene"],
  [/^\/m\/([A-Za-z0-9]{10})\/room[.]json$/, "share", "room"],
  // What a remix changed, for its 3D view (api/_remix.js).
  [/^\/m\/([A-Za-z0-9]{10})\/changes[.]json$/, "share", "changes"],
  [/^\/m\/([A-Za-z0-9]{10})\/v\/([1-9][0-9]{0,5})\/room[.]json$/, "share", "room"],
  [/^\/u\/([a-z0-9-]{3,24})\/?$/, "people", "page"],
  [/^\/c\/([A-Za-z0-9]{10})\/?$/, "people", "list_page"],
  // Talk's lists and the page to start a thread (api/_talk.js), as deploy.sh routes them.
  [/^\/talk\/?$/, "people", "talk_page"],
  [/^\/talk\/b\/(show|help|ideas|challenges|news)\/?$/, "people", "talk_board"],
  [/^\/talk\/new\/?$/, "people", "talk_new"],
  [/^\/(de|fr|es)\/talk\/?$/, "people", "talk_page_lang"],
  // A challenge's link (/challenge?id=N), its head the challenge's own.
  [/^\/challenge\/?$/, "people", "challenge_page"],
  [/^\/(de|fr|es)\/challenge\/?$/, "people", "challenge_page_lang"],
  // A LEGO® set's page (api/_sets.js), from this checkout's catalogue, and
  // in each language the site has; its parts list from the set's shard.
  [/^\/library\/set\/([A-Za-z0-9][A-Za-z0-9.-]{0,29})\/parts[.](json|xml|csv)$/, "share", "catalog_parts"],
  [/^\/library\/set\/([A-Za-z0-9][A-Za-z0-9.-]{0,29})\/?$/, "share", "catalog_set"],
  [/^\/(de|fr|es)\/library\/set\/([A-Za-z0-9][A-Za-z0-9.-]{0,29})\/?$/, "share", "catalog_set_lang"],
  // The sitemap, with every listed model in it, and the sets' sitemaps, in
  // English and in each language.
  [/^\/sitemap[.]xml$/, "share", "sitemap"],
  [/^\/sitemaps\/index[.]xml$/, "share", "sitemap_index"],
  [/^\/sitemaps\/sets-(?:(de|fr|es)-)?([1-9][0-9]{0,2})[.]xml$/, "share", "sitemap_sets"],
  // A model's page in each language the site has (/de/m/<id>, /de/m/<id>/v/<n>),
  // and the sitemap of those copies.
  [/^\/(de|fr|es)\/m\/([A-Za-z0-9]{10})(?:\/v\/([1-9][0-9]{0,5}))?\/?$/, "share", "page_lang"],
  [/^\/sitemaps\/models-(de|fr|es)[.]xml$/, "share", "sitemap_models"],
  // The minifigures' sitemaps, and a minifigure's page in each language (seoaudit).
  [/^\/sitemaps\/figs-(?:(de|fr|es)-)?([1-9][0-9]{0,2})[.]xml$/, "share", "sitemap_figs"],
  [/^\/(?:(de|fr|es)\/)?library\/fig\/(fig-[0-9]{6})\/?$/, "share", "catalog_fig"],
  // A model's card for another site's page, a person's page and a set of the
  // LDraw library's (its pictures, file, parts and scene from the shelf
  // above), each in a language too.
  [/^\/(de|fr|es)\/m\/([A-Za-z0-9]{10})\/embed\/?$/, "share", "embed_lang"],
  [/^\/(de|fr|es)\/u\/([a-z0-9-]{3,24})\/?$/, "people", "page_lang"],
  // A public collection, in a language too.
  [/^\/(de|fr|es)\/c\/([A-Za-z0-9]{10})\/?$/, "people", "list_page_lang"],
  [/^\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})\/?$/, "share", "set"],
  [/^\/(de|fr|es)\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})\/?$/, "share", "set_lang"],
  [/^\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})[.](?:(cutout|cover)[.])?webp$/, "share", "set_cover"],
  [/^\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})[.]mpd$/, "share", "set_file"],
  [/^\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})\/parts[.](json|xml|csv)$/, "share", "set_parts"],
  [/^\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})\/scene[.]json$/, "share", "set_scene"],
  [/^\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})\/room[.]json$/, "share", "set_room"],
  // The village (api/_village.js), as deploy.sh routes it: its page, its
  // 3D scene and its pictures, a house ringed.
  [/^\/village\/?$/, "share", "village_page"],
  [/^\/(de|fr|es)\/village\/?$/, "share", "village_page_lang"],
  [/^\/village\/scene[.]json$/, "share", "village_scene"],
  [/^\/village[.]png$/, "share", "village_picture"],
  [/^\/village\/([1-9][0-9]{0,5})[.]png$/, "share", "village_picture_house"],
  // A model's or a set's steps on a page of their own (api/_steps_page.js), in each language too.
  [/^\/m\/([A-Za-z0-9]{10})\/steps\/?$/, "share", "steps"],
  [/^\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})\/steps\/?$/, "share", "set_steps"],
  [/^\/(de|fr|es)\/m\/([A-Za-z0-9]{10})\/steps\/?$/, "share", "steps_lang"],
  [/^\/(de|fr|es)\/library\/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})\/steps\/?$/, "share", "set_steps_lang"],
];

/// Which handler makes [pathname], and what it is asked. A path under /m/,
/// /u/ or /c/ that is not one goes to the same handler with what it has,
/// for its own page saying there is nothing there.
function routeOf(pathname) {
  for (const [pattern, name, op] of PAGES) {
    const found = pattern.exec(pathname);
    if (!found) continue;
    if (op === "catalog_set") return { name, query: { op, set: found[1] } };
    if (op === "catalog_parts") return { name, query: { op, set: found[1], as: found[2] } };
    if (op === "sitemap" || op === "sitemap_index") return { name, query: { op } };
    if (op === "sitemap_sets" || op === "sitemap_figs") return { name, query: { op, n: found[2], ...(found[1] ? { lang: found[1] } : {}) } };
    if (op === "catalog_fig") return { name, query: { op, fig: found[2], ...(found[1] ? { lang: found[1] } : {}) } };
    if (op === "catalog_set_lang") return { name, query: { op: "catalog_set", set: found[2], lang: found[1] } };
    if (op === "page_lang" && name === "share") {
      return { name, query: { op: "page", id: found[2], lang: found[1], ...(found[3] ? { v: found[3] } : {}) } };
    }
    if (op === "sitemap_models") return { name, query: { op, lang: found[1] } };
    if (op === "embed_lang") return { name, query: { op: "embed", id: found[2], lang: found[1] } };
    if (op === "page_lang") return { name, query: { op: "page", handle: found[2], lang: found[1] } };
    if (op === "list_page_lang") return { name, query: { op: "list_page", id: found[2], lang: found[1] } };
    if (op === "talk_page") return { name, query: { op } };
    if (op === "talk_page_lang") return { name, query: { op: "talk_page", lang: found[1] } };
    if (op === "talk_board") return { name, query: { op: "talk_page", board: found[1] } };
    if (op === "talk_new") return { name, query: { op: "talk_page", new: "1" } };
    if (["village_page", "village_scene", "village_picture"].includes(op)) return { name, query: { op } };
    if (op === "village_page_lang") return { name, query: { op: "village_page", lang: found[1] } };
    if (op === "village_picture_house") return { name, query: { op: "village_picture", house: found[1] } };
    if (op === "challenge_page") return { name, query: { op } };
    if (op === "challenge_page_lang") return { name, query: { op: "challenge_page", lang: found[1] } };
    if (op === "set_lang") return { name, query: { op: "set", id: found[2], lang: found[1] } };
    if (op === "steps_lang" || op === "set_steps_lang") return { name, query: { op: op.replace("_lang", ""), id: found[2], lang: found[1] } };
    if (op === "set_cover") return { name, query: { op, id: found[1], ...(found[2] ? { as: found[2] } : {}) } };
    if (op === "set_parts") return { name, query: { op, id: found[1], as: found[2] } };
    if (name === "share") {
      return { name, query: { op, ...(found[1] ? { id: found[1] } : {}), ...(found[2] ? { v: found[2] } : {}),
        ...(found[3] ? { as: found[3] } : {}) } };
    }
    return { name, query: op === "page" ? { op, handle: found[1] } : { op, id: found[1] } };
  }
  const [, place, rest = ""] = /^\/([muc])\/([^/]*)/.exec(pathname) || [];
  if (place === "m") return { name: "share", query: { op: "page", id: rest } };
  if (place === "u") return { name: "people", query: { op: "page", handle: rest } };
  if (place === "c") return { name: "people", query: { op: "list_page", id: rest } };
  return null;
}

const handlers = new Map();

/// The two handlers of [apiDir], imported once each.
function handlersOf(apiDir) {
  if (!handlers.has(apiDir)) {
    const load = async (name) => (await import(pathToFileURL(join(apiDir, `${name}.js`)).href)).default;
    handlers.set(apiDir, Promise.all([load("share"), load("people")]).then(([share, people]) => ({ share, people })));
  }
  return handlers.get(apiDir);
}

/// A page the server makes, by [apiDir]'s own handlers: {status, html,
/// headers}, and for a picture its bytes.
export async function serverPage(apiDir, pathname) {
  const [path, search = ""] = String(pathname).split("?");
  const route = routeOf(path);
  if (!route) return { status: 404, html: "", headers: {} };
  // Its question too (a profile's ?tab= and ?page=, tests=1), as the
  // deployment passes it on; never over what the path says.
  return serverAsk(apiDir, { ...route, query: { ...Object.fromEntries(new URLSearchParams(search)), ...route.query } });
}

/// What [apiDir]'s handler [name] ("share" or "people") answers [query]
/// with, asked as a page is: {status, html, headers}, html the body.
export async function serverAsk(apiDir, { name, query }) {
  // What the handlers read to call themselves configured (api/_db.js
  // dbConfigured, api/_auth.js authConfigured, api/share.js's reads as a
  // visitor), set before they are imported.
  process.env.SUPABASE_URL = DB;
  process.env.SUPABASE_SECRET_KEY = SECRET;
  process.env.SUPABASE_PUBLISHABLE_KEY = PUBLISHABLE;
  // The beta open, as ?op=beta_spots answers here (a flow that turns it
  // off sets this first): what a page says of it in its head, for the
  // strip's room (api/_settings.js betaSaid).
  process.env.BRICKWORKS_BETA ??= "open";
  standIn();
  const handler = (await handlersOf(apiDir))[name];
  const site = new URL(ORIGIN);
  const request = { method: "GET", query, body: undefined,
    headers: { host: site.host, "x-forwarded-proto": site.protocol.replace(":", ""), accept: "text/html",
      "user-agent": "Mozilla/5.0 (X11; Linux x86_64) Brickworks design check" } };
  const response = {
    statusCode: 200,
    headers: {},
    body: "",
    status(code) { this.statusCode = code; return this; },
    setHeader(name, value) { this.headers[String(name).toLowerCase()] = value; return this; },
    json(value) { this.headers["content-type"] = "application/json"; this.body = JSON.stringify(value); return this; },
    end(text) { this.body = text ?? ""; return this; },
  };
  try {
    await handler(request, response);
  } catch (trouble) {
    // As the relay answers a handler that throws.
    return { status: 500, html: String(trouble?.stack || trouble), headers: {} };
  }
  const bytes = Buffer.isBuffer(response.body) ? response.body : null;
  return { status: response.statusCode, html: bytes ? "" : String(response.body), headers: response.headers,
    ...(bytes ? { bytes } : {}) };
}

// ---------------------------------------------------------------------------
// Signed in, in the browser.

const b64url = (value) => Buffer.from(JSON.stringify(value)).toString("base64url");
// Shaped like Supabase's (a JWT for the project), and never checked here.
const ACCESS = `${b64url({ alg: "ES256", typ: "JWT", kid: "design-stand-in" })}.${b64url({ sub: ME, email: EMAIL,
  aud: "authenticated", role: "authenticated", iss: `${DB}/auth/v1`, exp: FOREVER })}.c3RhbmQtaW4`;
const REFRESH = "design-stand-in-refresh";

/// What localStorage "brickworks.session" and sessionStorage
/// "brickworks.access" hold when this browser is signed in as EMAIL
/// (web/account.js keep()), the access token good until 2100.
export function signedInStorage() {
  return {
    session: { refresh_token: REFRESH, email: EMAIL, user_id: ME, url: DB, key: PUBLISHABLE },
    access: { token: ACCESS, until: FOREVER * 1000, email: EMAIL },
  };
}

/// A session, as Supabase gives one for a code or a refresh token.
const session = () => ({ access_token: ACCESS, token_type: "bearer", expires_in: 3600, expires_at: FOREVER,
  refresh_token: REFRESH, user: { id: ME, aud: "authenticated", role: "authenticated", email: EMAIL,
    email_confirmed_at: "2026-05-11T09:00:00Z", created_at: "2026-05-11T09:00:00Z" } });

// ---------------------------------------------------------------------------
// The browser's requests, answered as the API answers them.

const KINDS = [
  { id: "castle", label: "Castles and fantasy" }, { id: "space", label: "Space" }, { id: "vehicle", label: "Vehicles" },
  { id: "town", label: "Town and buildings" }, { id: "architecture", label: "Architecture" },
  { id: "mechanism", label: "Mechanisms" }, { id: "robot", label: "Robots and machines" },
  { id: "nature", label: "Animals and nature" }, { id: "figure", label: "Figures and characters" },
  { id: "art", label: "Art and mosaics" }, { id: "other", label: "Something else" },
];
const SIZES = { small: { most: 199, label: "Small, under 200 parts" },
  medium: { least: 200, most: 999, label: "Medium, 200 to 999 parts" }, large: { least: 1000, label: "Large, 1,000 parts or more" } };
const SORTS = { newest: "Newest", views: "Most viewed", likes: "Most liked", remixes: "Most remixed", builds: "Most built",
  top: "Top builds" };
const MINE_SORTS = { owned: "Parts I own" };
const WINDOWS = { week: { days: 7, label: "This week" }, month: { days: 30, label: "This month" } };
const MADES = { hand: "Hand-built", assistant: "With the assistant" };
const SCORE = { builds: 3, remixes: 2, tested: 5 };
const SHELF = 8;
const PER_PAGE = 24;
const TESTS_SAID = ["Stands at every step", "every step reachable", "every part made in its colour", "nothing loose"];

// What the API says when it refuses, in its words.
const SIGN_IN = "sign in to Brickworks first";
const ASK_FIRST = "Brickworks asks everyone one question first. Sign in again, in the app or on brickworks.diy, to answer it, then ";
const COMMENT_WORDS = { sign_in: "Sign in to add a comment: we email you a code, no password. Anyone can read them.",
  ask_first: `${ASK_FIRST}add your comment.` };
const FOLLOW_WORDS = { sign_in: "Sign in to follow people: we email you a code, no password.", yourself: "That is you.",
  ask_first: `${ASK_FIRST}follow.` };
const LIST_WORDS = { sign_in: "Sign in to follow collections: we email you a code, no password.",
  yourself: "That is your own collection.", ask_first: `${ASK_FIRST}follow.` };

const answer = (status, json) => ({ status, json });
const YES = new Set(["1", "true", "yes", "on"]);
const asked = (value) => YES.has(String(value ?? "").toLowerCase());

/// POST ?op=bases {model, bases}: checked as api/_bases.js checks it, and
/// kept for the model's designer alone, the whole list.
function putBases(body, who) {
  if (!who) return answer(401, { error: SIGN_IN });
  const m = shownModel(String(body?.model || ""));
  if (!m) return answer(404, { error: "There is no shared model at that link." });
  if (m.owner !== who) return answer(403, { error: "Only its designer says what it is based on." });
  let kept;
  try {
    kept = basesAsked(body?.bases);
  } catch (trouble) {
    return answer(trouble.status || 400, { error: trouble.message });
  }
  BASES.splice(0, BASES.length, ...BASES.filter((row) => row.model !== m.id), ...kept.map((one, at) => ({ model: m.id,
    n: at + 1, how: one.how, set_number: one.set || null, url: one.url || null, title: one.title || null,
    author: one.author || null, licence: one.licence || null })));
  return answer(200, { bases: basesSaid(RPC.model_bases_of({ model_ids: [m.id] })) });
}

/// cardOf: a card as a client is given it, with the asker's share of its
/// parts when the list was asked with theirs.
function apiCard(row) {
  const url = `${ORIGIN}/m/${row.id}`;
  const version = (Date.parse(row.updated_at || "") || 0).toString(36);
  return { id: row.id, name: row.name, author: row.author, parts: row.parts, listed_at: row.listed_at, kind: row.kind ?? null,
    tags: row.tags || [], licence: row.licence ?? null, steps: row.steps ?? null, own_steps: row.own_steps === true,
    technic: row.technic === true, tested: row.tested === true, views: row.views, likes: row.likes, remixes: row.remixes,
    builds: row.builds, comments: Number(row.comments) || 0, by: row.by, url, image: row.has_image ? `${url}.png` : null,
    thumb: row.has_thumb ? `${url}.webp?v=${version}` : null,
    ...(row.owned ? { owned: { ...row.owned, share: row.owned.pieces ? row.owned.have / row.owned.pieces : null } } : {}) };
}

/// A page of cards, as api/people.js models() gives one.
function cardPage(query, page = 1) {
  const rows = listModels({ ...query, size: PER_PAGE + 1, skip: (page - 1) * PER_PAGE });
  return { page, per_page: PER_PAGE, more: rows.length > PER_PAGE, models: rows.slice(0, PER_PAGE).map(apiCard) };
}

/// photoSaid: a photo as anybody is told of it.
function photoSaid(photo) {
  return { id: photo.id, model: photo.model, words: photo.words ?? null, width: photo.width, height: photo.height, at: photo.at,
    by: named(photo.account), url: `${ORIGIN}/api/people?op=photo_file&id=${photo.id}`,
    page: `${ORIGIN}/m/${photo.model}#photo-${photo.id}` };
}

/// The versions comments are placed by: [{n, steps, first_changed}], newest first.
function commentVersions(id) {
  const rows = VERSIONS.filter((one) => one.model === id).sort((a, b) => b.n - a.n);
  return rows.length ? rows.map((one) => ({ n: one.n, steps: one.steps, first_changed: one.first_changed }))
    : [{ n: 1, steps: null, first_changed: null }];
}

/// api/_comments.js commentSaid: a comment shown on version [shown].
function commentSaid(comment, shown, versions, asker) {
  const newest = versions[0].n;
  let onStep = comment.step;
  if (onStep !== null) {
    const known = new Map(versions.map((one) => [one.n, one]));
    for (let n = Math.min(comment.version, shown) + 1; n <= Math.max(comment.version, shown); n += 1) {
      const one = known.get(n);
      if (!one || (one.first_changed !== null && one.first_changed <= comment.step)) onStep = null;
    }
    if (known.get(shown)?.steps && comment.step > known.get(shown).steps) onStep = null;
  }
  const where = comment.step ? `on step ${comment.step} of version ${comment.version}` : `on version ${comment.version}`;
  const author = personOf(comment.author);
  // Who it names (supabase/comment_mentions.sql), as api/_comments.js says it.
  const mentions = (comment.mentions || []).map(personOf).filter(Boolean).map((one) => ({ handle: one.handle, name: one.name }));
  return { ...(mentions.length ? { mentions } : {}), id: comment.id, version: comment.version, step: comment.step, on_step: onStep,
    body: comment.body, at: comment.at,
    edited_at: comment.edited_at, by: author?.name ?? null, handle: author?.handle ?? null,
    by_owner: comment.author === modelOf(comment.model)?.owner, mine: Boolean(asker) && comment.author === asker,
    hidden: Boolean(comment.hidden_at), older: comment.version < newest,
    said: comment.version < newest ? `${where}, an older version` : where, parent: comment.parent };
}

/// /api/people?op=comments&id=X&v=N.
function comments(params, who, state) {
  const id = params.get("id") || "";
  if (!ID.test(id)) return answer(400, { error: "name a link: ?id=<ten characters>" });
  const m = modelOf(id);
  if (!m || !m.published) return answer(404, { error: "There is no shared model at that link." });
  const versions = commentVersions(id);
  const shown = params.get("v") ? Number(params.get("v")) : versions[0].n;
  if (!versions.some((one) => one.n === shown)) return answer(404, { error: "That model has no such version." });
  const owner = who === m.owner;
  // What the host's desk answered from the console (state.answered, hostdesk): a reply of Sam's under its comment.
  const answered = [...(state.answered || [])].filter(([key]) => key.startsWith("comment:")).map(([key, said], at) => {
    const to = COMMENTS.find((one) => one.id === Number(key.slice(8)));
    return to && to.model === id ? { ...to, id: 950 + at, author: SAM, at: "2026-10-18T14:00:00Z", body: said, parent: to.id,
      edited_at: null, hidden_at: null, mentions: [] } : null;
  }).filter(Boolean);
  const list = [...COMMENTS, ...answered].filter((one) => one.model === id && !one.removed_at
    && (!one.hidden_at || (who && (one.author === who || owner)))).sort(byTime("at", { tie: "id" }))
    .map((one) => commentSaid(one, shown, versions, who));
  const trouble = !who ? "sign_in" : state.askAge ? "ask_first" : null;
  return answer(200, { model: id, ready: true, version: shown, newest: versions[0].n, open: true, replies: true, count: list.length,
    comments: list, you: { signed_in: Boolean(who), may_write: !trouble, why_not: trouble ? COMMENT_WORDS[trouble] : "", owner } });
}

/// A feed row as a person reads it, as api/_follows.js feedSaid says it.
function feedRow(row) {
  const by = personOf(row.by);
  return { ...feedSaid({ ...row, by: by ? { handle: by.handle, name: by.name } : null }, ORIGIN), model: row.model,
    new: Date.parse(row.at) > Date.parse(FEED_SEEN) };
}

const CHALLENGE_RULES = ["At most 1,500 parts", "Marked Tested: it stands at every step, and every step can be built"];

/// "1 to 30 September 2026", as api/_challenges.js daysSaid says it.
const monthDays = (from, to) => `${Number(from.slice(8, 10))} to ${Number(to.slice(8, 10))} ${new Intl.DateTimeFormat("en-GB",
  { month: "long", year: "numeric", timeZone: "UTC" }).format(new Date(`${to}T00:00:00Z`))}`;

/// /api/people?op=challenge (api/_challenges.js challenge): the challenge,
/// its entries the gallery's cards in their two groups, and [who]'s votes;
/// the next one told and the ones that ran. With [asked], that one alone.
function challengePage(who, asked = null) {
  const cardFor = (id) => apiCard(listModels({ size: 1000 }).find((one) => one.id === id));
  if (asked) {
    const past = PAST.find((one) => one.id === Number(asked));
    if (!past) return answer(404, { error: "There is no challenge at that number to show." });
    const entries = past.winners.map(([id, way, votes]) => ({ ...cardFor(id), way, entered_at: `${past.starts_on}T10:00:00Z`,
      keeps: true, votes, winner: true, won: [] }));
    return answer(200, { ready: true, challenge: { id: past.id, title: past.title, brief: past.brief, starts_on: past.starts_on,
      ends_on: past.ends_on, state: "ended", test: false, settled: true,
      // As api/_challenges.js challengeOf answers them, from the table's.
      rules: { most_parts: past.rules.most_parts, set: past.rules.set_number ? { number: past.rules.set_number,
        name: past.rules.set_name } : null, tested: past.rules.tested },
      rules_said: past.rules.most_parts ? [`At most ${past.rules.most_parts} parts`]
        : [`Only parts of set ${past.rules.set_number}, ${past.rules.set_name}: no more of each, in its colour, than the set has`],
      days_said: monthDays(past.starts_on, past.ends_on),
      groups: [["hand", "Built by hand"], ["assistant", "Built with the assistant"]].map(([way, label]) => ({ way, label,
        entries: entries.filter((one) => one.way === way) })),
      winners: past.winners.map(([model, way, votes]) => ({ way, label: way === "hand" ? "Built by hand" : "Built with the assistant",
        model, votes })) }, ...(who ? { you: { signed_in: true, voted: { hand: null, assistant: null }, entries: [],
      may_vote: false, why_not: "Voting has closed." } } : {}) });
  }
  const c = CHALLENGE;
  const entryOf = ([id, way], at) => ({ ...cardFor(id), way,
    entered_at: `2026-10-0${at + 2}T10:00:00Z`, keeps: true, votes: null, winner: false, won: [] });
  const challenge = { id: c.id, title: c.title, brief: c.brief, words: c.words, starts_on: c.starts_on, ends_on: c.ends_on, state: c.state,
    test: c.test, settled: c.settled, rules: c.rules, rules_said: CHALLENGE_RULES, days_said: "1 Oct 2026 to 31 Oct 2026",
    groups: [["hand", "Built by hand"], ["assistant", "Built with the assistant"]].map(([way, label]) => ({ way, label,
      entries: c.entries.map(entryOf).filter((one) => one.way === way) })), winners: [] };
  const past = PAST.map((one) => ({ id: one.id, title: one.title, starts_on: one.starts_on, ends_on: one.ends_on, test: false,
    entries: one.entries, days_said: monthDays(one.starts_on, one.ends_on),
    winners: one.winners.map(([id, way, votes]) => ({ ...cardFor(id), way, votes,
      label: way === "hand" ? "Built by hand" : "Built with the assistant" })) }));
  return answer(200, { ready: true, challenge, year: true,
    next: { id: NEXT.id, title: NEXT.title, brief: NEXT.brief, words: NEXT.words, starts_on: NEXT.starts_on, ends_on: NEXT.ends_on, test: false,
      days_said: monthDays(NEXT.starts_on, NEXT.ends_on) }, past,
    ...(who ? { you: { signed_in: true, ...c.you, may_vote: true, why_not: null } } : {}) });
}

/// /api/people?op=designs: the signed-in person's own models' numbers.
function designs(params) {
  const me = personOf(ME);
  if (params.has("handle") && params.get("handle").toLowerCase() !== me.handle) return answer(200, { mine: false });
  const models = MODELS.filter((one) => one.owner === ME && one.published && !one.barred).map((m) => {
    const recent = DESIGNS.recent[m.id] || { opens: 0, builds: 0, remixes: 0, comments: 0 };
    const [views, , builds] = statsOf(m.id);
    const photos = photosWhere((one) => one.model === m.id && one.account !== ME);
    const url = `${ORIGIN}/m/${m.id}`;
    return { id: m.id, name: m.name, listed: m.listed, credited: m.author !== null, test: m.test, parts: m.parts,
      tested: TESTED.has(m.id), url, image: m.has_image ? `${url}.png` : null,
      thumb: m.has_thumb ? `${url}.webp?v=${(Date.parse(m.updated_at) || 0).toString(36)}` : null,
      opens: recent.opens, opens_ever: views, builds: recent.builds, builds_ever: builds, remixes: recent.remixes,
      remixes_ever: remixesOf(m.id).length, comments: recent.comments,
      comments_ever: COMMENTS.filter((one) => one.model === m.id && !one.removed_at && one.author !== ME).length,
      photos_count: photos.length, builders: new Set(photos.map((one) => one.account)).size,
      photos: photos.slice(0, 6).map((one) => ({ ...photoSaid(one), model: m.id })) };
  });
  const totals = {};
  for (const kind of ["opens", "builds", "remixes", "comments"]) {
    totals[kind] = models.reduce((sum, one) => sum + one[kind], 0);
    totals[`${kind}_ever`] = models.reduce((sum, one) => sum + one[`${kind}_ever`], 0);
  }
  return answer(200, { mine: true, ready: true, handle: me.handle, days: DESIGNS.days, since: DESIGNS.since,
    counted_from: DESIGNS.counted_from, totals, models });
}

/// /api/people?op=follows&handle=X, as the asker sees it.
function follows(handle, who, state, on = null) {
  const found = followState(who, handle, state.askAge);
  if (!found) return answer(404, { error: "Nobody here has that handle." });
  const youFollow = on === null ? found.you_follow : on;
  const followers = found.followers + (youFollow && !found.you_follow ? 1 : 0) - (!youFollow && found.you_follow ? 1 : 0);
  return answer(200, { handle: found.handle, ready: true, followers, following: found.following, shows: found.shows,
    you_follow: youFollow, mine: found.mine, may: !found.trouble, why_not: found.trouble ? FOLLOW_WORDS[found.trouble] : "",
    signed_in: Boolean(who) });
}

/// /api/people?op=list_follows&id=X, as the asker sees it; with [on], as a
/// follow or a letting go leaves it.
function listFollows(id, who, state, on = null) {
  const found = listFollowState(who, id, state.askAge);
  if (!found) return answer(404, { error: "There is no public collection here to follow." });
  const youFollow = on === null ? found.you_follow : on;
  const followers = found.followers + (youFollow && !found.you_follow ? 1 : 0) - (!youFollow && found.you_follow ? 1 : 0);
  return answer(200, { id: found.id, ready: true, followers, you_follow: youFollow, mine: found.mine, may: !found.trouble,
    why_not: found.trouble ? LIST_WORDS[found.trouble] : "", signed_in: Boolean(who) });
}

/// /api/people?op=profile&handle=X: a profile as anybody sees it, as JSON,
/// what they earned said in [lang].
function profile(handle, page = 1, tests = false, lang = "en") {
  const person = personNamed(handle);
  if (!person) return answer(404, { error: "nobody has that handle" });
  const about = profilePage(person.handle, tests);
  const earned = designerPage(person.handle, tests);
  const state = followState(null, person.handle);
  const cards = cardPage({ owner: person.account, sort: "top", tests }, page);
  const built = photosWhere((one) => one.account === person.account && shownModel(one.model)?.listed)
    .map((one) => ({ ...photoSaid(one), model_name: modelOf(one.model).name }));
  return answer(200, { handle: person.handle, name: person.name, bio: person.bio, since: person.created_at,
    models_count: about.models, likes: about.likes, followers: state.followers, following: state.following,
    designer: earned.models ? { models: earned.models, builds: earned.builds, remixes: earned.remixes, comments: earned.comments,
      tested: earned.tested, likes: earned.likes, builders: earned.builders, followers: state.followers,
      photos: earned.photos.map((one) => ({ ...one, url: `${ORIGIN}/api/people?op=photo_file&id=${one.id}`,
        page: `${ORIGIN}/m/${one.model}#photo-${one.id}` })) } : null,
    collections: about.collections, built, url: `${ORIGIN}/u/${person.handle}`, ...cards,
    liked_count: CHOICES.some((one) => one.account === person.account && one.shows_likes) ? likedOf(person.account, tests).length : null,
    achievements: inLanguage(lang, lang === "en" ? null : siteWords(lang), () => achievementsOf({ about,
      earned: earned.models ? earned : null, built, wins: RPC.challenge_wins({ owner: person.account }),
      levels: achievementLevels(person.account, tests) })),
    levels: achievementLevels(person.account, tests),
    models: cards.models.map((one) => ({ ...one, comments: earned.cards[one.id]?.comments ?? 0 })) });
}

/// What [account] is told of their own picture (api/_avatars.js avatarSaid).
function avatarSaid(account) {
  const one = AVATARS.find((row) => row.account === account);
  return { ready: true, picture: one && !one.removed_at ? pictureAt(one.id) : null, removed: Boolean(one?.removed_at) };
}

/// A list as the asker may see it: public, or theirs.
function collection(id, who, page) {
  const list = collectionPage(id);
  if (!list || (!list.public && list.owner !== who)) return answer(404, { error: "there is no list at that id" });
  const mine = list.owner === who;
  return answer(200, { id, name: list.name, description: list.description, public: list.public, by: list.by,
    count: mine ? list.all : list.count, mine, url: `${ORIGIN}/c/${id}`,
    ...cardPage({ collection: id, private: mine, sort: "added" }, page) });
}

const MAIL = { comments: true, models: true, versions: false, photos: true, remixes: false };

/// Whether Sam likes [id]: as the fixtures say, or as a like pressed in
/// this browser left it (state.likes, a Map a flow gives to keep them).
const likes = (state, id) => (state.likes?.has(id) ? state.likes.get(id) : likedBy(ME, id));
/// [id]'s likes, counting what was pressed here.
const likeCount = (state, id) => statsOf(id)[1] + (likes(state, id) === likedBy(ME, id) ? 0 : likes(state, id) ? 1 : -1);

/// /api/people.
function people(method, params, body, who, state) {
  const op = params.get("op") || "";
  const page = Number(params.get("page") || 1);
  const id = params.get("id") || "";
  // What anybody may ask; everything else needs the session.
  const open = method === "GET" ? ["profile", "collection", "comments", "photos", "photo_file", "follows", "following",
    "feed_count", "page", "list_page", "challenge", "latest", "likes", "avatar", "list_follows", "builds", "alike",
    "collections"]
    : ["report", "digest"];
  if (!who && !open.includes(op)) {
    return answer(401, { error: op === "feed" ? "Sign in to see your feed: we email you a code, no password."
      : ["follow", "follow_choice"].includes(op) ? FOLLOW_WORDS.sign_in : op === "list_follow" ? LIST_WORDS.sign_in : SIGN_IN });
  }
  // A house reported from the village hides there at once (api/people.js
  // report, with village), as the report is kept for the owner.
  if (op === "report" && method === "POST" && body?.village === true && VILLAGE.some((row) => row.model === body.model)) {
    for (const row of VILLAGE) if (row.model === body.model) row.hidden_by = 1;
    return answer(200, { reported: true });
  }
  if (who && state.fresh) {
    const said = freshPeople(method, op, params, body, state.fresh);
    if (said) return said;
  }
  if (method === "GET") {
    // A picture, and the pages the server makes (serverPage): not JSON.
    if (["photo_file", "avatar", "page", "list_page"].includes(op)) return null;
    if (op === "me") {
      const me = personOf(ME);
      return answer(200, { profile: { handle: me.handle, name: me.name, bio: me.bio, created_at: me.created_at },
        collections: LISTS.filter((list) => list.owner === ME).sort(newestFirst("updated_at")).map(({ models, owner, ...list }) =>
          ({ ...list, count: collectionCount(list.id, true) })),
        mail: { ...MAIL, ready: true, kinds: true }, follows: { ready: true, shows_follows: SHOWS_FOLLOWS.has(ME) },
        // What their profile shows (supabase/profile_shows.sql): nothing chosen
        // yet, and the models they may choose from.
        showcase: { ready: true, links: [], banner: null, pins: [],
          models: listModels({ owner: ME, size: 200 }).map((one) => ({ id: one.id, name: one.name, picture: one.has_image })) },
        // Their own picture (none yet: the avatar made from the handle), and
        // whether they show the models they liked (supabase/avatars.sql).
        avatar: avatarSaid(ME), likes: { ready: true, shows_likes: CHOICES.some((one) => one.account === ME && one.shows_likes) },
        // Their founding number and the next one given (api/people.js me).
        founder: { no: FOUNDERS_ROWS.find((one) => one.account === ME)?.no ?? null, next: founderNextHere() } });
    }
    if (op === "profile") return profile(params.get("handle"), page, asked(params.get("tests")), params.get("lang") || "en");
    if (op === "likes") {
      const person = personNamed(params.get("handle"));
      const tests = asked(params.get("tests"));
      if (!person) return answer(404, { error: "nobody has that handle" });
      if (!CHOICES.some((one) => one.account === person.account && one.shows_likes)) {
        return answer(404, { error: "they do not show the models they liked" });
      }
      const all = likedOf(person.account, tests);
      return answer(200, { handle: person.handle, page, per_page: PER_PAGE, more: all.length > page * PER_PAGE,
        models: all.slice((page - 1) * PER_PAGE, page * PER_PAGE).map((m) => apiCard(card(m))) });
    }
    if (op === "marks") {
      if (!ID.test(id)) return answer(400, { error: "name a link: ?id=<ten characters>" });
      return answer(200, { liked: likes(state, id), favourite: keptBy(ME, id),
        collections: LISTS.filter((list) => list.owner === ME).sort(newestFirst("updated_at"))
          .map((list) => ({ id: list.id, name: list.name, public: list.public, has: list.models.includes(id) })) });
    }
    if (op === "favourites") return answer(200, cardPage({ favourites: ME, private: true, sort: "added" }, page));
    // Your lists (api/_mylists.js, docs/LISTS.md), as yourLists, keeps and
    // listItems answer: Sam's lists of models, no sets owned or wanted, and
    // what they saved.
    if (op === "lists" || op === "keeps") {
      const mine = LISTS.filter((list) => list.owner === ME).sort(newestFirst("updated_at")).map(({ models, owner, ...list }) =>
        ({ ...list, description: list.description || null, visibility: list.public ? "public" : "private", link: null, kind: null,
          sort: "added", cover: null, down: false, sets: 0, models: models.length, count: models.length }));
      if (op === "lists") {
        return answer(200, { lists: mine, owned: { sets: 0, unique: 0, pieces: 0, shown: false },
          saved: { models: FAVOURITES.filter(([account]) => account === ME).length }, profile: { handle: personOf(ME).handle } });
      }
      const listed = (key, test) => String(params.get(key) || "").split(",").filter(test).slice(0, 60);
      return answer(200, { signed_in: true, lists: mine, want: null,
        sets: Object.fromEntries(listed("sets", (one) => /^[a-z0-9-]{1,40}$/.test(one)).map((set) => [set, { own: 0, lists: [] }])),
        models: Object.fromEntries(listed("models", (one) => ID.test(one)).map((model) => [model, { saved: keptBy(ME, model),
          lists: LISTS.filter((list) => list.owner === ME && list.models.includes(model)).map((list) => list.id) }])),
        // Minifigures (collect1): none had or wanted.
        figs: Object.fromEntries(listed("figs", (one) => /^fig-[0-9]{6}$/.test(one)).map((fig) => [fig, { own: 0, wanted: false }])) });
    }
    // The profile's Collection (collect1, api/_mylists.js myCollection): Sam
    // has nothing yet, as the lists above own no set.
    if (op === "my_collection") {
      return answer(200, { totals: { sets: 0, unique: 0, parts: 0, figs: 0, themes: 0, wanted: 0 }, shows: false,
        have: { sets: [], figs: [], others: [] }, want: { sets: [], figs: [] } });
    }
    if (op === "list_items") {
      const list = id === "saved" ? null : LISTS.find((one) => one.id === id && one.owner === ME);
      if (id !== "saved" && id !== "owned" && id !== "want" && !list) return answer(404, { error: "There is no list of yours at that link." });
      const cards = id === "owned" || id === "want" ? []
        : listModels(list ? { collection: list.id, private: true } : { favourites: ME, private: true, sort: "added" }).map(apiCard);
      const items = cards.map((one) => ({ key: `model:${one.id}`, kind: "model", card: one }));
      const head = list ? { id: list.id, name: list.name, description: list.description || null, public: list.public, kind: null,
        sort: "added", cover: null, down: false, mine: true, by: { handle: personOf(ME).handle, name: personOf(ME).name },
        url: `${ORIGIN}/c/${list.id}` } : { id, kind: id, mine: true };
      return answer(200, { ...head, total: items.length, sets: 0, models: items.length, page: 1, more: false, items });
    }
    if (op === "collection") return collection(id, who, page);
    if (op === "comments") return comments(params, who, state);
    if (op === "photos") {
      const m = shownModel(id);
      if (!m) return answer(404, { error: "there is no shared model at that link" });
      const mine = PHOTOS.filter((one) => one.model === id && one.account === who && !one.removed_at).map(photoSaid);
      return answer(200, { model: id, owner: who === m.owner, photos: photosWhere((one) => one.model === id).map(photoSaid),
        mine, left: who ? Math.max(0, 3 - mine.length) : null });
    }
    if (op === "follows") return follows(params.get("handle"), who, state);
    // A page of cards' Follow at once (/collections): each one's, as the API
    // gives them; a collection nobody may follow left out.
    if (op === "list_follows" && params.get("ids") !== null) {
      const follows = {};
      for (const one of String(params.get("ids")).split(",")) {
        const said = listFollows(one, who, state);
        if (said.status === 200) follows[one] = said.json;
      }
      return answer(200, { follows, signed_in: Boolean(who) });
    }
    if (op === "list_follows") return listFollows(id, who, state);
    if (op === "following" && !params.get("handle")) {
      // Your own, for you alone (your account page), whatever you show.
      if (!who) return answer(401, { error: FOLLOW_WORDS.sign_in });
      return answer(200, { mine: true, ready: true, following: FOLLOWS.filter((one) => one.follower === who).sort(newestFirst("at"))
        .map((one) => named(one.followed)).filter(Boolean) });
    }
    if (op === "following") {
      const said = followList(params.get("handle"));
      return said ? answer(200, { handle: params.get("handle"), following: said.people }) : answer(404, { error: "Nobody here has that handle." });
    }
    if (op === "feed") {
      // One page, of what the people Sam follows made (follow_page), each
      // with its card and a photo's picture: asked again for an older one,
      // there is none. state.nobody: Sam follows nobody.
      const followed = state.nobody ? [] : FOLLOWS.filter((one) => one.follower === ME);
      const lang = params.get("lang") || "en";
      const rows = params.get("before") || state.nobody ? [] : inLanguage(lang, siteWords(lang), () => FEED
        .filter((row) => ["model", "version", "challenge", "collection"].includes(row.kind) || (row.kind === "photo" && !row.yours))
        .map((row) => {
          const photo = row.kind === "photo" ? PHOTOS.find((one) => one.id === row.photo) : null;
          return { ...feedRow(row), card: apiCard(card(modelOf(row.model))),
            ...(photo ? { photo: { id: photo.id, url: `${ORIGIN}/api/people?op=photo_file&id=${photo.id}`,
              width: photo.width, height: photo.height } } : {}) };
        }));
      return answer(200, { ready: true, rows, more: false, seen_at: FEED_SEEN,
        ...(params.get("before") ? {} : { following: followed.map((one) => personOf(one.followed)?.handle).filter(Boolean) }) });
    }
    if (op === "latest") {
      // api/_follows.js latest: the newest models, the newest photos of
      // builds of models in the gallery, designers by Top builds.
      const tests = asked(params.get("tests"));
      const photos = photosWhere((one) => shownModel(one.model)?.listed && (tests || !modelOf(one.model).test))
        .slice(0, LATEST.photos).map((one) => ({ ...photoSaid(one), model_name: modelOf(one.model).name }));
      return answer(200, { models: listModels({ sort: "newest", size: LATEST.models, tests }).map(apiCard), photos,
        designers: designersFrom(listModels({ sort: "top", size: 49, tests }).map(apiCard)) });
    }
    if (op === "builds") {
      // api/_builds.js galleryBuilds: the gallery's Builds tab, every photo
      // of a build of a model in the gallery, newest first, a page of 24.
      const tests = asked(params.get("tests"));
      const all = photosWhere((one) => shownModel(one.model)?.listed && (tests || !modelOf(one.model).test));
      return answer(200, { page, more: all.length > page * PER_PAGE, photos: all.slice((page - 1) * PER_PAGE, page * PER_PAGE)
        .map((one) => ({ ...photoSaid(one), model_name: modelOf(one.model).name })) });
    }
    if (op === "collections") {
      // api/people.js collections: the gallery's Collections tab, a page of
      // the public collections (collection_directory), each with up to four
      // of its models' pictures, the newest put in first. Searched by the
      // words of its name, its description and whose it is
      // (collection_search.sql).
      const words = String(params.get("q") || "").toLowerCase().split(/[^\p{L}\p{N}]+/u).filter(Boolean);
      const all = collectionDirectory({ sort: params.get("sort") || "recent", size: 1000 });
      const rows = all.rows.filter((row) => words.every((word) =>
        [row.name, row.description, row.by?.handle, row.by?.name].some((said) => String(said || "").toLowerCase().includes(word))));
      const shown = rows.slice((page - 1) * PER_PAGE, page * PER_PAGE);
      return answer(200, { ready: true, searched: true, sort: all.sort, page, total: rows.length,
        pages: Math.max(1, Math.ceil(rows.length / PER_PAGE)),
        collections: shown.map((row) => ({ id: row.id, name: row.name, count: row.count, followers: row.followers, by: row.by,
          covers: [...listOf(row.id).models].reverse().map(shownModel).filter((m) => m && m.listed && !m.test)
            .map((m) => (m.has_thumb ? `/m/${m.id}.webp?v=${(Date.parse(m.updated_at || "") || 0).toString(36)}`
              : m.has_image ? `/m/${m.id}.png` : "")).filter(Boolean).slice(0, 4) })) });
    }
    if (op === "people_find") {
      // api/people.js peopleFind and peopleFound: signed in (above), q cut
      // to 23 and looked for from 2; the handles it starts first, 8 at most,
      // then names; only a profile that may be named (api/_trust.js
      // mayBeNamed, as the database here says it), a test account only for
      // a probe (tests=1).
      const q = String(params.get("q") || "").toLowerCase().slice(0, 23);
      const tests = asked(params.get("tests"));
      if (!namedOf(q)) return answer(200, { q, people: [] });
      const handles = PEOPLE.filter((one) => one.handle.startsWith(q)).sort((a, b) => (a.handle < b.handle ? -1 : 1)).slice(0, 8);
      const names = PEOPLE.filter((one) => !handles.includes(one)
        && (one.name.toLowerCase().startsWith(q) || one.name.toLowerCase().includes(` ${q}`)));
      const may = (account) => RPC.shown_publicly({ account }) && RPC.trust_may_go_public({ account })
        && (tests || !RPC.trust_is_test_account({ account }));
      return answer(200, { q, people: peopleRanked([...handles, ...names], q).filter((one) => may(one.account)).slice(0, NAMED_MOST)
        .map((one) => ({ handle: one.handle, name: one.name })) });
    }
    if (op === "alike") {
      // api/_alike.js designersAlike, by themes and tags alone (no parts
      // here): never the asker nor anybody they follow.
      const person = personNamed(params.get("handle"));
      if (!person) return answer(404, { error: "nobody here has that handle" });
      const tests = asked(params.get("tests"));
      const listed = (owner) => [...MODELS, ...CROWD].filter((m) => m.owner === owner && m.published && m.listed && !m.barred
        && (tests || !m.test));
      const mine = listed(person.account);
      const theirs = PEOPLE.filter((one) => one.account !== person.account)
        .flatMap((one) => listed(one.account).map((m) => ({ id: one.account, kinds: [m.kind], tags: m.tags })));
      const designers = !mine.length ? [] : closestDesigners({ kinds: mine.map((m) => m.kind), tags: mine.flatMap((m) => m.tags) },
        theirs, { most: 24 })
        .filter((one) => one.id !== who && !FOLLOWS.some((f) => f.follower === who && f.followed === one.id)).slice(0, 6)
        .map((one) => {
          const them = personOf(one.id);
          return { handle: them.handle, name: them.name, alike: alikeOf(one), kinds: one.kinds, tags: one.tags,
            follow: follows(them.handle, who, state).json };
        });
      return answer(200, { handle: person.handle, name: person.name, designers, yours: who === person.account });
    }
    if (op === "feed_count") {
      if (!who) return answer(200, { count: 0, signed_in: false });
      const fresh = (rows) => rows.filter((row) => Date.parse(row.at) > Date.parse(FEED_SEEN)).length;
      const feed = fresh(FEED.filter((row) => !["comment", "remix"].includes(row.kind) && !row.yours));
      const me = personOf(ME);
      // The owner alone is told admin (api/_notifications.js feedCount).
      return answer(200, { count: fresh(noticesOf(state)) + feed, notifications: fresh(noticesOf(state)), feed, signed_in: true, ready: true,
        me: { handle: me.handle, name: me.name }, ...(state.admin === true ? { admin: true } : {}) });
    }
    if (op === "notifications") {
      const notices = noticesOf(state);
      const rows = notices.map((row) => {
        const by = row.by ? personOf(row.by) : null;
        return { ...row, by: by ? { handle: by.handle, name: by.name } : null };
      });
      const models = Object.fromEntries([...new Set(notices.map((row) => row.on))].map((id) => {
        const m = MODELS.find((one) => one.id === id) || {};
        return [id, { name: m.name, has_image: m.has_image === true, has_thumb: m.has_thumb === true, updated_at: m.updated_at }];
      }));
      const lang = params.get("lang") || "en";
      return answer(200, { ready: true, kept: true, seen_at: FEED_SEEN, ...inLanguage(lang, siteWords(lang), () => noticeGroups({
        rows, models, seen_at: FEED_SEEN, read_at: null,
        reads: { SamModel01: "2026-10-15T00:00:00Z", SamModel02: "2026-10-06T00:00:00Z" } })) });
    }
    if (op === "designs") return designs(params);
    if (op === "challenge") return challengePage(who, params.get("id"));
    if (op === "challenge_entry") {
      // api/_challenges.js challengeEntry: the tram's designer, Sam, may enter it.
      if (id !== "SamModel01" || who !== ME) return answer(200, { mine: false });
      return answer(200, { mine: true, ready: true, challenge: { id: CHALLENGE.id, title: CHALLENGE.title,
        starts_on: CHALLENGE.starts_on, ends_on: CHALLENGE.ends_on, days_said: "1 Oct 2026 to 31 Oct 2026",
        rules_said: CHALLENGE_RULES, rules: { most_parts: 1500, set_number: null, set_name: null, tested: true } },
        entry: null, entries: 0, in_gallery: true, keeps: true, broken: [] });
    }
    return answer(400, { error: `unknown op ${op}` });
  }
  // A like, kept in state.likes when the flow gave one, as api/people.js
  // answers it: liked or not, and the count.
  if (op === "like") {
    if (!ID.test(id) || !shownModel(id)) return answer(404, { error: "there is no shared model at that link" });
    if (typeof body?.on !== "boolean") return answer(400, { error: "say on: true or on: false" });
    state.likes?.set(id, body.on);
    return answer(200, { id, liked: body.on, likes: state.likes ? likeCount(state, id) : statsOf(id)[1] });
  }
  // A reply (supabase/replies.sql): on its comment's version and step, as
  // the API answers it; kept nowhere, as every write here.
  if (op === "reply") {
    const to = COMMENTS.find((one) => one.id === Number(body?.id) && !one.removed_at && !one.hidden_at);
    if (!to) return answer(404, { error: "That comment is not there any more, so it cannot be answered." });
    // The host's desk's flow keeps what was answered (state.answered), and the reply's words under its comment.
    state.answered?.set(`comment:${to.id}`, String(body?.body || ""));
    const thread = to.parent ? COMMENTS.find((one) => one.id === to.parent) : to;
    const made = { ...thread, id: 900, author: who, at: "2026-10-18T12:00:00Z", body: String(body?.body || ""),
      parent: thread.id, edited_at: null, hidden_at: null, mentions: namedIn(String(body?.body || ""), who) };
    return answer(201, { comment: commentSaid(made, thread.version, commentVersions(thread.model), who) });
  }
  // Following a collection: as it would stand, kept nowhere.
  if (op === "list_follow") {
    if (typeof body?.on !== "boolean") return answer(400, { error: "say on: true or on: false" });
    return listFollows(String(body?.id || ""), who, state, body.on);
  }
  // A comment on a model and a post in a Talk thread, from the host's desk's reply box (hostdesk): kept in
  // state.answered when the flow gives it, so its queue reads them answered.
  if (method === "POST" && op === "comment" && ID.test(String(body?.model || ""))) {
    state.answered?.set(`model:${body.model}`, String(body?.body || ""));
    return answer(201, { comment: { id: 901, model: body.model, version: Number(body.version) || 1, step: null, body: String(body?.body || ""),
      by: personOf(who)?.name || "", handle: personOf(who)?.handle || null, at: "2026-10-18T14:00:00Z" } });
  }
  if (method === "POST" && op === "talk_reply" && Number.isSafeInteger(Number(body?.thread))) {
    state.answered?.set(`talk:${HOST_TALK.ref}`, String(body?.body || ""));
    return answer(201, { post: { id: 902, body: String(body?.body || ""), by: personOf(who)?.name || "", handle: personOf(who)?.handle || null } });
  }
  // Any other write: the check presses nothing that writes, so it went.
  return answer(200, { ok: true });
}

/// A new account, signed in for the first time (state.fresh, which the
/// flow gives and this keeps: {aged, profile, follows}): no profile until
/// it makes one, following nobody until it follows, and its feed what the
/// people it follows listed. What else it asks is answered as for Sam.
function freshPeople(method, op, params, body, fresh) {
  const mine = () => (fresh.profile ? { handle: fresh.profile.handle, name: fresh.profile.name } : null);
  const theirs = () => [...fresh.follows].map(personNamed).filter(Boolean);
  if (method === "GET" && op === "me") {
    return answer(200, { profile: fresh.profile, collections: [], mail: { ...MAIL, ready: true, kinds: true },
      follows: { ready: true, shows_follows: false }, showcase: { ready: true, links: [], banner: null, pins: [], models: [] },
      avatar: { ready: true, picture: null, removed: false }, likes: { ready: true, shows_likes: false },
      founder: { no: null, next: founderNextHere() } });
  }
  // The profile it made, as everybody sees it: a page with nothing on it yet,
  // as Alex's (new-here) is, under its own name and handle.
  if (method === "GET" && op === "profile" && fresh.profile && params.get("handle") === fresh.profile.handle) {
    const blank = profile("new-here", 1, asked(params.get("tests")), params.get("lang") || "en");
    return answer(blank.status, { ...blank.json, handle: fresh.profile.handle, name: fresh.profile.name });
  }
  if (method === "GET" && op === "feed_count") {
    return answer(200, { count: 0, notifications: 0, feed: 0, signed_in: true, ready: true, me: mine() });
  }
  if (method === "GET" && op === "following" && !params.get("handle")) {
    return answer(200, { mine: true, ready: true, following: theirs().map((one) => ({ handle: one.handle, name: one.name })) });
  }
  if (method === "GET" && op === "follows") {
    const found = followState(null, params.get("handle"));
    if (!found) return answer(404, { error: "Nobody here has that handle." });
    const on = fresh.follows.has(found.handle);
    return answer(200, { handle: found.handle, ready: true, followers: found.followers + (on ? 1 : 0), following: found.following,
      shows: found.shows, you_follow: on, mine: false, may: true, why_not: "", signed_in: true });
  }
  if (method === "GET" && op === "feed") {
    // follow_page: what the people it follows listed, newest first.
    const rows = params.get("before") ? [] : theirs()
      .flatMap((one) => listModels({ owner: one.account, size: 100, tests: true }).map((m) => ({ m, by: one.account })))
      .sort(byTime((one) => one.m.listed_at, { newest: true }))
      .map(({ m, by }) => ({ ...feedRow({ kind: "model", at: m.listed_at, by, model: m.id, name: m.name }), new: true,
        card: apiCard(m) }));
    return answer(200, { ready: true, rows, more: false, seen_at: null,
      ...(params.get("before") ? {} : { following: theirs().map((one) => one.handle) }) });
  }
  if (method === "POST" && op === "follow") {
    const person = personNamed(body?.handle);
    if (!person) return answer(404, { error: "Nobody here has that handle." });
    if (body?.on) fresh.follows.add(person.handle);
    else fresh.follows.delete(person.handle);
    return freshPeople("GET", "follows", new URLSearchParams({ handle: person.handle }), null, fresh);
  }
  if (method === "POST" && op === "profile") {
    // api/people.js saveProfile's refusals, in its words.
    const handle = String(body?.handle ?? "").trim().toLowerCase();
    if (!/^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$/.test(handle) || handle.includes("--")) {
      return answer(400, { error: "a handle is 3 to 24 letters, digits and single hyphens, starting and ending with a letter or a digit" });
    }
    const trouble = handleTrouble(handle);
    if (trouble) return answer(409, { error: trouble });
    if (personNamed(handle)) return answer(409, { error: "somebody already has that handle: choose another" });
    const name = String(body?.name ?? "").trim().slice(0, 40);
    if (!name) return answer(400, { error: "give the name to show on your profile: whatever you like to be called here" });
    fresh.profile = { handle, name, bio: null, created_at: "2026-10-22T12:00:00Z" };
    return answer(200, { handle, name, bio: null, url: `${ORIGIN}/u/${handle}` });
  }
  return null;
}

/// The gallery's question, checked as api/_directory.js listQuery checks
/// it: {asked, said}, or the refusal.
function galleryQuery(params, mine, who) {
  const page = Number(params.get("page") ?? 1);
  if (!Number.isInteger(page) || page < 1 || page > 400) return { refused: answer(400, { error: "page is a whole number from 1 to 400" }) };
  const said = { page };
  const query = { size: PER_PAGE + 1, skip: (page - 1) * PER_PAGE };
  const q = String(params.get("q") ?? "").trim();
  if (q) {
    said.q = q;
    query.words = (q.toLowerCase().match(/[\p{L}\p{N}]+/gu) || []).filter((word) => word.length >= 2)
      .map((word) => (word.length > 3 && /s$/.test(word) && !/ss$/.test(word) ? word.slice(0, -1) : word)).join(" & ");
  }
  const kind = params.get("kind") || "";
  if (kind) {
    if (!KINDS.some((one) => one.id === kind)) return { refused: answer(400, { error: `kind is one of ${KINDS.map((one) => one.id).join(", ")}` }) };
    said.kind = query.kind = kind;
  }
  const size = params.get("size") || "";
  if (size) {
    if (!SIZES[size]) return { refused: answer(400, { error: "size is one of small, medium, large" }) };
    said.size = size;
    Object.assign(query, SIZES[size].least ? { least: SIZES[size].least } : {}, SIZES[size].most ? { most: SIZES[size].most } : {});
  }
  for (const [name, column] of [["instructions", "own_steps"], ["technic", "technic"], ["tested", "tested"]]) {
    if (asked(params.get(name))) said[name] = query[column] = true;
  }
  const tag = String(params.get("tag") ?? "").toLowerCase().trim();
  if (tag) said.tag = query.tag = tag;
  const made = params.get("made") || "";
  if (made) {
    if (!["hand", "assistant"].includes(made)) return { refused: answer(400, { error: "made is one of hand, assistant" }) };
    said.made = query.made = made;
  }
  if (asked(params.get("following"))) {
    if (!who || !mine) return { refused: answer(401, { error: "sign in, and ask with mine=1, to see the models of the people you follow" }) };
    said.following = true;
    query.following = who;
  }
  const sort = params.get("sort") || "newest";
  if (!(sort in SORTS) && !(mine && sort in MINE_SORTS)) {
    return { refused: sort in MINE_SORTS ? answer(401, { error: "sign in, and ask with mine=1, to sort by what you own" })
      : answer(400, { error: `sort is one of ${Object.keys(SORTS).join(", ")}` }) };
  }
  said.sort = query.sort = sort;
  const span = params.get("window") || "";
  if (span) {
    if (!WINDOWS[span]) return { refused: answer(400, { error: "window is one of week, month" }) };
    if (sort !== "top") return { refused: answer(400, { error: "a window is Top's: ask it with sort=top" }) };
    said.window = span;
    query.days = WINDOWS[span].days;
  }
  if (asked(params.get("ready"))) {
    if (!mine) return { refused: answer(401, { error: "sign in, and ask with mine=1, to see what you can build now" }) };
    said.ready = query.buildable = true;
  }
  if (asked(params.get("tests"))) said.tests = query.tests = true;
  if (mine) query.pool = ME;
  return { query, said };
}

/// /api/share: the gallery's list and front, and a model's own page's asks.
function share(method, params, who, state = {}, body = undefined) {
  const op = params.get("op") || "";
  const id = params.get("id") || "";
  const mine = asked(params.get("mine"));
  if (mine && !who) return answer(401, { error: SIGN_IN });
  // How much of each model you own (api/share.js ownedShares, web/owned.js):
  // its refusal of bad ids as the API's, and Sam's collection, counted,
  // owning no model's pieces here.
  if (op === "owned") {
    const ids = String(params.get("ids") || "").split(",").filter(Boolean);
    if (!ids.length || ids.length > 60 || !ids.every((one) => /^[A-Za-z0-9]{10}$/.test(one))) {
      return answer(400, { error: "ids is 1 to 60 models' links, ten letters and digits each, between commas" });
    }
    return who ? answer(200, { collection: true, counted: true, shares: {}, unknown: 0 })
      : answer(401, { error: "Sign in to see how much of it you own." });
  }
  // The village (api/_village.js): the home's row and the feed's moved-in
  // posts, and Find my house on its page.
  if (op === "village") return answer(200, villageSaid());
  if (op === "village_mine") {
    if (!who) return answer(401, { error: SIGN_IN });
    return answer(200, { plot: VILLAGE.find((row) => row.account === who)?.plot || null });
  }
  // Whether its page says how it was made (api/share.js madeShown,
  // supabase/made_with_shown.sql): its owner's alone; a POST keeps it on
  // the model, so its page and the gallery say it after.
  if (op === "made") {
    if (!who) return answer(401, { error: SIGN_IN });
    const m = shownModel(id);
    if (!m) return answer(404, { error: "there is no shared model at that link" });
    if (m.owner !== who) return answer(403, { error: "that link is somebody else's model" });
    if (method === "POST") {
      if (typeof body?.shown !== "boolean") return answer(400, { error: "shown is true or false" });
      m.made_with_shown = body.shown;
    }
    const made = madeSaid(m);
    return answer(200, { id, made_with: m.made_with ?? null, way: made.way, by: made.by,
      made_with_shown: m.made_with_shown === true, ready: true });
  }
  // What a model is based on (api/_bases.js): its page's lines, and its
  // designer's list taken as kept, which nothing here keeps.
  if (op === "bases") {
    if (method === "POST") return putBases(body, who);
    const m = shownModel(id);
    if (!m) return answer(404, { error: "There is no shared model at that link." });
    return answer(200, { bases: basesSaid(RPC.model_bases_of({ model_ids: [id] })), mine: who === m.owner, ready: true });
  }
  if (op === "set_based") {
    return answer(200, { set: params.get("set"), models: state.empty ? [] : RPC.set_based({ set_number: params.get("set") })
      .map((row) => ({ ...apiCard(row), based: row.based })) });
  }
  // A view counted, a build finished: it went.
  if (method === "POST") return answer(200, { counted: true });
  const pool = mine ? { mine: POOL } : {};
  if (op === "list") {
    const { query, said, refused } = galleryQuery(params, mine, who);
    if (refused) return refused;
    // Before gallery_tabs.sql: none of its words (api/share.js gallery).
    if (!APPLIED && (query.days || query.made || query.following)) {
      return answer(400, { error: "Following, Made and Top's time windows are not here yet: they come with the gallery's next update." });
    }
    // A gallery with nothing in it yet (state.empty): the cold start.
    const rows = state.empty ? [] : listModels(query);
    const models = rows.slice(0, PER_PAGE).map(apiCard)
      .map((one) => (mine ? { ...one, liked: likes(state, one.id), likes: likeCount(state, one.id) } : one));
    return answer(200, { ...said, per_page: PER_PAGE, more: rows.length > PER_PAGE, models,
      kinds: KINDS, sizes: Object.entries(SIZES).map(([key, one]) => ({ id: key, label: one.label })),
      sorts: Object.entries({ ...SORTS, ...(mine ? MINE_SORTS : {}) }).map(([key, label]) => ({ id: key, label })),
      ...(APPLIED ? { windows: Object.entries(WINDOWS).map(([id, one]) => ({ id, label: one.label })),
        // With the assistant only while a public model says so (api/share.js madesOffered).
        mades: Object.entries(MADES).filter(([id]) => id !== "assistant"
          || listModels({ made: "assistant", tests: query.tests }).length)
          .map(([id, label]) => ({ id, label })), following: Boolean(mine) } : {}),
      score: SCORE, ...pool });
  }
  if (op === "shelves") {
    const own = mine ? { pool: ME } : {};
    // Signed in, whether Sam likes each, as on the list.
    const shown = (row) => (mine ? { ...apiCard(row), liked: likes(state, row.id), likes: likeCount(state, row.id) } : apiCard(row));
    const small = state.empty ? [] : listModels({ most: SIZES.small.most, sort: "top", size: SHELF + 1, ...own });
    const ready = mine && !state.empty ? listModels({ pool: ME, buildable: true, sort: "top", size: SHELF + 1 }) : [];
    return answer(200, { ...(mine ? { ...pool, ready: { models: ready.slice(0, SHELF).map(shown), more: ready.length > SHELF } } : {}),
      // No pick in a quiet week: the live gallery's (liveCommunity).
      pick: state.empty || LIVE ? null : { chosen: PICK_NOTED(), until: PICK_NOTED() ? "2099-12-18T09:00:00Z" : null, week: PICK.week,
        model: shown(listModels({ size: 1000, ...own }).find((one) => one.id === PICK.model)), ...(PICK_NOTED() ? { note: PICK_NOTE } : {}) },
      small: { size: "small", label: SIZES.small.label, most: SIZES.small.most, models: small.slice(0, SHELF).map(shown),
        more: small.length > SHELF }, score: SCORE,
      // Today in the gallery, as the daily cron keeps it (api/_featured.js):
      // Gatehouse Starter, listed in May and Tested, with nothing done with
      // it in the past 30 days; and a set of the LDraw library, which no one
      // likes from a card.
      ...(state.empty || LIVE ? {} : (() => {
        const day = new Date().toISOString().slice(0, 10);
        const why = { likes: 0, builds: 0, comments: 0, remixes: 0, tested: true };
        const featured = listModels({ size: 1000, ...own }).find((one) => one.id === FEATURED);
        return {
          featured: featured ? { day, why, said: featuredSaid(why, featured.listed_at, day), model: shown(featured) } : null,
          library: { day, why: { theme: "Castle", decade: "1980s" }, model: { id: "omr-6080-1", name: "King's Castle",
            parts: 674, licence: "cc-by-2.0", modelled_by: { name: "Stefan Frenz", page: "https://library.ldraw.org/omr/sets/9" },
            library: { set: "6080-1", theme: "Castle", year: 1984 } } },
        };
      })()),
      challenge: { id: CHALLENGE.id, title: CHALLENGE.title, words: CHALLENGE.words, state: CHALLENGE.state, starts_on: CHALLENGE.starts_on,
        ends_on: CHALLENGE.ends_on } });
  }
  if (op === "tested") {
    if (!who) return answer(401, { error: SIGN_IN });
    const m = shownModel(id);
    if (!m) return answer(404, { error: "there is no shared model at that link" });
    if (m.owner !== who) return answer(200, { id, mine: false, tested: null });
    const row = testRows().find((one) => one.model === id);
    return answer(200, { id, version: newestOf(id), tested: row ? { passed: true, by: "app", app: row.app, at: row.at,
      steps: row.steps, parts: row.parts, n: row.n, cleared: false, cleared_why: null,
      tests: Object.fromEntries(Object.entries(row.tests).map(([name, one], at) => [name, { ...one, said: TESTS_SAID[at] }])) } : null });
  }
  // The viewer's own request (?id=X) is the real handler's (serveSite);
  // its pictures and the rest are the app's.
  return null;
}

/// The beta (api/_beta.js): open, 37 of its 100 spots given. Sam is a
/// tester since the day it opened (betajoin's answer: tester, state,
/// joined_at, spots); signed out, the spots alone, as ?op=beta_spots says
/// them. Telling us about you is checked as the server checks it, and
/// kept, which nothing here keeps.
const BETA_POOL = { pool: "beta", cap: 100, given: 37, left: 63 };
export const BETA_AT = "2026-10-29T18:00:00Z";
const BETA_SPOTS = { cap: BETA_POOL.cap, left: BETA_POOL.left };
const BETA_TESTER = { tester: true, state: "tester", joined_at: BETA_AT, welcome: false };
function beta(method, body, who) {
  if (method === "GET") {
    return answer(200, who ? { beta: "open", signed_in: true, ...BETA_TESTER, spots: BETA_SPOTS, pool: BETA_POOL, early: false, test: false, application: null }
      : { beta: "open", signed_in: false, spots: BETA_SPOTS, pool: BETA_POOL, early: false, test: false, application: null });
  }
  if (!who) return answer(401, { error: "Sign in to apply." });
  try {
    applicationOf(body);
  } catch (trouble) {
    if (trouble instanceof BetaRefusal) return answer(trouble.status, { error: trouble.message });
    throw trouble;
  }
  return answer(200, { beta: "open", signed_in: true, pool: BETA_POOL, early: false, test: false, mail: "dry",
    application: { status: "new", pool: "beta", early: false, spot: null, comp: "none", applied_at: BETA_AT,
      decided_at: null, month_starts_at: null, month_ends_at: null, may_apply_again_at: null } });
}

/// The owner's queue of the beta (api/admin.js ?op=beta): one new, with
/// what was read of it, and one approved, its month waiting for Pro.
function betaQueue() {
  const facts = { confirmed: true, made_at: BETA_AT, age_days: 12, models_kept: 3, models_shared: 1, same_inbox: 0,
    same_inbox_applied: 0 };
  const one = (account, email, status, more) => ({ account, email, status, early: false, spot: null,
    build: "A working crane with a slewing ring and a two-speed winch, then a harbour around it.", ai: "claude",
    background: "lego", background_line: "Ten years of Technic", link: "https://rebrickable.com/users/ada/mocs/",
    terms: "2026-10-29", signals: { domain: "example.com", disposable: false, quality: { words: 16, issues: [] } },
    applied_at: BETA_AT, decided_at: null, decided_by: null, note: null, comp: "none", comp_said: null,
    month_starts_at: null, month_ends_at: null, facts, decisions: [], ...more });
  return { beta: "open", tests: false, months: { billing: "off", live: "when Pro launches", test: "when billing is test" },
    pool: BETA_POOL, counts: { new: 1, waitlist: 0, approved: 1, declined: 0, early: 0, pending: 1 },
    applications: [one("00000000-0000-4000-8000-0000000000b1", "ada@example.com", "new", {}),
      one("00000000-0000-4000-8000-0000000000b2", "bo@example.com", "approved", { spot: 1, comp: "pending",
        comp_said: "Starts when Pro launches.", decided_at: BETA_AT, decided_by: "owner@example.com",
        decisions: [{ decision: "approved", note: "Good crane", by: "owner@example.com", at: BETA_AT }] })] };
}

/// The owner's testers (api/admin.js ?op=beta_testers, as
/// beta_testers_list answers): Ada joined at sign-up and told us about
/// herself; Bo left; Cy said Not now.
function betaTesters() {
  const one = (account, email, state, via, application) => ({ account, email, state, joined_at: state === "not_now" ? null : BETA_AT,
    via, said_at: BETA_AT, made_at: BETA_AT, application });
  return { beta: "open", tests: false, counts: { testers: 1, left: 1, not_now: 1, welcome: 1, application: 1 },
    testers: [one("00000000-0000-4000-8000-0000000000b1", "ada@example.com", "tester", "welcome", { status: "new", spot: null, comp: "none" }),
      one("00000000-0000-4000-8000-0000000000b3", "bo@example.com", "left", "beta", null),
      one("00000000-0000-4000-8000-0000000000b4", "cy@example.com", "not_now", "welcome", null)] };
}

// The console's switches and audit (api/_console.js): the beta set open
// from the console, billing off, three acts kept, a refusal among them.
const SWITCHES = { beta: { mode: "open", source: "console", set_by: "owner@example.com", set_at: BETA_AT, project: "open",
  scope: "live", ready: true }, billing: { mode: "off" },
  mail: { sender: "Brickworks <noreply@brickworks.diy>", borrowing: null, key: true, reply_to: "hello@brickworks.diy" },
  services: { database: true, mail: true, admission: false, orangecheck: true, crons: true } };
// Part C's switches (api/_console_switches.js switchesRead): never a value.
const UNSET = new Set(["EMAIL_FROM_FALLBACK", "ADMISSION_READ_TOKEN", "OC_CONNECT_KEY", "VERCEL_AUTOMATION_BYPASS_SECRET"]);
const SWITCHES_C = {
  ...SWITCHES,
  scope: "live",
  welcome: { on: false, set_by: null, set_at: null, words: WELCOME_DRAFT, draft: WELCOME_DRAFT, most: 200, reply_to: "bill@example.com",
    preview: welcomeMail({ name: "Ada", words: WELCOME_DRAFT }), sent: 0, ready: true },
  variables: [...VARIABLES.map((one) => ({ name: one.name, what: one.what, here: !UNSET.has(one.name),
    environments: one.where === "vercel_own" ? [] : UNSET.has(one.name) ? ["preview"] : ["production", "preview"],
    where: WHERE[one.where].said, href: WHERE[one.where].href })),
  { name: "OLD_SIGNUP_FLAG", what: "Nothing in the site's code reads it", here: false, environments: ["production"],
    where: WHERE.vercel.said, href: WHERE.vercel.href, unread: true }],
  vercel_noted_at: "2026-10-18T22:00:00Z",
  vercel_ready: true,
  settings: [
    { name: "beta", scope: "live", value: "open", set_at: BETA_AT, set_by: "owner@example.com", here: true, switch: "beta_switch" },
    { name: "beta", scope: "brickworks-k2j4h6g8f-xaxis-projects.vercel.app", value: "off", set_at: "2026-10-12T15:00:00Z",
      set_by: "owner@example.com", here: false, switch: "beta_switch" },
  ],
  // Sign in with Google and GitHub (waysRead): both without keys, as
  // brickworks.diy has them. Without these the console drew each switch's
  // button with no words, and a11y failed it on every theme (m373held).
  ways: ["google", "github"].map((name) => ({ name, said: name === "google" ? "Google" : "GitHub", keys: false,
    set: null, on: false, callback: `https://brickworks.diy/auth/callback/${name}` })),
  notice: { id: 4, words: { en: "Down for upkeep on Sunday at 02:00 UTC: back within ten minutes." }, tone: "warn",
    set_at: "2026-10-19T08:00:00Z", set_by: "owner@example.com" },
  notice_ready: true,
  notices: [
    { id: 4, words: { en: "Down for upkeep on Sunday at 02:00 UTC: back within ten minutes." }, tone: "warn",
      set_at: "2026-10-19T08:00:00Z", set_by: "owner@example.com", cleared_at: null, cleared_by: null },
    { id: 3, words: { en: "The October challenge is open: build a lighthouse.", de: "Die Oktober-Challenge läuft: ein Leuchtturm." },
      tone: "info", set_at: "2026-10-01T09:00:00Z", set_by: "owner@example.com", cleared_at: "2026-10-08T09:00:00Z",
      cleared_by: "owner@example.com" },
  ],
};
// Part C's data (api/_console_data.js dataRead): the catalogue as the deploy
// found it, the OMR's look, the database and its buckets.
const DATA = {
  facts: { made: "2026-10-18T22:00:00Z",
    catalogue: { sets: 24816, with_picture: 22140, without_picture: 2676, made: "2026-10-18T03:10:00Z" },
    pictures: { sets: 22140, made: "2026-10-18T04:00:00Z" },
    rebrickable: { oldest: "2026-10-18T03:00:00Z", newest: "2026-10-18T03:04:00Z",
      tables: { sets: "2026-10-18T03:00:00Z", themes: "2026-10-18T03:01:00Z", inventories: "2026-10-18T03:03:00Z",
        inventory_parts: "2026-10-18T03:04:00Z" } } },
  index: { at: "2026-10-17T12:00:00Z", bytes: 2480000 },
  omr: {
    arrivals: [
      { page: "https://library.ldraw.org/omr/sets/2112", set_number: "10305-1", name: "Lion Knights' Castle", author: "Orion Pobursky",
        state: "found", why: null, found_at: "2026-10-18T05:00:00Z", changed_at: "2026-10-18T05:00:00Z" },
      { page: "https://library.ldraw.org/omr/sets/2109", set_number: "6020-1", name: "Magic Fire", author: "Philippe Hurbain",
        state: "live", why: null, found_at: "2026-10-11T05:00:00Z", changed_at: "2026-10-12T09:00:00Z" },
      { page: "https://library.ldraw.org/omr/sets/2101", set_number: "21318-1", name: "Tree House", author: null,
        state: "refused", why: "a part it uses is not in the library yet", found_at: "2026-10-04T05:00:00Z",
        changed_at: "2026-10-04T05:01:00Z" },
    ],
    states: { found: 1, live: 1, refused: 1 },
    runs: [{ at: "2026-10-18T05:00:00Z", finished_at: "2026-10-18T05:01:12Z", outcome: "done", said: null }],
  },
  usage: { at: "2026-10-19T09:00:00Z", database: 412000000,
    tables: [{ name: "shared_models", rows: 1820, bytes: 96000000 }, { name: "relay_tabs", rows: 5120, bytes: 41000000 },
      { name: "admin_audit", rows: 640, bytes: 1200000 }],
    buckets: [{ bucket: "models", files: 3640, bytes: 2100000000 }, { bucket: "photos", files: 212, bytes: 96000000 },
      { bucket: "avatars", files: 41, bytes: 3100000 }] },
  egress: { read: false,
    why: "Supabase tells egress only through its Management API, whose access tokens reach every project of the "
      + "organization with every right: too much to keep in a deployment. Read it in Supabase's dashboard: the "
      + "organization's Usage.",
    href: "https://supabase.com/dashboard/org/_/usage" },
};
const AUDIT = [
  { id: 3, at: "2026-10-30T09:00:00Z", actor: "owner@example.com", op: "beta_decide", target_kind: "account",
    target: "00000000-0000-4000-8000-0000000000b2", email: "bo@example.com", status: 200, said: null, test: false, scope: "live",
    detail: { asked: { decision: "approve", note: "Good crane" }, said: { status: "approved", spot: 1, mail: "sent" } } },
  { id: 2, at: "2026-10-19T09:30:00Z", actor: "owner@example.com", op: "unlist", target_kind: "model", target: "DesignBrg1",
    email: null, status: 200, said: null, test: false, scope: "live", detail: { asked: {}, said: { listed: false } } },
  { id: 1, at: "2026-10-19T09:20:00Z", actor: "owner@example.com", op: "dismiss", target_kind: "report", target: "40",
    email: null, status: 404, said: "no such report", test: false, scope: "live", detail: { asked: {}, said: {} } },
];
// The feedback inbox (api/_feedback.js feedback_inbox): one bug, new.
const INBOX = { counts: { all: 1, new: 1, seen: 0, planned: 0, fixed: 0, wont_fix: 0, beta: 1 }, mail: true,
  reply_to: "hello@brickworks.diy", reports: [{ id: 9, kind: "bug", status: "new", words: "The step list jumps to the top when I rename a step.",
    email: "ada@example.com", signed_in: true, beta: true, at: "2026-10-30T08:00:00Z", source: "app", page: "Build",
    details: { app: "0.19.0", os: "Linux" }, picture: false, model: false, log: null, note: null, replies: [] }] };

/// Every account as the console lists it (api/_console.js people).
function adminPeople() {
  const everyone = [...PEOPLE, ...NO_PROFILE];
  return { tests: false, billing: "off", beta_known: true, people: everyone.map((one) => {
    const models = MODELS.filter((m) => m.owner === one.account);
    const out = ADMIN.barred.find((b) => b.account === one.account);
    return { id: one.account, email: one.email, owner: one.account === ME, joined: one.created_at, last_sign_in: one.last_sign_in,
      confirmed: true, signs_in_with: "email", handle: one.handle ?? null, name: one.name ?? null, models: models.length,
      listed: models.filter((m) => m.listed).length, connectors: ADMIN.connectors_of[one.account]?.[0] || 0,
      connector_seen: ADMIN.connectors_of[one.account]?.[1] || null, barred: out ? { at: out.at, reason: out.reason } : null,
      beta: one.account === ROBIN ? { state: "tester", joined_at: BETA_AT, via: "welcome", application: null } : null,
      plan: one.account === ME ? { name: "Owner", said: "every feature, unlimited" } : { name: "Free", said: "plans are off" } };
  }).sort(newestFirst("last_sign_in")) };
}

/// One account whole (api/_console.js person).
function adminPerson(one) {
  const models = MODELS.filter((m) => m.owner === one.id).map((m) => ({ id: m.id, name: m.name, parts: m.parts,
    published: Boolean(m.published), listed: Boolean(m.listed), listed_at: m.listed_at ?? null, barred: Boolean(m.barred),
    test: false, created_at: m.created_at || m.listed_at || BETA_AT }));
  const person = PEOPLE.find((p) => p.account === one.id);
  return { ...one, test: false, profile: person ? { handle: person.handle, name: person.name, bio: person.bio,
    created_at: person.created_at } : null, models,
  connectors: one.connectors ? [{ seen_at: one.connector_seen, open: false }] : [],
  feedback: [], billing: "off", audit: AUDIT.filter((row) => row.target === one.id) };
}

// The console's part B reads (console2): Plans, Mail, Connector and Site,
// each in its API's shape (api/_console_plans.js, _console_mail.js,
// _console_connector.js, _console_site.js). Without them each fell through
// to the old whole-page answer below: Plans and Mail drew its gaps as
// "undefined", Connector broke on its count of accounts and Site drew no
// crons (rel-m298's design and a11y).
const CONSOLE_AT = "2026-10-19T09:00:00Z";
/// Plans as this site has them: billing off, nothing asked of Admission.
function adminPlans() {
  return { billing: "off", key: false, read: false, at: AT_ADMISSION, plans: null, customers: null, metrics: null,
    months: null, events: null, said: {} };
}
/// Mail: Resend's webhook set up, a code delivered, a beta mail bounced, a
/// digest kept for a test inbox.
function adminMail(params) {
  const days = Math.max(1, Math.min(365, Number(params.get("days")) || 30));
  const mails = [
    { id: "em_design_code", kind: "sign_in_code", address: "robin@example.com", subject: "Your Brickworks sign-in code",
      at: "2026-10-19T08:10:00Z", last_at: "2026-10-19T08:10:04Z", states: ["sent", "delivered"], detail: null, kept: "sent", what: null },
    { id: "em_design_beta", kind: "beta", address: "jo@example.com", subject: "You're in the Brickworks beta",
      at: "2026-10-18T12:00:00Z", last_at: "2026-10-18T12:00:09Z", states: ["sent", "bounced"],
      detail: "Permanent: the mailbox does not exist", kept: "sent", what: null },
    { id: null, kind: "digest", address: "mika@example.com", subject: "New on Brickworks this week", at: "2026-10-17T07:00:00Z",
      last_at: "2026-10-17T07:00:00Z", states: [], detail: null, kept: "dry", what: null },
  ];
  const by_day = [
    { day: "2026-10-19", kind: "sign_in_code", sent: 1, delivered: 1, delayed: 0, bounced: 0, complained: 0, failed: 0 },
    { day: "2026-10-18", kind: "beta", sent: 1, delivered: 0, delayed: 0, bounced: 1, complained: 0, failed: 0 },
  ];
  return { ready: true, tests: false, days, webhook: true, checks_secret: false, key: true,
    sender: "Brickworks <noreply@brickworks.diy>", mails, more: false, by_day,
    totals: { sent: 2, delivered: 1, delayed: 0, bounced: 1, complained: 0, failed: 0, kept_dry: 1, kept_failed: 0 },
    heard: "2026-10-19T08:10:04Z" };
}
/// The connector: Robin with a conversation working in a tab, Sam with a
/// Claude let in and no tab on.
const CONNECTED = [
  { account: ROBIN, email: "robin@example.com", state: "working", live_sessions: 1, live_tabs: 1,
    claudes: [{ name: "Claude", client: "claude-ai 0.1.0", since: "2026-09-02T10:00:00Z", used_at: CONSOLE_AT }],
    tabs: [{ tab: "k3m9", model: "Castle gate", open: true, live: true, seen_at: CONSOLE_AT, used_at: CONSOLE_AT, visible: true }],
    sessions: [{ chat: "3fa9c1d2", way: "connection", tab: "k3m9", model: "Castle gate", since: "2026-10-19T08:20:00Z",
      last_call: CONSOLE_AT, tool: "look_at_model", calls: 14, moved: false, live: true }],
    calls: { today: 14, week: 52, month: 130 }, last: { at: CONSOLE_AT, tool: "look_at_model" } },
  { account: SAM, email: EMAIL, state: "added", live_sessions: 0, live_tabs: 0,
    claudes: [{ name: "Claude Code", client: "claude-code 2.1.0", since: "2026-10-01T18:00:00Z", used_at: "2026-10-12T19:30:00Z" }],
    tabs: [], sessions: [], calls: { today: 0, week: 0, month: 21 }, last: { at: "2026-10-12T19:30:00Z", tool: "place_part" } },
];
function adminConnector(params) {
  const account = params.get("account");
  const accounts = account ? CONNECTED.filter((one) => one.account === account) : CONNECTED;
  return { tests: false, counted: true, days_kept: true, accounts,
    sessions: accounts.flatMap((one) => one.sessions.map((s) => ({ ...s, account: one.account, email: one.email }))) };
}
/// Site: two releases, every cron run as it should, Supabase answering.
function adminSite() {
  const part = (name, ms) => ({ name, ok: true, status: 200, ms, restricted: false, said: null });
  return {
    releases: [
      { tag: "rel-m241", sha: "5a1c0e9d2b7f", live_at: "2026-10-18T22:00:00Z", units: ["console2", "lists1"],
        title: "The owner's console reads plans, mail, the connector and the site" },
      { tag: "rel-m240", sha: "9e3b71c04aa1", live_at: "2026-10-16T21:00:00Z", units: ["bugbar"], title: "Report a bug from every page" },
    ],
    releases_error: null,
    crons: CRONS.map((cron, at) => ({ ...cron, state: "ok", runs: [0, 1, 2].map((back) => ({
      at: new Date(Date.parse(CONSOLE_AT) - (back * cron.every) - at * 36e5).toISOString(),
      finished_at: new Date(Date.parse(CONSOLE_AT) - (back * cron.every) - at * 36e5 + 4000).toISOString(),
      outcome: back === 1 && cron.job === "share_sweep" ? "unchanged" : "done", holder: null, said: {} })) })),
    health: { ok: true, at: CONSOLE_AT, restricted: false, fix: null,
      parts: { auth: part("Sign-in (Supabase Auth)", 41), rest: part("Database (Supabase REST)", 58), storage: part("Files (Supabase Storage)", 66) } },
  };
}

/// The host's desk (hostdesk, api/_console_firsts.js): three newcomers' firsts as admin_firsts gives them,
/// at the fixtures' own hour: Priya's comment waiting past a day, Mika's first Talk post waiting three
/// hours, Jo's first model answered in two. What the flow answered from the console (state.answered) or
/// marked (state.marked) reads answered.
const HOST_NOW = Date.parse("2026-10-18T14:00:00Z");
const HOST_TALK = { kind: "talk", ref: "7001", account: MIKA, at: "2026-10-18T11:00:00Z", thread: 70, title: "How do I make a sloped roof?",
  board: "help", flag: true, words: "I am new here. Which parts make a gentle slope for a cottage roof?" };
function adminFirsts(state) {
  const rows = [
    { kind: "comment", ref: "103", account: PRIYA, at: "2026-10-17T08:40:00Z", model: MODEL_ID, version: 2, flag: false,
      words: COMMENTS.find((one) => one.id === 103).body },
    HOST_TALK,
    { kind: "model", ref: "DesignGea1", account: JO, at: "2026-10-18T09:00:00Z", model: "DesignGea1", version: 1, flag: true,
      words: modelOf("DesignGea1")?.name, answered_at: "2026-10-18T11:00:00Z", answered: "reply", answer: "104" },
  ].map((row) => {
    const key = `${row.kind}:${row.ref}`;
    const replied = state.answered?.has(key) || state.answered?.has(`model:${row.model}`) && row.kind !== "comment";
    const marked = state.marked?.has(key);
    const person = personOf(row.account);
    return { ...row, handle: person?.handle ?? null, name: person?.name ?? null, joined: "2026-10-16T10:00:00Z",
      model_name: row.model ? modelOf(row.model)?.name ?? null : null,
      ...(replied ? { answered_at: "2026-10-18T14:00:00Z", answered: "reply", answer: "901" }
        : marked ? { answered_at: "2026-10-18T14:00:00Z", answered: "mark", answer: null } : {}) };
  }).map((row) => firstSaid(row, HOST_NOW));
  rows.sort((a, b) => Boolean(a.answered_at) - Boolean(b.answered_at) || (a.answered_at ? 0 : Date.parse(a.at) - Date.parse(b.at)));
  const waiting = rows.filter((one) => !one.answered_at);
  return { ready: true, firsts: rows, waiting: waiting.length, late: waiting.filter((one) => one.late).length, due_hours: 24 };
}

/// The Launch board (api/_console_launch.js launchRead) from a fixed state: no OAuth keys, the checkout's
/// releases.json, a live release, the box's facts of a READY week, and one note to the lead.
function adminLaunch() {
  const now = new Date().toISOString();
  const releases = JSON.parse(readFileSync(new URL("../../web/releases.json", import.meta.url), "utf8"));
  return { ready: true, tests: false, ...launchBoard({
    now, env: { names: {}, how: "this deployment's variables, by name", at: null }, billing: "off", releases,
    live: { tag: "rel-m529", sha: "b981cf29a", title: "A start that fails says why", live_at: now },
    counts: { test_challenges: 640, test_models: 450, test_models_listed: 30, talk_leftovers: 35, crashes_week: 2,
      crash_newest: now, signups_14d: 18, at: now },
    facts: { "signing.keys": { value: { present: [] }, at: now },
      "desktop.nightly": { value: { line: `${now.slice(0, 19)}Z desktop nightly 0.0.1223 of a a: READY desk-0.0.1223 in 85 min`, ran_at: now }, at: now },
      "cost.guard": { value: { last_run: now, today_usd: 0.89, cycle_usd: 4.8, day: now.slice(0, 10), alerts_today: 0 }, at: now } },
    notes: [{ id: 1, item: "general", note: "Launch after New Year.", choice: null, at: now, by: "sam@example.com" }],
    site: { terms: true, privacy: true, license: "Copyright (c) 2026 Xaxis. All rights reserved." },
  }) };
}

/// /api/admin: the site's owner's page.
function admin(method, params, who, state, body = null) {
  if (!who) return answer(401, { error: SIGN_IN });
  if (!state.admin) return answer(404, { error: "not found" });
  const op = params.get("op") || "";
  if (method === "GET" && op === "beta") return answer(200, betaQueue());
  if (method === "GET" && op === "beta_testers") return answer(200, betaTesters());
  if (method === "GET" && op === "switches") return answer(200, SWITCHES_C);
  if (method === "GET" && op === "launch") return answer(200, adminLaunch());
  if (method === "GET" && op === "data") return answer(200, DATA);
  if (method === "GET" && op === "audit") return answer(200, { ready: true, rows: AUDIT, more: false });
  if (method === "GET" && op === "feedback") return answer(200, INBOX);
  if (method === "GET" && op === "people") return answer(200, adminPeople());
  if (method === "GET" && op === "firsts") return answer(200, adminFirsts(state));
  if (method === "POST" && op === "first_mark") {
    if (body?.on) state.marked?.add(`${body.kind}:${body.ref}`);
    else state.marked?.delete(`${body.kind}:${body.ref}`);
    return answer(200, { kind: body?.kind, ref: body?.ref, marked: body?.on === true });
  }
  if (method === "GET" && op === "plans") return answer(200, adminPlans());
  if (method === "GET" && op === "mail") return answer(200, adminMail(params));
  if (method === "GET" && op === "connector") return answer(200, adminConnector(params));
  if (method === "GET" && op === "site") return answer(200, withRunNow(adminSite()));
  if (method === "GET" && op === "person") {
    const one = adminPeople().people.find((p) => p.id === params.get("account"));
    return one ? answer(200, adminPerson(one)) : answer(404, { error: "no such account" });
  }
  if (method === "GET" && op === "overview") {
    const shared = MODELS.filter((m) => m.published);
    return answer(200, { tests: false, accounts: { all: ADMIN.accounts, joined_day: 3, joined_week: 19,
      signed_in_week: ADMIN.signed_in_this_week }, models: { published: shared.length, listed: shared.filter((m) => m.listed).length,
      published_week: 2 }, reports: { open: ADMIN.reports.length }, feedback: { new: 1, all: 1 },
    beta: { testers: 1, pool: BETA_POOL, applications: { new: 1, waitlist: 0, pending: 1 } },
    mail: { days: 7, beta: { sent: 6, dry: 0, failed: 1 }, answers: { sent: 1, dry: 0, failed: 0 } }, audit: AUDIT, switches: SWITCHES,
    firsts: (({ waiting, late }) => ({ waiting, late }))(adminFirsts(state)),
    pick: { title: WEEK_OPEN.title, ends_on: WEEK_OPEN.ends_on(), entries: WEEK_OPEN.entries.length } });
  }
  // The week's pick chosen, as api/admin.js pick answers it.
  if (method === "POST" && op === "pick") {
    return answer(200, { pick: 9, id: params.get("id"), chosen_at: new Date().toISOString(), until: new Date(Date.now() + 7 * 864e5).toISOString() });
  }
  if (method === "POST") return answer(200, { ok: true });
  // A reported photo, to look at: a picture, which the flow serves.
  if (op === "photo") return null;
  const commentOf = (one) => one && { id: one.id, model: one.model, name: modelOf(one.model)?.name ?? null, version: one.version,
    step: one.step, body: one.body, at: one.at, edited_at: one.edited_at, hidden: Boolean(one.hidden_at),
    removed: Boolean(one.removed_at), removed_by: one.removed_by, handle: personOf(one.author)?.handle ?? null, email: emailOf(one.author) };
  const small = (m) => m && { id: m.id, name: m.name, parts: m.parts, builds: statsOf(m.id)[2], remixes: remixesOf(m.id).length,
    tested: TESTED.has(m.id) };
  const everyone = [...PEOPLE, ...NO_PROFILE];
  return answer(200, {
    accounts: ADMIN.accounts, signed_in_this_week: ADMIN.signed_in_this_week, connectors: ADMIN.connectors,
    email: { sender: "Brickworks <noreply@brickworks.diy>", borrowing: null },
    people: everyone.map((one) => ({ id: one.account, email: one.email, joined: one.created_at, last_sign_in: one.last_sign_in,
      connectors: ADMIN.connectors_of[one.account]?.[0] || 0, connector_seen: ADMIN.connectors_of[one.account]?.[1] || null }))
      .sort(newestFirst("last_sign_in")),
    gallery: MODELS.filter((one) => one.listed && one.published).sort(newestFirst("listed_at")).map((one) => ({ id: one.id, name: one.name,
      author: one.author, parts: one.parts, listed_at: one.listed_at, email: emailOf(one.owner) })),
    reports: ADMIN.reports.map((one) => {
      const about = modelOf(one.model);
      const photo = PHOTOS.find((p) => p.id === one.photo);
      const list = one.collection ? LISTS.find((l) => l.id === one.collection) : null;
      return { id: one.id, model: one.model ?? null, handle: one.handle ?? null, collection: one.collection ?? null, reason: one.reason,
        note: one.note, contact: one.contact, at: one.at, name: about?.name ?? null, listed: about?.listed ?? null,
        email: about ? emailOf(about.owner) : null, comment: one.comment ? commentOf(COMMENTS.find((c) => c.id === one.comment)) : null,
        photo: photo ? { id: photo.id, words: photo.words, at: photo.at, hidden: false, removed: false, email: emailOf(photo.account) } : null,
        kind: reportKind(one, Boolean(photo)),
        list: list ? { name: list.name, description: list.description, wishlist: false, public: list.public, down: false,
          email: emailOf(list.owner) } : null };
    }).sort(newestFirst("at")).reverse(),
    comments: [...COMMENTS].sort(newestFirst("at")).map(commentOf),
    barred: ADMIN.barred.map((one) => ({ ...one, email: emailOf(one.account) })),
    barred_models: [{ id: "SpamModel1", name: "Free bricks here", at: "2026-10-02T10:05:00Z", email: emailOf(SPAMMER), account: SPAMMER }],
    tested: testRows().map(({ model: id, n, at, app, parts, steps }) => ({ model: id, n, at, app, parts, steps, name: modelOf(id).name }))
      .sort(newestFirst("at")),
    picks: { now: { pick: null, chosen: false, until: null, week: PICK.week, model: small(modelOf(PICK.model)) },
      choices: ADMIN.choices.map((one) => ({ ...one, name: modelOf(one.model).name, shown: Boolean(shownModel(one.model)?.listed) })),
      week: WEEK.map((one) => ({ week: one.week, model: small(modelOf(one.model)) })) },
    challenges: CHALLENGES_LISTED,
    week: { id: 41, title: WEEK_OPEN.title, ends_on: WEEK_OPEN.ends_on(), entries: WEEK_OPEN.entries.map((id) => {
      const m = modelOf(id);
      const who = PEOPLE.find((one) => one.account === m.owner);
      return { id, name: m.name, picture: `/m/${id}.webp?v=1`, by: who ? { name: who.name, handle: who.handle } : null };
    }) },
    year: true,
  });
}

/// The quick build open in the console (api/admin.js weekEntries, api/_console.js pickDue), its last day
/// tomorrow and none of the owner's choices made since it began: the Overview's reminder and the pick's
/// form list its three people's entries (uxaudit13 #10; hostdesk_flow).
const WEEK_OPEN = { title: "Tiny workshop", ends_on: () => new Date(Date.now() + 864e5).toISOString().slice(0, 10),
  entries: ["DesignFox1", "MikaRobot1", "DesignBrg1"] };

/// /api/oauth: what the connector's sign-in page asks (web/authorize.js).
function oauth(method, params, body, who) {
  const op = params.get("op") || "";
  // Your Claude connections, on your account page, and ending one.
  if (op === "connections") {
    return who ? answer(200, { connections: CONNECTIONS, before: true }) : answer(401, { error: SIGN_IN });
  }
  if (op === "disconnect") return who ? answer(200, { disconnected: 1 }) : answer(401, { error: SIGN_IN });
  const given = method === "GET" ? Object.fromEntries(params) : { ...(body && typeof body === "object" ? body : {}) };
  delete given.op;
  if (!given.client_id) return answer(400, { refuse: "Brickworks does not know the app that sent you here. Go back to it and add Brickworks again." });
  let to;
  try {
    to = new URL(given.redirect_uri || "https://claude.ai/api/mcp/auth_callback");
  } catch {
    return answer(400, { refuse: "The app that sent you here asked to be answered at an address it did not declare, so Brickworks will not send you there." });
  }
  const back = (query) => {
    const url = new URL(to);
    for (const [key, value] of Object.entries({ ...query, state: given.state || "", iss: ORIGIN })) url.searchParams.set(key, value);
    return url.href;
  };
  const refused = given.response_type !== "code" ? back({ error: "unsupported_response_type", error_description: "only response_type=code" })
    : !/^[A-Za-z0-9_-]{43}$/.test(given.code_challenge || "") || given.code_challenge_method !== "S256"
      ? back({ error: "invalid_request", error_description: "PKCE is required: code_challenge with code_challenge_method=S256" }) : null;
  const loopback = to.protocol === "http:" && ["127.0.0.1", "localhost", "[::1]"].includes(to.hostname);
  if (op === "check") {
    if (refused) return answer(200, { back: refused });
    const client = /(^|\.)claude\.(ai|com)$/.test(to.host) ? "Claude" : loopback ? "Claude Code" : "An MCP client";
    return answer(200, { client, client_name: client === "An MCP client" ? null : client,
      return_to: loopback ? `${to.hostname}:${to.port || "80"}` : to.host || to.protocol, loopback });
  }
  if (method !== "POST") return answer(400, { error: "invalid_request", error_description: `unknown op ${op}` });
  if (op === "remembered") return who ? answer(200, { ask: true }) : answer(401, { error: SIGN_IN });

  return answer(400, { error: "invalid_request", error_description: `unknown op ${op}` });
}

/// The models Sam's account keeps from the studio (api/models.js), newest
/// first: two of this checkout's own, each its file as the account keeps
/// it, its parts counted as the API counts them (partsIn). state.yours: the
/// names to keep (none for [], an account that keeps none yet).
const YOURS = [
  { name: "Red kart", file: "kart.ldr", saved_at: "2026-12-18T09:30:00Z" },
  { name: "Harbour boat", file: "boat.ldr", saved_at: "2026-12-17T16:05:00Z" },
];
let yoursRead = null;
function yoursKept() {
  yoursRead ||= YOURS.map((one) => {
    // The file as it is, its first line not the name it is kept under ("0
    // Boat" kept as Harbour boat), as a model saved unedited from another
    // file keeps its bytes: the studio opens it under the account's name.
    const raw = readFileSync(path.join(path.dirname(fileURLToPath(import.meta.url)), "../../models", one.file));
    return { ...one, raw, parts: partsIn(raw.toString("utf8")), sum: createHash("sha256").update(raw).digest("hex") };
  });
  return yoursRead;
}

/// /api/models: the list (no files), one model with its file (?name=), a
/// save answered as kept at the next version, and a delete as gone.
function accountModels(method, params, body, who, state) {
  if (!who) return answer(401, { error: SIGN_IN });
  const kept = yoursKept().filter((one) => !Array.isArray(state.yours) || state.yours.includes(one.name));
  if (method === "GET" && params.has("name")) {
    const one = kept.find((model) => model.name === params.get("name"));
    return one ? answer(200, { name: one.name, version: 1, parts: one.parts, sum: one.sum,
      model: gzipSync(one.raw).toString("base64") }) : answer(404, { error: `Your account has no model “${params.get("name")}”.` });
  }
  if (method === "GET") {
    return answer(200, { models: kept.map((one) => ({ name: one.name, version: 1, parts: one.parts, bytes: one.raw.length,
      sum: one.sum, saved_at: one.saved_at, base: 0 })), kept: { models: kept.length, bytes: kept.reduce((n, one) => n + one.raw.length, 0),
      most_models: 500, most_bytes: 64 * 1024 * 1024 }, ended: [] });
  }
  if (method === "POST") return answer(200, { name: String(body?.name || ""), version: (Number(body?.base) || 0) + 1 });
  if (method === "DELETE") return answer(200, { name: String(params.get("name") || ""), deleted: true });
  return answer(405, { error: "GET, POST or DELETE" });
}

/// /api/account: where to sign in, and who is signed in.
function account(method, params, body, who, state) {
  // The account deleted, with its address typed again.
  if (method === "POST" && params.get("op") === "delete") {
    if (!who) return answer(401, { error: SIGN_IN });
    return String(body?.confirm || "").toLowerCase() === EMAIL ? answer(200, { deleted: true, photos: 0 })
      : answer(422, { error: "Type your email address exactly as you sign in with it to delete this account." });
  }
  // The age question answered: it went, 13 or over.
  if (method === "POST" && params.get("op") === "age") {
    if (!who) return answer(401, { error: SIGN_IN });
    if (state.fresh) state.fresh.aged = true;
    return answer(200, { age: { ask: false, over_13: true } });
  }
  // The theme on the account (supabase/theme.sql): state.theme, or never
  // chosen; one sent is kept (state.theme is the caller's to change).
  if (params.get("op") === "theme") {
    if (!who) return answer(401, { error: SIGN_IN });
    if (method === "POST") return answer(200, { theme: body?.theme, kept: true });
    return answer(200, { theme: state.theme || "system", chosen: Boolean(state.theme), ready: true });
  }
  if (method !== "GET") return answer(405, { error: "GET, or POST ?op=age" });
  // orangecheck offered to everyone, with Connect's box, as brickworks.diy
  // answers (api/_oc_config.js orangecheckOffer), so the sign-in dialog is
  // judged as people see it; native is the desktop app's alone.
  // The parts where state.partsUrl says (a local export's own, for a flow
  // that starts the studio on the stand-in: your_models_flow), else none.
  const base = { enabled: true, url: DB, key: PUBLISHABLE, assistant: "own_key", parts_url: state.partsUrl || null,
    orangecheck: { ready: true, everyone: true, connect: true, native: null } };
  if (!who) return answer(200, { ...base, signed_in: false });
  // A new account (state.fresh) is asked until it answers.
  const ask = state.askAge === true || Boolean(state.fresh && !state.fresh.aged);
  return answer(200, { ...base, signed_in: true, email: EMAIL, master: state.admin === true,
    age: { ask, over_13: ask ? null : true } });
}

/// The sign-in service (DB/auth/v1/...): a session for EMAIL for any code
/// or refresh token (the owner's page renews its own on every load), but
/// the code WRONG_CODE, refused as Supabase refuses a wrong or spent one.
export const WRONG_CODE = "00000000";
function supabase(url, method, body) {
  if (method === "POST" && url.pathname === "/auth/v1/verify" && String(body?.token) === WRONG_CODE) {
    return answer(403, { code: 403, error_code: "otp_expired", msg: "Token has expired or is invalid" });
  }
  if (method === "POST" && ["/auth/v1/token", "/auth/v1/verify"].includes(url.pathname)) return answer(200, session());
  return null;
}

/// One browser request, answered as the deployment would: {status, json},
/// or null for what is not answered here (a picture, a page, the app's own).
export function apiAnswer(asked) {
  const said = answered(asked);
  // Each person in it with their own picture, as api/_faces.js gives it.
  if (said && said.json && typeof said.json === "object") facesOn(said.json, facesNow());
  return said;
}

function answered({ url, method = "GET", body, state = {} }) {
  const where = url instanceof URL ? url : new URL(String(url));
  const verb = String(method || "GET").toUpperCase();
  if (where.origin === DB) return supabase(where, verb, body);
  if (where.origin !== new URL(ORIGIN).origin) return null;
  const found = /^\/api\/([a-z]+)\/?$/.exec(where.pathname);
  if (!found) return null;
  const who = state.signedIn ? ME : null;
  const params = where.searchParams;
  if (verb === "OPTIONS") return answer(204, null);
  switch (found[1]) {
    case "account": return account(verb, params, body, who, state);
    case "otp": {
      const email = String(body?.email || "").trim();
      if (verb !== "POST") return answer(405, { error: "POST only" });
      return /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email) ? answer(200, { ok: true, expires_in_minutes: 10 })
        : answer(422, { error: "That is not an email address." });
    }
    case "people": return people(verb, params, body, who, state);
    case "share": return share(verb, params, who, state, body);
    // A Build together link's own page (invitepage): op=invite for the
    // stand-in's one live link, a link nobody made else.
    case "together": {
      // The shows open now (api/together.js op=live): none here, as the API
      // answers a handle with none.
      if (params.get("op") === "live" && verb === "GET") return answer(200, { live: [] });
      if (params.get("op") !== "invite" || verb !== "POST") return answer(400, { error: "which op?" });
      return body?.s === INVITE_SECRET ? answer(200, INVITE) : answer(404, { error: "no such session" });
    }
    case "admin": return admin(verb, params, who, state, body);
    case "oauth": return oauth(verb, params, body, who);
    // What you own (api/collection.js): the sets and loose parts.
    case "collection": return who ? answer(200, OWNED_SETS) : answer(401, { error: SIGN_IN });
    case "models": return accountModels(verb, params, body, who, state);
    // The interest form (api/plans.js): its refusals in its words, and
    // anything it takes answered as kept, which nothing here keeps.
    case "plans": {
      // The site notice (api/_console_switches.js noticeShown): state.notice,
      // else none, as the API answers with none set.
      if (params.get("op") === "notice" && verb === "GET") return answer(200, { notice: state.notice || null });
      if (params.get("op") === "beta") return beta(verb, body, who, state);
      if (params.get("op") === "beta_spots") return answer(200, { beta: "open", ...BETA_SPOTS });
      if (params.get("op") === "beta_join") {
        if (verb !== "POST") return answer(405, { error: "POST {via}" });
        return who ? answer(200, { beta: "open", signed_in: true, ...BETA_TESTER, spots: BETA_SPOTS }) : answer(401, { error: "Sign in to join the beta." });
      }
      // The beta hub (api/_beta.js betaHub): Sam is a tester.
      if (params.get("op") === "beta_hub") {
        return who ? answer(200, { tester: true, early: EARLY, new: NEW, known: KNOWN }) : answer(401, { error: "Sign in to see the beta hub." });
      }
      if (verb !== "POST") return answer(405, { error: "POST {email, plan, billing, note} or {email, forget: true}" });
      try {
        return answer(200, { said: entryOf(body).forget ? GONE : KEPT });
      } catch (trouble) {
        return answer(422, { error: trouble.message });
      }
    }
    default: return null;
  }
}

// ---------------------------------------------------------------------------
// The site in a browser, as deploy.sh serves it.

// Each model's picture, a model's as the gallery's cards and its page show
// it: cardlook's house cards (tests/fixtures/stand_in/, 480 x 360 WebP),
// one per model by its id, picked to fit its name; any other id (the
// crowd's, a flow's own) one of them by its id. The site's share card is
// the og card's alone: as every model's picture it read as an advert in
// every flow picture (askhelp, 2026-11-23).
const PICTURES = path.join(path.dirname(fileURLToPath(import.meta.url)), "../../tests/fixtures/stand_in");
const PICTURE_OF = {
  DesignAbc1: "wizards_tower", DesignGea1: "windmill", DesignFox1: "red_fox", DesignBrg1: "stone_gate",
  GoneModel1: "castle", DesignPar1: "gatehouse", MikaDraft1: "gatehouse", MikaRobot1: "robot",
  MikaTram01: "carriage", DesignRmx1: "castle", JoDraft001: "wizards_tower", PriyaDrft1: "wizards_tower",
  PriyaSpc01: "moon_rover", SamModel01: "tank_engine", SamModel02: "bakery",
  // A set's own picture (/library/set/<num>.webp): the set where there is one.
  "6080-1": "kings_castle",
};
const PICTURE_FILES = [...new Set(Object.values(PICTURE_OF))].sort();
const pictureBytes = new Map();
/// The picture for a model's or a set's [id], as bytes (WebP).
export function pictureOf(id) {
  let name = PICTURE_OF[id];
  if (!name) {
    let sum = 0;
    for (const letter of String(id)) sum = (sum * 31 + letter.charCodeAt(0)) >>> 0;
    name = PICTURE_FILES[sum % PICTURE_FILES.length];
  }
  if (!pictureBytes.has(name)) pictureBytes.set(name, readFileSync(path.join(PICTURES, `${name}.webp`)));
  return pictureBytes.get(name);
}

/// The docs as tools/docs_site.py builds them for a deployment, built
/// once into a folder of their own, gone when this process ends.
let docsAt = "";
function docsBuilt(web) {
  if (!docsAt) {
    docsAt = mkdtempSync(join(tmpdir(), "bw-docs-"));
    process.once("exit", () => rmSync(docsAt, { recursive: true, force: true }));
    execFileSync("python3", [path.join(web, "../tools/docs_site.py"), docsAt]);
  }
  return docsAt;
}

/// A file of [web] at the address deploy.sh serves it: bare names, / for
/// the landing page, /oauth/authorize for the connector's sign-in, and the
/// 404 page for anything else; each in a language at /de/... too (the 404
/// page for anything there is nothing at in it). The changelog filled as
/// tools/site.py fills it (and its changelog.json), and the docs (/docs, /docs/<page>, and each
/// in a language at /de/docs/<page>: its frame in the language) as tools/docs_site.py builds them.
export function staticFile(web, pathname) {
  const lang =/^\/(de|fr|es)(?=\/|$)/.exec(pathname)?.[1] || "";
  const rest = pathname.slice(lang ? lang.length + 1 : 0).replace(/\/$/, "") || "/";
  if (/^\/docs(?:\/[\w-]+)?$/.test(rest)) {
    const file = path.join(docsBuilt(web), lang, rest === "/docs" ? "docs.html" : `${rest.slice(1)}.html`);
    if (existsSync(file)) return { status: 200, body: readFileSync(file), type: TYPES[".html"] };
  }
  // What the docs' pages load beside them: their search's index, their pictures.
  if (!lang && /^\/docs\/(?:img\/)?[\w-]+\.(?:json|txt|webp)$/.test(rest)) {
    const file = path.join(docsBuilt(web), rest.slice(1));
    if (existsSync(file)) return { status: 200, body: readFileSync(file), type: TYPES[path.extname(file)] || "application/octet-stream" };
  }
  // The newest releases' heads, which tools/site.py writes beside the
  // changelog for the beta's page.
  if (pathname === "/changelog.json") {
    return { status: 200, body: execFileSync("python3", [path.join(web, "../tools/site.py"), "--whats-new"]), type: TYPES[".json"] };
  }
  const named = { "/oauth/authorize": "oauth/authorize.html" }[rest]
    || (/^\/together\/[A-Za-z0-9_-]{32}$/.test(rest) ? "together.html" : undefined);
  const own = lang ? `${lang}/` : "";
  // A folder's page is its index.html: /de, a language's landing page.
  const bare = pathname.slice(1).replace(/\/$/, "");
  const candidates = pathname === "/" ? ["index.html"] : named ? [lang ? `${own}${named}` : named.replace(/^oauth\//, "")]
    : [pathname.slice(1), `${bare}.html`, `${bare}/index.html`];
  for (const name of candidates) {
    if (!name || name.includes("..")) continue;
    const file = path.join(web, name);
    if (existsSync(file) && !file.endsWith(path.sep)) {
      try {
        if (path.basename(file) === "changelog.html") {
          const made = execFileSync("python3", [path.join(web, "../tools/site.py"), `--changelog=${lang || "en"}`]);
          return { status: 200, body: made, type: TYPES[".html"] };
        }
        return { status: 200, body: readFileSync(file), type: TYPES[path.extname(file)] || "application/octet-stream" };
      } catch { /* a directory: the next one */ }
    }
  }
  const missing = lang && existsSync(path.join(web, own, "404.html")) ? path.join(web, own, "404.html") : path.join(web, "404.html");
  return { status: 404, body: readFileSync(missing), type: TYPES[".html"] };
}

/// A person's own picture (api/people.js ?op=avatar): its bytes, null for
/// one that may not be shown, undefined for a request that is not one.
function avatarFile(url) {
  if (url.pathname !== "/api/people" || url.searchParams.get("op") !== "avatar") return undefined;
  const id = url.searchParams.get("id");
  return [...facesNow().values()].includes(id) ? AVATARS.find((one) => one.id === id).bytes : null;
}

// A model's page shows its cut-out (/m/<id>.cutout.webp?w=, api/share.js):
// the model's own picture here too, not the server's cut of the database's
// one-pixel stand-in, which drew every model page's picture as an empty
// frame (personfixC, 12-12).
export const isPicture = (url) => /^\/m\/[A-Za-z0-9]{10}(\/v\/\d+)?(\.cutout)?\.(png|webp)$/.test(url.pathname)
  // A set's own picture (api/share.js catalog_photo), or its flat lay.
  || /^\/library\/set\/[A-Za-z0-9][A-Za-z0-9.-]{0,29}\.(webp|jpg)$/.test(url.pathname);
/// A photo's card copy (?size=card), as against the whole kept photo.
const isCard = (url) => url.pathname === "/api/people" && url.searchParams.get("op") === "photo_file"
  && url.searchParams.get("size") === "card";
/// Each photo's files as the server keeps them: {whole, card}, the whole a
/// JPEG at the size its row says (a sky over a ground, with a brick in the
/// middle) and its copy for the cards made from it by api/_photo.js cardOf.
/// A photo with no row here: share.png's size.
const photoFiles = new Map();
function photoFilesOf(id) {
  if (!photoFiles.has(id)) {
    const row = PHOTOS.find((one) => one.id === id) || { width: 1200, height: 630 };
    const [w, h] = [row.width, row.height];
    const data = new Uint8Array(w * h * 4);
    for (let y = 0; y < h; y++) {
      for (let x = 0; x < w; x++) {
        const brick = Math.abs(x - w / 2) < w * 0.18 && Math.abs(y - h * 0.55) < h * 0.14;
        const colour = brick ? [200, 40, 40] : y < h * 0.6 ? [90 + (x / w) * 60, 140, 200] : [90, 130 + (x / w) * 40, 70];
        data.set([...colour.map(Math.round), 255], (y * w + x) * 4);
      }
    }
    const image = { data, width: w, height: h };
    photoFiles.set(id, { whole: Buffer.from(encodeJpeg(image, 85).data), card: cardOf(image).bytes });
  }
  return photoFiles.get(id);
}

/// Every request of [context] answered as a deployment of [web] and [api]
/// would: their files, the server's pages made by [api]'s handlers (with
/// the security policy they send), every API call by apiAnswer with
/// [state], and the sign-in service. With [remote] the pages are that
/// deployment's ([headers] sent with each) and only the API is answered
/// here, as its Supabase project [remoteDb] where the page asks that.
export async function serveSite(context, { web, api, remote = "", headers = {}, remoteDb = "", state = {} }) {
  const asProject = (text) => (remoteDb ? text.split(DB).join(remoteDb) : text);
  await context.route(/.*/, async (route) => {
    const request = route.request();
    const url = new URL(request.url());
    // A deployment's pages may reach only its own Supabase project (their
    // policy), so there the stand-in answers as that project.
    const db = url.origin === DB || url.origin === remoteDb;
    const ours = url.origin === ORIGIN || db || (remote && url.origin === new URL(remote).origin);
    // Anything else to whatever else answers it (browser.mjs quiets the
    // visit counter); nothing else is fetched from here.
    if (!ours) return route.fallback();
    if (url.pathname === "/api/people" && url.searchParams.get("op") === "photo_file") {
      const files = photoFilesOf(String(url.searchParams.get("id") || ""));
      return route.fulfill({ status: 200, contentType: "image/jpeg", body: isCard(url) ? files.card : files.whole });
    }
    if (isPicture(url)) {
      const id = /^\/(?:m|library\/set)\/([A-Za-z0-9][A-Za-z0-9.-]*?)(?:\/v\/\d+)?(?:\.cutout)?\.(?:png|webp|jpg)$/.exec(url.pathname)?.[1] || "";
      return route.fulfill({ status: 200, contentType: "image/webp", body: pictureOf(id) });
    }
    // A part's geometry, which a model's Parts list draws each lot from
    // (web/part-pictures.js): a deployment's from its own store, here from
    // this checkout's catalogue, as the store serves it.
    const mesh = db && /^\/storage\/v1\/object\/public\/parts\/([0-9a-f]{8,64})\.lbm$/.exec(url.pathname);
    if (mesh) {
      if (remote) return route.fallback();
      const file = path.join(web, "..", "assets", "generated", "parts", `${mesh[1]}.lbm`);
      return existsSync(file)
        ? route.fulfill({ status: 200, contentType: "application/octet-stream", body: readFileSync(file),
          headers: { "access-control-allow-origin": "*", "cache-control": "public, max-age=31536000, immutable" } })
        : route.fulfill({ status: 400, contentType: "application/json", body: '{"error":"not_found"}',
          headers: { "access-control-allow-origin": "*" } });
    }
    const face = avatarFile(url);
    if (face !== undefined) {
      return face ? route.fulfill({ status: 200, contentType: "image/jpeg", body: face })
        : route.fulfill({ status: 404, contentType: "text/plain", body: "" });
    }
    // The LDraw library's list (api/share.js library), the minifigures'
    // (figList, collect1), and the sets the
    // Based on dialog offers as a name is typed (api/_bases.js setFind),
    // made by the real handler from this checkout's catalogue, as a set's
    // page is. On a deployment's pages too ([remote]): asked only on the
    // stand-in's own origin, they fell to apiAnswer, which has no such op,
    // and /sets and /minifigures said "The gallery did not load just now" in
    // every a11y and design run against a preview since a7045ccc1 (12-10).
    // A link's model (?id=X, v=N), as the viewer and a copy open it: the
    // real handler's answer, with the file the store holds for it. Answered
    // 404 here, the studio's ?copy= never opened the model it asked for.
    if (!db && url.pathname === "/api/share" && (["library", "set_find", "figs"].includes(url.searchParams.get("op"))
      || (request.method() === "GET" && !url.searchParams.has("op") && url.searchParams.get("id")))) {
      const made = await serverAsk(api, { name: "share", query: Object.fromEntries(url.searchParams) });
      return route.fulfill({ status: made.status, contentType: "application/json", body: made.html });
    }
    if (db || url.pathname.startsWith("/api/")) {
      let body;
      try {
        body = request.postData() ? JSON.parse(request.postData()) : undefined;
      } catch {
        body = undefined;
      }
      const signedIn = Boolean(request.headers().authorization);
      // Asked as of the stand-in's own site and project, whichever answered.
      const asked = new URL(url.pathname + url.search, db ? DB : ORIGIN);
      const said = apiAnswer({ url: asked, method: request.method(), body, state: { ...state, signedIn } });
      if (!said) return route.fulfill({ status: 404, contentType: "application/json", body: "{}" });
      return route.fulfill({ status: said.status, contentType: "application/json", body: asProject(JSON.stringify(said.json)) });
    }
    // A deployment's own, with its bypass, to the routes made before this
    // one: the machine's copy of its files (storage_mirror.mjs), then the
    // network. A continue went past the copy, so each of the 36 flows that
    // serve a deployment so asked it for every file on every page (owncut).
    if (remote) return route.fallback({ headers: { ...request.headers(), ...headers } });
    if (/^\/(m|u|c|library|(?:de|fr|es)\/(?:library|m|u|c)|sitemaps)\//.test(url.pathname)
      || /^\/oembed\/?$|^\/sitemap[.]xml$/.test(url.pathname)
      || /^\/((?:de|fr|es)\/)?talk(?:\/(?:new|b\/[a-z]+))?\/?$/.test(url.pathname)
      // The village: its page, scene and pictures (api/_village.js).
      || /^\/((?:de|fr|es)\/)?village(?:\/?|\/scene[.]json|[.]png|\/[1-9][0-9]{0,5}[.]png)$/.test(url.pathname)
      || (/^\/((?:de|fr|es)\/)?challenge\/?$/.test(url.pathname) && /^[1-9][0-9]{0,15}$/.test(url.searchParams.get("id") || ""))) {
      const made = await serverPage(api, url.pathname + url.search);
      // With the security policy the server sends with it. A picture the
      // server makes (/m/X.cutout.png) as the bytes and type it answered:
      // sent as an empty page, every cut-out failed to draw, and a model's
      // page and a profile's banner said "No picture".
      // A model's file and its parts lists (/m/X.mpd, /m/X/parts.json)
      // as their own type, named as they download.
      const policy = made.headers?.["content-security-policy"];
      const named = made.headers?.["content-disposition"];
      return route.fulfill({ status: made.status, body: made.bytes ?? made.html,
        contentType: made.headers?.["content-type"] || "text/html; charset=utf-8",
        headers: { ...(policy ? { "content-security-policy": policy } : {}), ...(named ? { "content-disposition": named } : {}) } });
    }
    const file = staticFile(web, url.pathname);
    // A page served as a file says the beta as the deploy wrote it into it
    // (tools/web/beta_stamp.mjs): this stand-in's own (open unless a flow set
    // it off), said an hour before the run, as by the deploy before the visits.
    const body = file.type === TYPES[".html"]
      ? sayBeta(String(file.body), (process.env.BRICKWORKS_BETA ?? "open") === "open" ? "open" : "off", FILES_STAMPED) : file.body;
    return route.fulfill({ status: file.status, contentType: file.type, body });
  });
}

/// When the deploy wrote the beta into the file pages: an hour before the run
/// (web/theme.js takes a page's word for a day).
const FILES_STAMPED = Date.now() - 3600000;
