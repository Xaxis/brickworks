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
// same browser (its cache and its files kept, as a person's): the newest
// tile's first picture is cropped the moment it shows (studio_start.newest,
// that tile's own, not any tile's), and again 20 s later. The first must be
// the settled one (mean channel difference under 6 of 255; a picture with
// parts missing differs far more), and where the build tells it, the tile's
// picture is the whole model (studio_start.whole). Each time Continue is
// built again meanwhile (studio_start.built), the tile is cropped then too
// and held to the settled one: a rebuild never sends it back to breathing.
//
// After each visit the account's own rows (GET /api/models) are the models
// the flow kept, no more: no "My build" a device saved of a model it opened
// from the account (continuecopy, 12-18: a phone's first return kept the
// house it opened as a new model). Each browser's saves (brickworks:kept,
// brickworks:saved) and its model's title as it changes are in
// app_SIZE.log, the rows in rows_SIZE.log. --sizes=390 runs one size.
// Pictures, crops and summary.json in --out.
import { launch } from "./browser.mjs";
import { deleteAccount, mintSession, STORAGE_KEY } from "./session.mjs";
import { appendFileSync, mkdirSync, writeFileSync } from "node:fs";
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
const SIZES = [{ name: "1280", width: 1280, height: 800, touch: false }, { name: "390", width: 390, height: 844, touch: true }]
  .filter((size) => !args.sizes || String(args.sizes).split(",").includes(size.name));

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

/// The account's rows as it keeps them (name, version, saved_at), written to
/// rows_SIZE.log under [label]: the database's word on what was kept.
async function rows(who, size, label) {
  const got = await api("/api/models", { token: who.access_token });
  const list = Array.isArray(got.body?.models) ? got.body.models : null;
  appendFileSync(path.join(out, `rows_${size}.log`), `${new Date().toISOString()} ${label}: ${got.status}, `
    + `${list ? list.length : "no list"} row(s)\n${(list || []).map((one) => `  ${one.name} v${one.version} `
      + `${one.parts} parts saved ${one.saved_at}`).join("\n")}\n`);
  return list;
}

/// What one browser's app does that keeps a model: each save the page is told
/// of (brickworks:kept, a model kept by a name of its own; brickworks:saved),
/// with the model's title then, and the title and parts as they change.
const SAVES_SAID = () => {
  // Each tab's bound file, by name, in brickworksState.tabs.files.
  window.brickworksTabFiles = true;
  for (const what of ["kept", "saved"]) {
    addEventListener(`brickworks:${what}`, () => {
      const said = window.brickworksState || {};
      console.log(`[returnvisit] ${what}: “${said.title}” ${said.bricks} parts, tabs ${JSON.stringify((said.tabs || {}).titles || [])}`);
    });
  }
};
function watchApp(page, size, began) {
  const file = path.join(out, `app_${size}.log`);
  let last = "";
  let stopped = false;
  const at = () => `${((Date.now() - began.at) / 1000).toFixed(1)} s`;
  page.on("console", (m) => {
    if (m.text().startsWith("[returnvisit]")) appendFileSync(file, `${at()} ${m.text()}\n`);
  });
  (async () => {
    while (!stopped) {
      const now = await page.evaluate(() => {
        const said = window.brickworksState || {};
        const start = said.studio_start || {};
        return JSON.stringify({ title: said.title, bricks: said.bricks, awaited: said.awaited, tabs: (said.tabs || {}).titles,
          dirty: (said.tabs || {}).dirty, files: Object.keys((said.tabs || {}).files || {}), continue: start.names,
          built: start.built });
      }).catch(() => "");
      if (now && now !== last) {
        appendFileSync(file, `${at()} ${now}\n`);
        last = now;
      }
      await new Promise((done) => setTimeout(done, 300));
    }
  })();
  return { mark: (words) => appendFileSync(file, `${at()} -- ${words}\n`), stop: () => { stopped = true; } };
}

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
    await made.addInitScript(SAVES_SAID);
    const page = await made.newPage();
    const began = { at: Date.now() };
    const app = watchApp(page, size.name, began);
    // The account's rows against the models this flow kept (n so far): a
    // device that saved one of its own is a copy nobody asked for.
    const rowsHold = async (label) => {
      const list = await rows(builder, size.name, label);
      const copies = (list || []).filter((one) => /^My build/.test(String(one.name)));
      check(`${size.name} ${label}: the account keeps the ${n} model(s) this flow kept and no copy `
        + `(${list ? `${list.length} row(s)${copies.length ? `, ${copies.map((one) => `“${one.name}”`).join(", ")}` : ""}` : "no list"})`,
        Boolean(list) && list.length === n && copies.length === 0);
    };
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
    app.mark(`first visit: “${firstName}” kept with the account, the studio opened`);
    await page.goto(`${site}/app?start`, { waitUntil: "load" });
    const up = Date.now() + OPEN_S * 1000;
    let who = "";
    while (Date.now() < up && !((await state(page)).here >= 1)) {
      who = await page.evaluate(() => (window.brickworksAccount || {}).state || "").catch(() => "");
      if (who === "signed_out" || who === "unreachable") break;
      await page.waitForTimeout(500);
    }
    who = await page.evaluate(() => (window.brickworksAccount || {}).state || "").catch(() => "");
    app.mark(`the first of the account's models here (${who})`);
    if (!check(`${size.name}: this device is signed in as the builder (${who || "no account state"})`, who === "signed_in")) {
      await page.screenshot({ path: path.join(out, `start_${size.name}.png`), timeout: 90000 }).catch(() => {});
      app.stop();
      await made.close();
      continue;
    }
    await page.waitForTimeout(3000);
    await rowsHold("first visit");
    for (let visit = 1; visit <= VISITS; visit++) {
      n += 1;
      const name = `Return House ${rand} ${n}`;
      await keep(builder, name, house(n, name));
      await new Promise((done) => setTimeout(done, 1100));
      const freedBefore = freed;
      const began = Date.now();
      app.mark(`visit ${visit}: “${name}” kept with the account, the page reloaded`);
      await page.reload({ waitUntil: "load" });
      // The newest tile's first picture, the moment it shows: that tile's
      // own (studio_start.newest), not any tile's (pictured counts them all,
      // and an older tile drawn first let the crop be the newest one's bone).
      let shownAt = 0;
      let firstAt = 0;
      let first = null;
      let asked = null;
      let framedMs = null;
      let firstState = {};
      const end = Date.now() + OPEN_S * 1000;
      while (Date.now() < end) {
        const now = await state(page);
        if (now.shown && !shownAt) shownAt = Date.now();
        const names = now.names || [];
        const newestShown = typeof now.newest === "object" && now.newest ? Boolean(now.newest.pictured) : now.pictured >= 1;
        if (now.shown && names[0] === name && newestShown) {
          const at = await tileAt(page);
          if (at) {
            // What the page shows lags what the app last said by whatever
            // frames SwiftShader has still to finish: a crop taken at once
            // showed the frame before (flow_c07680b87, 1280 visit 2: the
            // older house still in the newest's place 5 s after the app had
            // put it first; 390 visits 2 and 5: the bone before the picture
            // landed). So the tile is cropped at once (asked_) and again once
            // the page has drawn two frames since (first_), the one a person
            // sees, and the check is held to that; both are in the summary.
            asked = await crop(page, at, `asked_${size.name}_${visit}.png`);
            const asking = Date.now();
            await Promise.race([page.evaluate(() => new Promise((done) =>
              requestAnimationFrame(() => requestAnimationFrame(() => done())))), page.waitForTimeout(20000)]).catch(() => {});
            framedMs = Date.now() - asking;
            const drawn = await state(page);
            const there = await tileAt(page);
            first = await crop(page, there || at, `first_${size.name}_${visit}.png`);
            firstAt = Date.now();
            firstState = (drawn.names || [])[0] === name ? drawn : now;
            break;
          }
        }
        await page.waitForTimeout(100);
      }
      // The 20 s it settles, watched: each time Continue is built again after
      // the first picture (studio_start.built), the newest tile is cropped
      // then too, while it is still that model's, so a picture that went back
      // to breathing is seen as it was.
      const builtAtFirst = Number(firstState.built || 0);
      let rebuilt = null;
      const settle = Date.now() + SETTLE_MS;
      while (Date.now() < settle) {
        await page.waitForTimeout(250);
        const now = await state(page);
        if (!rebuilt && first && Number(now.built || 0) > builtAtFirst && (now.names || [])[0] === name) {
          const there = await tileAt(page);
          rebuilt = there ? await crop(page, there, `rebuilt_${size.name}_${visit}.png`) : null;
        }
      }
      const at = await tileAt(page);
      const settled = at ? await crop(page, at, `settled_${size.name}_${visit}.png`) : null;
      const late = await state(page);
      if (visit === 1) await page.screenshot({ path: path.join(out, `start_${size.name}.png`), timeout: 90000 }).catch(() => {});
      const diff = differ(first, settled);
      const told = typeof firstState.whole === "number";
      const record = { size: size.name, visit, name, first_ms: firstAt ? firstAt - began : null,
        after_shown_ms: firstAt && shownAt ? firstAt - shownAt : null, diff: Math.round(diff * 10) / 10,
        whole_at_first: told ? firstState.whole : null, pictured_at_first: firstState.pictured ?? null,
        whole_late: late.whole ?? null, freed: freed - freedBefore,
        newest_late: (late.names || [])[0] ?? null,
        built_after_first: Number(late.built || 0) - builtAtFirst,
        builds: (late.builds || []).slice(-Math.max(1, Number(late.built || 0) - builtAtFirst + 1)),
        rebuilt_diff: rebuilt ? Math.round(differ(rebuilt, settled) * 10) / 10 : null,
        asked_diff: asked ? Math.round(differ(asked, settled) * 10) / 10 : null, framed_ms: framedMs };
      summary.visits.push(record);
      console.log(`    (${size.name} visit ${visit}: Continue built ${record.built_after_first} more time(s) after its first `
        + `picture${record.builds.map((b) => `; ${b.why || "?"} at ${b.ms} ms: ${JSON.stringify(b.tiles || [])}`).join("")}`
        + `${rebuilt ? `; cropped then, ${record.rebuilt_diff} of 255 from the settled one` : ""}; cropped as the app said `
        + `it, ${record.asked_diff} of 255 from the settled one, two frames drawn ${framedMs} ms later)`);
      check(`${size.name} visit ${visit}: the newest tile's first picture is its model whole (differs from the settled one by `
        + `${record.diff} of 255${told ? `; whole tiles ${firstState.whole} of ${firstState.pictured} pictured` : ""}), `
        + `${record.first_ms} ms after the reload`,
        Boolean(first) && diff < SAME && (!told || firstState.whole >= 1) && record.newest_late === name);
      if (rebuilt) {
        check(`${size.name} visit ${visit}: Continue built again keeps the tile's picture (${record.rebuilt_diff} of 255 from the settled one)`,
          record.rebuilt_diff < SAME);
      }
      check(`${size.name} visit ${visit}: no "Lambda capture ... was freed" in the console`, record.freed === 0, `${record.freed}`);
      await rowsHold(`visit ${visit}`);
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
    await rowsHold("light visit");
    check(`${size.name}: no script errors in the console`, scriptErrors === 0, `${scriptErrors}`);
    app.stop();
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
