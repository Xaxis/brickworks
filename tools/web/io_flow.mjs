// BrickLink Studio's .io in a real browser, as a Studio builder uses it:
// bring a model in, take it back out, and bring that in again.
//
//   set -a; . ./.env; set +a
//   node tools/web/io_flow.mjs --url=http://127.0.0.1:8147/index.html --out=shots/io_web   (a local export)
//   BW_BYPASS=$VERCEL_BYPASS node tools/web/io_flow.mjs --url=https://<a preview>/app
//
// Opens tests/fixtures/studio/bay_2025.io (made in the shape Studio 2.25
// saves one, by tests/fixtures/studio/make_fixtures.py) through Open… > From
// a file, the page's own file picker answered by Playwright, and checks its
// six parts came in: its five and the one Studio's Part Designer made,
// built from the CustomParts/ file it carries (3001.dat fetched from the
// parts store, as the desktop reads it from its library; until 2026-10-17
// the browser could not, and named it not shown).
// Then File > Export > BrickLink Studio model (.io), by the keys a person
// would use in the menu (browser.mjs exportFromFile says which, and why not
// its name typed), catches the download and reads it with Python's
// zipfile: model.ldr, .info, errorPartList.err and a thumbnail. Opens that
// file again through the picker and checks the same six parts. Then a
// picture renamed .io: the status bar has to say it is not a Studio file.
// Last, tests/fixtures/studio/whole_2025.io, whose parts the library has not
// got all come from the file (a BrickLink-only print, a Part Designer decal
// and two parts newer than the library, one carried by BrickLink's number):
// six of six, none said left out, the prints drawn (4_whole.png). Each
// export is named as Save as names the model, the name its tab says
// (ModelBar.model_name through SubmodelFile.named): "bay_2025.io" for
// bay_2025.io, which goes by its file's name (c360f340f); and the Studio file
// copied as "Bay Window, my version.io" exports its .io and its LDraw under
// that name as written, never "bay_window,_my_version.io" (uxaudit14 #10).
// Every result is read off window.brickworksState; pictures in --out. It
// fails if a step does not happen or a script error reaches the console.
import { exportFromFile, launch, openFromFile } from "./browser.mjs";
import { mkdirSync, writeFileSync, copyFileSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { resolve } from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const url = args.url || "http://127.0.0.1:8147/index.html";
const bypass = args.bypass || process.env.BW_BYPASS || "";
const first = bypass
  ? `${url}${url.includes("?") ? "&" : "?"}x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`
  : url;
const out = resolve(args.out || "shots/io_web");
mkdirSync(out, { recursive: true });
const bay = resolve("tests/fixtures/studio/bay_2025.io");
const whole = resolve("tests/fixtures/studio/whole_2025.io");
const notStudio = `${out}/holiday.io`;
copyFileSync(resolve("web/favicon-32.png"), notStudio);

const t0 = Date.now();
const said = [];
const errors = [];
const ok = (passed, line) => {
  const text = `  ${passed ? "ok  " : "FAIL"}  ${line}  [${Math.round((Date.now() - t0) / 1000)}s]`;
  said.push(text);
  console.log(text);
  return passed;
};

const browser = await launch({ quiet: true });
const page = await browser.newPage({ viewport: { width: 1400, height: 900 }, acceptDownloads: true });
page.choosers = [];
page.on("filechooser", (chooser) => page.choosers.push(chooser));
page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
page.on("console", (m) => {
  if (/SCRIPT ERROR|USER ERROR|Parse Error|shader compil/i.test(m.text())) {
    errors.push(m.text().slice(0, 300));
  }
});

const controls = async () => (await page.evaluate(() => window.brickworksControls || {})) || {};
const state = async () => (await page.evaluate(() => window.brickworksState || {})) || {};
// The shown tab's name as its strip draws it (Main.tabs_state).
const tabOf = (s) => (((s || {}).tabs || {}).titles || [])[((s || {}).tabs || {}).shown] || "";
async function shot(name) {
  try {
    await page.screenshot({ path: `${out}/${name}`, timeout: 180000 });
    console.log(`        picture: ${out}/${name}`);
  } catch (e) {
    console.log(`  --    no picture ${name}: ${String(e).split("\n")[0]}`);
  }
}
async function until(test, seconds) {
  let now = await state();
  for (let n = 0; n < seconds * 2; n++) {
    if (test(now)) return now;
    await page.waitForTimeout(500);
    now = await state();
  }
  return test(now) ? now : null;
}
async function where(name, seconds = 240) {
  for (let n = 0; n < seconds * 2; n++) {
    const at = (await controls())[name];
    if (at) return at;
    await page.waitForTimeout(500);
  }
  await shot(`never_${name}.png`);
  throw new Error(`the app never showed "${name}"`);
}

await page.goto(first, { waitUntil: "domcontentloaded", timeout: 180000 });
ok(Boolean(await where("app_home", 400)), "the app came up, signed in");
await page.waitForTimeout(Number(args.load || 15000));

// A Studio model in. In a browser a part not yet fetched is said to be
// arriving, and the model is opened again once it has, as the status bar
// tells a person to.
let note = null;
for (let attempt = 0; attempt < 3; attempt++) {
  await openFromFile(page, bay, { shots: out });
  note = await until((s) => /^opened \d+ parts/i.test(s.said || ""), 240);
  console.log(`        the status bar: "${note ? note.said : (await state()).said}"`);
  if (note && !/arriving/.test(note.said)) break;
  await page.waitForTimeout(20000);
}
ok((await state()).bricks === 6, `bay_2025.io opened through Open… > From a file: ${(await state()).bricks} parts`);
ok(Boolean(note) && /opened 6 parts/i.test(note.said) && !/not shown|left out/.test(note.said),
  `and the Part Designer part is built too, none said not shown: "${note ? note.said : ""}"`);
await page.waitForTimeout(6000);
await shot("1_bay.png");

// ...and out again, as a Studio file.
const download = await exportFromFile(page, "BrickLink Studio model", { shots: out });
ok(Boolean(download), `File > Export > BrickLink Studio model downloads ${download ? download.suggestedFilename() : "nothing"}`);
// Named as Save as names it: the name its tab says, which Save as offers
// (both ModelBar.model_name). A file opened goes by its file's name since
// c360f340f (12-25, APP_UX15 F1), so bay_2025.io is "bay_2025" in its tab, in
// Save as and in its export; this line asked for "Bay 2025.io", the title the
// app made of the file's name before then, and failed on every build after.
// Case, spaces and a comma kept are asked at the end, of a name that has them.
const bayName = tabOf(await state());
ok(Boolean(download) && bayName !== "" && download.suggestedFilename() === `${bayName}.io`,
  `...named as Save as names the model, its tab's "${bayName}": "${download ? download.suggestedFilename() : "nothing"}"`);
const exported = `${out}/exported.io`;
let members = {};
if (download) {
  await download.saveAs(exported);
  try {
    members = JSON.parse(execFileSync("python3", ["-I", "-c", `
import json, sys, zipfile
z = zipfile.ZipFile(sys.argv[1])
assert z.testzip() is None
ldr = z.read("model.ldr").decode("utf-8")
print(json.dumps({"names": z.namelist(), "parts": sum(1 for l in ldr.splitlines() if l.startswith("1 ")),
                  "crlf": "\\r\\n" in ldr, "info": json.loads(z.read(".info")),
                  "thumbnail": z.read("thumbnail.png")[:8].hex() if "thumbnail.png" in z.namelist() else ""}))
`, exported], { encoding: "utf8" }));
  } catch (e) {
    members = { error: String(e.stderr || e).slice(0, 300) };
  }
}
ok(download && /\.io$/.test(download.suggestedFilename())
  && JSON.stringify(members.names) === JSON.stringify(["model.ldr", ".info", "errorPartList.err", "thumbnail.png"]),
  `a zip Python's zipfile tests clean, holding ${JSON.stringify(members.names || members.error)}`);
// Six: its five and the Part Designer part, written back to the file
// (SourceFile), where it was left out before 2026-10-16.
ok(members.info && members.info.total_parts === 6 && members.crlf && members.thumbnail === "89504e470d0a1a0a",
  `its model.ldr in Studio's line ends, .info counting ${members.info ? members.info.total_parts : "?"} parts, `
  + `and a PNG thumbnail drawn in the browser (${members.thumbnail ? "PNG" : "none"})`);

// ...and that file in again.
if (download) {
  await openFromFile(page, exported, { shots: out });
  const again = await until((s) => /^opened \d+ parts/i.test(s.said || "") && s.bricks === 6, 240);
  ok(Boolean(again), `the exported .io opens again: ${(await state()).bricks} parts, "${(await state()).said}"`);
  await page.waitForTimeout(4000);
  await shot("3_reopened.png");
}

// A picture called .io is not a Studio model, and is said not to be.
await openFromFile(page, notStudio, { shots: out });
const refused = await until((s) => /not a Studio \.io file/.test(s.said || ""), 60);
ok(Boolean(refused) && (await state()).bricks === 6,
  `a picture renamed .io is refused, the model left as it was: "${(await state()).said}"`);

// A Studio file whose parts the library has not got: each from the file.
await openFromFile(page, whole, { shots: out });
const wholeSaid = await until((s) => /^opened \d+ parts/i.test(s.said || ""), 240);
ok(Boolean(wholeSaid) && (await state()).bricks === 6 && /^opened 6 parts/i.test(wholeSaid.said)
  && !/not shown|left out|not in the library/.test(wholeSaid.said),
  `whole_2025.io opens whole, its parts the library has not got from the file: ${(await state()).bricks} parts, "${wholeSaid ? wholeSaid.said : (await state()).said}"`);
await page.waitForTimeout(6000);
await shot("4_whole.png");

// A model whose name has capitals, spaces and a comma keeps them in each of
// its own files, as Save as offers it: "Kingfisher Lock, my version" was
// exported as "kingfisher_lock,_my_version.io" (uxaudit14 #10). The Studio
// file copied under such a name and opened goes by it (c360f340f).
const NAMED = "Bay Window, my version";
const namedFile = `${out}/${NAMED}.io`;
copyFileSync(bay, namedFile);
await openFromFile(page, namedFile, { shots: out });
const namedOpen = await until((s) => /^opened \d+ parts/i.test(s.said || "") && tabOf(s) === NAMED, 240);
ok(Boolean(namedOpen), `"${NAMED}.io" opened through the picker, its tab "${tabOf(await state())}"`);
const namedIo = namedOpen ? await exportFromFile(page, "BrickLink Studio model", { shots: out }) : null;
ok(Boolean(namedIo) && namedIo.suggestedFilename() === `${NAMED}.io`,
  `...its Studio export named as written: "${namedIo ? namedIo.suggestedFilename() : "nothing"}"`);
const namedLdraw = namedOpen ? await exportFromFile(page, "LDraw model", { shots: out }) : null;
ok(Boolean(namedLdraw) && [`${NAMED}.ldr`, `${NAMED}.mpd`].includes(namedLdraw.suggestedFilename()),
  `...and its LDraw export too: "${namedLdraw ? namedLdraw.suggestedFilename() : "nothing"}"`);
await shot("5_named.png");

await browser.close();

for (const line of errors.slice(0, 8)) console.log(`  error: ${line}`);
const failed = said.filter((l) => l.includes("FAIL")).length + errors.length;
writeFileSync(`${out}/result.txt`, said.join("\n") + "\n");
console.log(failed
  ? `io flow: ${failed} problem(s); screenshots in ${out}`
  : `io flow: a Studio model opened, exported as .io, opened again, and a non-Studio file refused; screenshots in ${out}`);
process.exit(failed ? 1 : 0);
