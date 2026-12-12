// Simple's empty plate in real browsers at 390 points by a finger
// (simplestart6, docs/SIMPLE_MORE.md rungs 9 and 10; the studio's half, each
// value compared, is src/dev/simplestart5_probe.gd):
//
//   node --env-file=.env tools/web/simplestart_flow.mjs --url=http://127.0.0.1:PORT/app --out=DIR --picture=FILE.png
//
// Against a local export behind the relay (node tools/web/relay_server.mjs
// PORT --static=build/web) or a unit's preview (BW_BYPASS), never
// brickworks.diy. In WebKit at 390 x 664 as an iPhone's Safari and in
// Chromium at 390 x 844 as a phone, each signed in as the checks' test
// account:
//
//   1. Simple on the plate the studio opens with: Start from a picture
//      offered, Describe it not (nothing of the person's own to design with);
//   2. Start from a picture tapped, the file chooser answered with --picture:
//      the run's moment and the picture laid in plates, then Undo, the plate
//      empty and the offer back;
//   3. a key pasted in Full's assistant (checked with a stand-in for
//      Anthropic in the page: nothing leaves the browser), back in Simple:
//      Describe it offered; tapped, words typed, Build it: the run held while
//      it is pictured, then the design lands, then Undo.
//
// Pictures go to --out as <engine>_390_<n>_<moment>.png. Prints
// "simplestart: all ok", and exits 1 on any FAIL.
import { caughtUpPicture, clickStill, framesDrawn, launch, START_MS, turnAssistantOn } from "./browser.mjs";
import { mkdirSync } from "node:fs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
if (!args.url || !args.picture) {
  console.error("simplestart_flow: --url=<deployment or relay>/app --picture=FILE");
  process.exit(2);
}
const app = String(args.url).replace(/\/+$/, "").replace(/\/app$/, "") + "/app";
if (/^(?:www\.)?brickworks\.diy$/.test(new URL(app).host)) {
  console.error("simplestart_flow: never on brickworks.diy");
  process.exit(2);
}
const bypass = String(process.env.BW_BYPASS || "");
const withBypass = (address) => bypass
  ? `${address}${address.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`
  : address;
const out = String(args.out || "shots/simplestart");
mkdirSync(out, { recursive: true });
const KEY = "sk-ant-api03-simplestartflow00000000000000000000000000000000";
const WORDS = "a small black wall";
const IPHONE = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) "
  + "Version/18.0 Mobile/15E148 Safari/604.1";
const WAYS = [
  { engine: "webkit", width: 390, height: 664, ratio: 3, agent: IPHONE },
  { engine: "chromium", width: 390, height: 844, ratio: 2 },
].filter((way) => !args.only || String(args.only).split(",").includes(way.engine));
// The design Describe it is answered with: nine black 1 x 4 bricks, three
// courses, as simplestart5_probe's stand-in answers.
const WALL = [];
for (let course = 0; course < 3; course++) {
  for (let n = 0; n < 3; n++) {
    WALL.push({ part: "3010", color: 0, x: 4 * n + (course % 2 ? 2 : 0), y: 3 * course, z: 0, rot: 0 });
  }
}

let failed = 0;
const t0 = Date.now();
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  if (!ok) failed += 1;
  return ok;
};
const say = (what) => console.log(`  --    ${what}`);

// Anthropic, answered in the page: the key's check, then the design, held
// until [release] so the run can be pictured, then "Done." for the rest.
function anthropic(held) {
  const cors = { "access-control-allow-origin": "*", "access-control-allow-headers": "*",
    "access-control-allow-methods": "GET, POST, OPTIONS" };
  const sse = (message) => {
    const events = [{ type: "message_start", message: { ...message, content: [], stop_reason: null } }];
    message.content.forEach((block, index) => {
      if (block.type === "text") {
        events.push({ type: "content_block_start", index, content_block: { type: "text", text: "" } });
        events.push({ type: "content_block_delta", index, delta: { type: "text_delta", text: block.text } });
      } else {
        events.push({ type: "content_block_start", index, content_block: { ...block, input: {} } });
        events.push({ type: "content_block_delta", index,
          delta: { type: "input_json_delta", partial_json: JSON.stringify(block.input) } });
      }
      events.push({ type: "content_block_stop", index });
    });
    events.push({ type: "message_delta", delta: { stop_reason: message.stop_reason, stop_sequence: null },
      usage: { output_tokens: 40 } });
    events.push({ type: "message_stop" });
    return events.map((e) => `event: ${e.type}\ndata: ${JSON.stringify(e)}\n\n`).join("");
  };
  return async (route) => {
    const request = route.request();
    if (request.method() === "OPTIONS") return route.fulfill({ status: 204, headers: cors });
    if (request.url().includes("/v1/models")) {
      return route.fulfill({ status: 200, headers: { ...cors, "content-type": "application/json" },
        body: JSON.stringify({ data: [{ type: "model", id: "claude-opus-5-5" }], has_more: false }) });
    }
    const body = JSON.parse(request.postData() || "{}");
    const designing = (body.tools || []).some((t) => t.name === "submit_design") && !held.answered;
    held.asked += 1;
    const message = { id: `msg_flow_${held.asked}`, type: "message", role: "assistant", model: body.model || "",
      usage: { input_tokens: 100, output_tokens: 40 } };
    if (designing) {
      held.answered = true;
      held.designing = true;
      while (!held.release) await new Promise((done) => setTimeout(done, 250));
      message.content = [{ type: "tool_use", id: "toolu_flow_1", name: "submit_design",
        input: { name: "A wall", description: "a black wall", bricks: WALL } }];
      message.stop_reason = "tool_use";
    } else {
      message.content = [{ type: "text", text: "Done." }];
      message.stop_reason = "end_turn";
    }
    return route.fulfill({ status: 200,
      headers: { ...cors, "content-type": body.stream ? "text/event-stream" : "application/json" },
      body: body.stream ? sse(message) : JSON.stringify(message) }).catch(() => {});
  };
}

for (const way of WAYS) {
  const tag = `${way.engine}_${way.width}`;
  console.log(`\n${way.width} x ${way.height} in ${way.engine}, by a finger`);
  const browser = await launch({ quiet: true, engine: way.engine });
  try {
    const context = await browser.newContext({ viewport: { width: way.width, height: way.height },
      deviceScaleFactor: way.ratio, isMobile: true, hasTouch: true,
      ...(way.agent ? { userAgent: way.agent } : {}) });
    const page = await context.newPage();
    const held = { asked: 0, answered: false, designing: false, release: false };
    await page.route(/^https:\/\/api\.anthropic\.com\//, anthropic(held));
    const errors = [];
    page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
    page.on("console", (m) => {
      if (/SCRIPT ERROR|Parse Error|USER ERROR/.test(m.text())) errors.push(m.text().slice(0, 300));
    });
    let shot = 0;
    const picture = async (what) => {
      shot += 1;
      const file = `${out}/${tag}_${String(shot).padStart(2, "0")}_${what}.png`;
      await caughtUpPicture(page, { path: file, timeout: START_MS }).catch(() => {});
      say(`picture ${file}`);
    };
    const read = (expression) => page.evaluate(expression).catch(() => null);
    const state = async () => (await read(() => window.brickworksState || {})) || {};
    const controls = async () => (await read(() => window.brickworksControls || {})) || {};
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
      await page.touchscreen.tap(at.x, at.y);
      await page.waitForTimeout(700);
    };
    const press = async (name, seconds = 30) => Boolean(await clickStill(page, name,
      { find: (n) => where(n, seconds), optional: true, act: tapAt }));
    const bricks = async () => Number((await state()).bricks || 0);
    const use = async (controlsWanted) => {
      await page.evaluate((c) => { window.brickworksUseControls = c; }, controlsWanted);
      return until(async () => (await state()).controls === controlsWanted, 60);
    };

    await page.goto(withBypass(app), { waitUntil: "domcontentloaded", timeout: 120000 });
    const up = await until(async () => {
      const s = await state();
      return s.controls && (s.awaited || 0) === 0 ? s : null;
    }, START_MS / 1000);
    if (!check("the studio came up", Boolean(up))) {
      await picture("never_up");
      continue;
    }
    await framesDrawn(page, 3);

    // 1. Simple on the plate the studio opens with.
    check("Simple chosen", Boolean(await use("simple")));
    const offered = await where("simple_from_picture", 60);
    await page.waitForTimeout(1500);
    await picture("offer");
    check(`Start from a picture offered on the empty plate (${await bricks()} parts)`, Boolean(offered));
    check("Describe it not offered: nothing of the person's own to design with",
      !(await controls()).simple_describe);

    // 2. Start from a picture.
    const chooser = page.waitForEvent("filechooser", { timeout: 60000 }).catch(() => null);
    await press("simple_from_picture");
    const asked = await chooser;
    if (check("Start from a picture opens the file chooser", Boolean(asked))) {
      await asked.setFiles(String(args.picture));
      await page.waitForTimeout(300);
      await picture("picture_reading");
      const laid = await until(async () => ((await bricks()) >= 20 ? bricks() : null), 120);
      await page.waitForTimeout(1500);
      await picture("picture_landed");
      check(`the picture laid in plates (${laid || 0})`, Boolean(laid));
      check("...the offers aside", !(await controls()).simple_from_picture);
      await press("simple_undo");
      const gone = await until(async () => ((await bricks()) === 0 ? true : null), 30);
      const back = await where("simple_from_picture", 20);
      await page.waitForTimeout(1500);
      await picture("picture_undone");
      check(`Undo takes it back: the plate empty (${await bricks()}) and the offer back`, Boolean(gone && back));
    }

    // 3. A key of the person's own, then Describe it.
    // The assistant shown as a person shows it: the notice that offers it,
    // its button in the phone's top bar, and only then Settings (on an
    // iPhone's 664 points Settings put its choice under the fold).
    check("Full chosen for the assistant", Boolean(await use("full")));
    const offer = await where("offer_show", 5);
    if (offer) await tapAt(offer);
    let key = await where("key_field", 10);
    if (!key) {
      const button = await where("phone_assistant", 10);
      if (button) await tapAt(button);
      key = await where("key_field", 15);
    }
    if (!key) {
      await turnAssistantOn(page).catch(() => false);
      await page.keyboard.press("Escape");
      const button = await where("phone_assistant", 10);
      if (button) await tapAt(button);
      key = await where("key_field", 20);
    }
    if (!check("the assistant's key field", Boolean(key))) {
      await picture("no_key_field");
    } else {
      await press("key_field");
      await page.keyboard.type(KEY, { delay: 10 });
      await press("use_key");
      const taken = await until(async () => Boolean((await controls()).brief) || null, 60);
      check("the key taken (checked with the stand-in)", Boolean(taken));
      check("Simple chosen again", Boolean(await use("simple")));
      const describe = await where("simple_describe", 30);
      await page.waitForTimeout(1500);
      await picture("describe_offered");
      check("Describe it offered with the person's own key", Boolean(describe));
      if (describe && (await press("simple_describe"))) {
        const field = await where("simple_describe_words", 20);
        if (check("Describe it opens its field", Boolean(field))) {
          await tapAt(field);
          await page.keyboard.type(WORDS, { delay: 30 });
          await page.waitForTimeout(800);
          await picture("describe_field");
          await press("simple_describe_go");
          const running = await until(async () => (held.designing && (await controls()).simple_stop_run) || null, 60);
          await page.waitForTimeout(1000);
          await picture("describe_running");
          check("Build it: the run under way, Stop shown, its answer held", Boolean(running));
          held.release = true;
          // Landed once the run has ended, Stop gone: its parts down while
          // it still works on them are not the end (the first run pressed
          // Undo at 9 parts, "working", Undo dimmed).
          const built = await until(async () => (!(await controls()).simple_stop_run
            && (await bricks()) >= WALL.length ? bricks() : null), 240);
          await page.waitForTimeout(2000);
          await picture("describe_landed");
          check(`the design lands, the run ended (${built || 0} parts)`, Boolean(built));
          await press("simple_undo");
          const empty = await until(async () => ((await bricks()) === 0 ? true : null), 30);
          await page.waitForTimeout(1500);
          await picture("describe_undone");
          check(`Undo takes it back (${await bricks()} parts)`, Boolean(empty));
        }
      }
    }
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
console.log(failed ? `\nsimplestart: ${failed} FAILED` : "\nsimplestart: all ok");
process.exit(failed ? 1 : 0);
