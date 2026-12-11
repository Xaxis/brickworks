// The docs pictures' world, written into docs-site/pictures/answers/: the
// shared test account's own models and what the site and its database
// answer about them, for tools/web/docs_shots_flow.mjs's "use". Cards are
// api/_directory.js cardOf's, rules web/card.js rulesSaid's, the Tested mark
// api/_tested.js's, so a change to their shapes is one run of this away:
//
//   node tools/web/docs_world.mjs
//
// The models are this checkout's own examples (models/*.ldr, made by
// Brickworks), never a real person's; their pictures are
// docs-site/pictures/files/<id>.webp, rendered with tools/probe.sh
// render_probe --view=hero --look=product --transparent=1.
// The sports car's three remixes (remix-line and remix-tree, in
// docs-site/pictures/model-pages.json) are models of their own beside them,
// DocsSprt02-04.ldr, each made from models/sports_car.ldr as its first line
// says; pictured the same way at 1200 x 630 (<id>.cutout.png) and cut to the
// sports car's framing at 480 x 360 (<id>.webp) (polish3, 12-08: the recipe
// had answered all three with the red car's picture).
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
const wt = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const outDir = path.join(wt, "docs-site/pictures/answers");
const dir = await import(pathToFileURL(path.join(wt, "api/_directory.js")).href);
const cards = await import(pathToFileURL(path.join(wt, "web/card.js")).href);
const tested = await import(pathToFileURL(path.join(wt, "api/_tested.js")).href);
const notices = await import(pathToFileURL(path.join(wt, "api/_notifications.js")).href);
const fs = await import("node:fs");
const TB = "d0c5d0c5-d0c5-4d0c-8d0c-d0c5d0c5d0c5";
const BY = { handle: "test-builder", name: "Test builder" };
const EMAIL = "you@example.com";
const M = [
  ["DocsSprt01", "sports_car", "Sports car and its driver", 187, 35, "vehicle", ["car", "sports", "racing"],
    { tested: true, made_with: "hand", builds: 14, likes: 23, remixes: 2, comments: 3, moves: ["steering"],
      description: "A red two-seater with its driver, and a steering wheel that turns the front wheels. "
        + "Built to be built: each step stands on its own." }],
  ["DocsShop01", "corner_shop", "Corner shop", 797, 132, "town", ["modular", "shop", "town"],
    { tested: true, made_with: "hand", builds: 11, likes: 31, remixes: 1, comments: 4 }],
  ["DocsFire01", "station", "Fire station", 535, 120, "town", ["fire", "station", "town"],
    { tested: true, made_with: "assistant", builds: 9, likes: 19, remixes: 1, comments: 2 }],
  ["DocsOwl001", "barn_owl", "Barn owl", 1032, 130, "nature", ["owl", "bird", "animal"],
    { tested: false, made_with: "assistant", builds: 7, likes: 27, comments: 1 }],
  ["DocsRckt01", "three_core_rocket", "Three-core rocket", 353, 65, "space", ["rocket", "space"],
    { tested: true, made_with: "assistant", builds: 6, likes: 15, remixes: 1 }],
  ["DocsOrry01", "orrery", "Orrery", 520, 136, "mechanism", ["orrery", "planets", "technic"],
    { tested: false, made_with: "hand", builds: 5, likes: 12, technic: true, moves: ["crank"] }],
  ["DocsKart01", "kart", "Technic go-kart", 57, 20, "vehicle", ["technic", "kart"],
    { tested: true, made_with: "hand", builds: 8, likes: 9, technic: true, moves: ["steering"] }],
  ["DocsLite01", "lighthouse", "Lighthouse", 84, 12, "architecture", ["lighthouse", "coast"],
    { tested: true, made_with: "hand", builds: 6, likes: 8 }],
  ["DocsHous01", "house", "Little house", 71, 10, "town", ["house", "town"],
    { tested: false, made_with: "hand", builds: 5, likes: 6 }],
  ["DocsTree01", "tree", "Tree", 69, 9, "nature", ["tree"], { tested: true, made_with: "hand", builds: 4, likes: 5 }],
  ["DocsRock01", "rocket", "Rocket", 68, 10, "space", ["rocket", "space"],
    { tested: true, made_with: "hand", builds: 3, likes: 4 }],
  ["DocsBoat01", "boat", "Boat", 49, 8, "vehicle", ["boat", "water"],
    { tested: false, made_with: "hand", builds: 2, likes: 3 }],
];
const day = (n) => `2026-10-${String(30 - n).padStart(2, "0")}T10:00:00Z`;
const rows = M.map(([id, file, name, parts, steps, kind, tags, x], n) => ({
  id, name, author: BY.name, parts, has_image: true, has_thumb: true, listed_at: day(n), updated_at: day(n),
  kind, tags, licence: "cc-by-4.0", steps, own_steps: true, technic: false, views: 0, likes: 0, builds: 0,
  remixes: 0, comments: 0, by: BY, tested: false, made_with: null, moves: [], motions: [], ...x,
  description: x.description || null, _file: file }));
const byId = Object.fromEntries(rows.map((r) => [r.id, r]));
const dbRow = (r) => { const { _file, description, ...rest } = r; return rest; };
const card = (r) => {
  const c = dir.cardOf("https://brickworks.diy", dbRow(r));
  return { ...c, url: `/m/${r.id}`, image: `/m/${r.id}.png`, thumb: c.thumb.replace("https://brickworks.diy", "") };
};
const main = rows[0];
const LISTS = [
  { id: "DocsList01", name: "Cars to build", public: true, models: ["DocsSprt01", "DocsKart01", "DocsBoat01", "DocsRckt01"],
    description: "Things with wheels, and a boat.", followers: 4 },
  { id: "DocsList02", name: "Small and quick", public: true, models: ["DocsLite01", "DocsHous01", "DocsTree01", "DocsRock01"],
    description: "Under 100 parts each.", followers: 2 },
  { id: "DocsList03", name: "Town", public: true, models: ["DocsShop01", "DocsFire01", "DocsHous01"], description: null,
    followers: 1 },
  { id: "DocsList04", name: "Ideas for later", public: false, models: ["DocsOwl001"], description: null, followers: 0 },
];

// ---- what anyone is answered: the gallery, a model's page, collections, the challenge
const A = {};
for (const r of rows) A[`/m/${r.id}.webp`] = { file: `docs-site/pictures/files/${r.id}.webp` };
// Each model's page asks for its picture at the screen's size (below): the
// rocket's alternate-build page drew an empty frame without it.
for (const r of rows) A[`/m/${r.id}.cutout.webp`] = { file: `docs-site/pictures/files/${r.id}.webp` };
A[`/m/${main.id}.cutout.png`] = { file: `docs-site/pictures/files/${main.id}.cutout.png` };
// The page's picture at the screen's size (api/share.js, /m/X.cutout.webp?w=):
// unanswered, the page hid it, and a picture waiting on it never came.
A[`/m/${main.id}.cutout.webp`] = { file: `docs-site/pictures/files/${main.id}.cutout.png` };
A[`/m/${main.id}.png`] = { file: `docs-site/pictures/files/${main.id}.cutout.png` };
A["/api/share?op=list"] = {
  q: "", sort: "top", page: 1, per_page: 24, more: false, models: rows.map(card),
  kinds: dir.KINDS, sizes: Object.entries(dir.SIZES).map(([id, s]) => ({ id, label: s.label })),
  sorts: Object.entries(dir.SORTS).map(([id, label]) => ({ id, label })),
  windows: Object.entries(dir.WINDOWS).map(([id, one]) => ({ id, label: one.label })),
  mades: Object.entries(dir.MADES).map(([id, label]) => ({ id, label })), following: false, score: dir.SCORE };
A["/api/share?op=shelves"] = {
  pick: { chosen: false, week: { builds: 4, remixes: 1, tested: true }, model: card(main) },
  small: { models: rows.filter((r) => r.parts < 200).map(card).slice(0, 8), more: false }, score: dir.SCORE };
A["/api/plans?op=beta"] = { beta: "off" };
A["/api/plans?op=beta_spots"] = { beta: "off" };
A["/api/share?op=seen"] = { status: 204, body: {} };
A[`/api/people?op=comments&id=${main.id}`] = { model: main.id, ready: true, version: 1, newest: 1, open: true,
  replies: true, count: 0, comments: [], you: { signed_in: false, may_write: false,
    why_not: "Sign in to add a comment: we email you a code, no password.", owner: false } };
A["/api/people?op=follows&handle=test-builder"] = { handle: "test-builder", ready: true, followers: 6, following: 0,
  shows: true, you_follow: false, mine: false, may: false,
  why_not: "Sign in to follow people: we email you a code, no password.", signed_in: false };
const listCard = (l) => ({ id: l.id, name: l.name, count: l.models.length, followers: l.followers, by: BY,
  covers: l.models.slice(0, 4).map((id) => card(byId[id]).thumb) });
const shownLists = LISTS.filter((l) => l.public);
A["/api/people?op=collections"] = { ready: true, searched: true, sort: "recent", page: 1, total: shownLists.length,
  pages: 1, collections: shownLists.map(listCard) };
A["/api/people?op=list_follows"] = { follows: Object.fromEntries(shownLists.map((l) => [l.id, { id: l.id, ready: true,
  followers: l.followers, you_follow: false, mine: false, may: true, signed_in: false }])), signed_in: false };
const RULES = { most_parts: 1500, set_number: null, set_name: null, tested: true };
const entry = (id, way, at) => ({ ...card(byId[id]), way, entered_at: at, keeps: true, votes: null, winner: false, won: [] });
const CHALLENGE = { id: 7, title: "Wheels and tracks", brief: "Build something that rolls: a car, a cart, a train or a rover, in under 1,500 parts.",
  starts_on: "2026-11-01", ends_on: "2026-11-30", state: "open", test: false, settled: false,
  rules: { most_parts: 1500, set: null, tested: true }, rules_said: cards.rulesSaid(RULES),
  days_said: "1 November 2026 to 30 November 2026",
  groups: [
    { way: "hand", label: "Built by hand", entries: [entry("DocsSprt01", "hand", "2026-11-02T10:00:00Z"), entry("DocsKart01", "hand", "2026-11-03T10:00:00Z")] },
    { way: "assistant", label: "Built with the assistant", entries: [entry("DocsRckt01", "assistant", "2026-11-04T10:00:00Z")] },
  ], winners: [] };
// This week's quick build (api/_prompts.js): the house's template and its
// two entries, their pictures drawn by tools/prompt_pictures.mjs.
const HOUSE = { handle: "brickworks", name: "Brickworks" };
const houseRow = (id, name, parts, at, x = {}) => ({ id, name, author: HOUSE.name, parts, has_image: true, has_thumb: true,
  listed_at: at, updated_at: at, kind: "town", tags: ["quick-build"], licence: "cc-by-4.0", steps: 1, own_steps: true,
  technic: false, views: 0, likes: 0, builds: 0, remixes: 0, comments: 0, by: HOUSE, tested: false, made_with: "assistant",
  moves: [], motions: [], ...x });
const PROMPT_ROWS = [houseRow("DocsTmpl01", "Habitat: the template", 1, "2026-11-23T00:41:00Z", { made_with: "hand", remixes: 2 }),
  houseRow("DocsHab001", "Reading nook", 27, "2026-11-23T01:41:00Z"), houseRow("DocsHab002", "Garden shed", 26, "2026-11-23T01:42:00Z")];
const promptCard = (r) => {
  const c = dir.cardOf("https://brickworks.diy", r);
  return { ...c, url: `/m/${r.id}`, image: `/m/${r.id}.png`, thumb: c.thumb.replace("https://brickworks.diy", "") };
};
for (const r of PROMPT_ROWS) A[`/m/${r.id}.webp`] = { file: `docs-site/pictures/files/${r.id}.webp` };
const PROMPT = { id: 21, title: "Habitat", brief: "A home for one minifigure on an 8×8 plate: a room, a nook, a nest, a lair. "
  + "Keep it within 10 bricks tall, so every habitat of the week stacks into one tower.", starts_on: "2026-11-23",
  ends_on: "2026-11-29" };
A["/api/people?op=challenge&id=21"] = { ready: true, challenge: null, prompt: { kind: "prompt", ...PROMPT, ended_on: null,
  state: "open", test: false, days_said: "23 November 2026 to 29 November 2026", template: promptCard(PROMPT_ROWS[0]),
  start: "/app?copy=DocsTmpl01", stack: null, makers: 1,
  entries: PROMPT_ROWS.slice(1).reverse().map((r) => ({ ...promptCard(r), way: "assistant", entered_at: r.listed_at })) } };
A["/api/people?op=challenge"] = { ready: true, year: true, challenge: CHALLENGE,
  next: { id: 8, title: "Winter lights", brief: "A scene with lights in the windows: a street, a station, a cabin.", starts_on: "2026-12-01", ends_on: "2026-12-31" },
  past: [], prompt_now: { ...PROMPT, page: "https://brickworks.diy/challenge?id=21", start: "/app?copy=DocsTmpl01", entries: 2 } };

// ---- what the database answers a page the server makes (/m/DocsSprt01)
const D = {};
D["rest/v1/rpc/directory_model"] = { ...dbRow(main), description: main.description, listed: true, from: [], remixes_listed: [] };
D["rest/v1/rpc/directory_models"] = rows.slice(1, 7).map(dbRow);
D[`rest/v1/share_versions?model=eq.${main.id}`] = [{ n: 1, at: day(0), note: null, parts: main.parts, steps: main.steps,
  bytes: main.parts * 117, has_image: true, changes: null, first_changed: null, remixed_from_version: null }];
D[`rest/v1/shared_models?id=eq.${main.id}`] = [{ id: main.id, owner: TB, test: false }];
D[`storage/v1/object/shared-models/${main.id}.mpd`] = { file: `models/${main._file}.ldr` };
D["rest/v1/people?"] = [{ account: TB, handle: BY.handle, name: BY.name }];
D["rest/v1/rpc/shown_publicly"] = true;
D["rest/v1/rpc/model_lists"] = [];
D["rest/v1/rpc/model_bases_of"] = [];
D["rest/v1/rpc/avatars_of"] = [];
D["rest/v1/build_photos?"] = [];
// Its Tested mark, as the app's four tests found it (api/_tested.js).
const TESTED = { n: 1, at: day(0), app: "0.3.0", parts: main.parts, steps: main.steps, passed: true, cleared_at: null,
  cleared_why: null, tests: { stands: { ok: true, why: "every step stands on what is under it" },
    steps: { ok: true, why: "each part goes on from where it is shown" },
    parts: { ok: true, why: "every part is made in its colour" }, whole: { ok: true, why: "every part holds on" } } };
D[`rest/v1/share_tests?model=eq.${main.id}`] = [TESTED];

const world = { "$comment": "The docs pictures' world: the shared test account's own models (Test builder, "
  + "you@example.com), what the site answers about them and what its database answers a page the server makes. "
  + "Pictures in docs-site/pictures/files/, from tools/probe.sh render_probe of models/*.ldr. "
  + "Written by tools/web/docs_world.mjs: change it there.", answers: A, db: D };
fs.writeFileSync(`${outDir}/test-account.json`, JSON.stringify(world, null, 1) + "\n");

// ---- signed in as the test account
const S = {};
S["/api/account"] = { enabled: true, url: "https://sign-in.example", key: "docs", assistant: "own_key", parts_url: null,
  signed_in: true, email: EMAIL, master: false, age: { ask: false, over_13: true }, beta: { tester: false, early: [] } };
S["https://sign-in.example/auth/v1/token"] = { access_token: "docs", token_type: "bearer", expires_in: 3600,
  refresh_token: "docs", user: { id: TB, email: EMAIL } };
S["/api/account?op=theme"] = { theme: "system", chosen: false, ready: true };
S["/api/people?op=feed_count"] = { count: 5, notifications: 2, feed: 3, signed_in: true, ready: true, me: BY };
S["/api/people?op=me"] = { profile: { handle: BY.handle, name: BY.name, bio: "Cars, little shops and the odd owl, each with its steps.",
  created_at: "2026-05-11T09:00:00Z" },
  collections: LISTS.map((l) => ({ id: l.id, name: l.name, public: l.public, updated_at: "2026-11-02T10:00:00Z",
    description: l.description, count: l.models.length })),
  mail: { comments: true, models: true, versions: false, photos: false, remixes: false, ready: true, kinds: true },
  follows: { ready: true, shows_follows: false },
  showcase: { ready: true, links: [], banner: main.id, pins: [], models: rows.map((r) => ({ id: r.id, name: r.name, picture: true })) },
  avatar: { ready: true, picture: null, removed: false }, likes: { ready: true, shows_likes: false } };
const levels = [["designer", 12, 3, 6, 10, 25], ["built", 80, 3, 6, 50, 100], ["builder", 0, 0, 5, 0, 1],
  ["remixed", 5, 2, 4, 5, 25], ["tested", 8, 2, 4, 5, 10], ["challenger", 2, 1, 4, 1, 3]];
S["/api/people?op=profile&handle=test-builder"] = { handle: BY.handle, name: BY.name,
  bio: "Cars, little shops and the odd owl, each with its steps.", since: "2026-05-11T09:00:00Z", models_count: rows.length,
  likes: rows.reduce((s, r) => s + r.likes, 0), followers: 6, following: 0,
  designer: { models: rows.length, builds: rows.reduce((s, r) => s + r.builds, 0), remixes: 5, comments: 10, tested: 8,
    likes: rows.reduce((s, r) => s + r.likes, 0), builders: 9, followers: 6, photos: [] },
  collections: shownLists.map((l) => ({ id: l.id, name: l.name, description: l.description, count: l.models.length })),
  built: [], url: "/u/test-builder", page: 1, per_page: 24, more: false, models: rows.map(card), liked_count: null,
  banner: main.id, pins: [],
  achievements: [
    { id: "designer", level: 3, name: "Designer · ten models", said: "Level 3 of 6: 12 models listed in the gallery" },
    { id: "built", level: 3, name: "Built · fifty times", said: "Level 3 of 6: 80 builds finished to the last step" },
    { id: "tested", level: 2, name: "Tested · five models", said: "Level 2 of 4: 8 models marked Tested" },
    { id: "remixed", level: 2, name: "Remixed · five times", said: "Level 2 of 4: 5 remixes" },
    { id: "challenger", level: 1, name: "Challenger · first challenge", said: "Level 1 of 4: 2 challenges entered" }],
  levels: levels.map(([track, n, level, of, reached, next]) => ({ track, n, level, of, reached, next })) };
S["/api/people?op=favourites"] = { page: 1, per_page: 24, more: false, models: [card(byId.DocsShop01), card(byId.DocsOwl001)] };
S["/api/people?op=following"] = { mine: true, ready: true, following: [] };
// What keep.js asks of every card and a model's page (api/_mylists.js keeps):
// Saved, and each list with who sees it, Ideas for later shared by its link
// (lists2a) so the panel shows all three.
const LINKED = "DocsList04";
const seen = (l) => (l.public ? "public" : l.id === LINKED ? "link" : "private");
const listed = (l) => ({ id: l.id, name: l.name, description: l.description, public: l.public, visibility: seen(l),
  link: seen(l) === "link" ? `https://brickworks.diy/c/${l.id}?link=DocsLinkKey0000000000a` : null, kind: null,
  sort: "added", cover: null, down: false, sets: 0, models: l.models.length, count: l.models.length,
  updated_at: "2026-11-02T10:00:00Z" });
S["/api/people?op=keeps"] = { signed_in: true, want: null, lists: LISTS.map((l) => listed(l)),
  sets: {}, models: Object.fromEntries(rows.map((r) => [r.id, { saved: r.id === main.id,
    lists: LISTS.filter((l) => l.models.includes(r.id)).map((l) => l.id) }])) };
// Your lists (/lists, api/_mylists.js yourLists): the same lists, and one
// only you see, Weekend builds, to share (lists2a: Share asks who may open
// it, Anyone with the link chosen); Small and quick's Add sets answered
// with what it would add, nothing written (op=import_preview).
const WEEKEND = { id: "DocsList05", name: "Weekend builds", public: false, models: ["DocsShop01", "DocsHous01", "DocsTree01"],
  description: null, followers: 0 };
S["/api/people?op=lists"] = { lists: [...LISTS, WEEKEND].map(listed), owned: { sets: 0, unique: 0, pieces: 0, shown: false },
  saved: { models: 1 }, profile: { handle: BY.handle } };
for (const l of [WEEKEND, LISTS[1]]) {
  S[`/api/people?op=list_items&id=${l.id}`] = { ...listed(l), mine: true, by: { handle: BY.handle, name: BY.name },
    url: `https://brickworks.diy/c/${l.id}`, total: l.models.length, page: 1, more: false,
    items: l.models.map((id) => ({ key: `model:${id}`, kind: "model", card: card(byId[id]) })) };
}
S["/api/people?op=import_preview"] = { into: LISTS[1].id, matched: ["10497-1", "75192-1", "42115-1"], already: ["6080-1"],
  missing: ["99999-1"], counts: { matched: 3, already: 1, missing: 1 } };
S["/api/people?op=alike"] = { handle: BY.handle, name: BY.name, designers: [], yours: true };
S["/api/people?op=follows&handle=test-builder"] = { handle: BY.handle, ready: true, followers: 6, following: 0, shows: true,
  you_follow: false, mine: true, may: false, why_not: "That is you.", signed_in: true };
S[`/api/people?op=marks&id=${main.id}`] = { liked: false, favourite: true, collections: LISTS.map((l) => ({ id: l.id,
  name: l.name, public: l.public, has: l.models.includes(main.id) })) };
S[`/api/people?op=challenge_entry&id=${main.id}`] = { mine: true, ready: true, challenge: { id: CHALLENGE.id,
  title: CHALLENGE.title, starts_on: CHALLENGE.starts_on, ends_on: CHALLENGE.ends_on,
  days_said: "1 Nov 2026 to 30 Nov 2026", rules_said: CHALLENGE.rules_said, rules: RULES },
  entry: null, entries: 0, in_gallery: true, keeps: true, broken: [] };
S[`/api/people?op=comments&id=${main.id}`] = { model: main.id, ready: true, version: 1, newest: 1, open: true,
  replies: true, count: 0, comments: [], you: { signed_in: true, may_write: true, why_not: "", owner: true } };
// The designer's own page asks what only its owner is told.
S[`/api/share?op=bases&id=${main.id}`] = { bases: [], mine: true, ready: true };
S[`/api/share?op=tested&id=${main.id}`] = { id: main.id, version: 1, tested: tested.ownerMark(TESTED) };
S[`/api/people?op=photos&id=${main.id}`] = { model: main.id, owner: true, photos: [], mine: [], left: 3 };
S["/api/orangecheck?op=status"] = { ready: true, did: false, only: false, fresh: false };
S["/api/oauth?op=connections"] = { connections: [], before: false };
S["/api/plans?op=feedback"] = { beta: false, reports: [] };
// Notifications (and the account menu's newest five, its first five), as
// api/_notifications.js draws them from what the database hands it, on a
// day of its own (NOW), so a picture never says the day's "2 hours ago";
// and what the account chose (Settings' grid, Muted models).
const NOW = Date.parse("2026-11-20T12:00:00Z");
const ago = (minutes) => new Date(NOW - minutes * 60000).toISOString();
const MIA = { handle: "mia-builds", name: "Mia" };
const LEO = { handle: "leo-bricks", name: "Leo" };
const SAM = { handle: "sam-makes", name: "Sam" };
const noticeRows = [
  { kind: "comment", at: ago(12), on: "DocsSprt01", model: "DocsSprt01", comment: 41, by: MIA,
    said: "The steering really works. My son built it twice." },
  { kind: "likes", at: ago(40), on: "DocsSprt01", model: "DocsSprt01", likes: 4, day: "2026-11-20" },
  { kind: "photo", at: ago(95), on: "DocsSprt01", model: "DocsSprt01", photo: "DocsPhoto1", words: "Ours, in blue", yours: true, by: LEO },
  { kind: "reply", at: ago(150), on: "DocsShop01", model: "DocsShop01", comment: 52, parent: 50, by: SAM,
    said: "The awning is two slopes, yes." },
  { kind: "achievement", at: ago(300), track: "designer", level: 3, of: 6, reached: 10 },
  { kind: "remix", at: ago(420), on: "DocsOwl001", model: "DocsOwlRmx", of: "DocsOwl001", name: "Owl on a branch", of_name: "Barn owl", by: LEO },
  { kind: "challenge_closing", at: ago(600), challenge: CHALLENGE.id, title: CHALLENGE.title, ends_on: CHALLENGE.ends_on },
  { kind: "mention", at: ago(900), on: "DocsFire01", model: "DocsFire01", comment: 63, by: MIA, said: "@test-builder how did you hang the ladder?" },
];
const noticeModels = Object.fromEntries(["DocsSprt01", "DocsShop01", "DocsOwl001", "DocsFire01"].map((id) => [id,
  { name: byId[id].name, has_image: true, has_thumb: true, updated_at: byId[id].updated_at }]));
const drawnNotices = notices.noticeGroups({ rows: noticeRows, models: noticeModels, seen_at: ago(60), read_at: null, reads: {} }, "", NOW);
S["/api/people?op=notifications"] = { ready: true, kept: true, chosen: true, view: "inbox", ...drawnNotices };
S["/api/people?op=notification_prefs"] = { ready: true, kinds: notices.KINDS, mailed_as: notices.MAILED_AS,
  here: notices.KINDS, push: ["reply", "mention", "comment"], email: ["reply", "mention"],
  muted: [{ model: "DocsBoat01", name: byId.DocsBoat01.name, link: "/m/DocsBoat01", picture: "/m/DocsBoat01.webp" }] };
const signed = { "$comment": "Signed in as the shared test account (you@example.com), over test-account.json. "
  + "Written by tools/web/docs_world.mjs: change it there.",
  answers: S, storage: { "brickworks.session": { refresh_token: "docs", email: EMAIL, user_id: TB,
    url: "https://sign-in.example", key: "docs" } } };
fs.writeFileSync(`${outDir}/signed-in.json`, JSON.stringify(signed, null, 1) + "\n");

// ---- signed in with a collection (ownedparts): each card's share of it,
// what the sports car is missing of it as its Parts tab asks
// (api/share.js missingAnswer, from its own file less a made-up hand of
// parts), and King's Castle owned twice with the public lists it is in.
const parts = await import(pathToFileURL(path.join(wt, "api/_parts.js")).href);
const owned = await import(pathToFileURL(path.join(wt, "api/_owned.js")).href);
const share = await import(pathToFileURL(path.join(wt, "api/share.js")).href);
const O = {};
const carParts = parts.inventoryOf(fs.readFileSync(path.join(wt, `models/${main._file}.ldr`), "utf8"));
// Every lot but some: a fifth of them half had, one in seven none.
const hand = new Map();
carParts.lots.forEach((lot, n) => {
  const key = owned.ownedKey(lot.part, lot.colour);
  if (!key) return;
  const had = n % 7 === 3 ? 0 : n % 5 === 1 ? Math.floor(lot.count / 2) : lot.count;
  hand.set(key, (hand.get(key) || 0) + had);
});
const carMissing = share.missingAnswer(carParts, { held: hand, unknown: [] },
  { id: main.id, version: 1, newest: 1, name: "Sports-car-and-its-driver" });
O[`/api/share?op=parts_missing&id=${main.id}`] = carMissing;
// The cards: half their parts or more say so, under half nothing.
const SHARES = { DocsSprt01: [carMissing.have, carMissing.pieces], DocsShop01: [797, 797], DocsFire01: [161, 535],
  DocsOwl001: [661, 1032], DocsRckt01: [247, 353], DocsOrry01: [104, 520], DocsKart01: [57, 57], DocsLite01: [51, 84],
  DocsHous01: [20, 71], DocsTree01: [69, 69], DocsRock01: [22, 68], DocsBoat01: [30, 49] };
const ownedCard = (r) => ({ ...card(r), owned: { have: SHARES[r.id][0], pieces: SHARES[r.id][1] } });
O["/api/share?op=list"] = { ...A["/api/share?op=list"], models: rows.map(ownedCard),
  mine: { lots: 214, pieces: 3120, unknown: 0 } };
O["/api/share?op=shelves"] = { ...A["/api/share?op=shelves"], pick: { ...A["/api/share?op=shelves"].pick, model: ownedCard(main) },
  small: { models: rows.filter((r) => r.parts < 200).map(ownedCard).slice(0, 8), more: false } };
const CASTLE = "6080-1";
const castleLists = [["DocsList05", "Castles to build", "Ada Lovelace", "ada", 9], ["DocsList06", "Classic Castle", "Ben", "ben-b", 14],
  ["DocsList07", "My childhood sets", "Kim", "kimbricks", 31]];
O[`/api/share?op=set_based&set=${CASTLE}`] = { set: CASTLE, models: [], versions: [],
  lists: { count: castleLists.length, lists: castleLists.map(([id, name, by, handle, count]) => ({ id, name, count,
    by: { handle, name: by } })) } };
O[`/api/people?op=keeps&sets=${CASTLE}`] = { sets: { [CASTLE]: { own: 2, lists: [] } }, models: {}, lists: [], want: null };
const castle = (await owned.readShard(owned.shardOf(CASTLE))).sets[CASTLE];
const castlePieces = owned.keyed(castle.p).reduce((n, lot) => n + lot.qty, 0);
O[`/api/share?op=catalog_owned&set=${CASTLE}`] = { set: CASTLE, collection: true, pieces: castlePieces, have: castlePieces,
  missing: 0 };
const ownedWorld = { "$comment": "Signed in as the shared test account with a collection, over signed-in.json: each card's "
  + "share of it, what the sports car is missing of it (api/share.js missingAnswer of its own file less a made-up hand) and "
  + "King's Castle owned twice. Written by tools/web/docs_world.mjs: change it there.", answers: O };
fs.writeFileSync(`${outDir}/owned.json`, JSON.stringify(ownedWorld, null, 1) + "\n");
console.log(`owned: the sports car ${carMissing.have} of ${carMissing.pieces}, ${carMissing.missing.length} lots short`);
// ---- built from a set (altbuilds): the little rocket, counted against every
// set as a publish counts it (api/_alts.js countRows), its own page's line
// and the page of the first set of its group listing it.
const alts = await import(pathToFileURL(path.join(wt, "api/_alts.js")).href);
const basesMod = await import(pathToFileURL(path.join(wt, "api/_bases.js")).href);
const rocket = byId.DocsRock01;
const rocketNeeds = share.checkModel(fs.readFileSync(path.join(wt, `models/${rocket._file}.ldr`), "utf8")).needs;
const rocketCount = alts.countRows(owned.keyed(rocketNeeds), alts.altIndex());
const rocketSet = rocketCount.rows[0];
if (!rocketSet) throw new Error("docs_world: the rocket is built from no set now; choose another model for altbuilds' pictures");
const Alt = {};
Alt[`/api/share?op=set_based&set=${rocketSet.set}`] = { set: rocketSet.set,
  models: [{ ...card(rocket), based: null, alt: basesMod.altCard({ role: rocketSet.role, have: rocketSet.have,
    pieces: rocketCount.pieces, with: rocketCount.rows.filter((row) => row.set !== rocketSet.set).map((row) => row.set) }) }],
  versions: [], lists: { count: 0, lists: [] } };
const AltDb = {};
AltDb["rest/v1/rpc/directory_model"] = { ...dbRow(rocket), listed: true, from: [], remixes_listed: [] };
AltDb[`rest/v1/share_versions?model=eq.${rocket.id}`] = [{ n: 1, at: day(2), note: null, parts: rocket.parts,
  steps: rocket.steps, bytes: rocket.parts * 117, has_image: true, changes: null, first_changed: null,
  remixed_from_version: null }];
AltDb[`rest/v1/shared_models?id=eq.${rocket.id}`] = [{ id: rocket.id, owner: TB, test: false }];
AltDb[`storage/v1/object/shared-models/${rocket.id}.mpd`] = { file: `models/${rocket._file}.ldr` };
AltDb[`rest/v1/share_tests?model=eq.${rocket.id}`] = [];
AltDb["rest/v1/rpc/alt_of"] = [{ model: rocket.id, pieces: rocketCount.pieces, rule: alts.ALT_RULE, cut: rocketCount.cut,
  sets: rocketCount.rows }];
const altWorld = { "$comment": "Built from a set, over test-account.json: the little rocket's page and the page of the "
  + "first set of the group it is counted from (api/_alts.js countRows of models/rocket.ldr against every set). "
  + "Written by tools/web/docs_world.mjs: change it there.", answers: Alt, db: AltDb };
fs.writeFileSync(`${outDir}/alts.json`, JSON.stringify(altWorld, null, 1) + "\n");
console.log(`alts: the rocket, ${rocketCount.pieces} pieces, ${rocketCount.rows.map((row) => `${row.role} ${row.set} ${row.have}`).join(", ")}`);
console.log("world:", Object.keys(A).length, "answers,", Object.keys(D).length, "db;", Object.keys(S).length, "signed in");
