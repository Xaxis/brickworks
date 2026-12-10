// The owner's mail desk (mailer1, docs/ANNOUNCE.md § The desk, /admin ›
// Announcements › Write) in a real browser, as the owner uses it:
//
//   node tools/web/mail_desk_flow.mjs --url=http://127.0.0.1:PORT --out=DIR [--model=ID]
//
// Only on this machine, over a relay that holds the announcements itself
// (relay_server.mjs PORT --hold=announce, which loads supabase/mail_desk.sql
// with announce.sql: tools/web/announce_stand_in.mjs says how), with the
// owner's address set to a throwaway of Resend's test inbox (MASTER_EMAIL=
// delivered+...@resend.dev) and no mail key: everything is the checks' own
// pool, an announcement reaches only throwaways at resend.dev, and nothing is
// mailed. Never the project's own announcements, never brickworks.diy.
//
//   1. A throwaway (Ann) chooses news by email, so the held database has her.
//   2. The desk: People you pick; Ann found by her address and picked, her
//      chip named; the reach line says how many chose news apart from all.
//   3. The email designed in blocks: a heading, a paragraph with **bold**
//      and a link, a button, a model by its link (read from the gallery), a
//      divider; moved and one taken out. The preview is the server's HTML:
//      its subject and preheader in the inbox line, the blocks in the frame;
//      Phone narrows it; Dark draws its dark rules.
//   4. Kept as a draft, opened again from Drafts: Ann's chip and every block
//      back.
//   5. Send me a test: drawn as it would go (no mail key here), to the
//      owner's own address only.
//   6. Review and send, Send now: Sent lists it, for 1 picked.
//   7. Pictures at 1280 and 390, light and dark; nothing sideways; every
//      control in the Write tab has a name a screen reader says.
// Prints "mail_desk: all ok".
import { mkdirSync } from "node:fs";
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
  console.error("mail_desk_flow: only on this machine's relay (--url=http://127.0.0.1:PORT), which holds announcements itself");
  process.exit(2);
}
if ((await fetch(`${site}/__held/announcements`).then((r) => r.status, () => 0)) !== 200) {
  console.error("mail_desk_flow: this machine's server is to hold announcements itself (relay_server.mjs PORT --hold=announce)");
  process.exit(2);
}
if (!/@resend\.dev$/i.test(String(process.env.MASTER_EMAIL || ""))) {
  console.error("mail_desk_flow: MASTER_EMAIL is to be a throwaway at resend.dev here, never the owner's own");
  process.exit(2);
}
const out = String(args.out || "shots/mail_desk");
mkdirSync(out, { recursive: true });
// A published model to put in the mail, by its link (BrickManBill's Kingfisher Lock).
const MODEL = String(args.model || "aWxeVoBLKr");
const rand = randomBytes(4).toString("hex");
const address = (who) => `delivered+bw-desk-${who}-${rand}@resend.dev`;

let failed = 0;
let passed = 0;
const check = (what, ok, saw = "") => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}${ok || !saw ? "" : `\n        saw: ${String(saw).slice(0, 400)}`}`);
  if (ok) passed += 1;
  else failed += 1;
  return ok;
};
const errors = [];
const until = (page, test, arg = null, timeout = 30000) => page.waitForFunction(test, arg, { timeout }).then(() => true, () => false);
const shot = (page, name, full = false) => page.screenshot({ path: path.join(out, name), fullPage: full, timeout: 60000 })
  .catch((trouble) => console.log(`  --    no picture ${name}: ${String(trouble).split("\n")[0]}`));
const SIZES = { laptop: { width: 1280, height: 900 }, phone: { width: 390, height: 844 } };
const browser = await launch({ signedOut: true });

async function open(hash, { size = "laptop", theme = "light", who }) {
  const view = SIZES[size];
  const phone = view.width < 600;
  const context = await browser.newContext({ viewport: view, colorScheme: theme,
    ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
  await context.route(/\/theme-account\.js(?:\?.*)?$/, (route) => route.fulfill({ status: 200, contentType: "text/javascript",
    body: "export async function follow() {}" }));
  const access = JSON.stringify({ token: who.access_token, until: Date.now() + 50 * 60 * 1000, email: who.kept.email });
  await context.addInitScript(([key, value, token]) => {
    if (!localStorage.getItem(key)) {
      localStorage.setItem(key, value);
      sessionStorage.setItem("brickworks.access", token);
    }
  }, [STORAGE_KEY, JSON.stringify(who.kept), access]);
  const page = await context.newPage();
  page.on("pageerror", (e) => errors.push(`${size} ${theme}: ${String(e).slice(0, 200)}`));
  page.on("console", (m) => {
    if (m.type() === "error" && /Content Security Policy|Refused to|SyntaxError|TypeError|ReferenceError/.test(m.text())) {
      errors.push(`${size} ${theme}: ${m.text().slice(0, 220)}`);
    }
  });
  await answerAsks(page);
  await page.goto(`${site}/admin${hash}`, { waitUntil: "load", timeout: 120000 });
  await until(page, () => document.getElementById("view")?.hidden === false, null, 60000);
  await until(page, () => document.getElementById("announce-today")?.textContent, null, 60000);
  return { page, context };
}
const textOf = (page, selector) => page.evaluate((s) => document.querySelector(s)?.textContent.replace(/\s+/g, " ").trim() || "", selector);
const frameText = (page) => page.evaluate(() => document.querySelector("#announce-mail-frame iframe")?.contentDocument?.body?.innerText || "");
const sideways = (page) => page.evaluate(() => document.documentElement.scrollWidth > document.documentElement.clientWidth + 1);

const made = [];
let owner;
try {
  owner = await mintSession(process.env.MASTER_EMAIL, { age: false, welcome: false });
  const ann = await mintSession(address("ann"));
  made.push(ann);
  // 1. Ann chooses news by email: the held database copies her account.
  const chose = await fetch(`${site}/api/people?op=news`, { method: "POST", headers: { authorization: `Bearer ${ann.access_token}`,
    "content-type": "application/json" }, body: JSON.stringify({ news: true }) });
  check(`1. Ann chooses news by email (${chose.status})`, chose.status === 200);

  // 2. People you pick.
  const { page, context } = await open("#announcements/write", { who: owner });
  check("2. the desk is drawn: the email's part, the Add row, the preview", await until(page, () => document.querySelector("[data-add=heading]")
    && document.getElementById("announce-mail-frame") && document.getElementById("announce-test")));
  await page.fill('#announce-form [name="title"]', "The studio, rebuilt");
  await page.fill('#announce-form [name="body"]', "Panels that fold, one menu, and a parts browser that finds anything.");
  await page.fill('#announce-form [name="link"]', "/app");
  await page.selectOption("#announce-kind", "picked");
  await page.fill("#announce-pick-q", `bw-desk-ann-${rand}`);
  const found = await until(page, () => document.querySelector("#announce-pick-found:not([hidden]) li button"), null, 20000);
  check("2. Ann found by her address", found, await textOf(page, "#announce-pick-found"));
  if (found) await page.click("#announce-pick-found li button");
  check("2. Ann picked: her chip, with a named × to take her off", await until(page, () => document.querySelector("#announce-picked li button")
    ?.getAttribute("aria-label")?.startsWith("Take ")));
  check("2. the reach line: one person, those who chose news said apart", await until(page,
    () => /Reaches 1 person now; \d+ of them chose news by email/.test(document.getElementById("announce-count")?.textContent || ""), null, 20000),
  await textOf(page, "#announce-count"));
  check("2. the rule in one line: news only to those who chose it", /emailed only to people who chose it/.test(await textOf(page, "#announce-rule")));

  // 3. The email, in blocks.
  await page.fill("#announce-subject", "The studio, rebuilt from the ground up");
  await page.fill("#announce-preheader", "Panels that fold, and a parts browser that finds anything.");
  const add = async (type) => page.click(`[data-add="${type}"]`);
  await add("heading");
  await page.fill("#announce-blocks > li:nth-child(1) input", "The studio, rebuilt");
  await add("paragraph");
  await page.fill("#announce-blocks > li:nth-child(2) textarea", "Every panel has its place. The **parts browser** finds any part: [try it](/app).");
  await add("button");
  await page.fill("#announce-blocks > li:nth-child(3) .two label:nth-child(1) input", "Open the studio");
  await page.fill("#announce-blocks > li:nth-child(3) .two label:nth-child(2) input", "/app");
  await add("divider");
  await add("model");
  const modelInput = page.locator("#announce-blocks > li:nth-child(5) input");
  await modelInput.fill(`brickworks.diy/m/${MODEL}`);
  await modelInput.press("Tab");
  check("3. the model read from the gallery by its link", await until(page, () => /parts/.test(document.querySelector("#announce-blocks > li:nth-child(5) .found")
    ?.textContent || ""), null, 30000), await textOf(page, "#announce-blocks > li:nth-child(5) .found"));
  // The divider moved below the model, then the model above it again: order as pressed.
  await page.click("#announce-blocks > li:nth-child(4) .block-head button:nth-of-type(2)");
  check("3. a block moves down", (await textOf(page, "#announce-blocks > li:nth-child(5) .kind")) === "Divider");
  await add("heading");
  await page.click("#announce-blocks > li:nth-child(6) .block-head button:nth-of-type(3)");
  check("3. a block taken out", (await page.locator("#announce-blocks > li").count()) === 5);
  await page.click('#announce-show [data-show="mail"]');
  check("3. the preview is the server's email: the subject in the inbox line, the blocks in the frame, the bold and the model",
    await until(page, () => {
      const doc = document.querySelector("#announce-mail-frame iframe")?.contentDocument;
      return /rebuilt from the ground up/.test(document.getElementById("announce-inbox-subject")?.textContent || "")
        && doc && /Open the studio/.test(doc.body?.innerText || "") && doc.querySelector("strong")?.textContent === "parts browser"
        && [...doc.querySelectorAll("a")].some((a) => /\/m\/[A-Za-z0-9]{10}$/.test(a.href) && a.textContent.trim().length > 0);
    }, null, 30000), (await frameText(page)).slice(0, 300));
  const light = await page.evaluate(() => getComputedStyle(document.querySelector("#announce-mail-frame iframe").contentDocument.querySelector(".bw-card")).backgroundColor);
  await page.click('#announce-scheme [data-scheme="dark"]');
  await page.waitForTimeout(800);
  const dark = await page.evaluate(() => getComputedStyle(document.querySelector("#announce-mail-frame iframe").contentDocument.querySelector(".bw-card")).backgroundColor);
  check("3. Dark draws the email's dark rules", light === "rgb(255, 255, 255)" && dark === "rgb(21, 23, 27)", `${light} / ${dark}`);
  await shot(page, "desk-1280-dark-mail.png", true);
  // Both at their true sizes, never scaled: the desktop's 600 px column (its
  // frame 624 with the margins) and the phone's 375.
  const sizes = await page.evaluate(() => ["announce-mail-frame", "announce-mail-phone"].map((id) => {
    const frame = document.getElementById(id).querySelector("iframe");
    const card = frame.contentDocument?.querySelector(".bw-card");
    return { frame: frame.clientWidth, card: card?.getBoundingClientRect().width || 0, scaled: getComputedStyle(frame).transform !== "none" };
  }));
  check("3. the desktop and the phone at their true sizes, never scaled: the 600 px column and a 375 px phone",
    sizes[0].frame === 624 && Math.round(sizes[0].card) === 600 && sizes[1].frame === 375 && sizes[1].card > 300 && sizes[1].card < 375
    && !sizes[0].scaled && !sizes[1].scaled, JSON.stringify(sizes));
  const plain = await fetch(`${site}/api/admin?op=announce_mail_view`, { method: "POST", headers: { "content-type": "application/json",
    authorization: `Bearer ${owner.access_token}` }, body: JSON.stringify({ title: "T", body: "", link: "",
    mail: { subject: "S", blocks: [{ type: "paragraph", text: "The **parts browser**: [try it](/app)." }] } }) })
    .then((reply) => reply.json()).then((said) => String(said.text || ""), () => "");
  check("3. a paragraph's marks are drawn in the HTML and come out clean in the plain part", /The parts browser: try it \(https:\/\/brickworks\.diy\/app\)\./.test(plain)
    && !/\*\*|\]\(/.test(plain), plain.slice(0, 200));
  await page.click('#announce-scheme [data-scheme="light"]');
  await page.waitForTimeout(800);
  await shot(page, "desk-1280-light.png", true);
  await page.setViewportSize({ width: 1440, height: 900 });
  await page.waitForTimeout(800);
  const beside = await page.evaluate(() => {
    const a = document.getElementById("announce-mail-frame").getBoundingClientRect();
    const b = document.getElementById("announce-mail-phone").getBoundingClientRect();
    return { side: b.left >= a.right && Math.abs(b.top - a.top) < 4, a: Math.round(a.width), b: Math.round(b.width) };
  });
  check("3. at 1440 the desktop and the phone side by side", beside.side, JSON.stringify(beside));
  await shot(page, "desk-1440-light.png", true);
  await page.setViewportSize({ width: 1280, height: 900 });

  // 4. Kept, and opened again.
  await page.click('#announce-form button[type="submit"]');
  check("4. kept as a draft", await until(page, () => /Kept as a draft/.test(document.getElementById("announce-note")?.textContent || ""), null, 20000),
    await textOf(page, "#announce-note"));
  const id = await page.evaluate(() => Number(/Draft number (\d+)/.exec(document.getElementById("announce-form-h")?.textContent || "")?.[1]) || 0);
  await page.click("#announce-new");
  await until(page, () => !document.querySelector("#announce-blocks > li"));
  await page.click(`#announce-draft-${id} button`);
  check("4. opened again: Ann's chip and every block back", await until(page, () => document.querySelectorAll("#announce-blocks > li").length === 5
    && /@|bw-desk/.test(document.querySelector("#announce-picked li")?.textContent || ""), null, 20000));

  // 5. Send me a test.
  await page.click("#announce-test");
  check("5. Send me a test: to the owner's own address only, drawn as it would go here (no mail key)", await until(page,
    () => /(Drawn as it would go to|A test went to) de•••@resend\.dev/.test(document.getElementById("announce-note")?.textContent || ""), null, 30000),
  await textOf(page, "#announce-note"));

  // 6. Review and send.
  await page.click("#announce-review");
  await until(page, () => document.getElementById("announce-sheet")?.open);
  await shot(page, "desk-1280-review.png");
  await page.click('#announce-sheet button.cta:has-text("Send now")');
  check("6. sent: to the one person picked", await until(page, () => /Sent to 1 person/.test(document.getElementById("announce-note")?.textContent || ""),
    null, 30000), `${await textOf(page, "#announce-note")} | sheet: ${await textOf(page, "#announce-sheet-body p.note[role=status]")} | errors: `
    + `${errors.join(" / ").slice(0, 300)}`);
  await page.goto(`${site}/admin#announcements/sent`, { waitUntil: "load" });
  await until(page, (row) => document.getElementById(`announce-${row}`), id, 30000);
  check("6. on Sent, for 1 picked", /1 picked/.test(await textOf(page, `#announce-${id}`)), await textOf(page, `#announce-${id}`));
  await shot(page, "desk-1280-sent.png");

  // 7. Every control named; the phone, light and dark.
  await page.goto(`${site}/admin#announcements/write`, { waitUntil: "load" });
  await until(page, () => document.querySelector("[data-add=heading]"), null, 30000);
  const unnamed = await page.evaluate(() => [...document.querySelectorAll('[data-section="announcements"] [data-tab="write"] button, '
    + '[data-section="announcements"] [data-tab="write"] input, [data-section="announcements"] [data-tab="write"] select, '
    + '[data-section="announcements"] [data-tab="write"] textarea')].filter((el) => !el.hidden && el.type !== "file" && el.offsetParent !== null)
    .filter((el) => {
      const name = (el.getAttribute("aria-label") || el.labels?.[0]?.textContent || el.textContent || "").replace(/\s+/g, " ").trim();
      return !name || /^[\s↑↓×]*$/.test(name);
    }).map((el) => el.outerHTML.slice(0, 80)));
  check("7. every control in the Write tab has a name", unnamed.length === 0, JSON.stringify(unnamed));
  await context.close();
  for (const theme of ["light", "dark"]) {
    const at = await open("#announcements/write", { size: "phone", theme, who: owner });
    await at.page.fill('#announce-form [name="title"]', "On a phone");
    await at.page.selectOption("#announce-kind", "picked").catch(() => {});
    await at.page.click("[data-add=heading]");
    await at.page.fill("#announce-blocks > li:nth-child(1) input", "Written on a phone");
    await at.page.click("[data-add=button]");
    await at.page.fill("#announce-blocks > li:nth-child(2) .two label:nth-child(1) input", "Open the studio");
    await at.page.fill("#announce-blocks > li:nth-child(2) .two label:nth-child(2) input", "/app");
    if (theme === "dark") await at.page.click('#announce-scheme [data-scheme="dark"]');
    await at.page.click('#announce-show [data-show="mail"]');
    await until(at.page, () => !document.getElementById("announce-mail-phone")?.hidden, null, 20000);
    await at.page.waitForTimeout(1000);
    const held = await at.page.evaluate(() => ({ doc: document.documentElement.scrollWidth, win: innerWidth,
      phone: document.querySelector("#announce-mail-phone iframe").clientWidth, desk: document.querySelector("#announce-mail-frame iframe").clientWidth,
      hidden: document.getElementById("announce-mail-phone").hidden, said: document.getElementById("announce-mail-said")?.textContent }));
    check(`7. the phone (${theme}): nothing sideways, each frame at its size in its own place`, held.doc <= held.win + 1 && held.phone === 375
      && held.desk === 624, JSON.stringify(held));
    await at.page.evaluate(() => document.getElementById("announce-mail-phone").scrollIntoView());
    await shot(at.page, `desk-390-${theme}.png`, true);
    await at.context.close();
  }
  check("no page errors", errors.length === 0, errors.join("\n"));
} catch (trouble) {
  check(`the flow ran to its end: ${String(trouble?.message || trouble).slice(0, 300)}`, false);
} finally {
  for (const one of made) await deleteAccount(one.kept.email).catch(() => {});
  await browser.close();
}
console.log(failed ? `mail_desk: ${failed} FAILED, ${passed} ok` : `mail_desk: all ok (${passed})`);
process.exit(failed ? 1 : 0);
