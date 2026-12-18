// A return visit's Continue tile (APP_UX13 returnvisit, APP_UX14 startcut,
// src/ui/studio_start.gd): in a real browser, against a local relay or a
// deployment, a builder comes back to the studio and Continue's newest tile
// shows the model it opens, whole, the first time it shows anything; and the
// console says no "Lambda capture ... was freed".
//
//   set -a; . ./.env; set +a
//   node tools/web/relay_server.mjs 14261 --static=build/web &
//   node tools/web/returnvisit_flow.mjs --url=http://127.0.0.1:14261 --out=DIR [--visits=5]
//   BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/returnvisit_flow.mjs --url=<preview> --out=DIR
//
// One throwaway builder at a Resend test address, deleted at the end with
// their models, signed in on each browser by a session of its own (a session
// one browser has renewed is refused to another). Never the site's owner;
// never brickworks.diy.
//
// The models are made of parts the web build does not carry (neither its pack
// nor its later part), so a tile's drawing waits on the network as a set's
// own version did in round thirteen's walk (346-2 House with Car, a house
// with holes in it). Before each visit a new one is kept with their account,
// as one made on another device: so each visit's newest tile is drawn there
// and then, never a picture kept from before.
//
// At 1280 x 800 and 390 x 844 (a phone, touch), each --visits times in the
// same browser (its cache and its files kept, as a person's): the tile's
// first picture is cropped the moment it shows, and again 20 s later. The
// first must be the settled one (mean channel difference under 6 of 255;
// a picture with parts missing differs far more), and where the build tells
// it, the tile's picture is the whole model (studio_start.whole).
// Pictures, crops and summary.json in --out.
import { launch } from "./browser.mjs";
import { deleteAccount, mintSession, STORAGE_KEY } from "./session.mjs";
import { mkdirSync, writeFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
import { gzipSync, inflateSync } from "node:zlib";
import path from "node:path";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = String(args.url || "http://127.0.0.1:14261").replace(/\/+$/, "").replace(/\/app$/, "");
if (/(^|\.)brickworks\.diy$/i.test(new URL(site).hostname)) throw new Error("returnvisit_flow: never against brickworks.diy");
const out = path.resolve(String(args.out || "shots/returnvisit"));
mkdirSync(out, { recursive: true });
const VISITS = Number(args.visits || 5);
const bypass = process.env.BW_BYPASS || "";
const headers = bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};
const rand = randomBytes(4).toString("hex");
const builderEmail = `delivered+bw-returnvisit-${rand}@resend.dev`;
const OPEN_S = 300;
const SETTLE_MS = 20000;
const SAME = 6;
const SIZES = [{ name: "1280", width: 1280, height: 800, touch: false }, { name: "390", width: 390, height: 844, touch: true }];

let failed = 0;
const check = (what, ok, detail = "") => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}${detail ? ` (${detail})` : ""}`);
  if (!ok) failed += 1;
  return ok;
};
const summary = { site, visits: [] };

// A small house of real parts the build does not carry (tools/web_pack.py
// leaves them out: none is in a bundled model, the palette or the smallest
// of its family), the n-th a little different so its file is new.
const house = (n, name) => [
  `0 ${name}`, `0 Name: ${name.toLowerCase().replace(/\W+/g, "_")}.ldr`, "0 Author: returnvisit flow",
  "1 72 0 0 0 1 0 0 0 1 0 0 0 1 4201.dat",
  ...[-24, -48, -72].flatMap((y) => [
    `1 ${n % 2 ? 4 : 320} -40 ${y} -70 1 0 0 0 1 0 0 0 1 2653.dat`,
    `1 ${n % 2 ? 4 : 320} 40 ${y} -70 1 0 0 0 1 0 0 0 1 2653.dat`,
    `1 15 -70 ${y} 0 0 0 1 0 1 0 -1 0 0 2653.dat`,
    `1 15 70 ${y} 0 0 0 1 0 1 0 -1 0 0 2653.dat`]),
  "1 15 -40 -24 70 1 0 0 0 1 0 0 0 1 60593c01.dat",
  "1 4 40 -24 70 1 0 0 0 1 0 0 0 1 33bc01.dat",
  ...[-60, -20, 20, 60].map((z) => `1 ${n % 3 ? 4 : 28} 0 -104 ${z} 0 0 1 0 1 0 -1 0 0 2445.dat`),
  `1 14 0 -112 0 1 0 0 0 1 0 0 0 1 6191.dat`,
  `1 2 ${-60 + (n % 4) * 20} -24 50 1 0 0 0 1 0 0 0 1 30565.dat`,
  `0 // returnvisit flow ${rand} ${n}`, ""].join("\r\n");

async function api(pathname, { method = "GET", token, body } = {}) {
  const sent = { ...headers };
  if (token) sent.authorization = `Bearer ${token}`;
  if (body !== undefined) sent["content-type"] = "application/json";
  const reply = await fetch(`${site}${pathname}`, { method, headers: sent, body: body === undefined ? undefined : JSON.stringify(body) });
  return { status: reply.status, body: await reply.json().catch(() => ({})) };
}

const keep = (who, name, model) => api("/api/models", { method: "POST", token: who.access_token,
  body: { name, base: 0, model: gzipSync(Buffer.from(model, "utf8")).toString("base64") } });

const state = (page) => page.evaluate(() => (window.brickworksState || {}).studio_start || {}).catch(() => ({}));
const tileAt = (page) => page.evaluate(() => (window.brickworksControls || {}).start_continue_0 || null).catch(() => null);

async function crop(page, at, file) {
  const clip = { x: Math.max(0, at.x - at.w / 2), y: Math.max(0, at.y - at.h / 2), width: at.w, height: at.h };
  const shot = await page.screenshot({ clip, timeout: 90000 }).catch(() => null);
  if (shot) writeFileSync(path.join(out, file), shot);
  return shot;
}

/// The mean difference of two crops of one tile, per channel of 255: the
/// picture's top three quarters, where the model is drawn (the name under it
/// is the same words either way).
function differ(a, b) {
  if (!a || !b) return 255;
  const pa = decodePng(a);
  const pb = decodePng(b);
  const w = Math.min(pa.width, pb.width);
  const h = Math.floor(Math.min(pa.height, pb.height) * 0.75);
  let sum = 0;
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const i = (y * pa.width + x) * pa.channels;
      const j = (y * pb.width + x) * pb.channels;
      sum += Math.abs(pa.data[i] - pb.data[j]) + Math.abs(pa.data[i + 1] - pb.data[j + 1]) + Math.abs(pa.data[i + 2] - pb.data[j + 2]);
    }
  }
  return sum / (w * h * 3);
}

// A PNG as Playwright writes one: 8 bits a channel, RGB or RGBA, not
// interlaced (bin_tiles_flow.mjs's).
function decodePng(buffer) {
  let at = 8;
  let width = 0, height = 0, channels = 0;
  const idat = [];
  while (at < buffer.length) {
    const length = buffer.readUInt32BE(at);
    const type = buffer.toString("ascii", at + 4, at + 8);
    const body = buffer.subarray(at + 8, at + 8 + length);
    if (type === "IHDR") {
      width = body.readUInt32BE(0);
      height = body.readUInt32BE(4);
      channels = { 2: 3, 6: 4 }[body[9]];
    } else if (type === "IDAT") idat.push(body);
    at += 12 + length;
  }
  const raw = inflateSync(Buffer.concat(idat));
  const stride = width * channels;
  const data = Buffer.alloc(stride * height);
  for (let y = 0; y < height; y++) {
    const filter = raw[y * (stride + 1)];
    const line = raw.subarray(y * (stride + 1) + 1, (y + 1) * (stride + 1));
    for (let x = 0; x < stride; x++) {
      const a = x >= channels ? data[y * stride + x - channels] : 0;
      const b = y > 0 ? data[(y - 1) * stride + x] : 0;
      const c = x >= channels && y > 0 ? data[(y - 1) * stride + x - channels] : 0;
      let v = line[x];
      if (filter === 1) v += a;
      else if (filter === 2) v += b;
      else if (filter === 3) v += (a + b) >> 1;
      else if (filter === 4) {
        const p = a + b - c;
        const pa = Math.abs(p - a), pb = Math.abs(p - b), pc = Math.abs(p - c);
        v += pa <= pb && pa <= pc ? a : (pb <= pc ? b : c);
      }
      data[y * stride + x] = v & 255;
    }
  }
  return { width, height, channels, data };
}

const browser = await launch({ signedOut: true });
let builder = null;
let n = 0;
try {
  console.log("a builder, and a house of parts the build does not carry kept with their account");
  builder = await mintSession(builderEmail);
  for (const size of SIZES) {
    const made = await browser.newContext({ viewport: { width: size.width, height: size.height }, extraHTTPHeaders: headers,
      colorScheme: "dark", ...(size.touch ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
    // Each device signed in on its own, as a person signs in on each: one
    // minted session handed to both was spent by the first browser's seven
    // renewals, and the phone's start was refused it ("Invalid Refresh Token:
    // Already Used") and met a first visit, signed out (returnvisit, 12-18).
    const device = await mintSession(builderEmail);
    await made.addInitScript(([name, value]) => {
      try { if (!localStorage.getItem(name)) localStorage.setItem(name, value); } catch {}
    }, [STORAGE_KEY, JSON.stringify(device.kept)]);
    const page = await made.newPage();
    let freed = 0;
    let scriptErrors = 0;
    page.on("console", (m) => {
      const words = m.text();
      if (/Lambda capture at index \d+ was freed/.test(words)) freed += 1;
      if (/SCRIPT ERROR/.test(words)) scriptErrors += 1;
    });
    // A first visit on this device: the studio up, the account's models brought here.
    n += 1;
    const firstName = `Return House ${rand} ${n}`;
    check(`${size.name}: “${firstName}” kept with their account`, [200, 201].includes((await keep(builder, firstName, house(n, firstName))).status));
    await page.goto(`${site}/app?start`, { waitUntil: "load" });
    const up = Date.now() + OPEN_S * 1000;
    let who = "";
    while (Date.now() < up && !((await state(page)).here >= 1)) {
      who = await page.evaluate(() => (window.brickworksAccount || {}).state || "").catch(() => "");
      if (who === "signed_out" || who === "unreachable") break;
      await page.waitForTimeout(500);
    }
    who = await page.evaluate(() => (window.brickworksAccount || {}).state || "").catch(() => "");
    if (!check(`${size.name}: this device is signed in as the builder (${who || "no account state"})`, who === "signed_in")) {
      await page.screenshot({ path: path.join(out, `start_${size.name}.png`), timeout: 90000 }).catch(() => {});
      await made.close();
      continue;
    }
    await page.waitForTimeout(3000);
    for (let visit = 1; visit <= VISITS; visit++) {
      n += 1;
      const name = `Return House ${rand} ${n}`;
      await keep(builder, name, house(n, name));
      await new Promise((done) => setTimeout(done, 1100));
      const freedBefore = freed;
      const began = Date.now();
      await page.reload({ waitUntil: "load" });
      // The newest tile's first picture, the moment it shows.
      let shownAt = 0;
      let firstAt = 0;
      let first = null;
      let firstState = {};
      const end = Date.now() + OPEN_S * 1000;
      while (Date.now() < end) {
        const now = await state(page);
        if (now.shown && !shownAt) shownAt = Date.now();
        const names = now.names || [];
        if (now.shown && names[0] === name && now.pictured >= 1) {
          const at = await tileAt(page);
          if (at) {
            first = await crop(page, at, `first_${size.name}_${visit}.png`);
            firstAt = Date.now();
            firstState = now;
            break;
          }
        }
        await page.waitForTimeout(100);
      }
      await page.waitForTimeout(SETTLE_MS);
      const at = await tileAt(page);
      const settled = at ? await crop(page, at, `settled_${size.name}_${visit}.png`) : null;
      const late = await state(page);
      if (visit === 1) await page.screenshot({ path: path.join(out, `start_${size.name}.png`), timeout: 90000 }).catch(() => {});
      const diff = differ(first, settled);
      const told = typeof firstState.whole === "number";
      const record = { size: size.name, visit, name, first_ms: firstAt ? firstAt - began : null,
        after_shown_ms: firstAt && shownAt ? firstAt - shownAt : null, diff: Math.round(diff * 10) / 10,
        whole_at_first: told ? firstState.whole : null, pictured_at_first: firstState.pictured ?? null,
        whole_late: late.whole ?? null, freed: freed - freedBefore };
      summary.visits.push(record);
      check(`${size.name} visit ${visit}: the newest tile's first picture is its model whole (differs from the settled one by `
        + `${record.diff} of 255${told ? `; whole tiles ${firstState.whole} of ${firstState.pictured} pictured` : ""}), `
        + `${record.first_ms} ms after the reload`,
        Boolean(first) && diff < SAME && (!told || firstState.whole >= 1));
      check(`${size.name} visit ${visit}: no "Lambda capture ... was freed" in the console`, record.freed === 0, `${record.freed}`);
    }
    // Once more in the light, and at 390 in German (?lang=de), for the pictures.
    await page.emulateMedia({ colorScheme: "light" });
    n += 1;
    const lightName = `Return House ${rand} ${n}`;
    await keep(builder, lightName, house(n, lightName));
    await new Promise((done) => setTimeout(done, 1100));
    await page.goto(`${site}/app?start${size.touch ? "&lang=de" : ""}`, { waitUntil: "load" });
    const lit = Date.now() + OPEN_S * 1000;
    while (Date.now() < lit) {
      const now = await state(page);
      const listed = now.shown && (now.names || [])[0] === lightName;
      if (listed && (typeof now.whole === "number" ? now.whole >= 1 : now.pictured >= 1)) break;
      await page.waitForTimeout(250);
    }
    await page.waitForTimeout(SETTLE_MS / 2);
    await page.screenshot({ path: path.join(out, `start_${size.name}_light${size.touch ? "_de" : ""}.png`), timeout: 90000 })
      .catch(() => {});
    check(`${size.name}: no script errors in the console`, scriptErrors === 0, `${scriptErrors}`);
    await made.close();
  }
} catch (trouble) {
  check(`the flow ran through (${String(trouble).split("\n")[0]})`, false);
} finally {
  await browser.close().catch(() => {});
  if (builder) check("the builder's account deleted", await deleteAccount(builderEmail).catch(() => false));
  writeFileSync(path.join(out, "summary.json"), JSON.stringify(summary, null, 2));
}
console.log(failed ? `returnvisit_flow: ${failed} FAIL` : "returnvisit_flow: all ok");
process.exit(failed ? 1 : 0);
