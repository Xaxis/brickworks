// A month nobody has entered yet, entered from the home in one sitting (challengedoor, 2026-12-27), in a real
// browser over the real API and database, as a stranger with a fresh account does it:
//
//   set -a; . ./.env; set +a
//   heavy bash tools/release/live_db.sh --alone challengedoor bash tools/web/challengedoor_run.sh 14191 DIR
//
// challengedoor_run.sh puts the site and the export on one local relay with its writes on, its console owner a
// throwaway at resend.dev (MASTER_EMAIL): this flow refuses any other owner and any address but a local one, so it
// never signs in as the owner and never runs against brickworks.diy. The month and the week are the checks' own
// test ones, which only a page asked with tests=1 shows (the home with ?tests=1 shows the test month's card, as
// /challenge?tests=1 does); the builder is a throwaway at a Resend test address, so every model is a test model;
// all of it deleted at the end (supabase/challenge_test_delete.sql for the two challenges).
//
//   1. The test owner sets a month (today to six days on, no rules) and a quick build the same days; the hourly run
//      lays the week's template as the house.
//   2. Ada, new, signed in, at 1280 x 800: the home's month card has no entries, and its picture is the week's
//      template marked A start, with Start with <week> over it (never the grey "entries show here" box); the card
//      is as tall as the posts in its row.
//   3. Start opens the template's copy in the studio, its first parts laid. She adds a part (Ctrl+A, Ctrl+D).
//   4. Share, List it in the gallery, Publish: the publish says the week took it, and under it the month is
//      offered: Enter <month>. One tap: entered, said with the challenge's page; her model in the month.
//   5. The home again: the month card shows her entry's picture.
//   6. A second model of hers, published in the gallery by the API: the answer offers the month; on its own page
//      Enter this month's challenge enters it at once (no rules, the assistant off), "It is in, built by hand".
//
// Pictures in --out.
import { launch, clickStill } from "./browser.mjs";
import { deleteAccount, deleteTestChallenges, mintSession, STORAGE_KEY } from "./session.mjs";
import { mkdirSync, readFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
import path from "node:path";
import { fileURLToPath } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = String(args.url || "http://127.0.0.1:14191").replace(/\/+$/, "").replace(/\/app$/, "");
const out = path.resolve(String(args.out || "shots/challengedoor"));
mkdirSync(out, { recursive: true });
const MASTER = String(process.env.MASTER_EMAIL || "");
if (!/^delivered\+[a-z0-9-]+@resend\.dev$/i.test(MASTER) || !/^http:\/\/(127\.0\.0\.1|localhost):\d+$/.test(site)) {
  console.log("challengedoor_flow: a local relay alone, its MASTER_EMAIL a delivered+...@resend.dev test address: refused");
  process.exit(2);
}
const rand = randomBytes(4).toString("hex");
const PICTURE = readFileSync(path.join(path.dirname(fileURLToPath(import.meta.url)), "../../web/share.png")).toString("base64");
const EMAIL = `delivered+bw-cdoor-ada-${rand}@resend.dev`;
const MONTH = `Door month ${rand}`;
const WEEK = `Door week ${rand}`;

let failed = 0;
let passed = 0;
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (ok) passed += 1;
  else failed += 1;
  return ok;
};
const errors = [];

async function api(pathname, { method = "GET", token, body, extra = {} } = {}) {
  const sent = { ...extra };
  if (token) sent.authorization = `Bearer ${token}`;
  if (body !== undefined) sent["content-type"] = "application/json";
  for (let n = 0; ; n++) {
    try {
      const reply = await fetch(`${site}${pathname}`, { method, headers: sent, body: body === undefined ? undefined : JSON.stringify(body) });
      return { status: reply.status, body: await reply.json().catch(() => ({})) };
    } catch (trouble) {
      // A pooled socket the relay closed while the browser worked (brickworks-web-flows): once more.
      if (n >= 1) throw trouble;
    }
  }
}
async function until(page, test, what, seconds = 30, arg = null) {
  const end = Date.now() + seconds * 1000;
  for (;;) {
    const value = await page.evaluate(test, arg).catch(() => null);
    if (value) return value;
    if (Date.now() > end) throw new Error(`${what}: not within ${seconds} s`);
    await page.waitForTimeout(400);
  }
}
const shot = (page, name) => page.screenshot({ path: path.join(out, name), timeout: 120000 })
  .catch((trouble) => console.log(`  --    no picture ${name}: ${String(trouble).split("\n")[0]}`));
const panel = (page) => page.evaluate(() => (window.brickworksShare || {}).panel || {}).catch(() => ({}));
const press = (page, name, seconds = 120) => clickStill(page, name, { seconds, after: 600 });

/// The month card as the home draws it: its way in, its entries, its size beside the posts of its row.
const monthCard = (page) => page.evaluate(() => {
  const card = document.querySelector("#challenge");
  if (!card) return null;
  const r = card.getBoundingClientRect();
  const row = [...card.parentElement.children].filter((one) => one !== card && one.getBoundingClientRect().height > 0
    && Math.abs(one.getBoundingClientRect().top - r.top) < 2).map((one) => Math.round(one.getBoundingClientRect().height));
  const start = card.querySelector("#challenge-start");
  return { title: card.querySelector("#challenge-h")?.textContent.trim() || "", height: Math.round(r.height), row,
    empty: Boolean(card.querySelector(".post-entries.none")),
    door: card.querySelector(".post-entries.start")?.dataset.door || "",
    picture: card.querySelector(".post-entries.start img")?.getAttribute("src") || "",
    mark: card.querySelector(".entries-mark")?.textContent.trim() || "",
    start: start ? { text: start.textContent.trim(), to: start.dataset.app || start.getAttribute("href") || "" } : null,
    entries: [...card.querySelectorAll(".post-entries:not(.start):not(.none) a")].map((a) => a.getAttribute("href")),
    enter: card.querySelector("#challenge-go")?.textContent.trim() || "" };
});

const browser = await launch({ signedOut: true });
const ids = {};
let master = null;
let ada = null;
try {
  console.log(`against ${site}`);
  // --- 1. The month and the week ------------------------------------------------
  console.log("1. the test owner sets a month and a week; the run lays the week's template");
  master = await mintSession(MASTER);
  const before = await api("/api/admin?tests=1", { token: master.access_token });
  check(`the console answers its test owner (${before.status})`, before.status === 200);
  // What a flow left open ends first: one at a time.
  for (const one of [...(before.body.prompts || []), ...(before.body.challenges || [])].filter((c) => c && c.test && c.state !== "ended")) {
    await api(`/api/admin?op=end_challenge&challenge=${one.id}&tests=1`, { method: "POST", token: master.access_token });
  }
  const today = new Date().toISOString().slice(0, 10);
  const last = new Date(Date.now() + 6 * 864e5).toISOString().slice(0, 10);
  const month = await api("/api/admin?op=challenge&tests=1", { method: "POST", token: master.access_token,
    body: { title: MONTH, brief: "Anything at all, on any plate: a first model counts.", starts_on: today, ends_on: last } });
  ids.month = Number(month.body.challenge) || 0;
  check(`the month set: ${month.status} ${JSON.stringify(month.body).slice(0, 160)}`, month.status === 200 && ids.month > 0);
  const week = await api("/api/admin?op=challenge&tests=1", { method: "POST", token: master.access_token,
    body: { kind: "prompt", title: WEEK, brief: "Build on what is laid: a roof, a tree, a cat.", starts_on: today } });
  ids.week = Number(week.body.challenge || week.body.prompt || week.body.id) || 0;
  check(`the week set: ${week.status} ${JSON.stringify(week.body).slice(0, 160)}`, week.status === 200);
  const ran = await api("/api/share?op=prompts&tests=1", { extra: { authorization: `Bearer ${process.env.CRON_SECRET || ""}` } });
  check(`the hourly run (${ran.status})`, ran.status === 200);
  const hub = await api("/api/people?op=challenge&tests=1");
  ids.week ||= Number(hub.body.prompt_now?.id) || 0;
  ids.template = /^\/app\?copy=([A-Za-z0-9]{10})$/.exec(String(hub.body.prompt_now?.start || ""))?.[1] || "";
  check(`the hub: the month "${hub.body.challenge?.title}" open with no entries, the week "${hub.body.prompt_now?.title}" with its template ${ids.template}`,
    hub.body.challenge?.title === MONTH && hub.body.challenge?.state === "open"
      && (hub.body.challenge.groups || []).every((g) => !(g.entries || []).length)
      && hub.body.prompt_now?.title === WEEK && Boolean(ids.template));

  // --- 2. The home's month card --------------------------------------------------
  console.log("2. Ada, new, on the home: the month card's way in");
  ada = await mintSession(EMAIL);
  await api("/api/people?op=profile", { method: "POST", token: ada.access_token, body: { handle: `bwcd-${rand}`, name: "Ada Door" } });
  const context = await browser.newContext({ viewport: { width: 1280, height: 800 }, colorScheme: "light" });
  await context.addInitScript(([name, value]) => {
    try { if (!localStorage.getItem(name)) localStorage.setItem(name, value); } catch {}
  }, [STORAGE_KEY, JSON.stringify(ada.kept)]);
  const page = await context.newPage();
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
  page.on("console", (m) => {
    if (/SCRIPT ERROR|Content Security Policy|Refused to/.test(m.text())) errors.push(m.text().slice(0, 220));
  });
  await page.goto(`${site}/?tests=1`, { waitUntil: "load", timeout: 120000 });
  const card = await until(page, (title) => {
    const c = document.querySelector("#challenge");
    return c && c.querySelector("#challenge-h")?.textContent.includes(title) ? true : null;
  }, "the test month's card", 90, MONTH).then(() => monthCard(page)).catch(() => null);
  await page.evaluate(() => document.querySelector("#challenge")?.scrollIntoView({ block: "center" })).catch(() => {});
  await page.waitForTimeout(800);
  await shot(page, "2_home_card-1280.png");
  check(`the month's card is there, no entries: ${JSON.stringify(card)}`, Boolean(card) && card.entries.length === 0);
  check("its picture is no empty box: the week's template, marked A start",
    Boolean(card) && !card.empty && card.picture === `/m/${ids.template}.png` && card.mark === "A start");
  check(`Start with ${WEEK} over it, to the template's copy; Enter stays (${JSON.stringify(card?.start)}, "${card?.enter}")`,
    card?.start?.text === `Start with ${WEEK}` && card.start.to.includes(`copy=${ids.template}`) && card.enter === "Enter the challenge");
  check(`as tall as the posts in its row (${card?.height} beside ${JSON.stringify(card?.row)})`,
    Boolean(card) && card.row.length > 0 && card.row.every((h) => Math.abs(h - card.height) <= 1));

  // --- 3. Start, into the studio ---------------------------------------------------
  console.log("3. Start opens the copy in the studio; a part added");
  const start = page.locator("#challenge-start");
  if (await start.count()) await start.click();
  else await page.goto(`${site}/app?copy=${ids.template}`, { waitUntil: "domcontentloaded", timeout: 120000 });
  await page.waitForURL(/\/app\?/, { timeout: 60000 }).catch(() => {});
  check(`into the studio with the template's copy (${new URL(page.url()).pathname}${new URL(page.url()).search})`,
    page.url().includes(`copy=${ids.template}`) || page.url().includes("/app"));
  await until(page, () => (window.brickworksAccount || {}).state === "signed_in", "the studio, signed in", 400);
  const copied = await until(page, () => {
    const s = window.brickworksState || {};
    return s.bricks > 0 && !location.search.includes("copy=") ? { bricks: s.bricks, copied: (window.brickworksShare || {}).copied || null } : null;
  }, "the copy on the plate", 300).catch(() => null);
  check(`the template's first parts on the plate: ${JSON.stringify(copied)}`, Boolean(copied) && copied.bricks > 0);
  await page.waitForTimeout(4000);
  await shot(page, "3_copy-1280.png");
  const had = copied?.bricks || 0;
  await page.mouse.click(640, 420);
  await page.keyboard.press("Escape");
  await page.waitForTimeout(500);
  await page.keyboard.press("Control+a");
  await page.waitForTimeout(800);
  await page.keyboard.press("Control+d");
  const more = await until(page, (n) => ((window.brickworksState || {}).bricks || 0) > n ? window.brickworksState.bricks : null,
    "a part added", 30, had).catch(() => 0);
  await page.keyboard.press("Escape");
  check(`a part added: ${had} -> ${more}`, more > had);

  // --- 4. Share, and the month in one tap ------------------------------------------
  console.log("4. Share in the gallery, then the month offered under what Publish said");
  await press(page, "tool_share");
  await until(page, () => ((window.brickworksShare || {}).panel || {}).open, "the Share panel", 60);
  if (!(await panel(page)).listed) {
    await press(page, "share_list");
    await until(page, () => ((window.brickworksShare || {}).panel || {}).listed === true, "List it in the gallery ticked", 20).catch(() => {});
  }
  await press(page, "share_publish");
  const up = await until(page, () => {
    const p = (window.brickworksShare || {}).panel || {};
    return p.state === "published" || p.state === "failed" ? p : null;
  }, "the publish", 240).catch(() => ({}));
  ids.model = up.id || "";
  check(`published in the gallery: "${String(up.status || "").slice(0, 200)}"`, up.state === "published" && up.listed === true);
  check("...and the week took it, as ever", /quick build/i.test(String(up.status || "")) || /Entered/.test(String(up.status || "")));
  const offer = await until(page, () => {
    const m = ((window.brickworksShare || {}).panel || {}).month || {};
    return m.shown ? m : null;
  }, "the month offered", 30).catch(() => (up.month || null));
  // A control is told to the page once its place holds still (Main._page_places): waited for, not read once.
  const enterAt = await until(page, () => (window.brickworksControls || {}).share_month_enter || null, "Enter <month> told", 30)
    .catch(() => null);
  await shot(page, "4_offered-1280.png");
  check(`the month offered under it, one tap, saying first that her name goes on it: ${JSON.stringify(offer)} at ${JSON.stringify(enterAt)}`,
    offer?.shown === true && offer.offered === MONTH && Boolean(enterAt)
      && offer.does === "Enters it as published, with your name on it: Ada Door.");
  if (enterAt) {
    // An edit since the publish: the press never sends it unasked, never
    // takes a choice back; it says what entering needs and opens the rest.
    const name = String(up.name || "");
    await press(page, "share_name");
    await page.keyboard.press("End");
    await page.keyboard.type(" too", { delay: 80 });
    const edited = await until(page, (want) => {
      const p = (window.brickworksShare || {}).panel || {};
      return p.name === want && /^It changed since you published it/.test(p.month?.does || "") ? p : null;
    }, "the edit said", 45, `${name} too`).catch(() => ({}));
    check(`an edit since publishing: the row says so before any press ("${edited.month?.does}")`, Boolean(edited.month?.does));
    await press(page, "share_month_enter");
    const asked = await until(page, () => {
      const p = (window.brickworksShare || {}).panel || {};
      return p.month?.confirm ? p : null;
    }, "the press's ask", 45).catch(() => ({}));
    await page.waitForTimeout(800);
    await shot(page, "4_asked-1280.png");
    check(`...the press publishes nothing and keeps her choices, then says what the next does: version ${asked.version} `
      + `(was ${up.version}), listed ${asked.listed}, credit ${asked.credit}, "${asked.month?.button}", "${asked.month?.does}", More ${asked.more}`,
      asked.version === up.version && asked.state === "published" && asked.listed === true && asked.credit === true
        && asked.month?.button === "Publish and enter" && /^Publish and enter publishes it again as it is now/.test(asked.month?.does || "")
        && asked.more === true);
    // The edit taken back: the link is as published again, and one press enters it as it is.
    await press(page, "share_name");
    await page.keyboard.press("End");
    for (let n = 0; n < 4; n++) await page.keyboard.press("Backspace", { delay: 80 });
    const back = await until(page, (want) => {
      const p = (window.brickworksShare || {}).panel || {};
      return p.name === want && /^Enters it as published/.test(p.month?.does || "") ? p : null;
    }, "the edit taken back", 45, name).catch(() => ({}));
    check(`the edit taken back: Enter enters it as published again ("${back.month?.button}", "${back.month?.does}")`,
      back.month?.button === `Enter ${MONTH}`);
    await press(page, "share_month_enter");
    const done = await until(page, () => {
      const p = (window.brickworksShare || {}).panel || {};
      return p.month?.entered || /not entered/.test(p.status || "") ? p : null;
    }, "the entry", 240).catch(() => ({}));
    await page.waitForTimeout(1500);
    await shot(page, "4_entered-1280.png");
    check(`entered, said where: "${String(done.status || "").slice(-240)}"`,
      done.month?.entered === "hand" && done.status.includes(`Entered in ${MONTH}, built by hand. It is on the challenge's page`));
    check(`...as published, no new version (${done.version}, was ${up.version}), and no second Enter for it (${JSON.stringify(done.month)})`,
      done.version === up.version && done.month?.shown === false);
  }
  const after = await api("/api/people?op=challenge&tests=1");
  const theirs = (after.body.challenge?.groups || []).flatMap((g) => g.entries || []).map((one) => one.id);
  check(`the month holds her model (${ids.model}): ${JSON.stringify(theirs)}`, Boolean(ids.model) && theirs.includes(ids.model));

  // --- 5. The home again -------------------------------------------------------------
  console.log("5. the home's month card shows the entry");
  await page.goto(`${site}/?tests=1&again=${Date.now()}`, { waitUntil: "load", timeout: 120000 });
  const now = await until(page, (title) => {
    const c = document.querySelector("#challenge");
    return c && c.querySelector("#challenge-h")?.textContent.includes(title) && document.documentElement.dataset.feedLive ? true : null;
  }, "the month card again", 90, MONTH).then(() => monthCard(page)).catch(() => null);
  await page.evaluate(() => document.querySelector("#challenge")?.scrollIntoView({ block: "center" })).catch(() => {});
  await page.waitForTimeout(800);
  await shot(page, "5_home_entry-1280.png");
  check(`the card shows her entry's picture: ${JSON.stringify(now?.entries)}`,
    Boolean(ids.model) && (now?.entries || []).some((href) => String(href).endsWith(`/m/${ids.model}`)) && !now.door);
  check(`still as tall as its row (${now?.height} beside ${JSON.stringify(now?.row)})`,
    Boolean(now) && now.row.every((h) => Math.abs(h - now.height) <= 1));

  // --- 6. A model's own page: one tap where nothing is asked -------------------------
  console.log("6. a second model of hers, published in the gallery, entered from its page in one tap");
  const second = await api("/api/share", { method: "POST", token: ada.access_token, body: { name: `Ada's lamp ${rand}`,
    author: "Ada Door", listed: true, made_with: "hand", image: PICTURE,
    model: `0 Ada's lamp ${rand}\r\n0 Name: door_${rand}.ldr\r\n0 Author: Ada Door\r\n1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\r\n` } });
  ids.second = second.body.id || "";
  check(`the publish's answer offers the month: ${second.status} ${JSON.stringify(second.body.month || null)}`,
    [200, 201].includes(second.status) && second.body.month?.title === MONTH);
  await page.goto(`${site}/m/${ids.second}?tests=1`, { waitUntil: "load", timeout: 120000 });
  const line = await until(page, () => document.documentElement.dataset.challengeEntry
    ? { state: document.documentElement.dataset.challengeEntry, press: document.querySelector("button[data-enter]")?.dataset.press || "",
      text: document.getElementById("challenge-entry")?.textContent.replace(/\s+/g, " ").trim() || "" } : null,
  "the page's challenge line", 60).catch(() => null);
  check(`its page offers the month, one tap: ${JSON.stringify(line)}`, line?.state === "open" && line.press === "model_enter_month");
  if (line?.press) {
    await page.click("button[data-enter]");
    const said = await until(page, () => document.documentElement.dataset.challengeEntry === "entered"
      ? document.querySelector("dialog.enter p")?.textContent || "" : null, "entered from its page", 60).catch(() => "");
    await page.waitForTimeout(600);
    await shot(page, "6_model_page_entered-1280.png");
    check(`entered at once, nothing asked: "${said}"`, /It is in, built by hand/.test(said));
  }
  // One its app says was made with the assistant, in a browser with the assistant off: its own record decides.
  const third = await api("/api/share", { method: "POST", token: ada.access_token, body: { name: `Ada's robot ${rand}`,
    author: "Ada Door", listed: true, made_with: "assistant", image: PICTURE,
    model: `0 Ada's robot ${rand}\r\n0 Name: door3_${rand}.ldr\r\n0 Author: Ada Door\r\n1 1 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\r\n` } });
  ids.third = third.body.id || "";
  await page.goto(`${site}/m/${ids.third}?tests=1`, { waitUntil: "load", timeout: 120000 });
  const robot = await until(page, () => document.querySelector("button[data-enter]")?.dataset.press || null, "the robot's Enter", 60)
    .catch(() => null);
  if (robot) {
    await page.click("button[data-enter]");
    const said = await until(page, () => document.documentElement.dataset.challengeEntry === "entered"
      ? document.querySelector("dialog.enter p")?.textContent || "" : null, "the robot entered", 60).catch(() => "");
    check(`a model made with the assistant enters in its own group, the browser's switch off: "${said}"`,
      /It is in, built with the assistant/.test(said));
  } else check("the robot's page offers Enter", false);
  await context.close();
} catch (trouble) {
  check(String(trouble.stack || trouble).split("\n").slice(0, 3).join(" | "), false);
} finally {
  for (const id of master ? [ids.month, ids.week].filter(Boolean) : []) {
    await api(`/api/admin?op=end_challenge&challenge=${id}&tests=1`, { method: "POST", token: master.access_token }).catch(() => {});
  }
  for (const id of ada ? [ids.model, ids.second, ids.third].filter(Boolean) : []) {
    await api(`/api/share?op=unpublish&id=${id}`, { method: "POST", token: ada.access_token, body: {} }).catch(() => {});
  }
  await browser.close();
  const mine = [ids.month, ids.week].filter(Boolean);
  const stay = await deleteTestChallenges(mine).catch(() => mine);
  if (stay.unapplied) console.log(`  --    supabase/challenge_test_delete.sql is not applied: the run's test challenges stay (${mine.join(", ")})`);
  else check(`the run's test month and week are gone: ${stay.join(", ") || "none left"}`, !stay.length);
  const made = [ada ? EMAIL : "", master ? MASTER : ""].filter(Boolean);
  const gone = await Promise.all(made.map((email) => deleteAccount(email).catch(() => false)));
  check(`the run's ${made.length} throwaways deleted (${gone.join(", ")})`, gone.every(Boolean));
}
for (const error of errors.slice(0, 10)) console.log(`  page: ${error}`);
check(`no script errors (${errors.length})`, errors.length === 0);
console.log(failed ? `challengedoor_flow: ${failed} FAIL, ${passed} ok`
  : `challengedoor_flow: 0 FAIL, ${passed} ok: a month with no entries entered from the home in one sitting`);
process.exit(failed ? 1 : 0);
