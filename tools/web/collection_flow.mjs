// My collection in a real browser, as a person uses it.
//
//   set -a; . ./.env; set +a
//   BW_BYPASS=$VERCEL_BYPASS node tools/web/collection_flow.mjs --url=https://<a preview>/app --out=shots/collection_web
//
// Signs in as a throwaway account (a Resend test address; its session minted
// here, nobody emailed), opens the parts list with P and presses its "What
// do I need?", goes to What I own, brings in a made-up Rebrickable parts
// export (tests/fixtures/collection/rebrickable_parts.csv) through the
// page's own file chooser, types a set number in and adds it, then looks at
// what the model on the baseplate needs that is not owned, downloads the
// shortfall as a BrickLink wanted list and as a Rebrickable CSV and reads
// both, opens What can I build? on every real set (setsbuild: all_sets.bin
// fetched as it opens, under 2 MB, its first rows in 2 s, 6 past the box's
// cores; the set owned left out; the first set short of something's What do
// I need? short exactly what its row says), then its Models, ranked, and
// opens the first. It fails if a
// control never shows, the import is not kept with the account, the
// wanted list does not ask for exactly what is short, the ranking is out of
// order, or a script error reaches the console. The account is deleted at
// the end, and its collection with it (the probe checks the row is gone).
//
// Then What I own's Build from my bricks makes the bin what the account owns
// (ownlimit): its first tiles count from its first draw, and a count costs the
// frame under 5 ms (brickworksState.bin_recount_ms; 15 past the box's cores).
//
// Pictures in --out: 1_need_empty.png, 2_imported.png, 3_need.png,
// 4_build_sets.png, 4_need_set.png, 4_build.png, 5_opened.png, 6_my_bricks.png.
// Look at them.
import { mkdirSync, readFileSync } from "node:fs";
import { resolve } from "node:path";
import { cpus, loadavg } from "node:os";
import { clickStill, launch } from "./browser.mjs";
import { deleteAccount, signInContext } from "./session.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = args.url || "http://127.0.0.1:8147/index.html";
const bypass = process.env.BW_BYPASS || "";
const first = bypass
  ? `${url}${url.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`
  : url;
const out = args.out || "shots/collection_web";
mkdirSync(out, { recursive: true });
const sample = resolve(args.csv || "tests/fixtures/collection/rebrickable_parts.csv");
const email = `delivered+bw-collection-flow-${Date.now().toString(36)}@resend.dev`;

const said = [];
const errors = [];
const t0 = Date.now();
const ok = (passed, line) => {
  const text = `  ${passed ? "ok  " : "FAIL"}  ${line}  [${Math.round((Date.now() - t0) / 1000)}s]`;
  said.push(text);
  console.log(text);
  return passed;
};

// The quiet start, signed in below as the throwaway: a plain Playwright browser
// gets a person's start since personmode (12-12), Welcome back over a bare
// plate, and the step after it found no model to check (nightly 12-18).
const browser = await launch({ quiet: true, signedOut: true });
const context = await browser.newContext({ viewport: { width: 1400, height: 900 }, acceptDownloads: true });
let ownerId = "";
try {
  const kept = await signInContext(context, email);
  ownerId = kept.user_id;
  const page = await context.newPage();
  page.choosers = [];
  page.on("filechooser", (chooser) => page.choosers.push(chooser));
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
  page.on("console", (m) => {
    if (/SCRIPT ERROR|USER ERROR|Parse Error/i.test(m.text())) errors.push(m.text().slice(0, 300));
  });

  const controls = () => page.evaluate(() => window.brickworksControls || {});
  const state = () => page.evaluate(() => window.brickworksState || null);
  const mine = () => page.evaluate(() => window.brickworksCollection || null);
  const shot = async (name) => {
    try {
      await page.screenshot({ path: `${out}/${name}`, timeout: 120000 });
    } catch (e) {
      console.log(`  --    no picture ${name}: ${String(e).split("\n")[0]}`);
    }
  };
  const until = async (test, seconds, what) => {
    for (let n = 0; n < seconds * 2; n++) {
      if (await test()) return true;
      await page.waitForTimeout(500);
    }
    await shot(`never_${what.replace(/\W+/g, "_")}.png`);
    return false;
  };
  const where = async (name, seconds = 120) => {
    if (!(await until(async () => Boolean((await controls())[name]), seconds, name))) {
      throw new Error(`the app never showed "${name}"`);
    }
    return (await controls())[name];
  };
  const click = (name) => clickStill(page, name, { find: where, after: 1500 });
  const typeInto = async (name, text) => {
    const at = await where(name);
    await page.mouse.click(at.x, at.y);
    await page.waitForTimeout(500);
    await page.keyboard.type(text, { delay: 60 });
    await page.waitForTimeout(500);
  };

  await page.goto(first, { waitUntil: "domcontentloaded", timeout: 120000 });
  // The mark at the bar's left: the studio's frame has no Open on a toolbar (rel-m385).
  ok(await until(async () => Boolean((await controls()).app_home), 400, "app"), "the app came up, signed in");
  await page.waitForTimeout(Number(args.load || 15000));
  const bricks = (await state())?.bricks || 0;
  ok(bricks > 0, `there is a model on the baseplate to check (${bricks} bricks)`);

  // P, with the pointer over the model, then the parts list's own button.
  const view = await where("view");
  for (let n = 0; n < 3 && !(await controls()).parts_need; n++) {
    await page.mouse.move(view.x, view.y);
    await page.keyboard.press("p");
    await page.waitForTimeout(3000);
  }
  await click("parts_need");
  ok(await until(async () => (await mine())?.open && (await mine())?.page === "need", 60, "need"),
    "the parts list's What do I need? opens My collection on the shortfall");
  const before = await mine();
  ok(before && before.need.pieces > 0 && before.need.short === before.need.pieces,
    `with nothing owned yet, all of it is short: ${before?.need.short} of ${before?.need.pieces}`);
  await shot("1_need_empty.png");

  // What I own: the made-up Rebrickable export, through the page's chooser.
  await click("collection_tab_own");
  let chooser = null;
  for (let n = 0; n < 3 && !chooser; n++) {
    page.choosers.length = 0;
    // Its row in Bring in from… (uxfixJ), the menu opened as a person does.
    await click("collection_bring_in");
    await page.waitForTimeout(800);
    await click("collection_csv");
    for (let wait = 0; wait < 40 && page.choosers.length === 0; wait++) await page.waitForTimeout(500);
    chooser = page.choosers.shift() || null;
  }
  ok(Boolean(chooser), "Rebrickable CSV… brings up the page's file chooser");
  if (chooser) await chooser.setFiles(sample);
  // The status speaks in sentences since 9283ed7e6 ("Reading …", "Added …"):
  // read case-blind, or "Reading" passed as read and the lots were counted mid-import.
  ok(await until(async () => /rebrickable_parts\.csv/.test((await mine())?.status || "")
    && !/reading/i.test((await mine())?.status || ""), 90, "imported"),
    `the export is read: "${(await mine())?.status}"`);
  const imported = await mine();
  ok(imported.lots === 11 && /left out: 2 /.test(imported.status),
    `eleven lots kept, the two in [No Color] left out and said so (${imported.lots} lots)`);
  await typeInto("collection_sets", "6020");
  await click("collection_add_sets");
  ok(await until(async () => (await mine())?.sets === 1 && /added 6020/i.test((await mine())?.status || ""),
    90, "set"), `a set typed by number is added and expanded: ${(await mine())?.pieces} pieces in all`);
  const withSet = await mine();
  // Rebrickable's 47, its figure's legs counted as the hips and two legs
  // LDraw draws them as (tools/collection_data.py, 2026-10-19).
  ok(withSet.pieces === 27 + 49, `27 loose pieces and the Magic Shop's 49 (${withSet.pieces})`);
  await page.waitForTimeout(3000);
  await shot("2_imported.png");

  // What do I need, now.
  await click("collection_tab_need");
  await page.waitForTimeout(3000);
  const need = (await mine()).need;
  ok(need.owned > 0 && need.short > 0 && need.short < need.pieces,
    `the model now: ${need.owned} of ${need.pieces} owned, ${need.short} short in ${need.lots} lots`);
  await shot("3_need.png");
  const take = async (name) => {
    const waiting = page.waitForEvent("download", { timeout: 60000 });
    // Each list is a row of Buy or export (ShopMenu), opened first.
    await click("collection_export");
    await page.waitForTimeout(800);
    await click(name);
    const file = await waiting;
    const path = `${out}/${file.suggestedFilename()}`;
    await file.saveAs(path);
    return { name: file.suggestedFilename(), text: readFileSync(path, "utf8") };
  };
  const xml = await take("collection_export_bricklink");
  const items = (xml.text.match(/<ITEM>/g) || []).length;
  const asked = [...xml.text.matchAll(/<MINQTY>(\d+)<\/MINQTY>/g)].reduce((n, m) => n + Number(m[1]), 0);
  const left = /lots left off/.test((await mine()).status);
  ok(items > 0 && (left ? asked <= need.short : asked === need.short),
    `the BrickLink wanted list (${xml.name}) asks for what is short: ${asked} pieces in ${items} lots`);
  const csv = await take("collection_export_rebrickable");
  const rows = csv.text.trim().split("\n");
  ok(rows[0] === "Part,Color,Quantity" && rows.length > 1,
    `the Rebrickable CSV (${csv.name}) has ${rows.length - 1} rows`);

  // What can I build: every real set first (setsbuild), all_sets.bin fetched
  // as the page opens, its first rows in 2 s on a laptop.
  const cores = Math.max(1, Math.round(cpus().length / 2));
  const opened = Date.now();
  await click("collection_tab_build");
  ok(await until(async () => ((await mine())?.build.sets?.shown || 0) > 0, 240, "sets"),
    `What can I build? opens on the real sets: ${(await mine())?.build.sets?.shown} rows drawn`);
  const sets = (await mine()).build.sets;
  const waited = Date.now() - opened;
  const setsBar = loadavg()[0] > cores ? 6000 : 2000;
  ok(sets.ranked > 20000 && sets.listed > 11000 && sets.bytes > 0 && sets.bytes < 2000000,
    `every set ranked (${sets.ranked}, ${sets.listed} of 50 pieces or more listed, the one owned left out), from ${sets.bytes} bytes`);
  ok(sets.first_ms >= 0 && sets.first_ms <= setsBar,
    `its first rows ${sets.first_ms} ms after it was asked for (fetched and unpacked ${sets.read_ms} ms, ranked ${sets.rank_ms} ms; ${waited} ms by this page's clock), under ${setsBar} (load ${loadavg()[0].toFixed(0)} of ${cores} cores)`);
  ok(sets.top.length >= 2 && sets.top[0].exact >= sets.top[1].exact && !sets.top.some((t) => t.set === "6020-1"),
    `most owned first, the Magic Shop left out: ${sets.top.slice(0, 3).map((t) => `${t.set} ${t.name} ${Math.floor(t.exact * 100)}%`).join(", ")}`);
  await page.waitForTimeout(2000);
  await shot("4_build_sets.png");
  const short = sets.top.find((t) => t.owned < t.pieces);
  await click("collection_need_set_first");
  ok(await until(async () => (await mine())?.page === "need" && (await mine())?.need_set === short?.set, 60, "need_set"),
    `the first set short of something opens What do I need? for it: ${(await mine())?.need_set}`);
  const forSet = (await mine()).need;
  ok(short && forSet.short === short.pieces - short.owned && forSet.pieces === short.pieces,
    `...short ${forSet.short} of its ${forSet.pieces} pieces, as its row counted (${short?.pieces - short?.owned})`);
  await page.waitForTimeout(2000);
  await shot("4_need_set.png");
  const again = Date.now();
  await click("collection_tab_build");
  ok(await until(async () => ((await mine())?.build.sets?.shown || 0) > 0 && (await mine())?.page === "build", 60, "again"),
    `opened again, its rows in ${(await mine())?.build.sets?.first_ms} ms (${Date.now() - again} ms by this page's clock)`);

  // Its models: the examples and the official models.
  await click("collection_build_models");
  ok(await until(async () => ((await mine())?.build.ranked || 0) > 100, 240, "ranked"),
    `examples and official models ranked: ${(await mine())?.build.ranked}`);
  const top = (await mine()).build.top;
  ok(top.length >= 2 && top[0].exact >= top[1].exact,
    `most owned first: ${top.slice(0, 3).map((t) => `${t.name} ${Math.round(t.exact * 100)}%`).join(", ")}`);
  await page.waitForTimeout(3000);
  await shot("4_build.png");
  await click("collection_open_first");
  ok(await until(async () => (await mine())?.page === "need", 120, "opened"),
    "Open on the first model that opens puts it on the baseplate and shows what it needs");
  await page.waitForTimeout(8000);
  await shot("5_opened.png");

  // Build from my bricks (ownlimit): the bin becomes what is owned, its
  // tiles counting from the bin's first frame, at a few ms a count.
  await click("collection_tab_own");
  await click("collection_build_mine");
  ok(await until(async () => (await state())?.bin_set === "My bricks", 60, "my_bricks"),
    `Build from my bricks makes the bin My bricks: "${(await state())?.bin_set}"`);
  const binNow = await state();
  const counts = (binNow?.bin_left || []).map((pair) => pair[1]);
  ok(counts.length > 0 && counts.every((n) => Number.isInteger(n)) && counts.some((n) => n > 0),
    `its first tiles count with its first draw: ${(binNow?.bin_left || []).slice(0, 4).map((p) => p.join(" ")).join(", ")}`);
  const busy = loadavg()[0];
  const bar = busy > cores ? 15 : 5;
  ok(Number(binNow?.bin_recount_ms) < bar,
    `a count of the bin against the model costs ${Number(binNow?.bin_recount_ms).toFixed(2)} ms of a frame, under ${bar} (load ${busy.toFixed(0)} of ${cores} cores)`);
  await page.waitForTimeout(3000);
  await shot("6_my_bricks.png");
  await page.close();
} catch (error) {
  ok(false, String(error.stack || error).split("\n").slice(0, 3).join(" "));
} finally {
  await browser.close();
  const gone = await deleteAccount(email);
  let rows = -1;
  if (ownerId && process.env.SUPABASE_URL) {
    const secret = process.env.SUPABASE_SECRET_KEY;
    const reply = await fetch(`${process.env.SUPABASE_URL.replace(/\/+$/, "")}/rest/v1/collections?owner=eq.${ownerId}&select=owner`,
      { headers: { apikey: secret, authorization: `Bearer ${secret}` } });
    rows = reply.ok ? (await reply.json()).length : -1;
  }
  ok(gone && rows === 0, `the throwaway account is deleted, and its collection with it (${rows} rows)`);
}

for (const line of errors.slice(0, 8)) console.log(`  error: ${line}`);
const failed = said.filter((l) => l.includes("FAIL")).length + errors.length;
console.log(failed
  ? `collection flow: ${failed} problem(s); screenshots in ${out}`
  : `collection flow: imported, short, exported, ranked and opened in a browser; screenshots in ${out}`);
process.exit(failed ? 1 : 0);
