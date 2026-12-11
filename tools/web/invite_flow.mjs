// A Build together link's own page (invitepage, 2026-12-09; web/together.html,
// api/together.js op=invite, docs/TOGETHER.md "The link's page"): what a
// friend sent the link meets, signed out, and the way from it into the build.
//
//   set -a; . ./.env; set +a
//   node tools/web/relay_server.mjs 15571 --static=build/web \
//     --hold=together_sessions,together_ops,together_people,together_snapshot_parts &
//   node tools/web/invite_flow.mjs --url=http://127.0.0.1:15571 --out=DIR
//   BW_BYPASS=… node tools/web/invite_flow.mjs --url=<a preview> --out=DIR
//   ... --studio=no    the page alone (a relay with no --static: no web export)
//
// Throwaway accounts at Resend's test addresses, deleted at the end:
//
//   1. Ann (13 or over, with a profile) starts a session on the lighthouse
//      (models/lighthouse.ldr), as the studio sends one (op=start): its link
//      is the page's, /together/<secret>, never the studio's.
//   2. Signed out, at 390 x 844 and 1280 x 800, dark and light: the page names
//      the build, Ann and its part count, and offers Join the build, which
//      opens the studio on the session in the page's language; the model is
//      drawn in 3D; the act is said (together.invite_open). On a deployment
//      the page's own answer is no-store, noindex and no-referrer.
//   3. (--studio) Join the build pressed: the session's tab asks a name, and
//      B, who has an account, presses Sign in instead; the studio's way in
//      says "Sign in to join Ann’s build of “Lighthouse …”" with what joining
//      does under it; the code typed; then B is in Ann's session with every
//      part of hers.
//   4. Ann takes B out: the page, B signed in now, says the link no longer
//      lets them in and offers no Join; the session refuses B (403).
//   3g. (--studio) Strangers with no account (togetherguest), at 1280 and at
//      390: the link, Join the build, a name typed in the session's tab, a
//      part put down by hand, and Ann's own studio has it named as theirs;
//      timed (the bar: 20 s). Ann takes Robin out in one press and takes
//      Robin's part away; Robin is refused coming back by the same link;
//      Ann turns the link off (a stranger refused, the page told) and on.
//   3m. (--studio) A guest signs in mid-session (reds10): Kit joins with a
//      name, puts a part down, presses Sign in to chat under the chat's
//      note, types the code, and is in with the account without joining
//      again (the model and the session kept), chat open; Kit's line reaches
//      Ann, and Kit's part as a guest is still named Kit's.
//   5. One under 13 starts a session: the page never shows their name, only
//      "A builder", and the API says none.
//   6. A link nobody made, and Ann's session once she ends it: each says so,
//      with no Join.
//
// Pictures in --out. Exit 1 on any failure.
import { askApp, caughtUp, clickStill, launch } from "./browser.mjs";
import { answerAge, deleteAccount, mintCode, mintSession, STORAGE_KEY } from "./session.mjs";
import { mkdirSync, readFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
import { cpus, loadavg } from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "../..");
const site = String(args.url || "http://127.0.0.1:15571").replace(/\/+$/, "").replace(/\/app$/, "");
const out = path.resolve(String(args.out || "shots/invite"));
mkdirSync(out, { recursive: true });
const bypass = args.bypass || process.env.BW_BYPASS || "";
const headers = bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};
const withStudio = String(args.studio || "yes") !== "no";
const deployed = !/^https?:\/\/(127\.0\.0\.1|localhost)(:\d+)?$/.test(site);
const rand = randomBytes(4).toString("hex");
const emails = {
  ann: `delivered+bw-invite-ann-${rand}@resend.dev`,
  guest: `delivered+bw-invite-guest-${rand}@resend.dev`,
  kid: `delivered+bw-invite-kid-${rand}@resend.dev`,
  kit: `delivered+bw-invite-kit-${rand}@resend.dev`,
};
// Plain names, as a person's pictures would have them (the docs' picture is
// this flow's): a profile's name and a session's title need not be unique.
const ANN = "Ann";
// What B, with no profile, types when the session asks what the others
// should call them (uxaudit7): never anything of B's address.
const GUEST = "Robin Vale";

let failed = 0;
const check = (what, ok, more = "") => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}${more ? `  (${more})` : ""}`);
  if (!ok) failed += 1;
  return ok;
};
const wait = (ms) => new Promise((done) => setTimeout(done, ms));
async function until(test, what, seconds = 120) {
  const end = Date.now() + seconds * 1000;
  for (;;) {
    const value = await test().catch(() => null);
    if (value) return value;
    if (Date.now() > end) throw new Error(`${what}: not within ${seconds} s`);
    await wait(300);
  }
}
const shot = (page, name) => page.screenshot({ path: path.join(out, name), timeout: 90000 })
  .catch((trouble) => console.log(`  --    no picture ${name}: ${String(trouble).split("\n")[0]}`));

async function api(op, body, token = "") {
  const answer = await fetch(`${site}/api/together?op=${op}`, { method: "POST",
    headers: { ...headers, "content-type": "application/json", ...(token ? { authorization: `Bearer ${token}` } : {}) },
    body: JSON.stringify(body) });
  const text = await answer.text();
  let value = null;
  try { value = JSON.parse(text); } catch { value = { raw: text.slice(0, 200) }; }
  return { status: answer.status, value };
}

// The lighthouse as the studio sends a session's model: its file, and each
// part [uid, part, colour, 12 numbers, group, unit, step] in the app's space,
// LDraw's turned over (LdrModel.FLIP: x, -y, -z), in LDU.
function lighthouse() {
  const text = readFileSync(path.join(root, "models/lighthouse.ldr"), "utf8");
  const bricks = [];
  for (const line of text.split(/\r?\n/)) {
    const f = line.trim().split(/\s+/);
    if (f[0] !== "1" || f.length < 15 || !/\.dat$/i.test(f[14])) continue;
    const [c, x, y, z, a, b, cc, d, e, ff, g, h, i] = f.slice(1, 14).map(Number);
    // F M F, F = diag(1, -1, -1): its columns, then the origin turned over.
    const n12 = [a, -d, -g, -b, e, h, -cc, ff, i, x, -y, -z].map((n) => (Object.is(n, -0) ? 0 : n));
    // By the app's name for the part: the file's, without ".dat".
    bricks.push([`inv00001.${bricks.length + 1}`, f[14].toLowerCase().replace(/\.dat$/, ""), c, n12, "", "", 0]);
  }
  return { text, bricks };
}

const browser = await launch({ signedOut: true });
const people = {};
const opened = [];
async function invitePage(link, { width = 1280, height = 800, dark = true, context = null } = {}) {
  const phone = width < 600;
  const ctx = context || await browser.newContext({ viewport: { width, height }, isMobile: phone, hasTouch: phone,
    colorScheme: dark ? "dark" : "light", extraHTTPHeaders: headers });
  if (!context) opened.push(ctx);
  const page = await ctx.newPage();
  page.on("pageerror", (e) => console.log(`        [page error] ${String(e).slice(0, 160)}`));
  const answer = await page.goto(link, { waitUntil: "domcontentloaded", timeout: 120000 });
  const told = await until(() => page.evaluate(() => {
    const s = window.brickworksInvite;
    return s && s.state !== "loading" ? s : null;
  }), "the page told what the link opens", 60);
  return { page, ctx, told, answer };
}
const seen = (page) => page.evaluate(() => {
  const at = (id) => document.getElementById(id);
  const join = at("invite-join");
  const box = join && !join.hidden ? join.getBoundingClientRect() : null;
  return { title: at("invite-title")?.textContent || "", by: at("invite-by")?.textContent || "",
    parts: at("invite-facts")?.hidden ? "" : at("invite-parts")?.textContent || "",
    join: join && !join.hidden ? { words: join.textContent, href: join.getAttribute("href") || "",
      top: box.top, bottom: box.bottom } : null,
    other: at("invite-other")?.hidden ? "" : at("invite-other")?.textContent || "",
    said: at("invite-said")?.textContent || "", acts: Array.isArray(window.brickworksActs) ? window.brickworksActs : [],
    canvas: Boolean(document.querySelector("#invite-stage canvas")), height: innerHeight,
    wide: document.documentElement.scrollWidth > innerWidth + 1 };
});

try {
  console.log("1. Ann starts a session, as the studio does");
  people.ann = await mintSession(emails.ann);
  people.guest = await mintSession(emails.guest);
  people.kid = await mintSession(emails.kid, { age: false });
  await answerAge(people.kid.kept.user_id, emails.kid, false);
  const profile = await fetch(`${site}/api/people?op=profile`, { method: "POST",
    headers: { ...headers, "content-type": "application/json", authorization: `Bearer ${people.ann.access_token}` },
    body: JSON.stringify({ handle: `invite-${rand}`, name: ANN }) });
  check("Ann has a profile", profile.ok, String(profile.status));
  const model = lighthouse();
  const title = "Lighthouse";
  const started = await api("start", { title, snapshot: { text: model.text, lift: 0, bricks: model.bricks, meta: {} } },
    people.ann.access_token);
  const link = String(started.value?.link || "");
  const s = started.value?.s || "";
  check("the session's link is its own page, /together/<secret>, not the studio's",
    started.status === 200 && Boolean(s) && link.endsWith(`/together/${s}`), link.replace(s, "<secret>"));
  const answer = await api("invite", { s });
  check(`the page is told the title, Ann and ${model.bricks.length} parts, and nothing else`,
    answer.status === 200 && answer.value.title === title && answer.value.by === ANN
      && answer.value.parts === model.bricks.length && answer.value.you === ""
      && Object.keys(answer.value).every((key) => ["title", "parts", "by", "you", "off", "bricks", "meshes", "colours", "root"]
        .includes(key)) && answer.value.off === false
      && answer.value.bricks.every((brick) => brick.length === 3),
    `${answer.status} ${Object.keys(answer.value || {}).join(",")}`);
  const page = `${site}/together/${s}`;

  // 3g. Strangers with no account (togetherguest, beatall #9): at 1280 and at
  // 390 each opens the link, presses Join the build, types a name in the
  // session's tab and puts a part down by hand, and Ann's own studio, open
  // on the session, has it named as theirs. Timed from the link opened to
  // Ann's studio having the part (the bar: 20 s), and from the name asked
  // (what the person does, the studio's start apart). Then Ann takes Robin
  // out and takes Robin's part away, Robin is refused coming back by the
  // same link, and Ann turns the link off and on.
  async function strangers() {
    console.log("\n3g. strangers join with just a name, and put a part in Ann's model");
    const host = await browser.newContext({ viewport: { width: 1280, height: 800 }, colorScheme: "dark",
      extraHTTPHeaders: headers });
    opened.push(host);
    await host.addInitScript(([name, value]) => {
      try { localStorage.setItem(name, value); } catch {}
    }, [STORAGE_KEY, JSON.stringify(people.ann.kept)]);
    const ann = await host.newPage();
    ann.on("pageerror", (e) => console.log(`        [Ann's page error] ${String(e).slice(0, 160)}`));
    await ann.goto(`${site}/app?together=${s}`, { waitUntil: "domcontentloaded", timeout: 180000 });
    const annIn = await until(async () => {
      const asked = (await ann.evaluate(() => window.brickworksControls || {})).replace_discard;
      if (asked) await ann.mouse.click(asked.x, asked.y);
      return ann.evaluate(() => {
        const t = window.brickworksTogether || {};
        return t.live && t.owner ? t : null;
      });
    }, "Ann back in her session", 400).catch(() => null);
    check("Ann's own studio is in her session, as its owner", Boolean(annIn));
    const annNow = () => ann.evaluate(() => window.brickworksTogether || {});
    const tabs = {};
    for (const [width, height, name] of [[1280, 800, "Robin"], [390, 844, "Sam"]]) {
      const phone = width < 600;
      const ctx = await browser.newContext({ viewport: { width, height }, isMobile: phone, hasTouch: phone,
        deviceScaleFactor: phone ? 3 : 1, colorScheme: "dark", extraHTTPHeaders: headers });
      opened.push(ctx);
      const tab = await ctx.newPage();
      tabs[name] = tab;
      tab.on("pageerror", (e) => console.log(`        [${name}'s page error] ${String(e).slice(0, 160)}`));
      const tap = (at) => (phone ? tab.touchscreen.tap(at.x, at.y) : tab.mouse.click(at.x, at.y));
      const st = () => tab.evaluate(() => window.brickworksState || {});
      const known = new Set(Object.keys((await annNow()).made_by || {}));
      const began = Date.now();
      await tab.goto(page, { waitUntil: "domcontentloaded", timeout: 120000 });
      const join = await until(async () => {
        const told = await tab.evaluate(() => (window.brickworksInvite || {}).state);
        return told === "invited" ? tab.locator("#invite-join").boundingBox() : null;
      }, "the invitation", 60);
      await tap({ x: join.x + join.width / 2, y: join.y + join.height / 2 });
      await until(() => tab.evaluate(() => /\/app\?together=/.test(location.href)), "the studio's address", 30);
      const field = await clickStill(tab, "together_name_field", { seconds: 300, optional: true, act: tap });
      const asked = Date.now();
      const door = await tab.evaluate(() => Boolean((window.brickworksControls || {}).signin_email));
      check(`${width}: signed out, the session's tab asks the name: no sign-in, no code`, Boolean(field) && !door);
      // What is drawn behind the question is the build they were asked to, or
      // nothing yet: never a model of the studio's own. A fresh browser opened
      // the first-visit Car (61 parts, "Opened Car") under "You are invited to
      // build House", so a stranger joining a house was shown a car (uxaudit8 #3).
      const behind = await tab.evaluate(() => ({ title: document.title, bricks: (window.brickworksState || {}).bricks || 0 }));
      check(`${width}: behind the name question, the invited build or nothing (${behind.bricks} parts, "${behind.title}")`,
        behind.bricks === 0 || /lighthouse/i.test(behind.title), JSON.stringify(behind));
      await tab.keyboard.type(name, { delay: 20 });
      // The question's picture, its time left out of the person's.
      const pictured = Date.now();
      await shot(tab, `3g_${width}_asked.png`);
      const shotMs = Date.now() - pictured;
      await clickStill(tab, "together_guest_join", { seconds: 30, act: tap });
      const inside = await until(async () => {
        // The model here was the guest's own, changed: kept or not is asked first.
        const kept = (await tab.evaluate(() => window.brickworksControls || {})).replace_discard;
        if (kept) await tap(kept);
        const t = await tab.evaluate(() => window.brickworksTogether || {});
        return t.live && t.guest && (await st()).awaited === 0 ? t : null;
      }, "in as a guest", 120).catch(() => null);
      check(`${width}: in as ${name}, a guest and not the owner, the chat a note ("${inside?.chat_words}")`,
        inside?.guest === name && inside.owner === false && /Chat opens once you sign in/.test(inside.chat_words || ""));
      // A part put down by hand: Parts, its search, 3001, the first tile, then the model.
      const before = (await st()).bricks || 0;
      if (phone) await clickStill(tab, "phone_parts", { seconds: 30, act: tap, optional: true });
      await clickStill(tab, "part search", { seconds: 60, act: tap });
      await tab.keyboard.type("3001", { delay: 30 });
      await until(async () => ((await st()).found || [])[0] === "3001", "3001 found", 30).catch(() => null);
      await clickStill(tab, "first part", { seconds: 30, act: tap });
      await until(async () => (await st()).held === "3001", "3001 in hand", 20).catch(() => null);
      const view = await tab.evaluate(() => (window.brickworksControls || {}).view || null);
      const mid = view ? { x: view.x, y: view.y } : { x: width / 2, y: height * 0.45 };
      let put = false;
      for (const [dx, dy] of [[0, 0], [0, -50], [-60, 30], [60, 30], [0, 90], [-90, -30], [90, -30]]) {
        if (!phone) {
          await tab.mouse.move(mid.x + dx, mid.y + dy, { steps: 3 });
          await wait(300);
        }
        await tap({ x: mid.x + dx, y: mid.y + dy });
        put = await until(async () => ((await st()).bricks || 0) > before, "the part down", 6).catch(() => false);
        if (put) break;
      }
      check(`${width}: ${name} put a part down by hand`, Boolean(put));
      const landed = await until(async () => {
        const fresh = Object.entries((await annNow()).made_by || {}).filter(([uid]) => !known.has(uid));
        return fresh.length ? fresh : null;
      }, "the part in Ann's studio", 60).catch(() => null);
      const total = (Date.now() - began - shotMs) / 1000;
      const own = (Date.now() - asked - shotMs) / 1000;
      check(`${width}: Ann's studio has it, named as ${name}'s ("${landed?.[0]?.[1]}")`, landed?.[0]?.[1] === `${name} (guest)`);
      // Judged on a box with a core for each thing that wants one: past that,
      // a software renderer's every frame waits its turn, and the time is the
      // box's, not the studio's (bench at load 50: 8-14 s; at 76: 26-35 s).
      const load = loadavg()[0];
      const timing = `the part in Ann's model ${own.toFixed(1)} s from the name asked (20 s at most); `
        + `${total.toFixed(1)} s from the link opened, the studio's start on this box's software renderer in it`
        + ` (load ${load.toFixed(0)} on ${cpus().length} cores)`;
      if (own <= 20 || load <= cpus().length * 2) check(`${width}: ${timing}`, own <= 20);
      else console.log(`  --    ${width}: ${timing}: not judged at this load`);
      console.log(`  --    ${JSON.stringify({ width, total: Number(total.toFixed(1)), own: Number(own.toFixed(1)),
        load: Number(load.toFixed(1)) })}`);
      await caughtUp(tab).catch(() => 0);
      await shot(tab, `3g_${width}_put.png`);
      if (!phone) {
        // Share, as a guest: the Share panel's one way on is "Sign in to
        // publish" (BUILD FIRST: an account is asked at publishing, never
        // before), and closing it leaves them building, still in the session.
        await clickStill(tab, "studio_share", { seconds: 30 });
        const asked = await until(async () => {
          const words = ((await askApp(tab, "Words")) || []).join("\n");
          return /Sign in to publish/.test(words) ? words : null;
        }, "Sign in to publish", 60).catch(() => null);
        check(`${width}: Share asks ${name} to sign in to publish`, Boolean(asked));
        await caughtUp(tab).catch(() => 0);
        await shot(tab, `3g_${width}_share_sign_in.png`);
        await tab.keyboard.press("Escape");
        const still = await until(() => tab.evaluate(() => ((window.brickworksTogether || {}).live ? true : null)),
          "still in", 30).catch(() => false);
        check(`${width}: closed, and ${name} builds on in the session`, still === true);
      }
    }
    // What Ann sees: the session's tab, each guest named so, with their parts.
    const rows = await until(async () => {
      const t = await annNow();
      const guests = (t.people || []).filter((one) => one.guest);
      return guests.length === 2 ? guests : null;
    }, "both guests in Ann's tab", 60).catch(() => []);
    check(`Ann's tab lists both, each a guest: ${(rows || []).map((one) => one.name).join(", ")}`,
      (rows || []).map((one) => one.name).sort().join() === "Robin,Sam");
    await caughtUp(ann).catch(() => 0);
    await shot(ann, "3g_ann_named.png");
    // Ann takes Robin out, in one press, then takes Robin's part away: the
    // session's tab first, on the right column's rail where the columns take
    // turns, as Ann reaches it.
    const others = ((await annNow()).people || []).filter((one) => !one.me);
    const at = others.findIndex((one) => one.name === "Robin");
    const bricksBefore = (await ann.evaluate(() => window.brickworksState || {})).bricks || 0;
    if (!(await ann.evaluate((n) => Boolean((window.brickworksControls || {})[n]), `together_remove_${at + 1}`))) {
      await clickStill(ann, "rail_right_together", { seconds: 30, optional: true });
    }
    await caughtUp(ann).catch(() => 0);
    await shot(ann, "3g_ann_tab.png");
    // Pressed again, as a person would, when the status line says it could
    // not be done: an account's write is refused while the sign-in's session
    // cannot be read (api/_auth.js, its 3 s), which a loaded box's relay meets.
    const robinTold = () => tabs.Robin.evaluate(() => {
      const t = window.brickworksTogether || {};
      return !t.live && t.ended ? t.ended : null;
    });
    let told = null;
    for (let tries = 0; tries < 3 && !told; tries += 1) {
      await clickStill(ann, `together_remove_${at + 1}`, { seconds: 60, optional: tries > 0 });
      told = await until(robinTold, "Robin told", 30).catch(() => null);
    }
    check(`one press takes Robin out, and Robin's studio is told: "${told}"`, /taken you out/i.test(String(told || "")));
    const offer = await clickStill(ann, "together_take_away", { seconds: 30, optional: true });
    check("...Robin's part stays, named as Robin's, until Ann takes it away, a press away", Boolean(offer));
    const gone = await until(async () => {
      const t = await annNow();
      const left = Object.values(t.made_by || {}).filter((who) => who === "Robin (guest)").length;
      const bricks = (await ann.evaluate(() => window.brickworksState || {})).bricks || 0;
      return left === 0 && bricks === bricksBefore - 1 ? true : null;
    }, "Robin's part gone", 30).catch(() => false);
    check("Take their parts away takes Robin's part out of Ann's model, and leaves Sam's", gone === true
      && Object.values((await annNow()).made_by || {}).includes("Sam (guest)"));
    await caughtUp(ann).catch(() => 0);
    await shot(ann, "3g_ann_removed.png");
    // Robin comes back by the same link: refused, the same device.
    const robin = tabs.Robin;
    await robin.goto(`${site}/app?together=${s}`, { waitUntil: "domcontentloaded", timeout: 120000 });
    await clickStill(robin, "together_name_field", { seconds: 300 });
    await robin.keyboard.type("Robin again", { delay: 20 });
    await clickStill(robin, "together_guest_join", { seconds: 30 });
    const refusedWords = await until(async () => {
      const words = ((await askApp(robin, "Words")) || []).join("\n");
      return /taken you out/i.test(words) ? words : null;
    }, "Robin refused", 60).catch(() => null);
    check("Robin, taken out, is refused coming back by the same link, in words",
      Boolean(refusedWords) && !(await robin.evaluate(() => (window.brickworksTogether || {}).live)));
    await caughtUp(robin).catch(() => 0);
    await shot(robin, "3g_robin_refused.png");
    // Ann turns the link off: nobody new; on again: in. Pressed again if it
    // said it could not (above).
    const turn = async (want) => {
      for (let tries = 0; tries < 3; tries += 1) {
        await clickStill(ann, "together_link_switch", { seconds: 30 });
        if (await until(async () => ((await annNow()).link_off === want ? true : null), "the link turned", 30)
          .catch(() => false)) return true;
      }
      return false;
    };
    const off = await turn(true);
    const shut = await fetch(`${site}/api/together?op=guest_join`, { method: "POST",
      headers: { ...headers, "content-type": "application/json" }, body: JSON.stringify({ s, name: "Lee" }) });
    const offPage = await api("invite", { s });
    check(`Ann turns the link off: a stranger is refused (${shut.status}), the link's page told`,
      off === true && shut.status === 403 && offPage.value?.off === true);
    await caughtUp(ann).catch(() => 0);
    await shot(ann, "3g_ann_link_off.png");
    await turn(false);
    const again = await fetch(`${site}/api/together?op=guest_join`, { method: "POST",
      headers: { ...headers, "content-type": "application/json" }, body: JSON.stringify({ s, name: "Lee" }) });
    check(`...and on again: a stranger is let in (${again.status})`, again.status === 200);
    await guestSignsIn(ann, annNow);
  }

  // 3m. A guest who signs in mid-session (reds10): Kit joins with a name and
  // puts a part down, then presses Sign in to chat under the chat's note; the
  // code typed, Kit is in with the account without joining again (the model,
  // Kit's part and the session all kept), chat open as the account answered
  // the age question, a line said reaching Ann, and Kit's part as a guest
  // still named as Kit's in Ann's studio.
  async function guestSignsIn(ann, annNow) {
    console.log("\n3m. a guest signs in mid-session and stays in, with the account");
    people.kit = await mintSession(emails.kit);
    const ctx = await browser.newContext({ viewport: { width: 1280, height: 800 }, colorScheme: "dark",
      extraHTTPHeaders: headers });
    opened.push(ctx);
    const kit = await ctx.newPage();
    kit.on("pageerror", (e) => console.log(`        [Kit's page error] ${String(e).slice(0, 160)}`));
    const kst = () => kit.evaluate(() => window.brickworksState || {});
    const kt = () => kit.evaluate(() => window.brickworksTogether || {});
    await kit.goto(`${site}/app?together=${s}`, { waitUntil: "domcontentloaded", timeout: 180000 });
    await clickStill(kit, "together_name_field", { seconds: 300 });
    await kit.keyboard.type("Kit", { delay: 20 });
    await clickStill(kit, "together_guest_join", { seconds: 30 });
    const asGuest = await until(async () => {
      const kept = (await kit.evaluate(() => window.brickworksControls || {})).replace_discard;
      if (kept) await kit.mouse.click(kept.x, kept.y);
      const t = await kt();
      return t.live && t.guest === "Kit" && (await kst()).awaited === 0 ? t : null;
    }, "Kit in as a guest", 120).catch(() => null);
    check(`3m: Kit in as a guest, chat a note ("${asGuest?.chat_words}")`, Boolean(asGuest)
      && /Chat opens once you sign in/.test(asGuest?.chat_words || ""));
    // A part down by hand, as a guest: Parts (where a guest lands at a desk
    // whose columns take turns), its search, 3001, the model.
    const before = (await kst()).bricks || 0;
    const known = new Set(Object.keys((await annNow()).made_by || {}));
    await clickStill(kit, "part search", { seconds: 60 });
    await kit.keyboard.type("3001", { delay: 30 });
    await until(async () => ((await kst()).found || [])[0] === "3001", "3001 found", 30).catch(() => null);
    await clickStill(kit, "first part", { seconds: 30 });
    await until(async () => (await kst()).held === "3001", "3001 in hand", 20).catch(() => null);
    const view = await kit.evaluate(() => (window.brickworksControls || {}).view || null);
    const mid = view ? { x: view.x, y: view.y } : { x: 640, y: 360 };
    let put = false;
    for (const [dx, dy] of [[0, 0], [0, -50], [-60, 30], [60, 30], [0, 90], [-90, -30], [90, -30]]) {
      await kit.mouse.move(mid.x + dx, mid.y + dy, { steps: 3 });
      await wait(300);
      await kit.mouse.click(mid.x + dx, mid.y + dy);
      put = await until(async () => ((await kst()).bricks || 0) > before, "the part down", 6).catch(() => false);
      if (put) break;
    }
    const landed = await until(async () => {
      const fresh = Object.entries((await annNow()).made_by || {}).filter(([uid]) => !known.has(uid));
      return fresh.length ? fresh : null;
    }, "Kit's part in Ann's studio", 60).catch(() => null);
    check(`3m: Kit put a part down as a guest, named so in Ann's studio ("${landed?.[0]?.[1]}")`,
      Boolean(put) && landed?.[0]?.[1] === "Kit (guest)");
    const kitPart = landed?.[0]?.[0] || "";
    await kit.keyboard.press("Escape");
    await caughtUp(kit).catch(() => 0);
    await shot(kit, "3m_guest.png");
    // The session's tab from the right rail, as Kit reaches it: Sign in to
    // chat under the chat's note; pressed, the door, in place, saying what
    // signing in keeps.
    const bricks = (await kst()).bricks || 0;
    if (!(await kit.evaluate(() => Boolean((window.brickworksControls || {}).together_chat_sign_in)))) {
      await clickStill(kit, "rail_right_together", { seconds: 30, optional: true });
    }
    const offered = await clickStill(kit, "together_chat_sign_in", { seconds: 60, optional: true, act: async () => {} });
    check("3m: the session's tab offers Kit Sign in to chat under the chat's note", Boolean(offered));
    await caughtUp(kit).catch(() => 0);
    await shot(kit, "3m_tab.png");
    await clickStill(kit, "together_chat_sign_in", { seconds: 60 });
    const door = await until(() => kit.evaluate(() => {
      const d = (window.brickworksAccount || {}).door || {};
      return d.title && (window.brickworksControls || {}).signin_email ? d : null;
    }), "the way in", 120).catch(() => ({}));
    check(`3m: the door says "${door.title}": "${door.line}"`, door.title === "Sign in to chat"
      && /stay in this build/.test(door.line || ""));
    await caughtUp(kit).catch(() => 0);
    await shot(kit, "3m_door.png");
    await clickStill(kit, "signin_email", { seconds: 60 });
    await kit.keyboard.type(emails.kit, { delay: 10 });
    await wait(1500);
    await clickStill(kit, "signin_send", { seconds: 60 });
    await until(() => kit.evaluate(() => Boolean((window.brickworksControls || {}).signin_code)), "the code boxes", 180);
    const code = await mintCode(emails.kit);
    await clickStill(kit, "signin_code", { seconds: 60 });
    await kit.keyboard.type(code, { delay: 30 });
    const signedAt = Date.now();
    const member = await until(async () => {
      const t = await kt();
      return t.live && !t.guest && t.was_guest === "Kit" && t.chat_words === "" ? t : null;
    }, "Kit in with the account", 180).catch(async () => kt());
    const mine = (member.people || []).find((one) => one.me) || {};
    const bricksNow = (await kst()).bricks || 0;
    check(`3m: signed in, Kit is in with the account in ${((Date.now() - signedAt) / 1000).toFixed(1)} s, never `
      + `joined again: still in, ${bricksNow} of ${bricks} parts, a member and not a guest, chat open`,
      member.live === true && !member.guest && member.was_guest === "Kit" && member.chat_words === ""
        && mine.guest !== true && bricksNow === bricks, JSON.stringify({ guest: member.guest, chat: member.chat_words, me: mine }));
    await caughtUp(kit).catch(() => 0);
    await shot(kit, "3m_member.png");
    // A line said reaches Ann; Kit's part as a guest is still named Kit's.
    await clickStill(kit, "together_chat_field", { seconds: 60 });
    await kit.keyboard.type("Hello from Kit", { delay: 20 });
    await kit.keyboard.press("Enter");
    const heard = await until(async () => ((await annNow()).messages || [])
      .some((line) => line.text === "Hello from Kit") ? true : null, "Kit's line in Ann's chat", 60).catch(() => false);
    const stillKits = ((await annNow()).made_by || {})[kitPart];
    check(`3m: Kit's line reaches Ann, and Kit's part as a guest is still named "${stillKits}"`,
      heard === true && stillKits === "Kit (guest)");
    // Who is in reaches Ann by her own poll, and Kit's line can come before the guest's leaving does: read
    // once, right after the line, it named "Kit (guest)" still here (uxfixR, a sign-in of 5.8 s; one of 14 s
    // passed). Waited for, 20 s at most: a guest never marked as gone stays here for 45 s (HERE_MS).
    const kitGone = (people) => people.some((one) => !one.guest && one.here)
      && !people.some((one) => one.guest && one.name === "Kit" && one.here);
    await until(async () => (kitGone(((await annNow()).people || []).filter((one) => !one.me)) ? true : null),
      "the guest Kit gone from Ann's tab", 20).catch(() => false);
    const annPeople = ((await annNow()).people || []).filter((one) => !one.me);
    check(`3m: Ann's tab has Kit's account in, the guest Kit gone (${annPeople.map((one) =>
      `${one.name}${one.guest ? " (guest)" : ""}${one.here ? "" : " gone"}`).join(", ")})`,
      annPeople.some((one) => !one.guest && one.here) && !annPeople.some((one) => one.guest && one.name === "Kit" && one.here));
    await caughtUp(ann).catch(() => 0);
    await shot(ann, "3m_ann.png");
  }

  console.log("\n2. signed out, at 390 and 1280, dark and light");
  for (const [width, height] of [[390, 844], [1280, 800]]) {
    for (const dark of [true, false]) {
      const { page: tab, told, answer: reply } = await invitePage(page, { width, height, dark });
      const look = await seen(tab);
      const name = `${width}_${dark ? "dark" : "light"}`;
      check(`${name}: the build's title, Ann and its parts`, look.title === title && look.by.includes(ANN)
        && /^\d[\d,.\s]* parts$/.test(look.parts) && told.parts === model.bricks.length,
        `"${look.title}" | "${look.by}" | "${look.parts}"`);
      check(`${name}: Join the build opens the studio on the session${width < 600 ? ", inside the first screen" : ""}`,
        look.join?.words === "Join the build" && look.join.href === `/app?together=${s}`
          && (width >= 600 || look.join.bottom <= look.height), JSON.stringify(look.join));
      check(`${name}: nothing wider than the screen`, !look.wide);
      if (dark && width === 1280) {
        check("the invitation is counted as opened (together.invite_open)", look.acts.includes("together.invite_open"),
          JSON.stringify(look.acts));
        if (deployed) {
          const h = reply.headers();
          check("the page is never kept, listed or sent on: no-store, noindex, no-referrer",
            /no-store/.test(h["cache-control"] || "") && /noindex/.test(h["x-robots-tag"] || "")
              && h["referrer-policy"] === "no-referrer", `${h["cache-control"]} | ${h["x-robots-tag"]} | ${h["referrer-policy"]}`);
        }
      }
      const drawn = await until(() => tab.evaluate(() => (window.brickworksInvite.shapes > 0 ? window.brickworksInvite : null)),
        "the model's shapes in", 90).catch(() => null);
      const after = await seen(tab);
      check(`${name}: the model drawn in 3D`, Boolean(drawn) && after.canvas && drawn.drawn === model.bricks.length,
        `${drawn?.drawn ?? 0} parts, ${drawn?.shapes ?? 0} shapes; "${after.said}"`);
      await wait(1500);
      await shot(tab, `${name}.png`);
      await tab.context().close();
      opened.pop();
    }
  }

  if (withStudio) {
    console.log("\n3. Join the build: the studio's way in, then in the session");
    // At a tablet's 1024 x 768, light, where the side columns take turns: the
    // guest came in with the parts folded to a rail (uxaudit7 #6).
    const { page: tab } = await invitePage(page, { width: 1024, height: 768, dark: false });
    // Pressed as a person presses it, where it is drawn.
    const join = await tab.locator("#invite-join").boundingBox();
    await tab.evaluate(() => { window.addEventListener("pagehide", () => {
      sessionStorage.setItem("invite-acts", JSON.stringify(window.brickworksActs || [])); }); });
    await tab.mouse.click(join.x + join.width / 2, join.y + join.height / 2);
    await until(() => tab.evaluate(() => /\/app\?together=/.test(location.href)), "the studio's address", 30);
    const acts = JSON.parse(await tab.evaluate(() => sessionStorage.getItem("invite-acts") || "[]").catch(() => "[]"));
    check("Join the build is counted pressed (together.invite_join)", acts.includes("together.invite_join"),
      JSON.stringify(acts));
    // Signed out, the session's tab asks a name first (togetherguest); B,
    // who has an account, presses Sign in instead, and the door says whose
    // build of what as before.
    const instead = await clickStill(tab, "together_guest_sign_in", { seconds: 400, optional: true });
    check("the studio asks a name, with Sign in instead beside it", Boolean(instead));
    const door = await until(() => tab.evaluate(() => {
      const d = (window.brickworksAccount || {}).door || {};
      return d.title && /join/i.test(d.title) && (window.brickworksControls || {}).signin_email ? d : null;
    }), "the way in, said for the link", 400).catch(async () => tab.evaluate(() => (window.brickworksAccount || {}).door || {}));
    check(`the way in says whose build of what: "${door.title}"`, door.title === `Sign in to join ${ANN}’s build of “${title}”`);
    check(`...and what joining does: "${door.line}"`, /as soon as you are in/.test(door.line || ""));
    // Its picture once the drawing has caught up with what the page was told:
    // a software frame here is seconds behind under load.
    await caughtUp(tab);
    await shot(tab, "3_door.png");
    await clickStill(tab, "signin_email", { seconds: 60 });
    await tab.keyboard.type(emails.guest, { delay: 10 });
    await wait(1500);
    await clickStill(tab, "signin_send", { seconds: 60 });
    const boxes = await until(() => tab.evaluate(() => Boolean((window.brickworksControls || {}).signin_code)),
      "the code boxes", 180).catch(() => false);
    if (!boxes) {
      const now = await tab.evaluate(() => ({ account: window.brickworksAccount, controls: Object.keys(window.brickworksControls || {})
        .filter((name) => /^signin|^age|^beta/.test(name)) }));
      await caughtUp(tab).catch(() => 0);
      await shot(tab, "3_no_code_boxes.png");
      throw new Error(`no code boxes after Email me a code: ${JSON.stringify(now).slice(0, 600)}`);
    }
    const code = await mintCode(emails.guest);
    await clickStill(tab, "signin_code", { seconds: 60 });
    await tab.keyboard.type(code, { delay: 30 });
    const signedAt = Date.now();
    const joined = await until(() => tab.evaluate(() => {
      const t = window.brickworksTogether || {};
      const st = window.brickworksState || {};
      return t.live && st.awaited === 0 && st.bricks > 0 ? { live: t.live, owner: t.owner, bricks: st.bricks, people: t.people } : null;
    }), "in Ann's session", 240).catch(() => null);
    check(`signed in, B is in Ann's session, not its owner, in ${((Date.now() - signedAt) / 1000).toFixed(1)} s`,
      Boolean(joined?.live) && joined.owner === false);
    // Its parts as they settle: the page's state is written a frame at a
    // time, and one read between two had 61 of 84 with nothing awaited.
    if (joined && joined.bricks !== model.bricks.length) {
      joined.bricks = await until(() => tab.evaluate((want) => {
        const st = window.brickworksState || {};
        return st.bricks === want ? st.bricks : null;
      }, model.bricks.length), "every part of Ann's", 60).catch(async () =>
        tab.evaluate(() => (window.brickworksState || {}).bricks ?? 0));
    }
    check(`...with every part of Ann's: ${joined?.bricks ?? 0} of ${model.bricks.length}`, joined?.bricks === model.bricks.length);
    await wait(2000);
    await caughtUp(tab).catch(() => 0);
    await shot(tab, "3_in_the_session.png");
    // Where the columns take turns, B lands on Parts, its search in reach, and
    // the session a press away on the right rail (uxaudit7 #6).
    const landed = await tab.evaluate(() => {
      const st = window.brickworksState || {};
      const named = window.brickworksControls || {};
      return { columns: st.columns || {}, search: Boolean(named.parts_search) };
    });
    check(`at 1024, B lands on Parts with its search (${JSON.stringify(landed.columns)})`,
      landed.columns.share === "turns" && landed.columns.parts === true && landed.search);
    check("...and Build together is the right column's tab, on its rail, a press away",
      landed.columns.together === true && landed.columns.rail_right === true && landed.columns.properties === false);
    // B has no profile, so no name: the others saw "Builder 2". Asked once,
    // in Build together's tab, in one field; what B types is B's profile's
    // name, and Ann's session names B by it (uxaudit7, the lead's call).
    const before = await api("join", { s }, people.ann.access_token);
    const unnamed = (before.value?.people || []).find((one) => !one.owner) || {};
    check(`before, Ann's session names B "${unnamed.name}", as nobody chose`, /^Builder \d+$/.test(String(unnamed.name)));
    await clickStill(tab, "rail_right_together", { seconds: 60 });
    const field = await clickStill(tab, "together_name_field", { seconds: 90, optional: true });
    check("B's tab asks what the others should call B, in one field", Boolean(field));
    await caughtUp(tab).catch(() => 0);
    await shot(tab, "3_name_asked.png");
    if (field) {
      await tab.keyboard.type(GUEST, { delay: 20 });
      await clickStill(tab, "together_name_save", { seconds: 30 });
    }
    const named = await until(async () => {
      const now = await api("join", { s }, people.ann.access_token);
      const them = (now.value?.people || []).find((one) => !one.owner) || {};
      return them.name === GUEST ? them.name : null;
    }, "Ann's session naming B", 60).catch(() => null);
    check(`Ann's session names B "${GUEST}", as B typed it, never "Builder 2"`, named === GUEST);
    const gone = await until(() => tab.evaluate(() => !(window.brickworksControls || {}).together_name_field),
      "the question put away", 30).catch(() => false);
    check("...and the question is put away once answered", gone);
    await caughtUp(tab).catch(() => 0);
    await shot(tab, "3_named.png");

    console.log("\n4. Ann takes B out");
    const ann = await api("join", { s }, people.ann.access_token);
    const guestWho = (ann.value?.people || []).find((one) => !one.owner)?.who || "";
    const removed = await api("remove", { s, who: guestWho }, people.ann.access_token);
    check("Ann takes B out of the session", removed.status === 200, String(removed.status));
    const back = await invitePage(page, { context: tab.context() });
    const look = await seen(back.page);
    check(`the page, B signed in, says the link no longer lets them in: "${look.title}"`,
      back.told.state === "removed" && look.title === "This link no longer lets you in" && !look.join, look.other);
    await shot(back.page, "4_removed.png");
    // B's account, as the session knows it (the one the code signed in).
    const refused = await api("join", { s }, people.guest.access_token);
    check("...and the session refuses B", refused.status === 403, String(refused.status));

    await strangers();
  } else {
    console.log("\n3, 4. (--studio=no: the studio's half left out)");
    const joined = await api("join", { s }, people.guest.access_token);
    const ann = await api("join", { s }, people.ann.access_token);
    const guestWho = (ann.value?.people || []).find((one) => !one.owner)?.who || "";
    const removed = await api("remove", { s, who: guestWho }, people.ann.access_token);
    check("B joins by the API, and Ann takes B out", joined.status === 200 && removed.status === 200,
      `${joined.status} ${removed.status}`);
    const told = await api("invite", { s }, people.guest.access_token);
    check("the page, B signed in, is told B was taken out (403)", told.status === 403, String(told.status));
    const ctx = await browser.newContext({ viewport: { width: 1280, height: 800 }, colorScheme: "dark", extraHTTPHeaders: headers });
    opened.push(ctx);
    await ctx.addInitScript(([value]) => {
      try { localStorage.setItem("brickworks.session", value); } catch {}
    }, [JSON.stringify(people.guest.kept)]);
    const back = await invitePage(page, { context: ctx });
    const look = await seen(back.page);
    check(`the page says the link no longer lets B in: "${look.title}"`, back.told.state === "removed" && !look.join);
    await shot(back.page, "4_removed.png");
  }
  // What is built after the link went out stays in the session: the page,
  // which one taken out can open signed out, shows the model as it began.
  const sent = await api("send", { s, client: "annflow1", ops: [{ cid: 1,
    changes: { "inv00002.1": ["3001", 4, [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 400, 0], "", "", 0] } }] }, people.ann.access_token);
  const since = await api("invite", { s });
  check(`a part put down since leaves the page as the build began: ${since.value?.parts} parts`,
    sent.status === 200 && since.status === 200 && since.value.parts === model.bricks.length,
    `${sent.status} ${since.status}`);
  const ownerSees = await api("invite", { s }, people.ann.access_token);
  check("Ann, signed in, is told it is her own build", ownerSees.status === 200 && ownerSees.value.you === "owner",
    `${ownerSees.status} ${ownerSees.value?.you}`);

  console.log("\n5. one under 13 invites");
  const kidStart = await api("start", { title: "Kid's tower", snapshot: { text: "0 Kid's tower\r\n", lift: 0,
    bricks: model.bricks.slice(0, 6), meta: {} } }, people.kid.access_token);
  const kidAnswer = await api("invite", { s: kidStart.value?.s || "" });
  check("the API names nobody for an inviter under 13", kidStart.status === 200 && kidAnswer.status === 200
    && kidAnswer.value.by === "", `${kidStart.status} ${kidAnswer.status} "${kidAnswer.value?.by}"`);
  const kid = await invitePage(`${site}/together/${kidStart.value?.s}`, { width: 390, height: 844 });
  const kidLook = await seen(kid.page);
  check(`the page says "A builder", never a name: "${kidLook.by}"`, kidLook.by === "A builder invites you to build it with them, live.");
  await shot(kid.page, "5_under_13.png");

  console.log("\n6. a made-up link, and an ended build");
  const madeUp = await invitePage(`${site}/together/${"Z".repeat(32)}`, { width: 390, height: 844 });
  const madeLook = await seen(madeUp.page);
  check(`a link nobody made says so, no Join: "${madeLook.title}"`, madeUp.told.state === "unknown" && !madeLook.join
    && madeLook.title === "This link opens no build");
  await shot(madeUp.page, "6_made_up.png");
  const ended = await api("end", { s }, people.ann.access_token);
  const endedPage = await invitePage(page, { width: 1280, height: 800, dark: false });
  const endedLook = await seen(endedPage.page);
  check(`once Ann ends it, the link says the build ended, no Join: "${endedLook.title}"`, ended.status === 200
    && endedPage.told.state === "ended" && !endedLook.join && endedLook.title === "This build has ended");
  await shot(endedPage.page, "6_ended.png");
  await api("end", { s: kidStart.value?.s || "" }, people.kid.access_token);
} catch (trouble) {
  failed += 1;
  console.log(`  FAIL  ${String(trouble.stack || trouble).split("\n").slice(0, 3).join(" | ")}`);
} finally {
  for (const ctx of opened) await ctx.close().catch(() => {});
  await browser.close().catch(() => {});
  for (const email of Object.values(emails)) await deleteAccount(email).catch(() => {});
}
console.log(failed ? `\n${failed} FAILED` : "\nall passed");
process.exit(failed ? 1 : 0);
