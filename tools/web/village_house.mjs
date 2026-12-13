// The house moves in first (villageseed, 2026-12-13): the site's own account
// puts the guided first house on plot no. 1 of the village, so the village
// never opens as an empty room (community1's COMMUNITY.txt: seed honestly,
// under the house's own name).
//
//   set -a; . ./.env; set +a
//   tools/house_models/preview.sh tools/web/gallery_seeds/first_house.json DIR gpu
//   BW_BYPASS=$VERCEL_BYPASS node tools/web/village_house.mjs --url=<deployment> --dir=DIR [--dry]
//
// DIR's 1.json is what the app's Share panel sends for the guide's house
// (src/ui/first_build.gd HOUSE, tools/web/gallery_seeds/first_house.ldr), as
// gallery_seed.gd writes it: its LDraw, its pictures, its Tested finding.
// It goes the way a person's house goes from the guide's Put it in the
// village (Main.village_it), through the same endpoints, checks and limits:
// published by link (never listed: the gallery is for builds, not the
// guide's eight parts), its photographed card put as the panel puts one
// (op=card), then placed (op=village_place). Signed in as the house account
// (GALLERY_EMAIL, gallery@brickworks.diy unless said), as gallery_seed.mjs
// signs it in: a code minted with the secret key and sent nowhere. So it
// is credited to Brickworks, it is not a check's row (not a resend.dev
// address: api/_auth.js isTestAccount), and it is never a founding builder
// (supabase/founders.sql founder_claim gives the house's account none).
//
// A model the account already shares as "The first house" is updated at its
// link and placed again on the plot it has. Refused, with nothing written,
// when somebody else's house is on plot no. 1 already: the house moves in
// first or not at all. --dry says what it would do.
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { mintSession } from "./session.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
if (!args.url || !args.dir) {
  console.error("village_house: --url=<deployment> --dir=DIR [--dry]");
  process.exit(2);
}
const base = String(args.url).replace(/\/+$/, "");
const EMAIL = process.env.GALLERY_EMAIL || "gallery@brickworks.diy";
const HANDLE = "brickworks";
const headers = { "content-type": "application/json" };
if (process.env.BW_BYPASS) headers["x-vercel-protection-bypass"] = process.env.BW_BYPASS;

const { card, card_kind: cardKind, note, ...body } = JSON.parse(readFileSync(join(String(args.dir), "1.json"), "utf8"));
if (!body.model || body.name !== "The first house") {
  console.error(`village_house: ${args.dir}/1.json is not the first house's body (gallery_seed.gd writes it)`);
  process.exit(2);
}

// Who is in the village now: the house moves in first or not at all.
const village = await (await fetch(`${base}/api/share?op=village`, { headers })).json().catch(() => null);
if (!village || !Array.isArray(village.houses)) {
  console.error(`village_house: ${base} has no village to ask (${JSON.stringify(village).slice(0, 160)})`);
  process.exit(1);
}
const first = village.houses.find((one) => Number(one.plot) === 1);
if (first && first.by?.handle !== HANDLE) {
  console.error(`village_house: plot no. 1 is ${first.by?.name || "a builder"}'s already ("${first.name}"): nothing done`);
  process.exit(3);
}

const { access_token: token } = await mintSession(EMAIL);
const auth = { ...headers, authorization: `Bearer ${token}` };
const mine = await (await fetch(`${base}/api/share?op=mine`, { headers: auth })).json();
const id = (mine.shared || []).find((row) => row.name === body.name)?.id || "";
// By link, as the guide publishes a person's house: never listed.
const sending = { ...body, listed: false, wip: false, ...(id ? { id } : {}) };
if (args.dry) {
  console.log(`would ${id ? `update ${id}` : "publish"} "${body.name}" by link as ${EMAIL} (${Buffer.byteLength(body.model)} bytes of LDraw), `
    + `put its card, and place it${first ? " again on plot no. 1" : " on plot no. 1"} of ${base}'s village (${village.count} builders there)`);
  process.exit(0);
}
const published = await fetch(`${base}/api/share`, { method: "POST", headers: auth, body: JSON.stringify(sending) });
const said = await published.json().catch(() => ({}));
if (![200, 201].includes(published.status) || !said.id || said.listed) {
  console.error(`village_house: not published: ${published.status} ${said.error || JSON.stringify(said).slice(0, 200)}`);
  process.exit(1);
}
console.log(`published ${said.id} by link: ${said.url} (${said.parts} parts, ${said.updated ? `version ${said.version}` : "new"}, `
  + `${said.tested?.kept && said.tested.passed ? "Tested" : "not Tested"}, credited ${said.author || "to nobody"})`);
if (card) {
  const put = await fetch(`${base}/api/share?op=card&id=${said.id}`, { method: "POST", headers: auth,
    body: JSON.stringify({ thumb: card, kind: cardKind }) });
  console.log(`its card: ${put.status} ${put.status === 200 ? `${cardKind}, ${Math.round(Buffer.from(card, "base64").length / 1024)} KB` : ""}`);
}
const placing = await fetch(`${base}/api/share?op=village_place`, { method: "POST", headers: auth, body: JSON.stringify({ model: said.id }) });
const placed = await placing.json().catch(() => ({}));
const ok = [200, 201].includes(placing.status) && Number(placed.plot) === 1 && !placed.founder;
console.log(`${ok ? "ok  " : "FAIL"}  placed: ${placing.status} plot no. ${placed.plot}${placed.again ? " (again)" : ""}, `
  + `founder ${placed.founder ?? "none"}, ${placed.page || placed.error || ""}`);
process.exit(ok ? 0 : 1);
