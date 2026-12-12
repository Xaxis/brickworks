// The app's accessibility in a real browser: Interface size on a laptop and
// on a phone, and whether a screen reader there hears the app at all.
//
//   node tools/web/app_a11y_flow.mjs --url=<preview>/app --bypass=… --out=DIR
//   node tools/web/app_a11y_flow.mjs --url=http://127.0.0.1:9063/ --out=shots/app_a11y
//   node tools/web/app_a11y_flow.mjs --url=… --size=844x390 --throttle=6   (one size, a slow CPU)
//
// At 1280 x 800 by the mouse, then at 390 x 844 and 844 x 390 at 3x by a
// finger (the phone layout, PhoneShell): Settings (the comma key), Interface
// size chosen from its list as a person chooses it (the list opened, the
// arrows, Return), at 150% and at 85% on the desktop and at every size the
// list offers on a phone, and back to 100%. At 150% a phone's top bar ran
// Redo half off the screen (uifix). Each time the app is bigger or smaller
// than before (a control's size on the page), and every control the app
// tells the page about (window.brickworksControls, each with its size) is
// wholly inside the window: nothing off the edge, and one in a list that
// scrolls (the assistant's drawer at 150%) wholly on the screen once the
// list is scrolled to it by a finger. Pictures in --out.
//
// And the question docs/COMPETITIVE.md item 14 left open: does AccessKit
// reach a screen reader in the WebAssembly build? Chromium's own
// accessibility tree (what a screen reader is given) is read, and the app's
// controls looked for by the names the desktop's screen reader says ("New,
// Ctrl+N"). Godot 4.7 builds AccessKit for Windows, macOS and Linux only
// (platform/web has no accessibility driver), so the answer expected is no:
// the tree is the page's canvas and nothing in it. It is printed either
// way, and fails only if the tree cannot be read.
import { launch } from "./browser.mjs";
import { mkdirSync } from "node:fs";
import { resolve } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = String(args.url || "http://127.0.0.1:9063/");
const bypass = String(args.bypass || process.env.BW_BYPASS || "");
const first = bypass
  ? `${url}${url.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`
  : url;
const out = resolve(String(args.out || "shots/app_a11y"));
mkdirSync(out, { recursive: true });

let failures = 0;
const t0 = Date.now();
const check = (line, passed) => {
  console.log(`  ${passed ? "ok  " : "FAIL"}  ${line}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  if (!passed) failures += 1;
  return passed;
};

// Settings, Interface size: the rows of its list, top down (ShellPrefs).
const SIZES = ["85%", "100%", "115%", "130%", "150%"];

const browser = await launch({ quiet: true });
// --size=844x390 runs one size alone; --throttle=<n> slows each page's CPU n
// times (Chromium's Emulation.setCPUThrottlingRate), as a loaded box does:
// rel-m430's and rel-m434's 150% reds came only under load.
const ALL = [[1280, 800, false], [390, 844, true], [844, 390, true]];
const throttle = Number(args.throttle || 1);

for (const [width, height, phone] of ALL.filter(([w, h]) => !args.size || args.size === `${w}x${h}`)) {
  console.log(`\n${width} x ${height}${phone ? " at 3x, by a finger" : ", by the mouse"}`);
  const context = await browser.newContext(phone
    ? { viewport: { width, height }, deviceScaleFactor: 3, isMobile: true, hasTouch: true }
    : { viewport: { width, height } });
  const page = await context.newPage();
  if (throttle > 1) {
    const slow = await context.newCDPSession(page);
    await slow.send("Emulation.setCPUThrottlingRate", { rate: throttle });
  }
  const errors = [];
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
  page.on("console", (m) => {
    if (/SCRIPT ERROR|Parse Error|USER ERROR/.test(m.text())) errors.push(m.text().slice(0, 300));
  });
  const controls = async () => (await page.evaluate(() => window.brickworksControls || {})) || {};
  const where = async (name, seconds = 30) => {
    for (let n = 0; n < seconds * 4; n++) {
      const at = (await controls())[name];
      if (at) return at;
      await page.waitForTimeout(250);
    }
    return null;
  };
  const hit = async (at) => {
    if (phone) await page.touchscreen.tap(at.x, at.y);
    else await page.mouse.click(at.x, at.y);
    await page.waitForTimeout(800);
  };
  const picture = (what) => page.screenshot({ path: `${out}/${width}_${what}.png`, timeout: 120000 })
    .catch((e) => console.log(`  --    no picture ${what}: ${String(e).split("\n")[0]}`));
  // The mark at the bar's left: the studio's frame has no Open on a toolbar (rel-m385).
  const mark = phone ? "phone_parts" : "app_home";

  await page.goto(first, { waitUntil: "domcontentloaded", timeout: 120000 });
  check("the app came up", Boolean(await where(mark, 400)));
  await page.waitForTimeout(Number(args.load || 8000));

  if (!phone) {
    const cdp = await context.newCDPSession(page);
    const tree = await cdp.send("Accessibility.getFullAXTree").catch(() => null);
    const nodes = tree && tree.nodes ? tree.nodes : [];
    const named = nodes.map((n) => (n.name && n.name.value) || "").filter(Boolean);
    const app = named.filter((n) => /^(New, Ctrl\+N|Search parts|Select, V|View cube|Status)$/.test(n));
    check(`the browser's accessibility tree read: ${nodes.length} nodes`, nodes.length > 0);
    console.log(`  --    a screen reader in the browser hears the app's controls: ${app.length ? "yes" : "no"}`
      + ` (${app.length} of them in the tree; its names: ${JSON.stringify(named.slice(0, 8))})`);
  }

  // A control above or below the screen in a list that scrolls, or cut off
  // by the list's edge (clipped, as the app says), brought
  // into sight as a finger does: the list dragged by it, held still before
  // it lifts (lifted moving, a list glides on), then read once it is still.
  // The page is told a control only where it stood at the telling before,
  // so one moving is not told: read while the list still glided, the tap
  // went where the row had been, and 85% was never chosen (844 x 390).
  const scrollTo = async (name, at) => {
    const cdp = await context.newCDPSession(page);
    const touch = (type, points) => cdp.send("Input.dispatchTouchEvent", { type,
      touchPoints: points.map((p, i) => ({ x: p.x, y: p.y, id: i + 1, radiusX: 4, radiusY: 4, force: 1 })) });
    for (let n = 0; at && n < 8 && (at.clipped || at.y - at.h / 2 < 0 || at.y + at.h / 2 > height); n++) {
      // On the list it is in, where the app says it is (at.list), as a
      // finger drags the list it wants: Settings' sections stand in a list
      // down the dialog's left, and dragged at the screen's middle the page
      // beside them moved and the list never did (844 x 390 at 150%,
      // rel-m401; a finger on the list scrolls it). By its words, not a
      // control: a field takes a finger's press for itself (Godot's
      // LineEdit), and a list dragged by its key field never moved (844 x
      // 390, the assistant at 150%).
      const shown = Object.values(await controls()).filter((c) => c.w && c.h);
      const list = at.list || { x: width / 2, y: height / 2, h: height };
      const over = (y) => shown.some((c) => Math.abs(c.x - list.x) <= c.w / 2 && Math.abs(c.y - y) <= c.h / 2);
      const ys = [0, -1, 1, -2, 2, -3, 3].map((k) => list.y + k * height * 0.08)
        .filter((y) => Math.abs(y - list.y) < list.h / 2 - 4);
      const from = { x: list.x, y: ys.find((y) => !over(y)) ?? list.y };
      // Toward the middle of the list where it shows, not the screen's: on
      // a phone on its side at 150% Settings' Look list is one row high and
      // low on the screen, and Interface size, dragged toward the screen's
      // middle, went past the list's top and stayed there (rel-m408).
      const aim = at.list ? at.list.y : height / 2;
      const by = Math.max(-height * 0.3, Math.min(height * 0.3, aim - at.y));
      await touch("touchStart", [from]);
      for (let step = 1; step <= 16; step++) {
        await touch("touchMove", [{ x: from.x, y: from.y + by * step / 16 }]);
        await page.waitForTimeout(30);
      }
      await page.waitForTimeout(400);
      await touch("touchEnd", []);
      let still = null;
      for (let wait = 0; wait < 15 && !still; wait++) {
        await page.waitForTimeout(400);
        still = (await controls())[name];
      }
      at = still || at;
    }
    await cdp.detach().catch(() => {});
    return at;
  };

  // Settings, then Interface size chosen from its list.
  const choose = async (size) => {
    let choice = null;
    for (let tries = 0; tries < 40 && !choice; tries++) {
      if (tries === 8) {
        const view = (await controls()).view;
        if (view) await hit(view);
      }
      // Settings open on a section of its own (panels, 12-06): Look's row
      // in its list, as a person picks it: scrolled to first where the list
      // stands scrolled past it (844 x 390 at 150%, the list kept where the
      // last visit's finger left it, Look above its top, and a tap at Look's
      // place met the dialog's title).
      let look = (await controls()).settings_section_look;
      if (look && phone && look.clipped) look = await scrollTo("settings_section_look", look);
      if (look) await hit(look);
      else if (tries % 8 === 0) await page.keyboard.press("Comma");
      await page.waitForTimeout(500);
      choice = (await controls()).interface_size;
    }
    // Below the screen, as Settings is at 150% on a phone held sideways:
    // its list scrolled by a finger until it shows.
    if (phone && choice) choice = await scrollTo("interface_size", choice);
    if (!check(`Settings open, its Interface size on the screen`, Boolean(choice) && !choice.clipped
      && choice.y - choice.h / 2 >= 0 && choice.y + choice.h / 2 <= height)) return false;
    await hit(choice);
    for (let n = 0; n <= SIZES.indexOf(size); n++) {
      await page.keyboard.press("ArrowDown");
      await page.waitForTimeout(150);
    }
    await page.keyboard.press("Enter");
    await page.waitForTimeout(3000);
    const done = await where("settings_done", 10);
    if (done) await hit(done);
    await page.waitForTimeout(2500);
    // Done heard and Settings gone, and the app's controls then holding
    // still, before anything is measured. A new size lays the whole app out
    // again, and under load (rel-m430, rel-m434) the page still had Settings'
    // controls from the telling before Done was heard: its sections and
    // reduce_motion read as clipped in a 192-tall list, where a person sees
    // the studio, and a check alone at a calm moment passed.
    await closed("settings_done");
    await settled();
    return true;
  };

  // Until the app no longer tells the page about [name]: the dialog it
  // belongs to has heard its close. Its next telling may come seconds after
  // the press while a frame is slow, so it is waited for, never assumed.
  const closed = async (name, seconds = 60) => {
    for (let n = 0; n < seconds * 4; n++) {
      if (!(await controls())[name]) return true;
      await page.waitForTimeout(250);
    }
    console.log(`  --    ${name} still told after ${seconds} s`);
    return false;
  };
  // The controls as told unchanged for 2.5 s: longer than the app's telling
  // at rest (Main.TELL_RESTING_MS, 2 s), so two tellings at least agree, and
  // a layout still settling has moved something between them.
  const settled = async (seconds = 30) => {
    let was = JSON.stringify(await controls());
    let since = Date.now();
    const until = Date.now() + seconds * 1000;
    while (Date.now() < until) {
      await page.waitForTimeout(500);
      const now = JSON.stringify(await controls());
      if (now !== was) {
        was = now;
        since = Date.now();
      } else if (Date.now() - since >= 2500) {
        return JSON.parse(now);
      }
    }
    console.log(`  --    the controls still moving after ${seconds} s`);
    return JSON.parse(was);
  };

  const sized = {};
  const measured = async (size, what = "") => {
    if (!(await choose(size))) return;
    const now = await settled();
    const shown = Object.entries(now);
    sized[size] = now[mark] ? now[mark].h : 0;
    await picture(`${height}_${size.replace("%", "")}${what ? `_${what}` : ""}`);
    // One above or below the screen in a list that scrolls (the
    // assistant's drawer, taller than a phone) is looked for as a person
    // finds it, by scrolling the list, and is then wholly on the screen.
    // Across, nothing scrolls: past an edge is off. A point (the view
    // cube's faces) has no size.
    const across = (at) => at.x - (at.w || 0) / 2 >= -1 && at.x + (at.w || 0) / 2 <= width + 1;
    const inside = (at) => across(at) && !(phone && at.clipped)
      && at.y - (at.h || 0) / 2 >= -1 && at.y + (at.h || 0) / 2 <= height + 1;
    const off = [];
    let scrolled = false;
    for (const [name, at] of shown) {
      if (inside(at)) continue;
      const there = phone && across(at) ? await scrollTo(name, at) : at;
      scrolled = true;
      if (!inside(there)) off.push([name, there]);
    }
    if (scrolled) await picture(`${height}_${size.replace("%", "")}${what ? `_${what}` : ""}_scrolled`);
    check(`at ${size}${what ? ` ${what}` : ""}, ${shown.length} controls on the page, none off the window`
      + (off.length ? `: ${off.slice(0, 5).map(([name, at]) => `${name} ${JSON.stringify(at)}`).join(", ")}` : ""),
    shown.length > 5 && off.length === 0);
  };
  for (const size of phone ? ["150%", "130%", "115%", "85%"] : ["150%", "85%"]) await measured(size);
  check(`150% is bigger than 85% (${mark} ${sized["150%"]} px tall, then ${sized["85%"]})`,
    sized["150%"] > sized["85%"]);
  // And with the assistant shown, whose button the phone's top bar makes
  // room for beside Undo and Redo.
  const offer = phone ? await where("offer_show", 5) : null;
  if (offer) {
    await hit(offer);
    await page.waitForTimeout(1500);
    await page.keyboard.press("Escape");
    check("the assistant's button in the top bar", Boolean(await where("phone_assistant", 10)));
    await measured("150%", "assistant");
  }
  await choose("100%");
  check(`no script error${errors.length ? `: ${errors.slice(0, 3).join(" | ")}` : ""}`, errors.length === 0);
  await context.close();
}

await browser.close();
console.log(failures ? `\napp a11y flow: ${failures} FAILED` : "\napp a11y flow: all passed");
process.exit(failures ? 1 : 0);
