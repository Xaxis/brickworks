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
import { askApp, caughtUpPicture, clickStill, launch } from "./browser.mjs";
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
// --sizes=1440,390,360x640: a width (a phone's 844 tall, a desk's 900), or
// width x height.
const sizes = String(args.sizes || "1440,390").split(",").map((size) => size.split("x").map(Number));
mkdirSync(out, { recursive: true });

/// Each page, the real file dropped on it, and the tab it opens in; for a
/// page of one of the studio's tools (searchpages, 2026-12-17), the tool too
/// (data-open-for, Main._open_handed): a picture in the mosaic's panel, a 3D
/// model in Brickify's, a model with its booklet or its parts list.
const CASES = [
  { page: "open-io", file: "tests/fixtures/studio/bay_2025.io", tab: "bay_2025", picture: "open-io" },
  { page: "open-lxf", file: "src/dev/fixtures/49311_test.lxf", tab: "49311_test", picture: "open-lxf" },
  { page: "open-ldraw", file: "src/dev/fixtures/telescope.mpd", tab: "telescope", picture: "open-ldraw" },
  { page: "linux", file: "models/car.ldr", tab: "car", picture: "open-linux" },
  // The house's fox, as Brickworks drew it (a docs fixture). Its picture is
  // the panel's (before: the mosaic laid out, and what it comes to), cut to
  // the panel's head at 1440 x 900 (crop: x, y, w, h), then Build it pressed
  // (--result).
  { page: "mosaic-maker", file: "tests/fixtures/docs/show-fox-720.webp", tool: "mosaic", picture: "mosaic-maker",
    go: "mosaic_build", before: true, crop: [290, 92, 850, 531] },
  // The glTF sample fox's triangles (CC0 model), as Brickify's bench reads it.
  { page: "3d-to-bricks", file: "tests/fixtures/brickify/fox.obj", tool: "brickify", picture: "3d-to-bricks",
    go: "brickify_go", crop: [288, 30, 1152, 720] },
  // For its picture (--pictures), the timeline slid a third of the way in,
  // past the shop's lone first parts, and its page drawn whole.
  { page: "instructions-maker", file: "tools/site/open_files/corner_shop.io", tab: "corner_shop", tool: "steps",
    picture: "instructions-maker", ahead: 0.35 },
  // Its picture once the rows' part pictures are in (settle, ms), cut to the
  // list's head.
  { page: "parts-list", file: "tools/site/open_files/station.lxf", tab: "station", tool: "parts", picture: "parts-list",
    crop: [288, 100, 864, 540], settle: 10000 },
];
/// What each page refuses, dropped on it: a file its tool does not read.
const REFUSALS = [
  { page: "open-io", name: "holiday.png", words: /holiday\.png is not a model file/ },
  { page: "mosaic-maker", name: "house.io", words: /house\.io is not a picture the studio reads/ },
  { page: "3d-to-bricks", name: "holiday.png", words: /holiday\.png is not a 3D model Brickify reads/ },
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
if len(sys.argv) > 5:
    x, y, cw, ch = (int(v) for v in sys.argv[5].split(","))
    im = im.crop((x, y, x + cw, y + ch))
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

// A guest's model is real work: kept in this browser by its own name at the
// first pause (KeepByName, free_name on a clash) and asked once (KeepAsk;
// uxaudit15 #3: Brickify's 250-part fox and a dropped model were never kept
// nor asked). Within 60 s of [after], on a site that has accounts (a site with
// none has no one to ask): the ask stands, the browser's storage holds
// models/<tab>.ldr with every part on the plate, and the tab's dot goes once
// it is kept. Each said with what was read.
async function keptAndAsked(page, phone, label, after) {
  const who = await page.evaluate(() => window.brickworksAccount || null).catch(() => null);
  if (who?.state !== "signed_out") {
    console.log(`  --    no keep looked for: the account is ${who?.state || "unknown"} here`);
    return;
  }
  const ask = phone ? "phone_keep_ask" : "keep_ask";
  const read = () => page.evaluate((name) => {
    const s = window.brickworksState || {};
    const t = s.tabs || {};
    const at = Number.isInteger(t.shown) ? t.shown : 0;
    return { asked: Boolean((window.brickworksControls || {})[name]), bricks: s.bricks, title: (t.titles || [])[at],
      titles: t.titles, dirty: (t.dirty || [])[at], dirtyAll: t.dirty };
  }, ask).catch(() => ({}));
  let now = await read();
  for (const until = Date.now() + 60000; !(now.asked && now.dirty === false) && Date.now() < until;) {
    await page.waitForTimeout(1000);
    now = await read();
  }
  // The browser's storage: user:// is IndexedDB /userfs, store FILE_DATA, each
  // file's contents an Int8Array (gdscript-traps, "Godot web files"); a write
  // lands there a few seconds after the file closes.
  const file = async () => page.evaluate((title) => new Promise((resolve) => {
    const opening = indexedDB.open("/userfs");
    opening.onerror = () => resolve({ error: "no /userfs" });
    opening.onsuccess = () => {
      const db = opening.result;
      const keys = db.transaction("FILE_DATA").objectStore("FILE_DATA").getAllKeys();
      keys.onsuccess = () => {
        const models = keys.result.map(String).filter((k) => /\/models\/[^/]+\.ldr$/.test(k));
        const key = models.find((k) => k.endsWith(`/models/${title}.ldr`));
        if (!key) { db.close(); resolve({ models: models.map((k) => k.split("/").pop()) }); return; }
        const got = db.transaction("FILE_DATA").objectStore("FILE_DATA").get(key);
        got.onsuccess = () => {
          const c = got.result && got.result.contents;
          const bytes = ArrayBuffer.isView(c) ? new Uint8Array(c.buffer, c.byteOffset, c.byteLength) : new Uint8Array(0);
          const text = new TextDecoder().decode(bytes);
          const lines = text.split("\n");
          db.close();
          resolve({ key, models: models.map((k) => k.split("/").pop()), first: lines[0],
            title: (lines.find((l) => /^0 !BRICKWORKS TITLE /.test(l)) || "").replace(/^0 !BRICKWORKS TITLE /, ""),
            parts: lines.filter((l) => /^\s*1\s/.test(l) && /\.dat\s*$/i.test(l.trim())).length,
            refs: lines.filter((l) => /^\s*1\s/.test(l)).length });
        };
      };
    };
  }), now.title);
  let kept = await file();
  for (let n = 0; n < 10 && !(kept.parts > 0 && kept.parts >= now.bricks); n++) {
    await page.waitForTimeout(1000);
    kept = await file();
  }
  console.log(`        ${label}: tabs ${JSON.stringify(now.titles)} dirty ${JSON.stringify(now.dirtyAll)}; storage ${JSON.stringify(kept)}`);
  if (now.asked) pass(`within a minute of ${after}, the keep ask stands (${ask})`);
  else fail(`60 s after ${after}, no keep ask (${ask}) among the controls`);
  if (kept.key && kept.parts >= now.bricks && now.bricks > 0) {
    pass(`kept in this browser by its own name: ${kept.key.split("/").pop()}, ${kept.parts} parts as on the plate (${now.bricks})`);
  } else fail(`not kept by its name "${now.title}": ${JSON.stringify(kept)} (${now.bricks} on the plate)`);
  if (now.dirty === false) pass(`its tab "${now.title}" has no unsaved dot after the keep`);
  else fail(`its tab "${now.title}" still has the unsaved dot (dirty ${JSON.stringify(now.dirtyAll)})`);
  await page.screenshot({ path: path.join(out, `${label}-keep-ask.png`) }).catch(() => {});
}

const browser = await launch({ signedOut: true });
try {
  for (const [width, tall] of sizes) {
    const phone = width < 600;
    const view = { width, height: tall || (phone ? 844 : 900) };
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
        if (/[?&]handed=[A-Za-z0-9]{8,40}/.test(handedUrl) && (!one.tool || handedUrl.includes(`for=${one.tool}`))) {
          pass(`${phone ? "chosen" : "dropped"}: the page goes on to the studio, ${handedUrl.replace(site, "")}`);
        } else fail(`the studio's address carries no handed file${one.tool ? ` for ${one.tool}` : ""}: ${handedUrl}`);

        // The studio up, the file open in its own tab with its parts, none
        // still on their way; or in its tool, the tool's panel showing it.
        let state = null;
        const until = Date.now() + STUDIO_MS;
        const shown = (s) => {
          const handed = s?.handed || {};
          const tabbed = !one.tab || ((s?.tabs?.titles || [])[s?.tabs?.shown] === one.tab && s.bricks > 0 && s.awaited === 0);
          if (!one.tool) return tabbed;
          if (handed.for !== one.tool || !tabbed) return false;
          if (one.tool === "mosaic") return handed.open && (handed.picture || []).length === 2;
          if (one.tool === "brickify") return handed.open && Number(s.brickify_read?.triangles) > 0;
          // A phone's booklet is the timeline's More (Main.toggle_booklet),
          // opened by the person's own press: there the timeline alone.
          if (one.tool === "steps") return handed.open || (phone && handed.playing);
          return Boolean(handed.open);
        };
        for (;;) {
          state = await page.evaluate(() => ({ s: window.brickworksState || null, handed: window.brickworksHanded || null,
            search: location.search })).catch(() => null);
          if (state?.s && shown(state.s)) break;
          if (Date.now() > until || said.some((line) => /^could not (open|hand) \/handed\//.test(line))) break;
          await page.waitForTimeout(1000);
        }
        const opened = said.find((line) => /^opened \/handed\//.test(line)) || "";
        const toTool = said.find((line) => /^handed \/handed\//.test(line)) || "";
        const titles = state?.s?.tabs?.titles || [];
        const active = titles[state?.s?.tabs?.shown] || "";
        const seconds = Math.round((Date.now() - dropped) / 1000);
        const tool = state?.s?.handed || {};
        const what = !one.tool ? ""
          : one.tool === "mosaic" ? `the mosaic panel with the picture, ${(tool.picture || []).join(" x ")} px`
          : one.tool === "brickify" ? `Brickify's panel with ${state?.s?.brickify_read?.name}, ${state?.s?.brickify_read?.triangles} triangles`
          : one.tool === "steps" ? (tool.open ? "its booklet beside it" : "its timeline, a phone's steps (its Booklet is the timeline's More)")
          : `its parts list over it, ${state?.s?.counts || ""}`;
        if (state?.s && shown(state.s)) {
          pass(`opened in the studio in ${seconds} s: ${one.tab ? `the tab "${active}" with ${state.s.bricks} parts, ${state.s.awaited} still to come` : ""}`
            + `${one.tab && what ? "; " : ""}${what}`);
        } else {
          fail(`after ${seconds} s the studio shows tabs ${JSON.stringify(titles)} (active ${JSON.stringify(active)}), ${state?.s?.bricks} parts`
            + `${one.tool ? `, handed ${JSON.stringify(tool)}` : ""}`);
        }
        if (one.tab) {
          if (opened) pass(`the studio says: ${opened}`);
          else fail("the studio never said it opened the handed file");
        }
        if (one.tool) {
          if (toTool) pass(`the studio says: ${toTool}`);
          else fail(`the studio never said it handed the file to ${one.tool}: ${said.filter((l) => /handed/.test(l)).slice(-3).join(" | ")}`);
        }
        // Its result, for the page's picture: the tool's own button pressed,
        // as a person would, and the studio waited on until it is laid.
        if (one.tool === "brickify" && state?.s && shown(state.s)) await reachable(page, view, ["brickify_studs", "brickify_go"]);
        const panelShot = path.join(out, `${one.page}-${width}-panel.png`);
        if (args.result && one.go && state?.s && shown(state.s)) {
          const before = state.s.bricks;
          if (one.before) await caughtUpPicture(page, { path: panelShot });
          await clickStill(page, one.go, { seconds: 60, after: 1500 });
          const done = Date.now() + STUDIO_MS;
          let laid = null;
          for (;;) {
            laid = await page.evaluate(() => window.brickworksState || null).catch(() => null);
            const working = laid?.working?.words || laid?.working?.busy;
            const ready = one.tool === "brickify" ? Boolean(laid?.brickified) : laid?.bricks > before && laid?.awaited === 0;
            if ((ready && !working) || Date.now() > done) break;
            await page.waitForTimeout(1000);
          }
          if (one.tool === "brickify" ? laid?.brickified : laid?.bricks > before) {
            pass(`${one.go} pressed: ${one.tool === "brickify" ? laid.brickified : `${laid.bricks} parts laid; ${laid.said || laid.counts}`}`);
          } else fail(`${one.go} pressed: nothing laid (${laid?.bricks} parts, ${JSON.stringify(laid?.working || {})})`);
          await page.waitForTimeout(2000);
          await keptAndAsked(page, phone, `${one.page}-${width}`, "the result");
        } else if (args.keep && !one.tool && state?.s && shown(state.s)) {
          await keptAndAsked(page, phone, `${one.page}-${width}`, "the open");
        }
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
        // For a page's picture, the booklet a way in: its timeline's slider
        // pressed at that share of its length, as a person drags it.
        // Beside the Booklet the timeline is its row of steps, the slider
        // hidden: whichever shows.
        if (args.pictures && one.ahead && !phone && state?.s && shown(state.s)) {
          const along = { seconds: 20, after: 1500, optional: true,
            act: (at) => page.mouse.click(Math.round(at.x - at.w / 2 + at.w * one.ahead), at.y) };
          const slid = await clickStill(page, "steps_slider", along) || await clickStill(page, "steps_row", along);
          const at = await page.evaluate(() => window.brickworksState?.timeline?.at || []).catch(() => []);
          if (slid) pass(`the timeline pressed ${Math.round(one.ahead * 100)}% along: step ${at.join(" of ")}`);
          else fail("neither the timeline's slider nor its row showed beside the Booklet");
          await page.mouse.move(Math.round(width * 0.4), view.height - 6);
        }
        // A booklet's page with every step on it drawn, not its placeholder.
        if (one.tool === "steps" && !phone) {
          const drawn = Date.now() + 120000;
          for (;;) {
            const on = await page.evaluate(() => window.brickworksState?.booklet_page || {}).catch(() => ({}));
            if (((on.steps || []).length && (on.steps || []).every((n) => (on.drawn || []).includes(n)))
              || Date.now() > drawn) break;
            await page.waitForTimeout(1000);
          }
        }
        if (args.pictures && one.settle && !phone) await page.waitForTimeout(one.settle);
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
        const took = Boolean(state?.s && shown(state.s));
        if ((active === one.tab || (one.tool && took)) && !args.quick) {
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
          const twice = said.slice(mark).some((line) => /^(opened|handed) \/handed\//.test(line));
          const tabs = one.tab ? backTitles.filter((t) => t === one.tab).length : 0;
          // Never the file a second time. Whether its tab is back is the
          // studio's own keeping: a model opened and not changed since is
          // not written to the tab's work (ModelStore.tick hears no change),
          // as with File › Open; one changed since, a part arriving late
          // among them, is.
          if (!twice && tabs <= before) pass(`reloaded: the file not opened a second time; the studio brought back ${JSON.stringify(backTitles)}`);
          else fail(`reloaded: the file opened again (${JSON.stringify(backTitles)})`);
        }
        results.push({ page: one.page, width, file: name, seconds, tab: active, parts: state?.s?.bricks, said: opened,
          tool: one.tool || "", shown: what, told: toTool, picture: shot });

        if (args.pictures && !phone && (one.tool ? took : active === one.tab)) {
          for (const [w, h] of [[1200, 750], [640, 400]]) {
            const to = path.join(root, "web/img", `${one.picture}-${w}.webp`);
            execFileSync("python3", ["-c", PICTURE, one.before && args.result ? panelShot : shot, to, String(w), String(h),
              ...(one.crop ? [one.crop.join(",")] : [])]);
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
  // --menu: Brickify opened the studio's own way on a phone, Menu, its
  // feature's tile, Brickify a 3D model…, the chooser, at each phone size.
  if (args.menu) for (const [width, tall] of sizes.filter(([w]) => w < 600)) await menuBrickify(width, tall || 844);
} finally {
  await browser.close();
}

/// Each of the app's controls [names] where a finger reaches it: its middle
/// inside the screen and not cut off by the list it is in
/// (window.brickworksControls). Brickify's sheet on a 390 phone stood past both
/// ends of the screen, Brickify at y 890 of 844 (searchpages).
async function reachable(page, view, names) {
  let at = {};
  for (let n = 0; n < 20; n++) {
    at = await page.evaluate(() => window.brickworksControls || {}).catch(() => ({}));
    if (names.every((name) => at[name])) break;
    await page.waitForTimeout(500);
  }
  for (const name of names) {
    const box = at[name];
    const inside = box && box.y - box.h / 2 >= 0 && box.y + box.h / 2 <= view.height && box.x >= 0
      && box.x <= view.width && !box.clipped;
    if (inside) pass(`${name} within reach at ${view.width} x ${view.height}: ${box.w} x ${box.h} at ${box.x}, ${box.y}`);
    else fail(`${name} out of reach at ${view.width} x ${view.height}: ${JSON.stringify(box || null)}`);
  }
}

/// Brickify from the studio's own Menu on a phone, as a finger opens it: Menu,
/// the tile its row is under, Brickify a 3D model…, fox.obj in the chooser;
/// then its size and its Brickify in reach, Brickify pressed, the parts counted.
async function menuBrickify(width, height) {
  console.log(`Brickify from the Menu at ${width} x ${height}: fox.obj`);
  const context = await browser.newContext({ viewport: { width, height }, deviceScaleFactor: 1, isMobile: true,
    hasTouch: true, colorScheme: "light" });
  const page = await context.newPage();
  const said = [];
  page.on("console", (message) => { said.push(message.text()); });
  const choosers = [];
  page.on("filechooser", (chooser) => choosers.push(chooser));
  const view = { width, height };
  try {
    // The quiet start (the example car, no first screen): this is about the
    // sheet, not the studio's start.
    await page.goto(`${site}/app?check=quiet`, { waitUntil: "domcontentloaded", timeout: 120000 });
    for (let n = 0; n < STUDIO_MS / 1000; n++) {
      if ((await page.evaluate(() => window.brickworksControls || {}).catch(() => ({}))).phone_more) break;
      await page.waitForTimeout(1000);
    }
    await page.waitForTimeout(5000);
    await clickStill(page, "phone_more", { seconds: 60, after: 1500 });
    let map = {};
    for (let n = 0; n < 40 && !map.brickify; n++) {
      map = ((await askApp(page, "Phone").catch(() => null)) || {}).phone?.more_map || {};
      if (!map.brickify) await page.waitForTimeout(250);
    }
    if (!map.brickify) throw new Error(`Menu names no tile for Brickify: ${JSON.stringify(Object.keys(map).slice(0, 12))}`);
    await clickStill(page, `phone_tile_${map.brickify}`, { seconds: 30, after: 1500 });
    await clickStill(page, "phone_row_brickify", { seconds: 30 });
    for (let n = 0; n < 60 && !choosers.length; n++) await page.waitForTimeout(500);
    if (!choosers.length) throw new Error("Brickify a 3D model… opened no file chooser");
    pass(`Menu, ${map.brickify}, Brickify a 3D model…: the page's file chooser`);
    await choosers[0].setFiles(path.join(root, "tests/fixtures/brickify/fox.obj"));
    let s = null;
    for (let n = 0; n < 120; n++) {
      s = await page.evaluate(() => window.brickworksState || null).catch(() => null);
      if (Number(s?.brickify_read?.triangles) > 0) break;
      await page.waitForTimeout(1000);
    }
    if (Number(s?.brickify_read?.triangles) > 0) pass(`Brickify's sheet with ${s.brickify_read.name}, ${s.brickify_read.triangles} triangles`);
    else throw new Error("Brickify's sheet never held the model");
    await page.waitForTimeout(3000);
    await reachable(page, view, ["brickify_studs", "brickify_go"]);
    await page.screenshot({ path: path.join(out, `menu-brickify-${width}x${height}-panel.png`) });
    await clickStill(page, "brickify_go", { seconds: 30, after: 1500 });
    for (let n = 0; n < STUDIO_MS / 1000; n++) {
      s = await page.evaluate(() => window.brickworksState || null).catch(() => null);
      if (s?.brickified) break;
      await page.waitForTimeout(1000);
    }
    if (s?.brickified) pass(`Brickify pressed: ${s.brickified.split(";")[0]}; ${s.bricks} parts in the model`);
    else fail(`Brickify pressed: nothing laid (${s?.bricks} parts)`);
    await caughtUpPicture(page, { path: path.join(out, `menu-brickify-${width}x${height}-done.png`) });
  } catch (trouble) {
    fail(`Brickify from the Menu at ${width} x ${height}: ${String(trouble?.message || trouble).split("\n")[0]}`);
    await page.screenshot({ path: path.join(out, `menu-brickify-${width}x${height}-trouble.png`) }).catch(() => {});
  } finally {
    writeFileSync(path.join(out, `menu-brickify-${width}x${height}-console.txt`), said.join("\n"));
    await context.close().catch(() => {});
  }
}

async function refusal() {
  for (const one of REFUSALS.filter((r) => !args.pages || String(args.pages).split(",").includes(r.page))) {
    console.log(`${one.name} dropped on /${one.page}`);
    const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
    const page = await context.newPage();
    await page.goto(`${site}/${one.page}`, { waitUntil: "load" });
    await page.waitForSelector("[data-open-file]");
    const carried = await page.evaluateHandle((named) => {
      const data = new DataTransfer();
      data.items.add(new File([new Uint8Array([137, 80, 78, 71])], named));
      return data;
    }, one.name);
    await page.dispatchEvent("[data-open-file]", "drop", { dataTransfer: carried });
    await page.waitForTimeout(800);
    const refused = await page.evaluate(() => ({ said: document.querySelector("[data-open-said]").textContent,
      shown: !document.querySelector("[data-open-said]").hidden, at: location.pathname, state: window.brickworksOpenFile.state }));
    if (refused.shown && one.words.test(refused.said) && refused.at === `/${one.page}` && refused.state === "refused") {
      pass(`refused in words, the page kept: "${refused.said}"`);
    } else {
      fail(`${one.name} dropped on /${one.page}: ${JSON.stringify(refused)}`);
    }
    await page.screenshot({ path: path.join(out, `${one.page}-1440-refused.png`) });
    await context.close();
  }
}

writeFileSync(path.join(out, "results.json"), JSON.stringify(results, null, 1));
console.log(failures ? `open_file: ${failures} FAIL` : `open_file: every page opened its file in the studio (${results.length} drops)`);
process.exit(failures ? 1 : 0);
