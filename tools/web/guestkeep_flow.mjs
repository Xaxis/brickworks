// A guest's model kept by the account they then sign in to (firstacts,
// 2026-12-10), on a real deployment:
//
//   set -a; . ./.env; set +a
//   BW_BYPASS=$VERCEL_BYPASS node tools/web/guestkeep_flow.mjs --url=<a preview> --out=DIR [--id=<model id>]
//   with node's pg where tools/pgwhere.mjs finds it, it also counts by read-only SQL
//
// The studio opens for everyone (trystudio, 2026-12-09): a stranger builds
// signed out and their models are saved on the device, and an account is
// asked for only to share or keep them on every device, "with nothing lost
// at sign-in". This walks that promise end to end with a throwaway account
// of its own (a Resend test address, made first so its count can be read
// before; deleted at the end the way a person deletes theirs):
//
//   1. Browser G, signed out: a gallery model's Open in the studio
//      (/app?copy=<id>) saves the copy on this device (its file in the
//      browser's storage), File › Open lists it, and nothing is sent: the
//      account still has none.
//   2. Account on the app bar, the address, Email me a code (answered in
//      the page: the code is minted with the admin API, as every flow's),
//      the code typed: signed in, in the same tab.
//   3. The copy goes up to the account (CloudModels' first look after the
//      sign-in): the app says the account has it, GET /api/models lists
//      it, and the account's rows rise by one, to exactly the copy
//      (read-only SQL too, where pg is; for this account alone).
//      File › Open still lists it.
//   4. Browser H, nothing stored, signed in as the same account: the copy
//      comes to it from the account, and File › Open lists it.
//
// Pictures 1_guest_copy.png, 2_signed_in.png, 3_other_browser_open.png;
// results.json.
import { clickStill, framesDrawn, launch } from "./browser.mjs";
import { canSignIn, deleteAccount, mintCode, mintSession, signInContext } from "./session.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
import path from "node:path";
import { pgModule } from "../pgwhere.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = new URL(String(args.url || "http://127.0.0.1:11520")).origin;
const out = path.resolve(String(args.out || "shots/guestkeep"));
const bypass = process.env.BW_BYPASS || "";
const EMAIL = `delivered+guestkeep-${Date.now().toString(36)}@resend.dev`;
const USER = "/userfs/godot/app_userdata/Brickworks";
mkdirSync(out, { recursive: true });

let failed = 0;
const results = { site, checks: [] };
function check(what, ok) {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  results.checks.push({ what, ok: Boolean(ok) });
  if (!ok) failed += 1;
  return ok;
}
const wait = (ms) => new Promise((done) => setTimeout(done, ms));
async function until(test, seconds) {
  for (let n = 0; n < seconds * 2; n++) {
    if (await test().catch(() => false)) return true;
    await wait(500);
  }
  return false;
}
const headers = bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};

if (!canSignIn()) {
  console.log("  FAIL  no Supabase keys in the environment: `set -a; . ./.env; set +a`");
  process.exit(1);
}

// The model: one of the gallery's, small enough for a quick copy.
let id = String(args.id || "");
let modelName = "";
{
  const listed = await (await fetch(`${site}/api/share?op=list&page=1`, { headers })).json().catch(() => ({}));
  const models = listed.models || [];
  const pick = id ? models.find((m) => m?.id === id)
    : models.find((m) => m?.id && Number(m.parts || 0) > 0 && Number(m.parts) <= 400) || models[0];
  id ||= pick?.id || "";
  modelName = pick?.name || "";
  if (id && !modelName) modelName = (await (await fetch(`${site}/api/share?id=${id}`, { headers })).json()).name || "";
}
if (!id) {
  console.log("  FAIL  no gallery model to open");
  process.exit(1);
}
console.log(`guestkeep flow: ${site}, /m/${id} "${modelName}", account ${EMAIL}`);

// The account made first, its age and the beta's welcome answered, so what
// it holds can be read before the guest signs in to it.
const minted = await mintSession(EMAIL);
const account = minted.kept.user_id;
const secret = { apikey: process.env.SUPABASE_SECRET_KEY, authorization: `Bearer ${process.env.SUPABASE_SECRET_KEY}` };
const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
// The account's rows, read with the secret key: this account's alone.
async function rows() {
  const answer = await fetch(`${base}/rest/v1/account_models?owner=eq.${account}&select=name,version,parts`,
    { headers: secret }).catch(() => null);
  return answer?.ok ? answer.json() : null;
}
// GET /api/models as the account: what the app is told it keeps.
async function listed() {
  const fresh = await mintSession(EMAIL);
  const answer = await fetch(`${site}/api/models`, { headers: { ...headers,
    authorization: `Bearer ${fresh.access_token}` } }).catch(() => null);
  const body = answer?.ok ? await answer.json().catch(() => null) : null;
  return Array.isArray(body?.models) ? body.models : null;
}
// The account's models counted by SQL in a read-only transaction, where the
// pg module is at hand: a count for this account only, nothing else read.
async function sqlCount() {
  if (!pgModule() || !process.env.SUPABASE_DB_PASSWORD) return null;
  const pg = (await import(pgModule())).default;
  const client = new pg.Client({
    host: process.env.SUPABASE_POOLER || "aws-0-us-east-1.pooler.supabase.com", port: 5432,
    user: `postgres.${process.env.SUPABASE_PROJECT_REF}`, password: process.env.SUPABASE_DB_PASSWORD,
    database: "postgres", ssl: { rejectUnauthorized: false }, statement_timeout: 30000,
  });
  await client.connect();
  try {
    await client.query("begin transaction read only");
    const res = await client.query("select count(*)::int as models from public.account_models where owner = $1",
      [account]);
    return res.rows[0].models;
  } finally {
    await client.query("rollback").catch(() => {});
    await client.end().catch(() => {});
  }
}

const browser = await launch({ quiet: true, signedOut: true });
const problems = [];

async function contextAt() {
  const context = await browser.newContext({ viewport: { width: 1280, height: 800 }, extraHTTPHeaders: headers });
  // A code is "sent" here: the flow types the one it mints, as a person
  // types the one emailed, and no mail goes anywhere.
  await context.route("**/api/otp", (route) => route.fulfill({ status: 200, contentType: "application/json",
    body: JSON.stringify({ ok: true, expires_in_minutes: 10 }) }));
  return context;
}
async function opened(context, address) {
  const page = await context.newPage();
  page.on("pageerror", (e) => problems.push(String(e).slice(0, 200)));
  await page.goto(address, { waitUntil: "domcontentloaded", timeout: 180000 });
  return page;
}
const look = (page) => page.evaluate(() => ({ account: window.brickworksAccount || {},
  share: window.brickworksShare || {}, state: window.brickworksState || {} })).catch(() => ({ account: {}, share: {}, state: {} }));
const controls = (page) => page.evaluate(() => window.brickworksControls || {}).catch(() => ({}));
const press = (page, name, seconds = 60) => clickStill(page, name, { seconds, optional: true, shots: out, after: 400 });
async function storedText(page, name) {
  return page.evaluate((wanted) => new Promise((resolve) => {
    const opening = indexedDB.open("/userfs");
    opening.onerror = () => resolve("");
    opening.onsuccess = () => {
      const db = opening.result;
      if (!db.objectStoreNames.contains("FILE_DATA")) { db.close(); resolve(""); return; }
      const read = db.transaction("FILE_DATA", "readonly").objectStore("FILE_DATA").get(wanted);
      read.onsuccess = () => {
        db.close();
        const entry = read.result;
        resolve(entry && entry.contents ? new TextDecoder().decode(entry.contents) : "");
      };
      read.onerror = () => { db.close(); resolve(""); };
    };
  }), `${USER}/models/${name}.ldr`).catch(() => "");
}
// File › Open as a person opens it (Ctrl+O under the studio's frame), and
// whether its dialog of cards has [name]'s card; put away again by Escape.
async function openLists(page, name) {
  await page.focus("canvas").catch(() => {});
  await page.keyboard.press("Control+o");
  await framesDrawn(page, 6);
  let key = "";
  for (let n = 0; n < 40 && !key; n++) {
    key = await page.evaluate((w) => Object.keys(window.brickworksControls || {})
      .find((k) => k.startsWith(`open_card:${w}`)) || "", name).catch(() => "");
    if (!key) await page.waitForTimeout(500);
  }
  return key;
}
async function shot(page, name) {
  await page.screenshot({ path: path.join(out, `${name}.png`), timeout: 90000 }).catch(() => {});
}
// The name a model is saved under, as ModelStore._safe_name makes it: a
// letter, a digit, a space, - and _ kept, and since keepA (12-18) its
// NAME_MARKS ' ’ & , ! ( ) too, the rest dropped (a copy called "Maroon Side
// Tank Engine, my version" is that file, comma and all; before keepA it was
// "Maroon Side Tank Engine my version"), spaces run into one, 60 at most. Its file in the browser's
// storage, the account's row and what the cloud says it sent are all that
// file's name, as they always were (CloudModels sends each file by its
// name); the person sees the model's own, which File › Open lists.
const NAME_MARKS = "'&,!()" + String.fromCodePoint(0x2019);
const savedName = (name) => [...name.trim()]
  .filter((c) => /[A-Za-z0-9 _-]/.test(c) || NAME_MARKS.includes(c) || c.toLowerCase() !== c.toUpperCase())
  .join("").split(" ").filter(Boolean).join(" ").slice(0, 60).trim();

let copy = "";
let saved = "";
try {
  const before = await rows();
  const beforeSql = await sqlCount().catch((e) => `sql: ${String(e).split("\n")[0]}`);
  results.before = { rows: before?.length ?? null, sql: beforeSql };
  check(`the throwaway account keeps nothing yet: ${before?.length ?? "unread"} rows${beforeSql === null ? "" : `, SQL ${beforeSql}`}`,
    Array.isArray(before) && before.length === 0 && (beforeSql === null || beforeSql === 0));

  // -- 1. a guest's copy, on this device --------------------------------------
  console.log("\nbrowser G, signed out: Open in the studio");
  const contextG = await contextAt();
  const g = await opened(contextG, `${site}/app?copy=${id}`);
  const made = await until(async () => {
    const s = await look(g);
    copy = String(s.share.copied?.made || "");
    return copy && s.account.state === "signed_out" && !s.account.gated;
  }, 300);
  saved = savedName(copy);
  check(`the copy made on this device, signed out: "${copy}"`, made && copy.length > 0);
  check(`...its file in this browser's storage ("${saved}.ldr")`,
    await until(async () => (await storedText(g, saved)).startsWith("0 "), 60));
  await g.waitForTimeout(2000);
  await shot(g, "1_guest_copy");
  const openGuest = await openLists(g, copy);
  check(`...File › Open lists it (${openGuest || "no card"})`, Boolean(openGuest));
  await g.keyboard.press("Escape");
  await g.waitForTimeout(800);
  const signedOut = (await look(g)).state.cloud || {};
  const none = await rows();
  check(`...and nothing is sent while nobody is signed in (cloud ${signedOut.state || "none"}; the account ${none?.length ?? "unread"} rows)`,
    Array.isArray(none) && none.length === 0);

  // -- 2. signed in, in the same tab ------------------------------------------
  console.log("\nsigning in, in the same tab");
  if ((await controls(g)).welcome_close) await press(g, "welcome_close", 10);
  check("Account on the app bar puts up the way in", Boolean(await press(g, "account")));
  await until(async () => (await look(g)).account.gated && (await controls(g)).signin_email, 60);
  await press(g, "signin_email");
  await g.keyboard.press("Control+A");
  await g.keyboard.type(EMAIL);
  await g.waitForTimeout(1500);
  await press(g, "signin_send");
  check("Email me a code: the form asks for the code", await until(async () => Boolean((await controls(g)).signin_code), 60));
  const code = await mintCode(EMAIL);
  await press(g, "signin_code");
  await g.keyboard.type(code);
  const inside = await until(async () => {
    const s = (await look(g)).account;
    return s.state === "signed_in" && !s.gated;
  }, 90);
  check(`signed in as the throwaway account, in the same tab, the copy still open ("${(await look(g)).share.title}")`,
    inside && (await look(g)).share.title === copy);

  // -- 3. the copy goes up to the account -------------------------------------
  const told = await until(async () => {
    const c = (await look(g)).state.cloud || {};
    return c.state === "kept" && (c.last?.names || []).includes(saved);
  }, 180);
  const cloud = (await look(g)).state.cloud || {};
  results.cloud = cloud;
  check(`the app says the account has it now: ${JSON.stringify(cloud.last || {})}`, told);
  await shot(g, "2_signed_in");
  await until(async () => (await rows())?.some((r) => r.name === saved), 60);
  const after = await rows();
  const afterSql = await sqlCount().catch((e) => `sql: ${String(e).split("\n")[0]}`);
  results.after = { rows: after?.length ?? null, names: (after || []).map((r) => r.name), sql: afterSql };
  check(`the account's models rose by one, to the copy: ${after?.length ?? "unread"} rows ${JSON.stringify((after || []).map((r) => [r.name, r.parts]))}${afterSql === null ? "" : `, SQL ${afterSql}`}`,
    Array.isArray(after) && after.length === 1 && after[0].name === saved && Number(after[0].parts) > 0
      && (afterSql === null || afterSql === 1));
  const api = await listed();
  check(`GET /api/models lists it for the account: ${JSON.stringify((api || []).map((m) => m.name))}`,
    Boolean(api?.some((m) => m.name === saved)));
  const openAfter = await openLists(g, copy);
  check(`File › Open lists it, signed in (${openAfter || "no card"})`, Boolean(openAfter));
  await g.keyboard.press("Escape");

  // -- 4. another browser, nothing stored -------------------------------------
  console.log("\nbrowser H, nothing stored, signed in as the same account");
  const contextH = await contextAt();
  await signInContext(contextH, EMAIL);
  const h = await opened(contextH, `${site}/app`);
  check(`"${copy}" comes to this browser from the account`,
    await until(async () => (await storedText(h, saved)).startsWith("0 "), 240));
  await until(async () => (await look(h)).account.state === "signed_in", 60);
  const openH = await openLists(h, copy);
  await h.waitForTimeout(800);
  await shot(h, "3_other_browser_open");
  check(`File › Open in the other browser lists it (${openH || "no card"})`, Boolean(openH));
  await h.keyboard.press("Escape");
  await contextG.close().catch(() => {});
  await contextH.close().catch(() => {});
} catch (e) {
  check(String(e).split("\n")[0], false);
} finally {
  if (!args.keep) {
    const gone = await deleteAccount(EMAIL).catch(() => false);
    console.log(`  --    the throwaway account deleted: ${gone}`);
  }
  await browser.close().catch(() => {});
}
results.problems = problems.slice(0, 5);
results.model = { id, name: modelName, copy, saved };
writeFileSync(path.join(out, "results.json"), `${JSON.stringify(results, null, 1)}\n`);
if (problems.length) console.log(`  --    page errors: ${problems.slice(0, 3).join(" | ")}`);
console.log(failed ? `${failed} failed` : "all passed");
process.exit(failed ? 1 : 0);
