// The wheel and the trackpad over the model, as each device sends them, in a
// real browser.
//
//   node --env-file=.env tools/web/wheel_flow.mjs --url=http://127.0.0.1:PORT/index.html
//        [--out=DIR] [--sizes=1440x900,900x700] [--layers=full,simple] [--table]
//
// The owner, 12-09: "make sure you didn't break the mouse scrollwheel and
// touchpad zoom features, feels like it's not working anymore". A browser
// sends both as wheel events, which the app reads apart (WheelKind): a mouse
// notch zooms toward the pointer, a pinch (a wheel with ctrl, as every
// browser reports one) zooms, two fingers turn, Shift slides (Settings ›
// Navigation). So each device's own events are sent where a person's pointer
// would be over the model: its middle, near each edge, and over each thing
// that floats over it (the view cube, the steps strip, the notices, Simple's
// round buttons...), in Full and Simple, at a desk's size and a narrow
// window's. Through CDP, as the browser's own input, never a script's event,
// except Firefox's notch in lines, which no Chromium sends (deltaMode 1 is
// made in the page and given to what is under the pointer).
//
// What each did is read from the app (brickworksState.view: the distance,
// turn, tilt and focus it is going to). A wheel over a control that scrolls
// is that control's and is not asked about; one over a control that does
// not scroll is the model's, as over the model itself. A pinch is never the
// browser's page zoom: its event must be cancelled where it lands.
//
// --table prints device x place: what happened, and fails nothing; without
// it every mouse notch and pinch must zoom, every two-finger swipe must turn,
// and every pinch must be cancelled. "wheel: all ok", exit 1 on any FAIL.
import { mkdirSync, writeFileSync } from "node:fs";
import { askApp, launch, START_MS } from "./browser.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = String(args.url || "");
if (!url || /brickworks\.diy/.test(url)) {
  console.error("wheel_flow: --url=<a local export or a preview>/app (never brickworks.diy)");
  process.exit(2);
}
const bypass = args.bypass || process.env.BW_BYPASS || "";
const first = bypass
  ? `${url}${url.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`
  : url;
const out = String(args.out || "shots/wheel");
const sizes = String(args.sizes || "1440x900,900x700").split(",").map((s) => s.split("x").map(Number));
const layers = String(args.layers || "full,simple").split(",");
const tableOnly = Boolean(args.table);
mkdirSync(out, { recursive: true });

// Each device as it reaches a page. `steps` events `gap` ms apart, each
// [deltaX, deltaY] toward zooming in (or swiping up); `ctrl` as a pinch
// carries it; `lines` for deltaMode 1. What it should do: "zoom" or "turn".
const DEVICES = [
  // A mouse's notch in Chrome, Edge and Safari on Windows and Linux: 100 a
  // notch, 120 at some scales.
  { name: "mouse notch", steps: 2, gap: 180, delta: [0, -100], wants: "zoom" },
  { name: "mouse notch 120", steps: 2, gap: 180, delta: [0, -120], wants: "zoom" },
  // Firefox on Windows and Linux: three lines a notch.
  { name: "notch in lines", steps: 2, gap: 180, delta: [0, -3], lines: true, wants: "zoom" },
  // A mouse's notch in Chrome and Safari on a Mac: macOS's tenth of a line,
  // 4.000244140625 pixels, a whole number of them a notch (Mapbox GL reads
  // a wheel so). WheelKind read it as a trackpad until zoomfix.
  { name: "mac mouse notch", steps: 2, gap: 180, delta: [0, -4.000244140625], wants: "zoom" },
  // A mouse that scrolls finely (a free-spinning or high-resolution wheel):
  // small whole deltas, straight up and down, twelve of 8 a notch's worth.
  // Six were a 4% zoom, which Simple's settling of the view could hide at
  // a narrow window's edge.
  { name: "fine mouse", steps: 12, gap: 30, delta: [0, -8], wants: "zoom" },
  // A Mac trackpad's two fingers: a dense run of small fractional deltas,
  // never quite straight.
  { name: "trackpad swipe", steps: 14, gap: 16, delta: [0.37, -3.42], fractional: true, wants: "turn" },
  // A trackpad's pinch, as Chrome, Edge and Firefox send it: ctrl held,
  // small fractional deltas. Fourteen of 2.37 are a pinch to 2^(0.02 x
  // 33.2) = 1.58 times; a notch an event zoomed 1.12^14 = 4.9 times.
  { name: "trackpad pinch", steps: 14, gap: 16, delta: [0, -2.37], ctrl: true, wants: "zoom", most: 2.5 },
];

let failed = 0;
function check(what, ok) {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
  return ok;
}
const rows = [];

const browser = await launch({ quiet: true });
for (const [width, height] of sizes) {
  for (const layer of layers) {
    const label = `${width}x${height} ${layer}`;
    console.log(`\n${label}`);
    const page = await browser.newPage({ viewport: { width, height } });
    const cdp = await page.context().newCDPSession(page);
    await page.goto(first, { waitUntil: "domcontentloaded", timeout: START_MS });
    const state = () => page.evaluate(() => window.brickworksState || {});
    const until = async (test, seconds) => {
      for (const end = Date.now() + seconds * 1000; Date.now() < end;) {
        const got = await test().catch(() => null);
        if (got) return got;
        await page.waitForTimeout(500);
      }
      return null;
    };
    const up = await until(async () => {
      const s = await state();
      const c = await page.evaluate(() => window.brickworksControls || {});
      return s.view && s.controls && c.view && (s.awaited || 0) === 0 ? s : null;
    }, START_MS / 1000);
    if (!check(`${label}: the studio came up`, Boolean(up))) {
      await page.screenshot({ path: `${out}/${width}x${height}_${layer}_never_up.png` }).catch(() => {});
      await page.close();
      continue;
    }
    // Whatever a first visit opens over the model put away, as a person
    // would close it.
    for (let n = 0; n < 2; n += 1) { await page.keyboard.press("Escape"); await page.waitForTimeout(600); }
    if (layer !== (up.controls || "full")) {
      await page.evaluate((c) => { window.brickworksUseControls = c; }, layer);
      if (!check(`${label}: ${layer} chosen`, Boolean(await until(async () => (await state()).controls === layer, 60)))) {
        await page.close();
        continue;
      }
    }
    await page.waitForTimeout(4000);
    // Every wheel the page heard, where it landed and whether it was
    // cancelled there (a ctrl wheel not cancelled is the browser's zoom).
    await page.evaluate(() => {
      window.__wheelSeen = [];
      window.addEventListener("wheel", (e) => {
        window.__wheelSeen.push({ ctrl: e.ctrlKey, kept: e.defaultPrevented,
          on: (e.target && (e.target.id || e.target.tagName)) || "?" });
      }, { passive: true });
    });

    const layout = (await askApp(page, "Layout", { seconds: 15 })) || {};
    const controls = await page.evaluate(() => window.brickworksControls || {});
    const room = layout.view && layout.view[2] > 0 ? layout.view
      : [controls.view.x - controls.view.w / 2, controls.view.y - controls.view.h / 2, controls.view.w, controls.view.h];
    const [vx, vy, vw, vh] = room;
    const inside = (x, y) => x > vx + 2 && x < vx + vw - 2 && y > vy + 2 && y < vy + vh - 2;
    const places = [
      { name: "middle", x: vx + vw / 2, y: vy + vh / 2 },
      { name: "left edge", x: vx + 24, y: vy + vh / 2 },
      { name: "right edge", x: vx + vw - 24, y: vy + vh / 2 },
      { name: "top edge", x: vx + vw / 2, y: vy + 24 },
      { name: "bottom edge", x: vx + vw / 2, y: vy + vh - 24 },
    ];
    // What floats over the model: the panels the layout names inside its
    // rectangle, then the named controls whose middles are and that are in
    // none of those panels (the cube's dozen buttons are the cube's).
    const panels = [];
    for (const [name, r] of Object.entries(layout.panels || {})) {
      if (!Array.isArray(r) || r[2] <= 0 || r[3] <= 0) continue;
      const x = r[0] + r[2] / 2;
      const y = r[1] + r[3] / 2;
      if (inside(x, y) && r[2] < vw * 0.9 && r[3] < vh * 0.9) {
        places.push({ name: `over ${name}`, x, y });
        panels.push(r);
      }
    }
    const inPanel = (x, y) => panels.some((r) => x >= r[0] && x <= r[0] + r[2] && y >= r[1] && y <= r[1] + r[3]);
    for (const [name, c] of Object.entries(controls)) {
      if (name === "view" || !c || !Number.isFinite(c.x) || c.clipped) continue;
      if (!inside(c.x, c.y) || inPanel(c.x, c.y)) continue;
      places.push({ name: `over ${name}`, x: c.x, y: c.y });
    }
    // And beside the model, a panel's list, which keeps the wheel for its
    // own scrolling (the owner, 10-10: scrolling a panel moved the model).
    const beside = Object.entries(layout.panels || {}).find(([name, r]) => /^(parts|right_column)$/.test(name)
      && Array.isArray(r) && r[2] > 40 && r[3] > 120 && !inside(r[0] + r[2] / 2, r[1] + r[3] / 2));
    if (beside) {
      const r = beside[1];
      places.push({ name: `beside, the ${beside[0]} panel`, x: r[0] + r[2] / 2, y: r[1] + r[3] * 0.6, kept: true });
    }
    console.log(`  the model's room ${vx},${vy} ${vw}x${vh}; ${places.length} places`);
    await page.screenshot({ path: `${out}/${width}x${height}_${layer}.png` }).catch(() => {});

    const view = async () => ((await state()).view || {});
    // Read after the app has told the page again since the act.
    async function after(was) {
      for (let n = 0; n < 40; n += 1) {
        await page.waitForTimeout(100);
        const s = await state();
        if ((s.now || 0) > was) return s.view || {};
      }
      return view();
    }
    let sign = 1;
    for (const place of places) {
      const x = Math.round(place.x);
      const y = Math.round(place.y);
      const under = await page.evaluate(({ x, y }) => {
        const el = document.elementFromPoint(x, y);
        return el ? (el.id || el.tagName) : "-";
      }, { x, y });
      for (const device of DEVICES) {
        // Each device's reading settles before the next: a swipe is
        // believed for a moment after it (WheelKind.STICKY_MS).
        await page.mouse.move(x - 3, y - 2);
        await page.mouse.move(x, y);
        await page.waitForTimeout(1700);
        const before = await view();
        const was = (await state()).now || 0;
        const heard = await page.evaluate(() => window.__wheelSeen.length);
        for (let n = 0; n < device.steps; n += 1) {
          const [dx, dy] = device.delta.map((d) => d * sign * (device.fractional ? 1 + (n % 3) * 0.13 : 1));
          if (device.lines) {
            await page.evaluate(({ x, y, dx, dy }) => {
              const target = document.elementFromPoint(x, y) || document.body;
              target.dispatchEvent(new WheelEvent("wheel", { deltaX: dx, deltaY: dy, deltaMode: 1,
                clientX: x, clientY: y, bubbles: true, cancelable: true, composed: true }));
            }, { x, y, dx, dy });
          } else {
            await cdp.send("Input.dispatchMouseEvent", { type: "mouseWheel", x, y, deltaX: dx, deltaY: dy,
              modifiers: device.ctrl ? 2 : 0, pointerType: "mouse" });
          }
          await page.waitForTimeout(device.gap);
        }
        await page.waitForTimeout(500);
        const now = await after(was);
        const wheels = await page.evaluate((from) => window.__wheelSeen.slice(from), heard);
        const zoomed = Math.abs((now.distance || 0) - (before.distance || 0)) / Math.max(before.distance || 1, 1);
        const turned = Math.abs((now.yaw || 0) - (before.yaw || 0)) + Math.abs((now.pitch || 0) - (before.pitch || 0));
        const slid = Math.hypot(...[0, 1, 2].map((i) => ((now.focus || [])[i] || 0) - ((before.focus || [])[i] || 0)));
        const did = zoomed > 0.03 ? ((now.distance < before.distance) === (sign > 0) ? "zoom" : "zoom (wrong way)")
          : turned > 0.02 ? "turn" : slid > 1 ? "slide" : "nothing";
        const uncancelled = device.ctrl ? wheels.filter((w) => w.ctrl && !w.kept).length : 0;
        const ratio = Math.max(now.distance, before.distance) / Math.max(Math.min(now.distance, before.distance), 1e-6);
        const wants = place.kept ? "nothing" : device.wants;
        const overshot = device.most && did === "zoom" && ratio > device.most;
        rows.push({ size: `${width}x${height}`, layer, place: place.name, device: device.name, did,
          wants, under, uncancelled, events: wheels.length, ratio: Number(ratio.toFixed(3)),
          distance: [Number(before.distance).toFixed(0), Number(now.distance).toFixed(0)] });
        const said = `${label} ${device.name} at ${place.name} (${x},${y}; ${under}): ${did}`
          + `${did === "zoom" ? ` x${ratio.toFixed(2)}` : ""}${overshot ? ` (past x${device.most})` : ""}`
          + `${uncancelled ? `, ${uncancelled} of ${wheels.length} not cancelled: the browser's page zoom` : ""}`;
        if (tableOnly) console.log(`  --    ${said}`);
        else check(said, did === wants && uncancelled === 0 && !overshot);
        // Back the other way next time, so the view stays near where it was
        // and a tilt never rests on its stop.
        sign = -sign;
      }
    }
    await page.close();
  }
}
await browser.close();
writeFileSync(`${out}/wheel.json`, JSON.stringify(rows, null, 1));
// The table: device across, place down, for each size and layer.
const lines = [];
for (const key of [...new Set(rows.map((r) => `${r.size} ${r.layer}`))]) {
  lines.push(`\n${key}`);
  const mine = rows.filter((r) => `${r.size} ${r.layer}` === key);
  lines.push(["place", ...DEVICES.map((d) => d.name)].join(" | "));
  for (const place of [...new Set(mine.map((r) => r.place))]) {
    lines.push([place, ...DEVICES.map((d) => {
      const r = mine.find((m) => m.place === place && m.device === d.name);
      return r ? `${r.did}${r.did === "zoom" ? ` x${r.ratio.toFixed(2)}` : ""}${r.uncancelled ? " +pagezoom" : ""}`
        + `${r.did === r.wants ? "" : " !"}` : "-";
    })].join(" | "));
  }
}
writeFileSync(`${out}/table.txt`, lines.join("\n") + "\n");
console.log(lines.join("\n"));
console.log(failed ? `\nwheel: ${failed} FAILED` : "\nwheel: all ok");
process.exit(failed ? 1 : 0);
