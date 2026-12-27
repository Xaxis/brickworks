// Being seen is told on the site (featuredtell, 2026-12-27; docs/APP_UX16.md
// F7 and unit 8; supabase/featured_notices.sql, api/_notifications.js): the
// bell's newest five and /notifications say "“Harbour Tram” is featured on
// Brickworks today" under the tram, with its picture and the award, its link
// the tram's page; the week's pick told before, read with its model; Show ›
// Achievements keeps them; and in German its own words. At 1280 (light) and
// 390 (dark, a phone), signed in as the stand-in's Sam, nothing sideways and
// no script's error.
//
//   node tools/web/featured_flow.mjs [--out=DIR]
//
// Nothing leaves this machine: the pages are this checkout's web/ and every
// call is answered by design_stand_in.mjs with its noticeGroups (the real
// api/_notifications.js), the tram featured today (state.featured_today), so
// the pictures are of what a maker sees the day it happens. Local only
// (tools/release/preview_checks.sh): a preview's database has no model of a
// person's featured today to show. Pictures in --out.
import { launch } from "./browser.mjs";
import * as stand from "./design_stand_in.mjs";
import { STORAGE_KEY } from "./session.mjs";
import { mkdirSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "../..");
const site = stand.ORIGIN;
const out = path.resolve(String(args.out || "shots/featured"));
mkdirSync(out, { recursive: true });

const TODAY = "“Harbour Tram” is featured on Brickworks today";
const PICK = "“Corner Bakery” was the pick of the week of 5 October";
const GERMAN = "„Harbour Tram“ ist heute der Tagestipp auf Brickworks";

let failed = 0;
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
  return ok;
};
const errors = [];

const browser = await launch({ signedOut: true, quiet: true });

async function context({ width, height, dark, phone }) {
  const made = await browser.newContext({ viewport: { width, height }, colorScheme: dark ? "dark" : "light",
    serviceWorkers: "block", ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
  await stand.serveSite(made, { web: path.join(root, "web"), api: path.join(root, "api"), state: { featured_today: true } });
  const kept = stand.signedInStorage();
  await made.addInitScript(([name, value, access]) => {
    try {
      if (!localStorage.getItem(name)) localStorage.setItem(name, value);
      if (access) sessionStorage.setItem("brickworks.access", access);
    } catch {}
  }, [STORAGE_KEY, JSON.stringify(kept.session), JSON.stringify(kept.access)]);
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

async function until(page, test, what, seconds = 30, arg = null) {
  const end = Date.now() + seconds * 1000;
  for (;;) {
    const value = await page.evaluate(test, arg).catch(() => null);
    if (value) return value;
    if (Date.now() > end) throw new Error(`${what}: not within ${seconds} s`);
    await page.waitForTimeout(300);
  }
}

const sideways = (page) => page.evaluate(() => document.documentElement.scrollWidth > document.documentElement.clientWidth + 1);

/// The bell's newest five as drawn: each row's name, line, link, picture and unread.
const bellRows = (page) => page.evaluate(() => [...document.querySelectorAll(".site-head .bell-menu .menu-latest a")]
  .map((a) => ({ name: a.querySelector("b")?.textContent || "", line: a.querySelector("small")?.textContent || "",
    href: a.getAttribute("href") || "", picture: Boolean(a.querySelector(".pic img")), unread: a.classList.contains("unread"),
    inside: (() => { const r = a.getBoundingClientRect(); return r.left >= 0 && r.right <= innerWidth + 0.5 && r.width > 0; })() })));

/// /notifications' featured rows as drawn: their group, words, link, icon and unread.
const pageRows = (page) => page.evaluate(() => [...document.querySelectorAll("#groups .notice .lines > li[data-kind=featured]")]
  .map((li) => ({ group: li.closest(".notice")?.dataset.model || "", hidden: li.hidden || li.closest(".notice").hidden,
    line: li.querySelector(".what")?.firstChild?.textContent || li.querySelector(".what")?.textContent || "",
    href: li.querySelector("a")?.getAttribute("href") || "", award: (li.querySelector("a > svg.icon use")?.getAttribute("href") || "").endsWith("#award"),
    avatar: Boolean(li.querySelector(".avatar")), unread: li.classList.contains("unread") })));

try {
  for (const look of [{ width: 1280, height: 800, dark: false, phone: false, tag: "1280_light" },
    { width: 390, height: 844, dark: true, phone: true, tag: "390_dark" }]) {
    console.log(`At ${look.width} (${look.dark ? "dark" : "light"})`);
    const made = await context(look);
    const page = await made.newPage();
    listen(page, look.tag);

    // The bell, on any page: its count, then its newest five.
    await page.goto(`${site}/gallery`, { waitUntil: "load" });
    const bell = ".site-head .bell-menu > summary";
    await page.waitForSelector(bell, { state: "visible", timeout: 30000 });
    const label = await page.getAttribute(bell, "aria-label");
    check(`the bell says something new: "${label}"`, /^Notifications, \d+ new$/.test(label || ""));
    await page.click(bell);
    await until(page, () => document.querySelectorAll(".site-head .bell-menu .menu-latest a").length > 0, "the bell's newest five");
    const rows = await bellRows(page);
    const tram = rows.find((row) => row.line === TODAY);
    check(`the bell's newest row: ${rows[0]?.name} · ${rows[0]?.line}`, rows[0] === tram && Boolean(tram));
    if (tram) {
      check(`under the tram, its picture, unread, its link its page (${tram.href})`, tram.name === "Harbour Tram" && tram.picture
        && tram.unread && /\/m\/SamModel01$/.test(tram.href));
      check("inside the window", tram.inside);
    }
    check("nothing sideways with the bell open", !(await sideways(page)));
    await shot(page, `bell_${look.tag}.png`);

    // /notifications: the tram's group first, its line with the award, and the bakery's pick, read.
    await page.goto(`${site}/notifications`, { waitUntil: "load" });
    await until(page, () => document.documentElement.dataset.notifications === "ready", "Notifications drawn");
    const listed = await pageRows(page);
    const today = listed.find((row) => row.line.includes(TODAY));
    const pick = listed.find((row) => row.line.includes(PICK));
    check(`the tram's line: ${today?.line}`, Boolean(today) && today.group === "SamModel01" && !today.hidden);
    if (today) {
      check(`the award, nobody's face, unread, its link the tram's page (${today.href})`, today.award && !today.avatar
        && today.unread && /\/m\/SamModel01$/.test(today.href));
    }
    check(`the bakery's week's pick, told before and read: ${pick?.line}`, Boolean(pick) && pick.group === "SamModel02" && !pick.unread);
    const first = await page.evaluate(() => document.querySelector("#groups .notice")?.dataset.model || "");
    check(`the tram's group first: ${first}`, first === "SamModel01");
    check("nothing sideways", !(await sideways(page)));
    await shot(page, `notifications_${look.tag}.png`);

    // Show › Achievements: a level reached, and a model featured.
    await page.goto(`${site}/notifications?kind=achievements`, { waitUntil: "load" });
    await until(page, () => document.documentElement.dataset.notifications === "ready", "Notifications drawn");
    const kept = (await pageRows(page)).filter((row) => !row.hidden).map((row) => row.group);
    check(`Show › Achievements keeps the featured rows: ${kept.join(", ")}`, kept.includes("SamModel01") && kept.includes("SamModel02"));
    await made.close();
  }

  // In German, its own words.
  console.log("In German, at 1280");
  const german = await context({ width: 1280, height: 800, dark: false, phone: false });
  const page = await german.newPage();
  listen(page, "de");
  await page.goto(`${site}/de/notifications`, { waitUntil: "load" });
  await until(page, () => document.documentElement.dataset.notifications === "ready", "Benachrichtigungen drawn");
  const said = (await pageRows(page)).map((row) => row.line);
  check(`its line in German: ${said[0]}`, said.some((line) => line.includes(GERMAN)));
  await shot(page, "notifications_1280_de.png");
  await german.close();
} catch (trouble) {
  check(`the flow ran: ${String(trouble?.message || trouble).split("\n")[0]}`, false);
} finally {
  await browser.close();
}
check(`no script's error: ${errors.slice(0, 3).join(" | ")}`, errors.length === 0);
console.log(failed ? `featured_flow: ${failed} FAIL` : "featured_flow: 0 FAIL");
process.exit(failed ? 1 : 0);
