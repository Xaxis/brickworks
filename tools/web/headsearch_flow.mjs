// The site's one search, in every page's header (headsearch, 2026-12-06;
// docs/APP_UX14.md block 3), driven as a person uses it.
//
//   node tools/web/headsearch_flow.mjs --url=https://<deployment> [--out=DIR] [--signed-in]
//     [--only=pages,keys,phone,groups,timing,results,recent,a11y,shots] [--lang-pages]
//   (VERCEL_BYPASS / BW_BYPASS in the environment for a protected preview)
//
// What it asks, each read off the page:
//   pages    every page in site_check's list (and Talk, a model's page, its
//            maker's profile, the results page) has the box in its header:
//            at 1280 the field shown, the header one line; at 390 and 360 the
//            magnifier shown, 44 px, and Open the studio and the header still
//            one line, nothing sideways; in each language at 390 and 360;
//            at every width no Cancel, every item on the bar's one row and
//            the last 16 px from the edge; light, and dark on a few
//   keys     "/" puts the cursor in the header's box on a page with no
//            search of its own (/faq), and in the page's own on the gallery;
//            typing in the box on a page scrolled down leaves it where it is
//   phone    at 390 and 360 (and German at 360) the magnifier opens the box
//            across the bar with Cancel (44 px) at its end and the rest
//            hidden, typing offers rows (each 44 px or more), Cancel shuts
//            it and the bar is as it was
//   groups   tests/headsearch_queries.tsv: twenty builders' searches, the
//            first group the one meant and its first row right on 18
//   timing   each of those typed again, its answer kept by the CDN: the time
//            from its last key to its rows, p95 under 150 ms
//   results  Enter opens /search?q= with the groups as tabs, the first the
//            box's first group, and another tab shows its own rows
//   recent   a search made is offered on the next page's empty box, and
//            Clear forgets it
//   a11y     axe on the header with its rows open, and on the results page:
//            nothing serious or critical
//   shots    pictures at 1280, 390 and 360, light, dark and German: the
//            header closed and open, its rows, and the results page
import { launch } from "./browser.mjs";
import { mkdirSync, readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(here, "../..");
const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
if (!args.url) {
  console.error("headsearch_flow: --url is required");
  process.exit(2);
}
const base = String(args.url).replace(/\/+$/, "");
const out = String(args.out || "shots/headsearch");
mkdirSync(out, { recursive: true });
const only = args.only ? new Set(String(args.only).split(",")) : null;
const doing = (part) => !only || only.has(part);
const bypass = process.env.BW_BYPASS || process.env.VERCEL_BYPASS || "";
const headers = bypass && /^https:/.test(base) ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};
const AXE = readFileSync(path.join(here, "axe-core", "axe.min.js"), "utf8");

let passed = 0;
const failures = [];
const check = (ok, what) => {
  if (ok) {
    passed += 1;
    console.log(`  ok    ${what}`);
  } else {
    failures.push(what);
    console.log(`  FAIL  ${what}`);
  }
  return ok;
};

const browser = await launch(args["signed-in"] ? {} : { signedOut: true });
const contextOf = async (width, { dark = false, touch = width < 600 } = {}) => {
  const context = await browser.newContext({
    viewport: { width, height: width < 600 ? 844 : 900 }, deviceScaleFactor: 1, hasTouch: touch, isMobile: touch,
    colorScheme: dark ? "dark" : "light", extraHTTPHeaders: headers,
  });
  // Every layout shift as the page loads, and how much of it the header
  // moved (CLS +0: the box is in the page's own HTML, never added after).
  await context.addInitScript(() => {
    window.__shifts = { all: 0, head: 0 };
    try {
      new PerformanceObserver((list) => {
        for (const one of list.getEntries()) {
          if (one.hadRecentInput) continue;
          window.__shifts.all += one.value;
          if ((one.sources || []).some((s) => s.node?.closest?.(".site-head"))) window.__shifts.head += one.value;
        }
      }).observe({ type: "layout-shift", buffered: true });
    } catch {
      // No layout-shift entries in this browser.
    }
  });
  return context;
};

async function open(context, where) {
  const page = await context.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(String(e.message || e)));
  await page.goto(`${base}${where}`, { waitUntil: "load", timeout: 120000 });
  await page.waitForFunction(() => document.querySelector("form[data-site-search]")?.dataset.started === "yes"
    || !document.querySelector("form[data-site-search]") || !document.querySelector('script[src="/follow.js"]'),
  null, { timeout: 30000 }).catch(() => null);
  page.errors = errors;
  return page;
}

/// The header as drawn: whether it has the box, what shows, and its sizes.
/// Open the studio's lines are the rows its words sit on (the button is
/// 44 px tall on a 24 px line, so its height over its line said 2 for one).
/// Every item the bar shows is on its one row, the last 16 px from the
/// screen's edge (onecta's rule), and Cancel shows only in an open box.
const headerOf = (page) => page.evaluate(() => {
  const form = document.querySelector(".site-head form[data-site-search]");
  const bar = document.querySelector(".site-head .bar");
  const field = form?.querySelector('input[name="q"]');
  const opener = form?.querySelector(".site-search-open");
  const cancel = form?.querySelector(".site-search-close");
  const cta = document.querySelector(".site-head .nav .cta:not(.ghost)");
  const shown = (el) => Boolean(el && el.getClientRects().length && getComputedStyle(el).visibility !== "hidden");
  const box = (el) => (shown(el) ? el.getBoundingClientRect() : null);
  const lines = (el) => {
    if (!box(el)) return 0;
    const range = document.createRange();
    range.selectNodeContents(el);
    return new Set([...range.getClientRects()].filter((r) => r.width > 0).map((r) => Math.round(r.top))).size;
  };
  const items = [...document.querySelectorAll(".site-head .bar > .mark, .site-head .site-search-open, .site-head .site-search > .search,"
    + " .site-head .nav > a, .site-head .nav > details, .site-head .bar > .menu")].filter(shown).map((el) => el.getBoundingClientRect());
  const b = box(bar);
  const width = document.documentElement.clientWidth;
  // The signed-in home's own box in view, which the header's steps back for
  // (site-search.js cede): that box shown in the first screen instead.
  const own = box(document.querySelector(".home-acts > form.find input"));
  // A page whose head has its own search for "/" (the gallery and its tabs,
  // /search) shows that alone, the header's hidden (uxfixM, site.css "One
  // search a page").
  const head = box(document.querySelector('.page-head [role="search"] [aria-keyshortcuts="/"]'));
  return {
    form: Boolean(form), action: form?.getAttribute("action") || "",
    ceded: form?.dataset.ceded === "yes", own: Boolean(own && own.top >= 0 && own.bottom <= innerHeight),
    pageOwn: Boolean(head && head.top >= 0 && head.bottom <= innerHeight),
    field: box(field) ? { w: Math.round(box(field).width), h: Math.round(box(field).height) } : null,
    opener: box(opener) ? { w: Math.round(box(opener).width), h: Math.round(box(opener).height) } : null,
    cancel: box(cancel) ? { w: Math.round(box(cancel).width), h: Math.round(box(cancel).height) } : null,
    bar: Math.round(b?.height || 0), ctaH: Math.round(box(cta)?.height || 0), ctaLines: lines(cta),
    ctaText: cta?.textContent.trim() || "", sideways: document.documentElement.scrollWidth > width + 1,
    oneRow: Boolean(b) && items.every((r) => Math.abs(r.top + r.height / 2 - (b.top + b.height / 2)) <= 2),
    edge: Math.round(width - Math.max(0, ...items.map((r) => r.right))),
  };
});
/// The header closed as it must be at [width]: the box, one row, nothing
/// sideways, no Cancel, Open the studio on one line; from 1100 the field,
/// under it the 44 px magnifier and the last item 16 px from the edge. On
/// the signed-in home, while its own box is in view, the header's stepped
/// back and that box shown instead (one search a screen, sitelane); on a page
/// whose head has its own search for "/", that one alone (uxfixM).
const headerFine = (head, width) => head.form && head.action === "/search" && head.bar <= 61 && !head.sideways
  && head.oneRow && !head.cancel && head.ctaLines === 1 && head.edge >= 15.5
  && (head.ceded ? head.own && !head.field && !head.opener
    : head.pageOwn ? !head.field && !head.opener
    : width >= 1100 ? head.field && head.field.h >= 44 && head.field.w >= 160
      : head.opener && head.opener.w >= 44 && head.opener.h >= 44);

// -- the pages -----------------------------------------------------------------

const PAGES = ["/", "/download", "/gallery", "/changelog", "/compare", "/plans", "/library", "/faq", "/privacy", "/takedown",
  ...["de", "fr", "es"].flatMap((code) => [`/${code}`, ...["download", "plans", "faq", "compare", "gallery", "library"]
    .map((where) => `/${code}/${where}`)]),
  "/profile", "/settings", "/talk", "/search", "/search?q=castle"];
// The gallery's newest model's page and its maker's profile, the server's.
try {
  const reply = await fetch(`${base}/api/share?op=list&page=1&fresh=${Date.now()}`, { headers });
  const first = (await reply.json()).models?.[0];
  if (/^[A-Za-z0-9]{10}$/.test(first?.id || "")) PAGES.push(`/m/${first.id}`);
  if (/^[a-z0-9-]{3,24}$/.test(first?.by?.handle || "")) PAGES.push(`/u/${first.by.handle}`);
} catch {
  console.log("  note  the gallery did not answer: no model's page nor profile checked");
}

if (doing("pages")) {
  console.log("pages: the box in every header");
  // Light over every page; dark over a few in each language (the bar's
  // layout is the theme's too, but its words are not).
  const DARK = ["/", "/faq", "/de", "/fr/faq", "/es", "/search?q=castle"];
  for (const width of [1280, 390, 360]) {
    for (const dark of [false, true]) {
      const context = await contextOf(width, { dark });
      const list = dark ? DARK
        : width === 1280 ? PAGES : PAGES.filter((where) => width === 390 || /^\/(?:(?:de|fr|es)(?:\/|$)|$|faq|talk|m\/)/.test(where));
      const bad = [];
      let headShift = 0;
      for (const where of list) {
        const page = await open(context, where);
        await page.waitForTimeout(300);
        headShift = Math.max(headShift, await page.evaluate(() => window.__shifts?.head || 0));
        const head = await headerOf(page);
        if (!headerFine(head, width)) bad.push(`${where} ${JSON.stringify(head)}`);
        if (page.errors.length) bad.push(`${where} logged ${page.errors[0]}`);
        await page.close();
      }
      const theme = dark ? " dark" : "";
      check(!bad.length, `${width} px${theme}: ${list.length - bad.length}/${list.length} pages show the search, no Cancel, the header on one line`
        + ` with Open the studio on one, 16 px to the edge${bad.length ? `: ${bad.slice(0, 4).join(" | ")}` : ""}`);
      check(headShift === 0, `${width} px${theme}: the header moved nothing as the pages loaded (its layout shift ${headShift.toFixed(4)} at most)`);
      await context.close();
    }
  }
}

// -- "/" -------------------------------------------------------------------------

if (doing("keys")) {
  console.log("keys");
  const context = await contextOf(1280);
  const page = await open(context, "/faq");
  await page.keyboard.press("/");
  const inHeader = await page.evaluate(() => Boolean(document.activeElement?.closest(".site-head form[data-site-search]")));
  check(inHeader, `"/" on /faq puts the cursor in the header's box (${inHeader})`);
  await page.goto(`${base}/gallery`, { waitUntil: "load" });
  await page.waitForTimeout(800);
  await page.keyboard.press("/");
  const own = await page.evaluate(() => document.activeElement?.id || document.activeElement?.tagName);
  check(own === "q", `"/" on /gallery is still the gallery's own search (${own})`);
  // Typed into on a page scrolled down, the box keeps the page where it is:
  // the room html holds for the header (scroll-padding-top) once made the
  // browser scroll up 57 px a key to show the caret (sitelane).
  await page.goto(`${base}/faq`, { waitUntil: "load" });
  await page.waitForTimeout(800);
  const from = await page.evaluate(() => {
    document.documentElement.style.scrollBehavior = "auto";
    scrollTo(0, Math.min(400, document.documentElement.scrollHeight - innerHeight));
    return Math.round(scrollY);
  });
  await page.waitForTimeout(500);
  const at = await page.locator('.site-head input[name="q"]').boundingBox();
  await page.mouse.click(at.x + at.width / 2, at.y + at.height / 2);
  await page.keyboard.type("cas", { delay: 120 });
  await page.waitForTimeout(600);
  const still = await page.evaluate(() => Math.round(scrollY));
  check(from > 0 && still === from, `typing in the header's box on /faq scrolled to ${from} px leaves it at ${still}`);
  await context.close();
}

// -- the twenty -------------------------------------------------------------------

const QUERIES = readFileSync(path.join(ROOT, "tests/headsearch_queries.tsv"), "utf8").split("\n")
  .filter((line) => line.trim() && !line.startsWith("#")).map((line) => {
    const [q, kind, want] = line.split("\t");
    return { q, kind, want: new RegExp(want, "i") };
  });

/// [q] typed into [page]'s box, its last key timed to its own rows.
async function typed(page, q) {
  const field = page.locator('.site-head input[name="q"]');
  if (!(await field.isVisible())) await page.locator(".site-head .site-search-open").click();
  await field.fill(q.slice(0, -1));
  await page.waitForTimeout(250);
  await page.evaluate((want) => {
    window.__asked = { want, at: 0, shown: 0 };
    const list = document.getElementById("site-search-list");
    const seen = () => {
      if (list.dataset.for === want && !window.__asked.shown) window.__asked.shown = performance.now();
    };
    new MutationObserver(seen).observe(list, { attributes: true, childList: true });
    document.querySelector('.site-head input[name="q"]').addEventListener("keydown", () => { window.__asked.at = performance.now(); }, { once: true });
  }, q);
  await page.keyboard.press(q.slice(-1) === " " ? "Space" : q.slice(-1));
  await page.waitForFunction(() => window.__asked.shown > 0, null, { timeout: 15000 }).catch(() => null);
  const said = await page.evaluate(() => ({ ms: window.__asked.shown ? window.__asked.shown - window.__asked.at : null,
    groups: [...document.querySelectorAll('#site-search-list [role="group"]')].map((group) => ({
      kind: group.getAttribute("aria-label"), first: group.querySelector('[role="option"] b')?.textContent || "",
      href: group.querySelector('[role="option"]')?.getAttribute("href") || "" })) }));
  return said;
}

const KIND_WORDS = { builds: "Models", builders: "Builders", sets: "Sets", talk: "Talk", docs: "Docs" };

if (doing("groups") || doing("timing")) {
  console.log("groups and timing: twenty builders' searches");
  const context = await contextOf(1280);
  const page = await open(context, "/faq");
  // Each asked once first, as somebody did before: the CDN keeps it.
  await page.evaluate(async (all) => {
    for (const q of all) {
      for (let i = 0; i < 2; i += 1) await fetch(`/api/share?op=suggest&q=${encodeURIComponent(q)}`).then((r) => r.text()).catch(() => "");
    }
  }, QUERIES.map((one) => one.q));
  const times = [];
  let right = 0;
  const wrong = [];
  for (const one of QUERIES) {
    // A fresh page each: nothing of the last kept in it.
    await page.goto(`${base}/faq`, { waitUntil: "load" });
    await page.waitForFunction(() => document.querySelector("form[data-site-search]")?.dataset.started === "yes", null, { timeout: 30000 });
    const said = await typed(page, one.q);
    if (said.ms !== null) times.push(said.ms);
    const first = said.groups[0];
    const ok = first && first.kind === KIND_WORDS[one.kind] && one.want.test(first.first);
    if (ok) right += 1;
    else wrong.push(`${one.q} → ${first ? `${first.kind}: ${first.first}` : "nothing"}`);
    console.log(`        ${one.q.padEnd(22)} ${said.ms === null ? "  -  " : `${Math.round(said.ms)} ms`.padStart(7)}  ${said.groups.map((g) => `${g.kind}: ${g.first.slice(0, 26)}`).join(" / ")}`);
  }
  if (doing("groups")) check(right >= 18, `${right} of ${QUERIES.length} searches right in the first group (bar 18)${wrong.length ? `: ${wrong.join("; ")}` : ""}`);
  if (doing("timing")) {
    const sorted = [...times].sort((a, b) => a - b);
    const p95 = sorted[Math.min(sorted.length - 1, Math.ceil(sorted.length * 0.95) - 1)];
    const p50 = sorted[Math.floor(sorted.length / 2)];
    check(times.length === QUERIES.length && p95 < 150, `rows within ${Math.round(p95)} ms of the last key at p95 (p50 ${Math.round(p50)} ms, ${times.length} timed; bar 150)`);
  }
  await context.close();
}

// -- the phone -------------------------------------------------------------------

if (doing("phone")) {
  console.log("phone");
  // Open: the field takes the bar with Cancel (a finger's 44 px) at its end,
  // and the mark, Open the studio and Menu hide until it shuts.
  const barNow = (page) => page.evaluate(() => {
    const form = document.querySelector(".site-head form[data-site-search]");
    const field = form.querySelector('input[name="q"]');
    const cancel = form.querySelector(".site-search-close");
    const bar = document.querySelector(".site-head .bar").getBoundingClientRect();
    const seen = (el) => Boolean(el && el.getClientRects().length && getComputedStyle(el).visibility !== "hidden");
    const f = field.getBoundingClientRect();
    const c = seen(cancel) ? cancel.getBoundingClientRect() : null;
    return { open: form.classList.contains("open"), focused: document.activeElement === field,
      across: seen(field) && f.left - bar.left <= 1 && Boolean(c) && c.right >= bar.right - 1 && c.left >= f.right,
      field: Math.round(f.width), cancel: c ? Math.round(c.height) : 0,
      rest: [...document.querySelectorAll(".site-head .bar > .mark, .site-head .nav > .cta, .site-head .bar > .menu")]
        .filter(seen).map((el) => el.className.split(" ")[0] || el.tagName.toLowerCase()) };
  });
  for (const [width, where] of [[390, "/faq"], [360, "/faq"], [360, "/de/faq"]]) {
    const context = await contextOf(width);
    const page = await open(context, where);
    const at = `${width}${where.startsWith("/de") ? " de" : ""}`;
    await page.locator(".site-head .site-search-open").tap();
    const opened = await barNow(page);
    check(opened.open && opened.focused && opened.across && opened.cancel >= 44 && !opened.rest.length,
      `${at}: the magnifier opens the box across the bar, the cursor in it, Cancel ${opened.cancel} px, nothing else shown (${JSON.stringify(opened)})`);
    await page.keyboard.type(where.startsWith("/de") ? "burg" : "castle", { delay: 60 });
    await page.waitForFunction(() => document.getElementById("site-search-list").dataset.for, null, { timeout: 20000 }).catch(() => null);
    const rows = await page.evaluate(() => [...document.querySelectorAll('#site-search-list [role="option"]')]
      .map((one) => Math.round(one.getBoundingClientRect().height)));
    check(rows.length >= 3 && rows.every((h) => h >= 44), `${at}: typing offers ${rows.length} rows, each 44 px or more (${Math.min(...rows)} px the least)`);
    if (width === 390) await page.screenshot({ path: path.join(out, "phone_390_open_light.png") });
    await page.locator(".site-head .site-search-close").tap();
    const after = await barNow(page);
    const head = await headerOf(page);
    check(!after.open && after.rest.length === 3 && headerFine(head, width),
      `${at}: Cancel shuts it, the bar as it was (${JSON.stringify({ open: after.open, rest: after.rest, cancel: head.cancel, oneRow: head.oneRow })})`);
    await context.close();
  }
}

// -- the results page -----------------------------------------------------------

if (doing("results")) {
  console.log("results");
  const context = await contextOf(1280);
  const page = await open(context, "/faq");
  const said = await typed(page, "castle");
  await page.keyboard.press("Enter");
  await page.waitForURL(/\/search\?q=castle$/, { timeout: 30000 }).catch(() => null);
  await page.waitForSelector('[data-search-tabs] [role="tab"]', { timeout: 30000 }).catch(() => null);
  const tabs = await page.evaluate(() => [...document.querySelectorAll('[data-search-tabs] [role="tab"]')]
    .map((tab) => ({ name: tab.firstChild.textContent.trim(), selected: tab.getAttribute("aria-selected") === "true" })));
  check(new URL(page.url()).pathname === "/search" && tabs.length >= 2 && tabs[0].selected && tabs[0].name === said.groups[0]?.kind,
    `Enter opens /search with ${tabs.length} tabs, the first the box's first group (${tabs.map((t) => t.name).join(", ")})`);
  if (tabs.length >= 2) {
    await page.locator('[data-search-tabs] [role="tab"]').nth(1).click();
    const shown = await page.evaluate(() => {
      const panel = [...document.querySelectorAll('[data-search-panels] [role="tabpanel"]')].find((one) => !one.hidden);
      return { id: panel?.id, rows: panel?.querySelectorAll(".search-results li").length || 0 };
    });
    check(shown.rows > 0, `another tab shows its own rows (${shown.id}: ${shown.rows})`);
  }
  await context.close();
}

// -- recent searches ------------------------------------------------------------

if (doing("recent")) {
  console.log("recent");
  const context = await contextOf(1280);
  const page = await open(context, "/search?q=lighthouse");
  await page.waitForSelector('[data-search-tabs] [role="tab"]', { timeout: 30000 }).catch(() => null);
  await page.goto(`${base}/faq`, { waitUntil: "load" });
  await page.waitForFunction(() => document.querySelector("form[data-site-search]")?.dataset.started === "yes");
  await page.locator('.site-head input[name="q"]').focus();
  const kept = await page.evaluate(() => [...document.querySelectorAll("#site-search-list [data-recent] b")].map((b) => b.textContent));
  check(kept[0] === "lighthouse", `the empty box offers the last search first (${kept.join(", ")})`);
  await page.locator("#site-search-list [data-forget]").click();
  const after = await page.evaluate(() => ({ rows: document.querySelectorAll("#site-search-list [data-recent]").length,
    kept: localStorage.getItem("brickworks.search.recent") }));
  check(after.rows === 0 && !after.kept, `Clear forgets them (${JSON.stringify(after)})`);
  await context.close();
}

// -- axe -------------------------------------------------------------------------

async function axe(page, scope) {
  if (!(await page.evaluate(() => Boolean(window.axe)))) await page.evaluate(AXE);
  return page.evaluate(async (scope) => {
    const said = await window.axe.run(scope ? { include: [scope] } : document, {
      runOnly: { type: "tag", values: ["wcag2a", "wcag2aa", "wcag21a", "wcag21aa", "wcag22aa"] }, resultTypes: ["violations"] });
    return said.violations.filter((one) => one.impact === "serious" || one.impact === "critical")
      .map((one) => `${one.id}: ${one.nodes.map((node) => node.target.join(" ")).slice(0, 3).join(", ")}`);
  }, scope);
}

if (doing("a11y")) {
  console.log("a11y");
  for (const [width, dark] of [[1280, false], [1280, true], [390, false]]) {
    const context = await contextOf(width, { dark });
    const page = await open(context, "/faq");
    await typed(page, "castle");
    const header = await axe(page, ".site-head");
    await page.goto(`${base}/search?q=castle`, { waitUntil: "load" });
    await page.waitForSelector('[data-search-tabs] [role="tab"]', { timeout: 30000 }).catch(() => null);
    const results = await axe(page, "main");
    check(!header.length && !results.length, `${width}${dark ? " dark" : ""}: axe serious 0 on the header with its rows and the results (${[...header, ...results].join(" | ") || "none"})`);
    await context.close();
  }
}

// -- pictures --------------------------------------------------------------------

if (doing("shots")) {
  console.log("pictures");
  // At 1280, 390 and 360, light, dark and German: the header closed, open
  // (under 1100: the magnifier pressed, nothing typed), with its rows, and
  // the results page.
  for (const width of [1280, 390, 360]) {
    for (const [dark, lang] of [[false, ""], [true, ""], [false, "de"]]) {
      const context = await contextOf(width, { dark });
      const page = await open(context, lang ? `/${lang}/faq` : "/faq");
      const name = `${width}_${dark ? "dark" : "light"}${lang ? `_${lang}` : ""}`;
      await page.screenshot({ path: path.join(out, `header_${name}.png`), clip: { x: 0, y: 0, width, height: 120 } });
      if (width < 1100) {
        await page.locator(".site-head .site-search-open").tap();
        await page.waitForTimeout(300);
        await page.screenshot({ path: path.join(out, `header_${name}_open.png`), clip: { x: 0, y: 0, width, height: 120 } });
      }
      await typed(page, lang ? "burg" : "castle");
      await page.screenshot({ path: path.join(out, `typed_${name}.png`) });
      await page.goto(`${base}${lang ? `/${lang}` : ""}/search?q=${lang ? "burg" : "castle"}`, { waitUntil: "load" });
      await page.waitForSelector('[data-search-tabs] [role="tab"]', { timeout: 30000 }).catch(() => null);
      await page.waitForTimeout(600);
      await page.screenshot({ path: path.join(out, `results_${name}.png`) });
      await context.close();
    }
  }
  check(true, `pictures in ${out}`);
}

await browser.close();
console.log(`headsearch_flow: ${passed} passed, ${failures.length} failed`);
process.exit(failures.length ? 1 : 0);
