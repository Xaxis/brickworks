// The host's desk (hostdesk, 2026-12-13; docs/ADMIN.md, web/admin-firsts.js) in a
// real browser, over the design stand-in (tools/web/design_stand_in.mjs),
// whose owner is the stand-in's Sam (state.admin): never the owner's own
// account, and nothing reaches any database.
//
//   node tools/web/hostdesk_flow.mjs --out=DIR [--widths=1280,390] [--themes=light,dark]
//   BW_BYPASS=... node tools/web/hostdesk_flow.mjs --url=<deployment> --out=DIR
//
// With --url, the deployment's own pages and scripts, the API still the
// stand-in's (as ask_flow): the console's code as it shipped, posting nothing
// to the deployment.
//
//   1. The Overview's "Needs you now" says the newcomers' firsts waiting and
//      leads to People › Firsts; the nav's People counts them.
//   2. Firsts lists three, oldest waiting first: Priya's first comment,
//      waiting past a day (late), Mika's first Talk post (waiting 3 hours),
//      then Jo's first model, answered in 2 hours.
//   3. Reply on Priya's comment opens the one composer in place, focused;
//      typed and posted with Reply, it goes as a reply under her comment
//      (POST /api/people?op=reply {id: 103}) from Sam's own session, and the
//      queue reads it answered; her model's page shows Sam's reply under her
//      comment.
//   4. Mark answered on Mika's post, then Not answered (POST
//      /api/admin?op=first_mark); then a reply by Ctrl+Enter, posted in her
//      thread (op=talk_reply {thread: 70}), and nothing waits.
//   5. Each width and theme: pictures in --out, the tab by keyboard, nothing
//      wider than the window, no script error.
//   6. The week's pick (uxaudit13 #10): its quick build ends tomorrow with
//      none chosen, so Needs you now says "The week's pick: 3 entries" and
//      leads to Challenges' form, which lists the three entries with their
//      pictures and makers; one press fills the link and moves to the note,
//      and Pick it for a week sends op=pick with it.
//
// It passes when it ends "hostdesk: all ok".
import { launch } from "./browser.mjs";
import * as stand from "./design_stand_in.mjs";
import { mkdirSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "../..");
const web = path.join(root, "web");
const api = path.join(root, "api");
const remote = args.url ? String(args.url).replace(/\/+$/, "").replace(/\/app$/, "") : "";
const base = remote || stand.ORIGIN;
const bypass = process.env.BW_BYPASS || process.env.VERCEL_BYPASS || "";
const headers = remote && bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};
let remoteDb = "";
if (remote) {
  try {
    remoteDb = new URL((await (await fetch(`${remote}/api/account`, { headers })).json()).url).origin;
  } catch { /* the stand-in's own */ }
}
const out = path.resolve(String(args.out || "shots/hostdesk"));
mkdirSync(out, { recursive: true });
const themes = String(args.themes || "light,dark").split(",");
const widths = String(args.widths || "1280,390").split(",").map(Number);

let passed = 0;
let failed = 0;
const check = (ok, what) => {
  if (ok) passed += 1;
  else failed += 1;
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  return ok;
};
const until = (page, test, arg = null, ms = 15000) => page.waitForFunction(test, arg, { timeout: ms }).then(() => true, () => false);

async function visit(browser, address, { width, theme, state }) {
  const context = await browser.newContext({ viewport: { width, height: width < 600 ? 844 : 900 }, colorScheme: theme,
    reducedMotion: "reduce", isMobile: width < 600, hasTouch: width < 600, extraHTTPHeaders: headers });
  await stand.serveSite(context, { web, api, remote, headers, remoteDb, state });
  const kept = JSON.parse((remoteDb ? (t) => t.split(stand.DB).join(remoteDb) : (t) => t)(JSON.stringify(stand.signedInStorage())));
  await context.addInitScript(([session, access]) => {
    try {
      localStorage.setItem("brickworks.session", session);
      sessionStorage.setItem("brickworks.access", access);
    } catch { /* a browser that keeps nothing */ }
  }, [JSON.stringify(kept.session), JSON.stringify(kept.access)]);
  const page = await context.newPage();
  const posts = [];
  page.on("request", (request) => {
    if (request.method() !== "POST") return;
    const url = new URL(request.url());
    if (url.pathname.startsWith("/api/")) {
      posts.push({ what: `${url.pathname.slice(5)} ${url.searchParams.get("op") || ""}`, body: request.postData(), id: url.searchParams.get("id") });
    }
  });
  const errors = [];
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
  await page.goto(base + address, { waitUntil: "load", timeout: 60000 });
  return { context, page, posts, errors };
}

const items = (page) => page.evaluate(() => [...document.querySelectorAll("#firsts > li")].map((li) => ({
  kind: li.dataset.kind, ref: li.dataset.ref, answered: li.dataset.answered,
  head: li.querySelector(".talk-queue-head")?.textContent.replace(/\s+/g, " ").trim() || "",
  clock: li.querySelector(".badge")?.textContent.trim() || "", late: Boolean(li.querySelector(".badge.late")),
  acts: [...li.querySelectorAll(".first-acts button, .first-acts a")].map((b) => b.textContent.trim()) })));

const wide = (page) => page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);

const browser = await launch({ quiet: true });
try {
  let first = true;
  for (const width of widths) {
    for (const theme of themes) {
      const tag = `${width}-${theme}`;
      console.log(`${tag}`);
      const state = { admin: true, answered: new Map(), marked: new Set() };
      const { context, page, posts, errors } = await visit(browser, "/admin#overview", { width, theme, state });
      // 1. The Overview.
      const need = await until(page, () => [...document.querySelectorAll("#needs a")].some((a) => a.getAttribute("href") === "#people/firsts"));
      const needSaid = await page.evaluate(() => [...document.querySelectorAll("#needs a")].find((a) => a.getAttribute("href") === "#people/firsts")
        ?.textContent.replace(/\s+/g, " ").trim() || "");
      check(need && /2\s*newcomers' first posts to answer, 1 past a day/.test(needSaid), `Needs you now: "${needSaid}"`);
      check(await page.evaluate(() => document.getElementById("nav-people")?.textContent === "2" && !document.getElementById("nav-people").hidden),
        "the nav's People counts the 2 waiting");
      if (first) await page.screenshot({ path: path.join(out, `overview-${tag}.png`) });
      // 2. The queue, from the Overview's line.
      await page.locator('#needs a[href="#people/firsts"]').click();
      check(await until(page, () => document.querySelectorAll("#firsts > li").length === 3), "People › Firsts lists three");
      let listed = await items(page);
      check(listed[0]?.kind === "comment" && listed[0].late && /Waiting 29 hours · late/.test(listed[0].clock) && /Priya/.test(listed[0].head),
        `first: Priya's comment, late: ${listed[0]?.head} [${listed[0]?.clock}]`);
      check(listed[1]?.kind === "talk" && !listed[1].late && /Waiting 3 hours/.test(listed[1].clock) && /How do I make a sloped roof\?/.test(listed[1].head),
        `then Mika's Talk post: ${listed[1]?.head} [${listed[1]?.clock}]`);
      check(listed[2]?.kind === "model" && listed[2].answered === "reply" && /Answered in 2 hours/.test(listed[2].clock)
        && !listed[2].acts.includes("Reply"), `then Jo's model, answered: [${listed[2]?.clock}] ${listed[2]?.acts.join(", ")}`);
      check(await page.evaluate(() => document.querySelector('[data-tab-link="firsts"]')?.getAttribute("aria-current") === "true"
        && location.hash === "#people/firsts"), "the Firsts tab is current, at #people/firsts");
      check(await wide(page) <= 1, `nothing wider than the window (${await wide(page)} px over)`);
      await page.screenshot({ path: path.join(out, `firsts-${tag}.png`), fullPage: width >= 600 });
      // 3. A reply to Priya's comment, from Sam's own session.
      const priya = page.locator('#firsts > li[data-kind="comment"]');
      await priya.getByRole("button", { name: "Reply" }).click();
      const box = priya.locator("textarea");
      check(await box.isVisible() && await box.evaluate((el) => el === document.activeElement), "Reply opens the composer in place, focused");
      check(await priya.getByRole("button", { name: "Reply" }).first().getAttribute("aria-expanded") === "true", "...and Reply says it is open");
      await box.fill("Welcome, Priya! The hinge goes under the wall: glad it clicked.");
      if (first) await page.screenshot({ path: path.join(out, `reply-open-${tag}.png`) });
      await priya.locator('form.composer button[type="submit"]').click();
      check(await until(page, () => document.querySelector('#firsts > li[data-kind="comment"]')?.dataset.answered === "reply"),
        "the reply went, and the queue reads Priya's comment answered");
      const sent = posts.find((one) => one.what === "people reply");
      check(Boolean(sent) && JSON.parse(sent.body).id === 103 && /Welcome, Priya/.test(JSON.parse(sent.body).body),
        `posted as a reply under her comment: ${sent?.what} ${sent?.body}`);
      check(state.answered.get("comment:103") === "Welcome, Priya! The hinge goes under the wall: glad it clicked.", "the stand-in kept it under comment 103");
      check(/Replied to Priya/.test(await page.locator("#firsts-note").textContent()), "the line says who was replied to");
      listed = await items(page);
      check(listed[0]?.kind === "talk" && listed.findIndex((one) => one.kind === "comment") > 0, "the answered one goes below the waiting");
      // 4. Mark answered, Not answered, then a reply by the keys.
      const mika = () => page.locator('#firsts > li[data-kind="talk"]');
      await mika().getByRole("button", { name: "Mark answered" }).click();
      check(await until(page, () => document.querySelector('#firsts > li[data-kind="talk"]')?.dataset.answered === "mark"), "Mark answered marks it");
      check(posts.some((one) => one.what === "admin first_mark" && JSON.parse(one.body).on === true && JSON.parse(one.body).ref === "7001"),
        "...by first_mark {kind: talk, ref: 7001, on: true}");
      await mika().getByRole("button", { name: "Not answered" }).click();
      check(await until(page, () => document.querySelector('#firsts > li[data-kind="talk"]')?.dataset.answered === ""), "Not answered takes the mark off");
      await mika().getByRole("button", { name: "Reply" }).click();
      await mika().locator("textarea").fill("Welcome, Mika! 33909 tiles make the gentlest slope.");
      await mika().locator("textarea").press(process.platform === "darwin" ? "Meta+Enter" : "Control+Enter");
      check(await until(page, () => document.querySelector('#firsts > li[data-kind="talk"]')?.dataset.answered === "reply"), "Ctrl+Enter posts it, and it reads answered");
      const talk = posts.find((one) => one.what === "people talk_reply");
      check(Boolean(talk) && JSON.parse(talk.body).thread === 70 && JSON.parse(talk.body).answers === undefined,
        `posted in her thread, which she started: ${talk?.body}`);
      check(await page.evaluate(() => document.getElementById("nav-people").hidden && document.getElementById("tab-people-firsts").hidden),
        "nothing waits: the counts go");
      await page.screenshot({ path: path.join(out, `firsts-answered-${tag}.png`), fullPage: width >= 600 });
      // 6. The week's pick (uxaudit13 #10): its quick build ends tomorrow and the owner has chosen none, so the
      // Overview says so and leads to the form, which lists the week's entries; one press picks, the note follows.
      await page.goto(`${base}/admin#overview`, { waitUntil: "load", timeout: 60000 });
      const pickNeed = await until(page, () => [...document.querySelectorAll("#needs a")].some((a) => a.getAttribute("href") === "#challenges/pick"));
      const pickSaid = await page.evaluate(() => [...document.querySelectorAll("#needs a")].find((a) => a.getAttribute("href") === "#challenges/pick")
        ?.textContent.replace(/\s+/g, " ").trim() || "");
      // Its last day as that day (tomorrow, in UTC), never the day before west of Greenwich.
      const lastDay = new Date(Date.now() + 864e5).getUTCDate();
      check(pickNeed && /^3\s*The week's pick: entries wait for your note, “Tiny workshop” ends /.test(pickSaid)
        && new RegExp(`ends \\D*${lastDay}\\b`).test(pickSaid), `Needs you now: "${pickSaid}" (its last day the ${lastDay}th)`);
      await page.locator('#needs a[href="#challenges/pick"]').click();
      check(await until(page, () => document.querySelectorAll("#week-pick-entries .pick-entry").length === 3), "the pick's form lists the week's three entries");
      const form = await page.evaluate(() => {
        const box = document.getElementById("week-pick-form").getBoundingClientRect();
        return { hash: location.hash, inView: box.top < innerHeight && box.bottom > 0,
          entries: [...document.querySelectorAll("#week-pick-entries .pick-entry")].map((b) => ({ id: b.dataset.id,
            pictured: Boolean(b.querySelector("img")), said: b.textContent.replace(/\s+/g, " ").trim() })) };
      });
      check(form.hash === "#challenges/pick" && form.inView && form.entries.every((one) => one.pictured)
        && /Little Red Fox.*by Robin Castell/.test(form.entries[0]?.said || ""), `...in view, each with its picture and maker: ${JSON.stringify(form)}`);
      await page.locator("#week-pick-entries .pick-entry").first().click();
      const chosen = await page.evaluate(() => ({ model: document.querySelector("#week-pick-form [name=model]").value,
        pressed: document.querySelector("#week-pick-entries .pick-entry")?.getAttribute("aria-pressed"),
        focus: document.activeElement?.name || "" }));
      check(chosen.model === "brickworks.diy/m/DesignFox1" && chosen.pressed === "true" && chosen.focus === "note",
        `one press picks it, the note next: ${JSON.stringify(chosen)}`);
      await page.locator("#week-pick-form [name=note]").fill("A fox in sixty-four parts. Its tail is two slopes.");
      if (first) await page.screenshot({ path: path.join(out, `pick-${tag}.png`) });
      await page.locator('#week-pick-form button[type="submit"]').click();
      check(await until(page, () => /^Picked for a week, until /.test(document.getElementById("week-pick-note")?.textContent || "")),
        `Pick it for a week: "${await page.locator("#week-pick-note").textContent()}"`);
      // The fox's id, read from the link as the form's placeholder writes it (it read "brickworks" from the start).
      const picked = posts.find((one) => one.what === "admin pick");
      check(picked?.id === "DesignFox1" && /sixty-four/.test(picked?.body || ""), `...posted as op=pick, the fox's, with the note: ${JSON.stringify(picked)}`);
      // The reply under Priya's comment on the model's page.
      // The page is the server's, made here over the stand-in's database: on a deployment it is the deployment's own, which has no such model.
      if (first && !remote) {
        const model = await context.newPage();
        await model.goto(`${base}/m/${stand.MODEL_ID}#comments`, { waitUntil: "load", timeout: 60000 });
        const under = await until(model, () => [...document.querySelectorAll("li, article, div")].some((el) => /Welcome, Priya! The hinge goes under the wall/.test(el.textContent)
          && el.textContent.length < 600), null, 20000);
        check(under, "the model's page shows Sam's reply under her comment");
        await model.screenshot({ path: path.join(out, `model-reply-${tag}.png`) });
        await model.close();
      }
      check(errors.length === 0, `no script error${errors.length ? `: ${errors.join(" | ")}` : ""}`);
      await context.close();
      first = false;
    }
  }
} finally {
  await browser.close();
}
console.log(failed ? `hostdesk: ${failed} FAIL, ${passed} ok` : `hostdesk: all ok (${passed})`);
process.exit(failed ? 1 : 0);
