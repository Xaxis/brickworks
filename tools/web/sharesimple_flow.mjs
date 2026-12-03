// Simple's Share and Ask the builders' box in real browsers (sharesimple,
// 2026-11-29, docs/APP_UX12.md unit 5; the studio's half, publishing and
// asking with every value compared, is src/dev/sharesimple_probe.gd):
//
//   BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/sharesimple_flow.mjs --url=<preview>/app --out=DIR
//
// At 1280 x 800 in Chromium by the mouse, at 390 x 664 in WebKit by a finger
// (an iPhone's Safari, three device pixels to the point) and at 820 x 1180
// in Chromium by a finger (a tablet), as the checks' test account: a set's
// own version opened in the studio (?new=1&library=omr-346-2), Simple
// chosen, Simple's own Share pressed:
//
//   1. the panel is Simple's, with 5 controls or fewer besides More options
//      (the walk counted 14), every one on the screen;
//   2. More options: Ask the builders' box is empty, the step's question
//      its hint (window.brickworksShare.panel.ask.hint): "How should I build
//      this?" for the whole model as a set opens, "… step N?" on a step
//      (sharesimple_probe follows the steps for that one);
//   3. the box pressed at its left, middle and right, a question typed: the
//      app's box holds it whole, read before anything is sent (the walk read
//      it after Ask, when a sent question has emptied the box).
//
// Nothing is published or asked: the deployment's database is the live one.
// Pictures go to --out, <engine>_<size>_<n>_<what>.png. Prints "sharesimple:
// all ok", and exits 1 on any FAIL.
import { clickStill, framesDrawn, launch, START_MS } from "./browser.mjs";
import { mkdirSync } from "node:fs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
if (!args.url) {
  console.error("sharesimple_flow: --url=<deployment>/app");
  process.exit(2);
}
const app = String(args.url).replace(/\/+$/, "").replace(/\/app$/, "") + "/app";
if (/^(?:www\.)?brickworks\.diy$/.test(new URL(app).host)) {
  console.error("sharesimple_flow: never on brickworks.diy");
  process.exit(2);
}
const bypass = String(args.bypass || process.env.BW_BYPASS || "");
const withBypass = (address) => bypass
  ? `${address}${address.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`
  : address;
const out = String(args.out || "shots/sharesimple");
mkdirSync(out, { recursive: true });
const TYPED = "Why does the tower lean to the left?";
const IPHONE = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) "
  + "Version/18.0 Mobile/15E148 Safari/604.1";
const WAYS = [
  { engine: "chromium", width: 1280, height: 800, ratio: 1, touch: false },
  { engine: "webkit", width: 390, height: 664, ratio: 3, touch: true, agent: IPHONE },
  { engine: "chromium", width: 820, height: 1180, ratio: 2, touch: true },
].filter((way) => !args.only || String(args.only).split(",").includes(`${way.engine}_${way.width}`));

let failed = 0;
const t0 = Date.now();
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  if (!ok) failed += 1;
  return ok;
};
const say = (what) => console.log(`  --    ${what}`);

for (const way of WAYS) {
  const tag = `${way.engine}_${way.width}`;
  console.log(`\n${way.width} x ${way.height} in ${way.engine}, by ${way.touch ? "a finger" : "the mouse"}`);
  const browser = await launch({ engine: way.engine });
  try {
    const context = await browser.newContext({ viewport: { width: way.width, height: way.height },
      deviceScaleFactor: way.ratio, isMobile: way.touch, hasTouch: way.touch,
      ...(way.agent ? { userAgent: way.agent } : {}) });
    const page = await context.newPage();
    const errors = [];
    page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
    page.on("console", (m) => {
      if (/SCRIPT ERROR|Parse Error|USER ERROR/.test(m.text())) errors.push(m.text().slice(0, 300));
    });
    let shot = 0;
    const picture = async (what) => {
      shot += 1;
      await page.screenshot({ path: `${out}/${tag}_${String(shot).padStart(2, "0")}_${what}.png`, timeout: START_MS })
        .catch(() => {});
    };
    const read = (expression) => page.evaluate(expression).catch(() => null);
    const state = async () => (await read(() => window.brickworksState || {})) || {};
    const controls = async () => (await read(() => window.brickworksControls || {})) || {};
    const panel = async () => (await read(() => window.brickworksShare?.panel || {})) || {};
    const until = async (test, seconds = 30) => {
      for (let n = 0; n < seconds * 2; n++) {
        const now = await test();
        if (now) return now;
        await page.waitForTimeout(500);
      }
      return null;
    };
    const where = (name, seconds = 30) => until(async () => (await controls())[name] || null, seconds);
    const tapAt = async (at) => {
      if (way.touch) await page.touchscreen.tap(at.x, at.y);
      else await page.mouse.click(at.x, at.y);
      await page.waitForTimeout(700);
    };
    const press = async (name, seconds = 30) => Boolean(await clickStill(page, name,
      { find: (n) => where(n, seconds), optional: true, act: tapAt }));

    await page.goto(withBypass(`${app}?new=1&library=omr-346-2`), { waitUntil: "domcontentloaded", timeout: 120000 });
    const opened = await until(async () => ((await state()).bricks || 0) > 100 && (await state()), 240);
    check(`the set's own version in the studio (${opened ? opened.bricks : 0} parts)`, Boolean(opened));
    if (!opened) continue;
    await framesDrawn(page, 3);
    await page.evaluate(() => { window.brickworksUseControls = "simple"; });
    const simple = await until(async () => (await state()).controls === "simple" && (await state()), 60);
    check(`Simple chosen, the model kept (${simple ? simple.bricks : 0} parts)`, Boolean(simple && simple.bricks > 100));
    const shareAt = await clickStill(page, "simple_share", { find: (n) => where(n, 60), optional: true, act: tapAt });
    if (!shareAt) {
      check("Simple's own Share is on the screen", false);
      continue;
    }
    const shown = await until(async () => {
      const p = await panel();
      return p.simple && (p.shown || []).length ? p : null;
    }, 30);
    if (!shown) {
      const now = (await controls()).simple_share;
      say(`Share pressed at ${shareAt.x}, ${shareAt.y}; told now at ${now ? `${now.x}, ${now.y}` : "nowhere"}`);
    }
    const few = shown ? shown.shown : [];
    // The panel says its controls in the telling it shows them, and the page
    // is told a control's place only once it stood still since the telling
    // before (Main._page_places): read at once, every one was missing, at
    // 1280 as at 390, as often as the load let a telling pass (rel-m372).
    const all = (await until(async () => {
      const now = await controls();
      return few.every((name) => now[name]) && now.share_more ? now : null;
    }, 15)) || (await controls());
    await picture("simple_share");
    check(`Simple's Share: ${few.length} controls before More options (${few.join(", ")})`,
      Boolean(shown) && few.length > 0 && few.length <= 5 && Boolean(all.share_more));
    const off = few.filter((name) => {
      const at = all[name];
      return !at || at.x - at.w / 2 < -1 || at.y - at.h / 2 < -1 || at.x + at.w / 2 > way.width + 1
        || at.y + at.h / 2 > way.height + 1;
    });
    check(`every one on the screen${off.length ? ` (off: ${off.join(", ")})` : ""}`, off.length === 0);

    if (!(await press("share_more"))) {
      check("More options is there to press", false);
      continue;
    }
    const box = await where("share_question", 20);
    const asked = (await panel()).ask || {};
    await picture("more_options");
    check(`More options: the box empty ("${asked.question || ""}"), "${asked.hint || ""}" its hint`,
      Boolean(box) && (asked.question || "") === "" && /^How should I build (this|step \d+)\?$/.test(asked.hint || ""));
    if (!box) continue;
    // The box tapped where it shows, brought into sight first as a person
    // brings it (clickStill: a finger up the list on a phone, the wheel
    // elsewhere). Where a phone's screen is short, More options leaves Ask
    // the builders under the panel's foot, as the panel scrolls as one
    // (7524fe965), and a tap at the place told for it, past the screen's
    // edge, pressed nothing: the box held "" at 390 and 820 (rel-m372).
    const tapBox = (across) => clickStill(page, "share_question", { find: (n) => where(n, 10), optional: true,
      act: (at) => tapAt({ x: at.x - at.w / 2 + at.w * across, y: at.y }) });
    for (const across of [0.1, 0.5, 0.9]) {
      // Emptied as a person empties it: the caret to its end, and back.
      const before = (await panel()).ask?.question || "";
      if (before) {
        await tapBox(0.5);
        await page.keyboard.press("End");
        for (let n = 0; n < before.length + 2; n++) await page.keyboard.press("Backspace");
        await page.waitForTimeout(600);
      }
      await tapBox(across);
      await page.keyboard.type(TYPED, { delay: 50 });
      const held = await until(async () => {
        const q = (await panel()).ask?.question || "";
        return q === TYPED ? q : null;
      }, 10);
      const now = (await panel()).ask?.question || "";
      check(`${way.touch ? "tapped" : "clicked"} at ${Math.round(across * 100)}% across the box and typed: `
        + `the box holds "${now}"`, held === TYPED);
    }
    await picture("typed");
    await press("share_done", 10);
    check(`no script error on the page${errors.length ? `: ${errors.slice(0, 3).join(" | ")}` : ""}`,
      errors.length === 0);
    await context.close();
  } catch (error) {
    check(`the run at ${tag} went on to its end (${String(error).slice(0, 200)})`, false);
  } finally {
    await browser.close().catch(() => {});
  }
}
say(`pictures in ${out}`);
console.log(failed ? `\nsharesimple: ${failed} FAILED` : "\nsharesimple: all ok");
process.exit(failed ? 1 : 0);
