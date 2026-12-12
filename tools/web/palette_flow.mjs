// Find a command by keys alone, in a browser (CommandPalette, appux371 A9):
// Ctrl+/ opens the box over the model, "ren" puts Render… first, Return
// opens Render; opened again, Render is first as the last one run; a
// command that cannot be used now (Mirror, with nothing selected) is listed
// and says why, and Return runs nothing; Escape puts the box away and the
// keys go back to the model.
//
//   node tools/web/palette_flow.mjs --url=<preview>/app --bypass=… [--out=shots/palette_web]
//   node tools/web/palette_flow.mjs --url=http://127.0.0.1:8761/index.html
//
// At 1280 x 800. The page is told what the box shows
// (window.brickworksState.palette: open, typed, rows, lit, why, and where
// the box is: rect, room, floor); every act is a key press, the first after
// the canvas has the keys, but one move of the pointer. Pictures in --out;
// it fails if a step does not happen or a script error is thrown.
//
// And where it opens, at its first open and every later one: wholly in the
// window and under the top of the model's part of it, the menu bar and the
// toolbar in sight. Its first open in a browser stood at the window's top,
// over both, as tall as the window (palfix, 2026-11-27). The pointer on a
// row lights it, the one lit row; "mirror" lists no part by a keyword alone.
import { launch, START_MS } from "./browser.mjs";
import { mkdirSync } from "node:fs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = args.url || "https://brickworks.diy/app";
const out = args.out || "shots/palette_web";
const first = args.bypass
  ? `${url}${url.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${args.bypass}&x-vercel-set-bypass-cookie=true`
  : url;
mkdirSync(out, { recursive: true });

let failed = 0;
function check(what, ok) {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
  return ok;
}

async function until(page, test, seconds) {
  for (let n = 0; n < seconds * 2; n++) {
    if (await test()) return true;
    await page.waitForTimeout(500);
  }
  return false;
}

const browser = await launch({ quiet: true });
const page = await browser.newPage({ viewport: { width: 1280, height: 800 } });
const thrown = [];
page.on("pageerror", (error) => thrown.push(String(error)));
await page.goto(first, { waitUntil: "domcontentloaded", timeout: 180000 });
const controls = () => page.evaluate(() => window.brickworksControls || {});
const state = () => page.evaluate(() => window.brickworksState || {});
const box = async () => (await state()).palette || {};
// Wholly in the window and under the model's part's top, in the app's units:
// that top as it was when the box opened (a banner that comes while it is
// open, the challenge's line, moves the top down and the box stays put).
const placed = (now, floor = now.floor) => {
  const [x, y, w, h] = now.rect || [];
  const [across, down] = now.room || [];
  return h > 0 && x >= 0 && x + w <= across && y + h <= down && y >= floor;
};
const where = (now) => `the box ${JSON.stringify(now.rect)} in ${JSON.stringify(now.room)}, the model from y ${now.floor}`;

// The mark at the bar's left (app_home): under the studio's frame a wide window has no Menu
// (app_menu), its rows being Help's (rel-m385).
if (check("the app comes up", await until(page, async () => Boolean((await controls()).app_home),
  START_MS / 1000))) {
  // A model on the baseplate, so Render can be used: the first visit's
  // build, or the model left there.
  check("a model is on the baseplate", await until(page, async () => {
    const now = await state();
    return now.bricks > 0 && now.awaited === 0;
  }, 120));
  await page.focus("canvas");
  await page.keyboard.press("Control+k");
  const opened = await until(page, async () => (await box()).open === true, 20);
  check("Ctrl+K opens Search commands and parts", opened);
  await page.waitForTimeout(1000);
  const first = await box();
  check(`...where it is meant on its first open, under the toolbar: ${where(first)}`, placed(first));
  await page.screenshot({ path: `${out}/first.png` });
  // The pointer on the third row lights it: one lit row.
  const rows = (await controls()).palette_rows;
  if (check("...its rows are told the page", Boolean(rows))) {
    const shown = Math.min((first.rows || []).length, 10);
    await page.mouse.move(rows.x, rows.y - rows.h / 2 + rows.h * (2.5 / Math.max(shown, 3)));
    check(`...the pointer on the third row lights it (${(await box()).lit})`, await until(page,
      async () => (await box()).lit === (first.rows || [])[2], 10));
    await page.screenshot({ path: `${out}/pointer.png` });
    await page.mouse.move(8, 790);
  }
  await page.keyboard.type("ren", { delay: 120 });
  check("\"ren\" puts Render… first", await until(page, async () => {
    const now = await box();
    return now.typed === "ren" && (now.rows || [])[0] === "render" && now.lit === "render";
  }, 20));
  const typed = await box();
  check(`...and the box stays put: ${where(typed)}, opened under y ${first.floor}`, placed(typed, first.floor)
    && JSON.stringify((typed.rect || []).slice(0, 2)) === JSON.stringify((first.rect || []).slice(0, 2)));
  await page.screenshot({ path: `${out}/typed.png` });
  await page.keyboard.press("Enter");
  check("Return opens Render, and the box is gone", await until(page, async () =>
    Boolean((await controls()).render_close) && !(await box()).open, 30));
  await page.screenshot({ path: `${out}/render.png` });
  const close = (await controls()).render_close;
  if (close) await page.mouse.click(close.x, close.y);
  await until(page, async () => !(await controls()).render_close, 20);

  // Nothing selected: Mirror is there, says why, and runs nothing.
  await page.focus("canvas");
  await page.keyboard.press("Escape");
  await page.keyboard.press("Control+k");
  await until(page, async () => (await box()).open === true, 20);
  check("opened again, Render is first, the last one run",
    await until(page, async () => ((await box()).rows || [])[0] === "render", 10));
  const again = await box();
  check(`...where it is meant again: ${where(again)}`, placed(again));
  await page.keyboard.type("mirror", { delay: 120 });
  const greyed = await until(page, async () => (await box()).lit === "mirror", 20);
  const mirror = await box();
  const said = mirror.why || "";
  check(`with nothing selected Mirror is listed, saying why ("${said}")`, greyed && said.length > 0);
  check(`...no part by a keyword alone (${(mirror.rows || []).join(", ")}), and the box where it is meant`,
    !(mirror.rows || []).includes("part:80179") && placed(mirror));
  await page.screenshot({ path: `${out}/greyed.png` });
  await page.keyboard.press("Enter");
  await page.waitForTimeout(1500);
  const after = await state();
  const stayed = after.palette || {};
  await page.screenshot({ path: `${out}/greyed_return.png` });
  check(`...and Return there runs nothing: the box stays (open ${stayed.open}, lit ${stayed.lit}, `
    + `carrying ${after.carrying})`, stayed.open === true && after.carrying === false);
  await page.keyboard.press("Backspace");
  check("...with the keys still in it (Backspace: \"mirro\")",
    await until(page, async () => (await box()).typed === "mirro", 10));
  await page.keyboard.press("Escape");
  check("Escape puts it away", await until(page, async () => !(await box()).open, 10));

  // Buying parts is found by the words a person types for it (buyparts,
  // rel-m432): "shops" listed three stickers ("Barber Shop Sign" first, and
  // Return took it into hand) and nothing of Settings › Shops, the prices or
  // Make it cheaper (uxaudit8 #5). Each word's first row is a command.
  for (const words of ["shops", "prices", "make it cheaper"]) {
    await page.keyboard.press("Control+k");
    await until(page, async () => (await box()).open === true, 20);
    await page.keyboard.type(words, { delay: 60 });
    await until(page, async () => (await box()).typed === words, 10);
    await page.waitForTimeout(600);
    const found = await box();
    await page.screenshot({ path: `${out}/find_${words.replace(/ /g, "_")}.png` });
    const head = String((found.rows || [])[0] || "");
    check(`"${words}" puts a command first, not a part (${(found.rows || []).slice(0, 3).join(", ") || "nothing"})`,
      head.length > 0 && !head.startsWith("part:"));
    await page.keyboard.press("Escape");
    await until(page, async () => !(await box()).open, 10);
  }
  // And "parts list" opens the parts list: its CSV export came first, so
  // Return downloaded untitled_parts.csv instead (uxaudit8 #5).
  await page.keyboard.press("Control+k");
  await until(page, async () => (await box()).open === true, 20);
  await page.keyboard.type("parts list", { delay: 60 });
  await until(page, async () => (await box()).typed === "parts list", 10);
  await page.waitForTimeout(600);
  const listed = await box();
  await page.screenshot({ path: `${out}/find_parts_list.png` });
  check(`"parts list" puts the Parts list first (${(listed.rows || []).slice(0, 3).join(", ")})`,
    String((listed.rows || [])[0] || "") === "parts_list");
  await page.keyboard.press("Escape");
  await until(page, async () => !(await box()).open, 10);
}

// German, at 1024 as uxaudit9 #3 met it: "Stabilität prüfen" typed as a
// person's text comes whole into the field (keyboard.type sends ä and ü as
// text, as dictation, an IME and a phone's keyboard do, which never reached
// Godot's field: "Stabilitt prfen"), and the first row is Check stability;
// typed without its umlauts it is still found; and the line for nothing
// found is German.
{
  const de = await browser.newPage({ viewport: { width: 1024, height: 768 }, locale: "de-DE" });
  de.on("pageerror", (error) => thrown.push(`de: ${error}`));
  await de.goto(`${first}${first.includes("?") ? "&" : "?"}lang=de`, { waitUntil: "domcontentloaded", timeout: 180000 });
  const deBox = async () => (await de.evaluate(() => window.brickworksState || {})).palette || {};
  const deUp = await until(de, async () => Boolean((await de.evaluate(() => window.brickworksControls || {})).app_home),
    START_MS / 1000);
  if (check("German (?lang=de): the app comes up", deUp)) {
    const open = async () => {
      await de.focus("canvas");
      await de.keyboard.press("Escape");
      await de.keyboard.press("Control+k");
      return until(de, async () => (await deBox()).open === true, 20);
    };
    check("...Ctrl+K opens the finder", await open());
    await de.keyboard.type("Stabilität prüfen", { delay: 80 });
    const whole = await until(de, async () => (await deBox()).typed === "Stabilität prüfen", 10);
    const found = await deBox();
    await de.screenshot({ path: `${out}/de_stabilitaet.png` });
    check(`..."Stabilität prüfen" typed comes whole into the field ("${found.typed}")`, whole);
    check(`...and its first row is Check stability (${(found.rows || []).slice(0, 3).join(", ") || "nothing"})`,
      (found.rows || [])[0] === "stability");
    await de.keyboard.press("Escape");
    await until(de, async () => !(await deBox()).open, 10);
    check("...opened again", await open());
    await de.keyboard.type("stabilitat", { delay: 60 });
    await until(de, async () => (await deBox()).typed === "stabilitat", 10);
    await de.waitForTimeout(400);
    const plain = await deBox();
    check(`..."stabilitat", no umlaut, finds it too (${(plain.rows || []).slice(0, 3).join(", ") || "nothing"})`,
      (plain.rows || [])[0] === "stability");
    await de.keyboard.press("Escape");
    await until(de, async () => !(await deBox()).open, 10);
    check("...opened again", await open());
    await de.keyboard.type("xqzwv", { delay: 60 });
    await until(de, async () => (await deBox()).typed === "xqzwv", 10);
    await de.waitForTimeout(400);
    const none = await deBox();
    await de.screenshot({ path: `${out}/de_nothing.png` });
    check(`...nothing found is said in German ("${none.foot || ""}")`,
      (none.rows || []).length === 0 && /^Kein Befehl/.test(none.foot || "") && (none.foot || "").includes("„xqzwv“"));
    await de.keyboard.press("Escape");
  }
  await de.close();
}
check(`no script error thrown${thrown.length ? ": " + thrown.slice(0, 3).join(" | ") : ""}`, thrown.length === 0);
await browser.close();
console.log(failed ? `palette flow: ${failed} checks failed` : "palette flow: all checks passed");
process.exit(failed ? 1 : 0);
