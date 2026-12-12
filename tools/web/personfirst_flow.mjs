// What a person's browser shows first (personfixC, uxaudit12 C: #6, #8, #9), as a person's browser gets it:
// Chromium with AutomationControlled off (navigator.webdriver false), counting left as a person's, the clock and
// the light or dark of the person's own computer. uxaudit12 found all three only that way: to the site every
// driven browser is a check, never asked, and no check had seen them.
//
//   node tools/web/personfirst_flow.mjs [--out=DIR] [--sides=s1440dark,s1440light,s390light,s390dark,de1024light,ny1280light]
//
// Nothing leaves this machine: the site is this checkout's web/ and api/, served in the browser by
// design_stand_in.mjs as design_flow.mjs and theme_flow.mjs serve it; every beacon and POST is answered there.
//
// 1. The counting question, on a European clock (London; Berlin for /de): a strip at the page's top in a room
//    held from the first frame. Nothing moves as it comes (no layout shift), it covers nothing (nothing of the
//    page under any point of it, no control of the page's in its box), it is the first Tab stop, and its two
//    answers are alike. Its × keeps it away for the visit (the next page; another tab of the visit), a later
//    visit asks once more and a second × is the last; Yes counts from then on (the counter loads). On New
//    York's clock it never comes. (The studio's page never loads it: tests/test_insights_page.py.)
// 2. A model's page with a rendered picture: the picture drawn as the page comes and still there 10 s on, no
//    3D view opened by itself, and View in 3D opens it. A model with no picture says "No picture" in its frame
//    (api/share.js), View in 3D on it, never an empty box and no 3D by itself.
// 3. The home's loop in the computer's light or dark: the poster and the loop both that take.
//
// --out keeps a picture of each step.
import { mkdirSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { launch } from "./browser.mjs";
import * as stand from "./design_stand_in.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "../..");
const out = args.out ? path.resolve(String(args.out)) : "";
if (out) mkdirSync(out, { recursive: true });
const base = stand.ORIGIN;
const SIDES = {
  s1440dark: { width: 1440, height: 900, scheme: "dark", zone: "Europe/London", home: "/" },
  s1440light: { width: 1440, height: 900, scheme: "light", zone: "Europe/London", home: "/" },
  s390light: { width: 390, height: 844, scheme: "light", zone: "Europe/London", home: "/" },
  s390dark: { width: 390, height: 844, scheme: "dark", zone: "Europe/London", home: "/" },
  de1024light: { width: 1024, height: 768, scheme: "light", zone: "Europe/Berlin", home: "/de/", lang: "de" },
  ny1280light: { width: 1280, height: 800, scheme: "light", zone: "America/New_York", home: "/", never: true },
};
const sides = String(args.sides || Object.keys(SIDES).join(",")).split(",").filter((name) => SIDES[name]);

let failed = 0;
const check = (ok, what) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
  return ok;
};

// A person's browser, as launch() makes one (navigator.webdriver false), its counting left as a person's.
const browser = await launch({ signedOut: true, counted: true });

async function contextFor(side) {
  const phone = side.width < 600;
  const context = await browser.newContext({ viewport: { width: side.width, height: side.height }, colorScheme: side.scheme,
    timezoneId: side.zone, locale: side.lang === "de" ? "de-DE" : "en-GB",
    ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
  await stand.serveSite(context, { web: path.join(root, "web"), api: path.join(root, "api"), state: {} });
  // Every layout shift with no input before it, from the first frame.
  await context.addInitScript(() => {
    window.__shifts = [];
    try {
      new PerformanceObserver((list) => {
        for (const e of list.getEntries()) if (!e.hadRecentInput) window.__shifts.push(Math.round(e.value * 10000) / 10000);
      }).observe({ type: "layout-shift", buffered: true });
    } catch { /* none here */ }
  });
  return context;
}

/// The ask as the page shows it now.
function askNow() {
  const html = document.documentElement;
  const strip = document.querySelector(".count-ask");
  const pad = parseFloat(getComputedStyle(document.body).paddingTop) || 0;
  const bar = document.querySelector(".beta-bar");
  const barH = Math.round(bar && getComputedStyle(bar).position === "absolute" ? bar.getBoundingClientRect().height : 0);
  if (!strip) return { there: false, room: html.dataset.countask || null, pad, barH, webdriver: navigator.webdriver };
  const r = strip.getBoundingClientRect();
  // Nothing of the page's under it: at points across it, under the strip's own only the body or the page.
  const covered = [];
  for (const fx of [0.02, 0.25, 0.5, 0.75, 0.98]) {
    for (const fy of [0.15, 0.5, 0.85]) {
      const under = document.elementsFromPoint(r.left + r.width * fx, r.top + r.height * fy).filter((el) => !strip.contains(el));
      if (under[0] && under[0] !== document.body && under[0] !== html) covered.push(`${under[0].tagName}.${under[0].className}`.slice(0, 60));
    }
  }
  const hit = [...document.querySelectorAll("a[href], button, input, select, textarea")].filter((el) => !strip.contains(el))
    .filter((el) => {
      const b = el.getBoundingClientRect();
      return b.width > 0 && b.height > 0 && b.bottom > r.top + 1 && b.top < r.bottom - 1 && b.right > r.left + 1 && b.left < r.right - 1;
    }).map((el) => (el.textContent || el.getAttribute("aria-label") || el.tagName).trim().slice(0, 30));
  const buttons = [...strip.querySelectorAll(".row button")];
  return { there: true, shown: strip.classList.contains("shown"), top: Math.round(r.top), height: Math.round(r.height),
    pad, barH, room: html.dataset.countask || null, covered, hit, first: document.body.firstElementChild === strip,
    words: strip.querySelector(".words")?.textContent.trim() || "", answers: buttons.map((b) => b.textContent.trim()),
    alike: buttons.length === 2 && buttons[0].className === buttons[1].className,
    later: strip.querySelector(".icon-btn")?.getAttribute("aria-label") || "", shifts: window.__shifts || [],
    webdriver: navigator.webdriver };
}

const shot = async (page, name) => { if (out) await page.screenshot({ path: path.join(out, `${name}.png`) }); };
const settle = (page) => page.waitForLoadState("load").then(() => page.waitForTimeout(4500)).catch(() => null);

async function open(context, where) {
  const page = await context.newPage();
  await page.goto(base + where, { waitUntil: "domcontentloaded", timeout: 60000 });
  return page;
}

for (const name of sides) {
  const side = SIDES[name];
  console.log(`\n${name}: ${side.width}x${side.height} ${side.scheme}, ${side.zone}`);
  const context = await contextFor(side);
  // 1. The ask on the home page.
  const home = await open(context, side.home);
  if (side.never) {
    await settle(home);
    const s = await home.evaluate(askNow);
    check(s.webdriver === false, `${name}: a person's browser (navigator.webdriver ${s.webdriver})`);
    check(!s.there && !s.room && s.pad <= 32, `${name}: never asked on New York's clock, no room held (padding ${s.pad})`);
  } else {
    await home.waitForSelector(".count-ask.shown", { timeout: 20000 }).catch(() => null);
    await settle(home);
    const s = await home.evaluate(askNow);
    check(s.webdriver === false, `${name}: a person's browser (navigator.webdriver ${s.webdriver})`);
    check(s.there && s.shown, `${name}: the counting question at the page's top ("${s.words?.slice(0, 50)}…")`);
    if (s.there) {
      check(s.top === s.barH && Math.abs(s.pad - (s.barH + s.height)) <= 1,
        `${name}: in its room (top ${s.top}, ${s.height} px; the page's top padding ${s.pad}, the beta's bar ${s.barH})`);
      const moved = s.shifts.reduce((a, b) => a + b, 0);
      check(moved < 0.01, `${name}: nothing moved as it came (layout shifts ${JSON.stringify(s.shifts)})`);
      check(!s.covered.length && !s.hit.length, `${name}: it covers nothing (${[...s.covered, ...s.hit].join(", ") || "nothing under it"})`);
      check(s.first, `${name}: first in the page, so first by Tab`);
      check(s.alike && s.answers.length === 2, `${name}: its answers alike (${s.answers.join(" / ")}), and its × "${s.later}"`);
      if (side.lang === "de") check(/zählen/.test(s.words) && !/count/.test(s.words), `${name}: in German`);
    }
    await shot(home, `${name}_1_home_asked`);
    // Its ×: later, for the visit.
    await home.locator(".count-ask .icon-btn").click();
    await home.waitForTimeout(400);
    const closed = await home.evaluate(askNow);
    check(!closed.there && !closed.room && closed.pad <= closed.barH + 1, `${name}: × takes it and its room away (padding ${closed.pad})`);
    await home.goto(base + side.home.replace(/\/$/, "") + "/gallery", { waitUntil: "domcontentloaded" });
    await settle(home);
    const next = await home.evaluate(askNow);
    check(!next.there && !next.room, `${name}: the next page does not ask again`);
    await shot(home, `${name}_2_next_page`);
  }
  // 2. A model's page, in another tab of the visit: not asked; the picture kept, View in 3D opens it.
  const model = await open(context, `${side.lang ? `/${side.lang}` : ""}/m/${stand.MODEL_ID}`);
  // The picture as it is drawn: shown (not hidden for a retry), a picture of its own size, not a pixel.
  const pictured = () => {
    const img = document.querySelector(".model-page .picture img");
    const go = document.querySelector(".model-page .picture .go");
    const box = img?.getBoundingClientRect();
    return { shell: Boolean(document.querySelector(".model-page .view3d")),
      drawn: Boolean(img && img.complete && img.naturalWidth > 100 && img.style.visibility !== "hidden" && box.width > 100),
      size: img ? `${img.naturalWidth}x${img.naturalHeight}` : "", at: Math.round(performance.now()),
      go: go && go.getClientRects().length ? go.textContent.trim() : "" };
  };
  await model.waitForFunction(() => {
    const img = document.querySelector(".model-page .picture img");
    return Boolean(img && img.complete && img.naturalWidth > 100 && img.style.visibility !== "hidden");
  }, null, { timeout: 30000, polling: 100 }).catch(() => null);
  const first = await model.evaluate(pictured);
  check(first.drawn && !first.shell, `${name}: the model's rendered picture drawn as the page comes (${first.size} at ${first.at} ms)`);
  await shot(model, `${name}_3a_model_first`);
  await settle(model);
  if (!side.never) check(!(await model.evaluate(askNow)).there, `${name}: another tab in the visit is not asked`);
  await model.waitForTimeout(6000);
  const kept = await model.evaluate(pictured);
  check(!kept.shell && kept.drawn && kept.go, `${name}: the picture still there 10 s on, no 3D by itself, "${kept.go}" on it`);
  await shot(model, `${name}_3_model_kept`);
  if (side.width >= 1024 && side.scheme === "light" || name === "s390dark") {
    await model.locator(".model-page .picture").click();
    const ready = await model.waitForSelector(".model-page .view3d[data-state='ready']", { timeout: 90000 }).then(() => true).catch(() => false);
    check(ready, `${name}: View in 3D opens the model in 3D`);
    await model.waitForTimeout(800);
    await shot(model, `${name}_4_model_3d`);
  }
  await model.close();
  // A model with no picture (the stand-in's Stone Footbridge, has_image false): its frame says so.
  const bare = await open(context, `${side.lang ? `/${side.lang}` : ""}/m/DesignBrg1`);
  await settle(bare);
  const none = await bare.evaluate(() => {
    const said = document.querySelector(".model-page .picture .none");
    const go = document.querySelector(".model-page .picture .go");
    const box = said?.getBoundingClientRect();
    return { said: said && box.width > 0 && getComputedStyle(said).visibility !== "hidden" ? said.textContent.trim() : "",
      shell: Boolean(document.querySelector(".model-page .view3d")), go: go && go.getClientRects().length ? go.textContent.trim() : "" };
  });
  check(Boolean(none.said) && none.go && !none.shell, `${name}: a model with no picture says "${none.said}" in its frame, "${none.go}" on it, no 3D by itself`);
  await shot(bare, `${name}_7_no_picture`);
  await bare.close();
  // 3. The home's loop, in the computer's take.
  {
    const playing = await home.goto(base + side.home, { waitUntil: "load" }).then(() => home.waitForFunction(
      () => ["playing", "kept-failed", "still"].includes(document.documentElement.dataset.hero), null, { timeout: 30000 })
      .then(() => true)).catch(() => false);
    const loop = await home.evaluate(() => {
      const video = document.querySelector("#hero-loop video");
      return { hero: document.documentElement.dataset.hero, src: video ? video.currentSrc || video.src : "", take: video?.dataset.take || "",
        poster: document.querySelector("#hero-loop .loop-poster")?.currentSrc || "" };
    });
    const light = side.scheme === "light";
    check(playing && loop.hero === "playing" && loop.take === side.scheme && /-light\./.test(loop.src) === light,
      `${name}: the home's loop plays its ${side.scheme} take (${loop.src.replace(/^.*\/img\/hero\//, "")})`);
    check(/-light-\d+\.webp$/.test(loop.poster) === light, `${name}: its poster is the ${side.scheme} take's (${loop.poster.replace(/^.*\/img\/hero\//, "")})`);
    await home.waitForTimeout(1500);
    await shot(home, `${name}_5_home_loop`);
  }
  if (!side.never) {
    // A later visit (the × 31 minutes ago, a new tab): asked once more; a second × is the last.
    await home.evaluate(() => {
      const later = JSON.parse(localStorage.getItem("brickworks.counting.later") || "{}");
      localStorage.setItem("brickworks.counting.later", JSON.stringify({ ...later, at: Date.now() - 31 * 60000 }));
    });
    const again = await open(context, `${side.lang ? `/${side.lang}` : ""}/m/${stand.MODEL_ID}`);
    await again.waitForSelector(".count-ask.shown", { timeout: 20000 }).catch(() => null);
    const s2 = await again.evaluate(askNow);
    check(s2.there && !s2.covered.length && !s2.hit.length, `${name}: a later visit asks once more, covering nothing on a model's page`);
    await shot(again, `${name}_6_later_visit_model`);
    await again.locator(".count-ask .icon-btn").click();
    await again.evaluate(() => {
      const later = JSON.parse(localStorage.getItem("brickworks.counting.later") || "{}");
      localStorage.setItem("brickworks.counting.later", JSON.stringify({ ...later, at: Date.now() - 600 * 60000 }));
    });
    const n = await again.evaluate(() => JSON.parse(localStorage.getItem("brickworks.counting.later") || "{}").n);
    await again.close();
    const third = await open(context, side.home);
    await settle(third);
    check(n === 2 && !(await third.evaluate(askNow)).there, `${name}: closed twice, never asked again (n ${n})`);
    await third.close();
    // Yes, in a browser of its own: counted from then on.
    const fresh = await contextFor(side);
    const yes = await open(fresh, side.home);
    await yes.waitForSelector(".count-ask.shown", { timeout: 20000 }).catch(() => null);
    await yes.locator(".count-ask .row button").first().click();
    const counted = await yes.waitForFunction(() => Boolean(window.brickworksTallying) || localStorage.getItem("brickworks.counting") === "yes",
      null, { timeout: 15000 }).then(() => true).catch(() => false);
    const after = await yes.evaluate(askNow);
    check(counted && !after.there && !after.room, `${name}: Yes, count is kept and the strip goes`);
    await fresh.close();
  }
  await context.close();
}

await browser.close();
console.log(`\npersonfirst: ${failed ? `${failed} FAILED` : "all passed"}`);
process.exit(failed ? 1 : 0);
