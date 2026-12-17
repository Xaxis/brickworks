// Open your own file from a page of the site, as a person does (filepages,
// 2026-12-16): /open-io, /open-lxf, /open-ldraw and /linux, web/open-file.js
// handing the file to the studio (src/boot/shell.html ?handed=,
// TabSession.handed_file, Main._open_given).
//
//   python3 tools/site.py SITE
//   python3 tools/web/serve.py build/web PORT --parts assets/generated/parts --delay 0 --site SITE --compressed
//   node tools/web/open_file_flow.mjs --url=http://127.0.0.1:PORT --out=DIR [--sizes=1440,390] [--pages=open-io,linux] [--pictures]
//
// A person's browser (navigator.webdriver false), signed out, a new visitor
// each time. For each page, at each size: its first screen has the answer
// and the drop zone; a real file of the repository's tests is dropped on it
// (a drop event carrying the file, as a file manager's drag gives one), or
// on a phone chosen with Choose a file (its file chooser); the
// page goes on to the studio, which opens it in a tab named after it with
// its parts, nothing left to fetch, no account asked for, and says so
// ("opened <path>: N parts", Main._open_given); the handed file is gone from
// the address and the store; a reload never opens the file a second time. And a file that is no model, dropped, is refused in words,
// and the page stays. Pictures of each page and each studio in DIR; with
// --pictures the 1440 studio of each is written as the page's own picture,
// web/img/open-<page>-{1200,640}.webp, cut to 16:10.
import { caughtUpPicture, launch } from "./browser.mjs";
import { execFileSync } from "node:child_process";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import path from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
if (!args.url) {
  console.error("open_file_flow: --url=<the site with the studio at /app> [--out=DIR] [--sizes=1440,390] [--pictures]");
  process.exit(2);
}
const site = String(args.url).replace(/\/+$/, "");
const out = path.resolve(String(args.out || "shots/open_file"));
const root = path.resolve(path.dirname(new URL(import.meta.url).pathname), "../..");
const sizes = String(args.sizes || "1440,390").split(",").map(Number);
mkdirSync(out, { recursive: true });

/// Each page, the real file dropped on it, and the tab it opens in.
const CASES = [
  { page: "open-io", file: "tests/fixtures/studio/bay_2025.io", tab: "bay_2025", picture: "open-io" },
  { page: "open-lxf", file: "src/dev/fixtures/49311_test.lxf", tab: "49311_test", picture: "open-lxf" },
  { page: "open-ldraw", file: "src/dev/fixtures/telescope.mpd", tab: "telescope", picture: "open-ldraw" },
  { page: "linux", file: "models/car.ldr", tab: "car", picture: "open-linux" },
];
// --files=PAGE=FILE,...: another file dropped on a page, its tab its name.
// The pages' own pictures are of the house's models saved in each page's
// format (tools/site/open_files/: corner_shop.io by StudioIo.pack,
// station.lxf by tools/site/ldraw_to_lxf.py, castle.mpd, barn_owl.ldr):
//   --files=open-io=tools/site/open_files/corner_shop.io,open-lxf=tools/site/open_files/station.lxf,
//     open-ldraw=tools/site/open_files/castle.mpd,linux=tools/site/open_files/barn_owl.ldr
//     --sizes=1440 --pictures --zoom=2 --quick
// --zoom=N turns the wheel N notches in over the view's middle before the
// picture; --quick leaves out the reload and the refusal.
for (const given of String(args.files || "").split(",").filter(Boolean)) {
  const [page, file] = given.split("=");
  const one = CASES.find((c) => c.page === page);
  if (one) Object.assign(one, { file, tab: path.basename(file).replace(/\.[^.]+$/, "") });
}
const STUDIO_MS = 6 * 60 * 1000;
/// A studio's picture cut to the page's 16:10 from the middle and made a WebP.
const PICTURE = `
import sys
from PIL import Image
src, dst, w, h = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
im = Image.open(src).convert("RGB")
r = w / h
W, H = im.size
if W / H > r:
    nw = round(H * r); im = im.crop(((W - nw) // 2, 0, (W - nw) // 2 + nw, H))
else:
    nh = round(W / r); im = im.crop((0, (H - nh) // 2, W, (H - nh) // 2 + nh))
im.resize((w, h), Image.LANCZOS).save(dst, "WEBP", quality=82, method=6)
`;

let failures = 0;
const results = [];
const pass = (what) => console.log(`  ok    ${what}`);
const fail = (what) => { failures += 1; console.log(`  FAIL  ${what}`); };

const browser = await launch({ signedOut: true });
try {
  for (const width of sizes) {
    const phone = width < 600;
    const view = phone ? { width, height: 844 } : { width, height: 900 };
    for (const one of CASES.filter((c) => !args.pages || String(args.pages).split(",").includes(c.page))) {
      console.log(`${one.page} at ${width}: ${path.basename(one.file)}`);
      // The site's and the studio's light theme (System, on a light computer).
      const context = await browser.newContext({ viewport: view, deviceScaleFactor: 1, isMobile: phone, hasTouch: phone,
        colorScheme: "light" });
      const page = await context.newPage();
      const said = [];
      page.on("console", (message) => { said.push(message.text()); });
      try {
        await page.goto(`${site}/${one.page}`, { waitUntil: "load" });
        await page.waitForSelector("[data-open-file]", { timeout: 30000 });
        const first = await page.evaluate(() => {
          const zone = document.querySelector("[data-open-file]").getBoundingClientRect();
          const h1 = document.querySelector("h1").getBoundingClientRect();
          return { webdriver: navigator.webdriver, h1: h1.bottom, zone: zone.top, height: innerHeight,
            title: document.title, wide: document.documentElement.scrollWidth > innerWidth + 1 };
        });
        if (first.webdriver === false) pass("a person's browser: navigator.webdriver is false");
        else fail(`navigator.webdriver is ${first.webdriver}`);
        if (first.h1 < first.height && first.zone < first.height) pass(`the answer and the drop zone on the first screen (zone at ${Math.round(first.zone)} of ${first.height})`);
        else fail(`the drop zone starts at ${Math.round(first.zone)}, under the first screen of ${first.height}`);
        if (!first.wide) pass("nothing wider than the screen");
        else fail("the page is wider than the screen");
        await page.screenshot({ path: path.join(out, `${one.page}-${width}-page.png`) });

        const bytes = readFileSync(path.join(root, one.file)).toString("base64");
        const name = path.basename(one.file);
        let dropped = Date.now();
        // The address the page went to, as it asked for it: the studio's
        // loader takes the handed file out of it once the engine starts.
        const going = page.waitForRequest((request) => request.isNavigationRequest() && /\/app\?/.test(request.url()), { timeout: 30000 });
        if (phone) {
          // A phone has no file to drag: Choose a file, as a finger does.
          const [chooser] = await Promise.all([page.waitForEvent("filechooser"), page.tap("[data-open-pick]")]);
          dropped = Date.now();
          await chooser.setFiles({ name, mimeType: "application/octet-stream", buffer: Buffer.from(bytes, "base64") });
        } else {
          const carried = await page.evaluateHandle(([named, b64]) => {
            const data = new DataTransfer();
            data.items.add(new File([Uint8Array.from(atob(b64), (c) => c.charCodeAt(0))], named));
            return data;
          }, [name, bytes]);
          await page.dispatchEvent("[data-open-file]", "dragenter", { dataTransfer: carried });
          const lit = await page.evaluate(() => document.querySelector("[data-open-file]").classList.contains("over"));
          if (lit) pass("held over the page, the drop zone lights");
          else fail("the drop zone did not light with a file held over the page");
          await page.dispatchEvent("[data-open-file]", "drop", { dataTransfer: carried });
        }
        const handedUrl = (await going).url();
        if (/[?&]handed=[A-Za-z0-9]{8,40}/.test(handedUrl)) pass(`${phone ? "chosen" : "dropped"}: the page goes on to the studio, ${handedUrl.replace(site, "")}`);
        else fail(`the studio's address carries no handed file: ${handedUrl}`);

        // The studio up, the file open in its own tab with its parts, none
        // still on their way.
        let state = null;
        const until = Date.now() + STUDIO_MS;
        for (;;) {
          state = await page.evaluate(() => ({ s: window.brickworksState || null, handed: window.brickworksHanded || null,
            search: location.search })).catch(() => null);
          const titles = state?.s?.tabs?.titles || [];
          if (state?.s && state.s.bricks > 0 && state.s.awaited === 0 && titles.includes(one.tab)) break;
          if (Date.now() > until || said.some((line) => /^could not open \/handed\//.test(line))) break;
          await page.waitForTimeout(1000);
        }
        const opened = said.find((line) => /^opened \/handed\//.test(line)) || "";
        const titles = state?.s?.tabs?.titles || [];
        const active = titles[state?.s?.tabs?.shown] || "";
        const seconds = Math.round((Date.now() - dropped) / 1000);
        if (active === one.tab && state.s.bricks > 0) pass(`opened in the studio in ${seconds} s: the tab "${active}" with ${state.s.bricks} parts, ${state.s.awaited} still to come`);
        else fail(`after ${seconds} s the studio shows tabs ${JSON.stringify(titles)} (active ${JSON.stringify(active)}), ${state?.s?.bricks} parts`);
        if (opened) pass(`the studio says: ${opened}`);
        else fail("the studio never said it opened the handed file");
        const handed = state?.handed || {};
        if (handed.written > 0 && !handed.failed && handed.size > 0) pass(`the loader put ${handed.size} bytes in place before the engine started`);
        else fail(`the loader's hand-over: ${JSON.stringify({ ...handed, bytes: undefined })}`);
        if (!/handed=/.test(state?.search || "")) pass("the handed file is gone from the address");
        else fail(`the address still carries it: ${state?.search}`);
        const shot = path.join(out, `${one.page}-${width}-studio.png`);
        // Closer, for a page's picture: the wheel over the view's middle,
        // between the parts' column and the inspector.
        for (let notch = 0; notch < Number(args.zoom || 0) && !phone; notch += 1) {
          await page.mouse.move(Math.round(width * 0.49), Math.round(view.height * 0.54));
          await page.mouse.wheel(0, -120);
          await page.waitForTimeout(400);
        }
        // The pointer off the model, so no part is outlined as hovered.
        if (args.zoom && !phone) await page.mouse.move(Math.round(width * 0.4), view.height - 6);
        // Once the drawing has caught up with the state the app told: drawn
        // in software, a picture taken at once was the empty plate from
        // before the open (filepages' first .io picture).
        await caughtUpPicture(page, { path: shot });
        const stored = await page.evaluate(() => new Promise((resolve) => {
          const opening = indexedDB.open("brickworks-handed", 1);
          opening.onupgradeneeded = () => opening.result.createObjectStore("files");
          opening.onsuccess = () => {
            const asked = opening.result.transaction("files").objectStore("files").count();
            asked.onsuccess = () => { opening.result.close(); resolve(asked.result); };
            asked.onerror = () => resolve(-1);
          };
          opening.onerror = () => resolve(-1);
        }));
        if (stored === 0) pass("the store keeps nothing once the studio has it");
        else fail(`the store still keeps ${stored}`);

        // A reload, once the studio has kept the work as it keeps any
        // (ModelStore.AUTOSAVE_DELAY_MS, then the browser's store): the tab
        // back, the file not opened again.
        // Only for a file that opened: nothing to bring back otherwise.
        if (active === one.tab && !args.quick) {
          await page.waitForTimeout(8000);
          const before = titles.filter((t) => t === one.tab).length;
          said.push("-- reloaded --");
          const mark = said.length;
          await page.reload({ waitUntil: "load" });
          // The studio up again and settled (its state told three times
          // running with nothing on its way).
          let back = null;
          let settled = 0;
          const again = Date.now() + STUDIO_MS;
          for (;;) {
            back = await page.evaluate(() => window.brickworksState || null).catch(() => null);
            settled = back && back.tabs?.titles && back.awaited === 0 ? settled + 1 : 0;
            if (settled >= 3 || Date.now() > again) break;
            await page.waitForTimeout(1000);
          }
          const backTitles = back?.tabs?.titles || [];
          const twice = said.slice(mark).some((line) => /^opened \/handed\//.test(line));
          const tabs = backTitles.filter((t) => t === one.tab).length;
          // Never the file a second time. Whether its tab is back is the
          // studio's own keeping: a model opened and not changed since is
          // not written to the tab's work (ModelStore.tick hears no change),
          // as with File › Open; one changed since, a part arriving late
          // among them, is.
          if (!twice && tabs <= before) pass(`reloaded: the file not opened a second time; the studio brought back ${JSON.stringify(backTitles)}`);
          else fail(`reloaded: the file opened again (${JSON.stringify(backTitles)})`);
        }
        results.push({ page: one.page, width, file: name, seconds, tab: active, parts: state?.s?.bricks, said: opened, picture: shot });

        if (args.pictures && !phone && active === one.tab) {
          for (const [w, h] of [[1200, 750], [640, 400]]) {
            const to = path.join(root, "web/img", `${one.picture}-${w}.webp`);
            execFileSync("python3", ["-c", PICTURE, shot, to, String(w), String(h)]);
            pass(`picture written: web/img/${path.basename(to)}`);
          }
        }
      } catch (trouble) {
        fail(`${one.page} at ${width}: ${String(trouble?.message || trouble).split("\n")[0]}`);
        await page.screenshot({ path: path.join(out, `${one.page}-${width}-trouble.png`) }).catch(() => {});
      } finally {
        writeFileSync(path.join(out, `${one.page}-${width}-console.txt`), said.join("\n"));
        await context.close().catch(() => {});
      }
    }
  }

  // A file that is no model, dropped: refused in words, the page kept.
  if (!args.quick) await refusal();
} finally {
  await browser.close();
}

async function refusal() {
  console.log("a picture dropped on /open-io");
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  const page = await context.newPage();
  await page.goto(`${site}/open-io`, { waitUntil: "load" });
  await page.waitForSelector("[data-open-file]");
  const carried = await page.evaluateHandle(() => {
    const data = new DataTransfer();
    data.items.add(new File([new Uint8Array([137, 80, 78, 71])], "holiday.png", { type: "image/png" }));
    return data;
  });
  await page.dispatchEvent("[data-open-file]", "drop", { dataTransfer: carried });
  await page.waitForTimeout(800);
  const refused = await page.evaluate(() => ({ said: document.querySelector("[data-open-said]").textContent,
    shown: !document.querySelector("[data-open-said]").hidden, at: location.pathname, state: window.brickworksOpenFile.state }));
  if (refused.shown && /holiday\.png is not a model file/.test(refused.said) && refused.at === "/open-io" && refused.state === "refused") {
    pass(`refused in words, the page kept: "${refused.said}"`);
  } else {
    fail(`a picture dropped: ${JSON.stringify(refused)}`);
  }
  await page.screenshot({ path: path.join(out, "open-io-1440-refused.png") });
  await context.close();
}

writeFileSync(path.join(out, "results.json"), JSON.stringify(results, null, 1));
console.log(failures ? `open_file: ${failures} FAIL` : `open_file: every page opened its file in the studio (${results.length} drops)`);
process.exit(failures ? 1 : 0);
