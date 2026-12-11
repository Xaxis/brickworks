// File, Render… in a real browser: Quick and Good pictures, a short
// turntable and an animation of a motion, each downloaded, with the page
// answering throughout.
//
//   set -a; . ./.env; set +a
//   node tools/web/render_flow.mjs --url=https://<preview>.vercel.app/app --bypass=$VERCEL_BYPASS --out=shots/render_web
//   node tools/web/render_flow.mjs --url=http://127.0.0.1:PORT/index.html --out=…   (a local export)
//
// The web build draws with the Compatibility renderer, in a browser that
// shares the page's one thread with everything else, so this is the path
// the desktop probe (src/dev/render_probe.gd) cannot vouch for: a render
// that works there and freezes a tab, or downloads nothing, would pass it.
// The dialog is drawn inside the canvas, so it is driven by position (the
// app publishes where its controls are, window.brickworksControls) and its
// state is read from window.brickworksRender.
//
// First opens the corner shop from a file and Render on it, the first open:
// the preview shows the studio's own view of the model from the open on,
// never an empty card after the first second (its pixels not one colour),
// saying "Setting up the model" until the draft lands (reds17); its tab
// closed, back to the example car. Then
// presses the toolbar's Render, waits for the draft, then: Quick at 1080p,
// Good at 720p, a 24-frame turntable at 720p, the Hero on Light (its PNG's
// corners the paper's white, 245 or more: uxaudit8 #6; the preview's backdrop
// 20 s into it no darker than its draft's: uxaudit9 #4), and a Best it cancels. Then
// opens a small crane from a file whose main model carries a motion (its
// turret turned a quarter round in 1 s, docs/MOTIONS.md) and renders it
// from Render's Animation, framed on what moves: a WebP of the motion's 25
// frames named after the model and the motion. Fails
// if a control never appears, a render downloads nothing, a PNG is not the
// size chosen, the WebP is not an animation of 24 frames that the browser
// decodes, Cancel leaves a render running, the page stops answering for
// longer than --stall seconds (default 2) or twice what the app alone makes
// it wait while turning the view on the same machine, whichever is longer,
// or a script error reaches the console. Each render also says which of
// its frames was longest and what it was doing then (StudioRender's
// worst_step). Leaves OUT/*.png, the downloads and a summary.
import { clickStill, launch, openFromFile } from "./browser.mjs";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

// The checkout's own corner shop, wherever the flow is run from.
const cornerShop = fileURLToPath(new URL("../../models/corner_shop.ldr", import.meta.url));

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = args.url || "https://brickworks.diy/app";
const out = args.out || "shots/render_web";
const stallLimit = Number(args.stall || 2) * 1000;
// A preview is behind Vercel's protection: the bypass, once, as a cookie.
const first = args.bypass
  ? `${url}${url.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${args.bypass}&x-vercel-set-bypass-cookie=true`
  : url;
mkdirSync(out, { recursive: true });

// The crane flex_pose_flow builds on, with a motion of its own in the main
// model's head, where the app writes them.
const crane = path.resolve(out, "crane_motion.mpd");
writeFileSync(crane, [
  "0 FILE crane_motion.ldr",
  "0 Crane motion",
  "0 Name: crane_motion.ldr",
  '0 !BRICKWORKS MOTION "Turn the turret" AFTER "" SECONDS 1',
  '0 !BRICKWORKS MOTION_TRACK "Turn the turret" 1 TURN AT 0 JOINT PART 3680 7 0 -8 -80',
  '0 !BRICKWORKS MOTION_KEY "Turn the turret" 1 0 0 EASE',
  '0 !BRICKWORKS MOTION_KEY "Turn the turret" 1 1 90 EASE',
  "1 7 -60 -24 60 1 0 0 0 1 0 0 0 1 3700.dat",
  "1 7 20 -24 60 1 0 0 0 1 0 0 0 1 3700.dat",
  "1 7 0 -8 -80 1 0 0 0 1 0 0 0 1 3680.dat",
  "1 16 0 -8 -80 1 0 0 0 1 0 0 0 1 turret.ldr",
  "0",
  "0 FILE turret.ldr",
  "0 Turret",
  "0 Name: turret.ldr",
  "1 7 0 0 0 1 0 0 0 1 0 0 0 1 3679.dat",
  "1 7 0 -24 0 1 0 0 0 1 0 0 0 1 3937.dat",
  "1 16 0 -24 0 1 0 0 0 1 0 0 0 1 arm.ldr",
  "0",
  "0 FILE arm.ldr",
  "0 Arm",
  "0 Name: arm.ldr",
  "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3938.dat",
  "1 4 0 -8 -50 0 0 1 0 1 0 -1 0 0 3795.dat",
  "0",
  "",
].join("\n"));

const browser = await launch();
const context = await browser.newContext({ viewport: { width: 1400, height: 900 }, acceptDownloads: true });
const page = await context.newPage();
page.choosers = [];
page.on("filechooser", (chooser) => page.choosers.push(chooser));
// An error is also said as it lands, between the steps' lines, with the
// indented lines Godot prints after it (where in the engine, and the
// script's calls when the build tracks them): uxfixR's "format !=
// p_src->format" came with no step and no caller (reds13).
const errors = [];
let errorTail = 0;
page.on("pageerror", (e) => {
  errors.push(String(e).slice(0, 200));
  console.log(`      (page error: ${String(e).slice(0, 300)})`);
});
page.on("console", (m) => {
  const text = m.text();
  if (/SCRIPT ERROR|Parse Error|ERROR:/.test(text)) {
    errors.push(text.slice(0, 200));
    console.log(`      (${text.slice(0, 1500)})`);
    errorTail = 16;
  } else if (errorTail > 0 && /^\s/.test(text)) {
    console.log(`      (${text.slice(0, 300)})`);
    errorTail -= 1;
  } else {
    errorTail = 0;
  }
  if (/^render: /.test(text)) console.log(`      (${text})`);
});
let failed = 0;
// The page's longest wait before the Hero's step, whose own is a fact of its own (below).
let stallBeforeHero = 0;
const facts = {};
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
};

async function where(name, seconds = 60) {
  for (let n = 0; n < seconds * 2; n++) {
    const at = await page.evaluate((k) => (window.brickworksControls || {})[k], name);
    if (at) return at;
    await page.waitForTimeout(500);
  }
  return null;
}

// The dialog's choices scroll, and the app tells where a control is even
// when it is scrolled out of sight: a click there lands on whatever is
// drawn instead. Turntable's frames went out of sight at 1400x900 when the
// choices grew (Product, Light, Lens, focus), and the 24 the check pressed
// never took (rel-m226). A person scrolls the choices until it shows.
const CHOICE = /^render_(quick|good|best|size_|bg_|look_|frames_|camera_|motion|light|view)/;

async function inView(name) {
  let at = await where(name);
  const box = CHOICE.test(name) ? await where("render_choices", 5) : null;
  for (let n = 0; at && box && n < 12; n++) {
    const top = box.y - box.h / 2;
    const bottom = box.y + box.h / 2;
    if (at.y - at.h / 2 >= top && at.y + at.h / 2 <= bottom) break;
    await page.mouse.move(box.x, box.y);
    await page.mouse.wheel(0, at.y > bottom - at.h / 2 ? 240 : -240);
    await page.waitForTimeout(1100);
    at = await where(name);
  }
  return at;
}

// The app tells the page where its controls are twice a second, and a
// press can move the ones under it.
function press(name) {
  return clickStill(page, name, { find: inView, after: 1100 });
}

const state = () => page.evaluate(() => window.brickworksRender || {});

// How long the page went without answering: a timer every 50 ms that
// notes how late it ran. A frame that holds the page's thread holds this.
async function startHeartbeat() {
  await page.evaluate(() => {
    window.__beat = { last: performance.now(), worst: 0 };
    setInterval(() => {
      const now = performance.now();
      window.__beat.worst = Math.max(window.__beat.worst, now - window.__beat.last - 50);
      window.__beat.last = now;
    }, 50);
  });
}
const worstStall = () => page.evaluate(() => Math.round(window.__beat.worst));
const resetStall = () => page.evaluate(() => { window.__beat.worst = 0; });

// Render, wait for the download, keep it, and wait for the dialog to settle.
async function renderAndKeep(button, label, minutes) {
  const download = page.waitForEvent("download", { timeout: minutes * 60000 }).catch(() => null);
  const started = Date.now();
  // What to make chosen in Render's foot, then its one Render (uxfixE).
  await press(button);
  await press("render_go");
  const kind = { render_kind_turntable: "turntable", render_kind_animation: "animation" }[button] || "picture";
  let seen = null;
  let began = false;
  for (let n = 0; n < minutes * 120; n++) {
    seen = await state();
    began = began || seen.working === kind;
    if (!began && n > 60) break;
    if (began && seen.working === "") break;
    if (n % 20 === 0 && seen.working) {
      console.log(`      ${label}: ${seen.words || ""} ${Math.round((seen.fraction || 0) * 100)}%`);
    }
    await page.waitForTimeout(500);
  }
  // Drawn, it is looked at, and Save (Download) keeps it (uxaudit5 #2):
  // nothing is downloaded until it is pressed.
  let early = false;
  const before = (d) => { early = true; };
  page.on("download", before);
  await page.waitForTimeout(1500);
  page.off("download", before);
  check(`${label}: drawn and held for Save, nothing downloaded before it (held ${seen && seen.held})`,
    Boolean(seen && seen.held) && !early);
  await press("render_save");
  const got = await download;
  const seconds = Math.round((Date.now() - started) / 1000);
  let file = null;
  if (got) {
    file = path.join(out, `${label}_${got.suggestedFilename()}`);
    await got.saveAs(file);
  }
  const stall = await worstStall();
  await page.screenshot({ path: path.join(out, `${label}.png`), timeout: 120000 });
  console.log(`      (${label}: ${seconds} s, ${seen && seen.status}, the page's longest wait so far ${stall} ms;`
    + ` the render's longest frame ${seen && seen.worst_frame_ms} ms, ${seen && seen.worst_step})`);
  facts[label] = { seconds, stall, status: seen && seen.status, file };
  return { file, seen, stall, seconds };
}

// How light the backdrop of the picture shown in Render's preview is, as a person sees it: the page's own
// pixels where the picture is drawn (render_preview, the picture kept to its aspect inside it), the mean
// luminance of its two top corners, where only the backdrop is (uxaudit9 #4).
async function previewBackdrop(aspect) {
  const at = await where("render_preview", 5);
  if (!at) return null;
  let w = at.w;
  let h = at.w / aspect;
  if (h > at.h) { h = at.h; w = at.h * aspect; }
  const clip = { x: Math.round(at.x - w / 2), y: Math.round(at.y - h / 2), width: Math.round(w), height: Math.round(h) };
  const png = await page.screenshot({ clip, timeout: 120000 });
  return page.evaluate(async (b64) => {
    const bitmap = await createImageBitmap(await (await fetch(`data:image/png;base64,${b64}`)).blob());
    const canvas = new OffscreenCanvas(bitmap.width, bitmap.height);
    const g = canvas.getContext("2d");
    g.drawImage(bitmap, 0, 0);
    const side = Math.max(4, Math.round(bitmap.width * 0.04));
    const inset = Math.max(2, Math.round(bitmap.width * 0.02));
    const mean = (x, y) => {
      const d = g.getImageData(x, y, side, side).data;
      let sum = 0;
      for (let i = 0; i < d.length; i += 4) sum += 0.2126 * d[i] + 0.7152 * d[i + 1] + 0.0722 * d[i + 2];
      return sum / (d.length / 4);
    };
    return Math.round((mean(inset, inset) + mean(bitmap.width - inset - side, inset)) / 2);
  }, png.toString("base64"));
}

// How much the pixels of the picture in Render's preview differ, as a person sees it: their luminance's
// standard deviation, 0 to 255. An empty card is one colour (0); the model drawn is many (reds17).
async function previewSpread(aspect) {
  const at = await where("render_preview", 5);
  if (!at) return null;
  let w = at.w;
  let h = at.w / aspect;
  if (h > at.h) { h = at.h; w = at.h * aspect; }
  const clip = { x: Math.round(at.x - w / 2), y: Math.round(at.y - h / 2), width: Math.round(w), height: Math.round(h) };
  const png = await page.screenshot({ clip, timeout: 120000 });
  return page.evaluate(async (b64) => {
    const bitmap = await createImageBitmap(await (await fetch(`data:image/png;base64,${b64}`)).blob());
    const canvas = new OffscreenCanvas(bitmap.width, bitmap.height);
    const g = canvas.getContext("2d");
    g.drawImage(bitmap, 0, 0);
    const d = g.getImageData(0, 0, bitmap.width, bitmap.height).data;
    let sum = 0;
    let squares = 0;
    let count = 0;
    for (let i = 0; i < d.length; i += 16) {
      const l = 0.2126 * d[i] + 0.7152 * d[i + 1] + 0.0722 * d[i + 2];
      sum += l;
      squares += l * l;
      count += 1;
    }
    const mean = sum / count;
    return Math.round(Math.sqrt(Math.max(squares / count - mean * mean, 0)) * 10) / 10;
  }, png.toString("base64"));
}

function pngSize(file) {
  const bytes = readFileSync(file);
  if (bytes.slice(1, 4).toString() !== "PNG") return null;
  return { width: bytes.readUInt32BE(16), height: bytes.readUInt32BE(20) };
}

function webpFrames(file) {
  const bytes = readFileSync(file);
  if (bytes.slice(0, 4).toString() !== "RIFF" || bytes.slice(8, 12).toString() !== "WEBP") return -1;
  let at = 12;
  let frames = 0;
  while (at + 8 <= bytes.length) {
    const tag = bytes.slice(at, at + 4).toString();
    const length = bytes.readUInt32LE(at + 4);
    if (tag === "ANMF") frames += 1;
    at += 8 + length + (length & 1);
  }
  return frames;
}

try {
  await page.goto(first, { waitUntil: "domcontentloaded", timeout: 180000 });
  const until = Date.now() + 300000;
  while (!(await page.evaluate(() => Boolean((window.brickworksControls || {}).tool_render)))) {
    if (Date.now() > until) throw new Error("the toolbar's Render never appeared");
    await page.waitForTimeout(1000);
  }
  // The example car's parts arrive over the network after the toolbar does.
  await page.waitForTimeout(Number(args.load || 20000));
  await startHeartbeat();
  // What the app alone holds the page for, turning the view: the yardstick
  // for the render's own waits, on a machine drawing in software.
  const view = await where("view", 10);
  if (view) {
    await page.mouse.move(view.x, view.y);
    await page.mouse.down({ button: "right" });
    for (let n = 0; n < 10; n++) {
      await page.mouse.move(view.x + 20 * n, view.y, { steps: 2 });
      await page.waitForTimeout(300);
    }
    await page.mouse.up({ button: "right" });
  }
  await page.waitForTimeout(3000);
  facts.app_stall = await worstStall();
  console.log(`      (the app alone, turning the view: the page's longest wait ${facts.app_stall} ms)`);
  await resetStall();
  await page.screenshot({ path: path.join(out, "0_app.png"), timeout: 120000 });

  // A big model first (reds17): Render opened the first time on the corner shop shows the studio's own view of
  // it at once, never an empty card, saying "Setting up the model" until the draft lands, for the seconds the
  // renderer is built and sets the model up. Then its tab closed, back to the car.
  {
    const car = await page.evaluate(() => (window.brickworksState || {}).bricks);
    await openFromFile(page, cornerShop, { shots: out });
    let shop = null;
    for (let n = 0; n < 600 && !shop; n++) {
      const now = await page.evaluate(() => window.brickworksState || {});
      if (now.bricks >= 700 && !/arriving/.test(now.said || "")) shop = now;
      else await page.waitForTimeout(500);
    }
    check(`the corner shop opened in a tab of its own (${shop ? shop.bricks : "no"} parts)`, Boolean(shop));
    await page.waitForTimeout(3000);
    await resetStall();
    const pressed = Date.now();
    await clickStill(page, "tool_render", { after: 0 });
    const samples = [];
    let spreadView = null;
    for (let n = 0; n < 1200; n++) {
      const now = await state();
      const ms = Date.now() - pressed;
      if (now.open) samples.push({ ms, preview: now.preview, status: now.status || "" });
      if (now.open && now.preview === "view" && spreadView === null && ms >= 1000) {
        spreadView = await previewSpread(16 / 9);
        await page.screenshot({ path: path.join(out, "0_shop_setting_up.png"), timeout: 120000 });
      }
      if (now.open && now.working === "" && /draft|Render draws/.test(now.status || "")) break;
      await page.waitForTimeout(250);
    }
    await page.screenshot({ path: path.join(out, "0_shop_draft.png"), timeout: 120000 });
    const spreadDraft = await previewSpread(16 / 9);
    facts.draft_stall = await worstStall();
    const late = samples.filter((s) => s.ms >= 1000);
    const empty = late.filter((s) => s.preview !== "view" && s.preview !== "drawn");
    const viewed = samples.filter((s) => s.preview === "view");
    const unsaid = viewed.filter((s) => !/^Setting up/.test(s.status));
    const landed = samples.find((s) => s.preview === "drawn" && /draft|Render draws/.test(s.status));
    facts.shop = { samples: samples.length, empty: empty.length, viewed: viewed.length, spread_view: spreadView,
      spread_draft: spreadDraft, draft_ms: landed ? landed.ms : null, first: samples[0] || null };
    check(`Render on the corner shop: the preview never empty after the first second (${empty.length} of `
      + `${late.length} looks empty${empty.length ? `, first at ${empty[0].ms} ms: "${empty[0].preview}"` : ""}; `
      + `the studio's view in ${viewed.length}, the draft at ${landed ? landed.ms : "never"} ms)`,
      late.length > 0 && empty.length === 0 && Boolean(landed));
    check(`...saying "Setting up the model" while the studio's view shows (${unsaid.length
      ? `"${unsaid[0].status}" at ${unsaid[0].ms} ms` : "so"})`, unsaid.length === 0);
    check(`...that view a picture of the model, not one colour (its pixels' spread ${spreadView}; the draft's `
      + `${spreadDraft})`, (spreadView === null && landed && landed.ms < 1000) || (spreadView !== null && spreadView > 8));
    await press("render_close");
    // The shown tab's own × (doctabs_flow's doc_close), as a person closes it.
    await clickStill(page, "doc_close", { after: 1100 });
    let back = null;
    let now = {};
    for (let n = 0; n < 120 && !back; n++) {
      now = await page.evaluate(() => window.brickworksState || {});
      if (now.tabs && now.tabs.asking) await clickStill(page, "close_discard", { after: 1100 });
      if (now.bricks === car) back = now;
      else await page.waitForTimeout(500);
    }
    check(`its tab closed, back to the car (${back ? back.bricks : `not: ${now.bricks} parts, the car ${car}`} parts)`,
      Boolean(back));
    await page.waitForTimeout(3000);
    await resetStall();
  }

  await press("tool_render");
  const picture = await where("render_kind_picture", 30);
  check("the toolbar's Render opens the dialog", Boolean(picture));
  // The draft is drawn without asking.
  let drafted = false;
  for (let n = 0; n < 240 && !drafted; n++) {
    const seen = await state();
    drafted = seen.open && seen.working === "" && /draft|Render draws/.test(seen.status || "");
    if (!drafted) await page.waitForTimeout(500);
  }
  await page.screenshot({ path: path.join(out, "1_dialog.png"), timeout: 120000 });
  check("it draws a draft of the render", drafted);
  facts.draft_stall = Math.max(facts.draft_stall || 0, await worstStall());
  // From here every wait counts: the drafts each choice draws as well as
  // the renders. The heartbeat keeps the longest so far.
  await resetStall();

  // Quick, 1080p.
  await press("render_quick");
  await press("render_size_1080p");
  const quick = await renderAndKeep("render_kind_picture", "2_quick", 10);
  const quickSize = quick.file ? pngSize(quick.file) : null;
  check(`Quick downloads a PNG at 1920x1080 (${quickSize ? `${quickSize.width}x${quickSize.height}` : "none"})`,
    quickSize && quickSize.width === 1920 && quickSize.height === 1080);

  // Good, 720p.
  await press("render_good");
  await press("render_size_720p");
  const good = await renderAndKeep("render_kind_picture", "3_good", 20);
  const goodSize = good.file ? pngSize(good.file) : null;
  check(`Good downloads a PNG at 1280x720 (${goodSize ? `${goodSize.width}x${goodSize.height}` : "none"})`,
    goodSize && goodSize.width === 1280 && goodSize.height === 720);

  // A short turntable: 24 frames at 720p, Quick. Its frames are the
  // Turntable tab's own choice (uxaudit5 #2): the tab first.
  await press("render_quick");
  await press("render_kind_turntable");
  await press("render_frames_24");
  const turn = await renderAndKeep("render_kind_turntable", "4_turntable", 30);
  const frames = turn.file ? webpFrames(turn.file) : -1;
  check(`the turntable downloads an animated WebP of 24 frames (${frames})`, frames === 24);
  if (turn.file) {
    const data = readFileSync(turn.file).toString("base64");
    const decoded = await page.evaluate(async (b64) => {
      const image = new Image();
      image.src = `data:image/webp;base64,${b64}`;
      try { await image.decode(); } catch { return null; }
      return { width: image.naturalWidth, height: image.naturalHeight };
    }, data);
    check(`and the browser decodes it (${decoded ? `${decoded.width}x${decoded.height}` : "no"})`,
      decoded && decoded.width === 1280 && decoded.height === 720);
  }

  // The Hero on Light (heroshot): one press draws it, Save keeps it. Its paper is the photograph's white, as
  // the desktop's traced Hero draws it (254): in a browser the frames averaged finished on a grey card of 220,
  // duller than its own draft (uxaudit8 #6). Each corner of the PNG, where only the backdrop is, 245 or more.
  {
    // The Hero is a picture's: Picture's tab first (a turntable's choices have none of it).
    await press("render_kind_picture");
    // Its page waits are its own fact: a whole Best in a browser waits on each of its frames in turn
    // (StudioRender._picture), seconds apiece in software, which the page-answered check below was never
    // set for (it saw only a Best cancelled after 5 s). Kept apart, and the longest before it carried on.
    stallBeforeHero = await worstStall();
    // The Hero's own draft first, as a person picks Light beside the button and looks: its backdrop is the
    // bar the picture being drawn must not fall under (uxaudit9 #4: a white draft, then a grey card of 220
    // for the minute it drew).
    await press("render_hero_light");
    let drafted = null;
    for (let n = 0; n < 240; n++) {
      const now = await state();
      if (now.open && now.working === "" && /draft|Render draws/.test(now.status || "")) { drafted = now; break; }
      await page.waitForTimeout(500);
    }
    const draftBackdrop = drafted ? await previewBackdrop(16 / 9) : null;
    await page.screenshot({ path: path.join(out, "3b_hero_draft.png"), timeout: 120000 });
    await resetStall();
    const download = page.waitForEvent("download", { timeout: 20 * 60000 }).catch(() => null);
    const started = Date.now();
    await press("render_hero");
    let seen = null;
    let began = false;
    let at20 = null;
    for (let n = 0; n < 20 * 120; n++) {
      seen = await state();
      began = began || seen.working === "picture";
      if (!began && n > 60) break;
      if (began && seen.working === "") break;
      if (at20 === null && Date.now() - started >= 20000) {
        at20 = { backdrop: await previewBackdrop(16 / 9), frames: seen.frames_shown, lift: seen.shown_lift,
          words: seen.words };
        await page.screenshot({ path: path.join(out, "3b_hero_20s.png"), timeout: 120000 });
      }
      if (n % 20 === 0 && seen.working) console.log(`      hero: ${seen.words || ""} ${Math.round((seen.fraction || 0) * 100)}%`);
      await page.waitForTimeout(500);
    }
    check(`Hero (Light): the picture never gets worse as it draws: its backdrop at 20 s ${at20 && at20.backdrop} `
      + `(${at20 && at20.frames} frames shown, lifted ${at20 && at20.lift}, "${at20 && at20.words}"), `
      + `its draft's ${draftBackdrop}, no darker (8 levels allowed: the finished paper is 252, a hair under white), `
      + "and once frames show, the paper's white (245 or more) as the finished picture's is",
      Boolean(at20) && draftBackdrop !== null && at20.backdrop !== null && at20.backdrop >= draftBackdrop - 8
        && (!at20.frames || at20.backdrop >= 245));
    check(`Hero (Light): drawn and held for Save (held ${seen && seen.held}, ${Math.round((Date.now() - started) / 1000)} s; `
      + `lifted ${seen && seen.lift} from a backdrop of ${seen && seen.backdrop_seen})`, Boolean(seen && seen.held));
    await press("render_save");
    const got = await download;
    let file = null;
    if (got) {
      file = path.join(out, `3b_hero_${got.suggestedFilename()}`);
      await got.saveAs(file);
    }
    await page.screenshot({ path: path.join(out, "3b_hero.png"), timeout: 120000 });
    const corners = file ? await page.evaluate(async (b64) => {
      const bitmap = await createImageBitmap(await (await fetch(`data:image/png;base64,${b64}`)).blob());
      const canvas = new OffscreenCanvas(bitmap.width, bitmap.height);
      const g = canvas.getContext("2d");
      g.drawImage(bitmap, 0, 0);
      const side = 24;
      const inset = 8;
      return [[inset, inset], [bitmap.width - inset - side, inset], [inset, bitmap.height - inset - side],
        [bitmap.width - inset - side, bitmap.height - inset - side]].map(([x, y]) => {
        const d = g.getImageData(x, y, side, side).data;
        let sum = 0;
        for (let i = 0; i < d.length; i += 4) sum += 0.2126 * d[i] + 0.7152 * d[i + 1] + 0.0722 * d[i + 2];
        return Math.round(sum / (d.length / 4));
      });
    }, readFileSync(file).toString("base64")) : [];
    const heroStall = await worstStall();
    facts.hero = { file, corners, lift: seen && seen.lift, backdrop_seen: seen && seen.backdrop_seen, stall: heroStall };
    console.log(`      (the Hero's longest page wait ${heroStall} ms, a whole Best's frames waited on one by one)`);
    await resetStall();
    check(`Hero (Light): its paper the photograph's white, each corner 245 or more (${corners.join(", ") || "no PNG"})`,
      corners.length === 4 && corners.every((v) => v >= 245));
  }

  // Best, cancelled: nothing downloaded, nothing left running.
  await press("render_best");
  let downloadedAnyway = false;
  const stray = (d) => { downloadedAnyway = true; d.cancel().catch(() => {}); };
  page.on("download", stray);
  await press("render_kind_picture");
  await press("render_go");
  await page.waitForTimeout(Number(args.cancel_after || 5000));
  const running = await state();
  await press("render_cancel");
  let stopped = null;
  for (let n = 0; n < 120; n++) {
    stopped = await state();
    if (stopped.working === "") break;
    await page.waitForTimeout(500);
  }
  page.off("download", stray);
  check(`Cancel stops Best (was ${running.working} at ${Math.round((running.fraction || 0) * 100)}%, then "${stopped.status}")`,
    running.working === "picture" && stopped.working === "" && /Cancel/.test(stopped.status || "")
    && !downloadedAnyway);

  // Animation: the crane's own motion, framed on what moves.
  await press("render_close");
  await openFromFile(page, crane, { shots: out });
  let opened = null;
  for (let n = 0; n < 480 && !opened; n++) {
    const now = await page.evaluate(() => window.brickworksState || {});
    if (now.bricks === 7 && !/arriving/.test(now.said || "")) opened = now;
    else await page.waitForTimeout(500);
  }
  check(`the crane with a motion of its own opened (${opened ? opened.bricks : "no"} parts)`, Boolean(opened));
  await page.waitForTimeout(3000);
  await press("tool_render");
  await where("render_kind_animation", 30);
  // Quick and 720p at the top of the choices, before they scroll away.
  await press("render_quick");
  await press("render_size_720p");
  // The camera is the Animation tab's own choice (uxaudit5 #2): the tab first.
  await press("render_kind_animation");
  await press("render_camera_moves");
  const animation = await renderAndKeep("render_kind_animation", "5_animation", 30);
  const animationFrames = animation.file ? webpFrames(animation.file) : -1;
  const animationName = animation.file ? path.basename(animation.file).replace(/^5_animation_/, "") : "";
  check(`Animation downloads "${animationName}", an animated WebP of the motion's 25 frames (${animationFrames})`,
    animationFrames === 25 && / Turn the turret\.webp$/.test(animationName)
    && animation.seen && animation.seen.kind === "animation");
  if (animation.file) {
    const data = readFileSync(animation.file).toString("base64");
    const decoded = await page.evaluate(async (b64) => {
      const image = new Image();
      image.src = `data:image/webp;base64,${b64}`;
      try { await image.decode(); } catch { return null; }
      return { width: image.naturalWidth, height: image.naturalHeight };
    }, data);
    check(`and the browser decodes it (${decoded ? `${decoded.width}x${decoded.height}` : "no"})`,
      decoded && decoded.width === 1280 && decoded.height === 720);
  }

  const worst = Math.max(stallBeforeHero, await worstStall());
  // Measured against the app itself on the same machine: in a browser
  // drawing in software one frame of the app turning its view is seconds,
  // and no render can draw faster than the engine draws a frame.
  const limit = Math.max(stallLimit, 2 * (facts.app_stall || 0));
  facts.limit = limit;
  check(`the page answered while rendering (longest wait ${worst} ms; limit ${limit}, twice the app's own ${facts.app_stall} ms or ${stallLimit})`,
    worst <= limit);
  // Opening the panel the first time builds its viewports, and their
  // shaders are compiled then, once a session: in software that is seconds
  // whatever is done with it, so it has a limit of its own.
  const openLimit = Math.max(15000, 4 * (facts.app_stall || 0));
  check(`opening it the first time (building its shaders once) waited ${facts.draft_stall} ms, limit ${openLimit}`,
    facts.draft_stall <= openLimit);
  await press("render_close");
} catch (error) {
  check(String(error), false);
} finally {
  check(`no script errors (${errors.length})`, errors.length === 0);
  for (const e of errors.slice(0, 5)) console.log(`      ${e}`);
  writeFileSync(path.join(out, "summary.json"), JSON.stringify(facts, null, 2));
  await browser.close();
  console.log(failed ? `${failed} failed` : "rendered, downloaded and answered throughout");
  process.exit(failed ? 1 : 0);
}
