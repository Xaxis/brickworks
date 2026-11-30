// Put the project's own showcase models in the gallery, so it is not empty
// on its first day.
//
//   set -a; . ./.env; set +a
//   godot --path . --resolution 1400x900 --script src/dev/gallery_seed.gd -- --seed-list=SEEDS.json --seed-out=DIR
//   BW_BYPASS=$VERCEL_BYPASS node tools/web/gallery_seed.mjs --url=<deployment> --dir=DIR [--dry]
//     [--only=A-B] [--collection="NAME" --collection-about="WORDS"] [--cards]
//
// DIR holds what the app's Share panel sent for each model (gallery_seed.gd):
// its LDraw, its picture, its title, its credit, listed. Each is published
// to <deployment>/api/share — the same endpoint, checks and limits as anyone's
// publish — as the project's own account (GALLERY_EMAIL, gallery@brickworks.diy
// unless said; signed in the way the tests are, a code minted with the secret
// key and sent nowhere). A model that account already shares under the same
// title is updated at its link rather than shared twice, so running it again
// changes those rows and no others, each its next version (and a note in
// the list is what that version changed; a first version has none). --dry
// says what it would do.
//
// --only=A-B publishes bodies A to B of DIR (1-6, 7-12, ...): the site lists
// six an hour and twenty a day from one account (supabase/gallery.sql
// may_list), so a longer shelf goes up a slice an hour. --collection puts
// each model published in the account's public collection of that name,
// made (with --collection-about as its words) when it has none: the shelf
// from the LDraw library is "From the LDraw library" (gallery261).
//
// --cards puts only each body's card (its thumb) on the model the account
// already shares under its title (api/share.js op=card): no publish, no
// version, nothing listed. The house's cards were drawn again as
// photographs that way (cardlook, 2026-11-23, src/render/card_photo.gd):
// gallery_seed.gd run under the GPU's lease, where the card traces rays,
// writes the bodies. A body no model of the account's has the title of is
// a FAIL, and nothing is published for it.
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { mintSession } from "./session.mjs";
import { refusedByGate } from "./showcase_gate.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
if (!args.url || !args.dir) {
  console.error("gallery_seed: --url=<deployment> --dir=DIR");
  process.exit(2);
}
const base = String(args.url).replace(/\/+$/, "");
const EMAIL = process.env.GALLERY_EMAIL || "gallery@brickworks.diy";
const headers = { "content-type": "application/json" };
if (process.env.BW_BYPASS) headers["x-vercel-protection-bypass"] = process.env.BW_BYPASS;

const [least, most] = args.only ? String(args.only).split("-").map(Number) : [1, Infinity];
if (!(least >= 1 && (most >= least || most === undefined))) {
  console.error("gallery_seed: --only=A-B, the bodies' numbers, from 1");
  process.exit(2);
}
const bodies = readdirSync(args.dir).filter((f) => /^\d+\.json$/.test(f))
  .map((f) => parseInt(f, 10)).filter((n) => n >= least && n <= (most ?? least))
  .sort((a, b) => a - b)
  .map((n) => JSON.parse(readFileSync(join(args.dir, `${n}.json`), "utf8")));
if (!bodies.length) {
  console.error(`gallery_seed: no bodies in ${args.dir} (src/dev/gallery_seed.gd writes them)`);
  process.exit(2);
}
// The showcase gate (tools/web/showcase_gate.mjs, docs/showcase/BAR.md): every
// body publishes, listed, only with a PASS line for its file in
// docs/showcase/GATE.txt, checked before the site is asked anything; one
// refused and none go. --cards publishes nothing (a card on a model already
// shared), so it is not asked.
if (!args.cards) {
  const refused = bodies.map((body) => [body, refusedByGate(String(body.model || ""))]).filter(([, why]) => why);
  if (refused.length) {
    for (const [body, why] of refused) console.log(`  REFUSED  ${body.name}: ${why}`);
    console.log(`gallery_seed: ${refused.length} refused by the showcase gate; nothing published`);
    process.exit(3);
  }
}

const { access_token: token } = await mintSession(EMAIL);
const auth = { ...headers, authorization: `Bearer ${token}` };
const mine = await (await fetch(`${base}/api/share?op=mine`, { headers: auth })).json();
const byName = new Map((mine.shared || []).map((row) => [row.name, row.id]));

// The collection they go in, the account's own of that name, or one made.
let list = null;
if (args.collection) {
  const me = await (await fetch(`${base}/api/people?op=me`, { headers: auth })).json();
  list = (me.collections || []).find((one) => one.name === String(args.collection)) || null;
  if (!list && !args.dry) {
    const made = await fetch(`${base}/api/people?op=collection`, { method: "POST", headers: auth,
      body: JSON.stringify({ name: String(args.collection), description: String(args["collection-about"] || ""),
        public: true }) });
    list = await made.json().catch(() => null);
    if (made.status !== 200 || !list?.id) {
      console.error(`gallery_seed: could not make the collection: ${made.status} ${list?.error || ""}`);
      process.exit(1);
    }
    console.log(`  made the collection "${list.name}": ${list.url}`);
  }
  if (args.dry) console.log(`  would put them in ${list ? `the collection ${list.id}` : `a new collection "${args.collection}"`}`);
}

// What the server made of the app's finding (api/share.js publish): a
// refusal says why at its top, and a finding kept that failed says why in
// each test it failed. Only the top was printed, so on 2026-10-26 twenty
// real sets came back "not Tested" with no reason, each one kept and
// failing.
function testedSaid(tested) {
  if (tested?.kept && tested.passed) return "Tested";
  const failed = Object.values(tested?.tests || {}).filter((one) => !one.ok)
    .map((one) => `${one.said} (${String(one.why).slice(0, 90)})`);
  return `not Tested: ${tested?.why || failed.join("; ") || (tested ? "no reason given" : "no finding sent")}`;
}

let failed = 0;
if (args.cards) {
  for (const body of bodies) {
    const id = byName.get(body.name);
    const kb = Math.round(Buffer.from(body.thumb || "", "base64").length / 1024);
    if (!id || !body.thumb) {
      failed += 1;
      console.log(`  FAIL  ${body.name}: ${id ? "the body has no card" : "the account shares no model of that title"}`);
      continue;
    }
    if (args.dry) {
      console.log(`  would put a ${kb} KB card on ${id}: ${body.name}`);
      continue;
    }
    const reply = await fetch(`${base}/api/share?op=card&id=${id}`, { method: "POST", headers: auth,
      body: JSON.stringify({ thumb: body.thumb }) });
    const said = await reply.json().catch(() => ({}));
    const ok = reply.status === 200 && said.card === true;
    if (!ok) failed += 1;
    console.log(`  ${ok ? "ok  " : "FAIL"}  ${body.name}: ${reply.status} ${ok ? `${kb} KB card on ${said.url}` : said.error || ""}`);
  }
  console.log(failed ? `${failed} FAILED` : `${bodies.length} cards ${args.dry ? "to put" : "put"} on ${EMAIL}'s models`);
  process.exit(failed ? 1 : 0);
}
// The last first: the gallery is newest first, so it then shows them in
// the order given.
for (const body of [...bodies].reverse()) {
  const id = byName.get(body.name);
  const { note, ...rest } = body;
  const sending = { ...rest, listed: true, ...(id ? { id, ...(note ? { note } : {}) } : {}) };
  if (args.dry) {
    console.log(`  would ${id ? `update ${id}` : "publish"}: ${body.name}, by ${body.author}`
      + (sending.note ? `, "${sending.note}"` : "")
      + ` (${Math.round(Buffer.byteLength(body.model) / 1024)} KB of LDraw, `
      + `${Math.round(Buffer.from(body.image || "", "base64").length / 1024)} KB picture)`);
    continue;
  }
  const reply = await fetch(`${base}/api/share`, { method: "POST", headers: auth, body: JSON.stringify(sending) });
  const said = await reply.json().catch(() => ({}));
  let ok = (reply.status === 200 || reply.status === 201) && said.listed === true;
  if (ok && list) {
    const put = await fetch(`${base}/api/people?op=collect`, { method: "POST", headers: auth,
      body: JSON.stringify({ collection: list.id, model: said.id, on: true }) });
    ok = put.status === 200;
    if (!ok) console.log(`  FAIL  ${body.name}: not put in the collection (${put.status})`);
  }
  if (!ok) failed += 1;
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${body.name}: ${reply.status} ${said.url || said.error || ""}`
    + (ok ? ` (${said.parts} parts, ${said.updated ? `version ${said.version}` : "new"}, `
      + testedSaid(said.tested)
      + `${said.modelled_by ? `, modelled by ${said.modelled_by.name}` : ""}, ${said.licence})` : ""));
  // Listed a second apart, so each has a time of its own in the gallery.
  await new Promise((done) => setTimeout(done, 1100));
}
console.log(failed ? `${failed} FAILED` : `${bodies.length} models in the gallery, shared by ${EMAIL}`
  + (list ? `, in ${list.url || `the collection ${list.id}`}` : ""));
process.exit(failed ? 1 : 0);
