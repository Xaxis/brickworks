// The person a shared link reaches (loop2, 2026-12-11): from the link in a chat to a version of their own,
// shared back, as a stranger who has never seen Brickworks, by finger on a phone (WebKit, 390 x 844) and by
// mouse at a desk (Chromium, 1440 x 900), each press counted and each step timed and pictured.
//
//   set -a; . ./.env; set +a
//   UNLISTED_OWNER_EMAIL=<links> node tools/web/relay_server.mjs PORT --static=build/web \
//     --hold=unlisted_links,unlisted_shares &                       (tools/web/recipient_run.sh starts it so)
//   node tools/web/recipient_flow.mjs --url=http://127.0.0.1:PORT --out=DIR [--sides=desk,phone] [--id=<link>]
//     [--back] [--scheme=dark|light]
//
// Never against brickworks.diy and never with the owner's account: the link is a stranger's, made here with no
// account (Share, signed out, uxfixW) on the relay, whose links' account is the run's throwaway; nobody signs in.
//
//   0. A stranger shares the studio's example by link with one press of Share (or --id=, a link made before).
//   1. The unfurl: the link's page as a chat's preview reads it (Slack, Discord, WhatsApp, iMessage, X):
//      its picture (its size, what it shows), its words; pictured as a chat shows it.
//   2. The link pressed (press 1): the model's page, timed from the press to its picture, which stays: the 3D
//      view never takes its place by itself (uxaudit12 #8: the live view is flatter than the render), and View
//      in 3D is on it; its bytes.
//   3. What it offers: the buttons in the first screen, and which is the one primary (yellow) act.
//   4. That act pressed (press 2): the studio, the model on the plate as a copy of their own to change, no
//      sign-in; what it says to do. The wait, 3 s after the press, names the copy coming ("Making your own
//      version of “<name>”…", uxaudit11 #9), not a tip. Where the page's act opened a viewer instead, its Open in Brickworks is
//      pressed too, and counted.
//   5. One part changed: Recolour a part (the copy's first act) and a part painted.
//   6. Kept: by the studio at the pause, or by the person's Save when nothing keeps it (each press counted); then
//      the copy's bar says "Your version of <name>" with one primary, Send it back (loopfixA: uxaudit11's eleventh).
//   7. Shared: Send it back pressed (Share where it is not offered), their own link made and sent in that press:
//      the phone's share sheet (one stands in, kept in the page) or at a desk the link copied; its page credits
//      the original as a model shared by link, naming nobody and publishing no unlisted link of another's, and
//      tells them it is theirs (Yours: Open in the studio, never Make your own version); its preview's title is
//      theirs ("<name>, my version"), not the original's.
//   7b. Their link made, the bar offers "Email me when someone opens it" beside Send (growthA, uxaudit14 #1).
//      --ask: pressed, Share opens on their link with "Email me when someone opens it or makes their own version"
//      and an email field; the run's throwaway address (a Resend test address) typed and Email me pressed; the door
//      comes up on the code, its address already sent; the code (minted, sent nowhere) typed and the age answered;
//      the line says the mail is on at that address; the relay's held tables say the link is claimed by the new
//      account (unlisted_links.claimed_by) and its mail on for it (link_watch). 7c: a second browser opens their
//      link and the relay's link_mail records one mail; a third, still one. The throwaway is erased at the end
//      with everything of it (api/_erase.js). Run it behind a relay started --live-db (the sign-in and the account
//      are the live project's, a throwaway's) holding the new tables:
//        UNLISTED_OWNER_EMAIL=<links> node tools/web/relay_server.mjs PORT --static=build/web --live-db \
//          --hold=unlisted_links,unlisted_shares,link_watch,link_mail
//        node tools/web/recipient_flow.mjs --url=http://127.0.0.1:PORT --out=DIR --ask [--sides=desk|phone]
//   8. Counted: every beacon the site's own counter sent on the way, read by name (the counter's server is
//      not asked: the beacons are answered here, so no row is written anywhere).
//   9. --back (uxaudit11, opt-in): they come back as a person does, in the same browser, a day on (this
//      browser's mark of their copy aged a day). The link again from the chat: its page offers their version
//      (Open your version), and pressed it opens the copy they changed, never a second one (before loopfixA, a
//      day on the link made "<name> (copy)" beside their changed one and put it first). Then the studio from its
//      own address: Welcome back says nothing failed (signed out it said "Brickworks could not be reached
//      just now" twice, Retry beside each, for an account it never asked for: uxaudit11 #2), names their
//      version as its file says it (with its comma), and lists this browser's links under What came back, with
//      their views and remixes (loopfixC).
//
// --before: an older build, recorded and pictured only (nothing judged but what it is). Without it, the
// presses and the events are judged: at most 2 presses from the chat to the copy on the plate, at most 6 to
// their own link, and each step's event by name. Pictures <side>-<n>-<what>.png and results.json in --out.
import { cpus, loadavg, tmpdir } from "node:os";
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { spawnSync } from "node:child_process";
import http from "node:http";
import https from "node:https";
import path from "node:path";
import { askApp, clickStill, controlsWith, launch } from "./browser.mjs";
import { endOwnAccount, mintCode, ownAccount } from "./session.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = new URL(String(args.url || "http://127.0.0.1:16370")).origin;
if (/(^|\.)brickworks\.diy$/i.test(new URL(site).hostname)) {
  console.error("recipient_flow: never against brickworks.diy");
  process.exit(2);
}
const out = path.resolve(String(args.out || "shots/recipient"));
const SIDES = String(args.sides || "desk,phone").split(",").filter(Boolean);
const before = Boolean(args.before);
const back = Boolean(args.back);
// --ask (growthA): the ask for the account answered, as the run's own throwaway (a Resend test address, erased at
// the end); --ask=<address> names one, which must be a Resend test address too. Never a real address.
const ask = args.ask === true ? true : args.ask ? String(args.ask) : "";
if (ask && ask !== true && !/^[^@\s]+@resend\.dev$/i.test(ask)) {
  console.error("recipient_flow: --ask takes only a Resend test address (…@resend.dev), never a real one");
  process.exit(2);
}
// The addresses the asks signed in with, erased with everything of theirs at the end.
const asked = new Set();
// --scheme=dark|light: the browser's colour scheme, which the site and the studio follow (light by default).
const scheme = args.scheme === "dark" ? "dark" : "light";
mkdirSync(out, { recursive: true });
const bypass = process.env.BW_BYPASS || "";
const headers = bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};

let failed = 0;
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
  return ok;
};
const judge = (what, ok) => (before ? console.log(`  --    ${what}`) : check(what, ok));
const results = { site, before, sides: {}, unfurl: null };
const seconds = (ms) => Math.round(ms / 100) / 10;

async function until(page, test, limit, arg = null) {
  const end = Date.now() + limit * 1000;
  for (;;) {
    const value = await page.evaluate(test, arg).catch(() => null);
    if (value) return value;
    if (Date.now() > end) return null;
    await page.waitForTimeout(300);
  }
}

// --- 0. The link, a stranger's ----------------------------------------------------------------------------
// A person's browsers (launch), whose counting is left as a person's: the flow counts, as a check (8.).
const desk = SIDES.includes("desk") || !args.id ? await launch({ signedOut: true, realCounter: true, counted: true }) : null;
let id = String(args.id || "");
if (!id) {
  console.log("0. a stranger shares the example by link, with no account");
  const context = await desk.newContext({ viewport: { width: 1280, height: 800 }, extraHTTPHeaders: headers });
  // The sharer's counting told No: only the recipient's is counted (8.).
  await context.addInitScript(() => { try { localStorage.setItem("brickworks.counting", "no"); } catch {} });
  const page = await context.newPage();
  // The sharer is not this flow's subject: the example car, as a check of something else asks (?check=quiet).
  await page.goto(`${site}/app?check=quiet`, { waitUntil: "domcontentloaded", timeout: 180000 });
  await until(page, () => (window.brickworksState || {}).bricks > 0, 300);
  await page.waitForTimeout(12000);
  const at = await until(page, () => (window.brickworksControls || {}).tool_share, 60);
  if (at) await page.mouse.click(at.x, at.y);
  const panel = await until(page, () => {
    const p = (window.brickworksShare || {}).panel || {};
    return /\/m\/[A-Za-z0-9]{10}/.test(String(p.url || "")) && p.state === "published" ? p : null;
  }, 90);
  id = String(panel?.id || "");
  await page.screenshot({ path: path.join(out, "0-shared.png") }).catch(() => {});
  await context.close();
  if (!check(`0. a link made with no account by one press of Share (${panel?.url || "none"})`, Boolean(id))) process.exit(1);
}
results.id = id;
const link = `${site}/m/${id}`;

// --- 1. The unfurl ----------------------------------------------------------------------------------------
console.log(`1. the unfurl of ${link}`);
const AGENTS = {
  slack: "Slackbot-LinkExpanding 1.0 (+https://api.slack.com/robots)",
  discord: "Mozilla/5.0 (compatible; Discordbot/2.0; +https://discordapp.com)",
  whatsapp: "WhatsApp/2.23.20.0 A",
  imessage: "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_11_1) AppleWebKit/601.2.4 (KHTML, like Gecko) Version/9.0.1 Safari/601.2.4 facebookexternalhit/1.1 Facebot Twitterbot/1.0",
  x: "Twitterbot/1.0",
};
const meta = (html, key) => {
  const found = new RegExp(`<meta[^>]+(?:property|name)="${key.replace(/[:]/g, "[:]")}"[^>]*content="([^"]*)"`, "i").exec(html)
    || new RegExp(`<meta[^>]+content="([^"]*)"[^>]+(?:property|name)="${key.replace(/[:]/g, "[:]")}"`, "i").exec(html);
  return found ? found[1].replace(/&amp;/g, "&").replace(/&quot;/g, "\"").replace(/&#39;/g, "'").replace(/&lt;/g, "<").replace(/&gt;/g, ">") : "";
};
function pngSize(bytes) {
  if (bytes.length > 24 && bytes.readUInt32BE(0) === 0x89504e47) return { w: bytes.readUInt32BE(16), h: bytes.readUInt32BE(20) };
  // JPEG: the first SOFn.
  for (let i = 2; i + 9 < bytes.length && bytes[0] === 0xff && bytes[1] === 0xd8;) {
    if (bytes[i] !== 0xff) break;
    const marker = bytes[i + 1];
    const length = bytes.readUInt16BE(i + 2);
    if (marker >= 0xc0 && marker <= 0xc3) return { w: bytes.readUInt16BE(i + 7), h: bytes.readUInt16BE(i + 5) };
    i += 2 + length;
  }
  if (bytes.length > 30 && bytes.toString("ascii", 0, 4) === "RIFF" && bytes.toString("ascii", 8, 12) === "WEBP") {
    const kind = bytes.toString("ascii", 12, 16);
    if (kind === "VP8X") return { w: 1 + bytes.readUIntLE(24, 3), h: 1 + bytes.readUIntLE(27, 3) };
    if (kind === "VP8 ") return { w: bytes.readUInt16LE(26) & 0x3fff, h: bytes.readUInt16LE(28) & 0x3fff };
    if (kind === "VP8L") {
      const b = bytes.readUInt32LE(21);
      return { w: (b & 0x3fff) + 1, h: ((b >> 14) & 0x3fff) + 1 };
    }
  }
  return null;
}
const unfurl = {};
for (const [who, agent] of Object.entries(AGENTS)) {
  const began = Date.now();
  const reply = await fetch(link, { headers: { ...headers, "user-agent": agent } }).catch(() => null);
  const html = reply ? await reply.text() : "";
  unfurl[who] = { status: reply?.status || 0, ms: Date.now() - began, title: meta(html, "og:title"),
    description: meta(html, "og:description"), image: meta(html, "og:image"), image_alt: meta(html, "og:image:alt"),
    card: meta(html, "twitter:card"), video: meta(html, "og:video") || meta(html, "og:video:url"), site_name: meta(html, "og:site_name") };
}
const card = unfurl.slack;
let picture = null;
if (card.image) {
  const reply = await fetch(new URL(card.image, link), { headers: { ...headers, "user-agent": AGENTS.slack } }).catch(() => null);
  const bytes = reply && reply.ok ? Buffer.from(await reply.arrayBuffer()) : Buffer.alloc(0);
  picture = { status: reply?.status || 0, type: reply?.headers.get("content-type") || "", bytes: bytes.length, size: pngSize(bytes) };
  if (bytes.length) writeFileSync(path.join(out, `1-unfurl-image${/png/.test(picture.type) ? ".png" : /webp/.test(picture.type) ? ".webp" : ".jpg"}`), bytes);
}
results.unfurl = { agents: unfurl, picture };
console.log(`  --    "${card.title}" / "${card.description}" / ${card.image} ${JSON.stringify(picture)}`);
check(`1. every chat's preview gets the page (${Object.entries(unfurl).map(([w, u]) => `${w} ${u.status}`).join(", ")})`,
  Object.values(unfurl).every((u) => u.status === 200));
check(`1. its title and picture for every chat ("${card.title}")`, Object.values(unfurl).every((u) => u.title && u.image));
check(`1. its picture is the model's own, big enough for a large card (${picture?.size?.w} x ${picture?.size?.h}, ${picture?.bytes} bytes)`,
  Boolean(picture?.size) && picture.size.w >= 600 && picture.bytes > 2000 && !/\/share\.png/.test(card.image));
judge(`1. its words name nobody and say what it is: "${card.description}"`, Boolean(card.description) && !/@/.test(card.description));

// A chat's card, drawn as a chat draws one, to picture what the person sees before they press.
const chatCard = (u, width) => `<!doctype html><meta charset=utf-8><body style="margin:0;background:#1e1f22;font:15px/1.4 system-ui,sans-serif;color:#dbdee1">
<div style="padding:16px;max-width:${width - 32}px"><div style="color:#949ba4;font-size:13px;margin-bottom:4px">Sam &nbsp;Today at 18:02</div>
<div style="margin-bottom:6px">look what I made <a style="color:#00a8fc" href="#">${link}</a></div>
<div style="border-left:4px solid #f2c200;background:#2b2d31;border-radius:4px;padding:12px 14px;max-width:432px">
<div style="font-size:12px;color:#b5bac1">${u.site_name || ""}</div><div style="color:#00a8fc;font-weight:600;margin:4px 0">${u.title}</div>
<div style="font-size:14px">${u.description}</div>${u.image ? `<img src="${new URL(u.image, link)}" style="margin-top:10px;width:100%;border-radius:4px">` : ""}</div></div>`;

// --- 2.-8. The recipient --------------------------------------------------------------------------------
const webkit = SIDES.includes("phone") ? await launch({ signedOut: true, realCounter: true, counted: true, engine: "webkit" })
  : null;

// On a local relay the parts come from this machine's copy of the bucket, at an http address (relay_server.mjs,
// storage_mirror.mjs), and the 3D view draws only from an https one (tools/viewer/scene.js sceneShape): a local
// page's 3D never drew. So the scene's root is put at an https address of this walk's own, a proxy to that copy
// with a certificate made for the run (the browsers told to take it), as a deployment's CDN answers the bucket;
// the page's own policy does not name it (bypassCSP: the policy is model_page's check, not this walk's). Routing
// the parts instead worked in Chromium, but WebKit's route let most of a model's parts go to the network
// unanswered, and it drew them as boxes. Nothing reaches the bucket itself. A deployment is left as it is.
const local = /^http:\/\/(127\.0\.0\.1|localhost)(:\d+)?$/.test(site);
let copyAt = "";
let tls = null;
if (local) {
  const dir = mkdtempSync(path.join(tmpdir(), "recipient-tls-"));
  const made = spawnSync("openssl", ["req", "-x509", "-newkey", "rsa:2048", "-nodes", "-keyout", path.join(dir, "key.pem"),
    "-out", path.join(dir, "cert.pem"), "-days", "1", "-subj", "/CN=127.0.0.1", "-addext", "subjectAltName=IP:127.0.0.1"],
  { stdio: "ignore", timeout: 60000 });
  if (made.status === 0) {
    const server = https.createServer({ key: readFileSync(path.join(dir, "key.pem")), cert: readFileSync(path.join(dir, "cert.pem")) },
      (asked, answer) => {
        if (!copyAt) { answer.writeHead(503); answer.end(); return; }
        http.get(new URL(asked.url, copyAt), (copy) => {
          answer.writeHead(copy.statusCode || 502, { ...copy.headers, "access-control-allow-origin": "*" });
          copy.pipe(answer);
        }).on("error", () => { answer.writeHead(502); answer.end(); });
      });
    await new Promise((done) => server.listen(0, "127.0.0.1", done));
    tls = { server, dir, root: `https://127.0.0.1:${server.address().port}/` };
  } else {
    console.log("  --    no certificate made (openssl): the page's 3D cannot draw on this relay");
  }
}

async function recipient(side) {
  const phone = side === "phone";
  const browser = phone ? webkit : desk;
  const context = await browser.newContext({ viewport: phone ? { width: 390, height: 844 } : { width: 1440, height: 900 },
    extraHTTPHeaders: headers, timezoneId: "America/New_York", locale: "en-US", bypassCSP: Boolean(tls), ignoreHTTPSErrors: Boolean(tls), colorScheme: scheme,
    ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
  if (tls) {
    await context.route(/\/(m|library)\/[A-Za-z0-9-]+(?:\/v\/\d+)?\/scene\.json(?:\?|$)/, async (route) => {
      const reply = await route.fetch();
      let body = await reply.text();
      try {
        const scene = JSON.parse(body);
        if (/^http:\/\/127\.0\.0\.1:\d+\/$/.test(String(scene.root || ""))) {
          copyAt = scene.root;
          body = JSON.stringify({ ...scene, root: tls.root });
        }
      } catch { /* not a scene: as it came */ }
      return route.fulfill({ response: reply, body });
    });
  }
  // A person's browser, as launch() makes every one (navigator.webdriver false): the studio keeps their build
  // at a pause as it keeps a person's (Main.keep_wanted), and the page counts, the check having asked
  // (brickworks.counting.check: its beacons say check). Every beacon
  // is kept in the page's own storage as it is sent and answered there, so none is lost to a page going (a
  // beacon sent as a page unloads is not one Playwright reliably sees) and no row is written anywhere: the
  // counter's sendBeacon is taken away, so it sends by fetch, whose string body is kept at once.
  await context.addInitScript((phone) => {
    try { localStorage.setItem("brickworks.counting.check", "1"); } catch {}
    // What the page sends: the phone's own share sheet (a WebKit or Chromium a check drives has none: one
    // stands in, kept in the page, answering as a person who sends it), and the clipboard's text.
    const keep = (key, value) => {
      try {
        const kept = JSON.parse(localStorage.getItem(key) || "[]");
        kept.push(value);
        localStorage.setItem(key, JSON.stringify(kept.slice(-20)));
      } catch {}
    };
    if (phone) {
      try {
        Object.defineProperty(Navigator.prototype, "share", { configurable: true,
          value: function (data) { keep("rf.shared", { url: String(data?.url || ""), title: String(data?.title || "") }); return Promise.resolve(); } });
        Object.defineProperty(Navigator.prototype, "canShare", { configurable: true, value: () => true });
      } catch {}
    }
    try {
      const write = navigator.clipboard?.writeText?.bind(navigator.clipboard);
      if (write) navigator.clipboard.writeText = (text) => { keep("rf.copied", String(text)); return write(text).catch(() => {}); };
    } catch {}
    try { Object.defineProperty(Navigator.prototype, "sendBeacon", { value: undefined, configurable: true }); } catch {}
    const fetched = window.fetch;
    window.fetch = function (input, init) {
      const url = typeof input === "string" ? input : String(input?.url || input || "");
      if (/\/api\/plans\?op=tally(?:&|$)/.test(url) && typeof init?.body === "string") {
        try {
          const kept = JSON.parse(localStorage.getItem("rf.beacons") || "[]");
          kept.push(init.body);
          localStorage.setItem("rf.beacons", JSON.stringify(kept.slice(-300)));
        } catch {}
        return Promise.resolve(new Response("{\"ok\":true}", { status: 200, headers: { "content-type": "application/json" } }));
      }
      return fetched.apply(this, arguments);
    };
    let inner;
    Object.defineProperty(window, "brickworksWrote", {
      configurable: true,
      get() {
        return inner ? (p, ...rest) => {
          try {
            const kept = JSON.parse(localStorage.getItem("rf.writes") || "[]");
            kept.push(String(p));
            localStorage.setItem("rf.writes", JSON.stringify(kept.slice(-400)));
          } catch {}
          return inner(p, ...rest);
        } : undefined;
      },
      set(v) { inner = v; },
    });
  }, phone);
  const beacons = [];
  const sent = { asked: 0, read: 0 };
  context.on("request", (request) => {
    if (/\/api\/plans\?op=tally(?:&|$)/.test(request.url()) && request.method() === "POST") sent.asked += 1;
  });
  await context.route(/\/api\/plans\?op=tally(?:&|$)/, (route) => {
    sent.read += 1;
    const body = route.request().postData() || "";
    try { beacons.push(JSON.parse(body)); } catch { beacons.push({ unread: body.slice(0, 80) }); }
    return route.fulfill({ status: 200, contentType: "application/json", body: "{\"ok\":true}" });
  });
  const r = { side, presses: [], steps: {} };
  results.sides[side] = r;
  let n = 0;
  const shot = async (page, what) => {
    n += 1;
    await page.screenshot({ path: path.join(out, `${side}-${String(n).padStart(2, "0")}-${what}.png`), timeout: 90000 })
      .catch((e) => console.log(`  --    no picture ${what}: ${String(e).split("\n")[0]}`));
  };
  const pressed = (what) => r.presses.push(what);
  console.log(`\n${side} (${phone ? "WebKit 390 x 844, by finger" : "Chromium 1440 x 900, by mouse"})`);

  // 1. The chat, and its card.
  const chat = await context.newPage();
  await chat.setContent(chatCard(card, phone ? 390 : 720));
  await chat.waitForTimeout(1500);
  await shot(chat, "chat-card");
  await chat.close();

  // 2. The link pressed: the model's page.
  const page = await context.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
  let bytes = 0;
  let requests = 0;
  const counting = { on: true };
  page.on("requestfinished", async (request) => {
    if (!counting.on) return;
    requests += 1;
    const sizes = await request.sizes().catch(() => null);
    if (sizes) bytes += (sizes.responseBodySize || 0) + (sizes.responseHeadersSize || 0);
  });
  pressed("the link in the chat");
  const t0 = Date.now();
  await page.goto(link, { waitUntil: "domcontentloaded", timeout: 120000, referer: "https://discord.com/" });
  const pictured = await until(page, () => {
    const img = document.querySelector(".model-page .picture img");
    const drawn = document.querySelector(".model-page .view3d[data-state='ready'] canvas");
    return (img && img.complete && img.naturalWidth > 0) || drawn ? Math.round(performance.now()) : null;
  }, 60);
  const shownAt = Date.now();
  const bytesToPicture = bytes;
  // The picture kept: 10 s on (loop2's turn began once the page was idle, ready by 6 s for a person), no 3D view
  // opened by itself, and View in 3D on the picture.
  await page.waitForTimeout(10000);
  const pictureKept = await page.evaluate(() => {
    const img = document.querySelector(".model-page .picture img");
    const go = document.querySelector(".model-page .picture .go");
    return { shell: Boolean(document.querySelector(".model-page .view3d")), drawn: Boolean(img && img.complete && img.naturalWidth > 0),
      go: go ? go.textContent.trim() : "", goShown: Boolean(go && go.getClientRects().length) };
  }).catch(() => ({}));
  const turning = pictureKept.shell ? 0 : null;
  const timing = await page.evaluate(() => {
    const nav = performance.getEntriesByType("navigation")[0] || {};
    const paint = Object.fromEntries(performance.getEntriesByType("paint").map((p) => [p.name, Math.round(p.startTime)]));
    return { ttfb: Math.round(nav.responseStart || 0), dcl: Math.round(nav.domContentLoadedEventEnd || 0),
      load: Math.round(nav.loadEventEnd || 0), fcp: paint["first-contentful-paint"] ?? null };
  }).catch(() => ({}));
  await page.waitForTimeout(3000);
  counting.on = false;
  const tallying = await page.evaluate(() => ({ on: Boolean(window.brickworksTallying), webdriver: navigator.webdriver,
    no: window.brickworksCountingNo ? window.brickworksCountingNo() : null })).catch(() => ({}));
  r.steps.page = { picture_ms: pictured, kept: pictureKept, from_press_s: seconds(shownAt - t0), ...timing,
    bytes, bytes_to_picture: bytesToPicture, requests, tallying };
  await shot(page, "model-page");
  console.log(`  --    the page: picture at ${pictured} ms, ${turning === null ? "kept 10 s on" : "SWAPPED for a 3D view by itself"}, `
    + `FCP ${timing.fcp} ms, ${Math.round(bytesToPicture / 1024)} KB to the picture, ${Math.round(bytes / 1024)} KB in all (${requests} requests)`);
  // Its time is said, not judged: SwiftShader on a box at a load over its cores is not a person's machine (share_flow's rule).
  check(`2. the model shown (${pictured} ms from the press, load ${loadavg()[0].toFixed(0)} on ${cpus().length} cores)`, pictured !== null);
  judge(`2. ...and its picture kept, no 3D opened by itself, View in 3D on it (${JSON.stringify(pictureKept)})`,
    !pictureKept.shell && pictureKept.drawn && pictureKept.goShown);

  // 3. What it offers in the first screen.
  const offers = await page.evaluate(() => {
    const h = innerHeight;
    return [...document.querySelectorAll(".model-page .actions .cta, .model-page .actions button, .model-page .act-bar a, .model-page .act-bar button")]
      .map((el) => {
        const box = el.getBoundingClientRect();
        const style = getComputedStyle(el);
        return { text: el.textContent.trim().replace(/\s+/g, " ").slice(0, 40), href: el.getAttribute("href") || "",
          primary: el.classList.contains("cta") && !el.classList.contains("ghost") && !el.classList.contains("small"),
          bg: style.backgroundColor, top: Math.round(box.top), shown: box.width > 0 && box.height > 0 && box.top < h && box.bottom > 0 };
      }).filter((o) => o.shown);
  });
  r.steps.offers = offers;
  // The model's own name, as its page says it: their version is to be called theirs.
  const original = await page.evaluate(() => document.querySelector(".model-page h1")?.textContent.trim() || "").catch(() => "");
  const primaries = offers.filter((o) => o.primary);
  console.log(`  --    offers: ${offers.map((o) => `${o.primary ? "[" : ""}${o.text}${o.primary ? "]" : ""}`).join(" · ")}`);
  check(`3. one primary act in the first screen (${primaries.map((o) => o.text).join(", ") || "none"})`, primaries.length === 1);
  // A link listed nowhere opens on no gallery's crumb, and no set's credit for a handful of bricks (uxaudit14 #5).
  const crumbed = await page.evaluate(() => ({
    crumbs: document.querySelector(".model-page .crumbs")?.textContent.trim().replace(/\s+/g, " ") || "",
    gallery: [...document.querySelectorAll(".model-page .crumbs a")].filter((a) => /\/gallery\b/.test(a.getAttribute("href") || "")).length,
    alt: document.querySelector("#alt-build")?.textContent.trim() || "",
    parts: Number(document.querySelector("#model-picture")?.dataset.parts || 0) })).catch(() => ({}));
  check(`3. ...its crumbs name no gallery ("${crumbed.crumbs}")`, crumbed.gallery === 0 && Boolean(crumbed.crumbs));
  check(`3. ...and no set claims ${crumbed.parts} parts as its alternate build ("${crumbed.alt || "none"}")`, !crumbed.alt || crumbed.parts >= 30);
  judge(`3. ...and it makes a version of their own ("${primaries[0]?.text}", ${primaries[0]?.href})`,
    /\/app\?copy=/.test(primaries[0]?.href || ""));

  // 4. The act pressed: the studio. A person reads the page a moment first; the site's counter is loaded once
  // the page is in and idle (web/theme.js), so the press is counted as a person's would be.
  await until(page, () => window.brickworksTallying || null, 15);
  const act = page.locator(".model-page .actions a.cta:not(.ghost):not(.small)").first();
  pressed(`the page's "${primaries[0]?.text}"`);
  const t1 = Date.now();
  if (phone) await act.tap();
  else await act.click();
  await page.waitForURL(/\/app\?/, { timeout: 60000 }).catch(() => {});
  // The wait names their copy (uxaudit11 #9, loopfixC): the loader said "Sorting the bin…" and a tip about F1,
  // nothing of the house they had just looked at. Read 3 s after the press, as a person reads it.
  if (/[?&]copy=/.test(page.url())) {
    const waiting = await until(page, () => {
      const c = window.brickworksCopying;
      return c && c.name && c.words ? { words: c.words, picture: c.picture || "" } : null;
    }, 3);
    r.steps.waiting = waiting;
    await shot(page, "opening");
    // Not named in those 3 s: whether it came late, and when, or never, so a red says which (polishC: it came
    // late, the name waiting on the link's answer; the link's page now carries it).
    let late = "";
    // When the link's answer came (the name's only source before), against the page's load and the read.
    const answered = await page.evaluate(() => {
      const asked = performance.getEntriesByType("resource").find((e) => /\/api\/share\?id=/.test(e.name));
      const nav = performance.getEntriesByType("navigation")[0];
      return { answer: asked ? Math.round(asked.responseEnd) : null, load: nav ? Math.round(nav.loadEventEnd) : null,
        now: Math.round(performance.now()) };
    }).catch(() => ({}));
    r.steps.waiting_answer = answered;
    console.log(`  --    the link's answer at ${answered.answer ?? "-"} ms, the page loaded at ${answered.load ?? "-"} ms `
      + `(named by its answer alone, the wait would say no name until ${answered.answer != null && answered.load != null
        ? `${answered.answer - answered.load} ms after the load; read within 3000` : "it came"})`);
    if (!waiting) {
      const t = Date.now();
      const named = await until(page, () => window.brickworksCopying?.name ? window.brickworksCopying.words : null, 60);
      late = named ? `; "${named}" ${seconds(Date.now() - t)} s later` : `; never named (${JSON.stringify(
        await page.evaluate(() => window.brickworksCopying || null).catch(() => null))})`;
    }
    check(`4. the wait names their copy ("${waiting?.words || "a tip"}"; picture ${waiting?.picture || "none yet"}${late})`,
      Boolean(waiting) && waiting.words.includes(original));
  }
  const asked = await page.locator("dialog.sign-in[open]").count().catch(() => 0);
  const came = await until(page, () => {
    const s = window.brickworksShare || {};
    const st = window.brickworksState || {};
    if (!(st.bricks > 0)) return null;
    if (s.view && s.view.state === "ready") return { how: "viewer" };
    if (s.copied && s.copied.made) return { how: "copy", made: s.copied.made };
    return null;
  }, 300);
  r.steps.studio = { how: came?.how || "none", s: seconds(Date.now() - t1), url: new URL(page.url()).search };
  await page.waitForTimeout(1500);
  await shot(page, `studio-${came?.how || "none"}`);
  console.log(`  --    the studio: ${came?.how || "nothing"} in ${r.steps.studio.s} s (${r.steps.studio.url})`);
  check(`4. no sign-in asked on the way (${asked} dialogs)`, asked === 0);
  if (came?.how === "viewer") {
    // Its way to a copy: Open in Brickworks, a whole new start of the studio.
    // Build it opens its step player over the whole window, the viewer's bar under it: closed first, as a
    // person closes it to find the way to a copy (each press counted).
    const tap = phone ? (at) => page.touchscreen.tap(at.x, at.y) : (at) => page.mouse.click(at.x, at.y);
    const t2 = Date.now();
    let going = false;
    for (let attempt = 0; attempt < 3 && !going; attempt++) {
      const named = await controlsWith(page, ["view_copy", "build_close"], 30000, { any: true });
      if (named.build_close) {
        await clickStill(page, "build_close", { seconds: 20, optional: true, after: 1500, act: tap });
        pressed("the step player's Close");
        continue;
      }
      if (!named.view_copy) break;
      await clickStill(page, "view_copy", { seconds: 30, optional: true, after: 400, act: tap });
      pressed("the viewer's Open in Brickworks");
      going = Boolean(await until(page, () => /copy=/.test(location.search) || (window.brickworksShare || {}).copying || null, 20));
    }
    const made = await until(page, () => (window.brickworksShare || {}).copied?.made || null, 240);
    r.steps.copy_from_viewer_s = seconds(Date.now() - t2);
    await page.waitForTimeout(1500);
    await shot(page, "studio-copy");
    console.log(`  --    the copy, from the viewer: ${made ? `"${made}"` : "none"} in ${r.steps.copy_from_viewer_s} s more`);
  }
  const copied = await until(page, () => (window.brickworksShare || {}).copied?.made ? window.brickworksShare : null, 30);
  r.steps.copy_s = seconds(Date.now() - t1);
  r.presses_to_copy = r.presses.length;
  // Ready to change: the copy's first acts in sight (a bar of the frame at a desk, a line of the strip on a
  // phone), pictured as the person sees the studio say what to do.
  const ready = await until(page, () => (window.brickworksShare || {}).acts?.in_sight || null, 20);
  r.steps.ready_s = seconds(Date.now() - t1);
  await page.waitForTimeout(800);
  await shot(page, ready ? "studio-ready" : "studio-no-acts");
  const studio = await page.evaluate(() => ({ said: (window.brickworksState || {}).said || "", acts: (window.brickworksShare || {}).acts || {},
    title: (window.brickworksShare || {}).title, from: (window.brickworksShare || {}).copied?.from,
    account: (window.brickworksAccount || {}).state, url: location.pathname + location.search })).catch(() => ({}));
  r.steps.studio_said = studio;
  console.log(`  --    it says: "${studio.said}"; its acts: ${JSON.stringify(studio.acts?.acts || [])} "${studio.acts?.words || ""}"`);
  check(`4. their own copy on the plate, "${copied?.title}", credited to the link (${copied?.copied?.from})`,
    Boolean(copied) && copied.copied.from === id);
  // Named as theirs (uxaudit11 #5, loopfixA): the original's name was their tab's, Welcome back's and their link's.
  judge(`4. ...named as theirs, not as the original ("${copied?.title}" from "${original}")`,
    Boolean(copied) && copied.title !== original && copied.title.startsWith(`${original}, my version`));
  r.steps.copy_name = copied?.title || "";
  judge(`4. in ${r.presses.length} presses from the chat (at most 2), ${r.steps.copy_s} s from the page's act`, r.presses.length <= 2);
  judge(`4. one line says what to do with it ("${studio.acts?.words || studio.said}")`, Boolean(studio.acts?.in_sight));

  // 5. One part changed: Recolour a part, then a part painted.
  const press = (name, limit = 30) => clickStill(page, name, { seconds: limit, optional: true, after: 500,
    act: phone ? (at) => page.touchscreen.tap(at.x, at.y) : (at) => page.mouse.click(at.x, at.y) });
  const history0 = await page.evaluate(() => ((window.brickworksState || {}).history || [0])[0]);
  const askLayout = async () => {
    await page.evaluate(() => { window.brickworksLayout = null; window.brickworksAskLayout = true; }).catch(() => {});
    return until(page, () => window.brickworksLayout || null, 15);
  };
  // The parts a press can find, each with its colour (Main._layout_for_page), read before Recolour a part puts
  // anything over the model: the colour painted is chosen from theirs, never one they all have. uxaudit14: the
  // phone painted red (swatch 4) and pressed the red roof's parts in turn, which red leaves as it was, and failed a
  // change it never made.
  const atStart = await askLayout();
  const t3 = Date.now();
  if (await press("first_recolour")) pressed("Recolour a part");
  await page.waitForTimeout(800);
  if (phone) {
    // The colours' sheet: a colour that is not the first part's own (it closes on the pick, the model in sight;
    // its Done, phone_sheet_colour_done, pressed only if it is still up).
    const swatches = await until(page, () => {
      const names = Object.keys(window.brickworksControls || {}).filter((k) => /^phone_swatch_\d+$/.test(k));
      return names.length ? names : null;
    }, 10) || [];
    const first = (atStart?.targets || [])[0];
    const codes = swatches.map((name) => Number(name.slice("phone_swatch_".length)));
    const pick = [4, ...codes].find((code) => codes.includes(code) && code !== first?.colour);
    r.steps.paint = { first: first ? { part: first.part, colour: first.colour } : null, swatch: pick ?? null };
    if (pick !== undefined && await press(`phone_swatch_${pick}`, 5)) pressed("a colour");
    if (await press("phone_sheet_colour_done", 3)) pressed("Done");
  }
  const layout = await askLayout();
  const hand = await page.evaluate(() => (window.brickworksState || {}).colour);
  const box = await page.evaluate(() => {
    const c = document.querySelector("canvas");
    const b = c ? c.getBoundingClientRect() : { left: 0, top: 0, width: innerWidth, height: innerHeight };
    return { x: b.left, y: b.top, w: b.width, h: b.height };
  });
  // Only the parts the colour in hand changes; the model's middle after them, as before.
  const targets = layout?.targets || [];
  const unlike = targets.filter((t) => typeof t.colour !== "number" || t.colour !== hand);
  r.steps.paint = { ...(r.steps.paint || {}), hand, targets: targets.length, unlike: unlike.length };
  const spots = unlike.map((t) => ({ x: t.x, y: t.y }));
  for (const [fx, fy] of [[0.5, 0.5], [0.55, 0.45], [0.45, 0.55], [0.5, 0.4]]) spots.push({ x: box.x + box.w * fx, y: box.y + box.h * fy });
  let changed = false;
  for (const at of spots.slice(0, 8)) {
    if (phone) await page.touchscreen.tap(at.x, at.y);
    else await page.mouse.click(at.x, at.y);
    pressed("a part of the model");
    await page.waitForTimeout(1200);
    if (((await page.evaluate(() => (window.brickworksState || {}).history || [0]))[0]) > history0) {
      changed = true;
      break;
    }
  }
  r.steps.change = { changed, s: seconds(Date.now() - t3), presses: r.presses.length - r.presses_to_copy };
  await shot(page, "changed");
  check(`5. one part changed (${r.steps.change.presses} presses, ${r.steps.change.s} s)`, changed);

  // 6. Kept: by the studio at the pause (a person stops and looks), else by Save.
  const writes0 = await page.evaluate(() => JSON.parse(localStorage.getItem("rf.writes") || "[]").length);
  const t4 = Date.now();
  const keptBy = await until(page, (k) => {
    const all = JSON.parse(localStorage.getItem("rf.writes") || "[]");
    return all.slice(k).find((p) => /\/models\//.test(p)) || null;
  }, 25, writes0);
  let kept = Boolean(keptBy);
  r.steps.keep = { by: kept ? "the studio, at the pause" : "", s: seconds(Date.now() - t4) };
  if (!kept) {
    if (phone) {
      if (await press("phone_more")) pressed("More");
      if (await press("phone_quick_save")) pressed("Save");
    } else if (await press("save")) {
      pressed("Save");
    }
    kept = Boolean(await until(page, (k) => JSON.parse(localStorage.getItem("rf.writes") || "[]").slice(k)
      .find((p) => /\/models\//.test(p)) || null, 30, writes0));
    r.steps.keep = { by: kept ? "the person's Save" : "nothing", s: seconds(Date.now() - t4) };
  }
  const keptSaid = await page.evaluate(() => ({ said: (window.brickworksState || {}).said || "", title: (window.brickworksShare || {}).title }));
  r.steps.keep.said = keptSaid.said;
  await shot(page, "kept");
  console.log(`  --    kept by ${r.steps.keep.by}: "${keptSaid.said}"`);
  check(`6. the changed copy kept (${r.steps.keep.by}, ${r.steps.keep.s} s)`, kept);
  judge("6. ...by the studio, with no press", r.steps.keep.by === "the studio, at the pause");

  // 6. ...and the second turn invited (uxaudit11's eleventh, loopfixA): the copy's bar says it is their version of
  // the model, with one primary, Send it back. Before, the bar went at the first change and nothing asked.
  const offered = await until(page, () => {
    const a = (window.brickworksShare || {}).acts || {};
    return a.mode === "back" && a.in_sight ? a : null;
  }, 20);
  r.steps.back_offer = offered ? { words: offered.words, button: offered.button, where: offered.where } : null;
  await shot(page, offered ? "send-it-back" : "no-send-it-back");
  judge(`6. ...and the copy's bar says "${offered?.words || "nothing"}" with ${offered?.button || "no button"}`,
    Boolean(offered) && /your version of/i.test(offered.words) && offered.button === "Send it back");

  // 7. Shared: their own link, by Send it back where the bar offers it (one press: the link made and sent), else
  // by Share.
  const t5 = Date.now();
  const before7 = r.presses.length;
  const byBack = Boolean(offered) && Boolean(await press("first_back"));
  if (byBack) pressed("Send it back");
  else if (await press(phone ? "phone_share" : "tool_share")) pressed("Share");
  const panel = await until(page, (orig) => {
    const p = (window.brickworksShare || {}).panel || {};
    return p.state === "published" && /\/m\/[A-Za-z0-9]{10}/.test(String(p.url || "")) && p.id !== orig ? p : null;
  }, 90, id);
  r.steps.share = { url: panel?.url || "", id: panel?.id || "", s: seconds(Date.now() - t5), presses: r.presses.length - before7,
    remixed_from: panel?.remixed_from || "" };
  await page.waitForTimeout(1500);
  await shot(page, "shared");
  check(`7. their own link in ${r.steps.share.presses} press (${panel?.url || "none"}, ${r.steps.share.s} s)`, Boolean(panel));
  if (panel) {
    const theirs = await fetch(`${site}/m/${panel.id}?fresh=${Date.now()}`, { headers }).then((x) => x.text()).catch(() => "");
    const from = (/<p class="from">([\s\S]*?)<\/p>/.exec(theirs) || [])[1] || "";
    r.steps.share.credit = from.replace(/<[^>]+>/g, "").trim();
    r.steps.share.credit_links = /href="[^"]*\/m\/[A-Za-z0-9]{10}"/.test(from) ? (/href="([^"]*\/m\/[A-Za-z0-9]{10})"/.exec(from) || [])[1] : "";
    console.log(`  --    their page's credit: "${r.steps.share.credit}" (${r.steps.share.credit_links || "no link"})`);
    // A link made with no account names nobody; and a page never shows another's unlisted link (a remix listed
    // in the gallery would publish it): the credit says it came from a model shared by link (directory_model).
    check(`7. their page credits the original, naming nobody ("${r.steps.share.credit}")`, Boolean(from) && !/, by /.test(r.steps.share.credit));
    check(`7. ...and publishes no unlisted link of another's (${r.steps.share.credit_links || "none"})`, !r.steps.share.credit_links);
    check(`7. their link is their own model, not the stranger's (${panel.id} from ${panel.remixed_from})`,
      panel.id !== id && panel.remixed_from === id);
    // Sent in the same press: the phone's own share sheet with their link, or at a desk their link copied; the
    // bar then says the link, with Send (or Copy link) to send it again.
    if (byBack) {
      const sentNow = await until(page, () => {
        const a = (window.brickworksShare || {}).acts || {};
        if (a.back !== "made") return null;
        return { shared: JSON.parse(localStorage.getItem("rf.shared") || "[]").map((s) => s.url),
          copied: JSON.parse(localStorage.getItem("rf.copied") || "[]"), words: a.words, button: a.button, link: a.link };
      }, 30);
      r.steps.share.sent = sentNow;
      await shot(page, "sent-back");
      const by = phone ? sentNow?.shared || [] : sentNow?.copied || [];
      check(`7. ...sent in that press: ${phone ? "the phone's share sheet" : "copied"} with their link (${by.join(", ") || "nothing"}); `
        + `the bar says "${sentNow?.words}" with ${sentNow?.button}`, by.includes(panel.url) && sentNow.link === panel.url);
    }
    // Their own page tells them it is theirs (uxaudit11 #6): Yours, Open in the studio and Share it, never Make
    // your own version of their own model.
    const look = await context.newPage();
    await look.goto(`${site}/m/${panel.id}`, { waitUntil: "load", timeout: 120000 }).catch(() => {});
    await look.waitForTimeout(2500);
    const own = await look.evaluate(() => ({ yours: document.querySelector(".model-page .yours")?.dataset.yours || "",
      line: document.querySelector(".model-page .yours")?.textContent.trim().replace(/\s+/g, " ") || "",
      acts: [...document.querySelectorAll(".model-page .actions a, .model-page .actions button")]
        .filter((el) => el.getBoundingClientRect().width > 0).map((el) => el.textContent.trim().replace(/\s+/g, " ")) })).catch(() => ({}));
    r.steps.share.own_page = own;
    await shot(look, "their-page");
    await look.close();
    check(`7. their page tells them it is theirs ("${own.line}": ${(own.acts || []).join(" · ")})`, own.yours === "made"
      && (own.acts || [])[0] === "Open in the studio" && !(own.acts || []).some((a) => /make your own version/i.test(a)));
    // Their link named as theirs: its preview's title is not the original's.
    const unfurled = await fetch(`${site}/m/${panel.id}`, { headers: { ...headers, "user-agent": AGENTS.slack } }).then((x) => x.text()).catch(() => "");
    judge(`7. their link's preview is called theirs ("${meta(unfurled, "og:title")}", the original's "${card.title}")`,
      Boolean(meta(unfurled, "og:title")) && meta(unfurled, "og:title") !== card.title);
  }
  r.presses_total = r.presses.length;
  r.s_total = seconds(Date.now() - t0);
  judge(`7. ${r.presses.length} presses from the chat to their own link (at most 7): ${r.presses.join(" > ")}`, r.presses.length <= 7);

  // 7b. The ask for the account where their link is made (growthA, uxaudit14 #1): beside Send, "Email me when
  // someone opens it". Before, they sent a version back and were never told it was opened. With --ask, pressed and
  // answered as a person answers it, then a second browser opens their link (7c).
  if (panel && byBack) {
    const offeredAsk = await until(page, () => ((window.brickworksShare || {}).acts || {}).watch === true, 10);
    judge(`7b. their link made, the bar offers "Email me when someone opens it" beside ${r.steps.share.sent?.button || "Send"}`,
      Boolean(offeredAsk));
    if (offeredAsk && ask && !before) await askForMail({ page, press, shot, panel, phone, browser, r });
  }

  // 8. Counted: the beacons, the last as the tab is left.
  await page.evaluate(() => dispatchEvent(new Event("pagehide"))).catch(() => {});
  await page.waitForTimeout(2500);
  const told = await page.evaluate(() => JSON.parse(localStorage.getItem("rf.beacons") || "[]")).catch(() => []);
  for (const body of told) {
    try { beacons.push(JSON.parse(body)); } catch { beacons.push({ unread: String(body).slice(0, 80) }); }
  }
  const events = [];
  for (const b of beacons) for (const e of b.e || []) events.push(`${e[0]}:${e[1]}:${e[2]}`);
  const landing = beacons.find((b) => b.about?.landing)?.about || {};
  r.events = [...new Set(events)];
  r.landing = { landing: landing.landing, channel: landing.channel, source: landing.source };
  r.errors = errors.slice(0, 5);
  console.log(`  --    ${beacons.length} beacons (${told.length} kept in the page, ${sent.read} reached its network); landing ${JSON.stringify(r.landing)}; events: ${r.events.filter((e) => !/:load:|:frame|:control/.test(e)).join(", ")}`);
  const has = (name) => r.events.includes(name);
  const wanted = ["site:view:/m/:id", "site:act:model.make_own", "studio:act:studio.copy_opened", "studio:act:studio.copy_changed",
    "studio:act:studio.copy_kept", "studio:act:studio.copy_shared"];
  for (const name of wanted) judge(`8. counted: ${name}`, has(name));

  // 9. They come back (--back): the link again, then the studio's own address, in the same browser.
  if (back) {
    const again = await context.newPage();
    await again.goto(link, { waitUntil: "domcontentloaded", timeout: 120000, referer: "https://discord.com/" });
    // A day on, as uxaudit11 walked it: this browser's mark of their copy aged a day (the studio knew a copy for
    // 30 minutes, and past that the link made a second, unchanged one and put it first), then the page again.
    await again.evaluate(() => {
      const kept = JSON.parse(localStorage.getItem("brickworks.copied") || "{}");
      for (const person of Object.values(kept)) for (const one of Object.values(person || {})) if (Array.isArray(one)) one[1] -= 86400;
      localStorage.setItem("brickworks.copied", JSON.stringify(kept));
    }).catch(() => {});
    await again.reload({ waitUntil: "domcontentloaded", timeout: 120000 }).catch(() => {});
    await again.waitForLoadState("networkidle", { timeout: 20000 }).catch(() => {});
    await again.waitForTimeout(3000);
    const acts = await again.evaluate(() => [...document.querySelectorAll(".model-page .actions a, .model-page .actions button")]
      .filter((el) => el.getBoundingClientRect().width > 0).map((el) => el.textContent.trim().replace(/\s+/g, " "))).catch(() => []);
    const yoursLine = await again.evaluate(() => document.querySelector(".model-page .yours")?.textContent.trim().replace(/\s+/g, " ") || "").catch(() => "");
    r.steps.back = { acts, line: yoursLine };
    await shot(again, "back-by-link");
    check(`9. back by the link, its page offers their version (${acts.join(" · ") || "no acts"}; "${yoursLine}")`,
      acts.some((a) => /\byour version\b/i.test(a)));
    // Pressed: their version, the one they changed, never a fresh copy over it.
    const yellow = again.locator(".model-page .actions a.cta:not(.ghost):not(.small)").first();
    if (phone) await yellow.tap().catch(() => {});
    else await yellow.click().catch(() => {});
    await again.waitForURL(/\/app\?/, { timeout: 60000 }).catch(() => {});
    // Read once their copy is open: the copy is known (copied.made) a moment before its file has opened in place
    // of the working model the studio brought back, so the title is waited for too (60 s more), and read as is then.
    const seen = () => {
      const s = window.brickworksShare || {};
      return s.copied && s.copied.made && (window.brickworksState || {}).bricks > 0 ? { made: s.copied.made, title: s.title,
        said: (window.brickworksState || {}).said || "" } : null;
    };
    let reopened = await until(again, seen, 300);
    if (reopened) {
      await until(again, () => { const s = window.brickworksShare || {}; return Boolean(s.title) && s.title === s.copied?.made; }, 60);
      reopened = (await again.evaluate(seen).catch(() => null)) || reopened;
    }
    r.steps.back.opened = reopened;
    // And still theirs a few seconds on: an open of the link's own model begun at start once landed over their
    // version just after it opened, so the plate and the tab ended on the original.
    await again.waitForTimeout(6000);
    const after = await again.evaluate(() => ({ title: (window.brickworksShare || {}).title,
      said: (window.brickworksState || {}).said || "" })).catch(() => ({}));
    r.steps.back.after = after;
    await shot(again, "back-their-version");
    check(`9. ...pressed, it opens their version, not a second copy ("${reopened?.title}", made "${reopened?.made}": "${reopened?.said}"), `
      + `still theirs 6 s on ("${after.title}": "${after.said}")`,
      Boolean(reopened) && reopened.made === r.steps.copy_name && reopened.title === r.steps.copy_name && after.title === r.steps.copy_name);
    await again.goto(`${site}/app?start`, { waitUntil: "domcontentloaded", timeout: 180000 });
    const tile = await until(again, () => (window.brickworksControls || {}).start_continue_0 || null, 300);
    await again.waitForTimeout(4000);
    const words = tile ? ((await askApp(again, "Words", { seconds: 8, tellings: 10 }).catch(() => null)) || []) : [];
    const failedRows = words.filter((w) => /could not be reached/i.test(String(w)));
    // Signed out it shows what this browser has (loopfixC): the link they sent back, with its views and remixes,
    // under What came back, and the week's quick build where there is one; and their version by its own name,
    // the comma its file's name drops ("My first house my version") kept.
    const named = await again.evaluate(() => Object.keys(window.brickworksControls || {})).catch(() => []);
    const linkRows = words.filter((w) => /^(Shared from this browser|You made your version of it)\b/.test(String(w)));
    r.steps.back.welcome = { tile: Boolean(tile), failed: failedRows, links: linkRows,
      prompt: named.includes("start_prompt"), named: words.includes(r.steps.copy_name) };
    await shot(again, "back-welcome");
    check(`9. ...Welcome back lists their version (${tile ? "its Continue tile" : "no Continue tile"})`, Boolean(tile));
    check(`9. ...and says nothing failed, signed out (${failedRows.length} rows: ${failedRows.join(" | ") || "none"})`,
      Boolean(tile) && failedRows.length === 0);
    check(`9. ...by its own name, "${r.steps.copy_name}"`, Boolean(r.steps.copy_name) && words.includes(r.steps.copy_name));
    check(`9. ...What came back lists this browser's links (${linkRows.join(" | ") || "none"})`,
      linkRows.length > 0 && named.includes("start_link_0"));
    // And no storage paragraph over the model on the return (uxaudit11 #10): seven lines and three buttons over
    // half a phone, said before the account had answered, to somebody with no account.
    const kept = await again.evaluate(() => ((window.brickworksState || {}).storage) || {}).catch(() => ({}));
    r.steps.back.storage = { warning: kept.warning || "", strip: kept.strip || 0 };
    check(`9. ...no storage paragraph over the model ("${String(kept.warning || "").slice(0, 60)}"; the strip ${Math.round((kept.strip || 0) * 100)}% of the screen)`,
      !kept.warning && Number(kept.strip || 0) <= 0.15);
    await again.close().catch(() => {});
  }
  await context.close().catch(() => {});
}

// A table the relay holds (--hold=...): its rows, or null where it holds none by that name.
const held = (table) => fetch(`${site}/__held/${table}`).then((x) => (x.ok ? x.json() : null)).catch(() => null);

// --ask (growthA, uxaudit14 #1): "Email me when someone opens it" pressed on the copy's bar: Share on their link
// with its line and email field; the address typed and Email me; the door up on the code, its address already sent
// (the code minted as every flow's, sent nowhere: session.mjs mintCode); the age question answered; the line then
// says the mail is on, at that address. Read from the relay's held tables: the link claimed by the new account
// (unlisted_links.claimed_by) and its mail on for it (link_watch). 7c: a second browser, a stranger's, opens their
// link: the relay's link_mail records one mail; a third opens it: still one (at most one a link a day).
async function askForMail({ page, press, shot, panel, phone, browser, r }) {
  const step = r.steps.ask = { link: panel.id };
  try {
    await press("first_back_watch");
    const line = await until(page, () => {
      const p = (window.brickworksShare || {}).panel || {};
      return p.open && p.watch?.state === "ask" && (window.brickworksControls || {}).share_watch_email ? p.watch : null;
    }, 30);
    await shot(page, "ask-line");
    if (!check(`7b. pressed, Share opens on their link with "${line?.said || "no line"}" and an email field`,
      line?.said === "Email me when someone opens it or makes their own version")) return;
    const address = ask === true ? await ownAccount() : ask;
    asked.add(address);
    step.address = address;
    await press("share_watch_email");
    await page.keyboard.type(address, { delay: 10 });
    await press("share_watch_go");
    const door = await until(page, () => {
      const c = window.brickworksControls || {};
      return c.signin_code && !c.signin_send ? Object.keys(c) : null;
    }, 120);
    await shot(page, "ask-door");
    if (!check(`7b. Email me: the door up on the code, the address already sent (${door ? "the code's boxes" : "no code asked"})`,
      Boolean(door))) return;
    const code = await mintCode(address);
    await press("signin_code");
    await page.keyboard.type(code, { delay: 30 });
    // A new account is asked its age once (account_flow): answered 13 or over, as a person answers it.
    const age = await until(page, () => {
      const c = window.brickworksControls || {};
      const p = (window.brickworksShare || {}).panel || {};
      return c.age_go ? "age" : p.watch?.state === "on" ? "on" : null;
    }, 60);
    if (age === "age") {
      await page.waitForTimeout(1500);
      await press("age_month_3", 10);
      await press("age_year", 10);
      await page.keyboard.type(String(new Date().getUTCFullYear() - 30));
      await page.waitForTimeout(1500);
      await press("age_go", 10);
    }
    const on = await until(page, () => {
      const w = ((window.brickworksShare || {}).panel || {}).watch || {};
      return w.state === "on" ? w : null;
    }, 120);
    step.said = on?.said || "";
    await shot(page, "ask-on");
    check(`7b. signed in by the code, the line says it is on: "${on?.said || "not on"}"`,
      Boolean(on) && on.address === address && on.said.includes(address));
    const claimed = ((await held("unlisted_links")) || []).find((row) => row.model === panel.id);
    const watch = ((await held("link_watch")) || []).find((row) => row.model === panel.id);
    step.claimed_by = claimed?.claimed_by || "";
    step.watch = watch || null;
    check(`7b. their link is claimed by the new account (unlisted_links.claimed_by ${claimed?.claimed_by || "none"})`,
      Boolean(claimed?.claimed_by));
    check(`7b. ...and its mail is on for that account (link_watch ${JSON.stringify(watch || null).slice(0, 200)})`,
      Boolean(watch) && watch.account === claimed?.claimed_by && !watch.off_at);
    // 7c. A second browser, somebody else's, opens their link: one mail, to the address that asked.
    // Each from a network of its own (x-real-ip, a documentation address): a context of this browser has the asker's
    // own user agent, and the relay passes on no address, so without one it is the asker's look at their own page
    // (api/_link_watch.js askerKey), which is never mailed to them. A deployment writes the header itself.
    // And a browser of its own, a person's: its user agent is the asker's with a mark of its own. Chromium here says
    // HeadlessChrome, which the API counts as no person (api/_directory.js looksLikePerson: "headless"), so no view
    // of a desk run was ever counted and nothing was mailed; a person's Chrome says Chrome.
    const agent = String(await page.evaluate(() => navigator.userAgent).catch(() => "")).replace("HeadlessChrome/", "Chrome/");
    const opened = async (n) => {
      const other = await browser.newContext({ viewport: phone ? { width: 390, height: 844 } : { width: 1440, height: 900 },
        extraHTTPHeaders: { ...headers, "x-real-ip": `198.51.100.${20 + n}` },
        ...(agent ? { userAgent: `${agent} Friend/${n}` } : {}),
        ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
      const look = await other.newPage();
      await look.goto(`${site}/m/${panel.id}`, { waitUntil: "load", timeout: 120000 }).catch(() => {});
      await look.waitForTimeout(6000);
      await shot(look, `ask-opened-${n}`);
      await other.close().catch(() => {});
    };
    const mails = async () => ((await held("link_mail")) || []).filter((row) => row.model === panel.id);
    await opened(1);
    let sent = [];
    for (let k = 0; k < 20 && sent.length === 0; k++) {
      sent = await mails();
      if (sent.length === 0) await page.waitForTimeout(3000);
    }
    step.mails = sent;
    check(`7c. a second browser opens their link: the mail recorded once (${sent.length}: `
      + `${sent.map((m) => `${m.kind} ${m.state} "${m.subject || ""}"`).join("; ") || "none"})`, sent.length === 1);
    await opened(2);
    // The third open is counted (another network) and waits for the day's summary: still one mail.
    let after = null;
    for (let k = 0; k < 10 && !after?.waiting; k++) {
      after = ((await held("link_watch")) || []).find((row) => row.model === panel.id) || null;
      if (!after?.waiting) await page.waitForTimeout(2000);
    }
    const again = await mails();
    step.after = after;
    check(`7c. ...a third opens it: still one mail (${again.length}), at most one a link a day; it waits for the `
      + `day's summary (waiting ${after?.waiting})`, again.length === 1 && after?.waiting === true);
  } catch (trouble) {
    check(`7b. the ask went on to its end (${String(trouble?.message || trouble).slice(0, 200)})`, false);
  }
}

// The asks' accounts erased as Delete account erases one (api/_erase.js: their models' files, then the account and
// every row that names it): the link adopted into it with them.
async function eraseAsked() {
  const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
  const secret = String(process.env.SUPABASE_SECRET_KEY || "");
  const h = { apikey: secret, authorization: `Bearer ${secret}` };
  for (const email of asked) {
    try {
      const found = await fetch(`${base}/auth/v1/admin/users?page=1&per_page=50&filter=${encodeURIComponent(email)}`, { headers: h })
        .then((x) => x.json()).catch(() => ({}));
      const user = (found.users || []).find((u) => String(u.email || "").toLowerCase() === email.toLowerCase());
      if (user) {
        const { erase } = await import("../../api/_erase.js");
        await erase(user.id);
      }
      const left = await fetch(`${base}/auth/v1/admin/users?page=1&per_page=50&filter=${encodeURIComponent(email)}`, { headers: h })
        .then((x) => x.json()).then((b) => (b.users || []).some((u) => String(u.email || "").toLowerCase() === email.toLowerCase()))
        .catch(() => true);
      check(`the ask's throwaway erased with its models (${email})`, !left);
    } catch (trouble) {
      check(`the ask's throwaway erased (${String(trouble?.message || trouble).slice(0, 160)}; ${email})`, false);
    }
  }
  if (asked.size) await endOwnAccount().catch(() => {});
}

try {
  for (const side of SIDES) {
    try {
      await recipient(side);
    } catch (e) {
      check(`${side}: ${String(e).split("\n")[0]}`, false);
    }
  }
} finally {
  await eraseAsked();
  await desk?.close().catch(() => {});
  await webkit?.close().catch(() => {});
  if (tls) {
    tls.server.close();
    rmSync(tls.dir, { recursive: true, force: true });
  }
}
results.load = `${loadavg()[0].toFixed(0)} on ${cpus().length} cores`;
writeFileSync(path.join(out, "results.json"), `${JSON.stringify(results, null, 1)}\n`);
for (const [side, r] of Object.entries(results.sides)) {
  console.log(`${side}: ${r.presses_to_copy} presses to the copy, ${r.presses_total} to their own link; page ${r.steps.page?.picture_ms} ms, `
    + `copy ${r.steps.copy_s} s, ready ${r.steps.ready_s} s, picture kept ${!r.steps.page?.kept?.shell}, change ${r.steps.change?.s} s, kept ${r.steps.keep?.by} ${r.steps.keep?.s} s, share ${r.steps.share?.s} s`);
}
console.log(failed ? `${failed} FAILED` : "recipient_flow: from the chat to their own link");
process.exit(failed ? 1 : 0);
