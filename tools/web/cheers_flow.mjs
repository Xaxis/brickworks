// Challenge entries ask for cheers (cheers, growth1's PLAN § 4), in real
// browsers over the real API and database: an entrant brings their own
// people, and a cheer is a like that the challenge's page shows and its
// vote never counts.
//
//   MASTER_EMAIL=delivered+bw-cheers-owner@resend.dev node --env-file=.env tools/web/relay_server.mjs 15580 &
//   MASTER_EMAIL=delivered+bw-cheers-owner@resend.dev node --env-file=.env tools/web/cheers_flow.mjs \
//     --url=http://127.0.0.1:15580 --out=DIR
//
// A local relay alone, with the site's owner a throwaway test address of its
// own (MASTER_EMAIL, as betajoin_flow's): the flow refuses any other, so it
// never signs in as the owner and never runs against brickworks.diy. The
// challenge is a test one (/admin?tests=1), which only a page asked with
// tests=1 shows, so no visitor ever sees it; the accounts are throwaway ones
// at Resend test addresses, deleted at the end with their models, and the
// challenge is ended and deleted (supabase/challenge_test_delete.sql). Take
// the live database's lock (tools/release/live_db.sh
// --alone): /admin's test challenges are one at a time.
//
//   1. The test owner sets "Cheers week <rand>" from today, a week; Ada and
//      Bob share a model each in the gallery under their names.
//   2. Bob enters his shed from /challenge's own Enter a model at 390 px
//      (dark), Ada her house at 1280 px (light): the dialog that says it is
//      in offers Share your entry beside Close; pressed, the share sheet
//      opens with the entry's own link (/m/X) and words that name the
//      challenge and ask for cheers.
//   3. A stranger, signed out, opens the house's link at 390 and 1280, dark
//      and light: in the first screen, under who made it, "Entered in
//      Cheers week … · N days left" linking to the challenge, and Cheer in
//      place of Like. Cheer asks to sign in, the entry named: "Sign in to
//      cheer for Ada Cheers’s entry: …".
//   4. Ed, signed in, cheers the shed (entered first): its page counts it,
//      "1 cheer" on Cheer and in the entry line, and again once read anew.
//   5. /challenge at 1280 (light) and 390 (dark), signed out: Most cheered
//      is the order, pressed, beside Newest and Oldest; the shed, cheered,
//      comes before the house, entered after it; the numbers say 1 cheer;
//      Newest puts the house first again.
//
// Pictures in --out.
import { launch } from "./browser.mjs";
import { deleteAccount, deleteTestChallenges, mintSession, STORAGE_KEY } from "./session.mjs";
import { mkdirSync, readFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { answerAsks } from "./asks.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "../..");
const site = String(args.url || "http://127.0.0.1:15580").replace(/\/+$/, "").replace(/\/app$/, "");
const out = path.resolve(String(args.out || "shots/cheers"));
mkdirSync(out, { recursive: true });
const MASTER = String(process.env.MASTER_EMAIL || "");
if (!/^delivered\+[a-z0-9-]+@resend\.dev$/i.test(MASTER) || !/^http:\/\/(127\.0\.0\.1|localhost):\d+$/.test(site)) {
  console.log("cheers_flow: a local relay alone, its MASTER_EMAIL a delivered+...@resend.dev test address: refused");
  process.exit(2);
}
const rand = randomBytes(4).toString("hex");
const emails = { ada: `delivered+bw-cheers-ada-${rand}@resend.dev`, bob: `delivered+bw-cheers-bob-${rand}@resend.dev`,
  ed: `delivered+bw-cheers-ed-${rand}@resend.dev` };
const ADA = `bwch-ada-${rand}`;
const BOB = `bwch-bob-${rand}`;
const TITLE = `Cheers week ${rand}`;

let failed = 0;
let passed = 0;
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (ok) passed += 1;
  else failed += 1;
  return ok;
};
const errors = [];
const picture = readFileSync(path.join(root, "web/share.png")).toString("base64");

/// [count] yellow bricks, each its own step.
function model(name, count, part) {
  const lines = [`0 ${name}`, `0 Name: cheers_${rand}.ldr`, "0 Author: Cheers Flow", `0 !BRICKWORKS PAGES {"v":1,"steps":${count}}`];
  for (let n = 0; n < count; n++) {
    lines.push(`1 14 ${(n % 6) * 80} ${-24 * Math.floor(n / 6)} 0 1 0 0 0 1 0 0 0 1 ${part}.dat`);
    lines.push("0 STEP");
  }
  lines.push(`0 // cheers flow ${rand} ${name}`);
  return `${lines.join("\r\n")}\r\n`;
}

const browser = await launch({ signedOut: true });

async function context({ as = null, width = 1280, height = 900, phone = false, dark = false } = {}) {
  const made = await browser.newContext({ viewport: { width, height }, colorScheme: dark ? "dark" : "light",
    ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
  if (as) {
    await made.addInitScript(([name, value]) => {
      try { if (!localStorage.getItem(name)) localStorage.setItem(name, value); } catch {}
    }, [STORAGE_KEY, JSON.stringify(as.kept)]);
  }
  return made;
}

function listen(page, who) {
  page.on("pageerror", (e) => errors.push(`${who}: ${String(e).slice(0, 200)}`));
  page.on("console", (m) => {
    if (/SCRIPT ERROR|Parse Error|Content Security Policy|Refused to/.test(m.text())) errors.push(`${who}: ${m.text().slice(0, 220)}`);
  });
}

const shot = (page, name) => page.screenshot({ path: path.join(out, name), timeout: 90000 })
  .catch((trouble) => console.log(`  --    no picture ${name}: ${String(trouble).split("\n")[0]}`));
const sideways = (page) => page.evaluate(() => document.documentElement.scrollWidth > document.documentElement.clientWidth + 1);

async function api(pathname, { method = "GET", token, body } = {}) {
  const sent = {};
  if (token) sent.authorization = `Bearer ${token}`;
  if (body !== undefined) sent["content-type"] = "application/json";
  const reply = await fetch(`${site}${pathname}`, { method, headers: sent, body: body === undefined ? undefined : JSON.stringify(body) });
  return { status: reply.status, body: await reply.json().catch(() => ({})) };
}

async function until(page, test, what, seconds = 30, arg = null) {
  const end = Date.now() + seconds * 1000;
  for (;;) {
    const value = await page.evaluate(test, arg).catch(() => null);
    if (value) return value;
    if (Date.now() > end) throw new Error(`${what}: not within ${seconds} s`);
    await page.waitForTimeout(300);
  }
}

/// The entry line and Cheer on a model's page as drawn, and whether each is
/// in the first screen.
const entryOnPage = () => {
  const line = document.getElementById("entered");
  const like = document.querySelector('#marks [data-mark="like"]');
  const inFirst = (el) => Boolean(el) && el.getBoundingClientRect().bottom <= innerHeight && el.getBoundingClientRect().top >= 0;
  // The words shown, each part after its dot (drawn, not words): a count of
  // none is in the line, hidden.
  const parts = line ? [...line.children].filter((one) => one.tagName === "SPAN" && !one.hidden) : [];
  const shown = parts.map((one) => one.textContent.replace(/\s+/g, " ").trim()).join(" · ");
  // Where it wraps: each line's first part starts at the row's own left,
  // its dot in the strip the row cuts off (clip-path's left inset past
  // the dot's 16 px box less its 3 px for a focus ring), so no line starts
  // with a dot, and none ends with one, a dot being only ever before a part.
  const row = line?.getBoundingClientRect();
  const tops = [...new Set(parts.map((one) => Math.round(one.getBoundingClientRect().top)))];
  const starts = tops.map((top) => parts.filter((one) => Math.round(one.getBoundingClientRect().top) === top)
    .map((one) => one.getBoundingClientRect().left).reduce((a, b) => Math.min(a, b), Infinity));
  const cut = line ? Number((/inset\(\S+ \S+ \S+ (\d+)px\)/.exec(getComputedStyle(line).clipPath) || [])[1] || 0) : 0;
  return { line: shown, href: line?.querySelector("a")?.getAttribute("href") || "", lines: tops.length,
    dotsCut: Boolean(row) && cut >= 10 && starts.every((left) => Math.abs(left - row.left) < 1),
    lineFirst: inFirst(line), word: like?.querySelector(".word")?.textContent || "", label: like?.getAttribute("aria-label") || "",
    likeFirst: inFirst(like), pressed: like?.getAttribute("aria-pressed") || "" };
};

let master = null;
const who = {};
const made = [];
const ids = {};
try {
  console.log(`against ${site}`);
  master = await mintSession(MASTER);
  const before = await api("/api/admin?tests=1", { token: master.access_token });
  for (const one of (before.body.challenges || []).filter((c) => c.test && c.state !== "ended")) {
    await api(`/api/admin?op=end_challenge&challenge=${one.id}&tests=1`, { method: "POST", token: master.access_token });
  }
  check(`the test owner's admin page answers (${before.status})`, before.status === 200 && Array.isArray(before.body.challenges));

  // --- 1. The challenge and the models --------------------------------------
  const today = new Date().toISOString().slice(0, 10);
  const last = new Date(Date.now() + 6 * 864e5).toISOString().slice(0, 10);
  const set = await api("/api/admin?op=challenge&tests=1", { method: "POST", token: master.access_token,
    body: { title: TITLE, brief: "Build anything small, then share it for cheers.", starts_on: today, ends_on: last } });
  ids.challenge = Number(set.body.challenge?.id || set.body.challenge);
  check(`the test challenge "${TITLE}" set: ${set.status} #${ids.challenge}`, set.status === 200 && ids.challenge > 0 && set.body.test === true);
  who.ada = await mintSession(emails.ada);
  who.bob = await mintSession(emails.bob);
  who.ed = await mintSession(emails.ed);
  const profiles = [await api("/api/people?op=profile", { method: "POST", token: who.ada.access_token, body: { handle: ADA, name: "Ada Cheers" } }),
    await api("/api/people?op=profile", { method: "POST", token: who.bob.access_token, body: { handle: BOB, name: "Bob Cheers" } })];
  check(`profiles: ${profiles.map((one) => one.status).join(", ")}`, profiles.every((one) => one.status === 200));
  for (const [key, owner, name, count, part] of [["shed", "bob", `Cheers Shed ${rand}`, 8, "3010"],
    ["house", "ada", `Cheers House ${rand}`, 12, "3004"]]) {
    const one = await api("/api/share", { method: "POST", token: who[owner].access_token, body: {
      name, author: owner === "ada" ? "Ada Cheers" : "Bob Cheers", model: model(name, count, part), image: picture, listed: true } });
    ids[key] = one.body.id;
    made.push([one.body.id, owner]);
    check(`${key} at /m/${one.body.id}: ${one.status}`, one.status === 201 && Boolean(one.body.id));
  }

  // --- 2. Entering, and Share your entry --------------------------------------
  for (const [person, key, width, height, phone, dark] of [["bob", "shed", 390, 844, true, true], ["ada", "house", 1280, 900, false, false]]) {
    const ctx = await context({ as: who[person], width, height, phone, dark });
    const page = await ctx.newPage();
    listen(page, `${person} entering at ${width}`);
    await answerAsks(page);
    await page.goto(`${site}/challenge?tests=1`, { waitUntil: "load" });
    await until(page, () => document.documentElement.dataset.challenge === "open", `the challenge for ${person}`);
    await page.click("#enter");
    await page.waitForSelector("dialog.enter-pick[open]");
    await page.check(`dialog.enter-pick input[value="${ids[key]}"]`);
    await page.click('dialog.enter-pick button[type="submit"]');
    await until(page, () => document.documentElement.dataset.challengeEntered || document.documentElement.dataset.challengeRefused,
      `the ${key} entered`);
    const after = await page.evaluate(() => ({ entered: document.documentElement.dataset.challengeEntered || "",
      said: [...document.querySelectorAll("dialog.enter-pick p")].map((p) => p.textContent),
      buttons: [...document.querySelectorAll("dialog.enter-pick .actions button")].map((b) => b.textContent),
      focus: document.activeElement?.textContent || "" }));
    check(`${person} entered the ${key} at ${width} px: ${JSON.stringify(after)}`, after.entered === ids[key]
      && /^It is in, built by hand/.test(after.said[0] || "") && /cheer for it/.test(after.said[1] || "")
      && JSON.stringify(after.buttons) === JSON.stringify(["Share your entry", "Close"]) && after.focus === "Share your entry");
    check(`nothing sideways at ${width} px`, !(await sideways(page)));
    await shot(page, `1_entered-${width}-${dark ? "dark" : "light"}.png`);
    await page.click("dialog.enter-pick [data-share-entry]");
    await page.waitForSelector("dialog.share-sheet[open]");
    const sheet = await page.evaluate(() => {
      const one = document.querySelector("dialog.share-sheet[open]");
      return { link: one.querySelector("#share-link")?.value, title: one.dataset.title, head: one.querySelector("h2")?.textContent,
        x: one.querySelector('a[data-to="x"]')?.href || "", pick: Boolean(document.querySelector("dialog.enter-pick")) };
    });
    check(`Share your entry: ${JSON.stringify(sheet)}`, sheet.link === `${site}/m/${ids[key]}` && !sheet.pick
      && sheet.title.includes(TITLE) && /my entry in .* on Brickworks: cheer for it/.test(sheet.title)
      && decodeURIComponent(sheet.x).includes(TITLE));
    await shot(page, `2_share_entry-${width}-${dark ? "dark" : "light"}.png`);
    await ctx.close();
  }

  // --- 3. A stranger at the house's link -----------------------------------
  for (const [width, height, phone, dark] of [[390, 844, true, true], [390, 844, true, false], [1280, 800, false, false], [1280, 800, false, true]]) {
    const ctx = await context({ width, height, phone, dark });
    const page = await ctx.newPage();
    listen(page, `a stranger at ${width}`);
    await answerAsks(page);
    await page.goto(`${site}/m/${ids.house}`, { waitUntil: "load" });
    await until(page, () => document.getElementById("marks") && document.getElementById("entered"), "the house's entry line");
    await page.waitForTimeout(600);
    const seen = await page.evaluate(entryOnPage);
    check(`the house at ${width} (${dark ? "dark" : "light"}): ${JSON.stringify(seen)}`,
      new RegExp(`^Entered in ${TITLE} · (\\d+ days left|Last day)$`).test(seen.line)
      && seen.href === `/challenge?id=${ids.challenge}&tests=1` && seen.lineFirst && seen.likeFirst
      && seen.word === "Cheer" && seen.label === "Cheer" && seen.dotsCut);
    check(`nothing sideways at ${width} px`, !(await sideways(page)));
    await shot(page, `3_entry_line-${width}-${dark ? "dark" : "light"}.png`);
    if (width === 390 && dark) {
      await page.click('#marks [data-mark="like"]');
      await page.waitForSelector("dialog.sign-in[open]");
      const door = await page.evaluate(() => document.querySelector("dialog.sign-in[open] .lead")?.textContent || "");
      check(`Cheer, signed out, asks: "${door}"`, door === "Sign in to cheer for Ada Cheers’s entry: we email you a code, no password.");
      await shot(page, "4_door-390-dark.png");
    }
    await ctx.close();
  }

  // --- 4. Ed cheers the shed ------------------------------------------------
  {
    const ctx = await context({ as: who.ed, width: 1280, height: 800 });
    const page = await ctx.newPage();
    listen(page, "Ed cheering");
    await answerAsks(page);
    // Its state read for Ed (op=marks) and its comments with its counts
    // (op=comments) before the press, as a person reading it would have.
    const read = Promise.all([page.waitForResponse((reply) => /op=marks/.test(reply.url()), { timeout: 30000 }).catch(() => {}),
      page.waitForResponse((reply) => /op=comments/.test(reply.url()), { timeout: 30000 }).catch(() => {})]);
    await page.goto(`${site}/m/${ids.shed}`, { waitUntil: "load" });
    await until(page, () => document.getElementById("entered"), "the shed's entry line");
    await read;
    await page.waitForTimeout(300);
    const liked = page.waitForResponse((reply) => /op=like/.test(reply.url()) && reply.request().method() === "POST", { timeout: 30000 });
    await page.click('#marks [data-mark="like"]');
    const answer = await liked.then((reply) => reply.status()).catch(() => 0);
    // The page's own answer to it drawn.
    await until(page, () => document.querySelector('#marks [data-mark="like"]')?.disabled === false, "the cheer answered", 10).catch(() => {});
    const now = await page.evaluate(entryOnPage);
    check(`Ed cheers the shed: ${answer}, ${JSON.stringify(now)}`, answer === 200 && now.pressed === "true"
      && now.label === "Cheer, 1 cheer" && / · 1 cheer · /.test(now.line));
    await shot(page, "5_cheered-1280-light.png");
    await page.reload({ waitUntil: "load" });
    await until(page, () => document.getElementById("entered"), "the shed read anew");
    const again = await page.evaluate(entryOnPage);
    check(`read anew: ${JSON.stringify(again)}`, / · 1 cheer · /.test(again.line) && again.label === "Cheer, 1 cheer");
    await ctx.close();
  }
  // The shed's line, three parts, on a phone: where it wraps, no line
  // starts with a dot (the lead, at 390: "· 22 days left" led a line).
  for (const dark of [true, false]) {
    const ctx = await context({ width: 390, height: 844, phone: true, dark });
    const page = await ctx.newPage();
    listen(page, "a stranger at the shed, 390");
    await answerAsks(page);
    await page.goto(`${site}/m/${ids.shed}`, { waitUntil: "load" });
    await until(page, () => document.getElementById("entered"), "the shed's entry line at 390");
    await page.waitForTimeout(600);
    const seen = await page.evaluate(entryOnPage);
    check(`the shed at 390 (${dark ? "dark" : "light"}), ${seen.lines} line(s): ${JSON.stringify(seen)}`,
      / · 1 cheer · /.test(seen.line) && seen.dotsCut && seen.lineFirst && seen.likeFirst && seen.label === "Cheer, 1 cheer");
    await page.locator("#entered").scrollIntoViewIfNeeded().catch(() => {});
    await shot(page, `5_shed_line-390-${dark ? "dark" : "light"}.png`);
    await ctx.close();
  }

  // --- 5. Most cheered --------------------------------------------------------
  for (const [width, height, phone, dark] of [[1280, 900, false, false], [390, 844, true, true]]) {
    const ctx = await context({ width, height, phone, dark });
    const page = await ctx.newPage();
    listen(page, `the challenge at ${width}`);
    await answerAsks(page);
    await page.goto(`${site}/challenge?tests=1`, { waitUntil: "load" });
    await until(page, () => document.documentElement.dataset.challenge === "open" && document.querySelector("#entries-hand [data-entry]"),
      "the entries");
    const read = () => page.evaluate(() => ({
      sorts: [...document.querySelectorAll("#sort button")].map((b) => [b.textContent, b.getAttribute("aria-pressed")]),
      order: [...document.querySelectorAll("#entries-hand [data-entry]")].map((card) => card.dataset.entry),
      cheers: document.querySelector('#numbers [data-number="cheers"]')?.textContent.replace(/\s+/g, " ").trim() || "",
      tally: document.querySelector("#entries-hand [data-entry] .tally")?.getAttribute("title") || "" }));
    const seen = await read();
    check(`/challenge at ${width}: ${JSON.stringify(seen)}`, JSON.stringify(seen.sorts) === JSON.stringify([["Most cheered", "true"],
      ["Newest", "false"], ["Oldest", "false"]]) && seen.order[0] === ids.shed && seen.order[1] === ids.house
      && seen.cheers === "1 cheer" && seen.tally === "1 cheer");
    await page.evaluate(() => document.getElementById("entries").scrollIntoView({ block: "start" }));
    await page.waitForTimeout(500);
    await shot(page, `6_most_cheered-${width}-${dark ? "dark" : "light"}.png`);
    if (width === 1280) {
      await page.click('#sort [data-sort="newest"]');
      await until(page, (house) => document.querySelector("#entries-hand [data-entry]")?.dataset.entry === house, "Newest drawn", 10, ids.house)
        .catch(() => null);
      const newest = await read();
      check(`Newest: the house first again ${JSON.stringify(newest.order)}`, newest.order[0] === ids.house && /sort=newest/.test(page.url()));
    }
    await ctx.close();
  }
} catch (trouble) {
  failed += 1;
  console.log(`  FAIL  ${String(trouble.stack || trouble).split("\n").slice(0, 3).join(" | ")}`);
} finally {
  if (master && ids.challenge) {
    await api(`/api/admin?op=end_challenge&challenge=${ids.challenge}&tests=1`, { method: "POST", token: master.access_token }).catch(() => {});
  }
  for (const [id, owner] of made.reverse()) {
    if (id && who[owner]) await api(`/api/share?op=unpublish&id=${id}`, { method: "POST", token: who[owner].access_token }).catch(() => {});
  }
  await browser.close();
  // The run's test challenge goes too, with its entries and cheers
  // (supabase/challenge_test_delete.sql).
  if (ids.challenge) {
    const stay = await deleteTestChallenges([ids.challenge]);
    if (stay.unapplied) console.log(`  --    supabase/challenge_test_delete.sql is not applied: the run's test challenge stays (${ids.challenge})`);
    else check(`the run's test challenge is gone: ${stay.join(", ") || "none left"}`, !stay.length);
  }
  for (const email of [...Object.values(emails), MASTER]) await deleteAccount(email).catch(() => {});
}
for (const error of errors) console.log(`  page: ${error}`);
check("no page errors", errors.length === 0);
console.log(failed ? `${failed} FAILED, ${passed} ok` : `cheers: entered, shared, cheered and ordered (${passed} checks, all ok)`);
process.exit(failed ? 1 : 0);
