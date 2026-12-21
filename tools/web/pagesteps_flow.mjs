// A model's or a set's steps on a page of their own (pagesteps,
// api/_steps_page.js, web/steps.js): does a follower get the steps in 3D
// with no studio, and go from step to step every way a person would?
//
//   node tools/web/pagesteps_flow.mjs [--out=DIR] [--model=FILE]       # this checkout's web/ and api/
//   node tools/web/pagesteps_flow.mjs --url=<deployment> --id=<model>  # a deployment's page
//   [--widths=390,1280] [--themes=light,dark]
//
// With no --url nothing leaves this machine: the page is made by this
// checkout's api/ (design_stand_in.mjs answers its database and store),
// and the model is --model (a file with the studio's steps carried in it,
// tests/fixtures/flow_models/versions_v1.ldr, by default; a file without
// them is followed by its STEP lines).
//
// At each width and theme:
//   1. The page says the model's name and "Step 1 of N", and its 3D view
//      shows the model at step 1 (window.brickworks3d: ready, its step 1),
//      with nothing of the studio fetched (/app, /e/, the engine's .wasm or
//      .pck).
//   2. Next, Back, the arrow keys, space, Home, End and the step bar each
//      show the step they say: the page's step, the 3D view's step and the
//      address's ?step= agree, and the step's parts listed are the parts
//      the server says that step adds (api/_steps_page.js newParts).
//   3. Build it in the studio carries the step (a model's).
//   4. The step is kept: the page opened again without ?step opens there;
//      ?step=2 opens at 2.
//   5. At 390 a swipe across the parts goes on a step, and every control is
//      a finger tall (44 px).
//   6. Print makes a page a step, each with its picture.
//   7. /de/m/<id>/steps speaks German.
import { launch } from "./browser.mjs";
import * as stand from "./design_stand_in.mjs";
import { mkdirSync, readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const here = path.dirname(fileURLToPath(import.meta.url));
const checkout = path.resolve(here, "../..");
const remote = args.url ? String(args.url).replace(/\/+$/, "") : "";
const base = remote || stand.ORIGIN;
const out = args.out ? path.resolve(String(args.out)) : "";
if (out) mkdirSync(out, { recursive: true });
const widths = String(args.widths || "390,1280").split(",").map(Number);
const themes = String(args.themes || "light,dark").split(",");
const bypass = process.env.BW_BYPASS || process.env.VERCEL_BYPASS || "";
const headers = remote && bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};
// A deployment's: --id, else its gallery's first model.
let id = remote ? String(args.id || "") : stand.MODEL_ID;
if (remote && !id) {
  const listed = await (await fetch(`${remote}/api/share?op=list&page=1`, { headers })).json().catch(() => ({}));
  id = String((listed.models || [])[0]?.id || "");
  if (!id) { console.log("  FAIL  the deployment's gallery has a model to visit"); process.exit(1); }
}
const modelFile = path.resolve(String(args.model || path.join(checkout, "tests/fixtures/flow_models/versions_v1.ldr")));
if (!remote) stand.useModelFile(readFileSync(modelFile, "utf8"));
const { stepsOf, newParts } = await import(pathToFileURL(path.join(checkout, "api/_steps_page.js")).href);

let passed = 0;
let failed = 0;
const check = (what, ok, more = "") => {
  if (ok) passed += 1;
  else failed += 1;
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}${more ? ` (${more})` : ""}`);
  return ok;
};
const until = (page, test, arg, ms = 30000) => page.waitForFunction(test, arg, { timeout: ms }).then(() => true, () => false);
const shoot = (page, name) => (out ? page.screenshot({ path: path.join(out, `${name}.png`) }) : null);
const STUDIO = /\/app(\?|$)|\/e\/|\.wasm(\?|$)|\.pck(\?|$)|index\.data/;

// What the server says each step adds, from the same file the page draws.
const text = remote ? await (await fetch(`${remote}/m/${id}.mpd`, { headers })).text() : readFileSync(modelFile, "utf8");
const made = stepsOf(Buffer.from(text), "https://store.invalid/", `flow:${id}`);
if (!check("the server reads the model's steps", Boolean(made), made ? `${made.steps} steps from the ${made.from}` : "none")) process.exit(1);
const lotsAt = (n) => newParts(made, n).map((lot) => `${made.scene.meshes[lot.mesh][0]}:${made.scene.colours[lot.colour][0]}x${lot.count}`).sort().join(",");
const total = made.steps;
const middle = Math.max(1, Math.ceil(total / 2));

const browser = await launch();
async function pageAt(width, theme, extra = {}) {
  const phone = width < 600;
  const context = await browser.newContext({ viewport: { width, height: phone ? 844 : 900 }, deviceScaleFactor: phone ? 3 : 1,
    isMobile: phone, hasTouch: phone, colorScheme: theme, extraHTTPHeaders: headers, ...extra });
  if (!remote) await stand.serveSite(context, { web: path.join(checkout, "web"), api: path.join(checkout, "api") });
  const page = await context.newPage();
  const asked = [];
  page.on("request", (request) => asked.push(request.url()));
  page.__asked = asked;
  return { context, page };
}
const stateOf = (page) => page.evaluate(() => ({ step: window.brickworksSteps?.step, view: window.brickworks3d?.step,
  shown: document.querySelector(".steps-3d")?.classList.contains("shown"), url: location.search,
  parts: (window.brickworksSteps?.parts || []).map((one) => `${one.part}:${one.colour}x${one.count}`).sort().join(","),
  // Build it's address is in data-app until a person points at it (crawlcut, web/theme.js).
  build: document.querySelector("[data-build]")?.dataset.app || document.querySelector("[data-build]")?.getAttribute("href") || "",
  said: document.querySelector("#steps-title")?.textContent || "" }));
async function agrees(page, n, how) {
  await until(page, (want) => window.brickworksSteps?.step === want && window.brickworks3d?.step === want, n, 8000);
  const got = await stateOf(page);
  const url = n === 1 ? !/step=/.test(got.url) : got.url.includes(`step=${n}`);
  check(`${how}: step ${n} on the page, in the 3D view and in the address, with its parts`,
    got.step === n && got.view === n && url && got.parts === lotsAt(n), `page ${got.step}, view ${got.view}, ${got.url || "no ?step"}`);
}

for (const width of widths) {
  for (const theme of themes) {
    console.log(`${width} ${theme}`);
    const { context, page } = await pageAt(width, theme);
    const answer = await page.goto(`${base}/m/${id}/steps`, { waitUntil: "domcontentloaded" });
    check("the page answers 200", answer?.status() === 200, String(answer?.status()));
    const ready = await until(page, () => document.querySelector(".steps-3d")?.classList.contains("shown")
      && window.brickworks3d?.timings?.step3d > 0, null, 60000);
    const first = await stateOf(page);
    check("step 1 of N said, and its model in 3D", ready && first.step === 1 && /1/.test(first.said), first.said.trim());
    check("nothing of the studio fetched", !page.__asked.some((url) => STUDIO.test(new URL(url).pathname + new URL(url).search)),
      page.__asked.filter((url) => STUDIO.test(url)).slice(0, 3).join(" "));
    await shoot(page, `steps_${width}_${theme}_1`);
    if (total >= 2) {
      await page.click("[data-next]");
      await agrees(page, 2, "Next");
      await page.click("[data-prev]");
      await agrees(page, 1, "Back");
      await page.locator("h1").click();
      await page.keyboard.press("ArrowRight");
      await agrees(page, 2, "the right arrow");
      await page.keyboard.press("ArrowLeft");
      await agrees(page, 1, "the left arrow");
      await page.keyboard.press(" ");
      await agrees(page, 2, "space");
      await page.keyboard.press("End");
      await agrees(page, total, "End");
      await page.keyboard.press("Home");
      await agrees(page, 1, "Home");
      await page.locator("[data-range]").evaluate((range, n) => {
        range.value = String(n);
        range.dispatchEvent(new Event("input", { bubbles: true }));
      }, middle);
      await agrees(page, middle, "the step bar");
      const got = await stateOf(page);
      check("Build it in the studio opens the studio at the step", got.build.includes(`step=${middle}`), got.build);
      await shoot(page, `steps_${width}_${theme}_middle`);
      // Kept on the device: opened again without ?step, it opens there.
      await page.goto(`${base}/m/${id}/steps`, { waitUntil: "domcontentloaded" });
      await agrees(page, middle, "opened again, where this device was");
      await page.goto(`${base}/m/${id}/steps?step=2`, { waitUntil: "domcontentloaded" });
      await agrees(page, 2, "?step=2");
      if (width < 600) {
        const box = await page.locator(".steps-side").boundingBox();
        const y = box.y + Math.min(box.height / 2, 60);
        await page.evaluate(({ x0, x1, y0 }) => {
          const area = document.querySelector(".steps-side");
          const at = (type, x) => area.dispatchEvent(new PointerEvent(type, { bubbles: true, pointerType: "touch", clientX: x, clientY: y0, pointerId: 7 }));
          at("pointerdown", x0);
          at("pointerup", x1);
        }, { x0: box.x + box.width * 0.8, x1: box.x + box.width * 0.2, y0: y });
        await agrees(page, 3 <= total ? 3 : total, "a swipe to the left across the parts");
        const small = await page.evaluate(() => [...document.querySelectorAll(".steps-page a, .steps-page button, .steps-page input")]
          .filter((one) => one.offsetParent && !one.closest(".steps-print, .view3d"))
          .map((one) => ({ what: one.textContent.trim() || one.getAttribute("aria-label") || one.tagName, h: one.getBoundingClientRect().height }))
          .filter((one) => one.h < 44));
        check("every control a finger tall (44 px)", small.length === 0, small.map((one) => `${one.what} ${Math.round(one.h)}`).join(", "));
        // Nothing stays under the bar at the foot: scrolled to the end, Build
        // it in the studio and Print sit above it.
        const under = await page.evaluate(async () => {
          window.scrollTo(0, document.documentElement.scrollHeight);
          await new Promise((done) => requestAnimationFrame(() => requestAnimationFrame(done)));
          const top = document.querySelector(".steps-bar").getBoundingClientRect().top;
          return [...document.querySelectorAll("[data-build], [data-print]")].map((one) => Math.round(one.getBoundingClientRect().bottom - top))
            .filter((over) => over > 0);
        });
        check("scrolled to the end, nothing is under the bar at the foot", under.length === 0, under.join(", "));
        await page.evaluate(() => window.scrollTo(0, 0));
      }
      {
        // A part's name is never cut, and one yellow button: Next.
        const cut = await page.evaluate(() => [...document.querySelectorAll(".steps-name > span")]
          .filter((one) => one.scrollWidth > one.clientWidth + 1 || getComputedStyle(one).textOverflow === "ellipsis").map((one) => one.textContent));
        check("no part's name is cut", cut.length === 0, cut.join(", "));
        const yellow = await page.evaluate(() => ({ shown: [...document.querySelectorAll("main .cta:not(.ghost)")]
          .filter((one) => one.offsetParent).map((one) => one.textContent.trim()),
          next: document.querySelector("[data-next]")?.textContent.trim() || "" }));
        check("one yellow button on the page: Next", yellow.shown.length === 1 && yellow.shown[0] === yellow.next, yellow.shown.join(", "));
      }
    }
    if (width === widths[widths.length - 1] && theme === themes[0]) {
      // Print: a page a step, each with the model's picture at it.
      await page.evaluate(() => { window.print = () => { window.__printed = (window.__printed || 0) + 1; }; });
      await page.click("[data-print]");
      // Print draws every page first (web/steps.js preparePrint, "Making
      // page n of N…" on its button): the gallery's first model had 104
      // steps by 12-20, past a fixed 120 s. Given 120 s and 4 s a step, and
      // what the button said when it did not print, so slow and stopped differ.
      const printed = await until(page, () => window.__printed === 1, null, Math.max(120000, 4000 * total));
      if (!printed) console.log(`        (Print said "${await page.locator("[data-print]").textContent().catch(() => "?")}" when the wait ended)`);
      // Each picture a blob the page made (the pages' policy refuses data:),
      // decoded and drawn: none printed as its words.
      const booklet = await page.evaluate(() => {
        const drawnImg = (img) => Boolean(img && img.src.startsWith("blob:") && img.complete && img.naturalWidth > 0);
        const pages = [...document.querySelectorAll(".booklet-page")];
        const steps = pages.filter((one) => !one.classList.contains("booklet-cover"));
        return { cover: pages[0]?.classList.contains("booklet-cover") && drawnImg(pages[0].querySelector(".booklet-model")),
          steps: steps.length, models: steps.filter((one) => drawnImg(one.querySelector(".booklet-model"))).length,
          parts: steps.reduce((n, one) => n + one.querySelectorAll(".booklet-callout li").length, 0),
          partPictures: steps.reduce((n, one) => n + [...one.querySelectorAll(".booklet-part")].filter(drawnImg).length, 0),
          errors: window.brickworksSteps?.errors || [] };
      });
      check("Print makes a booklet: a cover with the model built, and a page a step with its picture drawn",
        printed && booklet.cover && booklet.steps === total && booklet.models === total, JSON.stringify(booklet));
      check("each step's page shows the parts it adds as pictures in its box", booklet.parts > 0 && booklet.partPictures === booklet.parts,
        `${booklet.partPictures} pictures of ${booklet.parts} parts' rows`);
      await page.emulateMedia({ media: "print" });
      if (out) await page.screenshot({ path: path.join(out, `steps_${width}_print.png`), fullPage: true });
      await page.emulateMedia({ media: "screen" });
    }
    await context.close();
  }
}
// A set of the LDraw library's, followed by its own STEP lines (on the
// stand-in, King's Castle's three bricks).
if (!remote || args.set) {
  const set = String(args.set || "omr-6080-1");
  const { context, page } = await pageAt(widths[widths.length - 1], "light");
  const answer = await page.goto(`${base}/library/${set}/steps`, { waitUntil: "domcontentloaded" });
  const shown = await until(page, () => document.querySelector(".steps-3d")?.classList.contains("shown"), null, 60000);
  const got = await stateOf(page);
  check(`a set's steps page (${set}) answers and shows step 1 in 3D`, answer?.status() === 200 && shown && got.step === 1, got.said.trim());
  await shoot(page, "steps_set_1280");
  await context.close();
}
// In German.
{
  const { context, page } = await pageAt(widths[0], "light");
  const answer = await page.goto(`${base}/de/m/${id}/steps`, { waitUntil: "domcontentloaded" });
  await until(page, () => document.querySelector(".steps-3d")?.classList.contains("shown"), null, 60000);
  const said = await page.evaluate(() => ({ lang: document.documentElement.lang, title: document.querySelector("#steps-title")?.textContent || "",
    next: document.querySelector("[data-next]")?.textContent || "" }));
  check("/de/m/<id>/steps speaks German", answer?.status() === 200 && said.lang === "de" && /Schritt/.test(said.title), `${said.title.trim()} · ${said.next}`);
  await shoot(page, `steps_${widths[0]}_de`);
  await context.close();
}
await browser.close();
console.log(`pagesteps_flow: ${passed} ok, ${failed} failed`);
process.exit(failed ? 1 : 0);
