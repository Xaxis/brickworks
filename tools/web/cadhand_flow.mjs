// The hand in the model, as a builder from Studio or Mecabricks uses it, in a person's browser (uxaudit14's
// fix unit A, cadfixA): what a press and a drag do to a part, on the bundled corner shop (797 parts: 1 x 1
// tiles and rounds on single studs, a door in its frame, figures).
//
//   tools/export.sh web
//   python3 tools/web/serve.py build/web 8811 --parts assets/generated/parts --delay 0 &
//   node tools/web/cadhand_flow.mjs --url=http://127.0.0.1:8811/index.html --out=shots/cadhand
//   BW_BYPASS=… node tools/web/cadhand_flow.mjs --url=<preview>/app --out=DIR
//
// At 1024 x 768 by the mouse:
//   1. A 1 x 1 tile (3070b) on one stud, clicked, then dragged 74 px as Studio moves a part: carried there and
//      put down square, a stud or more from where it stood, one step. It swivelled -9° where it stood (#2).
//   2. A part on its joint (a handle the app names, window.brickworksGrabAsk) dragged and let go: a second
//      after, nothing is tinted. The drag's balance marks washed the model green until the next edit (#7).
//   3. Move on, a part selected, pressed on and dragged 90 px: carried (in hand while it moves), put down
//      moved, the view unturned. It turned the view (#3).
// At 1180 x 820 by a finger (a tablet):
//   4. A part tapped, then dragged 80 px by a finger: in hand while the finger moves, its ghost drawn, and
//      put down where the finger lifts, one step; the line never says Delete puts it back. It left the model
//      and was drawn nowhere, "Tap where it goes · Delete puts it back" (#8).
// Pictures of each step in --out. Fails when a check does, or a script error reaches the console.
import { answerStart, framesDrawn, launch } from "./browser.mjs";
import { mkdirSync } from "node:fs";
import path from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...v] = a.replace(/^--/, "").split("=");
  return [k, v.join("=") || "1"];
}));
const url = String(args.url || "http://127.0.0.1:8811/index.html");
if (/\/\/(www\.)?brickworks\.diy/.test(url)) { console.error("cadhand_flow: never against brickworks.diy"); process.exit(2); }
const bypass = String(args.bypass || process.env.BW_BYPASS || "");
const MODEL = String(args.model || "res://models/corner_shop.ldr");
const first = `${url}${url.includes("?") ? "&" : "?"}model=${MODEL}${bypass
  ? `&x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true` : ""}`;
const out = path.resolve(String(args.out || "shots/cadhand"));
mkdirSync(out, { recursive: true });
const ONLY = String(args.only || "desk,tablet").split(",");

let failed = 0;
const t0 = Date.now();
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  if (!ok) failed += 1;
  return ok;
};
const say = (what) => console.log(`  --    ${what}`);
// Where a pose ([x y z, then the basis's columns]) stands, and whether two are turned alike.
const moved = (a, b) => Math.hypot(b[0] - a[0], b[2] - a[2]);
const moved3 = (a, b) => Math.hypot(b[0] - a[0], b[1] - a[1], b[2] - a[2]);
const square = (a, b) => a.slice(3).every((v, i) => Math.abs(v - b[3 + i]) < 0.01);

const browser = await launch({ signedOut: true });
try {
  for (const cfg of [["desk", 1024, 768, false], ["tablet", 1180, 820, true]]) {
    const [name, width, height, touch] = cfg;
    if (!ONLY.includes(name)) continue;
    console.log(`\n${name}: ${width} x ${height}${touch ? ", by a finger" : ", by the mouse"}`);
    const context = await browser.newContext({ viewport: { width, height }, hasTouch: touch, isMobile: false,
      deviceScaleFactor: touch ? 2 : 1, serviceWorkers: "block" });
    // The app's counters answered here: a check's runs are not visits.
    await context.route(/\/api\/plans\?op=(tally|crash)(?:&|$)/, (r) => r.fulfill({ status: 200,
      contentType: "application/json", body: "{\"ok\":true}" }));
    const page = await context.newPage();
    const errors = [];
    page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
    page.on("console", (m) => { if (/SCRIPT ERROR|Parse Error|USER ERROR/.test(m.text())) errors.push(m.text().slice(0, 300)); });
    await page.addInitScript(() => { window.brickworksGrabAsk = true; });
    let n = 0;
    const state = async () => (await page.evaluate(() => window.brickworksState || {}).catch(() => ({}))) || {};
    const controls = async () => (await page.evaluate(() => window.brickworksControls || {}).catch(() => ({}))) || {};
    const grab = async () => (await page.evaluate(() => window.brickworksGrab || {}).catch(() => ({}))) || {};
    const picture = async (what) => {
      n += 1;
      await framesDrawn(page, 3, 120000).catch(() => {});
      await page.screenshot({ path: path.join(out, `${name}_${String(n).padStart(2, "0")}_${what}.png`),
        timeout: 300000 }).catch(() => {});
    };
    const until = async (test, seconds = 30) => {
      for (let k = 0; k < seconds * 4; k++) {
        const s = await state();
        if (test(s)) return s;
        await page.waitForTimeout(250);
      }
      return state();
    };
    const layout = async () => {
      await page.evaluate(() => { window.brickworksLayout = null; window.brickworksAskLayout = true; }).catch(() => {});
      for (let k = 0; k < 120; k++) {
        const got = await page.evaluate(() => window.brickworksLayout || null).catch(() => null);
        if (got) return got;
        await page.waitForTimeout(250);
      }
      return null;
    };
    // The view put back square and fitted, and the parts a click finds there.
    const fitted = async () => {
      await page.keyboard.press("Escape").catch(() => {});
      await page.keyboard.press("0").catch(() => {});
      await framesDrawn(page, 3, 60000).catch(() => {});
      await page.keyboard.press("Shift+F").catch(() => {});
      await framesDrawn(page, 4, 60000).catch(() => {});
      await page.waitForTimeout(1200);
      const L = await layout();
      return (L?.targets || []).filter((t) => t.x > (L.view?.[0] || 0) + 20 && t.y > (L.view?.[1] || 0) + 20);
    };
    const mouseDrag = async (from, to, during = null) => {
      await page.mouse.move(from.x, from.y);
      await page.mouse.down();
      for (let k = 1; k <= 14; k++) {
        await page.mouse.move(from.x + (to.x - from.x) * k / 14, from.y + (to.y - from.y) * k / 14);
        await page.waitForTimeout(40);
      }
      if (during) await during();
      await page.mouse.up();
      await framesDrawn(page, 3, 60000).catch(() => {});
      await page.waitForTimeout(400);
    };
    const cdp = touch ? await context.newCDPSession(page) : null;
    const fingerDrag = async (from, to, during = null) => {
      const t = (type, at) => cdp.send("Input.dispatchTouchEvent", { type, touchPoints: at ? [{ x: at.x, y: at.y,
        id: 1, radiusX: 4, radiusY: 4, force: 1 }] : [] });
      await t("touchStart", from);
      // As a loaded tablet hands a drag over: 8 px on (past the app's 5, short of the ring's 14), then a
      // pause past the ring's arm time (260 ms) before the rest. The ring armed over the part the finger
      // had taken, was put away, and ate the finger's moves and its lift (uxaudit14 #8).
      await t("touchMove", { x: from.x + 4, y: from.y });
      await t("touchMove", { x: from.x + 8, y: from.y });
      await page.waitForTimeout(500);
      for (let k = 1; k <= 14; k++) {
        await t("touchMove", { x: from.x + (to.x - from.x) * k / 14, y: from.y + (to.y - from.y) * k / 14 });
        await page.waitForTimeout(40);
      }
      if (during) await during();
      await t("touchEnd", null);
      await framesDrawn(page, 3, 60000).catch(() => {});
      await page.waitForTimeout(600);
    };
    const click = async (at) => {
      if (touch) await page.touchscreen.tap(at.x, at.y);
      else { await page.mouse.move(at.x, at.y, { steps: 3 }); await page.mouse.click(at.x, at.y); }
      await framesDrawn(page, 3, 60000).catch(() => {});
      await page.waitForTimeout(700);
    };

    await page.goto(first, { waitUntil: "domcontentloaded", timeout: 180000 });
    for (let k = 0; k < 600 && !(await page.evaluate(() => Boolean(window.brickworksControls)).catch(() => false)); k++) {
      await page.waitForTimeout(500);
    }
    let up = await until((s) => (s.awaited || 0) === 0 && (s.bricks || 0) > 500, 120);
    if ((up.bricks || 0) <= 500) {
      await answerStart(page, "close", { seconds: 20 }).catch(() => {});
      up = await until((s) => (s.awaited || 0) === 0 && (s.bricks || 0) > 500, 240);
    }
    check(`the corner shop is up (${up.bricks} parts)`, (up.bricks || 0) > 500);
    // The joints read: a press before them says it is reading them.
    const ready = await (async () => { for (let k = 0; k < 480; k++) { if ((await grab()).ready) return true; await page.waitForTimeout(250); } return false; })();
    say(`joints read: ${ready}`);
    await picture("up");

    if (!touch) {
      // 1. A 1 x 1 tile dragged.
      let targets = await fitted();
      const tile = targets.find((t) => ["3070b", "3024", "6141", "4073", "98138"].includes(t.part));
      if (check(`a 1 x 1 on the screen to drag (${tile ? `${tile.part} #${tile.brick}` : "none"})`, Boolean(tile))) {
        await click(tile);
        const s0 = await state();
        await picture("tile_selected");
        await mouseDrag(tile, { x: tile.x + 74, y: tile.y });
        const s1 = await until((s) => !s.carrying, 20);
        await picture("tile_dragged");
        const a = s0.chosen?.pose; const b = s1.chosen?.pose;
        say(`before ${JSON.stringify(s0.chosen)} after ${JSON.stringify(s1.chosen)} said "${s1.said}"`);
        check(`dragged 74 px, the 1 x 1 was carried and put down a stud or more away (${a && b ? moved(a, b).toFixed(1) : "?"} LDU)`,
          Boolean(a && b) && moved(a, b) >= 19);
        check("...square, its turn as it was (0°)", Boolean(a && b) && square(a, b));
        check(`...one step (${JSON.stringify(s0.history)} -> ${JSON.stringify(s1.history)})`,
          (s1.history?.[0] || 0) === (s0.history?.[0] || 0) + 1);
        await page.keyboard.press("Control+z");
        await framesDrawn(page, 3, 60000).catch(() => {});
      }
      // 2. A part on its joint dragged and let go: no wash a second after.
      await fitted();
      // Waited for, as a person waits for the model to settle: the undo just
      // above changed the model, so its joints are read again, and the app
      // names its handles at most twice a second and only once they are read
      // (src/ui/grab_drag.gd _tell_page). Read once at once, a busy preview's
      // list was empty (rel-m478).
      const told = async () => {
        for (let k = 0; k < 240; k++) {
          const g = await grab();
          if (g.ready && (g.handles || []).length) return g.handles;
          await page.waitForTimeout(250);
        }
        return [];
      };
      // The one to take: what the card says moves (the shop's door, "play"),
      // or a part on a hinge, click, pin, turntable or axle, or failing those
      // a part that is not one stud's, which a drag now pulls off and carries
      // (#2). The app names only what shows and the first eight it meets, so a
      // person who sees none turns the model (an arrow with nothing selected)
      // and looks again: at the preview's size every one shown was one stud's
      // (rel-m478's alone run).
      const choose = (list) => list.find((h) => h.play)
        || list.find((h) => ["hinge", "click", "pin", "turntable", "axle"].includes(h.kind))
        || list.find((h) => !["3062b", "6141", "4073", "3024", "3070b", "98138", "3005"].includes(h.part));
      let handles = await told();
      let handle = choose(handles);
      for (let turn = 0; turn < 12 && !handle; turn++) {
        await page.keyboard.press("Escape").catch(() => {});
        await page.keyboard.press("ArrowRight").catch(() => {});
        await framesDrawn(page, 4, 60000).catch(() => {});
        await page.waitForTimeout(800);
        handles = await told();
        handle = choose(handles);
      }
      say(`handles: ${handles.map((h) => `${h.part} on its ${h.kind}${h.play ? ` (${h.play})` : ""}`).join(", ")}`);
      if (check(`a part on its joint to take hold of (${handle ? `${handle.part} on its ${handle.kind}` : "none"})`, Boolean(handle))) {
        const h0 = (await state()).history;
        let during = 0;
        await mouseDrag(handle, { x: handle.x + 50, y: handle.y - 30 }, async () => { during = (await state()).tinted || 0; });
        for (let k = 0; k < 120 && ((await grab()).swinging || (await grab()).grabbing); k++) await page.waitForTimeout(250);
        await page.waitForTimeout(1000);
        const s2 = await state();
        await picture("joint_let_go_1s");
        say(`tinted while dragged ${during}, a second after ${s2.tinted}; history ${JSON.stringify(h0)} -> ${JSON.stringify(s2.history)}; "${s2.said}"`);
        check(`a second after it is let go no part is tinted (${s2.tinted})`, s2.tinted === 0);
        if ((s2.history?.[0] || 0) > (h0?.[0] || 0)) {
          await page.keyboard.press("Control+z");
          await framesDrawn(page, 3, 60000).catch(() => {});
        }
      }
      // 3. Move on, the selected part dragged from itself.
      targets = await fitted();
      const part = targets.find((t) => !["3070b", "3024", "6141", "4073", "98138"].includes(t.part)) || targets[0];
      if (check(`a part to move (${part ? `${part.part} #${part.brick}` : "none"})`, Boolean(part))) {
        await click(part);
        const tools = await controls();
        const move = Object.keys(tools).find((k) => /^(studio|tool)_mode_move$/.test(k));
        if (move) await click(tools[move]); else await page.keyboard.press("Shift+X");
        await page.mouse.move(part.x, part.y);
        await framesDrawn(page, 3, 60000).catch(() => {});
        const m0 = await state();
        await picture("move_on");
        let carried = false;
        await mouseDrag(part, { x: part.x + 90, y: part.y }, async () => { carried = Boolean((await state()).carrying); });
        const m1 = await until((s) => !s.carrying, 20);
        await picture("move_dragged");
        const a = m0.chosen?.pose; const b = m1.chosen?.pose;
        say(`Move: ${m0.mode}; before ${JSON.stringify(m0.chosen)} after ${JSON.stringify(m1.chosen)}; view ${JSON.stringify(m0.view)} -> ${JSON.stringify(m1.view)}; "${m1.said}"`);
        // Carried, or slid along an arrow where the press met one (the arrows keep their axis): moved either way.
        say(`in hand while it moved: ${carried}`);
        check(`with Move on, the part pressed and dragged moved (${a && b ? moved3(a, b).toFixed(1) : "?"} LDU), one step`,
          Boolean(a && b) && moved3(a, b) >= 10 && (m1.history?.[0] || 0) === (m0.history?.[0] || 0) + 1);
        check("...the view unturned", JSON.stringify(m0.view?.yaw) === JSON.stringify(m1.view?.yaw)
          && JSON.stringify(m0.view?.pitch) === JSON.stringify(m1.view?.pitch));
      }
    } else {
      // 4. A finger's drag on a part: the audit's, a 1 x 1 on a stud (pulled off and carried, #2).
      const targets = await fitted();
      const part = targets.find((t) => ["3024", "6141", "4073", "3070b", "98138"].includes(t.part)) || targets[0];
      if (check(`a part to tap (${part ? `${part.part} #${part.brick}` : "none"})`, Boolean(part))) {
        await click(part);
        const s0 = await state();
        await picture("tapped");
        let mid = {};
        let held = {};
        await fingerDrag(part, { x: part.x + 80, y: part.y + 10 }, async () => {
          mid = await state(); held = await grab(); await picture("finger_down_moved");
        });
        for (let k = 0; k < 80 && ((await grab()).swinging || (await grab()).grabbing); k++) await page.waitForTimeout(250);
        const s1 = await until((s) => !s.carrying, 20);
        const g1 = await grab();
        await picture("finger_lifted");
        say(`mid-drag carrying ${mid.carrying} ghost ${JSON.stringify(mid.ghost)} grabbing ${held.grabbing}; after carrying ${s1.carrying} grabbing ${g1.grabbing} tinted ${s1.tinted} chosen ${JSON.stringify(s1.chosen)} history ${JSON.stringify(s0.history)} -> ${JSON.stringify(s1.history)} said "${s1.said}"`);
        // Where it was put down, one step, below, is where the finger lifted: it followed the finger.
        check(`while the finger moves the part is in hand (carrying ${mid.carrying}) or held on its joint (${held.grabbing})`,
          Boolean(mid.carrying) || Boolean(held.grabbing));
        check(`the finger lifted, it is put down: nothing in hand or held (carrying ${s1.carrying}, grabbing ${g1.grabbing}), nothing tinted (${s1.tinted})`,
          !s1.carrying && !g1.grabbing && s1.tinted === 0);
        const a = s0.chosen?.pose; const b = s1.chosen?.pose;
        check(`...where the finger lifted (moved ${a && b ? moved(a, b).toFixed(1) : "?"} LDU, or turned on its joint), one step`,
          Boolean(a && b) && (moved(a, b) >= 10 || !square(a, b))
          && (s1.history?.[0] || 0) === (s0.history?.[0] || 0) + 1);
      }
    }
    check(`no script error reached the console (${errors.length}${errors.length ? `: ${errors[0]}` : ""})`, errors.length === 0);
    await context.close().catch(() => {});
  }
} finally {
  await browser.close().catch(() => {});
}
console.log(`\ncadhand_flow: ${failed === 0 ? "passed" : `${failed} FAILED`}  [${Math.round((Date.now() - t0) / 1000)}s]`);
process.exit(failed === 0 ? 0 : 1);
