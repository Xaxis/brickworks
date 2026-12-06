// One name and one yellow button for the studio, on the site's six most
// visited pages (onecta, docs/APP_UX13.md unit 8):
//
// flows_for: web/_shell.html web/betabar.js web/model-page.js web/site.css web/index.html web/landing.js web/home-feed.js web/gallery.html api/share.js tools/docs_site.py
//
//   node tools/web/primary_flow.mjs [--root=DIR] [--out=DIR] [--only=home,gallery,model,person,talk,docs,de]
//                                   [--widths=390,1280] [--themes=light,dark]
//   BW_BYPASS=$VERCEL_BYPASS node tools/web/primary_flow.mjs --url=<deployment> [--out=DIR]
//
// uxplan13 (2026-12-05) found three names for one door ("Open the app",
// "Start building, free", "Open in the studio"), three or four yellow
// buttons on one phone screen, and the beta's bar reading like a debug
// strip of three pills across the first 48 px of every phone page. For the
// home, the gallery, a model's page, a profile, Talk and the docs (and
// the German home once), at 390 and 1280, light and dark, signed out and
// in, it fails:
//
//   a screen with more than one yellow button, the page scrolled a screen
//     at a time from its top to its end (tools/web/yellows.mjs);
//   a header whose way into the studio is not "Open the studio" in the
//     page's language;
//   a link or button that names the studio any other way ("Open the
//     app", "Start building", "Open in Brickworks", "Open Brickworks");
//   the beta's bar holding more than 32 px at the page's top, or, on a
//     phone, not at the page's foot, after the footer, where it holds
//     none of the first screen.
//
// With no --url nothing leaves this machine: the stand-in
// (design_stand_in.mjs) serves --root's web/ and api/ and answers every
// call, the beta open. Pictures of each page's first screen in --out.
import { launch } from "./browser.mjs";
import * as stand from "./design_stand_in.mjs";
import { onDeployment, until, visit } from "./site_pages.mjs";
import { yellowScreens } from "./yellows.mjs";
import { mkdirSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(String(args.root || path.resolve(here, "../..")));
const web = path.join(root, "web");
const api = path.join(root, "api");
const remote = args.url ? String(args.url).replace(/\/+$/, "").replace(/\/app$/, "") : "";
const base = remote || stand.ORIGIN;
const out = args.out ? path.resolve(String(args.out)) : "";
if (out) mkdirSync(out, { recursive: true });
const widths = String(args.widths || "390,1280").split(",").map(Number);
const themes = String(args.themes || "light,dark").split(",");
const only = args.only ? String(args.only).split(",") : null;
const bypass = process.env.BW_BYPASS || process.env.VERCEL_BYPASS || "";
const headers = remote && bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};

/// The studio's one name, as its door says it in each language (web/_lang).
export const DOOR = { en: "Open the studio", de: "Studio öffnen", fr: "Ouvrir le studio", es: "Abrir el estudio" };
/// The names the studio was also called, which no link or button says now.
export const RETIRED = [/\bOpen the app\b/i, /\bStart building\b/i, /\bOpen in Brickworks\b/i, /\bOpen Brickworks\b/i,
  /\bApp öffnen\b/i, /\bIn Brickworks öffnen\b/i, /\bJetzt bauen\b/i, /\bFang an zu bauen\b/i,
  /\bOuvrir l[’']application\b/i, /\bAbrir la aplicación\b/i];

const PAGES = [
  // The feed's first posts in (web/landing.js puts them where the skeletons were).
  { name: "home", path: "/", ready: (page) => until(page, () => document.querySelector("#stream > .post:not(.skeleton)"), 15000) },
  { name: "gallery", path: "/gallery", ready: (page) => until(page, () => document.querySelectorAll("#models .model").length > 0, 15000) },
  // The stand-in's model and builder; a deployment has neither (local).
  { name: "model", path: `/m/${stand.MODEL_ID}`, local: true },
  { name: "person", path: `/u/${stand.HANDLE}`, local: true },
  { name: "talk", path: "/talk" },
  { name: "docs", path: "/docs" },
  { name: "de", path: "/de", lang: "de", ready: (page) => until(page, () => document.querySelector("#stream > .post:not(.skeleton)"), 15000) },
];

let passed = 0;
let failed = 0;
const check = (what, ok) => {
  if (ok) passed += 1;
  else failed += 1;
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  return ok;
};

/// The header's way into the studio, the page's links and buttons that name
/// the studio another way, and where the beta's bar is and what room it
/// holds at the top. Runs in the page.
function readPage() {
  const shown = (el) => el.getClientRects().length > 0 && getComputedStyle(el).visibility !== "hidden";
  const door = [...document.querySelectorAll(".site-head .nav a.cta, .site-head .bar > a.cta")].find(shown);
  const words = (el) => (el.innerText || el.textContent || "").replace(/\s+/g, " ").trim();
  const named = [...document.querySelectorAll("a, button, summary")].filter(shown).map((el) => words(el) || el.getAttribute("aria-label") || "")
    .filter(Boolean);
  const bar = document.getElementById("beta-bar");
  const foot = document.querySelector(".site-foot");
  const box = bar?.getBoundingClientRect();
  // The door's lines: one in every language (the bar's mark gives way first).
  let lines = 0;
  if (door) {
    const range = document.createRange();
    range.selectNodeContents(door);
    lines = new Set([...range.getClientRects()].filter((r) => r.width).map((r) => Math.round(r.top))).size;
  }
  return {
    lang: document.documentElement.lang || "en",
    door: door ? words(door) : null,
    lines,
    named,
    bar: bar ? {
      top: Math.round(box.top + scrollY), height: Math.round(box.height),
      afterFoot: Boolean(foot) && Boolean(foot.compareDocumentPosition(bar) & Node.DOCUMENT_POSITION_FOLLOWING)
        && box.top + scrollY >= foot.getBoundingClientRect().bottom + scrollY - 1,
    } : null,
    room: document.documentElement.hasAttribute("data-betabar") ? Math.round(parseFloat(getComputedStyle(document.body).paddingTop) || 0) : 0,
  };
}

console.log(`primary flow: ${remote || `${root} (its web/ and api/, served here)`}`);
let remoteDb = "";
if (remote) remoteDb = await onDeployment([], remote, headers).catch(() => "");
const browser = await launch({ signedOut: true });
try {
  for (const one of PAGES) {
    if ((only && !only.includes(one.name)) || (remote && one.local)) continue;
    // On a deployment signed out only: no session of the stand-in's there.
    for (const signedIn of one.name === "de" || remote ? [false] : [false, true]) {
      for (const width of widths) {
        for (const theme of one.name === "de" ? [themes[0]] : themes) {
          const who = signedIn ? "in" : "out";
          const label = `${one.name} ${width} ${theme} ${who}`;
          const context = await visit(browser, { ...one }, { width, theme, signedIn, web, api, remote, headers, remoteDb });
          const page = await context.newPage();
          try {
            await page.goto(base + one.path, { waitUntil: "load", timeout: 60000 });
            if (one.ready && !(await one.ready(page))) check(`${label}: drawn`, false);
            // The beta's bar comes with the server's answer (web/betabar.js).
            await until(page, () => document.querySelector("#beta-bar.shown"), 5000);
            await page.waitForTimeout(400);
            const said = await page.evaluate(readPage);
            const lang = one.lang || said.lang.slice(0, 2) || "en";
            const { worst } = await yellowScreens(page);
            check(`${label}: at most one yellow button a screen (${worst.names.length}${worst.names.length ? ` at ${worst.at} px: ${worst.names.join(", ")}` : ""})`,
              worst.names.length <= 1);
            check(`${label}: the header's way in says "${said.door}"`, said.door === DOOR[lang]);
            // Under 360 px the cube, the search's magnifier and Menu leave its
            // words no room for one line (site.css, headsearch2).
            check(`${label}: on one line (${said.lines})`, said.lines === 1 || width < 360);
            const other = [...new Set(said.named.filter((words) => RETIRED.some((name) => name.test(words))))];
            check(`${label}: nothing names the studio another way${other.length ? `: ${other.slice(0, 4).join(" | ")}` : ""}`, !other.length);
            if (said.bar) {
              const phone = width < 600;
              check(`${label}: the beta's bar holds ${said.room} px of the top${phone ? `, and is at the page's foot (${said.bar.afterFoot})` : ` (${said.bar.height} px high)`}`,
                phone ? said.room === 0 && said.bar.afterFoot : said.room <= 32 && said.bar.height <= 32);
            } else {
              check(`${label}: the beta's bar, open in the stand-in, is there`, Boolean(remote));
            }
            if (out) {
              await page.evaluate(() => scrollTo(0, 0));
              await page.waitForTimeout(150);
              await page.screenshot({ path: path.join(out, `${one.name}_${width}_${theme}_${who}.png`), timeout: 60000 });
              // On a phone the beta's bar is the page's last line: its foot too.
              if (said.bar && width < 600) {
                await page.evaluate(() => scrollTo(0, document.documentElement.scrollHeight));
                await page.waitForTimeout(150);
                await page.screenshot({ path: path.join(out, `${one.name}_${width}_${theme}_${who}_foot.png`), timeout: 60000 });
              }
            }
          } catch (trouble) {
            check(`${label}: visited (${String(trouble).split("\n")[0]})`, false);
          } finally {
            await context.close();
          }
        }
      }
    }
  }
} finally {
  await browser.close();
}
console.log(`\nprimary flow: ${passed} passed, ${failed} failed`);
process.exit(failed || !passed ? 1 : 0);
