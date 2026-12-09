// Keeping a collection in the gallery (collect1, 2026-12-09, the owner:
// "users can easily browse the gallery and add which sets and minifigures
// ... they have in their personal collections ... highly intuitive and
// searchable"), in a real browser, against a local relay or a deployment.
//
//   node --env-file=.env tools/web/relay_server.mjs 15261 &
//   node --env-file=.env tools/web/sitecollection_flow.mjs --url=http://127.0.0.1:15261 --out=DIR
//   BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/sitecollection_flow.mjs --url=<preview> --out=DIR
//
//   1. Signed out, /minifigures: a page of 48 minifigures, each card its
//      picture or outline, its name, I have it and Want; typing "luke" in the
//      gallery's search narrows it as typed; the Star Wars pill narrows it
//      again; I have it asks to sign in first.
//   2. A throwaway account (a Resend test address, its session minted here):
//      I have it on a minifigure, then + makes it two (− 2 + shown); Want on
//      it; on a set (10497-1, Galaxy Explorer), I have it and Want.
//   3. The round trip: GET /api/collection holds the minifigure as the app's
//      My collection keeps a figure ({set: "fig-…", fig: true, name, qty 2})
//      and the set; written to DIR/collection.json for the app's reader
//      (src/dev/collect1_probe.gd).
//   And the Minifigures tab at 1280 light and 390 dark, signed in.
//   4. The profile's Collection tab: its totals (a set, its minifigures and
//      the one had), the cards by theme with the same controls, I want with
//      the set wanted; at 1280 and 390, dark and light.
//   The account is deleted at the end. Fails too when a script error
//   reaches the console. Pictures in DIR.
import { mkdirSync, writeFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
import path from "node:path";
import { launch } from "./browser.mjs";
import { deleteAccount, mintSession, STORAGE_KEY } from "./session.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = String(args.url || "http://127.0.0.1:15261").replace(/\/+$/, "").replace(/\/app$/, "");
const out = path.resolve(String(args.out || "shots/collection"));
mkdirSync(out, { recursive: true });
const bypass = process.env.BW_BYPASS || "";
const headers = bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};
const email = `delivered+bw-collect-${randomBytes(4).toString("hex")}@resend.dev`;
const SET = "10497-1";

let failed = 0;
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
  return ok;
};
const errors = [];
const browser = await launch({ signedOut: true });

async function context({ as = null, width = 1280, height = 860, dark = true } = {}) {
  const phone = width < 600;
  const made = await browser.newContext({ viewport: { width, height }, extraHTTPHeaders: headers,
    colorScheme: dark ? "dark" : "light", isMobile: phone, hasTouch: phone, deviceScaleFactor: phone ? 2 : 1 });
  await made.addInitScript((theme) => { try { localStorage.setItem("theme", theme); } catch {} }, dark ? "dark" : "light");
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
    if (/SCRIPT ERROR|Content Security Policy|Refused to/.test(m.text())) errors.push(`${who}: ${m.text().slice(0, 220)}`);
  });
}

const shot = async (page, name) => {
  await page.waitForFunction(() => document.getAnimations().every((one) => one.playState !== "running"
    || one.effect?.getTiming().iterations === Infinity), null, { timeout: 3000 }).catch(() => null);
  // Every picture in view drawn first: a card's picture still on its way
  // (the store slow to answer) is a blank frame in the picture, not a fault.
  await page.waitForFunction(() => [...document.images].filter((one) => {
    const box = one.getBoundingClientRect();
    return box.bottom > 0 && box.top < innerHeight && box.width > 0;
  }).every((one) => one.complete), null, { timeout: 20000 }).catch(() => null);
  await page.screenshot({ path: path.join(out, name), timeout: 90000 })
    .catch((trouble) => console.log(`  --    no picture ${name}: ${String(trouble).split("\n")[0]}`));
};

async function until(page, test, what, seconds = 30, arg = null) {
  const end = Date.now() + seconds * 1000;
  for (;;) {
    const value = await page.evaluate(test, arg).catch(() => null);
    if (value) return value;
    if (Date.now() > end) throw new Error(`${what}: not within ${seconds} s`);
    await page.waitForTimeout(250);
  }
}

const cards = (page, which = ".model.fig") => page.evaluate((sel) => [...document.querySelectorAll(`#models ${sel}`)].map((card) => ({
  fig: card.dataset.fig || "", name: card.querySelector(".open b")?.textContent || "",
  have: card.querySelector("[data-keep-main]")?.getAttribute("aria-label") || "",
  want: card.querySelector("[data-keep-want]")?.getAttribute("aria-label") || "",
})), which);

let session = null;
try {
  // 1. Signed out.
  {
    const made = await context();
    const page = await made.newPage();
    listen(page, "signed out");
    await page.goto(`${site}/minifigures`, { waitUntil: "domcontentloaded" });
    await until(page, () => document.documentElement.dataset.figs === "ready" && document.querySelectorAll("#models .model.fig").length,
      "the minifigures", 60);
    const first = await cards(page);
    check(`/minifigures opens on its tab with a page of 48 minifigures: ${first.length}`, first.length === 48);
    check(`each card says I have and I want its own name: "${first[0]?.have}", "${first[0]?.want}"`,
      first.every((one) => one.have.startsWith("I have ") && one.want.startsWith("I want ") && one.have.length > 7));
    check(`the Minifigures tab is marked: ${await page.getAttribute('#tabs [data-tab="figs"]', "aria-current")}`,
      (await page.getAttribute('#tabs [data-tab="figs"]', "aria-current")) === "page");
    await shot(page, "browse_1280_dark.png");
    const started = Date.now();
    await page.click("#q");
    await page.keyboard.type("luke", { delay: 60 });
    await until(page, () => [...document.querySelectorAll("#models .model.fig .open b")].length
      && [...document.querySelectorAll("#models .model.fig .open b")].every((b) => /luke/i.test(b.title || b.textContent)), "Luke's cards", 20);
    const typed = Date.now() - started;
    const lukes = await cards(page);
    check(`typing "luke" narrows it as typed: ${lukes.length} cards, every one a Luke, in ${typed} ms from the first key`,
      lukes.length > 3 && lukes.every((one) => /luke/i.test(one.name)));
    check(`the address keeps the words: ${new URL(page.url()).search}`, new URL(page.url()).searchParams.get("q") === "luke");
    await shot(page, "search_1280_dark.png");
    await page.click('#fig-themes [data-pick="Star Wars"]');
    await until(page, () => document.querySelector('#fig-themes [data-pick="Star Wars"]')?.getAttribute("aria-pressed") === "true"
      && document.documentElement.dataset.browse === "ready", "the Star Wars pill", 20);
    const said = await page.textContent("#found-said");
    check(`the Star Wars pill narrows it again: "${said}"`, /minifigure/.test(said || "") && new URL(page.url()).searchParams.get("theme") === "Star Wars");
    await shot(page, "filter_1280_dark.png");
    await page.click("#models .model.fig [data-keep-main]");
    const asked = await until(page, () => [...document.querySelectorAll("dialog")].some((d) => d.open), "the sign-in dialog", 15).catch(() => false);
    check("signed out, I have it asks to sign in first", Boolean(asked));
    await shot(page, "signed_out_1280_dark.png");
    await made.close();
  }

  // 2. Signed in: a minifigure and a set kept.
  session = await mintSession(email);
  for (const [width, height, dark, tag] of [[1280, 860, true, "1280_dark"], [390, 844, false, "390_light"]]) {
    const made = await context({ as: session, width, height, dark });
    const page = await made.newPage();
    listen(page, `signed in ${tag}`);
    if (tag === "1280_dark") {
      await page.goto(`${site}/minifigures?q=luke%20skywalker&theme=Star%20Wars`, { waitUntil: "domcontentloaded" });
      await until(page, () => document.documentElement.dataset.figs === "ready" && document.querySelector("#models .model.fig .keep.have"),
        "the minifigures, signed in", 60);
      const card = "#models .model.fig:first-of-type";
      const fig = await page.getAttribute(card, "data-fig");
      await page.click(`${card} [data-keep-main]`);
      await until(page, (sel) => document.querySelector(`${sel} .keep.have`)?.hasAttribute("data-had"), "had", 20, card);
      await page.click(`${card} [data-keep-step="1"]`, { timeout: 10000 }).catch(async (trouble) => {
        await shot(page, "failed_step.png");
        writeFileSync(path.join(out, "card_failed.html"), await page.evaluate((sel) => `${document.querySelectorAll(sel).length} `
          + `${getComputedStyle(document.querySelector(`${sel} [data-keep-step="1"]`)).display} ${JSON.stringify(document.querySelector(`${sel} [data-keep-step="1"]`).getBoundingClientRect())}`
          + ` ${document.querySelector(sel)?.outerHTML || "none"}`, card));
        writeFileSync(path.join(out, "step_error.txt"), String(trouble?.message || trouble));
        throw trouble;
      });
      await until(page, (sel) => document.querySelector(`${sel} .n-shown`)?.textContent === "2", "two of it", 20, card);
      check(`I have it on ${fig}, then +: the card says 2 (${await page.textContent(`${card} .n-shown`)})`, true);
      await page.click(`${card} [data-keep-want]`);
      const wanted = await until(page, (sel) => document.querySelector(`${sel} [data-keep-want]`)?.getAttribute("aria-pressed") === "true",
        "wanted", 10, card).catch(() => false);
      // Before supabase/wanted_figs.sql is applied the database has no table
      // for it, and the press is put back with words: said, not failed here.
      await page.waitForTimeout(1500);
      const kept = await page.getAttribute(`${card} [data-keep-want]`, "aria-pressed");
      console.log(`  --    I want it on ${fig}: ${kept === "true" ? "kept" : "put back (wanted_figs.sql not applied here?)"}`);
      await shot(page, `add_fig_${tag}.png`);
      writeFileSync(path.join(out, "fig.txt"), `${fig}\n${kept}\n`);
      await page.goto(`${site}/library?q=${SET.split("-")[0]}`, { waitUntil: "domcontentloaded" });
      await until(page, (set) => document.querySelector(`#models .keep.have[data-keep="set:${set}"]`), "the set's card", 60, SET);
      const holder = `#models .keep.have[data-keep="set:${SET}"]`;
      await page.click(`${holder} [data-keep-main]`);
      await until(page, (sel) => document.querySelector(sel)?.hasAttribute("data-had"), "the set had", 20, holder);
      await page.click(`${holder} [data-keep-want]`);
      await until(page, (sel) => document.querySelector(`${sel} [data-keep-want]`)?.getAttribute("aria-pressed") === "true", "the set wanted", 20, holder);
      check(`I have it and Want on ${SET}'s card`, true);
      await shot(page, `add_set_${tag}.png`);
    } else {
      await page.goto(`${site}/minifigures?q=luke%20skywalker&theme=Star%20Wars`, { waitUntil: "domcontentloaded" });
      await until(page, () => document.querySelector("#models .model.fig .keep.have[data-had]"), "the minifigure had, on a phone", 60);
      const fits = await page.evaluate(() => [...document.querySelectorAll("#models .model.fig")].slice(0, 4).every((card) => {
        const box = card.getBoundingClientRect();
        return [...card.querySelectorAll(".keep.have > *")].filter((one) => one.offsetParent).every((one) => {
          const it = one.getBoundingClientRect();
          return it.left >= box.left - 0.5 && it.right <= box.right + 0.5;
        });
      }));
      check("on a 390 phone every card's controls are inside the card", fits);
      await shot(page, `add_fig_${tag}.png`);
    }
    await made.close();
  }

  // The Minifigures tab, signed in, in the other theme at each width.
  for (const [width, height, dark, tag] of [[1280, 860, false, "1280_light"], [390, 844, true, "390_dark"], [390, 844, false, "390_light"]]) {
    const made = await context({ as: session, width, height, dark });
    const page = await made.newPage();
    listen(page, `browse ${tag}`);
    await page.goto(`${site}/minifigures?theme=Star%20Wars`, { waitUntil: "domcontentloaded" });
    await until(page, () => document.documentElement.dataset.figs === "ready" && document.querySelector("#models .model.fig .keep.have"),
      `the minifigures ${tag}`, 60);
    await page.waitForTimeout(800);
    await shot(page, `browse_${tag}.png`);
    if (!dark) {
      // The box's words inside the box; on a phone the shown tab inside its strip, two cards a row.
      const phone = await page.evaluate(() => {
        const tab = document.querySelector('[data-tab][aria-current="page"]');
        let scroller = tab?.parentElement;
        while (scroller && scroller !== document.body && scroller.scrollWidth <= scroller.clientWidth) scroller = scroller.parentElement;
        const seen = scroller && scroller !== document.body ? scroller.getBoundingClientRect() : { left: 0, right: innerWidth };
        const strip = { left: Math.max(0, seen.left), right: Math.min(innerWidth, seen.right) };
        const at = tab?.getBoundingClientRect();
        const box = document.querySelector("#q");
        const cards = [...document.querySelectorAll("#models .model.fig")].slice(0, 2).map((one) => one.getBoundingClientRect().top);
        const line = document.createElement("span");
        if (box) {
          const style = getComputedStyle(box);
          Object.assign(line.style, { font: style.font, position: "absolute", visibility: "hidden", whiteSpace: "pre" });
          line.textContent = box.placeholder;
          document.body.append(line);
        }
        const room = box ? box.clientWidth - parseFloat(getComputedStyle(box).paddingLeft) - parseFloat(getComputedStyle(box).paddingRight) : 0;
        const said = { tab: tab?.textContent.trim(), inside: !!(at && strip && at.left >= strip.left - 1 && at.right <= strip.right + 1),
          placeholder: box?.placeholder, fits: !!box && line.getBoundingClientRect().width <= room, two: cards.length === 2 && Math.abs(cards[0] - cards[1]) < 2 };
        line.remove();
        return said;
      });
      check(`at ${width} the search box's words fit it whole: "${phone.placeholder}"`, phone.fits
        && phone.placeholder === (width < 600 ? "Search minifigures" : phone.placeholder));
      if (width < 600) {
        check(`on a 390 phone the shown tab is in view: ${phone.tab}`, phone.tab === "Minifigures" && phone.inside);
        check("and two cards stand side by side", phone.two);
      }
    }
    if (width < 600) {
      await page.evaluate(() => scrollTo(0, 420));
      await page.waitForTimeout(400);
      await shot(page, `browse_${tag}_2.png`);
    }
    await made.close();
  }

  // 3. The round trip: what the API keeps is what the app reads.
  const reply = await fetch(`${site}/api/collection`, { headers: { ...headers, authorization: `Bearer ${session.access_token}` } });
  const kept = await reply.json();
  writeFileSync(path.join(out, "collection.json"), JSON.stringify(kept, null, 1));
  const figs = (kept.sets || []).filter((one) => one.fig === true);
  check(`GET /api/collection holds the minifigure as the app keeps one: ${JSON.stringify(figs)}`,
    figs.length === 1 && /^fig-[0-9]{6}$/.test(figs[0].set) && figs[0].qty === 2 && typeof figs[0].name === "string" && figs[0].name.length > 3);
  check(`and the set: ${JSON.stringify((kept.sets || []).filter((one) => !one.fig))}`,
    (kept.sets || []).some((one) => !one.fig && one.set === SET && one.qty === 1));

  // 4. The profile's Collection tab.
  for (const [width, height, dark, tag] of [[1280, 860, true, "1280_dark"], [1280, 860, false, "1280_light"],
    [390, 844, true, "390_dark"], [390, 844, false, "390_light"]]) {
    const made = await context({ as: session, width, height, dark });
    const page = await made.newPage();
    listen(page, `profile ${tag}`);
    await page.goto(`${site}/profile?tab=sets`, { waitUntil: "domcontentloaded" });
    await until(page, () => document.querySelectorAll("#coll-themes .model").length >= 2, "the collection's cards", 60);
    // Had and wanted from the first frame: the tab knows (web/card.js haveHtml).
    const drawnHad = await page.evaluate(() => [...document.querySelectorAll("#coll-themes .keep.have")].every((one) => one.hasAttribute("data-had")));
    const stats = await page.evaluate(() => [...document.querySelectorAll("#owned-counts li")].map((li) => li.textContent.replace(/\s+/g, " ").trim()));
    if (tag === "1280_dark") {
      check(`the Collection tab adds it up: ${stats.join(", ")}`, stats.length === 5 && /^1 set/.test(stats[0]) && /minifigure/.test(stats[2]));
      check(`every card on it is drawn had, with its count, as it comes: ${drawnHad}`, drawnHad);
      check(`its tab is named Collection: ${await page.textContent('#tabs [data-tab="sets"]')}`,
        /Collection/.test(await page.textContent('#tabs [data-tab="sets"]')));
      check(`What can I build? leads to the gallery's build-with-what-you-own: ${await page.getAttribute("#coll-build", "href")}`,
        /sort=owned/.test(await page.getAttribute("#coll-build", "href")));
    }
    // The tab itself in the picture, from its row of tabs: the profile's head
    // above it is the account's (a throwaway one: "Make your profile").
    await page.waitForSelector("#tabs", { state: "visible", timeout: 60000 }).catch(() => null);
    await page.evaluate(() => document.querySelector("#tabs")?.scrollIntoView());
    await page.waitForTimeout(400);
    await shot(page, `profile_${tag}.png`);
    if (tag === "1280_dark") {
      await page.click('[data-coll="want"]');
      await until(page, () => document.querySelector('[data-coll="want"]')?.getAttribute("aria-pressed") === "true"
        && document.querySelectorAll("#coll-themes .model").length >= 1, "I want", 20);
      const wanted = await page.evaluate(() => [...document.querySelectorAll("#coll-themes .model")].map((card) => card.dataset.id || card.dataset.fig));
      check(`I want lists the set wanted: ${wanted.join(", ")}`, wanted.some((id) => String(id).includes(SET)));
      await shot(page, "profile_want_1280_dark.png");
    }
    if (width < 600) {
      await page.evaluate(() => document.querySelector("#coll-themes")?.scrollIntoView());
      await page.waitForTimeout(400);
      await shot(page, `profile_${tag}_2.png`);
    }
    await made.close();
  }
} catch (trouble) {
  check(`the flow ran to its end: ${String(trouble?.stack || trouble).split("\n").slice(0, 3).join(" | ")}`, false);
} finally {
  await browser.close().catch(() => {});
  if (session) console.log(`  (the throwaway account ${await deleteAccount(email) ? "deleted" : "NOT deleted"}: ${email})`);
}
check(`no script error reached the console: ${errors.slice(0, 3).join(" | ") || "none"}`, errors.length === 0);
console.log(failed ? `sitecollection_flow: ${failed} FAILED` : "sitecollection_flow: all passed");
process.exit(failed ? 1 : 0);
