// Building together, in real browsers and the desktop app at once: two
// people build one model live, each in their own copy of the app.
//
//   tools/export.sh web
//   set -a; . ./.env; set +a
//   node tools/web/relay_server.mjs 9011 --static=build/web --hold=together_sessions,together_ops,together_people,together_snapshot_parts &
//   node tools/web/together_flow.mjs --url=http://127.0.0.1:9011 --out=shots/together
//   BW_BYPASS=… node tools/web/together_flow.mjs --url=<a preview> --out=DIR     once together.sql is applied
//   ... --desktop=no                                                              without the desktop's half
//
// Two browser contexts, each a person with their own account (throwaway
// ones at Resend's test addresses, deleted at the end); the second is under
// 13, who builds together like anyone and is never shown by name:
//
//   1. The owner opens the car, and Tools, Build together… (the menu typed
//      to, as a person does), and presses Start a session: a link.
//   2. The second person opens the link, signed in: its own page (invitepage,
//      /together/<secret>; signed out it is invite_flow.mjs's), whose Join
//      the build opens the studio on the session: they join, and have the
//      car byte for byte; each sees who is in it ("Builder 2", never an
//      email), and opens on the owner's view, as the owner turned and
//      zoomed it. The owner makes a profile then, mid-session: both
//      browsers name the owner by it from then on, and the person under 13
//      stays "Builder 2" (walk256 BT1). The desktop app joins the same
//      session too (src/dev/together_probe.gd --join), and makes edits of
//      its own.
//   3. 50 random edits from the two browsers, interleaved, as the keys make
//      them (Together.check_edit: place, move, paint, delete, undo), some on
//      the same part at the same moment; then, once nothing is on its way,
//      the model is byte-identical in both browsers and the desktop. The
//      owner's pointer timed over 40 moves to the frame the other page drew
//      its dot in: p95 under 1 s, or 95 of 100 on the pages' own time.
//   4. Per-person undo, by the key: the owner puts a part down, the other
//      paints another; the owner's Ctrl+Z takes back the owner's part and
//      leaves the paint, on both sides.
//   5. How long a change takes to reach the other browser: p50 and p95 over
//      20 changes each way, from the edit to the other page having it.
//   6. A third account, not invited: a made-up link is refused in its page,
//      and the session refuses it outright (api/together.js 403).
//   5f. Seeing each other (B8): on the rich car, the owner's pointer timed
//      as in 3; Follow on the owner's name, in the other's panel, puts
//      their view on the owner's and keeps it there as the owner turns,
//      framed with Stop; a part the owner clicks is
//      outlined in the owner's colour there, read off the page's pixels; the
//      other's own wheel stops the following.
//   5g. A comment pinned to the part selected, from File, Comments…: in the
//      owner's file and the desktop's byte for byte, and none of it sent to
//      the person under 13 (their file the owner's without it); its mark
//      pressed, one click on Resolve on its card resolves it everywhere.
//   5h. The owner shares the model: the link's file (/m/<id>.mpd) keeps the
//      comment, resolved; the link's page does not show it. Unpublished.
//   5i. A reload with up to three changes on their way (held, nothing sent
//      as the page goes; counted only if they changed the model): back in,
//      they are sent again from the tab and everyone has them; a page
//      closed with two on their way (what it had ready said): they reach
//      the owner as it goes, or once the person is back in by the link
//      (a page closed in a long frame sends nothing as it goes). The
//      owner's page reloaded ends nothing: the other builds meanwhile, and
//      the owner is back in, still its owner.
//   6g. Somebody with no account (togetherguest): the link's page, Join the
//      build, a name typed in the session's tab, and in. Their part reaches
//      every side named as theirs, and their model is the owner's; they say
//      nothing and hear none of the chat; the owner takes them out in one
//      press, and Take their parts away takes their part off every side.
//   7. The owner ends it, from the panel: the other browser and the desktop
//      are told, and keep what was built; the owner's model is as it was.
//   8. A session begun again on the car as sections 3b to 5i left it (its
//      steps, motion, print, floor, looks and comment), in one request and
//      then in parts, as a model over 4 MB is (the owner's copy told to
//      send anything over 1,000 characters so): each time the other joins,
//      has it byte for byte without the comment, and a change crosses.
//      The parts need supabase/together_big.sql where the API's tables are.
//
// Red on a build without it: there is no Build together… in the Tools menu
// (File's until the menus were laid out again: src/core/commands.gd MENUS).
// Pictures in --out. Exit 1 on any failure.
import { askApp, caughtUp, clickStill, launch, typeInMenu } from "./browser.mjs";
import { answerAge, deleteAccount, mintSession, STORAGE_KEY } from "./session.mjs";
import { spawn } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { createHash, randomBytes } from "node:crypto";
import { loadavg } from "node:os";
import { inflateSync } from "node:zlib";
import path from "node:path";
import { fileURLToPath } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "../..");
const site = String(args.url || "http://127.0.0.1:9011").replace(/\/+$/, "").replace(/\/app$/, "");
const out = path.resolve(String(args.out || "shots/together"));
mkdirSync(out, { recursive: true });
const bypass = args.bypass || process.env.BW_BYPASS || "";
const headers = bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};
const withDesktop = String(args.desktop || "yes") !== "no";
// The desktop's half is the app itself, run from this tree (godot --script
// src/dev/together_probe.gd), which compiles only once the tree is imported:
// a release's web lane never imports its tree, and release_wt.sh makes one
// with none until tools/fresh_import.sh. Said here at once, not 45 minutes
// on as "the desktop app joins" and 16 failures after it (2026-11-10).
if (withDesktop && !existsSync(path.join(root, ".godot/global_script_class_cache.cfg"))) {
  console.log(`  FAIL  the desktop's half: godot runs nothing from ${root}, never imported `
    + "(tools/fresh_import.sh there, or --desktop=no)");
  process.exit(2);
}
const EDITS = Number(args.edits || 50);
const rand = randomBytes(4).toString("hex");
const emails = {
  owner: `delivered+bw-together-owner-${rand}@resend.dev`,
  guest: `delivered+bw-together-guest-${rand}@resend.dev`,
  stranger: `delivered+bw-together-stranger-${rand}@resend.dev`,
  desktop: `delivered+bwtogetherd${rand}@resend.dev`,
};

let failed = 0;
const check = (what, ok, more = "") => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}${more ? `  (${more})` : ""}`);
  if (!ok) failed += 1;
  return ok;
};
const wait = (ms) => new Promise((done) => setTimeout(done, ms));
const controls = (page) => page.evaluate(() => window.brickworksControls || {});
const state = (page) => page.evaluate(() => window.brickworksState || {});
const together = (page) => page.evaluate(() => window.brickworksTogether || {});
const shot = (page, name) => page.screenshot({ path: path.join(out, name), timeout: 90000 })
  .catch((trouble) => console.log(`  --    no picture ${name}: ${String(trouble).split("\n")[0]}`));

async function until(test, what, seconds = 120) {
  const end = Date.now() + seconds * 1000;
  for (;;) {
    const value = await test().catch(() => null);
    if (value) return value;
    if (Date.now() > end) throw new Error(`${what}: not within ${seconds} s`);
    await wait(300);
  }
}

/// Press what the app shows by its name where it stands still (browser.mjs
/// clickStill), and the place pressed.
function press(page, name, seconds = 60) {
  return clickStill(page, name, { seconds, after: 400 });
}

// A menu, then the item's first words typed, then Enter: the menu as a
// person drives it from the keyboard (floor_flow.mjs).
async function menu(page, title, words, shown, seconds = 30) {
  for (let n = 0; n < 3; n++) {
    const at = await until(async () => (await controls(page))[`menu_${title}`], `the ${title} menu`, 240);
    await page.mouse.click(at.x, at.y);
    await page.waitForTimeout(2000 + 1500 * n);
    await typeInMenu(page, words);
    await page.waitForTimeout(700);
    if (n === 0) await shot(page, `menu_${title}_${words.replace(/\W+/g, "_")}.png`);
    await page.keyboard.press("Enter");
    const got = await until(async () => (await controls(page))[shown], shown, seconds).catch(() => null);
    if (got) return got;
    await page.keyboard.press("Escape");
    await page.keyboard.press("Escape");
    await page.waitForTimeout(1500);
  }
  return null;
}

// Edits through the app's own builder, and the model's file, asked of the
// page (Together._tell_page).
async function ask(page, asks) {
  await page.evaluate((a) => { window.brickworksTogetherDone = undefined; window.brickworksTogetherAsk = a; }, asks);
  return until(() => page.evaluate(() => window.brickworksTogetherDone), "the page's answer", 180);
}
const textOf = async (page) => (await ask(page, [{ text: true }]))[0];
// A model's file without its pinned comments' lines: what an account under
// 13 is sent of it (api/together.js).
const PIN_LINE = "0 !BRICKWORKS PIN ";
const withoutPins = (text) => text.split("\n").filter((line) => !line.startsWith(PIN_LINE)).join("\n");

// A screenshot's pixels: a PNG as Playwright writes one (8 bits a channel,
// RGB or RGBA, not interlaced), as tools/web/outline_check.mjs reads it.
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
// How many pixels of [picture] round [at] (CSS pixels, the page at a scale
// of 1) are within [slack] of the colour "#rrggbb" in each channel.
function pixelsNear(picture, at, half, hex, slack = 30) {
  const want = [1, 3, 5].map((n) => parseInt(hex.slice(n, n + 2), 16));
  let count = 0;
  for (let y = Math.max(0, Math.round(at.y - half)); y < Math.min(picture.height, at.y + half); y++) {
    for (let x = Math.max(0, Math.round(at.x - half)); x < Math.min(picture.width, at.x + half); x++) {
      const i = (y * picture.width + x) * picture.channels;
      if (want.every((v, n) => Math.abs(picture.data[i + n] - v) <= slack)) count += 1;
    }
  }
  return count;
}
const picture = async (page) => decodePng(await page.screenshot({ timeout: 90000 }));
const percentile = (list, p) => {
  const sorted = list.filter((x) => Number.isFinite(x)).sort((a, b) => a - b);
  return sorted[Math.min(sorted.length - 1, Math.floor(p * sorted.length))];
};


// The owner's Claude, signed in to their account as claude.ai does it
// (tabs_flow.mjs): its published identity, PKCE, the person's yes with their
// session, the code traded.
async function claudeToken(who) {
  const client = "https://claude.ai/oauth/mcp-oauth-client-metadata";
  const back = "https://claude.ai/api/mcp/auth_callback";
  const verifier = randomBytes(32).toString("base64url");
  const challenge = createHash("sha256").update(verifier).digest("base64url");
  const yes = await (await fetch(`${site}/api/oauth?op=approve`, {
    method: "POST",
    headers: { ...headers, "content-type": "application/json", authorization: `Bearer ${who.token}` },
    body: JSON.stringify({ response_type: "code", client_id: client, redirect_uri: back,
      code_challenge: challenge, code_challenge_method: "S256", state: "together", resource: `${site}/api/mcp` }),
  })).json().catch(() => ({}));
  const code = new URL(String(yes.redirect || "x:")).searchParams.get("code");
  if (!code) return "";
  const tokens = await (await fetch(`${site}/oauth/token`, {
    method: "POST",
    headers: { ...headers, "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({ grant_type: "authorization_code", code, redirect_uri: back, client_id: client,
      code_verifier: verifier, resource: `${site}/api/mcp` }).toString(),
  })).json().catch(() => ({}));
  return tokens.access_token || "";
}
let mcpSent = 0;
// One MCP request as Claude makes it: [status, body, the session id handed out].
async function mcp(token, session, method, params) {
  const answer = await fetch(`${site}/api/mcp`, {
    method: "POST",
    headers: { ...headers, "content-type": "application/json", accept: "application/json, text/event-stream",
      authorization: `Bearer ${token}`, ...(session ? { "mcp-session-id": session } : {}) },
    body: JSON.stringify({ jsonrpc: "2.0", id: ++mcpSent, method, params }),
  });
  const raw = await answer.text();
  let body = {};
  try { body = JSON.parse(raw); } catch {
    const data = raw.split("\n").filter((line) => line.startsWith("data:")).map((line) => line.slice(5)).pop();
    try { body = JSON.parse(data || "{}"); } catch {}
  }
  return [answer.status, body, answer.headers.get("mcp-session-id") || ""];
}

const browser = await launch({ quiet: true, signedOut: true });
async function person(email, { under13 = false } = {}) {
  const context = await browser.newContext({ viewport: { width: 1280, height: 860 }, extraHTTPHeaders: headers });
  const session = await mintSession(email, { age: !under13 });
  if (under13) await answerAge(session.kept.user_id, email, false);
  await context.addInitScript(([name, value]) => {
    try { if (!localStorage.getItem(name)) localStorage.setItem(name, value); } catch {}
  }, [STORAGE_KEY, JSON.stringify(session.kept)]);
  const page = await context.newPage();
  page.on("pageerror", (e) => console.log(`        [page error] ${String(e).slice(0, 160)}`));
  return { context, page, token: session.access_token, email, kept: session.kept };
}
async function opened(who, query) {
  await who.page.goto(`${site}/app?${query}`, { waitUntil: "domcontentloaded", timeout: 180000 });
  await until(async () => (await controls(who.page)).model_name, "the app", 300);
  await until(async () => {
    const now = await state(who.page);
    return now.bricks > 0 && now.awaited === 0;
  }, "the model whole", 180);
}
// The link opens its own page (invitepage): its Join the build, or Back to
// the build for one already in it, opens the studio on the session, pressed
// where it is drawn.
async function throughPage(page, link) {
  await page.goto(link, { waitUntil: "domcontentloaded", timeout: 180000 });
  if (!/\/together\/[A-Za-z0-9_-]{32}\/?$/.test(new URL(link).pathname)) return;
  const at = await until(async () => {
    const told = await page.evaluate(() => (window.brickworksInvite || {}).state);
    return ["invited", "in", "owner"].includes(told) ? page.locator("#invite-join").boundingBox() : null;
  }, "the link's page", 60);
  await page.mouse.click(at.x + at.width / 2, at.y + at.height / 2);
  await page.waitForURL(/\/app\?/, { timeout: 30000 });
}
// A page joins by a link as a person does: the link opened, and Don't save
// pressed if the model it had is asked about; then in, the model whole.
async function joinBy(page, link) {
  await throughPage(page, link);
  return until(async () => {
    const asked = (await controls(page)).replace_discard;
    if (asked) await page.mouse.click(asked.x, asked.y);
    const now = await together(page);
    return now.live && (await state(page)).awaited === 0 ? now : null;
  }, "in the session by the link", 300);
}
async function settled(pages, desktopFile = null, seconds = 60) {
  return until(async () => {
    const all = await Promise.all(pages.map(together));
    const top = Math.max(...all.map((one) => one.seq || 0));
    if (!all.every((one) => one.live && one.waiting === 0 && one.seq === top)) return null;
    if (desktopFile) {
      const desk = readDesktop(desktopFile);
      if (!desk || desk.seq !== top || desk.waiting !== 0) return null;
    }
    // Twice, a moment apart, so nothing was numbered meanwhile.
    await wait(1200);
    const again = await Promise.all(pages.map(together));
    return again.every((one) => one.seq === top && one.waiting === 0) ? top : null;
  }, "nothing on its way", seconds);
}
// A file without its STEP and ROTSTEP lines.
const noSteps = (text) => text.split("\n").filter((line) => !/^0 (ROT)?STEP\b/i.test(line.trim())).join("\n");
// Both files and the lines that differ, for a check that found them apart.
function dumpTexts(what, mine, theirs) {
  const name = what.replace(/\W+/g, "_").slice(0, 40);
  writeFileSync(path.join(out, `${name}_owner.ldr`), mine);
  writeFileSync(path.join(out, `${name}_guest.ldr`), theirs);
  const a = mine.split("\n");
  const b = theirs.split("\n");
  const differ = [];
  for (let n = 0; n < Math.max(a.length, b.length) && differ.length < 6; n++) {
    if (a[n] !== b[n]) differ.push(`        line ${n + 1}: ${String(a[n]).slice(0, 90)} | ${String(b[n]).slice(0, 90)}`);
  }
  console.log(differ.join("\n"));
}
// How long a change takes to reach the other browser: [rounds] paints of a
// part of its own, each side in turn, a colour that is always a change, from
// the moment it is asked of one page to the frame the other page has it,
// read every 20 ms: what a person waits, frames and all.
async function measure(label, rounds, relative = false) {
  const { owner, guest } = people;
  const times = { "owner to guest": [], "guest to owner": [] };
  // Where each change's time went (Together.timing, both pages' clocks), and
  // the longest the page's thread was held between two frames in the second
  // after it: a frame that draws the whole model, in software, is that long.
  const stages = { pickup: [], number: [], reach: [], apply: [], shown: [], held_sender: [], held_receiver: [] };
  const each = [];
  // Each page's frames (unix ms, the box's one clock, as Together.timing's).
  for (const who of [owner, guest]) {
    await who.page.evaluate(() => {
      if (window.__frameTimes) return;
      window.__frameTimes = [];
      const tick = (t) => {
        window.__frameTimes.push(performance.timeOrigin + t);
        if (window.__frameTimes.length > 600) window.__frameTimes.splice(0, 300);
        requestAnimationFrame(tick);
      };
      requestAnimationFrame(tick);
    });
  }
  const heldSince = (page, since) => page.evaluate((from) => {
    const t = window.__frameTimes.filter((x) => x >= from);
    let most = 0;
    for (let n = 1; n < t.length; n++) most = Math.max(most, t[n] - t[n - 1]);
    return Math.round(most);
  }, since);
  // When the frame after the one that began after [at] began: the end of
  // the frame a change taken at [at] is drawn in.
  const drawnBy = (page, at) => until(() => page.evaluate((from) => window.__frameTimes.filter((x) => x > from)[1],
    at), "the frame after the change", 10).catch(() => null);
  const [swatch] = await ask(owner.page, [{ op: "place", part: "3005", colour: 4, x: -2400, y: 48, z: 2400 + 80 * rounds }]);
  await settled([owner.page, guest.page]);
  for (let n = 0; n < rounds; n++) {
    const [from, to, way] = n % 2 === 0 ? [owner, guest, "owner to guest"] : [guest, owner, "guest to owner"];
    const before = (await together(to.page)).seq;
    await from.page.evaluate(() => { window.brickworksTogetherDone = undefined; });
    const t0 = Date.now();
    const asked = await from.page.evaluate((a) => {
      window.brickworksTogetherAsk = a;
      return Date.now();
    }, [{ op: "paint", uid: swatch.uid, colour: n % 2 ? 4 : 1 }]);
    let got = null;
    for (const end = Date.now() + 20000; Date.now() < end && !got;) {
      if ((await together(to.page)).seq > before) got = Date.now();
      else await wait(20);
    }
    if (got) times[way].push(got - t0);
    await until(() => from.page.evaluate(() => window.brickworksTogetherDone), "the edit's answer", 20).catch(() => null);
    await wait(300);
    // The sender stamps its send when a frame of its own reads the server's
    // answer, which can be after the other page has the change (its frames
    // held 1 s and more on 2026-11-01): read before then, the stamps are the
    // last change's, and the change counts as missing the bar.
    const sent = await until(async () => {
      const last = (await together(from.page)).timing?.sent;
      return last && last.sent >= asked ? last : null;
    }, "the sender's send answered", 20).catch(() => ({}));
    const taken = (await together(to.page)).timing?.taken || {};
    const [heldFrom, heldTo] = [await heldSince(from.page, t0), await heldSince(to.page, t0)];
    // The change's time in two, on the app's own clocks: its trip, from the
    // request leaving the sender to the receiver reading the answer (the
    // network, the server, and the wait for the receiver's frame that reads
    // it: a page reads a fetch's answer once a frame), and the pages' own
    // share, from the ask to the request leaving and from the answer read
    // to the end of the frame that draws it. Its stamps are this change's: the receiver's last take is
    // its number, and the sender's last send began after the ask and before
    // the receiver had it.
    const drawn = taken.seq > before && sent.sent >= asked && sent.sent <= taken.polled
      ? await drawnBy(to.page, taken.applied) : null;
    if (got) {
      each.push({ total: got - t0, trip: taken.polled - sent.sent,
        own: drawn === null ? null : Math.round(sent.sent - asked + drawn - taken.polled), from: heldFrom, to: heldTo });
    }
    stages.pickup.push(sent.queued - t0);
    stages.number.push(sent.answered - sent.sent);
    stages.reach.push(taken.polled - sent.sent);
    stages.apply.push(taken.applied - taken.polled);
    stages.shown.push(got - taken.applied);
    stages.held_sender.push(heldFrom);
    stages.held_receiver.push(heldTo);
  }
  const mid = (list) => {
    const sorted = list.filter((x) => Number.isFinite(x)).sort((a, b) => a - b);
    return sorted.length ? sorted[Math.floor(sorted.length / 2)] : NaN;
  };
  console.log(`        stages (median ms): ${Object.entries(stages).map(([k, v]) => `${k} ${mid(v)}`).join(", ")}`);
  for (const [name, who] of [["owner", owner], ["guest", guest]]) {
    const timing = (await together(who.page)).timing || {};
    console.log(`        ${name}: worst ${JSON.stringify(timing.worst || {})}, last autosave ${timing.autosave_ms} ms`);
  }
  const all = [...times["owner to guest"], ...times["guest to owner"]].sort((x, y) => x - y);
  const pct = (list, p) => list[Math.min(list.length - 1, Math.floor(p * list.length))];
  // The plain measure: p95 under a second. The rich one on the app's own
  // time, as the probes' bars are (src/dev/probe_time.gd): the trip (the
  // network, the server, the frame that reads the answer) is the plain
  // measure's to judge, and a
  // page's frames drawing the rich car in software are this box's (a real
  // graphics card draws it in a fraction of one). What is left is the
  // pages' own share, within one of the sender's frames (the edit picked
  // up and sent) and three of the receiver's (the one that reads the
  // answer, the one it is drawn in, one more), each that page's
  // longest in that change, for 95 of every 100. A fixed 500 ms for the
  // trip passed 6 to 20 of 20 on one base (2026-10-31): the trip alone was
  // 290 to 590 ms at the median, and its p95 to 930.
  const p95 = pct(all, 0.95);
  // A change in under a second in all is within, as the plain measure has
  // it: in a calm moment, frames of 17 ms make the bar 68 ms, less than
  // the pickup and the drawing take at 60 frames a second.
  const ownWithin = (one) => one.total < 1000 || (one.own !== null && one.own <= one.from + 3 * one.to);
  const within = each.filter(ownWithin).length;
  // Each change that missed, and by how much: a failing line says why.
  for (const one of relative ? each.filter((one) => !ownWithin(one)) : []) {
    console.log(`        missed: ${one.own === null ? "its stamps were not this change's"
      : `its own share ${one.own} ms, against the sender's ${one.from} ms and 3 x the receiver's ${one.to} ms`};`
      + ` the trip ${one.trip} ms, ${one.total} ms in all`);
  }
  const relativeOk = each.length > 0 && within >= Math.ceil(0.95 * each.length);
  const both = (key) => `${pct(each.map((one) => one[key]).filter(Number.isFinite).sort((x, y) => x - y), 0.5)},`
    + ` ${pct(each.map((one) => one[key]).filter(Number.isFinite).sort((x, y) => x - y), 0.95)}`;
  const verdict = relative ? `; the trip ${both("trip")} ms (p50, p95), the pages' own share ${both("own")} ms;`
    + ` ${within} of ${each.length} in under 1 s, or their own share within the sender's frame and 3 of the receiver's`
    + ` (frames to ${Math.max(...each.map((one) => one.to))} ms)` : "";
  // How many frames a second each page drew meanwhile: a change is seen at
  // the frame after it arrives, and a browser drawing in software on a
  // loaded box draws few.
  const fps = await Promise.all([owner, guest].map((who) => who.page.evaluate(() => new Promise((done) => {
    let frames = 0;
    const from = performance.now();
    const tick = () => {
      frames += 1;
      if (performance.now() - from < 3000) requestAnimationFrame(tick);
      else done(Math.round(10 * frames / ((performance.now() - from) / 1000)) / 10);
    };
    requestAnimationFrame(tick);
  }))));
  console.log(`        frames a second meanwhile: the owner's page ${fps[0]}, the other's ${fps[1]}`);
  return check(`${label}: ${all.length} changes arrived, p50 ${pct(all, 0.5)} ms, p95 ${p95} ms${verdict}`,
    all.length >= rounds * 0.9 && (relative ? p95 < 1000 || relativeOk : p95 < 1000),
    Object.entries(times).map(([k, v]) => `${k} p50 ${pct([...v].sort((x, y) => x - y), 0.5)}`).join(", "));
}
// The requests [page] made to /api/together of the ops named, as its network
// saw them, not its thread (unix ms): when each went, when its answer was
// in, and a poll's server times. A pointer's time, trip by trip.
function tripsOf(page, ops) {
  const list = [];
  const finished = async (request) => {
    const op = /\/api\/together\?op=(\w+)/.exec(request.url())?.[1];
    if (!ops.includes(op)) return;
    const timing = request.timing();
    let asked = null;
    try { asked = request.postDataJSON(); } catch {}
    const row = { op, start: Math.round(timing.startTime),
      end: timing.responseEnd >= 0 ? Math.round(timing.startTime + timing.responseEnd) : null,
      ...(asked && "at" in asked ? { carried: JSON.stringify(asked.at ?? null) } : {}) };
    list.push(row);
    const body = await (await request.response().catch(() => null))?.json().catch(() => null);
    if (body) Object.assign(row, { at: body.at ?? null, began: body.began ?? null, ops: (body.ops || []).length });
  };
  page.on("requestfinished", finished);
  return { list, stop: () => page.off("requestfinished", finished) };
}

function readDesktop(file) {
  try { return existsSync(file) ? JSON.parse(readFileSync(file, "utf8")) : null; } catch { return null; }
}

let desktop = null;
let claude = "";
const desktopFile = path.join(out, "desktop.json");
const people = {};
try {
  // The owner's pointer timed over 40 moves, each onto a part other than
  // the last (the dot is on the part under the pointer), from the mouse
  // moving (Together.timing, unix ms, the box's one clock) to the frame the
  // second page drew its dot in ("drawn"); by way of it placing the dot
  // ("placed": sent, the poll bringing it, put in the view). p95 under 1 s,
  // or 95 of every 100 on the pages' own time, as the change measure is: a
  // move under 1 s in all, or one whose time less its trip (the owner's
  // send to the second page having it: the network and the server) is
  // within the owner's longest frame before it sent and three of the
  // second page's while it drew the dot. Those frames are this box's
  // software drawing: the one frame that draws the dot took 17-47 ms on
  // the plain car in eight runs, and 300-750 ms in one at load 23-31, which
  // failed section 3 on a bar of 1 s alone (2026-11-01). What this check
  // saw reading the page is said too.
  const timePointer = async (label) => {
    const ownerOf = async (page) => ((await together(page)).people || []).find((one) => one.owner) || {};
    const laid = ((await askApp(owner.page, "Layout", { seconds: 30 })) || {}).targets || [];
    // Only the places the owner's page points at: what it sends with the
    // mouse there, once it has settled, is somewhere on the model. A part's
    // middle over a gap in it, or under something on the page, is nowhere
    // to it, and a move there from nowhere sends nothing: on the rich car,
    // 8 of 40 moves (rel-m227) and 10 of 40 not seen, the owner having sent
    // nothing at all.
    let said;
    const saying = (request) => {
      if (!/\/api\/together\?op=point/.test(request.url())) return;
      try { said = request.postDataJSON()?.at ?? null; } catch {}
    };
    owner.page.on("request", saying);
    const nowhere = [];
    for (const spot of laid) {
      said = undefined;
      await owner.page.mouse.move(spot.x, spot.y, { steps: 2 });
      await until(async () => said !== undefined || null, "the owner's page saying where it points", 2).catch(() => null);
      await wait(800);
      if (!Array.isArray(said)) nowhere.push(spot);
    }
    owner.page.off("request", saying);
    const spots = laid.length - nowhere.length >= 2 ? laid.filter((spot) => !nowhere.includes(spot)) : laid;
    if (nowhere.length) {
      console.log(`        ${nowhere.length} of ${laid.length} places nowhere to the owner's page, not aimed at:`
        + ` ${nowhere.map((spot) => `${spot.part} at ${spot.x}, ${spot.y}`).join("; ")}`);
    }
    const [placed, drawn, seen] = [[], [], []];
    const stages = { send: [], reach: [], frame: [] };
    let lastBrick = null;
    const moves = 40;
    const sends = tripsOf(owner.page, ["point"]);
    const polls = tripsOf(guest.page, ["poll"]);
    // The second page's polls as its own script sees them (a poll answered
    // a line at a time is never "finished" to the browser's network log):
    // asked, its head in, each piece of it, its end.
    await guest.page.evaluate(() => {
      window.__polls = [];
      if (window.__pollsWatched) return;
      window.__pollsWatched = true;
      const real = window.fetch;
      window.fetch = function (input, init) {
        const asked = real.apply(this, arguments);
        if (!String(input?.url || input).includes("op=poll")) return asked;
        const row = { start: Date.now(), head: null, pieces: [], end: null };
        if (window.__polls.length < 2000) window.__polls.push(row);
        return asked.then((answer) => {
          row.head = Date.now();
          const reader = answer.clone().body?.getReader();
          (async () => {
            for (;;) {
              const { done } = await reader.read();
              if (done) break;
              row.pieces.push(Date.now());
            }
            row.end = Date.now();
          })().catch(() => {});
          return answer;
        });
      };
    });
    // Each page's frames meanwhile (unix ms): a page takes an answer, and
    // notices the mouse, only between them.
    for (const who of [owner, guest]) {
      await who.page.evaluate(() => {
        window.__frameUnix = [];
        if (window.__frameTicking) return;
        window.__frameTicking = true;
        const tick = (t) => {
          if (window.__frameUnix.length < 20000) window.__frameUnix.push(Math.round(performance.timeOrigin + t));
          requestAnimationFrame(tick);
        };
        requestAnimationFrame(tick);
      });
    }
    const rows = [];
    const missed = [];
    for (let n = 0; n < moves && spots.length >= 2; n++) {
      const others = spots.filter((one) => one.brick !== lastBrick);
      const aim = others[n % others.length];
      lastBrick = aim.brick;
      const was = JSON.stringify((await ownerOf(guest.page)).at || null);
      const t0 = Date.now();
      await owner.page.mouse.move(aim.x, aim.y, { steps: 2 });
      let got = null;
      let shown = was;
      for (const end = Date.now() + 5000; Date.now() < end && !got;) {
        shown = JSON.stringify((await ownerOf(guest.page)).at || null);
        if (shown !== was) got = Date.now();
        else await wait(20);
      }
      if (got) {
        const sentAt = (await together(owner.page)).timing?.pointed;
        const timing = await until(async () => {
          const now = (await together(guest.page)).timing || {};
          return now.presence_drawn >= now.people_heard ? now : null;
        }, "the frame the dot moved in", 5).catch(() => ({}));
        seen.push(got - t0);
        placed.push(timing.people_heard - t0);
        drawn.push(timing.presence_drawn - t0);
        stages.frame.push(timing.presence_drawn - timing.people_heard);
        rows.push({ t0, sent: sentAt, heard: timing.people_heard, drawn: timing.presence_drawn, got,
          said: timing.people_said || null, shown });
      } else {
        // Not seen in 5 s: whether the owner's page sent anything, and where
        // the server and each page have the owner's pointer.
        const mine = await together(owner.page);
        missed.push({ t0, aim, was, sent: (mine.timing?.pointed || 0) - t0,
          sends: sends.list.filter((one) => one.start >= t0).length,
          owner_has: ((mine.people || []).find((one) => one.me) || {}).at ?? null,
          guest_has: (await ownerOf(guest.page)).at ?? null });
      }
      await wait(200);
    }
    sends.stop();
    polls.stop();
    // A move's send is the owner's that carried where the second page now
    // has the pointer: of the sends begun before the page had it, the last
    // run of those saying that place, its first. Its page's own last send,
    // read once the second page had the move, paired a move with a send
    // that did not carry it: a later one when the mouse's two steps sent
    // twice, or an earlier one, the page not yet told back of the last.
    const begun = [...sends.list].sort((a, b) => a.start - b.start);
    for (const row of rows) {
      let n = begun.findLastIndex((one) => one.start <= row.heard && one.carried === row.shown);
      while (n > 0 && begun[n - 1].carried === row.shown) n -= 1;
      if (n >= 0) row.sent = begun[n].start;
      stages.send.push(row.sent - row.t0);
      stages.reach.push(row.heard - row.sent);
    }
    const frames = {};
    for (const [name, who] of [["owner", owner], ["guest", guest]]) {
      frames[name] = await who.page.evaluate(() => window.__frameUnix || []).catch(() => []);
    }
    const asked = await guest.page.evaluate(() => window.__polls || []).catch(() => []);
    // The longest a page went between two frames within [from, to].
    const held = (list, from, to) => {
      let most = 0;
      for (let n = 1; n < list.length; n++) {
        if (list[n] >= from && list[n - 1] <= to) most = Math.max(most, list[n] - list[n - 1]);
      }
      return most;
    };
    for (const row of rows) {
      row.owner_held = held(frames.owner, row.t0, row.t0 + 1500);
      row.guest_held = held(frames.guest, row.t0, row.heard);
      row.own = row.drawn - row.t0 - (row.heard - row.sent);
      row.sending = held(frames.owner, row.t0, Math.max(row.t0, row.sent));
      row.drawing = held(frames.guest, row.heard, row.drawn);
    }
    const ownWithin = (row) => row.drawn - row.t0 < 1000 || row.own <= row.sending + 3 * row.drawing;
    const within = rows.filter(ownWithin).length;
    // Each move that missed, and by how much: a failing line says why.
    for (const row of rows.filter((one) => !ownWithin(one))) {
      console.log(`        missed: its own share ${row.own} ms, against the owner's frame ${row.sending} ms`
        + ` and 3 x the second page's ${row.drawing} ms; the trip ${row.heard - row.sent} ms, ${row.drawn - row.t0} ms in all`);
    }
    const p = percentile;
    // Each move beside the trips: the owner's send that carried it, and the
    // second page's poll that brought it (a poll answered whole: the last
    // whose answer was in before the page had it), open on the server when
    // the send was answered or asked after it, and how long no poll was
    // open before it. Then the move's time in two: from the send to the
    // server saying it (its clock), and from there to the page having it,
    // the network back and the page's thread finishing its frame.
    const trips = rows.map((row) => {
      const send = sends.list.filter((one) => one.start >= row.sent - 5).sort((a, b) => a.start - b.start)[0] || {};
      const brought = polls.list.filter((one) => one.end !== null && one.end <= row.heard && one.at)
        .sort((a, b) => b.end - a.end)[0] || {};
      const before = polls.list.filter((one) => one.end !== null && one.end <= brought.start)
        .sort((a, b) => b.end - a.end)[0] || {};
      const said = row.said || brought.at;
      return { drawn: row.drawn - row.t0, send: row.sent - row.t0, trip: send.end - send.start,
        told: said - row.sent, back: row.heard - said, frame: row.drawn - row.heard,
        ...(row.said ? {} : { open: brought.start <= send.end, gap: brought.start - before.end,
          thread: row.heard - brought.end }) };
    });
    const both = (key) => `${p(trips.map((one) => one[key]), 0.5)}, ${p(trips.map((one) => one[key]), 0.95)}`;
    const whole = trips.filter((one) => one.open !== undefined);
    console.log(`        trips (p50, p95 ms): the send's ${both("trip")}; from it to the server saying it ${both("told")};`
      + ` from there to the page having it ${both("back")}`
      + (whole.length ? `; answered whole: ${whole.filter((one) => !one.open).length} of ${whole.length} brought by a`
        + ` poll asked after the send was answered, no poll open before it ${both("gap")}, the page's thread`
        + ` after the answer was in ${both("thread")}` : ""));
    writeFileSync(path.join(out, `pointer_${label.replace(/[^a-z0-9]+/gi, "_").slice(0, 40)}.json`),
      JSON.stringify({ rows, trips, missed, sends: sends.list, polls: polls.list, frames, asked }, null, 1));
    console.log(`        frames meanwhile (p50, p95 ms): the owner's longest in the 1.5 s after each move`
      + ` ${p(rows.map((one) => one.owner_held), 0.5)}, ${p(rows.map((one) => one.owner_held), 0.95)}; the second page's`
      + ` longest before it had the move ${p(rows.map((one) => one.guest_held), 0.5)}, ${p(rows.map((one) => one.guest_held), 0.95)}`);
    if (missed.length) console.log(`        not seen in 5 s: ${JSON.stringify(missed).slice(0, 1500)}`);
    console.log(`        stages (median ms): ${Object.entries(stages).map(([k, v]) => `${k} ${p(v, 0.5)}`).join(", ")}`
      + ` (reach p95 ${p(stages.reach, 0.95)});`
      + ` placed p50 ${p(placed, 0.5)}, p95 ${p(placed, 0.95)}; drawn p50 ${p(drawn, 0.5)}, p95 ${p(drawn, 0.95)};`
      + ` seen by this check reading the page p50 ${p(seen, 0.5)}, p95 ${p(seen, 0.95)}`);
    const measured = drawn.filter((x) => Number.isFinite(x));
    const fast = p(measured, 0.95) < 1000;
    const relative = within >= Math.ceil(0.95 * measured.length);
    return check(`${label}: the owner's pointer drawn in the second browser ${measured.length} of ${moves} times:`
      + ` p50 ${p(measured, 0.5)} ms, p95 ${p(measured, 0.95)} ms; ${within} of ${measured.length} in under 1 s,`
      + ` or their own share within the owner's frame and 3 of the second page's`
      + ` (frames to ${Math.max(0, ...rows.map((row) => row.drawing))} ms, load ${loadavg()[0].toFixed(0)})`,
      measured.length >= moves * 0.9 && (fast || relative));
  };
  people.owner = await person(emails.owner);
  people.guest = await person(emails.guest, { under13: true });
  const { owner, guest } = people;
  if (bypass) {
    await owner.page.goto(`${site}/app?x-vercel-protection-bypass=${bypass}&x-vercel-set-bypass-cookie=true`,
      { waitUntil: "domcontentloaded", timeout: 180000 }).catch(() => {});
  }

  console.log("\n1. the owner starts a session");
  // The owner's Claude connected first, as a person connects it before
  // asking it to build: their tab then listens by itself when it opens.
  claude = await claudeToken(owner);
  check("the owner's Claude signs in with OAuth", claude.startsWith("bwa_"));
  // The car, the app's own first model: its doors move.
  await opened(owner, "model=res://models/car.ldr&assistant=on");
  // The owner's own view, turned and zoomed as a person leaves it: whoever
  // joins opens on it, not on the parts alone (walk256 BT1: a stud 107
  // pixels across, on a gear).
  const viewAt = (await controls(owner.page)).view;
  if (viewAt) await owner.page.mouse.move(viewAt.x, viewAt.y + 40);
  const framed = (await state(owner.page)).view || {};
  // Turned by the right button, which never moves a part, and zoomed out.
  if (viewAt) {
    await owner.page.mouse.down({ button: "right" });
    for (let n = 1; n <= 12; n++) await owner.page.mouse.move(viewAt.x + 20 * n, viewAt.y + 40, { steps: 2 });
    await owner.page.mouse.up({ button: "right" });
    await owner.page.mouse.wheel(0, 600);
  }
  await wait(2500);
  const ownerView = (await state(owner.page)).view || {};
  check("the owner turned and zoomed the view", Math.abs((ownerView.yaw ?? 0) - (framed.yaw ?? 0)) > 0.3
    && Math.abs((ownerView.distance ?? 0) - (framed.distance ?? 0)) > 0.1 * (framed.distance || 1),
    `yaw ${framed.yaw?.toFixed?.(2)} to ${ownerView.yaw?.toFixed?.(2)}, distance ${Math.round(framed.distance)} to ${Math.round(ownerView.distance)}`);
  const panel = await menu(owner.page, "tools", "Build tog", "together_start");
  check("Tools, Build together… opens its panel", Boolean(panel));
  if (!panel) throw new Error("no Build together in the Tools menu");
  await shot(owner.page, "1_panel.png");
  await press(owner.page, "together_start");
  const started = await until(async () => {
    const now = await together(owner.page);
    return now.live && now.link ? now : null;
  }, "the session's link", 60);
  check("Start a session gives a link to its own page", /\/together\/[A-Za-z0-9_-]{32}$/.test(started.link), started.link);
  await until(async () => (await controls(owner.page)).together_copy, "the link in the panel", 20);
  await shot(owner.page, "1_link.png");

  console.log("\n2. the other person joins by the link, and the desktop");
  await throughPage(guest.page, started.link);
  const joined = await until(async () => {
    const now = await together(guest.page);
    return now.live ? now : null;
  }, "the second browser in the session", 240);
  check("the link joins the second person (under 13)", joined.live && !joined.owner);
  await until(async () => (await state(guest.page)).awaited === 0, "the car whole there", 120);
  const [a0, b0] = [await textOf(owner.page), await textOf(guest.page)];
  check("both have the car, byte for byte", a0.hash === b0.hash && a0.text.length > 1000,
    `${a0.uids.length} parts, ${a0.text.length} bytes`);
  const names = (await until(async () => {
    const now = await together(owner.page);
    return now.people?.length === 2 ? now.people : null;
  }, "two people in it", 30)).map((one) => one.name);
  check(`each is shown who is in it: ${names.join(", ")}`, names.length === 2
    && !names.some((name) => name.includes("@")) && names.includes("Builder 2"));
  const near = (a, b, by) => Number.isFinite(a) && Number.isFinite(b) && Math.abs(a - b) <= by;
  const guestView = await until(async () => {
    const now = (await state(guest.page)).view || {};
    return near(now.distance, ownerView.distance, 0.02 * ownerView.distance) ? now : null;
  }, "the second person's view on the owner's", 15).catch(async () => (await state(guest.page)).view || {});
  const focusOff = Math.hypot(...[0, 1, 2].map((n) => (guestView.focus?.[n] ?? 1e9) - (ownerView.focus?.[n] ?? 0)));
  check("the second person opens on the owner's view", near(guestView.yaw, ownerView.yaw, 0.02)
    && near(guestView.pitch, ownerView.pitch, 0.02) && near(guestView.distance, ownerView.distance, 0.02 * ownerView.distance)
    && focusOff < 2, `yaw ${guestView.yaw?.toFixed?.(2)} of ${ownerView.yaw?.toFixed?.(2)}, pitch ${guestView.pitch?.toFixed?.(2)}`
      + ` of ${ownerView.pitch?.toFixed?.(2)}, distance ${Math.round(guestView.distance)} of ${Math.round(ownerView.distance)},`
      + ` focus ${Math.round(focusOff)} LDU off`);
  // A profile made mid-session: the owner is named by it from then on, in
  // both browsers; the person under 13 is never named.
  const ownerName = `Ada Together ${rand.slice(0, 4)}`;
  const profileMade = await fetch(`${site}/api/people?op=profile`, { method: "POST",
    headers: { ...headers, "content-type": "application/json", authorization: `Bearer ${owner.token}` },
    body: JSON.stringify({ handle: `together-${rand}`, name: ownerName }) });
  check("the owner makes a profile, mid-session", profileMade.ok, `${profileMade.status}`);
  const madeAt = Date.now();
  const namedAfter = [null, null];
  const renamed = await until(async () => {
    const [mine, theirs] = await Promise.all([together(owner.page), together(guest.page)]);
    const named = (list) => (list.people || []).map((one) => one.name);
    [mine, theirs].forEach((list, n) => {
      if (namedAfter[n] === null && named(list).includes(ownerName)) namedAfter[n] = Date.now() - madeAt;
    });
    return named(mine).includes(ownerName) && named(theirs).includes(ownerName) ? [named(mine), named(theirs)] : null;
  }, "the owner's profile name in both browsers", 30).catch(async () => [
    ((await together(owner.page)).people || []).map((one) => one.name),
    ((await together(guest.page)).people || []).map((one) => one.name)]);
  check(`both name the owner by the profile: ${renamed[0].join(", ")} | ${renamed[1].join(", ")}`,
    renamed.every((list) => list.includes(ownerName) && list.includes("Builder 2")),
    `the owner's page after ${namedAfter[0] ?? "more than 30,000"} ms, the other's after ${namedAfter[1] ?? "more than 30,000"} ms`);
  await until(async () => (await controls(guest.page)).together_end, "the guest's panel", 30).catch(() => null);
  await shot(guest.page, "2_joined.png");
  await press(guest.page, "together_close").catch(() => {});
  await press(owner.page, "together_close").catch(() => {});

  if (withDesktop) {
    // Plain godot: the flow holds the box's slot already, and the desktop's
    // half is a headless copy that mostly waits on the network. It stays
    // until the owner ends the session in 7, or this flow's finally stops
    // it: its own limit is the check's (preview_checks.sh, 2700 s). At 900 s
    // it gave up in 5i on a loaded box, 1,117 s from the join to the end,
    // and passed with seconds to spare on a calmer one, 904 s (2026-11-01).
    const godotArgs = ["--headless", "--path", root, "--script", "src/dev/together_probe.gd", "--",
      `--api=${site}`, `--join=${started.link}`, `--out=${desktopFile}`, "--edits=6", `--email=${emails.desktop}`,
      "--seconds=2700"];
    desktop = spawn("godot", godotArgs, {
      env: { ...process.env, XDG_DATA_HOME: process.env.TOGETHER_XDG || path.join(out, "desktop-data") },
      stdio: ["ignore", "pipe", "pipe"],
    });
    desktop.stdout.on("data", (bytes) => {
      for (const line of String(bytes).split("\n")) if (/ok  |FAIL|together probe/.test(line)) console.log(`        [desktop] ${line.trim()}`);
    });
    // Godot ended before it joined (a script that does not compile, a tree
    // imported for another commit): said now, in its own last words.
    let ended = null;
    let said = "";
    desktop.stderr.on("data", (bytes) => { said = (said + String(bytes)).slice(-4000); });
    desktop.on("exit", (code, signal) => { ended = code ?? signal; });
    const live = await until(async () => readDesktop(desktopFile)?.live || (ended !== null && "ended"),
      "the desktop in the session", 300).catch(() => null);
    if (live === "ended") {
      const last = said.split("\n").map((line) => line.trim()).filter(Boolean).pop() || "it said nothing";
      throw new Error(`the desktop app (godot) ended (${ended}) before it joined: ${last.slice(0, 200)}`);
    }
    check("the desktop app joins the same session", Boolean(live));
  }

  console.log(`\n3. ${EDITS} edits from both browsers, interleaved`);
  const sides = [owner, guest];
  let made = 0;
  let together_moves = 0;
  const uidsOf = async (page) => (await textOf(page)).uids;
  let known = await uidsOf(owner.page);
  for (let n = 0; n < EDITS; n++) {
    if (n % 10 === 0) known = await uidsOf(sides[n % 2].page);
    const pick = () => known[Math.floor(Math.random() * known.length)];
    const roll = Math.random();
    let edits;
    if (n % 9 === 4) {
      // The same part, both at once.
      const uid = pick();
      const [x, y] = await Promise.all([
        ask(owner.page, [{ op: "move", uid, by: [0, 6 + 2 * n, 0] }]),
        ask(guest.page, [{ op: "move", uid, by: [0, 8 + 2 * n, 0] }]),
      ]);
      if (x[0]?.ok && y[0]?.ok) together_moves += 1;
      made += (x[0]?.ok ? 1 : 0) + (y[0]?.ok ? 1 : 0);
      continue;
    }
    if (roll < 0.3) {
      edits = [{ op: "place", part: ["3001", "3003", "3004", "3010"][n % 4], colour: [1, 2, 4, 14, 15][n % 5],
        x: 600 + 80 * Math.floor(Math.random() * 20), y: 48 + 24 * Math.floor(Math.random() * 6),
        z: 600 + 80 * Math.floor(Math.random() * 20) }];
    } else if (roll < 0.6) {
      edits = [{ op: "move", uid: pick(), by: [10 * Math.floor(Math.random() * 7 - 3), 12 * (1 + Math.floor(Math.random() * 3)),
        10 * Math.floor(Math.random() * 7 - 3)] }];
    } else if (roll < 0.8) {
      edits = [{ op: "paint", uid: pick(), colour: [1, 2, 4, 14, 15, 0][Math.floor(Math.random() * 6)] }];
    } else if (roll < 0.9) {
      edits = [{ op: "delete", uid: pick() }];
    } else {
      edits = [{ op: "undo" }];
    }
    const [done] = await ask(sides[n % 2].page, edits);
    if (done?.ok) made += 1;
    if (done?.uid) known.push(done.uid);
    await wait(Math.floor(Math.random() * 250));
  }
  const top = await settled([owner.page, guest.page], withDesktop ? desktopFile : null, 90).catch(() => null);
  check(`${made} edits made (${together_moves} times the same part moved by both at once); all numbered`, Boolean(top) && made >= EDITS * 0.6,
    `seq ${top}`);
  const [a1, b1] = [await textOf(owner.page), await textOf(guest.page)];
  if (a1.hash !== b1.hash) dumpTexts("after the edits", a1.text, b1.text);
  check("the model is byte-identical in both browsers", a1.hash === b1.hash, `${a1.uids.length} parts, ${a1.text.length} bytes`);
  if (withDesktop) {
    const desk = readDesktop(desktopFile);
    check(`...and in the desktop app (${desk?.made ?? 0} edits of its own)`, desk?.hash === a1.hash, `seq ${desk?.seq}`);
  }
  await shot(owner.page, "3_owner.png");
  await shot(guest.page, "3_guest.png");
  await measure("how long a change takes to reach the other browser", 40);
  await timePointer("on the car as the edits left it");


  console.log("\n3b. what the model is besides its parts, each kind from either side");
  // Each through the app's own code: the name typed into its field, the rest
  // through the tools Claude calls (Together.check_edit "tool").
  const sameEverywhere = async (what) => {
    const top = await settled([owner.page, guest.page], withDesktop ? desktopFile : null, 90).catch(() => null);
    const [a, b] = [await textOf(owner.page), await textOf(guest.page)];
    let desk = withDesktop ? readDesktop(desktopFile) : null;
    if (a.hash !== b.hash) dumpTexts(what, a.text, b.text);
    // The desktop's file is written twice a second: read again for up to 5 s
    // before it is called apart, and then shown how.
    for (let n = 0; withDesktop && desk?.hash !== a.hash && n < 10; n++) {
      await wait(500);
      desk = readDesktop(desktopFile);
    }
    if (withDesktop && desk?.hash !== a.hash) {
      const deskText = existsSync(`${desktopFile}.ldr`) ? readFileSync(`${desktopFile}.ldr`, "utf8") : "";
      console.log(`        the desktop at seq ${desk?.seq}, the owner's at ${top}:`);
      dumpTexts(`${what}_desktop`, a.text, deskText);
    }
    if (desk?.healed) console.log(`        (the desktop put back ${desk.healed} parts so far: ${(desk.healed_last || []).join(", ")})`);
    return check(`${what}: byte-identical in both browsers${withDesktop ? " and the desktop" : ""}`,
      Boolean(top) && a.hash === b.hash && (!withDesktop || desk?.hash === a.hash),
      `seq ${top}, ${a.text.length} bytes`);
  };
  // A tool's answer; one that became a job (a long one) waited on until done.
  const tool = async (page, name, args) => {
    let words = (await ask(page, [{ op: "tool", name, arguments: args }]))[0]?.words || "";
    const job = /Started job (\d+)/.exec(words);
    for (let n = 0; job && n < 30; n++) {
      words = (await ask(page, [{ op: "tool", name: "job", arguments: { id: Number(job[1]), wait_s: 10 } }]))[0]?.words || "";
      if (/ is done/.test(words) || !/^Job \d+/.test(words)) break;
    }
    return words;
  };
  // The name, typed by the second person as a person types it.
  const field = await until(async () => (await controls(guest.page)).model_name, "the name field", 60);
  await guest.page.mouse.click(field.x, field.y);
  await guest.page.keyboard.press("Control+A");
  await guest.page.keyboard.type("Together Cottage", { delay: 40 });
  await guest.page.keyboard.press("Enter");
  await guest.page.keyboard.press("Escape");
  await sameEverywhere("the model's name typed by the second person");
  check("...and the owner's tab is called it", (await textOf(owner.page)).text.includes("Together Cottage"));
  const floorSaid = await tool(owner.page, "set_floor", { kind: "baseplate", across: 32, colour: 2 });
  console.log(`        set_floor: ${floorSaid.split("\n")[0].slice(0, 120)}`);
  await sameEverywhere("the floor chosen by the owner");
  // A part made in the app: a print on a brick of the second person's own,
  // a part of its own from then on, which the other side has to be sent.
  const [printed] = await ask(guest.page, [{ op: "place", part: "3004", colour: 15, x: 1200, y: 48, z: 1200 }]);
  const printSaid = await tool(guest.page, "print_part", { brick: `uid:${printed?.uid}`,
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 40 24"><rect width="40" height="24" fill="#ffd500"/>'
      + '<circle cx="20" cy="12" r="8" fill="#d01012"/></svg>' });
  console.log(`        print_part: ${printSaid.split("\n")[0].slice(0, 140)}`);
  await sameEverywhere("a part printed by the second person, made in the app");
  const someUid = (await textOf(guest.page)).uids[3];
  const stepSaid = await tool(guest.page, "edit_steps", { op: "new", bricks: [`uid:${someUid}`] });
  console.log(`        edit_steps: ${stepSaid.split("\n")[0].slice(0, 120)}`);
  await sameEverywhere("a build step made by the second person");
  const lookSaid = await tool(owner.page, "edit_booklet", { step: 1, zoom: 1.5 });
  console.log(`        edit_booklet: ${lookSaid.split("\n")[0].slice(0, 120)}`);
  await sameEverywhere("the booklet's look of a step, set by the owner");
  // A motion, kept by the second person, on a hinge it puts down away from
  // the car. The car's own door was taken apart in 1 run of 19: the
  // desktop's random edits in 3 take any part, and one deleted its Hinge 1
  // x 2 Base, leaving the top and its tile with nothing to turn on, which
  // define_motion rightly refused (2026-11-01).
  const [, door] = await ask(guest.page, ["3937", "3938"].map((part) =>
    ({ op: "place", part, colour: 7, x: -2000, y: 0, z: -2000 })));
  const motionSaid = await tool(guest.page, "define_motion", { name: "Open the door",
    tracks: [{ joint: `#uid:${door?.uid}`, keys: [{ t: 0, place: 0 }, { t: 1, place: 45 }] }] });
  console.log(`        define_motion: ${motionSaid.split("\n")[0].slice(0, motionSaid.startsWith("Kept") ? 140 : 600)}`);
  await sameEverywhere("a motion kept by the second person");
  check("...and the owner's file has it", (await textOf(owner.page)).text.includes("Open the door"));
  const hiddenSaid = await tool(owner.page, "colour_hidden_parts", { mode: "stages", stages: 2, apply: true, agreed: true });
  console.log(`        colour_hidden_parts: ${hiddenSaid.split("\n")[0].slice(0, 160)}`);
  await sameEverywhere("the hidden parts coloured by the owner");

  console.log("\n4. each undo is its own");
  const [placed] = await ask(owner.page, [{ op: "place", part: "3001", colour: 4, x: -1200, y: 96, z: -1200 }]);
  await settled([owner.page, guest.page]);
  const target = (await uidsOf(guest.page)).find((uid) => uid !== placed.uid);
  // Orange: a colour none of the edits above use, so the paint is a change.
  const [painted] = await ask(guest.page, [{ op: "paint", uid: target, colour: 25 }]);
  await settled([owner.page, guest.page]);
  // The owner's own key, in the owner's page.
  const view = (await controls(owner.page)).view;
  if (view) await owner.page.mouse.move(view.x, view.y + 40);
  await owner.page.keyboard.press("Control+z");
  await settled([owner.page, guest.page]);
  const [a2, b2] = [await textOf(owner.page), await textOf(guest.page)];
  check("the owner's Ctrl+Z takes back the owner's part, on both sides", placed?.ok && !a2.uids.includes(placed.uid)
    && !b2.uids.includes(placed.uid));
  const paintSeen = (text) => /^1 25 /m.test(text);
  check("...and leaves the other's paint, on both", painted?.ok && paintSeen(a2.text) && a2.hash === b2.hash,
    `painted ${painted?.ok}, orange in the owner's file ${paintSeen(a2.text)}, the same file ${a2.hash === b2.hash}`);

  console.log("\n5. how long a change takes to reach the other browser, now");
  await measure("again, with a motion, a print, steps and the hidden colours", 20, true);

  console.log("\n5b. a reload, and a lost connection, go back in by themselves");
  await guest.page.reload({ waitUntil: "domcontentloaded", timeout: 180000 });
  for (let n = 0; n < 3; n++) {
    await ask(owner.page, [{ op: "place", part: "3003", colour: 14, x: -1600 + 80 * n, y: 48, z: 1200 }]);
  }
  const back = await until(async () => (await together(guest.page)).live, "the second browser back in", 300).catch(() => null);
  check("the reloaded browser went back into the session by itself", Boolean(back));
  await sameEverywhere("what the owner did while it was reloading");
  await guest.context.setOffline(true);
  for (let n = 0; n < 3; n++) {
    await ask(guest.page, [{ op: "place", part: "3001", colour: 1, x: 1600, y: 48 + 24 * n, z: -1600 + 80 * n }]);
    await ask(owner.page, [{ op: "place", part: "3001", colour: 4, x: -1600, y: 48 + 24 * n, z: -1600 + 80 * n }]);
  }
  await wait(8000);
  const offlineSeq = (await together(guest.page)).seq;
  await guest.context.setOffline(false);
  check("offline, the second browser held its changes", (await together(guest.page)).waiting >= 1, `seq ${offlineSeq}`);
  await sameEverywhere("both sides' changes made while the second was offline");

  console.log("\n5c. where each person is working, shown in the others' view");
  const layout = await askApp(owner.page, "Layout", { seconds: 30 });
  if (!layout) throw new Error("the owner's layout: not told");
  let seen = null;
  for (const aim of (layout.targets || []).slice(0, 6)) {
    await owner.page.mouse.move(aim.x, aim.y, { steps: 4 });
    seen = await until(async () => {
      const now = await together(guest.page);
      const them = (now.people || []).find((one) => one.owner);
      return them?.at && now.pointers >= 1 ? them : null;
    }, "the owner's pointer in the second browser", 8).catch(() => null);
    if (seen) break;
  }
  check("the owner's pointer is drawn in the second browser's view, with their name", Boolean(seen),
    seen ? `${seen.name} at ${seen.at.join(", ")}` : "");
  await shot(guest.page, "5c_pointer.png");

  console.log("\n5d. a short chat");
  const chatPanel = await menu(owner.page, "tools", "Build tog", "together_chat_field");
  check("the owner's panel has a chat", Boolean(chatPanel));
  const closeBefore = (await controls(owner.page)).together_close;
  if (chatPanel) {
    await owner.page.mouse.click(chatPanel.x, chatPanel.y);
    await owner.page.keyboard.type("Roof next?", { delay: 40 });
    await owner.page.keyboard.press("Enter");
  }
  const said = await until(async () => ((await together(owner.page)).messages || []).find((m) => m.text === "Roof next?"),
    "the owner's line numbered", 20).catch(() => null);
  check("the owner's line is in the chat", Boolean(said));
  // Lines enough to fill it: the panel keeps its size, and Close its place.
  // Each typed straight after the last one's Enter, as a person chats: the
  // field let go on Enter, so the next line's letters were the studio's keys
  // and one of them opened the Minifigure dialog over the owner's model
  // (reds7, rel-m417's preview), which left 5f to 5h nothing to point at.
  const unsaid = [];
  for (const line of ["Walls first", "Then the windows", "A door at the front", "And a chimney", "Done by lunch"]) {
    await owner.page.keyboard.type(line, { delay: 20 });
    await owner.page.keyboard.press("Enter");
    const numbered = await until(async () => ((await together(owner.page)).messages || []).some((m) => m.text === line),
      `"${line}" numbered`, 20).catch(() => null);
    if (!numbered) unsaid.push(line);
  }
  check("five more lines typed one after another, each in the chat", unsaid.length === 0,
    unsaid.length ? `not said: ${unsaid.join("; ")}` : "");
  await wait(1500);
  const closeAfter = (await controls(owner.page)).together_close;
  check("six lines said, and Close is where it was", Boolean(closeBefore && closeAfter)
    && Math.abs(closeAfter.x - closeBefore.x) <= 1 && Math.abs(closeAfter.y - closeBefore.y) <= 1,
    `${closeBefore ? `${closeBefore.x}, ${closeBefore.y}` : "none"} then ${closeAfter ? `${closeAfter.x}, ${closeAfter.y}` : "none"}`);
  await shot(owner.page, "5d_chat.png");
  if (withDesktop) {
    const heard = await until(async () => (readDesktop(desktopFile)?.messages || []).includes(`${ownerName}: Roof next?`),
      "the desktop hearing it", 20).catch(() => null);
    check("the desktop app (13 or over) hears it", Boolean(heard));
  }
  const kid = await together(guest.page);
  check("the second person, under 13, is not shown the chat, and is told why",
    !(kid.messages || []).some((m) => m.text === "Roof next?") && /13/.test(kid.chat_words || ""), kid.chat_words);
  const [kidSays] = await ask(guest.page, [{ op: "chat", text: "hi" }]);
  check("...and cannot say anything in it", !kidSays.ok && /13/.test(kidSays.words || ""), kidSays.words);
  await press(owner.page, "together_close").catch(() => {});

  console.log("\n5e. Claude in the owner's tab, building for both");
  const listening = await until(() => owner.page.evaluate(() => window.brickworksConnector || ""), "the owner's connector", 180)
    .catch(() => null);
  check("the owner's tab listens for Claude", Boolean(listening));
  const before5e = (await state(guest.page)).bricks;
  const [, , mcpSession] = await mcp(claude, "", "initialize", { protocolVersion: "2025-06-18", capabilities: {},
    clientInfo: { name: "together_flow", version: "1" } });
  const edited = await mcp(claude, mcpSession, "tools/call", { name: "edit_model",
    arguments: { add: [{ part: "3003", color: 1, x: 30, y: 0, z: 30, rot: 0 }] } });
  const words = (edited[1].result?.content || []).filter((b) => b.type === "text").map((b) => b.text).join(" ");
  console.log(`        edit_model: ${edited[0]} ${words.slice(0, 160)}`);
  const grew = await until(async () => (await state(guest.page)).bricks === before5e + 1, "Claude's part in the second browser", 60)
    .catch(() => null);
  check("a real MCP edit by the owner's Claude shows in the other person's browser", Boolean(grew),
    `${(await state(guest.page)).bricks} parts, was ${before5e}`);
  await sameEverywhere("Claude's edit");

  console.log("\n5f. each other's pointer, selection and view; Follow");
  // The owner as the second browser has them: their dot's point in the
  // model, the parts they have selected, their view.
  const ownerIn = async (page) => ((await together(page)).people || []).find((one) => one.owner) || {};
  const ownerWho = (await ownerIn(guest.page)).who;
  await timePointer("on the rich car (3b to 5e)");
  // How long to wait for what the owner does to show in the second browser,
  // on the rich car: a wait, not a bar (the pointer's line is that).
  // It rides the pointer's trip, whose p95 was 9.6 s there in run 4 of
  // 2026-11-01, the pages' frames held 1 s and more; in run 3 a selection
  // was still not there at 15 s, and was by the picture after. Following
  // the owner's turn took 6.1 s alone and missed a 10 s wait beside the
  // release's other checks (rel-m259).
  const PRESENCE_S = 60;
  // Follow, on the owner's name in the second person's panel.
  const sameView = (a, b) => Boolean(a && b) && near(a.yaw, b.yaw, 0.01) && near(a.pitch, b.pitch, 0.01)
    && near(a.distance, b.distance, 0.01 * b.distance);
  const followAt = await menu(guest.page, "tools", "Build tog", "together_follow_1");
  check("the second person's panel has Follow on the owner's name", Boolean(followAt));
  if (followAt) await press(guest.page, "together_follow_1");
  const following = await until(async () => (await together(guest.page)).following === ownerWho, "following", 15)
    .catch(() => false);
  await shot(guest.page, "5f_panel_follow.png");
  await press(guest.page, "together_close").catch(() => {});
  const onTheirs = await until(async () => sameView((await state(guest.page)).view, (await state(owner.page)).view),
    "the second view on the owner's", PRESENCE_S).catch(() => false);
  check("Follow pressed: the second person's view is the owner's", following && onTheirs);
  const turnOwner = async (by) => {
    const at = (await controls(owner.page)).view;
    await owner.page.mouse.move(at.x, at.y + 40);
    await owner.page.mouse.down({ button: "right" });
    for (let n = 1; n <= 8; n++) await owner.page.mouse.move(at.x + by * n, at.y + 40, { steps: 2 });
    await owner.page.mouse.up({ button: "right" });
  };
  const viewBefore = (await state(guest.page)).view;
  await turnOwner(20);
  const turnedAt = Date.now();
  const caught = await until(async () => sameView((await state(guest.page)).view, (await state(owner.page)).view)
    && !sameView((await state(guest.page)).view, viewBefore) ? Date.now() : null, "the second view going with the owner's", PRESENCE_S)
    .catch(() => null);
  check(`the owner turns the view: the second goes with it, ${caught ? caught - turnedAt : "-"} ms after the turn ends`,
    Boolean(caught));
  const stopAt = await until(async () => (await controls(guest.page)).together_stop_following, "the Following frame", 10)
    .catch(() => null);
  check("...framed in the owner's colour, with their name and Stop", Boolean(stopAt));
  await shot(guest.page, "5f_following.png");
  // The owner selects a part, as a click does, and frames it (F); the second
  // view goes with it, so the part is where the owner clicked, large. Its
  // outline in the owner's colour read off the second page's pixels, with
  // the part not selected first.
  const partsInSight = async () => {
    return ((await askApp(owner.page, "Layout", { seconds: 30 })) || {}).targets || [];
  };
  const followed = async () => until(async () => sameView((await state(guest.page)).view, (await state(owner.page)).view),
    "the second view on the owner's", PRESENCE_S).catch(() => false);
  const colour = ((await together(guest.page)).colours || {})[ownerWho] || "#e8590c";
  let spot = (await partsInSight())[0];
  if (spot) {
    await owner.page.mouse.click(spot.x, spot.y);
    await owner.page.keyboard.press("f");
    await wait(1500);
    await followed();
    await ask(owner.page, [{ op: "select", uids: [] }]);
    // Until the second browser has it, not for a time: on a box drawing
    // three browsers in software the outline was still there 3.5 s on, and
    // the picture "before" had it too (2026-10-31).
    await until(async () => !((await together(guest.page)).selections || {})[ownerWho],
      "the owner's selection gone from the second browser", PRESENCE_S).catch(() => null);
    spot = (await partsInSight())[0];
  }
  // Each picture with the owner's pointer off the model, so its dot is in
  // neither, and the whole page counted: the Following frame, in the same
  // colour, is in both. Of the frame after the dot went (caughtUp), not a
  // fixed time after, which can still be an older frame.
  const offModel = async () => {
    await owner.page.mouse.move(120, 400);
    await until(async () => (await together(guest.page)).pointers === 0, "the owner's dot gone", PRESENCE_S)
      .catch(() => null);
    await caughtUp(guest.page);
  };
  const everywhere = (shot) => pixelsNear(shot, { x: shot.width / 2, y: shot.height / 2 }, Math.max(shot.width, shot.height),
    colour);
  if (spot) await offModel();
  const plain = spot ? await picture(guest.page) : null;
  if (spot) await owner.page.mouse.click(spot.x, spot.y);
  const clickedAt = Date.now();
  const chosen = await until(async () => {
    const them = await ownerIn(guest.page);
    const shown = ((await together(guest.page)).selections || {})[ownerWho] || 0;
    return them.sel?.length === 1 && shown === 1 ? them.sel[0] : null;
  }, "the owner's selection in the second browser", PRESENCE_S).catch(() => null);
  const chosenIn = Date.now() - clickedAt;
  // What each side had when it did not come: run 3 of 2026-11-01 drew the
  // outline in the picture after, and said nothing of why it was late.
  if (spot && !chosen) {
    const [them, mine, sent] = [await ownerIn(guest.page), await state(owner.page),
      (await together(owner.page)).timing?.pointed];
    console.log(`        after ${PRESENCE_S} s the second browser has the owner's selection as ${JSON.stringify(them.sel ?? null)},`
      + ` ${((await together(guest.page)).selections || {})[ownerWho] || 0} outlined; the owner has ${mine.selected}`
      + ` selected, and last sent where they are ${sent ? `${Date.now() - sent} ms ago` : "never"}`);
  }
  if (spot) await offModel();
  const outlined = spot ? await picture(guest.page) : null;
  const [plainCount, outlinedCount] = spot ? [everywhere(plain), everywhere(outlined)] : [0, 0];
  check(`the owner's selected part is outlined in their colour (${colour}) in the second browser: ${outlinedCount} pixels`
    + ` in it, ${plainCount} before`, Boolean(chosen) && outlinedCount - plainCount >= 150,
    chosen ? `there ${chosenIn} ms after the click` : "");
  await shot(guest.page, "5f_selection.png");
  // The second person turning the view themselves stops it.
  const theirs = (await controls(guest.page)).view;
  const unwheeled = (await state(guest.page)).view;
  if (theirs) {
    await guest.page.mouse.move(theirs.x, theirs.y + 40);
    await guest.page.mouse.wheel(0, -300);
  }
  const stopped = await until(async () => !(await together(guest.page)).following, "following stopped", 10)
    .catch(() => false);
  // The view kept is the wheel's, once the page is told it: the app tells
  // the page its view every half second of its own frames, and whether it
  // follows every frame. A second after following stopped, the page still
  // had the view from before the wheel on a box at load 31, where the
  // second browser no longer drew every frame (unit selfast, 2026-11-01).
  const kept = await until(async () => {
    const now = (await state(guest.page)).view;
    return now && !sameView(now, unwheeled) ? now : null;
  }, "the wheel's view told", 30).catch(() => null);
  await turnOwner(-20);
  await wait(3000);
  const [guestNow, ownerNow] = [(await state(guest.page)).view, (await state(owner.page)).view];
  const stayed = Boolean(kept) && sameView(guestNow, kept);
  const apart = !sameView(guestNow, ownerNow);
  check("the second person's own wheel stops it, and the owner's next turn moves their view no more",
    stopped && stayed && apart, stopped && stayed && apart ? ""
      : `following stopped ${Boolean(stopped)}, the wheel's view told ${Boolean(kept)}, kept ${stayed},`
        + ` not the owner's ${apart}: ${JSON.stringify({ before: unwheeled, kept, now: guestNow, owner: ownerNow })}`);

  // What both browsers and the desktop have, where an account under 13 is
  // sent no comments: the owner's and the desktop's files the same, byte
  // for byte, and the second browser's the owner's without them.
  const sameAsOwner = async (what) => {
    const top = await settled([owner.page, guest.page], withDesktop ? desktopFile : null, 90).catch(() => null);
    const [a, b] = [await textOf(owner.page), await textOf(guest.page)];
    let desk = withDesktop ? readDesktop(desktopFile) : null;
    for (let n = 0; withDesktop && desk?.hash !== a.hash && n < 10; n++) {
      await wait(500);
      desk = readDesktop(desktopFile);
    }
    if (withoutPins(a.text) !== b.text) dumpTexts(what, withoutPins(a.text), b.text);
    return check(`${what}: the owner's file and the desktop's byte for byte, the second browser's the same`
      + " without the comments", Boolean(top) && withoutPins(a.text) === b.text && (!withDesktop || desk?.hash === a.hash),
      `seq ${top}, ${a.text.length} bytes`);
  };

  console.log("\n5g. a comment pinned to a part");
  const WORDS = "Roof starts here?";
  const pinField = await menu(owner.page, "tools", "Comm", "pins_field");
  check("File, Comments… opens the Comments panel", Boolean(pinField));
  if (pinField) {
    await owner.page.mouse.click(pinField.x, pinField.y);
    await owner.page.keyboard.type(WORDS, { delay: 40 });
    await wait(1500);
    await press(owner.page, "pins_post");
  }
  const pinned = await until(async () => ((await together(owner.page)).pins || []).find((one) => one.text === WORDS),
    "the comment pinned", 20).catch(() => null);
  // The part the owner selected, as the second browser has it: from 5f, or
  // now if it reached it late there, which 5f's own line says. Run 3 of
  // 2026-11-01 failed this line for 5f's lateness alone.
  const selectedNow = chosen ?? ((await ownerIn(guest.page)).sel || [])[0] ?? null;
  check(`Post pressed: the comment is on the part the owner selected (${pinned?.uid})`, Boolean(pinned)
    && pinned.uid === selectedNow, chosen ? "" : `the second browser has it as ${selectedNow}`);
  await shot(owner.page, "5g_panel.png");
  // The tab's × in the right column at a desk, the panel's own on a phone.
  await press(owner.page, "panel_tab_tool_close").catch(() => press(owner.page, "pins_close")).catch(() => {});
  await sameAsOwner("the comment pinned");
  const [withPin, kidsFile] = [await textOf(owner.page), await textOf(guest.page)];
  check("...in the owner's file, and the second person, under 13, is sent none of it", withPin.text.includes(PIN_LINE)
    && withPin.text.includes(WORDS) && !kidsFile.text.includes(WORDS)
    && ((await together(guest.page)).pins || []).length === 0);
  if (withDesktop) {
    check("...and the desktop (13 or over) has it", (readDesktop(desktopFile)?.pins || []).includes(WORDS));
  }
  // Resolved by one click on its card's Resolve.
  const mark = await until(async () => (await controls(owner.page)).pin_mark_1, "the comment's mark on the model", 20)
    .catch(() => null);
  check("its mark is drawn on the model", Boolean(mark));
  await shot(owner.page, "5g_mark.png");
  if (mark) {
    await press(owner.page, "pin_mark_1");
    const resolveAt = await until(async () => (await controls(owner.page)).pin_resolve, "its card", 15).catch(() => null);
    await shot(owner.page, "5g_card.png");
    if (resolveAt) await owner.page.mouse.click(resolveAt.x, resolveAt.y);
  }
  const resolved = await until(async () => ((await together(owner.page)).pins || []).find((one) => one.resolved),
    "the comment resolved", 15).catch(() => null);
  await wait(1000);
  check("one click on Resolve on its card: resolved, and off the model", Boolean(resolved)
    && !(await controls(owner.page)).pin_mark_1);
  await sameAsOwner("the comment resolved");

  console.log("\n5h. shared by link, the comment goes in the model's file");
  await press(owner.page, "tool_share").catch(() => {});
  const sharing = await until(() => owner.page.evaluate(() => ((window.brickworksShare || {}).panel || {}).open),
    "the Share panel", 30).catch(() => false);
  let sharedId = "";
  if (sharing) {
    await press(owner.page, "share_publish");
    const sharedPanel = await until(() => owner.page.evaluate(() => {
      const p = (window.brickworksShare || {}).panel || {};
      return p.state === "published" || p.state === "failed" ? p : null;
    }), "publishing", 180).catch(() => ({}));
    check(`the owner shares the model: ${sharedPanel.status}`, sharedPanel.state === "published");
    sharedId = sharedPanel.state === "published" ? sharedPanel.id : "";
  } else {
    check("the Share panel opens", false);
  }
  if (sharedId) {
    const served = await (await fetch(`${site}/m/${sharedId}.mpd?fresh=${Date.now()}`, { headers })).text();
    check("the link's file keeps the comment, resolved", served.includes(PIN_LINE) && served.includes(WORDS)
      && /"resolved":true/.test(served));
    const pageHtml = await (await fetch(`${site}/m/${sharedId}?fresh=${Date.now()}`, { headers })).text();
    check("...and the link's page does not show it", pageHtml.includes("<html") && !pageHtml.includes(WORDS));
    await shot(owner.page, "5h_shared.png");
    // Unpublish is under More options in Full's Share (sharefull, APP_UX13 unit 3).
    if (!(await controls(owner.page)).share_unpublish) await press(owner.page, "share_more", 20).catch(() => {});
    await press(owner.page, "share_unpublish").catch(() => {});
    await until(() => owner.page.evaluate(() => ((window.brickworksShare || {}).panel || {}).state === "unpublished"),
      "unpublished", 120).catch(() => null);
  }
  await press(owner.page, "share_done").catch(() => {});
  await owner.page.keyboard.press("Escape");

  console.log("\n5i. a page that goes with changes on their way loses none of them");
  // Reloaded: what it held kept in the tab (sessionStorage) and sent again
  // once it is back in. Nothing goes as the page goes ("goodbye" off), so
  // only the tab's copy can bring them.
  const guestUids = (await textOf(guest.page)).uids;
  await ask(guest.page, [{ op: "hold", on: true, goodbye: false }]);
  // Each counted only if it changed the model: a paint in the colour a part
  // already has, or a move a part above refuses, sends nothing and answers
  // not ok, which is no fault (two runs failed on it, 2026-10-30).
  let changed = 0;
  const changing = async (edit) => {
    const was = (await textOf(guest.page)).hash;
    const [answer] = await ask(guest.page, [edit]);
    if ((await textOf(guest.page)).hash !== was) changed += 1;
    return answer;
  };
  const r1 = await changing({ op: "place", part: "3001", colour: 2, x: 2000, y: 48, z: -2000 });
  const r2 = await changing({ op: "paint", uid: guestUids[2], colour: 27 });
  const r3 = await changing({ op: "move", uid: guestUids[5], by: [0, 24, 0] });
  await wait(1500);
  const holding = (await together(guest.page)).waiting;
  check(`changes on their way as the page reloads (${changed} of 3 changed the model, ${holding} waiting);`
    + " the owner has none of them", r1?.ok && changed >= 2 && holding >= changed
    && !(await textOf(owner.page)).uids.includes(r1.uid));
  await guest.page.reload({ waitUntil: "domcontentloaded", timeout: 180000 });
  const rejoined = await until(async () => (await together(guest.page)).live, "the reloaded page back in", 300)
    .catch(() => null);
  const restored = (await together(guest.page)).timing?.restored;
  check(`the reloaded page is back in and sends them again (${restored} restored)`, Boolean(rejoined)
    && restored >= changed);
  await sameAsOwner("the changes made as the page reloaded");
  check("...the owner has the part placed then", (await textOf(owner.page)).uids.includes(r1?.uid));
  // Closed: what it held sent as the page goes (a fetch kept alive past it).
  await ask(guest.page, [{ op: "hold", on: true }]);
  const [c1] = await ask(guest.page, [{ op: "place", part: "3003", colour: 1, x: 2100, y: 48, z: -2100 }]);
  const [c2] = await ask(guest.page, [{ op: "paint", uid: guestUids[7], colour: 19 }]);
  await wait(1500);
  check(`two more on their way as the page is closed (${(await together(guest.page)).waiting} waiting)`,
    c1?.ok && c2?.ok && (await together(guest.page)).waiting >= 2);
  // What the page has ready to send as it goes, and whether it went. (A
  // fetch kept alive past its page is not among Playwright's requests.)
  const leaving = await guest.page.evaluate(() => {
    const going = window.brickworksTogetherLeaving;
    return going ? `${JSON.parse(going.body).ops.length} ops to ${going.url}` : "nothing";
  }).catch((trouble) => String(trouble).split("\n")[0]);
  const closed = guest.page.waitForEvent("close", { timeout: 60000 }).then(() => true).catch(() => false);
  await guest.page.close({ runBeforeUnload: true });
  const gone = await closed;
  const reached = async () => (await textOf(owner.page)).uids.includes(c1?.uid);
  const went = await until(reached, "the closed page's part", 30).catch(() => false);
  guest.page = await guest.context.newPage();
  guest.page.on("pageerror", (e) => console.log(`        [page error] ${String(e).slice(0, 160)}`));
  await joinBy(guest.page, started.link);
  // As it went, or else once the person is back: a page closed while its
  // thread is in a long frame never runs its pagehide, and the next page
  // to take up its session sends them (together_close.mjs).
  const arrived = went || await until(reached, "the closed page's part, once back", 60).catch(() => false);
  check(`the closed page's changes reach the owner, ${went ? "as it went" : arrived ? "once the person was back"
    : "neither as it went nor once the person was back"}`, arrived, `ready: ${leaving}; page ${gone ? "closed" : "still open"}`);
  await sameAsOwner("the second person back in by the link");
  // The owner's page goes too: the session goes on without them (Studio's
  // ends for everyone when its host leaves), and they come back into it.
  await owner.page.reload({ waitUntil: "domcontentloaded", timeout: 180000 });
  const [away] = await ask(guest.page, [{ op: "place", part: "3001", colour: 4, x: 2200, y: 48, z: -2200 }]);
  check("the owner's page reloading ends nothing: the other goes on building", Boolean(away?.ok)
    && (await together(guest.page)).live);
  const ownerBack = await until(async () => { const now = await together(owner.page); return now.live ? now : null; },
    "the owner back in", 300).catch(() => null);
  check("...and the owner is back in by themselves, still its owner", Boolean(ownerBack?.owner));
  await sameAsOwner("what the other built while the owner's page was away");

  console.log("\n6. an account not invited");
  people.stranger = await person(emails.stranger);
  await people.stranger.page.goto(`${site}/app?together=${"Z".repeat(32)}`, { waitUntil: "domcontentloaded", timeout: 180000 });
  await until(async () => (await controls(people.stranger.page)).model_name, "the stranger's app", 300);
  await wait(6000);
  check("a made-up link joins nobody", !(await together(people.stranger.page)).live);
  const secret = /(?:together=|\/together\/)([A-Za-z0-9_-]{32})/.exec(started.link)?.[1] || "";
  const refused = await fetch(`${site}/api/together?op=poll`, { method: "POST",
    headers: { ...headers, "content-type": "application/json", authorization: `Bearer ${people.stranger.token}` },
    body: JSON.stringify({ s: secret, after: 0 }) });
  check("the session refuses an account that never joined it", refused.status === 403, `${refused.status}`);
  await shot(people.stranger.page, "6_stranger.png");

  // 6g. Somebody with no account (togetherguest): the link's page, Join the
  // build, a name typed in the session's tab, and in. Their part comes to
  // every side named as theirs; they say nothing and hear no chat; the owner
  // takes them out in one press and takes their part away in one more.
  console.log("\n6g. a guest with just a name");
  {
  const visitorContext = await browser.newContext({ viewport: { width: 1280, height: 860 }, extraHTTPHeaders: headers });
  const visitor = await visitorContext.newPage();
  visitor.on("pageerror", (e) => console.log(`        [guest's page error] ${String(e).slice(0, 160)}`));
  await throughPage(visitor, started.link);
  const nameField = await clickStill(visitor, "together_name_field", { seconds: 300, optional: true });
  check("signed out, the link's studio asks a name, not a sign-in", Boolean(nameField)
    && !(await controls(visitor)).signin_email);
  await visitor.keyboard.type("Wren", { delay: 20 });
  await press(visitor, "together_guest_join");
  const wren = await until(async () => {
    const asked = (await controls(visitor)).replace_discard;
    if (asked) await visitor.mouse.click(asked.x, asked.y);
    const now = await together(visitor);
    return now.live && now.guest === "Wren" && (await state(visitor)).awaited === 0 ? now : null;
  }, "the guest in", 240).catch(() => null);
  check("in as Wren, a guest: no account, no code, the chat a note", Boolean(wren) && !wren.owner
    && /Chat opens once you sign in/.test(wren.chat_words || ""));
  const [placed] = await ask(visitor, [{ op: "place", part: "3001", colour: 14, x: 0, y: -400, z: 0 }]);
  check(`Wren puts a part down, from a guest's own client (${placed?.uid})`, placed?.ok && /^g[0-9a-f]{15}\./.test(placed.uid || ""));
  const guestSide = [owner.page, guest.page, visitor];
  await settled(guestSide, null, 90).catch(() => null);
  const namedOwner = (await together(owner.page)).made_by?.[placed?.uid];
  const namedOther = (await together(guest.page)).made_by?.[placed?.uid];
  check(`the owner and the other person each have it named as Wren's ("${namedOwner}", "${namedOther}")`,
    namedOwner === "Wren (guest)" && namedOther === "Wren (guest)");
  const [ownerText, visitorText] = [await textOf(owner.page), await textOf(visitor)];
  check("Wren's model is the owner's, part for part (the comments a guest is never sent left out)",
    withoutPins(ownerText.text) === withoutPins(visitorText.text));
  const [said] = await ask(visitor, [{ op: "chat", text: "hello from Wren" }]);
  check(`Wren says nothing to the others ("${said?.words}")`, said && !said.ok);
  await ask(owner.page, [{ op: "chat", text: "Welcome aboard, Wren" }]);
  await settled(guestSide, null, 60).catch(() => null);
  const heard = ((await together(visitor)).messages || []).map((one) => one.text);
  check("...and hears none of theirs", !heard.includes("Welcome aboard, Wren"), heard.join(" | "));
  await shot(owner.page, "6g_owner_named.png");
  await shot(visitor, "6g_guest.png");
  await menu(owner.page, "tools", "Build tog", "together_end");
  const others = ((await together(owner.page)).people || []).filter((one) => !one.me);
  const row = others.findIndex((one) => one.name === "Wren" && one.guest);
  // Pressed again when the status line says it could not be done (an
  // account's write refused while its sign-in's session cannot be read).
  let out = null;
  for (let tries = 0; tries < 3 && !out; tries += 1) {
    await press(owner.page, `together_remove_${row + 1}`);
    out = await until(async () => {
      const now = await together(visitor);
      return !now.live && now.ended ? now.ended : null;
    }, "Wren told", 30).catch(() => null);
  }
  check(`one press takes Wren out, and Wren is told ("${out}")`, /taken you out/i.test(String(out || "")));
  await press(owner.page, "together_take_away", 30);
  await settled([owner.page, guest.page], null, 60).catch(() => null);
  const after = await Promise.all([owner.page, guest.page].map(async (page) => (await ask(page, [{ text: true }]))[0]));
  // The second person is under 13: their file is the owner's without the
  // comments pinned to parts (5g), so the two are compared without them.
  check("Take their parts away: Wren's part goes on every side", after.every((one) => !(one.uids || []).includes(placed?.uid))
    && withoutPins(after[0].text) === withoutPins(after[1].text));
  await shot(owner.page, "6g_owner_removed.png");
  await visitorContext.close().catch(() => {});
  }

  console.log("\n7. the owner ends it");
  const before = await textOf(owner.page);
  const reopened = await menu(owner.page, "tools", "Build tog", "together_end");
  check("the panel shows the session", Boolean(reopened));
  await shot(owner.page, "7_panel.png");
  await press(owner.page, "together_end");
  const told = await until(async () => {
    const now = await together(guest.page);
    return !now.live && now.ended ? now : null;
  }, "the guest told", 40).catch(() => null);
  check("the other browser is told, and keeps what was built", Boolean(told)
    && (await state(guest.page)).bricks === (await state(owner.page)).bricks, told?.ended);
  const after = await textOf(owner.page);
  check("the owner's model is as it was, and theirs", !(await together(owner.page)).live && after.hash === before.hash);
  if (withDesktop) {
    const desk = await until(async () => {
      const now = readDesktop(desktopFile);
      return now && now.live === false ? now : null;
    }, "the desktop told", 60).catch(() => null);
    check("the desktop is told too, and has the same model", Boolean(desk) && desk.hash === before.hash, desk?.ended);
  }
  await shot(guest.page, "7_guest.png");

  console.log("\n8. a session begun again on the model as it is now, then one too big for one request");
  // Twice: in one request, then in parts, the owner's copy told to send
  // anything over 1,000 characters in parts of 10,000
  // (Together.parts_above): the path a model over 4 MB takes, on the car
  // with everything sections 3b to 5i gave it. Parts need
  // supabase/together_big.sql where the API keeps its tables (a relay
  // holding together_snapshot_parts has it).
  for (const inParts of [false, true]) {
    if (inParts) await ask(owner.page, [{ op: "parts_above", chars: 1000, part: 10000 }]);
    const panel8 = await menu(owner.page, "tools", "Build tog", "together_start");
    if (panel8) await press(owner.page, "together_start");
    const big = await until(async () => {
      const now = await together(owner.page);
      return now.live && now.link ? now : null;
    }, "the session's link", 120).catch(() => null);
    const sentIn = (await together(owner.page)).timing?.parts;
    if (inParts) {
      check(`the owner starts a session with the model sent in ${sentIn} parts`, Boolean(big) && sentIn >= 2,
        big ? "" : "refused: the API's database needs supabase/together_big.sql");
    }
    await press(owner.page, "together_close").catch(() => {});
    if (!big) continue;
    await joinBy(guest.page, big.link);
    const readIn = (await together(guest.page)).timing?.parts;
    const [a8, b8] = [await textOf(owner.page), await textOf(guest.page)];
    const same8 = withoutPins(a8.text) === b8.text;
    // Byte for byte, or every line but where a STEP line falls: a fault of
    // the file writer's, not of Build together's, found here (2026-10-30)
    // and the same on a plain start. A part in no step of the author's (one
    // Claude or a check put down) goes in a step of its own at the end of
    // the owner's file, and in the step before it in a file written from a
    // file opened from the owner's (src/parts/source_file.gd's restep). The
    // sessions' parts and steps are the same on both sides.
    const apart8 = !same8 && noSteps(withoutPins(a8.text)) === noSteps(b8.text);
    if (!same8) {
      dumpTexts(inParts ? "8 in parts" : "8 in one", withoutPins(a8.text), b8.text);
      if (apart8) console.log("        (only where a STEP line falls: the file writer's fault, above)");
    }
    check(`the second person joins${inParts ? `, the model read in ${readIn} parts` : ""}: the owner's, without the`
      + ` comment (under 13), ${same8 ? "byte for byte" : "every line but the STEP lines"}`,
      (!inParts || readIn >= 2) && (same8 || apart8) && a8.text.includes(WORDS) && !b8.text.includes(WORDS),
      `${a8.text.length} bytes; theirs ${b8.text.length}`);
    const [moved] = await ask(guest.page, [{ op: "paint", uid: b8.uids[4], colour: inParts ? 26 : 27 }]);
    await settled([owner.page, guest.page], null, 60).catch(() => null);
    const [a9, b9] = [await textOf(owner.page), await textOf(guest.page)];
    check("...and a change on it crosses", moved?.ok && a9.hash !== a8.hash
      && (same8 ? withoutPins(a9.text) === b9.text : noSteps(withoutPins(a9.text)) === noSteps(b9.text)));
    await shot(guest.page, inParts ? "8_joined_big.png" : "8_joined_again.png");
    const ending = await menu(owner.page, "tools", "Build tog", "together_end");
    if (ending) await press(owner.page, "together_end");
    await until(async () => !(await together(guest.page)).live, "the second told it ended", 30).catch(() => null);
  }
} catch (trouble) {
  check(`the flow ran to the end: ${String(trouble.message || trouble).split("\n")[0]}`, false);
  for (const [name, who] of Object.entries(people)) await shot(who.page, `stopped_${name}.png`);
} finally {
  if (desktop) {
    await until(async () => desktop.exitCode !== null, "the desktop to finish", 60).catch(() => desktop.kill());
  }
  await browser.close().catch(() => {});
  for (const email of Object.values(emails)) await deleteAccount(email).catch(() => {});
}
console.log(failed ? `\ntogether_flow: ${failed} FAILED` : "\ntogether_flow: all ok");
process.exit(failed ? 1 : 0);
