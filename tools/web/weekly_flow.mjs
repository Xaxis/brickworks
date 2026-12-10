// This week (weekly, growth1's PLAN § 5; docs/ADMIN.md § This week) in a
// real browser, as a new builder and the owner meet it:
//
//   node --env-file=ENV tools/web/weekly_flow.mjs --url=http://127.0.0.1:PORT --out=DIR
//
// Only on this machine, over a relay that holds the announcements itself
// (relay_server.mjs PORT --hold=announce, which loads mail_desk.sql and
// weekly.sql: tools/web/announce_stand_in.mjs), started with the same ENV:
// only SUPABASE_URL, the two keys, MASTER_EMAIL=delivered+...@resend.dev
// (never the owner's), a made-up CRON_SECRET and NEWS_UNSUB_SECRET, PG_MODULE
// and PG_BIN, and RESEND_API_KEY only to send the one test to Resend's test
// inbox. Everything is the checks' own pool: an announcement reaches only
// throwaways at resend.dev and is never mailed. Never brickworks.diy.
//
//   1. The box at sign-up: Ann and Bea, new, are asked their age on
//      /profile; the box is there, unticked, in its words. Pictures at 1280
//      and 390, light and dark.
//   2. Ann ticks it and answers; Bea answers and does not: Ann's news is on,
//      Bea's off (/api/people?op=me).
//   3. The desk: Who asked for news by email reaches Ann alone; People you
//      pick says Ann chose news and Bea did not.
//   4. The Monday draft: only the cron may make it; the cron drafts This
//      week to those who asked; run again it finds its draft.
//   5. The desk shows it under Drafts; opened, its blocks and the email at
//      600 and 375 px. Pictures at 1280 and 390.
//   6. Send me a test: to the owner's own address only (the checks' test
//      inbox), sent with a mail key.
//   7. The mail at 390, light and dark, as announce_mail_view draws it.
//   8. Send: Sent says it reached 1 (Ann; never Bea).
//   9. Ann's own unsubscribe link: opened, Settings asks, Unsubscribe; her
//      news is off.
// Prints "weekly: all ok".
import { mkdirSync, writeFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
import path from "node:path";
import { launch } from "./browser.mjs";
import { deleteAccount, mintSession, STORAGE_KEY } from "./session.mjs";
import { answerAsks } from "./asks.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = String(args.url || "").replace(/\/+$/, "");
const host = site ? new URL(site).host : "";
if (!/^(?:127\.0\.0\.1|localhost)(?::\d+)?$/.test(host)) {
  console.error("weekly_flow: only on this machine's relay (--url=http://127.0.0.1:PORT), which holds announcements itself");
  process.exit(2);
}
if ((await fetch(`${site}/__held/announcements`).then((r) => r.status, () => 0)) !== 200) {
  console.error("weekly_flow: this machine's server is to hold announcements itself (relay_server.mjs PORT --hold=announce)");
  process.exit(2);
}
if (!/@resend\.dev$/i.test(String(process.env.MASTER_EMAIL || "")) || !process.env.CRON_SECRET || !process.env.NEWS_UNSUB_SECRET) {
  console.error("weekly_flow: MASTER_EMAIL a throwaway at resend.dev, and the relay's own made-up CRON_SECRET and NEWS_UNSUB_SECRET");
  process.exit(2);
}
const out = String(args.out || "shots/weekly");
mkdirSync(out, { recursive: true });
const rand = randomBytes(4).toString("hex");
const address = (who) => `delivered+bw-week-${who}-${rand}@resend.dev`;

let failed = 0;
let passed = 0;
const check = (what, ok, saw = "") => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}${ok || !saw ? "" : `\n        saw: ${String(saw).slice(0, 500)}`}`);
  if (ok) passed += 1;
  else failed += 1;
  return ok;
};
const errors = [];
const until = (page, test, arg = null, timeout = 30000) => page.waitForFunction(test, arg, { timeout }).then(() => true, () => false);
const shot = (page, name, full = false) => page.screenshot({ path: path.join(out, name), fullPage: full, timeout: 60000 })
  .catch((trouble) => console.log(`  --    no picture ${name}: ${String(trouble).split("\n")[0]}`));
const SIZES = { 1280: { width: 1280, height: 900 }, 390: { width: 390, height: 844 } };
const browser = await launch({ signedOut: true });
const api = (route, who, init = {}) => fetch(`${site}${route}`, { ...init, headers: { "content-type": "application/json",
  ...(who ? { authorization: `Bearer ${who.access_token}` } : {}), ...(init.headers || {}) } })
  .then(async (reply) => ({ status: reply.status, json: await reply.json().catch(() => null) }));

/// A browser signed in as [who] at [size] in [theme], on [where].
async function open(where, { size = 1280, theme = "light", who }) {
  const view = SIZES[size];
  const phone = view.width < 600;
  const context = await browser.newContext({ viewport: view, colorScheme: theme,
    ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
  await context.route(/\/theme-account\.js(?:\?.*)?$/, (route) => route.fulfill({ status: 200, contentType: "text/javascript",
    body: "export async function follow() {}" }));
  if (who) {
    const access = JSON.stringify({ token: who.access_token, until: Date.now() + 50 * 60 * 1000, email: who.kept.email });
    await context.addInitScript(([key, value, token]) => {
      if (!localStorage.getItem(key)) {
        localStorage.setItem(key, value);
        sessionStorage.setItem("brickworks.access", token);
      }
    }, [STORAGE_KEY, JSON.stringify(who.kept), access]);
  }
  const page = await context.newPage();
  page.on("pageerror", (e) => errors.push(`${size} ${theme} ${where}: ${String(e).slice(0, 200)}`));
  page.on("console", (m) => {
    if (m.type() === "error" && /Content Security Policy|Refused to|SyntaxError|TypeError|ReferenceError/.test(m.text())) {
      errors.push(`${size} ${theme} ${where}: ${m.text().slice(0, 220)}`);
    }
  });
  await answerAsks(page);
  await page.goto(`${site}${where}`, { waitUntil: "load", timeout: 120000 });
  return { page, context };
}
const textOf = (page, selector) => page.evaluate((s) => document.querySelector(s)?.textContent.replace(/\s+/g, " ").trim() || "", selector);
const sideways = (page) => page.evaluate(() => document.documentElement.scrollWidth > document.documentElement.clientWidth + 1);
const desk = async (opts) => {
  const at = await open("/admin#announcements/write", opts);
  await until(at.page, () => document.getElementById("view")?.hidden === false, null, 60000);
  await until(at.page, () => document.getElementById("announce-today")?.textContent, null, 60000);
  return at;
};

const made = [];
try {
  const owner = await mintSession(process.env.MASTER_EMAIL, { age: false, welcome: false });
  const ann = await mintSession(address("ann"), { age: false });
  const bea = await mintSession(address("bea"), { age: false });
  made.push(owner, ann, bea);
  const thisYear = new Date().getFullYear();

  // 1. The box at sign-up, beside the age question.
  for (const size of [1280, 390]) {
    for (const theme of ["light", "dark"]) {
      const { page, context } = await open("/profile", { size, theme, who: bea });
      const asked = await page.waitForSelector("dialog.age[open]", { timeout: 60000 }).then(() => true, () => false);
      const box = await page.evaluate(() => {
        const input = document.getElementById("age-news");
        const label = input?.closest("label");
        const r = label?.getBoundingClientRect();
        return { there: Boolean(input), checked: input?.checked, visible: Boolean(label && !label.hidden && r.width > 0),
          words: label?.textContent.replace(/\s+/g, " ").trim(), inside: r ? r.right <= innerWidth && r.left >= 0 : false };
      });
      if (size === 1280 && theme === "light") {
        check("1. a new account's age question has the box, unticked, in its words", asked && box.there && box.visible && box.checked === false
          && /^Tell me about challenges and new builds, once a week/.test(box.words || ""), JSON.stringify(box));
        check("1. nothing about 13, or any age, before the answer", !/13|thirteen|old enough|must be/i.test(await page.evaluate(() => {
          const copy = document.querySelector("dialog.age").cloneNode(true);
          for (const option of copy.querySelectorAll("option:not([hidden])")) option.remove();
          return copy.textContent;
        })));
      }
      check(`1. at ${size} ${theme}: whole on the screen, nothing sideways`, asked && box.inside && !(await sideways(page)), JSON.stringify(box));
      await shot(page, `signup-${size}-${theme}.png`);
      await context.close();
    }
  }

  // 2. Ann ticks it and answers; Bea answers without it.
  for (const [who, tick] of [[ann, true], [bea, false]]) {
    const { page, context } = await open("/profile", { who });
    await page.waitForSelector("dialog.age[open]", { timeout: 60000 });
    if (tick) await page.click("label.news-choice");
    await page.selectOption("#age-month", "3");
    await page.selectOption("#age-year", String(thisYear - 30));
    await page.click("#age-go");
    await until(page, () => !document.querySelector("dialog.age[open]"), null, 30000);
    await context.close();
  }
  const [annMe, beaMe] = [await api("/api/people?op=me", ann), await api("/api/people?op=me", bea)];
  check("2. Ann ticked the box: her news by email is on", annMe.json?.news?.news === true, JSON.stringify(annMe.json?.news));
  check("2. Bea did not: hers is off", beaMe.status === 200 && beaMe.json?.news?.news === false, JSON.stringify(beaMe.json?.news));

  // 3. The desk's audience.
  const look = await api(`/api/admin?op=announce_preview&words=${encodeURIComponent(JSON.stringify({ title: "x", audience: { kind: "news" } }))}`, owner);
  check("3. Who asked for news by email reaches one person now: Ann", look.json?.count === 1, JSON.stringify(look.json).slice(0, 300));
  const found = async (who) => (await api(`/api/admin?op=announce_people&q=${encodeURIComponent(/bw-week-[a-z]+-[0-9a-f]+/.exec(who.kept.email)[0])}`, owner))
    .json?.people?.[0]?.news;
  check("3. People you pick says Ann chose news and Bea did not", (await found(ann)) === true && (await found(bea)) === false);

  // 4. The Monday draft.
  const cron = { headers: { authorization: `Bearer ${process.env.CRON_SECRET}` } };
  const refused = await api("/api/plans?op=weekly_draft", null);
  check("4. only the cron drafts the week", refused.status === 401, JSON.stringify(refused));
  const first = await api("/api/plans?op=weekly_draft", null, cron);
  writeFileSync(path.join(out, "draft.json"), JSON.stringify(first.json, null, 1));
  check(`4. the cron drafted This week (${first.json?.outcome}: ${JSON.stringify(first.json?.week)})`, first.status === 200
    && ["made", "had"].includes(first.json?.outcome), JSON.stringify(first.json));
  const again = await api("/api/plans?op=weekly_draft", null, cron);
  check("4. again the same week: its draft found, none made", again.json?.outcome === "had" && again.json.id === first.json?.id,
    JSON.stringify(again.json));
  const id = Number(first.json?.id) || 0;

  // 5. In the desk.
  let at = await desk({ who: owner });
  const row = await until(at.page, (n) => document.getElementById(`announce-draft-${n}`), id, 30000);
  check("5. under Drafts, for those who asked for news", row && /Who asked for news/.test(await textOf(at.page, `#announce-draft-${id}`))
    && /This week on Brickworks/.test(await textOf(at.page, `#announce-draft-${id}`)), await textOf(at.page, `#announce-draft-${id}`));
  await at.page.click(`#announce-draft-${id} button`);
  check("5. opened: its blocks in the form, the audience Who asked for news", await until(at.page, () => document.querySelectorAll("#announce-blocks > li").length >= 3
    && document.getElementById("announce-kind")?.value === "news", null, 20000));
  await at.page.click('#announce-show [data-show="mail"]');
  check("5. the email as sent: This week, in the template", await until(at.page, () => {
    const doc = document.querySelector("#announce-mail-frame iframe")?.contentDocument;
    return doc && /This week on Brickworks/.test(doc.body?.innerText || "") && /Unsubscribe/.test(doc.body.innerText);
  }, null, 30000));
  await at.page.waitForTimeout(1200);
  await shot(at.page, "desk-1280-light.png", true);

  // 6. Send me a test.
  await at.page.click("#announce-test");
  const tested = await until(at.page, () => /(A test went to|Drawn as it would go to) de•••@resend\.dev/.test(document.getElementById("announce-note")?.textContent || ""),
    null, 30000);
  const testSaid = await textOf(at.page, "#announce-note");
  check(`6. Send me a test: to the owner's own address only (${testSaid})`, tested && (!process.env.RESEND_API_KEY || /A test went to/.test(testSaid)), testSaid);

  // 8 (before 7's pictures, on the same page). Send: Ann, never Bea.
  await at.page.click("#announce-review");
  await until(at.page, () => document.getElementById("announce-sheet")?.open);
  await shot(at.page, "desk-1280-review.png");
  await at.page.click('#announce-sheet button.cta:has-text("Send now")');
  check("8. sent: to the one who asked for news", await until(at.page, () => /Sent to 1 person/.test(document.getElementById("announce-note")?.textContent || ""),
    null, 30000), await textOf(at.page, "#announce-note"));
  await at.context.close();
  const annSees = await api("/api/people?op=notifications", ann);
  const beaSees = await api("/api/people?op=notifications", bea);
  const said = (one) => JSON.stringify(one.json || {});
  check("8. Ann has it on her Notifications; Bea has nothing of it", /This week on Brickworks/.test(said(annSees))
    && !/This week on Brickworks/.test(said(beaSees)), `${said(annSees).slice(0, 200)} | ${said(beaSees).slice(0, 200)}`);

  // 7. The desk on a phone, and the mail at 390.
  for (const theme of ["light", "dark"]) {
    at = await desk({ who: owner, size: 390, theme });
    await shot(at.page, `desk-390-${theme}.png`);
    await at.context.close();
  }
  const kept = await api("/api/admin?op=announce", owner);
  const one = kept.json?.announcements?.find((a) => Number(a.id) === id);
  const drawn = await api("/api/admin?op=announce_mail_view", owner, { method: "POST",
    body: JSON.stringify({ title: one?.title, body: one?.body, link: one?.link, mail: one?.mail }) });
  writeFileSync(path.join(out, "mail.html"), String(drawn.json?.html || ""));
  // Two buttons, no more; each build's picture its own, never the share card a check gave it.
  const html = String(drawn.json?.html || "");
  const buttons = (html.match(/bgcolor="#f2cd37" style="background:#f2cd37;border-radius:10px/g) || []).length;
  const cards = (one?.mail?.blocks || []).filter((block) => block.type === "model");
  const { createHash } = await import("node:crypto");
  const { readFileSync } = await import("node:fs");
  const shareCard = createHash("sha256").update(readFileSync(new URL("../../web/share.png", import.meta.url))).digest("hex");
  const pictures = await Promise.all(cards.map(async (card) => {
    const reply = await fetch(`${site}/m/${card.id}.png`);
    return reply.ok ? createHash("sha256").update(Buffer.from(await reply.arrayBuffer())).digest("hex") : "none";
  }));
  check(`7. the email's buttons are two at most (${buttons}), no card has one, and the ${cards.length} builds shown each have their own picture`,
    buttons <= 2 && !/See it on Brickworks/.test(html) && pictures.every((hash) => hash !== "none" && hash !== shareCard), JSON.stringify(pictures));
  writeFileSync(path.join(out, "mail.txt"), `Subject: ${drawn.json?.subject}\n\n${drawn.json?.text || ""}`);
  for (const theme of ["light", "dark"]) {
    const context = await browser.newContext({ viewport: SIZES[390], colorScheme: theme, deviceScaleFactor: 2, isMobile: true });
    const page = await context.newPage();
    // Pictures in it are the site's own, as this relay serves them.
    await page.setContent(String(drawn.json?.html || "").replaceAll("https://brickworks.diy/", `${site}/`), { waitUntil: "load" });
    await page.waitForTimeout(800);
    check(`7. the mail at 390 ${theme}: nothing sideways`, !(await sideways(page)));
    await shot(page, `mail-390-${theme}.png`, true);
    await context.close();
  }

  // 9. Ann's own unsubscribe link, as her mail carries it.
  const { unsubscribeLinks } = await import("../../api/_announce.js");
  const links = unsubscribeLinks(ann.kept.user_id, site);
  const left = await open(new URL(links.page).pathname + new URL(links.page).search + new URL(links.page).hash, { who: ann });
  const go = await left.page.waitForSelector("#unsubscribe-go", { timeout: 30000 }).then(() => true, () => false);
  if (go) await left.page.click("#unsubscribe-go");
  await until(left.page, () => /unsubscribed|no more/i.test(document.getElementById("unsubscribed")?.textContent || ""), null, 20000);
  await shot(left.page, "unsubscribe-1280-light.png");
  await left.context.close();
  const after = await api("/api/people?op=me", ann);
  check("9. her own unsubscribe link: Settings asks, and her news is off", go && after.json?.news?.news === false, JSON.stringify(after.json?.news));
  check("no page errors", errors.length === 0, errors.join("\n"));
} catch (trouble) {
  check(`the flow ran to its end: ${String(trouble?.stack || trouble).slice(0, 600)}`, false);
} finally {
  for (const one of made) await deleteAccount(one.kept.email).catch(() => {});
  await browser.close();
}
console.log(failed ? `weekly: ${failed} FAILED, ${passed} ok` : `weekly: all ok (${passed})`);
process.exit(failed ? 1 : 0);
