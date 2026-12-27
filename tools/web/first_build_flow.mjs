// Build your first model in a real browser, as a stranger meets it (uxaudit8 #1, uxfixR): a first visit to
// /app, signed out, in a person's browser; Welcome, Build your first model; then what the card says, part by part: the part's
// tile in Parts, white, and the part put down by a click on the glow's middle, where the app says the glow is
// drawn (window.brickworksState.guide.glow), as a person aims at it. No browser check walked the guided build
// before: newtab, doctabs and devicewalk press its Skip, first_build_probe walks it in Godot's own window.
//
//   tools/export.sh web
//   set -a; . ./.env; set +a
//   node tools/web/relay_server.mjs PORT --static=build/web &
//   node tools/web/first_build_flow.mjs --url=http://127.0.0.1:PORT --out=DIR
//   ... --sizes=1024x768:light,1440x900:dark   (the default: uxaudit8's stranger at 1024 light, and 1440)
//   ... --parts=2                              parts put down at each size (the default)
//   ... --skip-at=1                            Skip pressed at part 1 instead, nothing down yet (uxaudit9 #1)
//   ... --walk                                 first, uxaudit8's walk's own presses, for the record (below)
//   ... --to-end                               also the whole house at 1440 dark to its Save card (uxaudit10 #1)
//   ... --to-end --end-size=1024x768:light --lang=de   uxaudit11's German sharer: the house named in German, the
//                                              keep's pause waited on the Save card, which only its own Save turns;
//                                              Share it keeps the house saved, Copy link the panel's primary;
//                                              the end card waits behind the panel, its Done brings the card
//                                              back with Put it in the village, Keep building ends it (uxaudit14 #2)
//   ... --to-end --village --end-size=390x844:light   the village's real sign-in path (village2), behind a relay
//                                              started --live-db: on the end card Put it in the village, signed
//                                              out; the door asks for the account; a throwaway's address and its
//                                              code typed (the code minted as every flow's, sent nowhere) after
//                                              --mail-wait=50 s at the mail, past the end card's own 45 s (the card
//                                              still up, uxaudit13 #1); the card says "no. N" and asks the name on
//                                              the plot, typed and saved (#3); /village?house=N&tests=1 rings the
//                                              house and credits that name (a check's account lives in the test
//                                              village); the studio opened again, Welcome back leads with the house
//                                              (#4). villagedoor: the door shows the street first (its
//                                              picture over "Plot no. N is free: sign in…", the card behind it
//                                              "door", saying nothing of putting it in), and the code typed sends
//                                              share.village_place with no other press.
//   ... --to-end --village-back                 a sign-in that takes the page away (villagedoor): at the door,
//                                              Sign in with orangecheck (the act kept for the tab), then the
//                                              site's sign-in stood in for (a minted session) and /app again:
//                                              the house's card back, placing it with no press. The account is erased at the end,
//                                              with everything of it, as Delete account erases one (api/_erase.js),
//                                              and nothing of it left is read back, read-only
//
// At each size, in a browser of its own with nothing kept:
//   1. the welcome's first door: the card says "Part 1 of 9", its glow drawn on the plate;
//   2. each part: the tile its card names pressed until the hand holds it, white when it asks, then the
//      glow's middle clicked: the part goes down there and, within 10 s, the card says the next part
//      ("Part 2 of 9") with its glow drawn, the guide running (never ended, never skipped);
//   3. Skip ("Skip guide") 80 px or more from the glow at every part (FirstBuild.Callout.MIN_AWAY);
//   4. Skip pressed: ended in one press, kept as skipped, the card saying so with Bring it back for 10 s
//      (FirstBuild._offer_back); Bring it back pressed: the guide again at the part it was at; that part put
//      down on its glow, and within 10 s the card says the next part (uxaudit9 #1). The 10 s (and Skip's
//      question's 12) are the person's, on the app's clock (state.guide.back_left, back_ended, ask_left,
//      ask_ended; FirstBuild._seen): from the first frame they are seen, a busy box's long frame 50 ms of them
//      at most. An offer whose time ran out on it before this check's click landed is said, not failed;
//      one taken by anything else fails;
//   5. pictures of each step in --out.
// --walk (1024 x 768, light): before the checks, the presses uxaudit8's walk made to put part 1 down, round a
// point 130 px left of Skip (110 px left, then right, then under...). Which press did what is said, and
// whether the guide ended there as skipped: that walk's second press, 20 px left of Skip's middle, is on
// Skip, and its "the card goes with the first brick" was its own press. Not a check: the record.
//
// Exits 1 on any FAIL.
import { caughtUp, clickStill, framesDrawn, launch } from "./browser.mjs";
import { takenDownAtEnd } from "./take_down.mjs";
import { STORAGE_KEY, mintCode, mintSession, ownAccount } from "./session.mjs";
import { mkdirSync } from "node:fs";
import { cpus, loadavg } from "node:os";
import path from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = String(args.url || "http://127.0.0.1:15970").replace(/\/+$/, "").replace(/\/(app|index\.html)$/, "");
if (/(^|\.)brickworks\.diy$/i.test(new URL(site).hostname)) throw new Error("first_build_flow: never against brickworks.diy");
const out = path.resolve(String(args.out || "shots/first_build"));
mkdirSync(out, { recursive: true });
const bypass = String(args.bypass || process.env.BW_BYPASS || "");
const headers = bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};
// --sizes=none: no first-visit walks, only what --to-end asks (village2's --village runs).
const SIZES = args.sizes === "none" ? [] : String(args.sizes || "1024x768:light,1440x900:dark").split(",");
const PARTS = Math.max(1, Math.min(6, Number(args.parts || 2)));
// --skip-at=N: Skip pressed at part N, the parts before it put down first (uxaudit9's stranger pressed it at
// part 1, nothing down yet); by default after the --parts put down.
const LOOP = args["skip-at"] ? Math.max(0, Math.min(6, Number(args["skip-at"]) - 1)) : PARTS;
const NEXT_S = 10;
// --lang=de: the person's language, as the site's links ask (?lang=); the guided house is named in it
// (uxaudit11 #7: a German guide built "My first house", and its link said so).
const LANG = /^(de|fr|es)$/.test(String(args.lang || "")) ? String(args.lang) : "";
const HOUSE = { de: "Mein erstes Haus", fr: "Ma première maison", es: "Mi primera casa" }[LANG] || "My first house";
// --end-size=1024x768:light: the size --to-end walks at (1440 x 900 dark by default).
const [END_SIZE, END_THEME = "dark"] = String(args["end-size"] || "1440x900:dark").split(":");
const [END_W, END_H] = END_SIZE.split("x").map(Number);
// The studio keeps a person's build by its name after 12 s still (KeepByName.STILL_S), looking every 2 s.
const KEEP_PAUSE_MS = 16000;
// --roof=CODE --own=door|window|chimney|flowers: what --to-end chooses at the two last steps (yourhouse), blue
// and a door by default: the house the person's own, so each walk's house is told from another's.
const ROOF = [4, 1, 2, 70, 72, 14].includes(Number(args.roof)) ? Number(args.roof) : 1;
const OWN = ["door", "window", "chimney", "flowers"].includes(String(args.own)) ? String(args.own) : "door";
// The guide's steps on the page (FirstBuild.page_state): parts 1 to 8, the roof 9, the part of their own 10,
// Save 11, the end 12.
const END_STEP = 12;

let failed = 0;
const t0 = Date.now();
function check(what, ok, detail = "") {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}${!ok && detail ? `  (${detail})` : ""}  [${Math.round((Date.now() - t0) / 1000)}s]`);
  if (!ok) failed += 1;
  return ok;
}

const links = takenDownAtEnd();
const browser = await launch({ signedOut: true });

// A first visit at [width] x [height] in [theme]: the studio up, the welcome's doors drawn.
// [lang]: the person's language (?lang=), "" for the browser's (English here).
async function firstVisit(width, height, theme, tag, lang = "") {
  // Nothing kept, the theme the system's (System, the app's default): a stranger's browser says only whether it
  // is light or dark, and the studio follows it (ThemeChoice).
  const context = await browser.newContext({ viewport: { width, height }, extraHTTPHeaders: headers,
    colorScheme: theme === "light" ? "light" : "dark" });
  const page = await context.newPage();
  page.on("pageerror", (e) => console.log(`  [${tag}] pageerror ${String(e).slice(0, 160)}`));
  // The address a person opens, /app (the site's links add ?lang=), in a person's browser (browser.mjs launch()).
  await page.goto(`${site}/app${lang ? `?lang=${lang}` : ""}`, { waitUntil: "domcontentloaded", timeout: 180000 });
  const controls = async () => (await page.evaluate(() => window.brickworksControls || {}).catch(() => ({}))) || {};
  const state = async () => (await page.evaluate(() => window.brickworksState || {}).catch(() => ({}))) || {};
  const guide = async () => (await state()).guide || {};
  const until = async (read, test, seconds) => {
    const end = Date.now() + seconds * 1000;
    for (;;) {
      const now = await read();
      if (test(now)) return now;
      if (Date.now() > end) return null;
      await page.waitForTimeout(250);
    }
  };
  const where = (name, seconds = 30) => until(controls, (c) => c[name], seconds).then((c) => (c ? c[name] : null));
  // The pointer brought over it, then a click where it is drawn now.
  const pressAt = async (at) => {
    await page.mouse.move(at.x - 12, at.y + 8);
    await page.mouse.move(at.x, at.y, { steps: 4 });
    await framesDrawn(page, 3);
    await page.mouse.click(at.x, at.y);
    await framesDrawn(page, 4);
  };
  // Where the app tells it at two tellings that agree (browser.mjs clickStill): read once under load, End guide's
  // place was the card's before the question laid it out again, and the click ended nothing (personflows, 12-12).
  const press = async (name, seconds = 30) => Boolean(await clickStill(page, name,
    { find: (n) => where(n, seconds), optional: true, act: pressAt }));
  let n = 0;
  const shot = async (what) => {
    n += 1;
    await framesDrawn(page, 3).catch(() => {});
    await page.screenshot({ path: path.join(out, `${tag}_${String(n).padStart(2, "0")}_${what}.png`), timeout: 300000 }).catch(() => {});
  };
  const door = await where("welcome_guide", 300);
  return { context, page, controls, state, guide, until, where, press, pressAt, shot, door, lang };
}

// The hand ready for part [k]'s step as the card asks: the part from its tile, then white.
// In another language (v.lang) the card's words are not read: the part and colour by the house's plan
// (FirstBuild.HOUSE: four white 2 x 4 bricks, then four red 2 x 2 slopes).
async function ready(v, k) {
  const g = await v.guide();
  const roof = (g.step || k) > 4;
  const want = (v.lang ? roof : /Slope/i.test(g.words || "")) ? "3039" : "3001";
  // On a phone (village2) what the card rings there (FirstBuild._target): Parts on the bar until its sheet is up,
  // then the tile; the colour in the part's own row or the sheet's list, else Colour.
  const phone = Boolean((await v.controls()).phone_parts);
  for (let tries = 0; tries < 4; tries++) {
    const now = await v.guide();
    if ((!v.lang && !phone && !/Parts|tile/i.test(now.words || "")) || now.lesson !== "pick") break;
    const named = await v.controls();
    if (phone && !named[`parts_tile_${want}`] && !named.phone_sheet_parts) {
      await v.press("phone_parts", 10);
      await v.until(v.controls, (c) => c[`parts_tile_${want}`], 10);
    }
    await v.press(`parts_tile_${want}`, 10);
    await v.until(v.guide, (s) => s.lesson !== "pick", 6);
  }
  for (let tries = 0; tries < 3; tries++) {
    const now = await v.guide();
    if (now.lesson !== "colour") break;
    const red = v.lang ? (now.step || k) > 4 : /red/i.test(now.words || "");
    if (phone) {
      const code = red ? 4 : 15;
      const named = await v.controls();
      const own = named[`phone_part_colour_${code}`];
      const listed = named[`phone_swatch_${code}`];
      const pick = own && (!listed || own.y <= listed.y) ? `phone_part_colour_${code}` : listed ? `phone_swatch_${code}` : "phone_colour";
      await v.press(pick, 10);
    } else await v.press(red ? "parts_hand_colour4" : "parts_hand_colour15", 10);
    await v.until(v.guide, (s) => s.lesson !== "colour", 6);
  }
  // Turned as the card asks, a press of R at a time (part 3 lies across): the hand put down unturned there was
  // refused, and the check after Bring it back failed on the part's turn, not on the guide.
  // Each R waited for until the app has heard it (the hand's turns left, or the lesson, changed): at load 69 one
  // took over the 4 s once allowed, a second R went after it, and the late turn moved the guide on under Skip's
  // question, so End guide pressed nothing (personflows, 12-12).
  for (let tries = 0; tries < 4; tries++) {
    const now = await v.guide();
    if (now.lesson !== "turn") break;
    if (phone) await v.press("phone_turn", 10);
    else await v.page.keyboard.press("r");
    await v.until(v.guide, (s) => s.lesson !== "turn" || (s.hand || {}).turns_left !== (now.hand || {}).turns_left, 30);
  }
  return v.guide();
}

if (args.walk) {
  console.log("\n== the record: uxaudit8's walk's presses round the card, 1024 x 768 light");
  const v = await firstVisit(1024, 768, "light", "walk_1024_light");
  if (v.door && await v.press("welcome_guide")) {
    await v.until(v.guide, (g) => g.step === 1 && g.glow && g.glow.w, 60);
    const g = await ready(v, 1);
    const skip = (await v.controls()).first_build_skip;
    console.log(`  --    the card says "${g.words}"; Skip at ${skip ? `${skip.x}, ${skip.y} (${skip.w} x ${skip.h})` : "none"}; the glow at ${g.glow ? `${g.glow.x}, ${g.glow.y}` : "none"}`);
    if (skip) {
      const cx = skip.x - 130;
      for (const [r, a] of [[110, Math.PI], [110, 0], [110, Math.PI / 2]]) {
        const p = { x: Math.round(cx + r * Math.cos(a)), y: Math.round(skip.y + r * Math.sin(a)) };
        const b0 = (await v.state()).bricks || 0;
        await v.page.mouse.move(p.x, p.y, { steps: 3 });
        await v.page.waitForTimeout(200);
        await v.page.mouse.click(p.x, p.y);
        await v.page.waitForTimeout(1500);
        const s = await v.state();
        const onSkip = Math.abs(p.x - skip.x) <= skip.w / 2 && Math.abs(p.y - skip.y) <= skip.h / 2;
        console.log(`  --    press at ${p.x}, ${p.y}${onSkip ? " (inside Skip's box)" : ""}: parts ${b0} -> ${s.bricks || 0}, `
          + `guide step ${(s.guide || {}).step}, kept "${(s.guide || {}).kept}"`);
        if ((s.bricks || 0) > b0) break;
      }
      await v.shot("after_the_walks_presses");
    }
  } else console.log("  --    no welcome door");
  await v.context.close().catch(() => {});
}

for (const spec of SIZES) {
  const [size, theme = "dark"] = spec.split(":");
  const [width, height] = size.split("x").map(Number);
  const tag = `${width}_${theme}`;
  console.log(`\n== ${width} x ${height}, ${theme}, a stranger's first visit`);
  const v = await firstVisit(width, height, theme, tag);
  if (!check(`${tag}: the welcome offers Build your first model`, Boolean(v.door))) {
    await v.shot("no_welcome");
    await v.context.close().catch(() => {});
    continue;
  }
  // Once the drawing has caught up (caughtUp): three frames after the door was told, the picture was the
  // plate from before the Welcome had faded in, on every run and every release (rel-m467's 01_welcome).
  await caughtUp(v.page);
  await v.shot("welcome");
  await v.press("welcome_guide");
  const first = await v.until(v.guide, (g) => g.step === 1 && g.glow && g.glow.w > 0 && g.card && g.card.w > 0, 60);
  check(`${tag}: its card says Part 1 of 9 beside the glow`, Boolean(first), JSON.stringify(await v.guide()));
  await v.shot("part_1");
  let nearest = Infinity;
  for (let k = 1; first && k <= LOOP; k++) {
    const g = await ready(v, k);
    if (!check(`${tag}: part ${k}: the hand ready as the card asked, the glow drawn ("${g.words}")`,
      g.step === k && g.lesson !== "pick" && g.lesson !== "colour" && g.glow && g.glow.w > 0, JSON.stringify(g))) break;
    await v.shot(`part_${k}_ready`);
    // Skip at least 80 px from the glow (FirstBuild.Callout.MIN_AWAY; the lead, 12-11).
    const skip = (await v.controls()).first_build_skip;
    if (skip) {
      const dx = Math.max(0, Math.abs(skip.x - g.glow.x) - (skip.w + g.glow.w) / 2);
      const dy = Math.max(0, Math.abs(skip.y - g.glow.y) - (skip.h + g.glow.h) / 2);
      nearest = Math.min(nearest, Math.hypot(dx, dy));
    }
    const b0 = (await v.state()).bricks || 0;
    await v.pressAt({ x: g.glow.x, y: g.glow.y });
    const down = await v.until(v.state, (s) => (s.bricks || 0) > b0, 10);
    check(`${tag}: part ${k} goes down on the glow's middle (${b0} -> ${down ? down.bricks : b0} parts)`, Boolean(down));
    const began = Date.now();
    const next = await v.until(v.guide, (s) => s.step === k + 1 && s.glow && s.glow.w > 0 && s.card && s.card.w > 0, NEXT_S);
    const now = next || await v.guide();
    check(`${tag}: within ${NEXT_S} s the card says Part ${k + 1} of 9 beside its glow (${((Date.now() - began) / 1000).toFixed(1)} s: `
      + `step ${now.step}, "${now.words}", kept "${now.kept}")`, Boolean(next), JSON.stringify(now));
    await v.shot(`part_${k + 1}`);
    if (!next) break;
  }
  // (With --skip-at=1 no part went down before Skip, so there is no distance to judge.)
  if (first && LOOP > 0) {
    check(`${tag}: Skip stood 80 px or more from the glow at every part (nearest ${Math.round(nearest)} px)`,
      nearest >= 79 && nearest < Infinity);
  }
  // Skip pressed: it asks once, the guide still on under the question (uxaudit9 #10: a hand aiming near the card
  // pressed it, the third walk to); End guide ends it, the card saying so with Bring it back, which the part put
  // down next no longer takes away; pressed, the guide again (uxaudit8's walk pressed Skip by mistake, and
  // nothing brought it back but Help).
  const at = (await v.guide()).step;
  // The hand ready for that part first, as uxaudit9's stranger had it (a white Brick 2×4) when Skip was pressed.
  const aimed = first ? await ready(v, at) : null;
  if (first && await v.press("first_build_skip", 10)) {
    const asked = await v.until(v.guide, (g) => g.asking, 10) || await v.guide();
    // Skip's question stands 12 s on the app's clock (FirstBuild.ASK_MS) and then goes by itself, the guide going
    // on: at load 120 a picture and a press waited for two tellings took longer, and End guide was pressed after
    // it had gone (fb1b, fb1c). So End guide is pressed where it was told as soon as it is, its picture taken only
    // while the question has time left, and a question gone on the app's clock first is said, not failed.
    const askedAt = Date.now();
    // Controls that came since the last telling are owed the next half second's (Main._page_places): the state
    // said asking a telling before the page had End guide and Keep going, and the check read too soon.
    const named = await v.until(v.controls, (c) => c.first_build_end && c.first_build_go_on, 5) || await v.controls();
    check(`${tag}: Skip asks once ("${asked.words}"), the guide still at part ${at}, End guide and Keep going on the card`,
      asked.asking && asked.step === at && /^End the guide\?/.test(asked.words || "")
      && Boolean(named.first_build_end) && Boolean(named.first_build_go_on), JSON.stringify(asked));
    if (Date.now() - askedAt < 4000) await v.shot("skip_asks");
    // Bring it back is up for 10 s on the app's clock (FirstBuild.BACK_MS), and the app says why it went
    // (state.guide.back_ended): everything from End guide to the press of Bring it back is done inside that
    // while, its pictures only where the app's clock leaves room for them, and an offer gone because its 10 s
    // ran out on the app's clock while this busy box was still on its way ("time") is said, not failed. An
    // offer gone for anything else (the part, a model, a tab) fails as it always did. rel-m456 (load 78) and
    // uxaudit10 (load 77) failed "Bring it back on the card after Skip" on two pictures and five seconds of
    // waiting for a telling between the part and the press.
    const late = (g) => !g.back && g.back_ended === "time";
    const lateWords = () => `its 10 s ran out on the app's clock first, at load ${loadavg()[0].toFixed(0)} on ${cpus().length} cores`;
    const endAt = (await v.controls()).first_build_end || named.first_build_end;
    if (endAt) await v.pressAt(endAt);
    const pressedAfter = Date.now() - askedAt;
    const ended = await v.until(v.guide, (g) => g.step === 0 && (g.back || late(g)), 10) || await v.guide();
    // Gone before the press because its 12 s ran out on the person's clock (state.guide.ask_ended "time"), which a
    // busy box's long frames no longer take (FirstBuild._seen, polish1): this check's own slowness, said, not failed.
    if (ended.step !== 0 && !ended.asking && ended.ask_ended === "time") {
      console.log(`  --    ${tag}: End guide not judged: Skip's question went on the app's clock (12 s of the person's) before `
        + `the press landed ${(pressedAfter / 1000).toFixed(1)} s after it was asked, at load ${loadavg()[0].toFixed(0)} on ${cpus().length} cores`);
      await v.context.close().catch(() => {});
      continue;
    }
    check(`${tag}: End guide ends it, kept as skipped, the card saying so with Bring it back ("${ended.words}")`
      + (late(ended) ? ` (${lateWords()})` : ""),
      ended.step === 0 && ended.kept === "skipped" && (late(ended) || (ended.back && /guide ended here/i.test(ended.words || ""))),
      JSON.stringify(ended));
    if (ended.back_left > 7000) await v.shot("skipped");
    // The click the hand was about to make, where the glow was: the part goes down, and Bring it back stays.
    const b0 = (await v.state()).bricks || 0;
    if (ended.back && aimed && aimed.glow && aimed.glow.w > 0) await v.pressAt({ x: aimed.glow.x, y: aimed.glow.y });
    const put = ended.back ? await v.until(v.state, (s) => (s.bricks || 0) > b0, 10) : null;
    const still = await v.guide();
    // Pressed at once, where the controls told it last: no telling waited for while the offer runs.
    const backAt = still.back ? ((await v.controls()).first_build_back || null) : null;
    if (backAt) await v.pressAt(backAt);
    if (ended.back) {
      check(`${tag}: a part put down after End guide (${b0} -> ${put ? put.bricks : b0} parts): Bring it back still on the card`
        + (late(still) ? ` (${lateWords()}: the part did not take it)` : ""),
        Boolean(put) && (still.back === true || late(still)), JSON.stringify(still));
    }
    const again = backAt ? await v.until(v.guide, (g) => g.step >= at && g.glow && g.glow.w > 0, 10) : null;
    const after = again || await v.guide();
    // Pressed with 5 s or more of it left on the app's clock, the click landed inside it: an offer that then ran
    // out was missed, not late, and fails.
    const roomy = Boolean(backAt) && still.back_left >= 5000;
    if (!again && !roomy && (late(ended) || late(still) || late(after))) {
      console.log(`  --    ${tag}: Bring it back not judged: ${lateWords()} (ended "${after.back_ended}")`);
    } else if (again) {
      check(`${tag}: Bring it back: the guide again (part ${again.step}, was ${at}) with its glow, kept "${again.kept}"`,
        again.step >= at && again.kept === "" && again.glow && again.glow.w > 0, JSON.stringify(again));
      await v.shot("brought_back");
      // And built on from there (uxaudit9 #1): at 1440 the part put down after Bring it back took the card, the
      // glow and the guide away with nothing said, as uxaudit8 #1's first part had. The part put down while the
      // guide was off went where the click's ray met the house, with no glow drawing it on: where the card then
      // says it is astray, Undo takes it back, as the card asks.
      if ((await v.guide()).lesson === "astray") {
        await v.page.keyboard.press("Control+z");
        await v.until(v.guide, (s) => s.lesson !== "astray", 6);
      }
      const g = await ready(v, (await v.guide()).step);
      const b1 = (await v.state()).bricks || 0;
      if (g.glow && g.glow.w > 0) await v.pressAt({ x: g.glow.x, y: g.glow.y });
      const down = await v.until(v.state, (s) => (s.bricks || 0) > b1, 10);
      const began = Date.now();
      const next = down && await v.until(v.guide, (s) => s.step === again.step + 1 && s.glow && s.glow.w > 0 && s.card && s.card.w > 0, NEXT_S);
      const now = next || await v.guide();
      check(`${tag}: after Bring it back, part ${again.step} goes down on the glow (${b1} -> ${down ? down.bricks : b1} parts) and within `
        + `${NEXT_S} s the card says Part ${again.step + 1} of 9 (${((Date.now() - began) / 1000).toFixed(1)} s: step ${now.step}, "${now.words}", `
        + `kept "${now.kept}")`, Boolean(next), JSON.stringify(now));
      await v.shot("after_back_next_part");
    } else check(`${tag}: Bring it back on the card after Skip (${backAt ? "pressed, the guide not back" : "not on the card"}; `
      + `the app says it went: "${after.back_ended || "nothing said"}")`, false, JSON.stringify(after));
  }
  await v.context.close().catch(() => {});
}

// --village (village2): the run's throwaway account's address, erased with everything of it at the end.
let throwaway = "";
// --village (villagedoor): the village's requests the studio sent ({op, at, presses: the flow's presses before it})
// and the flow's presses on the card and the door.
const sent = [];
let presses = 0;

// On the end card, signed out: Put it in the village; the door asks for the account; the address and the code
// typed; the house goes up to the account and onto the next plot in the same press, the card saying "no. N" with
// See it in the village; /village?house=N&tests=1 (a check's account lives in the test village) rings it and lights
// its card. Never throws: the account is erased at the end whatever happened here.
async function intoTheVillage(v) {
  try {
    // The answers take no press in their first moment (FirstBuild.ANSWERS_SETTLE_MS).
    await v.page.waitForTimeout(1200);
    // What the studio asks the village (villagedoor): the street drawn with the house on the next plot, then the
    // place, each request's moment and the presses made before it.
    sent.length = 0;
    presses = 0;
    v.page.on("request", (request) => {
      const op = /\/api\/share\?op=(village_try|village_place)\b/.exec(request.url());
      if (op && request.method() === "POST") sent.push({ op: op[1], at: Date.now(), presses });
    });
    const pressed = async (name, seconds) => { presses += 1; return v.press(name, seconds); };
    check("village: Put it in the village pressed on the end card", await pressed("first_build_village", 10));
    const door = await v.until(v.controls, (c) => c.signin_email, 60);
    // villagedoor (APP_UX16 F3): the door shows the street first, the house drawn on the next free plot, over "Plot
    // no. N is free: sign in to put your house there"; the card behind it as it was, saying nothing of putting it in.
    const account = await v.until(async () => (await v.page.evaluate(() => window.brickworksAccount || {}).catch(() => ({}))) || {},
      (a) => a.door && a.door.title, 10) || {};
    const behind = await v.guide();
    await v.shot("village_door");
    if (!check("village: signed out, the door asks for the account", Boolean(door))) return;
    const doorSaid = account.door || {};
    const shown = Number((/^Plot no\. (\d+) is free: sign in to put your house there$/.exec(doorSaid.title || "") || [])[1] || 0);
    check(`village: the door shows the street, its picture ${JSON.stringify(doorSaid.picture || [])} over "${doorSaid.title}" `
      + `(drawn ${sent.filter((one) => one.op === "village_try").length} time(s))`,
      shown > 0 && Array.isArray(doorSaid.picture) && doorSaid.picture[0] > 200 && doorSaid.picture[1] > 80
        && sent.some((one) => one.op === "village_try"), JSON.stringify(doorSaid));
    check(`village: behind the door the card is as it was ("${behind.village}": "${String(behind.words || "").slice(0, 80)}")`,
      behind.village === "door" && !/Putting/.test(behind.words || ""));
    throwaway = await ownAccount();
    await pressed("signin_email");
    await v.page.keyboard.press("Control+A");
    await v.page.keyboard.type(throwaway, { delay: 10 });
    await pressed("signin_send");
    const boxes = await v.until(v.controls, (c) => c.signin_code, 120);
    if (!check("village: Email me a code: the form asks for the code", Boolean(boxes))) return;
    // A person goes to their mail for the code: past the end card's own while (45 s), which went before the house
    // was in and the village's answer with it (uxaudit13 #1). --mail-wait=0 types it at once.
    const mailWait = Number(args["mail-wait"] ?? 50);
    if (mailWait > 0) {
      await v.page.waitForTimeout(mailWait * 1000);
      const held = await v.guide();
      check(`village: ${mailWait} s at the mail, the end card still waits behind the door, saying nothing of putting it `
        + `in yet (step ${held.step}, village "${held.village}")`, Number(held.step) > 0 && held.village === "door"
        && !/Putting/.test(held.words || ""), JSON.stringify(held));
    }
    const code = await mintCode(throwaway);
    await pressed("signin_code");
    await v.page.keyboard.type(code, { delay: 30 });
    const typed = presses;
    // A new account is asked its age once, in the sign-in screen (account_flow): answered 13 or over, as a person
    // answers it, a pause before each press while it lays itself out.
    // Asked (after the sign-in, while the card already says it is putting the house in), or the house already in.
    const asked = await v.until(async () => ({ c: await v.controls(), g: await v.guide() }),
      (s) => s.c.age_go || /no\. \d+/.test(s.g.words || ""), 60);
    if (asked?.c?.age_go) {
      await v.shot("village_age");
      await v.page.waitForTimeout(1500);
      await v.press("age_month_3", 10);
      await v.press("age_year", 10);
      await v.page.keyboard.type(String(new Date().getUTCFullYear() - 30));
      await v.page.waitForTimeout(1500);
      await v.press("age_go", 10);
    }
    // In, published and placed: the card's words say the plot, with the name on the plot asked (a new account has
    // none: uxaudit13 #3) or See it in the village beside them; or why not.
    let said = await v.until(async () => ({ g: await v.guide(), c: await v.controls() }),
      (s) => (/no\. \d+/.test(s.g.words || "") && (s.c.first_build_see_village || s.c.first_build_name))
        || (s.c.first_build_village && !/…/.test(s.g.words || "") && !s.c.signin_email && /village/i.test(s.g.words || "")
          && !/^Saved as yours/.test(s.g.words || "")), 240);
    await v.shot("village_in");
    let words = String(said?.g?.words || (await v.guide()).words || "");
    const plot = Number((/no\. (\d+)/.exec(words) || [])[1] || 0);
    if (!check(`village: signed in, the house is in: the card says "${words}", and asks the name on the plot`,
      plot > 0 && Boolean(said?.c?.first_build_name) && Boolean(said?.c?.first_build_name_save))) return;
    // One press on the card, the code typed, and the place followed with no other press (villagedoor; the sign-in's own
    // age question, if asked, is the door's, not the card's). Plot N was shown as free, never held: it may differ.
    const placedAsk = sent.filter((one) => one.op === "village_place");
    check(`village: the code typed, share.village_place followed with no other press (${placedAsk.length} sent, `
      + `${placedAsk[0]?.presses ?? "-"} presses before it, ${typed} by the code; plot ${plot}, the door showed ${shown})`,
      placedAsk.length === 1 && placedAsk[0].presses === typed);
    // The name typed and saved, as a person gives it: the card then says the house is theirs by it.
    const name = `Flow Builder ${1000 + Math.floor(Math.random() * 9000)}`;
    await v.page.waitForTimeout(1200);
    await v.press("first_build_name", 10);
    await v.page.keyboard.type(name, { delay: 20 });
    await v.press("first_build_name_save", 10);
    said = await v.until(async () => ({ g: await v.guide(), c: await v.controls() }),
      (s) => String(s.g.words || "").includes(name) && s.c.first_build_see_village, 60);
    await v.shot("village_named");
    words = String(said?.g?.words || (await v.guide()).words || "");
    if (!check(`village: Save name: the card says "${words}", See it in the village beside it`,
      words.includes(name) && Boolean(said?.c?.first_build_see_village))) return;
    // The village's page, as See it in the village opens it, in the test village where a check's house lives.
    const page = await v.context.newPage();
    await page.goto(`${site}/village?house=${plot}&tests=1`, { waitUntil: "load", timeout: 120000 });
    await page.waitForLoadState("networkidle", { timeout: 60000 }).catch(() => {});
    const seen = await page.evaluate(async () => {
      const img = document.querySelector(".village-view img");
      if (img && !img.complete) await new Promise((done) => { img.onload = done; img.onerror = done; });
      let ring = -1;
      if (img && img.naturalWidth) {
        const pen = Object.assign(document.createElement("canvas"), { width: img.naturalWidth, height: img.naturalHeight }).getContext("2d");
        pen.drawImage(img, 0, 0);
        const { data } = pen.getImageData(0, 0, img.naturalWidth, img.naturalHeight);
        ring = 0;
        // The ring's yellow (api/_village.js ring), as village_flow counts it.
        for (let k = 0; k < data.length; k += 4) if (data[k] > 230 && data[k + 1] > 180 && data[k + 1] < 230 && data[k + 2] < 70) ring += 1;
      }
      return { src: img?.getAttribute("src") || "", ring, lit: document.querySelector(".house.lit")?.dataset.plot || "",
        said: document.querySelector(".village-ringed")?.textContent || "",
        by: document.querySelector(".house.lit .house-by")?.textContent || "" };
    });
    await page.screenshot({ path: path.join(out, `village_page_${END_W}_house_${plot}.png`), fullPage: false }).catch(() => {});
    check(`village: /village?house=${plot} rings the house: its picture ${seen.src}, ${seen.ring} ring pixels, its card lit `
      + `(${seen.lit}), "${seen.said}"`, seen.ring > 500 && seen.lit === String(plot) && seen.src.includes(`/village/${plot}.png`));
    check(`village: its card credits the name given, not "a builder": "${seen.by.trim()}"`, seen.by.includes(name));
    await page.close().catch(() => {});
    // Back another day: the studio opened again, signed in, and Welcome back's What came back leads with their house
    // (uxaudit13 #4: it said nothing of it).
    await v.page.goto(`${site}/app`, { waitUntil: "domcontentloaded", timeout: 180000 });
    const back = await v.until(v.state, (s) => s.studio_start?.shown && s.studio_start?.asked === "ok", 300);
    const row = await v.until(v.controls, (c) => c.start_village, 30);
    await v.shot("village_welcome_back");
    check(`village: back again, Welcome back leads with the house on plot ${plot} (${back?.studio_start?.village ?? "-"}, `
      + `its row ${row ? "there" : "not there"})`, Number(back?.studio_start?.village) === plot && Boolean(row?.start_village),
      JSON.stringify(back?.studio_start || {}).slice(0, 400));
  } catch (trouble) {
    check(`village: the run went on to its end (${String(trouble?.message || trouble).slice(0, 200)})`, false);
  }
}

// --village-back (villagedoor): a sign-in that takes the page away (orangecheck on the web goes to the site's
// /profile and comes back signed in). On the end card, signed out: Put it in the village; at the door (the street),
// Sign in with orangecheck pressed, so the app keeps the act for the tab (Account.leaving) and the page goes. The
// site's sign-in stood in for: the throwaway's minted session put where the app keeps one, and /app again in the same
// tab. Back signed in, with no press: the house this device saved opens, its end card comes up again saying it is
// putting the house in, and it is placed (FirstBuild.resume_village), the card asking the name on the plot.
async function backToTheVillage(v) {
  try {
    await v.page.waitForTimeout(1200);
    // When each place was sent: only after the page came back, and the flow presses nothing then.
    const placedAt = [];
    v.page.on("request", (request) => {
      if (/\/api\/share\?op=village_place\b/.test(request.url()) && request.method() === "POST") placedAt.push(Date.now());
    });
    // What the studio says of the way back (Main.village_back), for the record.
    v.page.on("console", (message) => {
      if (/village back:/.test(message.text())) console.log(`  [studio] ${message.text().slice(0, 200)}`);
    });
    check("village back: Put it in the village pressed on the end card", await v.press("first_build_village", 10));
    const door = await v.until(v.controls, (c) => c.signin_email, 60);
    if (!check("village back: signed out, the door asks for the account", Boolean(door))) return;
    throwaway = await ownAccount();
    const oc = (await v.controls()).signin_orangecheck;
    if (oc) {
      // The press takes the page away: the press's own look after it may find no page to read.
      await v.press("signin_orangecheck", 10).catch(() => {});
      await v.page.waitForURL((url) => !/\/app\b/.test(url.pathname), { timeout: 60000 }).catch(() => {});
      await v.page.waitForLoadState("domcontentloaded", { timeout: 60000 }).catch(() => {});
    }
    const kept = await v.page.evaluate(() => { try { return sessionStorage.getItem("brickworks.after_sign_in") || ""; } catch { return ""; } })
      .catch(() => "");
    check(`village back: Sign in with orangecheck ${oc ? "pressed, the page gone to " + new URL(v.page.url()).pathname : "not offered here"}, `
      + `the act kept for the tab (${kept})`, Boolean(oc) && /"act":"village"/.test(kept));
    if (!oc) return;
    const { kept: session } = await mintSession(throwaway);
    await v.page.evaluate(([name, value]) => localStorage.setItem(name, value), [STORAGE_KEY, JSON.stringify(session)]);
    const back = Date.now();
    await v.page.goto(`${site}/app`, { waitUntil: "domcontentloaded", timeout: 180000 });
    const said = await v.until(async () => ({ g: await v.guide(), c: await v.controls() }),
      (s) => /no\. \d+/.test(s.g.words || "") && (s.c.first_build_name || s.c.first_build_see_village), 300);
    await v.shot("village_back_in");
    const words = String(said?.g?.words || (await v.guide()).words || "");
    check(`village back: signed in, with no press the house's card is up again and the house is in: "${words}"`,
      /no\. \d+/.test(words) && Boolean(said?.c?.first_build_name || said?.c?.first_build_see_village));
    check(`village back: share.village_place sent once, after the page came back, with no press (${placedAt.map((at) => at - back)} ms)`,
      placedAt.length === 1 && placedAt[0] > back);
  } catch (trouble) {
    check(`village back: the run went on to its end (${String(trouble?.message || trouble).slice(0, 200)})`, false);
  }
}

// The throwaway account erased as Delete account erases one (api/_erase.js: its models' files, then the account and
// every row that names it), then read back, read-only: no account, no model, no house, no file of its models left.
async function eraseThrowaway(email) {
  const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
  const secret = String(process.env.SUPABASE_SECRET_KEY || "");
  const h = { apikey: secret, authorization: `Bearer ${secret}`, "content-type": "application/json" };
  const find = async () => {
    for (let n = 1; ; n++) {
      const users = (await (await fetch(`${base}/auth/v1/admin/users?page=${n}&per_page=1000`, { headers: h })).json()).users || [];
      const one = users.find((u) => String(u.email || "").toLowerCase() === email.toLowerCase());
      if (one || users.length < 1000) return one || null;
    }
  };
  try {
    const user = await find();
    if (!user) return check(`village: the throwaway account is gone (${email})`, true);
    const models = (await (await fetch(`${base}/rest/v1/shared_models?owner=eq.${user.id}&select=id`, { headers: h })).json())
      .map((one) => one.id);
    const { erase } = await import("../../api/_erase.js");
    const erased = await erase(user.id);
    const left = { account: Boolean(await find()), models: 0, files: 0, houses: 0 };
    for (const id of models) {
      left.models += ((await (await fetch(`${base}/rest/v1/shared_models?id=eq.${id}&select=id`, { headers: h })).json()) || []).length;
      for (const bucket of ["shared-models", "shared-thumbs"]) {
        const listed = await fetch(`${base}/storage/v1/object/list/${bucket}`, { method: "POST", headers: h,
          body: JSON.stringify({ prefix: "", search: id, limit: 100, offset: 0 }) });
        if (listed.ok) left.files += (await listed.json()).filter((f) => f.id !== null && String(f.name).startsWith(`${id}.`)).length;
      }
    }
    const houses = await fetch(`${base}/rest/v1/village_houses?account=eq.${user.id}&select=plot`, { headers: h });
    left.houses = houses.ok ? (await houses.json()).length : `unread (${houses.status})`;
    check(`village: the throwaway erased (${erased?.status}), and nothing of it is left: ${JSON.stringify(left)} `
      + `(its models were ${JSON.stringify(models)})`,
      !left.account && left.models === 0 && left.files === 0 && (left.houses === 0 || houses.status === 404));
  } catch (trouble) {
    check(`village: the throwaway erased (${String(trouble?.message || trouble).slice(0, 200)}; ${email})`, false);
  }
}

// --to-end (uxaudit10 #1): the whole guided house at 1440 dark, every lesson done as its card asks (the tile, the
// colour, R to turn, Ctrl+Z, the part put back), to its last card: Save. That card is where a stranger's first
// house is kept or not (in 28 days to 12-10: 17 put a part down, 1 saved), and it asked them to "click the dot
// on its tab", a 10 px dot in the tab strip, with no button on the card. Asked: a Save on the card itself, its
// press keeping the house, and within 10 s the end card's Share it. No check walked past part 6 before.
if (args["to-end"]) {
  console.log(`\n== to the end: all eight parts, the roof, a part of their own and the Save card, ${END_W} x ${END_H} ${END_THEME}${LANG ? `, ?lang=${LANG}` : ""}`);
  const v = await firstVisit(END_W, END_H, END_THEME, `end_${END_W}_${END_THEME}${LANG ? `_${LANG}` : ""}`, LANG);
  const tabTitle = async () => {
    const tabs = (await v.state()).tabs || {};
    return String((tabs.titles || [])[tabs.shown || 0] || "");
  };
  if (check("end: the welcome offers Build your first model", Boolean(v.door)) && await v.press("welcome_guide")) {
    await v.until(v.guide, (g) => g.step === 1 && g.glow && g.glow.w > 0, 60);
    // The house named in the person's language (uxaudit11 #7): its tab, and so its link.
    const houseTab = await v.until(tabTitle, (t) => t === HOUSE, 10) || await tabTitle();
    check(`end: the guide's house is named in the person's language: its tab says "${houseTab}" (want "${HOUSE}")`,
      houseTab === HOUSE);
    const began = Date.now();
    let g = await v.guide();
    for (let tries = 0; tries < 60 && Date.now() - began < 480000 && g.step > 0 && g.lesson !== "save"; tries++) {
      if (g.lesson === "pick" || g.lesson === "colour") g = await ready(v, g.step);
      // The two last steps (yourhouse): the roof's swatch, then the part of their own's chip, each on the card,
      // pressed once its answers have settled (FirstBuild.ANSWERS_SETTLE_MS); its glow after, as a part's.
      else if (g.lesson === "roof_colour" || g.lesson === "own") {
        const choice = g.lesson === "roof_colour" ? `first_build_roof_${ROOF}` : `first_build_own_${OWN}`;
        await v.page.waitForTimeout(800);
        await v.press(choice, 10);
        await v.until(v.guide, (s) => s.lesson !== g.lesson, 10);
      }
      // On a phone its own Turn and Undo, as the card rings them (village2).
      else if (g.lesson === "turn") {
        if ((await v.controls()).phone_turn) await v.press("phone_turn", 10);
        else await v.page.keyboard.press("r");
        await v.until(v.guide, (s) => s.lesson !== "turn", 4);
      } else if (g.lesson === "undo") {
        if ((await v.controls()).phone_undo) await v.press("phone_undo", 10);
        else await v.page.keyboard.press("Control+z");
        await v.until(v.guide, (s) => s.lesson !== "undo", 6);
      } else if (g.glow && g.glow.w > 0) {
        const b0 = (await v.state()).bricks || 0;
        await v.pressAt({ x: g.glow.x, y: g.glow.y });
        await v.until(v.state, (s) => (s.bricks || 0) !== b0, 10);
      } else await v.page.waitForTimeout(1000);
      g = await v.guide();
    }
    await v.shot("save_card");
    check(`end: all nine parts down and the Save card up ("${g.words}")`, g.lesson === "save", JSON.stringify(g));
    if (g.lesson === "save") {
      const named = await v.controls();
      check(`end: the Save card holds a Save of its own (first_build_save), not only "${g.words}"`,
        Boolean(named.first_build_save), Object.keys(named).filter((k) => /^first_build_/.test(k)).join(" "));
      // The keep's pause waited on the Save card, as uxaudit11's German walk waited (#8): the studio keeps a build by
      // its name after 12 s still, and its keep turned the card into the end card by itself, the press meant for Save
      // then landing on Keep building. The card stays the Save card, turned by its own Save alone.
      await v.page.waitForTimeout(KEEP_PAUSE_MS);
      const waited = await v.controls();
      const still = await v.guide();
      check(`end: ${KEEP_PAUSE_MS / 1000} s still on the Save card: still the Save card, its Save on it (lesson ${still.lesson}; `
        + `${Object.keys(waited).filter((k) => /^first_build_/.test(k)).join(" ")})`,
        still.lesson === "save" && Boolean(waited.first_build_save) && !waited.first_build_share && !waited.first_build_keep);
      if (named.first_build_save) await v.press("first_build_save", 5);
      else await v.page.keyboard.press("Control+s");
      const end = await v.until(v.controls, (c) => c.first_build_share, 10);
      check("end: within 10 s of the save the end card offers Share it", Boolean(end));
      await v.shot("end_card");
      const kept = String(await v.page.evaluate(() => (window.brickworksShare || {}).title || "").catch(() => ""));
      check(`end: the house kept by its name ("${kept}")`, kept === HOUSE || kept.startsWith(`${HOUSE} `));
      if (end && args["village-back"]) await backToTheVillage(v);
      else if (end && args.village) await intoTheVillage(v);
      // Signed out, Share it makes an unlisted link at once (uxfixW, uxaudit10's eleventh line): the share
      // panel shows it with Copy link within 10 s, and asks for no account. Needs a deployment or relay with
      // supabase/unlisted_links.sql (relay_server.mjs --hold=unlisted_links,unlisted_shares).
      else if (end) {
        const panel = () => v.page.evaluate(() => (window.brickworksShare || {}).panel || {}).catch(() => ({}));
        // Timed from the click itself: the pointer is brought over Share it first, as a person's is.
        const at = (await v.controls()).first_build_share;
        await v.page.mouse.move(at.x - 12, at.y + 8);
        await v.page.mouse.move(at.x, at.y, { steps: 4 });
        const began = Date.now();
        await v.page.mouse.click(at.x, at.y);
        const shared = await v.until(panel, (p) => /\/m\/[A-Za-z0-9]{10}/.test(String(p.url || "")) && p.state === "published", 10);
        // The link it made as a stranger, taken down at the end or on failure (take_down.mjs): on a preview it is
        // in the live database's links account, and nothing else would take it down (SJyGdQQ56K, 2026-12-12).
        links.add((/\/m\/([A-Za-z0-9]{10})/.exec(String((shared || await panel()).url || "")) || [])[1]);
        const took = Math.round((Date.now() - began) / 100) / 10;
        // The page is told the panel's controls every 2 s at rest: Copy link read once it has been.
        const named = await v.until(v.controls, (c) => c.share_copy_link, 6) || await v.controls();
        // The 10 s judged where the box can draw it (invite_flow's rule), said at any load.
        const load = loadavg()[0];
        const quick = took <= 10 || load > cpus().length * 2;
        if (took > 10 && quick) console.log(`  --    end: the link came in ${took} s at load ${load.toFixed(0)}: the time not judged`);
        check(`end: Share it, signed out, gives a link within 10 s of the click (${shared ? shared.url : "none"}, ${took} s; `
          + `"${shared ? shared.intro : ""}"), Copy link beside it, no sign-in asked`,
          Boolean(shared) && quick && Boolean(named.share_copy_link) && !named.share_sign_in,
          shared ? Object.keys(named).filter((k) => /^share_/.test(k)).join(" ") : JSON.stringify(await panel()).slice(0, 300));
        await v.shot("shared_link");
        if (shared) {
          // Shared, the saved house stays saved (uxaudit11 #4: the tab's dot came back at Share, and was there the
          // next day), and its link went up under its name.
          const tabs = (await v.state()).tabs || {};
          const dirty = (tabs.dirty || [])[tabs.shown || 0];
          check(`end: shared, the saved house stays saved: no dot on its tab (dirty ${dirty}), the link named "${shared.name}"`,
            dirty === false && shared.name === kept);
          // The link made and nothing changed (uxaudit11 #3): Copy link the one primary at a desk (Send on a phone,
          // share_flow's a2), Done beside it, no Update the link.
          const foot = await v.until(async () => ({ p: await panel(), c: await v.controls() }),
            (f) => f.p.primary && f.c.share_finish, 6) || { p: await panel(), c: await v.controls() };
          check(`end: the link made: ${END_W >= 600 ? "Copy link" : "Send or Copy link"} the one primary, Done beside it, no Update `
            + `the link (primary "${foot.p.primary}", link ${foot.p.link_now})`,
            (END_W >= 600 ? foot.p.primary === "Copy link" : /^(Send|Copy link)$/.test(foot.p.primary || ""))
            && Boolean(foot.c.share_finish) && !foot.c.share_unlisted && foot.p.link_now === "current");
          // uxaudit14 #2: Share it put the end card away as done, and with it Put it in the village, the house's only
          // sign-up. The card waits behind the panel (the end's step), and the panel's Done brings it back with
          // Put it in the village still on it; only Keep building ends it.
          const behind = await v.guide();
          check(`end: while Share is up the end card waits behind it (sharing ${behind.sharing}, step ${behind.step})`,
            behind.sharing === true && behind.step === END_STEP);
          if (foot.c.share_finish) await v.press("share_finish", 10);
          const back = await v.until(async () => ({ g: await v.guide(), c: await v.controls() }),
            (b) => b.g.step === END_STEP && !b.g.sharing && b.g.card && b.g.card.w > 0 && b.c.first_build_village, 12)
            || { g: await v.guide(), c: await v.controls() };
          await v.shot("end_card_back");
          check(`end: the panel's Done brings the end card back, Put it in the village still on it (step ${back.g.step}, `
            + `card ${JSON.stringify(back.g.card)}, first_build_village ${Boolean(back.c.first_build_village)})`,
            back.g.step === END_STEP && Boolean(back.g.card && back.g.card.w) && Boolean(back.c.first_build_village)
            && !back.c.share_finish);
          // Its answers settle before they take a press (FirstBuild.ANSWERS_SETTLE_MS), then Keep building ends it.
          await v.page.waitForTimeout(1000);
          if (back.c.first_build_keep) await v.press("first_build_keep", 10);
          const ended = await v.until(v.guide, (s) => s.step === 0, 10) || await v.guide();
          check(`end: Keep building, and only it, ends the guide (step ${ended.step}, kept "${ended.kept}")`,
            Boolean(back.c.first_build_keep) && ended.step === 0 && ended.kept === "done");
        }
      }
    }
  }
  await v.context.close().catch(() => {});
}

await browser.close().catch(() => {});
await links.done();
if (throwaway) await eraseThrowaway(throwaway);
console.log(`\nfirst_build_flow: ${failed ? `${failed} FAIL` : "0 FAIL"} (pictures in ${out})`);
process.exit(failed ? 1 : 0);
