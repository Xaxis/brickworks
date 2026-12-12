// The account button wears the signed-in builder's own face in the web build
// (avatar, 12-07; the owner: "the user account icon isnt loading the users
// account image/minifig in the app"): the real export fetching the real
// pictures over the wire, decoding them in the browser and drawing them on
// Account (BwFace).
//
//   set -a; . ./.env; set +a
//   heavy node tools/web/app_face_flow.mjs --url=http://127.0.0.1:PORT/index.html [--out=DIR]
//
// (The site's own avatars, pictures chosen on Edit profile, are
// avatar_flow.mjs's.) Signed in as the checks' test account (browser.mjs, never the owner's). Who
// that account is, the deployment's word with the feed's count
// (api/_notifications.js feedCount's me), is answered here as Ada
// (@ada-builds) with no picture of her own, and her minifigure is the one
// api/_minifig.js draws from her handle, made in this process by the real
// code; her own picture, once she "saves" one on Edit profile, is
// tests/fixtures/avatar/own_lia.jpg. Nothing is sent to brickworks.diy.
//
//   1. Account wears Ada's minifigure, fetched from ?op=avatar&handle=ada-builds
//      and drawn (state.face: pictured, its address), not the person.
//   2. A picture saved on the site: at the next telling (Account opened asks
//      again) Account wears it, ?op=avatar&id=, with no blank between.
// --out=DIR keeps a close-up of the bar's right end at each.
import { launch, START_MS } from "./browser.mjs";
import { minifigJpeg } from "../../api/_minifig.js";
import { minifigOf } from "../../web/card.js";
import { decodePicture } from "../../api/_photo.js";
import { mkdirSync, readFileSync } from "node:fs";

const arg = (name, fallback = "") => {
  const given = process.argv.find((one) => one.startsWith(`--${name}=`));
  return given ? given.slice(name.length + 3) : fallback;
};
const url = arg("url");
const out = arg("out");
if (!url) {
  console.log("usage: node tools/web/app_face_flow.mjs --url=http://127.0.0.1:PORT/index.html [--out=DIR]");
  process.exit(2);
}
if (out) mkdirSync(out, { recursive: true });

const OWN = "/api/people?op=avatar&id=Av4tarAda1";
let failures = 0;
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failures += 1;
};

const minifig = Buffer.from(await minifigJpeg(minifigOf("ada-builds")));
const own = readFileSync(new URL("../../tests/fixtures/avatar/own_lia.jpg", import.meta.url));
let me = { handle: "ada-builds", name: "Ada" };
const asked = { feed: 0, minifig: 0, own: 0 };

const browser = await launch({ quiet: true });
let code = 1;
try {
  const page = await browser.newPage({ viewport: { width: 1440, height: 900 } });
  await page.route(/\/api\/people\?op=feed_count/, (route) => {
    asked.feed += 1;
    return route.fulfill({ status: 200, contentType: "application/json",
      body: JSON.stringify({ count: 0, notifications: 0, feed: 0, signed_in: true, ready: true, me }) });
  });
  await page.route(/\/api\/people\?op=avatar&handle=ada-builds$/, (route) => {
    asked.minifig += 1;
    return route.fulfill({ status: 200, contentType: "image/jpeg", body: minifig });
  });
  await page.route(/\/api\/people\?op=avatar&id=Av4tarAda1$/, (route) => {
    asked.own += 1;
    return route.fulfill({ status: 200, contentType: "image/jpeg", body: own });
  });
  await page.goto(url, { waitUntil: "load", timeout: START_MS });
  const face = () => page.evaluate(() => (window.brickworksState || {}).face || null);
  const until = async (test, ms) => {
    const end = Date.now() + ms;
    let now = await face();
    while (!test(now) && Date.now() < end) {
      await page.waitForTimeout(500);
      now = await face();
    }
    return now;
  };
  console.log(`app_face_flow: ${url}`);
  let now = await until((f) => f && f.pictured && String(f.address).endsWith("op=avatar&handle=ada-builds"), START_MS);
  check(`1. Account wears Ada's minifigure, fetched and decoded (${JSON.stringify(now)}; asked ${JSON.stringify(asked)})`,
    Boolean(now && now.shown && now.pictured && now.letter === "A" && asked.minifig >= 1));
  // On the screen, as a person sees it once it has faded in: her skin's
  // yellow inside Account, not an empty ring or a disc of her colour.
  await page.waitForTimeout(1500);
  const seen = await skin(page);
  check(`1. ...and on the screen: her yellow face inside Account (${seen.toFixed(1)}% of it)`, seen >= 3);
  await shot(page, "minifig");
  // She saves a picture of her own on the site's Edit profile.
  me = { handle: "ada-builds", name: "Ada", picture: OWN };
  const controls = await page.evaluate(() => window.brickworksControls || {});
  const account = controls.account;
  if (account) {
    await page.mouse.click(account.x, account.y);
    let blank = false;
    now = await until((f) => {
      if (f && !f.pictured) blank = true;
      return f && f.pictured && String(f.address).endsWith(OWN);
    }, 60000);
    check(`2. at the next telling (Account opened) her own picture, with no blank between (${JSON.stringify(now)})`,
      Boolean(now && now.pictured && String(now.address).endsWith(OWN) && !blank && asked.own >= 1));
    await page.keyboard.press("Escape");
    await page.waitForTimeout(1500);
    const again = await skin(page);
    check(`2. ...and on the screen (${again.toFixed(1)}% her yellow)`, again >= 3);
    await shot(page, "picture");
  } else {
    check("2. Account is on the bar to open", false);
  }
  code = failures === 0 ? 0 : 1;
} finally {
  await browser.close();
}
console.log(`\napp_face_flow: ${failures === 0 ? "Account wears the builder's face" : `${failures} FAIL`}`);
process.exit(code);

/// How much of Account, as drawn on the page, is a minifigure's yellow
/// skin (LEGO yellow: red and green high, blue low), in percent.
async function skin(page) {
  const controls = await page.evaluate(() => window.brickworksControls || {});
  const at = controls.account;
  if (!at) return 0;
  const half = 13;
  const png = await page.screenshot({ clip: { x: at.x - half, y: at.y - half, width: half * 2, height: half * 2 } });
  const { data, width, height } = await decodePicture(png, "image/png");
  let yellow = 0;
  for (let i = 0; i < width * height * 4; i += 4) {
    if (data[i] > 190 && data[i + 1] > 150 && data[i + 2] < 110) yellow += 1;
  }
  return (100 * yellow) / (width * height);
}

async function shot(page, tag) {
  if (!out) return;
  const viewport = page.viewportSize();
  const path = `${out}/web_${tag}.png`;
  await page.screenshot({ path, clip: { x: viewport.width - 560, y: 0, width: 560, height: 44 } });
  console.log(`    picture: ${path}`);
}
