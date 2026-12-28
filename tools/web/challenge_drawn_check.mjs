// A month's and a week's challenge page as the server sends it, drawn
// before any script (seorender, 2026-12-27, api/_challenge_page.js), in
// real browsers, signed out:
//
//   node --env-file=.env tools/web/relay_server.mjs 14250 &
//   node --env-file=.env tools/web/challenge_drawn_check.mjs --url=http://127.0.0.1:14250 --out=DIR [--ids=109,739]
//   BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/challenge_drawn_check.mjs --url=<preview> --out=DIR
//
// 1. With scripts off, at 1280 and 390, in English and German: the h1 is the
//    challenge's own title, the brief and its days are said in words, a
//    month's rules (or that it has none), each entry a link to its model's
//    page with its name and a picture with alt, width and height, a week's
//    template a card to its page; no grey bars left; its structured data a
//    BreadcrumbList and an Event with its days, online, at its own address.
//    Pictures of each, full page.
// 2. With scripts on, at the same widths: the head the server drew is the
//    head the script draws, box for box (each within 1 px, the same words but
//    the countdown's ticking boxes), and nothing moves as it loads (the
//    layout shifts no press made, as Chrome's CLS sums them, read 3 s after
//    it is drawn: 0 in the head, the page's at most 0.1).
//
// Read only. Exits 1 on any failure.
import { mkdirSync } from "node:fs";
import path from "node:path";
import { launch } from "./browser.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const BASE = String(args.url || "").replace(/\/+$/, "");
if (!BASE) {
  console.log("challenge_drawn_check: --url=<a local relay or a preview>");
  process.exit(2);
}
const OUT = path.resolve(String(args.out || "/tmp/challenge_drawn"));
mkdirSync(OUT, { recursive: true });
const headers = process.env.BW_BYPASS ? { "x-vercel-protection-bypass": process.env.BW_BYPASS } : {};
const api = async (where) => {
  const answer = await fetch(`${BASE}${where}`, { headers });
  return answer.ok ? answer.json() : null;
};

let passed = 0;
let failed = 0;
const check = (what, ok, detail = "") => {
  if (ok) passed += 1;
  else failed += 1;
  console.log(`  ${ok ? "PASS" : "FAIL"}  ${what}${detail ? ` (${detail})` : ""}`);
};

// The pages: the month the hub shows and a week, else those asked for.
let ids = String(args.ids || "").split(",").map(Number).filter((id) => id > 0);
if (!ids.length) {
  const hub = await api("/api/people?op=challenge");
  const sitemap = await (await fetch(`${BASE}/sitemaps/challenges.xml`, { headers })).text();
  const mapped = [...sitemap.matchAll(/\/challenge\?id=(\d+)</g)].map((m) => Number(m[1]));
  const month = hub?.challenge?.id || mapped[0];
  let week = hub?.prompt_now?.id || 0;
  for (const id of mapped) {
    if (week) break;
    if ((await api(`/api/people?op=challenge&id=${id}`))?.prompt) week = id;
  }
  ids = [month, week].filter(Boolean);
}
console.log(`pages: ${ids.map((id) => `/challenge?id=${id}`).join(", ")}`);

const browser = await launch({ signedOut: true, quiet: true });
const errors = [];
const WIDTHS = [[1280, 800, false], [390, 844, true]];
// What a head is made of, each read by its id: its box and its words.
const HEAD = ["crumbs", "status", "eyebrow", "title", "brief", "beside", "judge", "rules-part", "enter", "start", "share",
  "to-hub", "enter-note", "clock-h", "countdown", "days", "reach", "rounds", "numbers"];

for (const id of ids) {
  const answer = await api(`/api/people?op=challenge&id=${id}`);
  const item = answer?.prompt || answer?.challenge;
  if (!item) {
    check(`challenge ${id} answers its API`, false);
    continue;
  }
  const week = Boolean(answer.prompt);
  for (const lang of ["en", "de"]) {
    const at = `${BASE}${lang === "en" ? "" : `/${lang}`}/challenge?id=${id}`;
    const title = (lang !== "en" && item.words?.[lang]?.title) || item.title;
    const brief = (lang !== "en" && item.words?.[lang]?.brief) || item.brief;
    for (const [width, height, phone] of WIDTHS) {
      const label = `${week ? "week" : "month"} ${id} ${lang} ${width}`;
      // 1. Scripts off: what a crawler and a reader without them get.
      const off = await browser.newContext({ viewport: { width, height }, javaScriptEnabled: false, extraHTTPHeaders: headers,
        ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
      const bare = await off.newPage();
      await bare.goto(at, { waitUntil: "load" });
      const read = await bare.evaluate(() => {
        const text = (el) => (el?.textContent || "").replace(/\s+/g, " ").trim();
        const seen = (el) => Boolean(el && el.getClientRects().length && getComputedStyle(el).visibility !== "hidden");
        const data = [...document.querySelectorAll('script[type="application/ld+json"]')].map((one) => {
          try { return JSON.parse(one.textContent); } catch { return null; }
        });
        const nodes = data.flatMap((one) => (one?.["@graph"] ? one["@graph"] : [one])).filter(Boolean);
        const cards = [...document.querySelectorAll("#groups article.model, #prompt-cards article.model, #winner-cards article.model")]
          .filter(seen).map((card) => ({ href: card.querySelector("a.open")?.getAttribute("href") || "", name: text(card.querySelector("a.open b")),
            img: card.querySelector("img") ? { alt: card.querySelector("img").getAttribute("alt"), w: card.querySelector("img").getAttribute("width"),
              h: card.querySelector("img").getAttribute("height") } : null }));
        const template = document.querySelector("#prompt-template-card article.model");
        return { h1: [...document.querySelectorAll("h1")].map(text), brief: text(document.getElementById("brief")),
          briefSeen: seen(document.getElementById("brief")), days: text(document.getElementById("days")),
          rules: [...document.querySelectorAll("#rules li")].map(text), noRules: seen(document.getElementById("no-rules")),
          bones: document.querySelectorAll(".challenge-top .bone").length, cards,
          template: template && seen(template) ? template.querySelector("a.open")?.getAttribute("href") || "" : null,
          types: nodes.map((node) => node["@type"]), event: nodes.find((node) => node["@type"] === "Event") || null,
          canonical: document.querySelector('link[rel="canonical"]')?.href || "" };
      });
      await bare.screenshot({ path: path.join(OUT, `${week ? "week" : "month"}-${id}-${lang}-${width}-noscript.png`), fullPage: true });
      await off.close();
      check(`${label}, scripts off: one h1, the challenge's title`, read.h1.length === 1 && read.h1[0] === title.replace(/\s+/g, " ").trim(),
        read.h1.join(" | "));
      check(`${label}, scripts off: its brief in words, shown`, read.briefSeen && read.brief === brief.replace(/\s+/g, " ").trim() && !read.bones,
        read.brief.slice(0, 60));
      check(`${label}, scripts off: its days`, /\d{4}/.test(read.days), read.days);
      if (!week) {
        const rules = [item.rules?.most_parts, item.rules?.set, item.rules?.tested].filter(Boolean).length;
        check(`${label}, scripts off: its rules in words`, rules ? read.rules.length === rules : read.noRules, read.rules.join("; ") || "no rules but the brief");
      }
      const entries = week ? (item.entries || []) : (item.groups || []).filter((one) => one.way === "hand").flatMap((one) => one.entries || []);
      check(`${label}, scripts off: each entry a card to its model, named, its picture with alt and size`,
        read.cards.length === Math.min(entries.length, 24) && read.cards.every((card) => /\/m\/[A-Za-z0-9]{10}$/.test(card.href) && card.name
          && (!card.img || (card.img.alt && card.img.w && card.img.h))), `${read.cards.length} of ${entries.length}`);
      if (week) check(`${label}, scripts off: the template a card to its page`, item.template?.id ? read.template?.endsWith(`/m/${item.template.id}`) : read.template === null,
        read.template || "none");
      const event = read.event;
      check(`${label}: structured data, a BreadcrumbList and an Event online at its own address`, read.types.includes("BreadcrumbList") && event
        && event.startDate === String(item.starts_on).slice(0, 10) && event.endDate === String(item.ends_on).slice(0, 10)
        && event.location?.["@type"] === "VirtualLocation" && event.url === read.canonical && event.name === title.trim(),
      `${read.types.join(", ")}; ${event?.startDate} to ${event?.endDate}`);

      // 2. Scripts on: the head the server drew is the one the script draws.
      const on = await browser.newContext({ viewport: { width, height }, extraHTTPHeaders: headers,
        ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
      await on.addInitScript((names) => {
        const shifts = [];
        window.__shifts = shifts;
        try {
          new PerformanceObserver((list) => {
            for (const entry of list.getEntries()) {
              if (!entry.hadRecentInput) shifts.push({ at: entry.startTime, value: entry.value,
                head: (entry.sources || []).some((s) => (s.node?.nodeType === 1 ? s.node : s.node?.parentElement)?.closest?.(".challenge-head")),
                from: (entry.sources || []).map((s) => s.node?.id || s.node?.className || s.node?.nodeName || "?").join(" ") });
            }
          }).observe({ type: "layout-shift", buffered: true });
        } catch {}
        // The head as the server drew it, read before the script's answer comes.
        window.__head = (when) => Object.fromEntries(names.map((one) => {
          const el = document.getElementById(one);
          const box = el && el.getClientRects().length ? el.getBoundingClientRect() : null;
          return [one, { box: box ? [box.x, box.y, box.width, box.height].map((v) => Math.round(v)) : null,
            text: one === "countdown" ? "" : (el?.textContent || "").replace(/\s+/g, " ").trim(), when }];
        }));
        document.addEventListener("DOMContentLoaded", () => {
          window.__before = document.documentElement.dataset.challenge ? null : window.__head("before");
        });
      }, HEAD);
      const live = await on.newPage();
      live.on("pageerror", (e) => errors.push(`${label}: ${String(e).slice(0, 200)}`));
      await live.goto(at, { waitUntil: "domcontentloaded" });
      await live.waitForFunction(() => document.documentElement.dataset.challenge, null, { timeout: 30000 });
      await live.waitForTimeout(3000);
      const after = await live.evaluate(() => ({ before: window.__before, after: window.__head("after"), shifts: window.__shifts }));
      await live.screenshot({ path: path.join(OUT, `${week ? "week" : "month"}-${id}-${lang}-${width}-drawn.png`), fullPage: false });
      await on.close();
      const moved = after.before ? HEAD.filter((one) => {
        const [a, b] = [after.before[one], after.after[one]];
        if (!a.box !== !b.box) return true;
        if (a.box && a.box.some((v, i) => Math.abs(v - b.box[i]) > 1)) return true;
        return a.text !== b.text;
      }) : ["(the head was drawn before it could be read)"];
      check(`${label}, scripts on: the server's head is the script's, box for box and word for word`, !moved.length,
        moved.map((one) => `${one}: ${JSON.stringify(after.before?.[one])} -> ${JSON.stringify(after.after[one])}`).join("; ").slice(0, 600));
      let best = 0;
      let burst = 0;
      let first = 0;
      let last = -Infinity;
      for (const s of after.shifts) {
        if (s.at - last > 1000 || s.at - first > 5000) {
          burst = 0;
          first = s.at;
        }
        burst += s.value;
        last = s.at;
        best = Math.max(best, burst);
      }
      const head = after.shifts.filter((s) => s.head);
      check(`${label}, scripts on: nothing in the head moves as it loads, the page at most 0.1`, !head.length && best <= 0.1,
        `CLS ${best.toFixed(3)}; ${after.shifts.map((s) => `${s.value.toFixed(3)} ${s.from}`).join(", ") || "no shifts"}`);
    }
  }
}
await browser.close();
for (const one of errors) check("no script error", false, one);
console.log(`${failed ? "FAIL" : "PASS"}: ${passed} passed, ${failed} failed (pictures in ${OUT})`);
process.exit(failed ? 1 : 0);
