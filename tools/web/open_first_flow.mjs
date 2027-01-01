// openfirst (01-01, the owner: "when I open the studio it loads one of the
// last things I had open (at first) before it loads the correct thing I
// actually clicked to open"): a studio start asked for a model shows that
// model from the first frame a person sees, never the work this tab left.
//
//   python3 tools/site.py SITE
//   python3 tools/web/serve.py build/web PORT --parts assets/generated/parts --delay 0 --site SITE --compressed
//   node tools/web/open_first_flow.mjs --url=http://127.0.0.1:PORT [--out=DIR] [--cases=copy,saved,here]
//
// The pages and the studio are that local export's; every API call and the
// sign-in are the design stand-in's (design_stand_in.mjs: Sam, who keeps Red
// kart and Harbour boat), so nothing is sent anywhere. Each case, in a
// browser tab of its own, signed in as Sam: the studio first, plain (/app),
// which opens Red kart, the model Sam saved last (Main._open_theirs), and
// keeps it as this tab's work; then, in the same tab, the address a press
// on the site goes to:
//
//   copy   /app?copy=DesignAbc1, a shared model's Open in the studio
//          ("Riverside Watchtower").
//   saved  /app?model=user://models/Harbour boat.ldr, /profile's In your
//          studio card for a model the account keeps that this browser has
//          not got yet (Main._open_saved_coming): the account had only Red
//          kart at the first start.
//   here   the same card for Red kart, which this browser has (Main._open).
//
// The app says each time a frame drawn shows another tab, model or count of
// parts (window.brickworksAskFrames, Main._shown_frame_drawn), with the
// page's time; the page's own screen is watched for its lift (#boot's
// "done"). Every such line is printed. A frame a person sees is one drawn
// after the lift: none of those may show Red kart (for copy and saved), and
// the first with parts on it shows the model asked for. The asked model's
// tab says its name in every frame drawn of it, under the screen or not,
// never "Untitled" while it comes: the copy's from the page's early answer
// (SharedModels.early_name), the saved model's from its file's
// (Main._say_coming).
import { launch } from "./browser.mjs";
import * as stand from "./design_stand_in.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
if (!args.url) {
  console.error("open_first_flow: --url=<a local export served with its site> [--out=DIR] [--cases=copy,saved,here]");
  process.exit(2);
}
const site = String(args.url).replace(/\/+$/, "").replace(/\/app$/, "");
if (!/^http:\/\/(127\.0\.0\.1|localhost)(:\d+)?$/.test(site)) {
  console.error("open_first_flow: only a local export (its API is the stand-in's)");
  process.exit(2);
}
const out = path.resolve(String(args.out || "shots/open_first"));
mkdirSync(out, { recursive: true });
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const web = path.join(root, "web");
const api = path.join(root, "api");
const cases = String(args.cases || "copy,saved,here").split(",");
const LEFT = "Red kart";
const ASKED = {
  copy: { address: `/app?copy=${stand.MODEL_ID}`, title: "Riverside Watchtower" },
  saved: { address: `/app?model=${encodeURIComponent("user://models/Harbour boat.ldr")}`, title: "Harbour boat" },
  here: { address: `/app?model=${encodeURIComponent(`user://models/${LEFT}.ldr`)}`, title: LEFT },
};

let failures = 0;
const pass = (what) => console.log(`  ok    ${what}`);
const fail = (what) => { failures += 1; console.log(`  FAIL  ${what}`); };
const check = (ok, what) => (ok ? pass(what) : fail(what));

/// Whether [shown] is the model asked for, [title]: a copy is kept as
/// "<its name>, my version" once it is saved (Main._maybe_copy).
const called = (shown, title) => shown === title || String(shown || "").startsWith(`${title}, `);

/// What the app shows, by its state (the tab shown, its parts), once [title]
/// is shown with parts and none to come, or [ms] go by.
async function studioOn(page, title, ms = 240000) {
  const until = Date.now() + ms;
  let s = null;
  while (Date.now() < until) {
    s = await page.evaluate(() => window.brickworksState || null).catch(() => null);
    const titles = s?.tabs?.titles || [];
    if (called(titles[s?.tabs?.shown], title) && Number(s?.bricks) > 0 && !Number(s?.awaited)) break;
    await page.waitForTimeout(1000);
  }
  const titles = s?.tabs?.titles || [];
  return { titles, shown: titles[s?.tabs?.shown] || "", bricks: Number(s?.bricks) || 0 };
}

console.log(`open first flow: ${site}, the stand-in's API; cases ${cases.join(", ")}`);
const browser = await launch({ signedOut: true });
try {
  for (const name of cases) {
    const asked = ASKED[name];
    if (!asked) {
      fail(`no case ${name}`);
      continue;
    }
    console.log(`\n== ${name}: ${asked.address}`);
    // Sam's account keeps only Red kart at the first start, so "saved"'s
    // Harbour boat is not in this browser when its card is pressed.
    const state = { partsUrl: `${site}/parts/`, yours: [LEFT] };
    const context = await browser.newContext({ viewport: { width: 1440, height: 900 }, colorScheme: "light", deviceScaleFactor: 1 });
    await stand.serveSite(context, { web, api, remote: site, state });
    const kept = stand.signedInStorage();
    await context.addInitScript(([session, access]) => {
      try {
        localStorage.setItem("brickworks.session", session);
        sessionStorage.setItem("brickworks.access", access);
      } catch { /* a browser that keeps nothing */ }
      // The app's frames asked for, and the page's screen watched for its lift.
      window.brickworksAskFrames = true;
      const watch = () => {
        const boot = document.getElementById("boot");
        if (!boot) return false;
        const seen = () => {
          if (boot.classList.contains("done") && !window.openFirstLiftAt) window.openFirstLiftAt = performance.now();
        };
        new MutationObserver(seen).observe(boot, { attributes: true, attributeFilter: ["class"] });
        seen();
        return true;
      };
      if (!watch()) document.addEventListener("DOMContentLoaded", watch);
    }, [JSON.stringify(kept.session), JSON.stringify(kept.access)]);
    const page = await context.newPage();
    const errors = [];
    page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
    // 1. The studio, plain: Red kart, the model saved last, is this tab's work.
    await page.goto(`${site}/app`, { waitUntil: "load", timeout: 120000 });
    const first = await studioOn(page, LEFT);
    check(first.shown === LEFT && first.bricks > 0, `the studio first: "${first.shown}" shown, ${first.bricks} parts`);
    // Kept: the tab's autosave written and stored (the engine syncs as it idles).
    await page.waitForTimeout(8000);
    // 2. The press's address, in the same tab (its session, its work).
    state.yours = [LEFT, "Harbour boat"];
    await page.goto(`${site}${asked.address}`, { waitUntil: "load", timeout: 120000 });
    const there = await studioOn(page, asked.title);
    await page.waitForTimeout(2000);
    await page.screenshot({ path: path.join(out, `open-first-${name}.png`) });
    const said = await page.evaluate(() => ({ frames: window.brickworksShownFrames || null,
      lift: window.openFirstLiftAt || 0, boot: window.brickworksBoot || {} }));
    const frames = said.frames || [];
    writeFileSync(path.join(out, `open-first-${name}.json`), JSON.stringify(said, null, 1));
    const lift = Number(said.lift) || 0;
    console.log(`    the page's screen lifted at ${lift.toFixed(0)} ms; ui ${Number(said.boot.ui || 0).toFixed(0)}, shown ${Number(said.boot.shown || 0).toFixed(0)}`);
    for (const one of frames) {
      console.log(`    frame ${String(one.frame).padStart(4)} at ${Number(one.t).toFixed(0).padStart(6)} ms ${one.t >= lift && lift > 0 ? "seen " : "under"}`
        + `  "${one.title}" ${one.bricks} parts, tab ${one.tab + 1} of ${one.tabs}, it says "${one.said ?? ""}"`
        + `${one.ui ? "  ui" : ""}${one.shown ? "  shown" : ""}`);
    }
    check(Array.isArray(said.frames) && frames.length > 0, `the app said what its frames showed (${frames.length} lines)`);
    check(lift > 0, "the page's screen lifted");
    check(called(there.shown, asked.title) && there.bricks > 0, `"${asked.title}" ends shown: tab "${there.shown}" of ${JSON.stringify(there.titles)}, ${there.bricks} parts`);
    const seen = frames.filter((one) => lift > 0 && one.t >= lift);
    // The frame on the screen as the lift began: the last one drawn before it.
    const under = frames.filter((one) => lift > 0 && one.t < lift);
    if (under.length) seen.unshift(under[under.length - 1]);
    const firstModel = seen.find((one) => Number(one.bricks) > 0);
    check(firstModel && called(firstModel.title, asked.title),
      `the first frame seen with a model on it shows "${asked.title}" ("${firstModel?.title}", frame ${firstModel?.frame})`);
    if (name !== "here") {
      // The asked model's tab (the one shown at the end), in every frame of it.
      const last = frames[frames.length - 1];
      const unnamed = frames.filter((one) => last && one.doc === last.doc && !called(one.said, asked.title));
      check(last && !unnamed.length, `its tab says "${asked.title}" from its first frame`
        + (unnamed.length ? `: "${unnamed[0].said}" at frames ${unnamed.map((one) => one.frame).join(", ")}` : ""));
      const left = seen.filter((one) => one.title === LEFT);
      check(!left.length, `no frame seen shows ${LEFT}, the work this tab left${left.length ? `: frames ${left.map((one) => one.frame).join(", ")}` : ""}`);
      check(there.titles.includes(LEFT), `${LEFT} is kept in a tab beside it (${JSON.stringify(there.titles)})`);
    }
    check(!errors.length, `no script error${errors.length ? `: ${errors[0]}` : ""}`);
    await context.close();
  }
} finally {
  await browser.close();
}
console.log(failures ? `\nopen first flow: ${failures} FAIL` : "\nopen first flow: 0 FAIL");
process.exit(failures ? 1 : 0);
