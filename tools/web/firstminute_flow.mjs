// A stranger's Open in Brickworks (firstminute, 2026-11-23; docs/MASTERPLAN.md
// row 11, "Open → change, for a stranger"), in a real browser, timed:
//
//   set -a; . ./.env; set +a
//   BW_BYPASS=$VERCEL_BYPASS node tools/web/firstminute_flow.mjs --url=<deployment> --out=DIR
//   node tools/web/firstminute_flow.mjs --url=http://127.0.0.1:11520 --out=DIR   (relay_server --static)
//
// From a gallery model's page (/m/<id>), Open in Brickworks, signed out, as
// a stranger comes, at 1280 × 800 and at 390 × 844 by finger. The studio is
// anybody's (trystudio, 2026-12-09): no account is asked anywhere, on the
// page or in the studio, and the copy is made on the device at once. Before,
// every way in signed in first (the site's ask, the studio's own sign-in by
// code, orangecheck, a second tab), and 34 of 49 studio visits left without
// putting a part down (growth1).
//
//   site       the press on the model's page: straight to the studio with
//              the copy, no sign-in asked over the page
//   link       the studio's own link (/app?copy=…, as from a new tab or
//              another site)
//
// Then, for each: the asked-for model on the baseplate (its name, credited
// to the model it came from) with no sign-in screen over it, never the
// example car at any moment, framed, the three first acts offered (Recolour
// a part, Add a part, Build it) and in sight (at a desk a bar of the studio's
// frame, on a phone a line of the strip: firstacts, 12-10), a change made
// (at a desk by Recolour a part, pressed where it is drawn) and saved, timed from the
// press of Open in Brickworks (the bar: 180 s). Once per size the copy
// reloaded and opened again in a second tab: no second copy. And the acts
// gone after the edit and not offered again.
//
// Pictures: <size>-<way>-<n>-<what>.png in --out; results in results.json.
// --ways=code,returning (default all), --sizes=1280,390, --id=<model id>
// (default: the gallery's first model under 400 parts), --before (an older
// build: the acts are not looked for, only recorded).
import { clickStill, launch } from "./browser.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
import path from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = new URL(String(args.url || "http://127.0.0.1:11520")).origin;
const out = path.resolve(String(args.out || "shots/firstminute"));
const bypass = process.env.BW_BYPASS || "";
const SIZES = String(args.sizes || "1280,390").split(",").map(Number).filter(Boolean);
const WAYS = String(args.ways || "site,link").split(",").filter(Boolean);
const before = Boolean(args.before);
const BAR_S = 180;
const SAMPLE = "Car";
mkdirSync(out, { recursive: true });

const headers = bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};
let failed = 0;
const results = [];
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
  return ok;
};

async function api(pathname) {
  const reply = await fetch(`${site}${pathname}`, { headers });
  return reply.ok ? reply.json().catch(() => ({})) : {};
}

// The model: one of the gallery's, small enough for a phone and a quick copy.
let id = String(args.id || "");
let modelName = "";
if (!id) {
  const listed = await api("/api/share?op=list&page=1");
  const pick = (listed.models || []).find((m) => m && m.id && Number(m.parts || 0) > 0 && Number(m.parts) <= 400)
    || (listed.models || [])[0];
  id = pick?.id || "";
  modelName = pick?.name || "";
}
if (!id) {
  console.log("no gallery model to open");
  process.exit(1);
}
if (!modelName) modelName = (await api(`/api/share?id=${id}`)).name || "";
console.log(`firstminute flow: ${site}, /m/${id} "${modelName}", ways ${WAYS.join(",")}, sizes ${SIZES.join(",")}${before ? " (before)" : ""}`);

const browser = await launch({ quiet: true, signedOut: true });

async function contextAt(width) {
  const phone = width < 600;
  const context = await browser.newContext({ viewport: { width, height: phone ? 844 : 800 },
    extraHTTPHeaders: headers, ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
  // A code is "sent" here: the flow types the one it mints, as a person types
  // the one emailed, and no mail goes anywhere.
  await context.route("**/api/otp", (route) => route.fulfill({ status: 200, contentType: "application/json",
    body: JSON.stringify({ ok: true, expires_in_minutes: 10 }) }));
  // Every file the studio writes, kept across reloads and tabs of this
  // context: a copy saved twice is two files of the model's name.
  await context.addInitScript(() => {
    let inner;
    Object.defineProperty(window, "brickworksWrote", {
      configurable: true,
      get() {
        // Every argument handed on: the page says a write stored only by
        // the hash it is told with it.
        return inner ? (p, ...rest) => {
          try {
            const kept = JSON.parse(localStorage.getItem("fm.writes") || "[]");
            kept.push(String(p));
            localStorage.setItem("fm.writes", JSON.stringify(kept.slice(-400)));
          } catch {}
          return inner(p, ...rest);
        } : undefined;
      },
      set(v) { inner = v; },
    });
  });
  return { context, phone };
}

const look = (page) => page.evaluate(() => ({
  account: window.brickworksAccount || {}, share: window.brickworksShare || {},
  bricks: (window.brickworksState || {}).bricks, history: (window.brickworksState || {}).history,
  mode: (window.brickworksState || {}).mode,
  selected: (window.brickworksState || {}).selected, colours: (window.brickworksState || {}).selected_colours,
  said: (window.brickworksState || {}).said, url: location.pathname + location.search,
  writes: (() => { try { return JSON.parse(localStorage.getItem("fm.writes") || "[]"); } catch { return []; } })(),
})).catch(() => ({ account: {}, share: {}, writes: [] }));

async function until(page, test, seconds, arg = null) {
  const end = Date.now() + seconds * 1000;
  for (;;) {
    const value = await page.evaluate(test, arg).catch(() => null);
    if (value) return value;
    if (Date.now() > end) return null;
    await page.waitForTimeout(400);
  }
}

function presser(page, phone) {
  const act = phone ? (at) => page.touchscreen.tap(at.x, at.y) : (at) => page.mouse.click(at.x, at.y);
  return (name, seconds = 60, optional = false) => clickStill(page, name, { seconds, optional, act, after: 400 });
}

// The first moment after the press that the baseplate holds the asked-for
// model with no sign-in screen over it, watching every look in between for
// the example car.
// [madeBefore]: the copy was made, and its acts offered, before a reload: the
// page after it has the copy open with nothing of this run's making to say
// so (copied.made is the tab's), so the copy is known by its name and the
// link it came from.
async function watchCopy(page, seconds, madeBefore = false) {
  const end = Date.now() + seconds * 1000;
  let car = 0;
  let last = null;
  while (Date.now() < end) {
    const s = await look(page);
    last = s;
    if (s.account.state !== "checking" && !s.account.gated) {
      if (s.share.title === SAMPLE) car += 1;
      const named = String(s.share.title || "");
      if (named && named !== SAMPLE && (named === modelName || named.startsWith(`${modelName} (`))
        && !s.url.includes("copy=") && (before || s.share.copied?.made
          || (madeBefore && s.share.copied?.from === id))) {
        return { ok: true, car, s };
      }
    }
    await page.waitForTimeout(400);
  }
  return { ok: false, car, s: last };
}

// A change, as a person makes one: a part selected and recoloured (the
// first act's way), or one taken off when every part tried is the colour in
// hand; then saved (Save on the toolbar, or More's Save on a phone).
// [painting]: the Paint tool is on (Recolour a part pressed), so a click on
// a part not of the colour in hand paints it.
async function changeAndSave(page, press, phone, painting = false) {
  const box = await page.evaluate(() => {
    const c = document.querySelector("canvas");
    const r = c ? c.getBoundingClientRect() : { left: 0, top: 0, width: innerWidth, height: innerHeight };
    return { x: r.left, y: r.top, w: r.width, h: r.height };
  });
  const s0 = await look(page);
  const history0 = (s0.history || [0])[0];
  let changed = false;
  // Parts where the app says they are drawn (brickworksLayout's targets, as
  // centre_check clicks them), then points of the canvas: at 1280 the
  // canvas's middle is beside the model, framed whole right of the parts
  // column, and no click there found a part, on pre261 too (fmfin).
  await page.evaluate(() => { window.brickworksLayout = null; window.brickworksAskLayout = true; }).catch(() => {});
  const layout = await until(page, () => window.brickworksLayout || null, 15);
  const points = (layout?.targets || []).map((t) => ({ x: t.x, y: t.y }));
  for (const [fx, fy] of [[0.5, 0.5], [0.55, 0.45], [0.45, 0.55], [0.5, 0.4], [0.6, 0.55], [0.4, 0.45]]) {
    points.push({ x: box.x + box.w * fx, y: box.y + box.h * (phone ? fy * 0.9 + 0.03 : fy) });
  }
  for (const at of points) {
    if (phone) await page.touchscreen.tap(at.x, at.y);
    else await page.mouse.click(at.x, at.y);
    await page.waitForTimeout(900);
    const s = await look(page);
    if (painting) {
      if ((s.history || [0])[0] > history0) {
        changed = true;
        break;
      }
      continue;
    }
    if (!s.selected) continue;
    const red = (s.colours || []).includes(4);
    if (phone) {
      await press("phone_colour", 20, true);
      await press(`phone_swatch_${red ? 1 : 4}`, 20, true);
    } else if (!red) {
      await page.keyboard.press("c");
    } else {
      await page.keyboard.press("Delete");
    }
    await page.waitForTimeout(1200);
    const after = await look(page);
    if ((after.history || [0])[0] > history0) {
      changed = true;
      break;
    }
  }
  if (phone) await press("phone_sheet_colours_done", 5, true);
  const writes0 = (await look(page)).writes.length;
  if (phone) {
    await press("phone_more", 20, true);
    await press("phone_quick_save", 20, true);
  } else {
    await press("save", 20, true);
  }
  const saved = await until(page, (n) => {
    try {
      const kept = JSON.parse(localStorage.getItem("fm.writes") || "[]");
      return kept.slice(n).some((p) => /\/models\//.test(p)) ? kept.slice(n) : null;
    } catch { return null; }
  }, 60, writes0);
  return { changed, saved: Boolean(saved), wrote: saved || [] };
}

const copiesOf = (writes) => new Set(writes.filter((p) => /\/models\//.test(p)
  && path.basename(p).startsWith(modelName.replace(/[\\/:*?"<>|]/g, "_"))).map((p) => path.basename(p))).size;

async function walk(width, way) {
  const tag = `${width}-${way}`;
  console.log(`\n${tag}`);
  const { context, phone } = await contextAt(width);
  const press = (page) => presser(page, phone);
  const page = await context.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
  let n = 0;
  const shot = async (p, what) => {
    n += 1;
    await p.screenshot({ path: path.join(out, `${tag}-${String(n).padStart(2, "0")}-${what}.png`), timeout: 90000 })
      .catch((e) => console.log(`  --    no picture ${what}: ${String(e).split("\n")[0]}`));
  };
  const result = { width, way };
  try {
    await page.goto(`${site}/m/${id}`, { waitUntil: "load", timeout: 120000 });
    await shot(page, "model-page");
    // Its address is in data-app until a person points at it (crawlcut, web/theme.js).
    const open = page.locator(`a.cta:is([href*="/app?copy=${id}"],[data-app*="/app?copy=${id}"])`).first();
    const t0 = Date.now();
    if (way === "site") {
      // Pressed on the page, signed out: straight to the studio with the
      // copy, no account asked anywhere (trystudio, 2026-12-09: the site
      // asked first since sitewalk3, and the studio before that).
      if (phone) await open.tap();
      else await open.click();
      await page.waitForURL(/\/app\?/, { timeout: 60000 }).catch(() => {});
      const asked = await page.locator("dialog.sign-in[open]").count().catch(() => 0);
      check(`${tag}: Open in the studio goes to the studio, nothing asked on the page (${new URL(page.url()).pathname}${new URL(page.url()).search})`,
        page.url().includes("/app") && asked === 0);
    } else {
      // By the studio's link itself (a new tab, a link from elsewhere).
      await page.goto(`${site}/app?copy=${id}`, { waitUntil: "domcontentloaded", timeout: 120000 });
    }
    const into = page;
    const t1 = Date.now();
    const got = await watchCopy(into, 240, Boolean(result.made_before_reload));
    result.copy_s = Math.round((Date.now() - t0) / 1000);
    result.copy_after_signin_s = Math.round((Date.now() - t1) / 1000);
    result.title = got.s?.share?.title;
    result.cars_after_signin = got.car;
    result.copied = got.s?.share?.copied || null;
    check(`${tag}: the asked-for model on the baseplate, "${result.title}", ${result.copy_s} s from the press`, got.ok);
    check(`${tag}: never the example car on the way (${got.car} looks)`, got.car === 0);
    await into.waitForTimeout(1500);
    await shot(into, "copy");
    if (!before) {
      const acts = await until(into, () => (window.brickworksShare || {}).acts?.shown ? window.brickworksShare.acts : null, 30);
      result.acts = acts;
      if (result.acts_before_reload) {
        check(`${tag}: the acts offered before the reload, and not again after it: ${JSON.stringify(acts?.acts || [])}`, !acts);
      } else {
        check(`${tag}: the three first acts offered: ${JSON.stringify(acts?.acts || [])}`, Boolean(acts) && acts.acts?.length === 3);
        // Seen, not only offered: under the studio's frame the strip it was
        // a line of stays down, its notes the bell's, and a stranger at a
        // desk saw nothing (firstacts, 12-10). At a desk a bar of the frame,
        // on a phone a line of the strip.
        const where = phone ? "strip" : "bar";
        check(`${tag}: ...in sight, ${phone ? "a line of the strip" : "a bar of the frame"} (${acts?.where}, in sight ${acts?.in_sight})`,
          Boolean(acts) && acts.in_sight === true && acts.where === where);
      }
      check(`${tag}: credited to the original (${got.s?.share?.copied?.from})`, got.s?.share?.copied?.from === id);
    }
    // At a desk the change is the first act's own: Recolour a part pressed
    // where it is drawn, then a part painted with the colour in hand.
    let painting = false;
    if (!before && !phone && !result.acts_before_reload && result.acts?.in_sight) {
      const pressed = await press(into)("first_recolour", 20, true);
      await into.waitForTimeout(800);
      const s = await look(into);
      painting = Boolean(pressed) && s.mode === "paint" && !s.share.acts?.shown;
      check(`${tag}: Recolour a part, pressed where it is drawn, takes the Paint tool and goes (${s.mode}, offered ${Boolean(s.share.acts?.shown)})`,
        painting);
    }
    const change = await changeAndSave(into, press(into), phone, painting);
    result.changed = change.changed;
    result.saved = change.saved;
    result.saved_s = Math.round((Date.now() - t0) / 1000);
    await shot(into, "changed-and-saved");
    check(`${tag}: a change made (${change.changed}) and saved (${change.saved}), ${result.saved_s} s from Open in Brickworks (bar ${BAR_S} s)`,
      change.changed && change.saved && result.saved_s <= BAR_S);
    if (!before) {
      const gone = await look(into);
      check(`${tag}: the acts gone after the edit`, !gone.share.acts?.shown);
    }
    // Once a size: the copy again by reload and by a second tab: never a second.
    if (way === "site") {
      await into.goto(`${site}/app?copy=${id}`, { waitUntil: "domcontentloaded" });
      await until(into, () => (window.brickworksAccount || {}).state !== "checking" && !location.search.includes("copy="), 180);
      await into.waitForTimeout(8000);
      const third = await context.newPage();
      await third.goto(`${site}/app?copy=${id}`, { waitUntil: "domcontentloaded" });
      await until(third, () => (window.brickworksAccount || {}).state !== "checking" && !location.search.includes("copy="), 180);
      await third.waitForTimeout(8000);
      const s = await look(third);
      result.copies = copiesOf(s.writes);
      result.acts_again = s.share.acts?.shown || false;
      await shot(third, "second-tab-same-link");
      check(`${tag}: the same link again in this tab and a second: ${result.copies} copy (${[...new Set(s.writes.filter((w) => /\/models\//.test(w)).map((w) => path.basename(w)))].join(", ")})`,
        result.copies === 1);
      if (!before) check(`${tag}: the acts not offered again`, !result.acts_again);
      await third.close();
    }
  } catch (e) {
    check(`${tag}: ${String(e).split("\n")[0]}`, false);
    await shot(page, "trouble");
  }
  result.errors = errors.slice(0, 5);
  results.push(result);
  await context.close().catch(() => {});
}
try {
  for (const width of SIZES) {
    for (const way of WAYS) await walk(width, way);
  }
} finally {
  await browser.close().catch(() => {});
}
const asked = results.filter((r) => r.title && (r.title === modelName || String(r.title).startsWith(`${modelName} (`))).length;
const cars = results.reduce((a, r) => a + (r.cars_after_signin || 0), 0);
const quick = results.filter((r) => r.saved && r.changed && r.saved_s <= BAR_S).length;
const summary = { site, id, name: modelName, before, ways: WAYS, sizes: SIZES,
  asked_for_on_baseplate: `${asked} of ${results.length}`, example_cars_after_signin: cars,
  saved_change_within_bar: `${quick} of ${results.length}`,
  copies_on_again: results.filter((r) => r.copies !== undefined).map((r) => r.copies), results };
writeFileSync(path.join(out, "results.json"), `${JSON.stringify(summary, null, 1)}\n`);
console.log(`\nthe asked-for model after sign-in: ${summary.asked_for_on_baseplate}; example cars: ${cars}; `
  + `a saved change within ${BAR_S} s: ${summary.saved_change_within_bar}; copies on opening again: ${summary.copies_on_again.join(",")}`);
console.log(failed ? `${failed} failed` : "all passed");
process.exit(failed ? 1 : 0);
