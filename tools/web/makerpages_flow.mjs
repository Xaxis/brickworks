// The tool pages with no file of one's own, and with one, as a person does
// (makerpages, 2026-12-22): ChatGPT sends phones to /instructions-maker, and
// none of them had a file to choose.
//
//   python3 tools/site.py SITE
//   python3 tools/web/serve.py build/web PORT --parts assets/generated/parts --delay 0 --site SITE --compressed
//   node tools/web/makerpages_flow.mjs --url=http://127.0.0.1:PORT --out=DIR [--sizes=1440,390]
//     [--pages=instructions-maker,parts-list,mosaic-maker,3d-to-bricks,open-io] [--themes=light,dark]
//     [--rounds=N]   the file chosen N times at each size, each a new visitor,
//                    its Save as PDF pressed at once
//     [--late=M]     and M more, pressed 8 s after its parts are all here
//                    (the moment the studio's own keeping by a name falls in)
//
// A person's browser (navigator.webdriver false), signed out, counting told
// No, so each act the page says stays where the page put it: the page's
// window.brickworksActs, or carried in the tab as it goes on to the studio.
// For each page, at each size (a phone 844 tall, touch; a desk 900):
//   its first screen, light and dark, has See it with an example;
//   /instructions-maker's example lays a booklet out on the page, in view:
//     every page of it flipped to (Next, the arrow keys at a desk, a swipe on
//     a phone) and drawn; Save the PDF downloads the booklet's PDF, the same
//     bytes as the site's, its pages poppler's count and its first page
//     drawn (DIR/<page>-<size>-pdf-1.png); "Build one in the studio" goes to
//     /app; each act said (example, pdf, studio);
//   /instructions-maker with a file: Choose a file, as a finger chooses on a
//     phone (the chooser asked for any file: iOS greyed out a .io), the
//     Ice Cream Cart's .mpd; the studio opens it, its booklet beside it at a
//     desk, on a phone the timeline alone, playing (DIR/<page>-390-file-
//     timeline.png); at once, its parts landing or not, the Booklet's panel's
//     Save as PDF, or on a phone More › Booklet › Print instructions… and the
//     booklet's tab's Save as PDF, downloads the whole booklet's PDF (7 pages
//     by poppler), its first page drawn (DIR/<page>-<size>-file-pdf-1.png),
//     never stopped as a model changed that nobody changed; the acts file
//     chosen (carried), booklet made and PDF saved (the studio's); the
//     studio's console in DIR/<label>-console.txt;
//   each other page's example handed to the studio's tool, as a chosen file
//     is (web/open-file.js), opened there, the act carried.
// Pictures of each in DIR. Exits 1 on any FAIL.
import { askApp, clickStill, launch } from "./browser.mjs";
import { spawnSync } from "node:child_process";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import path from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
if (!args.url) {
  console.error("makerpages_flow: --url=<the site with the studio at /app> [--out=DIR] [--sizes=1440,390] [--pages=...] [--themes=light,dark]");
  process.exit(2);
}
const site = String(args.url).replace(/\/+$/, "");
const out = path.resolve(String(args.out || "shots/makerpages"));
const root = path.resolve(path.dirname(new URL(import.meta.url).pathname), "../..");
const sizes = String(args.sizes || "1440,390").split(",").map((size) => size.split("x").map(Number));
const themes = String(args.themes || "light,dark").split(",");
const rounds = Math.max(1, Number(args.rounds) || 1);
const late = Math.max(0, Number(args.late) || 0);
mkdirSync(out, { recursive: true });

/// Each page, its tool (data-open-for) and its example (web/example/), and
/// what the studio's tab is called once it opens a model.
const CASES = [
  { page: "instructions-maker", tool: "steps", stem: "instructions", onPage: true },
  { page: "parts-list", tool: "parts", stem: "parts_list", example: "ice-cream-cart.mpd", tab: "ice-cream-cart" },
  { page: "mosaic-maker", tool: "mosaic", stem: "mosaic", example: "fox.webp" },
  { page: "3d-to-bricks", tool: "brickify", stem: "brickify", example: "fox.obj" },
  { page: "open-io", tool: "", stem: "open", example: "corner-shop.io", tab: "corner-shop" },
];
const STUDIO_MS = 6 * 60 * 1000;
const PAGES = 7;

let failures = 0;
const pass = (what) => console.log(`  ok    ${what}`);
const fail = (what) => { failures += 1; console.log(`  FAIL  ${what}`); };
const check = (ok, what) => (ok ? pass(what) : fail(what));

/// What the page said: its acts not yet counted, and the one carried on.
/// Read again while a page going on to the next has no document to ask.
async function actsOf(page) {
  for (let n = 0; n < 20; n++) {
    const read = await page.evaluate(() => {
      const acts = Array.isArray(window.brickworksActs) ? [...window.brickworksActs] : [];
      let carried = null;
      try { carried = sessionStorage.getItem("brickworks.acts.carried"); } catch { carried = null; }
      return { acts, carried, tallying: Boolean(window.brickworksTallying) };
    }).catch(() => null);
    if (read) return read;
    await page.waitForTimeout(500);
  }
  return { acts: [], carried: null };
}

/// The page gone on to the studio's address, its document there.
const inStudio = (page) => page.waitForURL(/\/app(?:\?|$)/, { waitUntil: "domcontentloaded", timeout: 60000 }).catch(() => {});

/// A PDF's pages by poppler, and its first page drawn to [png] (no suffix).
function pdfRead(file, png) {
  const info = spawnSync("pdfinfo", [file], { encoding: "utf8" });
  const pages = Number((/^Pages:\s+(\d+)/m.exec(info.stdout || "") || [])[1]) || 0;
  const drawn = spawnSync("pdftoppm", ["-f", "1", "-l", "1", "-r", "60", "-png", "-singlefile", file, png], { encoding: "utf8" });
  return { pages, drawn: drawn.status === 0, error: (info.stderr || "").trim().slice(0, 200) };
}

/// The studio, once it shows what the page handed it: the file in its tab,
/// or in its tool's panel (a phone's steps: the timeline, playing). [early]:
/// as soon as the panel is up, its parts still landing or not (a person's
/// Save as PDF can come at any moment after the open).
async function studioShows(page, one, phone, said, early = false) {
  const shown = (s) => {
    const handed = s?.handed || {};
    const tabbed = !one.tab || ((s?.tabs?.titles || [])[s?.tabs?.shown] === one.tab && s.bricks > 0 && (early || s.awaited === 0));
    if (!one.tool) return tabbed;
    if (handed.for !== one.tool || !tabbed) return false;
    if (one.tool === "mosaic") return handed.open && (handed.picture || []).length === 2;
    if (one.tool === "brickify") return handed.open && Number(s.brickify_read?.triangles) > 0;
    // A desk's Booklet beside the model, the timeline under it; a phone's
    // timeline alone, at the first step, the Booklet in its More.
    if (one.tool === "steps") return s.bricks > 0 && (phone ? handed.playing : handed.open && handed.playing);
    return Boolean(handed.open);
  };
  const until = Date.now() + STUDIO_MS;
  let s = null;
  for (;;) {
    s = await page.evaluate(() => window.brickworksState || null).catch(() => null);
    if (s && shown(s)) return { ok: true, s };
    if (Date.now() > until || said.some((line) => /^could not (open|hand) \/handed\//.test(line))) return { ok: false, s };
    await page.waitForTimeout(1000);
  }
}

/// The PDF downloaded by [download], read: its bytes, poppler's pages, its
/// first page drawn to DIR/[label]-file-pdf-1.png; [pages] when known.
async function pdfDownloaded(download, label, pages = 0) {
  const file = path.join(out, `${label}-file.pdf`);
  await download.saveAs(file);
  const bytes = readFileSync(file);
  const read = pdfRead(file, path.join(out, `${label}-file-pdf-1`));
  check(bytes.subarray(0, 5).toString() === "%PDF-" && read.pages > 1 && (!pages || read.pages === pages) && read.drawn,
    `...which downloads ${download.suggestedFilename()}, ${bytes.length} bytes, ${read.pages} pages by poppler, its first drawn${read.error ? ` (${read.error})` : ""}`);
}

/// The studio's booklet as a PDF, as a person saves it, pressed the moment
/// it is there: at a desk the Booklet's panel's Save as PDF (beside it since
/// the file was handed); on a phone More › Booklet › Print instructions…, its
/// tab, and the tab's Save as PDF. Nobody changed the model, so a booklet the
/// studio stops saying it changed is a FAIL: the studio's own keeping of the
/// model by its name at its first pause did that (bookletfix).
/// [late]: pressed 8 s after the parts are all here instead, as makerpages
/// pressed it, so the studio's keeping falls while it is drawn. Said: when the
/// studio kept the model by its name (brickworks:kept), against the press
/// and the PDF.
async function bookletPdf(context, page, phone, label, late = false) {
  if (late) {
    for (let n = 0; n < 240 && (await page.evaluate(() => window.brickworksState?.awaited ?? 1).catch(() => 1)) > 0; n++) {
      await page.waitForTimeout(500);
    }
    await page.waitForTimeout(8000);
  }
  const now = () => page.evaluate(() => Math.round(performance.now())).catch(() => -1);
  const pressed = await now();
  const went = phone ? await viaTab(context, page, label) : await viaPanel(page, label);
  const ended = await now();
  const kept = await page.evaluate(() => window.flowKept || []).catch(() => []);
  const s = (ms) => (ms / 1000).toFixed(1);
  const inside = kept.filter((at) => at > pressed && at < ended);
  console.log(`  --    pressed ${late ? "8 s after its parts were all here" : "at once"}, at ${s(pressed)} s; ended at ${s(ended)} s;`
    + ` the studio kept the model by its name ${kept.length ? `at ${kept.map(s).join(", ")} s` : "not yet"}`
    + `${inside.length ? ", while the booklet was drawn" : ""}`);
  if (went === "changed") fail("the studio stopped the booklet, saying the model changed, and nobody changed it");
}

/// "changed" when the studio stopped the booklet because the model changed.
const stoppedOf = async (page) => /model changed/.test((await page.evaluate(() => window.brickworksState?.said || "").catch(() => "")));

async function viaPanel(page, label) {
  const downloaded = page.waitForEvent("download", { timeout: 300000 });
  await clickStill(page, "booklet_pdf", { seconds: 60 });
  pass("the Booklet's panel's Save as PDF, pressed");
  const got = await Promise.race([downloaded.then((d) => ({ d })).catch((e) => ({ e })), (async () => {
    for (let n = 0; n < 300; n++) {
      await page.waitForTimeout(1000);
      if (await stoppedOf(page)) return { changed: true };
    }
    return { e: new Error("nothing in 300 s") };
  })()]);
  if (got.changed) return "changed";
  if (got.e) return fail(`...which downloads nothing (${String(got.e).split("\n")[0].slice(0, 120)})`);
  // Whole: the cart's every step, as the booklet of it all lays them out.
  await pdfDownloaded(got.d, label, PAGES);
  return "done";
}

async function viaTab(context, page, label) {
  await page.evaluate(() => { window.brickworksBookletTab = true; });
  const opened = context.waitForEvent("page", { timeout: 60000 }).catch(() => null);
  // A phone's Booklet is a tile of More, its commands rows under it: More's
  // map names, for each command, the tile it is under (Print instructions…
  // is the Booklet's).
  {
    await clickStill(page, "phone_more", { seconds: 60, after: 1500 });
    let map = {};
    for (let n = 0; n < 40 && !map.instructions; n++) {
      map = ((await askApp(page, "Phone").catch(() => null)) || {}).phone?.more_map || {};
      if (!map.instructions) await page.waitForTimeout(250);
    }
    if (!map.instructions) throw new Error(`More names no tile for Print instructions…: ${JSON.stringify(Object.keys(map))}`);
    await clickStill(page, `phone_tile_${map.instructions}`, { seconds: 30, after: 1500 });
    await page.screenshot({ path: path.join(out, `${label}-booklet-rows.png`) });
    const rows = Object.keys(await page.evaluate(() => window.brickworksControls || {})).filter((name) => name.startsWith("phone_row_"));
    console.log(`  --    Booklet's rows: ${rows.join(", ")}`);
    await clickStill(page, "phone_row_instructions", { seconds: 30, act: (at) => page.touchscreen.tap(at.x, at.y) });
    pass("More › Booklet › Print instructions…, tapped");
  }
  const tab = await opened.catch(() => null);
  check(Boolean(tab), "the booklet opens in its own tab");
  if (!tab) return (await stoppedOf(page)) ? "changed" : "none";
  await tab.evaluate(() => { window.print = () => {}; }).catch(() => {});
  let pages = 0;
  let closed = false;
  for (let n = 0; n < 300; n++) {
    if (tab.isClosed()) { closed = true; break; }
    const now = await tab.evaluate(() => ({ done: document.readyState === "complete", pages: document.querySelectorAll("section.page").length }))
      .catch(() => ({ done: false, pages: 0 }));
    pages = now.pages;
    if (now.done && pages > 0) break;
    await page.waitForTimeout(1000);
  }
  if (closed || tab.isClosed()) return (await stoppedOf(page)) ? "changed" : fail("the booklet's tab closed before it was whole");
  check(pages === PAGES, `...whole, ${pages} pages`);
  await tab.screenshot({ path: path.join(out, `${label}-booklet-tab.png`) }).catch(() => {});
  const downloaded = page.waitForEvent("download", { timeout: 300000 });
  await tab.click("#save-pdf");
  pass("its Save as PDF, pressed");
  try {
    await pdfDownloaded(await downloaded, label, pages);
  } catch (error) {
    fail(`...which downloads nothing (${String(error).split("\n")[0].slice(0, 120)})`);
  }
  await tab.close().catch(() => {});
  return "done";
}

/// /instructions-maker's example on the page: shown, flipped, its PDF saved,
/// and the way into the studio with no file.
async function onPage(page, phone, label, theme) {
  await page.click("[data-example-show]");
  await page.waitForFunction(() => (window.brickworksExample?.drawn || []).includes(1), null, { timeout: 30000 }).catch(() => {});
  await page.waitForTimeout(800);
  const shown = await page.evaluate(() => {
    const box = document.querySelector("[data-example]").getBoundingClientRect();
    const instead = document.querySelector("[data-example-instead]");
    return { state: window.brickworksExample, top: box.top, bottom: box.bottom, height: innerHeight,
      instead: instead ? instead.hidden : true, wide: document.documentElement.scrollWidth > innerWidth + 1 };
  });
  check(shown.state.shown && shown.state.drawn.includes(1) && shown.instead,
    `See it with an example: the booklet's first page drawn in the picture's place (${shown.state.pages} pages)`);
  check(shown.top < shown.height && shown.bottom > 0 && shown.top > -40, `...in view (its top at ${Math.round(shown.top)} of ${shown.height})`);
  check(!shown.wide, "...and nothing wider than the screen");
  await page.screenshot({ path: path.join(out, `${label}-example.png`) });
  if (theme !== "light") return;
  // Every page, as a reader turns them: a swipe on a phone, the arrow key at
  // a desk, then Next.
  const box = await page.locator(".example-page").boundingBox();
  if (phone) {
    await page.mouse.move(box.x + box.width * 0.8, box.y + box.height / 2);
    await page.mouse.down();
    await page.mouse.move(box.x + box.width * 0.2, box.y + box.height / 2, { steps: 6 });
    await page.mouse.up();
  } else {
    await page.focus("[data-example-next]");
    await page.keyboard.press("ArrowRight");
  }
  const second = await page.evaluate(() => window.brickworksExample.page);
  check(second === 2, `${phone ? "a swipe" : "the arrow key"} turns to page 2 (${second})`);
  for (let n = 3; n <= PAGES; n++) {
    await page.click("[data-example-next]");
    await page.waitForFunction((at) => window.brickworksExample.drawn.includes(at), n, { timeout: 15000 }).catch(() => {});
  }
  const last = await page.evaluate(() => ({ ...window.brickworksExample, next: document.querySelector("[data-example-next]").disabled,
    said: document.querySelector("[data-example-n]").textContent, alt: document.querySelector("[data-example-page]").alt }));
  check(last.page === PAGES && last.drawn.length === PAGES && !last.errors.length && last.next,
    `Next turns to the last page, every page drawn (${last.drawn.sort((a, b) => a - b).join(",")}), Next then off: "${last.said}", "${last.alt}"`);
  await page.screenshot({ path: path.join(out, `${label}-example-last.png`) });
  await page.click("[data-example-back]");
  check((await page.evaluate(() => window.brickworksExample.page)) === PAGES - 1, "Back turns a page back");
  // Save the PDF: the booklet's PDF, the site's bytes, read by poppler.
  const downloaded = page.waitForEvent("download", { timeout: 60000 });
  await page.click("[data-example-pdf]");
  try {
    const download = await downloaded;
    const file = path.join(out, `${label}-example.pdf`);
    await download.saveAs(file);
    const bytes = readFileSync(file);
    const served = Buffer.from(await (await fetch(`${site}/example/ice-cream-cart-instructions.pdf`)).arrayBuffer());
    const read = pdfRead(file, path.join(out, `${label}-pdf-1`));
    check(bytes.equals(served) && bytes.subarray(0, 5).toString() === "%PDF-" && read.pages === PAGES && read.drawn,
      `Save the PDF downloads ${download.suggestedFilename()}, ${bytes.length} bytes (the site's), ${read.pages} pages by poppler, its first drawn`);
  } catch (error) {
    fail(`Save the PDF downloads nothing (${String(error).split("\n")[0].slice(0, 120)})`);
  }
  const acts = await actsOf(page);
  check(acts.acts.includes("maker.instructions_example") && acts.acts.includes("maker.instructions_pdf"),
    `the page says its acts: ${acts.acts.join(", ")}`);
  // No model yet: into the studio, the act carried on with the tab.
  await page.route("**/app", (route) => route.fulfill({ status: 200, contentType: "text/html", body: "<!doctype html><title>studio</title>" }));
  await Promise.all([page.waitForURL(/\/app$/, { timeout: 30000 }), page.click("[data-to-studio]")]);
  const carried = await actsOf(page);
  check(carried.carried === "maker.instructions_studio", `"Build one in the studio" goes to /app, carrying ${carried.carried}`);
  await page.unroute("**/app");
}

const browser = await launch({ signedOut: true });
try {
  for (const [width, tall] of sizes) {
    const phone = width < 600;
    const view = { width, height: tall || (phone ? 844 : 900) };
    for (const one of CASES.filter((c) => !args.pages || String(args.pages).split(",").includes(c.page))) {
      for (const theme of themes) {
        const label = `${one.page}-${width}-${theme}`;
        console.log(`${one.page} at ${width}, ${theme}: the example`);
        const context = await browser.newContext({ viewport: view, deviceScaleFactor: 1, isMobile: phone, hasTouch: phone, colorScheme: theme });
        const page = await context.newPage();
        const said = [];
        const errors = [];
        page.on("console", (message) => said.push(message.text()));
        page.on("pageerror", (error) => errors.push(String(error).slice(0, 200)));
        try {
          await page.goto(`${site}/${one.page}`, { waitUntil: "load" });
          const first = await page.evaluate(() => {
            const button = document.querySelector("[data-example-show], [data-open-example]");
            const at = button?.getBoundingClientRect();
            return { webdriver: navigator.webdriver, bottom: at ? at.bottom : 1e9, height: innerHeight,
              wide: document.documentElement.scrollWidth > innerWidth + 1, accept: document.querySelector("[data-open-input]")?.getAttribute("accept") };
          });
          check(first.webdriver === false, "a person's browser");
          check(first.bottom <= first.height, `See it with an example on the first screen (its foot at ${Math.round(first.bottom)} of ${first.height})`);
          check(!first.wide, "nothing wider than the screen");
          // A touch screen's chooser is asked for any file where the page
          // takes models (iOS greyed out a .io); pictures keep their kinds.
          if (one.tool !== "mosaic") check(phone ? first.accept === null : Boolean(first.accept), `the chooser ${phone ? "asks for any file" : `asks for ${first.accept}`}`);
          else check(Boolean(first.accept), `the mosaic's chooser asks for pictures (${first.accept})`);
          await page.screenshot({ path: path.join(out, `${label}-page.png`) });
          if (one.onPage) {
            await onPage(page, phone, label, theme);
          } else if (theme === "light") {
            // The example handed to the studio's tool as a chosen file is.
            const going = page.waitForRequest((request) => request.isNavigationRequest() && /\/app\?/.test(request.url()), { timeout: 30000 });
            await page.click("[data-open-example]");
            const to = (await going).url();
            check(/[?&]handed=[A-Za-z0-9]{8,40}/.test(to) && (!one.tool || to.includes(`for=${one.tool}`)),
              `See it with an example: the page goes on to the studio, ${to.replace(site, "")}`);
            await inStudio(page);
            const carried = await actsOf(page);
            check(carried.carried === `maker.${one.stem}_example`, `...carrying the act ${carried.carried}`);
            const shown = await studioShows(page, one, phone, said);
            check(shown.ok, `the studio opens ${one.example}${one.tool ? ` in its ${one.tool}` : ""}: ${shown.s?.bricks} parts, handed ${JSON.stringify(shown.s?.handed || {}).slice(0, 160)}`);
            await page.screenshot({ path: path.join(out, `${label}-studio.png`) });
          }
          check(!errors.length, `no script errors${errors.length ? `: ${errors.join(" | ")}` : ""}`);
        } catch (error) {
          fail(`${label}: ${String(error).split("\n")[0].slice(0, 300)}`);
          await page.screenshot({ path: path.join(out, `${label}-failed.png`) }).catch(() => {});
        }
        await context.close();
      }
      if (!one.onPage) continue;
      // With a file: chosen as a finger chooses it, opened, its booklet's PDF,
      // [rounds] times, each a new visitor's.
      for (let round = 1; round <= rounds + late; round++) {
      const label = `${one.page}-${width}-file${rounds + late > 1 ? `-${round}` : ""}`;
      console.log(`${one.page} at ${width}: a file chosen${rounds + late > 1 ? ` (${round} of ${rounds + late})` : ""}`);
      const context = await browser.newContext({ viewport: view, deviceScaleFactor: 1, isMobile: phone, hasTouch: phone, colorScheme: "light" });
      await context.addInitScript(() => {
        window.flowKept = [];
        addEventListener("brickworks:kept", () => window.flowKept.push(Math.round(performance.now())));
      });
      const page = await context.newPage();
      const said = [];
      page.on("console", (message) => said.push(message.text()));
      try {
        await page.goto(`${site}/${one.page}`, { waitUntil: "load" });
        const going = page.waitForRequest((request) => request.isNavigationRequest() && /\/app\?/.test(request.url()), { timeout: 30000 });
        const [chooser] = await Promise.all([page.waitForEvent("filechooser"),
          phone ? page.tap("[data-open-pick]") : page.click("[data-open-pick]")]);
        await chooser.setFiles({ name: "ice-cream-cart.mpd", mimeType: "application/octet-stream",
          buffer: readFileSync(path.join(root, "web/example/ice-cream-cart.mpd")) });
        const to = (await going).url();
        check(/[?&]handed=[A-Za-z0-9]{8,40}&for=steps/.test(to), `chosen: the page goes on to the studio, ${to.replace(site, "")}`);
        await inStudio(page);
        const carried = await actsOf(page);
        check(carried.carried === "maker.instructions_file", `...carrying the act ${carried.carried}`);
        const shown = await studioShows(page, { ...one, tab: "ice-cream-cart" }, phone, said, true);
        check(shown.ok, `the studio opens it, ${shown.s?.bricks} parts${shown.s?.awaited ? ` (${shown.s.awaited} on their way)` : ""}, `
          + `${phone ? "the timeline alone, playing, its Booklet in More" : "its booklet beside it, the timeline under it"}`
          + ` (handed ${JSON.stringify(shown.s?.handed || {}).slice(0, 160)})`);
        await page.screenshot({ path: path.join(out, `${label}-${phone ? "timeline" : "studio"}.png`) });
        if (shown.ok) await bookletPdf(context, page, phone, label, round > rounds);
        const acts = await actsOf(page);
        check(acts.acts.includes("studio.booklet_made") && acts.acts.includes("studio.booklet_pdf"),
          `the studio says its acts: ${acts.acts.join(", ")}`);
      } catch (error) {
        fail(`${label}: ${String(error).split("\n")[0].slice(0, 300)}`);
        await page.screenshot({ path: path.join(out, `${label}-failed.png`) }).catch(() => {});
      }
      writeFileSync(path.join(out, `${label}-console.txt`), said.join("\n") + "\n");
      await context.close();
      }
    }
  }
} finally {
  await browser.close();
}
writeFileSync(path.join(out, "result.txt"), failures ? `FAIL ${failures}\n` : "PASS\n");
console.log(failures ? `makerpages_flow: ${failures} FAIL` : "makerpages_flow: every check passed");
process.exit(failures ? 1 : 0);
