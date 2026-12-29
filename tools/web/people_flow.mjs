// People in the directory, in a real browser against a deployment: a
// visitor signs in from a model's Like button, likes it, keeps it, puts it
// in a collection of their own, chooses the name the gallery shows for
// them, makes the collection public; and the profile and collection pages
// show what they should, at a phone's width and a laptop's.
//
//   set -a; . ./.env; set +a
//   BW_BYPASS=$VERCEL_BYPASS node tools/web/people_flow.mjs --url=<deployment> --out=shots/people
//
// As a person does it, by pressing what the pages show:
//
//   1. An owner (a throwaway account, signed in on the test side) shares a
//      house with a picture, credited and listed, and makes a profile.
//   2. A visitor who has never signed in opens its page, presses Like: the
//      sign-in dialog, their address, Email me a code (one code sent to a
//      Resend test address that delivers nowhere; a fresh one minted on the
//      test side, as the tests sign in), the code, Sign in — and the like
//      goes through, the count with it. Save (the card's, web/keep.js):
//      Saved, pressed; its arrow's panel makes a new list, ticked.
//   3. /profile: no profile yet, so two fields to make one and the Saved
//      tab, the house in their saved models and their list there; a
//      name and a handle make the profile, drawn at once; Edit profile adds
//      their words, shown with no reload; the list made public, with
//      a page of its own.
//   4. /c/<id>: the collection's page, the house in it, its maker's name.
//      /u/<owner>: the owner's profile, the house credited to them.
//   5. Each page at 390 and 1280 px: no console error, no refused request,
//      nothing scrolling sideways.
//   6. /profile again, as the home it is: their name and handle at the top,
//      the tabs, the header saying Account; /settings with their address
//      and Claude; then Delete this account there, their address typed to
//      confirm, and they are signed out and gone from the sign-in service
//      (api/account.js ?op=delete).
//
// The owner's account is deleted at the end, and everything of theirs with
// it; the house is taken down first, so no file is left. Pictures in --out.
import { launch } from "./browser.mjs";
import { deleteAccount, mintCode, mintSession } from "./session.mjs";
import { mkdirSync, readFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
import path from "node:path";
import { answerAsks } from "./asks.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
if (!args.url) {
  console.error("people_flow: --url=<deployment>");
  process.exit(2);
}
const site = String(args.url).replace(/\/+$/, "");
const out = args.out || "shots/people";
mkdirSync(out, { recursive: true });
const bypass = process.env.BW_BYPASS || "";
// Never Vercel's preview toolbar, which it puts in a page for a browser that
// says it is a person's, and which the site's own policy refuses.
const headers = bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};
const PERSON = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Safari/537.36";
const rand = randomBytes(4).toString("hex");
const ownerEmail = `delivered+bw-people-owner-${rand}@resend.dev`;
const visitorEmail = `delivered+bw-people-visitor-${rand}@resend.dev`;
const ownerHandle = `flow-owner-${rand}`;
const visitorHandle = `flow-visitor-${rand}`;
const LIST = `Houses I like ${rand}`;

// Step 6 deletes the visitor's account from its own page.
let visitorId = "";
let deletedByPage = false;

/// Whether the sign-in service has an account at [email].
async function accountExists(email) {
  const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
  const secret = process.env.SUPABASE_SECRET_KEY || "";
  const listed = await (await fetch(`${base}/auth/v1/admin/users?page=1&per_page=1000`, {
    headers: { apikey: secret, authorization: `Bearer ${secret}` } })).json();
  return (listed.users || []).some((u) => (u.email || "").toLowerCase() === email.toLowerCase());
}

let failed = 0;
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
  return ok;
};
const errors = [];
function listen(page, who) {
  page.on("pageerror", (e) => errors.push(`${who}: ${String(e).slice(0, 200)}`));
  page.on("console", (m) => {
    if (m.type() === "error" || /Content Security Policy|Refused to/.test(m.text())) {
      errors.push(`${who}: ${m.text().slice(0, 220)}`);
    }
  });
}
const shot = (page, name, full = true) => page.screenshot({ path: path.join(out, name), fullPage: full, timeout: 60000 })
  .catch((trouble) => console.log(`  --    no picture ${name}: ${String(trouble).split("\n")[0]}`));

async function api(pathname, { method = "GET", token, body } = {}) {
  const sent = { ...headers };
  if (token) sent.authorization = `Bearer ${token}`;
  if (body !== undefined) sent["content-type"] = "application/json";
  const reply = await fetch(site + pathname, { method, headers: sent, body: body === undefined ? undefined : JSON.stringify(body) });
  return { status: reply.status, json: await reply.json().catch(() => null) };
}

async function sideways(page) {
  return page.evaluate(() => document.documentElement.scrollWidth > document.documentElement.clientWidth + 1);
}

let modelId = "";
let owner = null;
const browser = await launch({ signedOut: true });
try {
  // --- 1. The owner shares a house, credited and listed, and has a profile.
  console.log("the owner shares a house and has a profile");
  owner = await mintSession(ownerEmail);
  const house = readFileSync(new URL("../../models/house.ldr", import.meta.url), "utf8");
  const picture = readFileSync(new URL("../../web/share.png", import.meta.url)).toString("base64");
  let r = await api("/api/share", { method: "POST", token: owner.access_token, body: { name: `Flow House ${rand}`,
    author: "Flow Owner", model: house, image: picture, listed: true, kind: "town", tags: "house, flow test",
    description: "A small house, shared by the people flow.", licence: "cc-by-4.0" } });
  modelId = r.json?.id || "";
  check(`shared and listed: ${r.status} ${modelId}`, r.status === 201 && /^[A-Za-z0-9]{10}$/.test(modelId));
  r = await api("/api/people?op=profile", { method: "POST", token: owner.access_token,
    body: { handle: ownerHandle, name: "Flow Owner", bio: "Builds houses for the people flow." } });
  check(`the owner's profile: /u/${r.json?.handle}`, r.status === 200 && r.json?.handle === ownerHandle);

  // --- 2. A visitor, signed out, likes it from its page.
  console.log("a visitor likes it from its page, signing in on the way");
  const context = await browser.newContext({ viewport: { width: 1280, height: 900 }, extraHTTPHeaders: headers,
    userAgent: PERSON });
  const page = await context.newPage();
  listen(page, "visitor");
  await page.goto(`${site}/m/${modelId}`, { waitUntil: "load", timeout: 60000 });
  await page.waitForSelector("#marks:not([hidden])", { timeout: 20000 });
  const shared = await page.evaluate(() => (document.querySelector(".shared-by a") || {}).getAttribute?.("href") || "");
  check(`the page says who shared it, a link to their profile (${shared})`, shared === `/u/${ownerHandle}`);
  await page.click('[data-mark="like"]');
  await page.waitForSelector("dialog.sign-in[open]", { timeout: 15000 });
  await shot(page, "1_sign_in_dialog.png", false);
  await page.fill("dialog.sign-in input", visitorEmail);
  await page.click('dialog.sign-in button[type="submit"]');
  await page.waitForFunction(() => /The code sent to/.test(document.querySelector("dialog.sign-in label")?.textContent || "")
    || /Too many|Could not|not/.test(document.querySelector("dialog.sign-in .said")?.textContent || ""), null, { timeout: 30000 });
  const asked = await page.evaluate(() => ({ label: document.querySelector("dialog.sign-in label")?.textContent || "",
    said: document.querySelector("dialog.sign-in .said")?.textContent || "" }));
  check(`a code asked for: "${asked.label.slice(0, 60)}" ${asked.said}`, asked.label.includes(visitorEmail));
  // As the tests sign in: the code minted here, replacing the one sent.
  const code = await mintCode(visitorEmail);
  // One digit a box (signinux): the whole code in the first goes by itself.
  await page.fill("dialog.sign-in .code-boxes input:first-child", code);
  // Once supabase/trust.sql is applied, a new account is asked its age once
  // after signing in (web/account.js), before the like goes: 13 or over here
  // (tools/web/age_flow.mjs is about the question itself). Whichever comes
  // first, the dialog or the like: the like goes only once no dialog is
  // left to come. A fixed 8 s for the question took a slow sign-in for "not
  // asked", and the like then waited behind the question (m152's preview).
  const first = (dialog, ms) => page.waitForFunction((which) => {
    if (document.querySelector(`${which}[open]`)) return "asked";
    return document.querySelector('[data-mark="like"]')?.getAttribute("aria-pressed") === "true" ? "liked" : "";
  }, dialog, { timeout: ms }).then((said) => said.jsonValue(), () => "");
  const signingIn = Date.now();
  if (await first("dialog.age", 45000) === "asked") {
    const after = ((Date.now() - signingIn) / 1000).toFixed(1);
    await page.selectOption("#age-month", "3");
    // The year is a dropdown, as the month is (c98af5bd).
    await page.selectOption("#age-year", String(new Date().getUTCFullYear() - 30));
    await page.click("#age-go");
    check(`asked its age once, after signing in (${after} s)`, true);
    // Then the like, before First steps (docs/SOCIAL.md U10): signed in to
    // like, the like is made with nothing over it, and First steps are
    // offered after it in a snackbar (web/account.js offerFirstSteps), not
    // pressed here: no profile yet, as step 3 below expects
    // (tools/web/first_steps_flow.mjs is about them). They opened over the
    // page and the like waited behind them until 2026-11-23 (checkdrift).
    const then = await first("dialog.first-steps", 30000);
    check(`then the like, with no First steps over it (${then || "neither"})`, then === "liked");
    if (then === "asked") {
      for (const step of ["profile", "kinds"]) {
        await page.waitForFunction((want) => document.querySelector("dialog.first-steps")?.dataset.step === want, step, { timeout: 30000 })
          .catch(() => {});
        if (await page.isVisible("#first-skip")) await page.click("#first-skip");
      }
      await page.click("#first-done").catch(() => {});
    }
  }
  await page.waitForFunction(() => document.querySelector('[data-mark="like"]')?.getAttribute("aria-pressed") === "true",
    null, { timeout: 30000 }).catch(() => {});
  // The action bar's Like (web/model-page.js): pressed, its count beside
  // it and in its name.
  let state = await page.evaluate(() => ({
    like: document.querySelector('[data-mark="like"]').getAttribute("aria-label"),
    pressed: document.querySelector('[data-mark="like"]').getAttribute("aria-pressed"),
    likes: document.querySelector('[data-mark="like"] .n')?.textContent || "",
    dialog: Boolean(document.querySelector("dialog.sign-in")),
    kept: Boolean(JSON.parse(localStorage.getItem("brickworks.session") || "null")?.refresh_token),
  }));
  check(`signed in, and the like went through: ${state.like}`,
    !state.dialog && state.pressed === "true" && state.like === "Like, 1 like" && state.likes === "1" && state.kept);
  // Save: the card's control (web/keep.js, lists2a), Saved at a tap, and
  // its arrow's panel of their lists, Saved first (docs/SOCIAL.md D2).
  const keepAt = `#marks .keep[data-keep="model:${modelId}"]`;
  await page.click(`${keepAt} [data-keep-main]`);
  await page.waitForFunction((at) => document.querySelector(`${at} [data-keep-main]`)?.getAttribute("aria-pressed") === "true",
    keepAt, { timeout: 15000 }).catch(() => {});
  check(`kept in Saved: pressed ${await page.getAttribute(`${keepAt} [data-keep-main]`, "aria-pressed")}`,
    (await page.getAttribute(`${keepAt} [data-keep-main]`, "aria-pressed")) === "true");
  await page.click(`${keepAt} [data-keep-more]`);
  await page.waitForSelector("dialog.keep-panel[open]", { timeout: 15000 });
  await page.click("dialog.keep-panel .keep-new-open");
  await page.fill("dialog.keep-panel .keep-new input[type=text]", LIST);
  await page.click("dialog.keep-panel .keep-new button[type=submit]");
  await page.waitForFunction((name) => [...document.querySelectorAll("dialog.keep-panel .keep-row")]
    .some((row) => row.querySelector(".keep-name")?.textContent === name && row.querySelector("input")?.checked), LIST, { timeout: 15000 })
    .catch(() => {});
  const listed = await page.evaluate(() => [...document.querySelectorAll("dialog.keep-panel .keep-row")]
    .map((row) => `${row.querySelector(".keep-name")?.textContent}:${Boolean(row.querySelector("input")?.checked)}`));
  check(`Saved first, and a list made with the house in it: ${listed.join(", ")}`, listed[0] === "Saved:true" && listed.includes(`${LIST}:true`));
  check("the lists' panel open at 1280 px: nothing sideways", !(await sideways(page)));
  await shot(page, "2_model_marked-laptop.png", false);
  await page.keyboard.press("Escape");

  // --- 3. /profile
  console.log("their profile page");
  await page.goto(`${site}/profile`, { waitUntil: "load", timeout: 60000 });
  await page.waitForFunction(() => document.documentElement.dataset.profile, null, { timeout: 30000 }).catch(() => {});
  state = await page.evaluate(() => ({ ready: document.documentElement.dataset.profile,
    start: !document.getElementById("start").hidden, name: document.getElementById("name").value,
    tab: document.querySelector("#tabs [aria-current=page]")?.dataset.tab || "",
    favourites: [...document.querySelectorAll("#favourites .model")].map((a) => a.dataset.id),
    lists: [...document.querySelectorAll("#lists .list-mine input:not([type=checkbox])")].map((i) => i.value) }));
  check(`signed in there too, no profile yet: two fields to make one, no name made from the address ("${state.name}"), `
    + `on the ${state.tab} tab`, state.ready === "ready" && state.start && state.name === "" && state.tab === "saved");
  check(`the house in their saved models, and their list (${state.favourites.length}, ${state.lists.join(", ")})`,
    state.favourites.includes(modelId) && state.lists.includes(LIST));
  await page.fill("#name", "Flow Visitor");
  await page.fill("#handle", visitorHandle);
  await page.click("#save");
  await page.waitForFunction(() => /Saved|handle|name/.test(document.getElementById("profile-said").textContent), null, { timeout: 15000 }).catch(() => {});
  await page.waitForFunction(() => !document.getElementById("me").hidden, null, { timeout: 15000 }).catch(() => {});
  check(`a name and a handle make their profile, drawn at once: "${await page.textContent("#title")}", `
    + `"${await page.textContent("#profile-said")}"`, (await page.textContent("#profile-said")) === "Saved."
    && (await page.textContent("#title")) === "Flow Visitor" && (await page.getAttribute("#view", "href")) === `/u/${visitorHandle}`);
  // The rest from Edit profile: shown with no reload.
  await page.click("#edit");
  await page.waitForSelector("dialog#edit-dialog[open]", { timeout: 15000 });
  await page.fill("#bio", "Looks at houses.");
  await page.click("#save");
  await page.waitForFunction(() => !document.querySelector("dialog#edit-dialog[open]")
    && document.getElementById("bio-shown").textContent === "Looks at houses.", null, { timeout: 15000 }).catch(() => {});
  check(`Edit profile: their words on the page at once, the dialog closed ("${await page.textContent("#bio-shown")}")`,
    (await page.textContent("#bio-shown")) === "Looks at houses." && !(await page.isVisible("dialog#edit-dialog")));
  await page.click('#tabs a[data-tab="saved"]');
  await page.waitForSelector("#lists .list-mine", { timeout: 15000 });
  const listId = await page.evaluate((name) => [...document.querySelectorAll("#lists .list-mine")]
    .find((one) => one.querySelector(".list-top input").value === name)?.dataset.id || "", LIST);
  const row = page.locator(`#lists .list-mine[data-id="${listId}"]`);
  await row.locator('input[type="checkbox"]').check();
  await row.locator("button", { hasText: "Save" }).click();
  await page.waitForFunction(() => /Saved/.test(document.getElementById("lists-said").textContent), null, { timeout: 15000 }).catch(() => {});
  check(`the list made public, with a page: /c/${listId}`, /^[A-Za-z0-9]{10}$/.test(listId || "")
    && !(await row.locator("a", { hasText: "Its page" }).isHidden()));
  await shot(page, "3_profile-laptop.png");

  // --- 4. The pages anybody sees. Asked with tests=1: the owner signed in
  // at a test address, so the house is a test model, which a page shows
  // nobody who does not ask (api/people.js).
  console.log("the collection's page and the owner's profile, signed out");
  const stranger = await browser.newContext({ viewport: { width: 1280, height: 900 }, extraHTTPHeaders: headers });
  const look = await stranger.newPage();
  listen(look, "stranger");
  await look.goto(`${site}/c/${listId}?tests=1`, { waitUntil: "load", timeout: 60000 });
  state = await look.evaluate(() => ({ title: document.querySelector("h1")?.textContent,
    by: document.querySelector(".handle")?.textContent, cards: [...document.querySelectorAll(".model")].map((a) => a.dataset.id) }));
  check(`/c/${listId}: "${state.title}", ${state.by}, the house in it`, state.title === LIST && state.cards.includes(modelId)
    && /Flow Visitor/.test(state.by || ""));
  await shot(look, "4_collection-laptop.png");
  await look.goto(`${site}/u/${ownerHandle}?tests=1`, { waitUntil: "load", timeout: 60000 });
  state = await look.evaluate(() => ({ title: document.querySelector("h1")?.textContent,
    cards: [...document.querySelectorAll(".model")].map((a) => a.dataset.id) }));
  check(`/u/${ownerHandle}: "${state.title}", the house credited to them`, state.title === "Flow Owner" && state.cards.includes(modelId));
  await shot(look, "5_profile_public-laptop.png");
  // Nothing of theirs in the gallery, a public list: their page is its
  // Lists, the one section left as its heading; an empty Models is not
  // offered on somebody else's page, and asked for, Lists is what opens
  // (pagefinish: an empty tab was a dead end).
  await look.goto(`${site}/u/${visitorHandle}`, { waitUntil: "load", timeout: 60000 });
  const listsOnly = () => ({ lists: [...document.querySelectorAll(".list-card b")].map((b) => b.textContent),
    tab: document.querySelector(".tabs [aria-current=page], .work > .work-head")?.dataset.tab || "",
    row: Boolean(document.querySelector(".work > .tabs")), models: Boolean(document.querySelector('[data-tab="models"]')) });
  state = await look.evaluate(listsOnly);
  await look.goto(`${site}/u/${visitorHandle}?tab=models`, { waitUntil: "load", timeout: 60000 });
  state.asked = await look.evaluate(listsOnly);
  check(`/u/${visitorHandle}: their public list (the ${state.tab} section, ${state.row ? "a row of tabs" : "its heading"}), `
    + `no Models while nothing of theirs is in the gallery, and ?tab=models opens ${state.asked.tab}`,
    state.tab === "lists" && !state.row && !state.models && state.lists.includes(LIST)
    && state.asked.tab === "lists" && state.asked.lists.includes(LIST));

  // --- 5. At a phone's width.
  console.log("at 390 px");
  const phone = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2,
    extraHTTPHeaders: headers, userAgent: PERSON });
  const kept = await page.evaluate(() => localStorage.getItem("brickworks.session"));
  await phone.addInitScript((value) => { try { localStorage.setItem("brickworks.session", value); } catch {} }, kept);
  const small = await phone.newPage();
  listen(small, "phone");
  for (const [where, name] of [[`/m/${modelId}`, "model"], ["/profile", "profile"], ["/profile?tab=saved", "profile_saved"],
    ["/settings", "settings"], [`/c/${listId}?tests=1`, "collection"],
    [`/u/${ownerHandle}?tests=1`, "profile_public"]]) {
    await small.goto(site + where, { waitUntil: "load", timeout: 60000 });
    await small.waitForTimeout(1500);
    if (name === "model") await small.click("#marks .keep [data-keep-more]").catch(() => {});
    check(`${where} at 390 px: nothing sideways`, !(await sideways(small)));
    await shot(small, `6_${name}-phone.png`);
  }
  await phone.close();

  // --- 6. Their profile as a home, their settings, then the account
  // deleted from Settings.
  console.log("their profile, their settings, and deleting the account from Settings");
  await page.goto(`${site}/profile`, { waitUntil: "load", timeout: 60000 });
  await page.waitForFunction(() => document.documentElement.dataset.profile === "ready", null, { timeout: 30000 }).catch(() => {});
  state = await page.evaluate(() => ({ title: document.getElementById("title").textContent,
    handle: document.getElementById("handle-line").textContent, page: document.getElementById("view").getAttribute("href"),
    tabs: [...document.querySelectorAll("#tabs a:not([hidden])")].map((a) => a.dataset.tab),
    nav: document.querySelector(".site-head .nav a[data-account]")?.firstChild?.textContent.trim() || "" }));
  check(`their page, theirs to change: "${state.title}", "${state.handle}", ${state.page}, ${state.tabs.join(" · ")}`,
    state.title === "Flow Visitor" && state.handle.startsWith(`@${visitorHandle}`) && state.page === `/u/${visitorHandle}`
    && state.tabs.join(" ") === "models builds saved sets insights achievements");
  check(`the header says Account while signed in: "${state.nav}"`, state.nav === "Account");
  await shot(page, "7_account-laptop.png");
  await page.click('#tabs a[data-tab="saved"]');
  await page.waitForFunction(() => !/^The designers/.test(document.getElementById("following-said").textContent), null, { timeout: 15000 }).catch(() => {});
  await page.click('#tabs a[data-tab="sets"]');
  await page.waitForFunction(() => !document.getElementById("coll-empty").hidden || document.querySelector("#coll-themes .model"), null, { timeout: 15000 }).catch(() => {});
  state = await page.evaluate(() => ({ following: document.getElementById("following-said").textContent,
    owned: document.getElementById("coll-empty").textContent,
    favourites: [...document.querySelectorAll("#favourites .model")].map((a) => a.dataset.id) }));
  check(`its tabs drawn: the house kept; following "${state.following.slice(0, 30)}"; sets "${state.owned.slice(0, 30)}"`,
    state.favourites.includes(modelId) && /^Nobody yet/.test(state.following) && /^Nothing here yet/.test(state.owned));
  await page.goto(`${site}/settings`, { waitUntil: "load", timeout: 60000 });
  await page.waitForFunction(() => document.documentElement.dataset.settings === "ready", null, { timeout: 30000 }).catch(() => {});
  state = await page.evaluate(() => ({ who: document.getElementById("who").textContent,
    claude: document.getElementById("claude-said").textContent, profile: document.getElementById("profile-line").textContent }));
  check(`/settings: "${state.who.slice(0, 50)}", Claude "${state.claude.slice(0, 30)}", "${state.profile.slice(0, 40)}"`,
    state.who.includes(visitorEmail) && /^Not connected/.test(state.claude) && state.profile.includes(`/u/${visitorHandle}`));
  await shot(page, "7_settings-laptop.png");
  visitorId = await page.evaluate(() => {
    try {
      return JSON.parse(localStorage.getItem("brickworks.session") || "{}").user_id || "";
    } catch {
      return "";
    }
  });
  await answerAsks(page, { times: 1 });
  await page.click("#delete-part summary");
  await page.fill("#delete-confirm", visitorEmail);
  await page.click("#delete-go");
  await page.waitForFunction(() => document.documentElement.dataset.deleted === "yes", null, { timeout: 30000 }).catch(() => {});
  state = await page.evaluate(() => ({ deleted: document.documentElement.dataset.deleted === "yes",
    out: !document.getElementById("signed-out").hidden, said: document.querySelector("#signed-out .lede").textContent,
    kept: localStorage.getItem("brickworks.session"),
    nav: document.querySelector(".site-head .nav a[data-account]")?.textContent.trim() || "" }));
  check(`deleted from Settings: signed out, the header says "${state.nav}", "${state.said.slice(0, 40)}"`,
    state.deleted && state.out && !state.kept && state.nav === "Sign in" && /deleted/.test(state.said));
  deletedByPage = state.deleted && !(await accountExists(visitorEmail));
  check("and gone from the sign-in service", deletedByPage);
  await shot(page, "8_account_deleted-laptop.png");
  await stranger.close();
  await context.close();
} catch (trouble) {
  failed += 1;
  console.log(`  FAIL  ${trouble.stack || trouble}`);
} finally {
  check(`no script errors or refused requests (${errors.length})`, errors.length === 0);
  for (const line of errors.slice(0, 6)) console.log(`        ${line}`);
  await browser.close();
  if (modelId && owner) {
    const again = await mintSession(ownerEmail).catch(() => null);
    if (again) await api(`/api/share?op=unpublish&id=${modelId}`, { method: "POST", token: again.access_token });
  }
  // How often each did things (supabase/moderation.sql act_log), which does
  // not go with an account.
  const secret = process.env.SUPABASE_SECRET_KEY || "";
  // The visitor deleted their own (step 6): never minted again, which would
  // make the account anew.
  const ids = [];
  for (const email of deletedByPage ? [ownerEmail] : [ownerEmail, visitorEmail]) {
    const one = await mintSession(email).catch(() => null);
    if (one && one.kept.user_id) ids.push(one.kept.user_id);
  }
  if (deletedByPage && visitorId) ids.push(visitorId);
  for (const id of ids) {
    await fetch(`${String(process.env.SUPABASE_URL || "").replace(/\/+$/, "")}/rest/v1/act_log?who=eq.${id}`,
      { method: "DELETE", headers: { apikey: secret, authorization: `Bearer ${secret}` } }).catch(() => {});
  }
  const gone = [await deleteAccount(ownerEmail), deletedByPage || await deleteAccount(visitorEmail)];
  check("both throwaway accounts deleted, and everything of theirs with them", gone.every(Boolean));
}
console.log(failed ? `${failed} FAILED` : "people can sign in from a model, like it, keep it, collect it and be found by name");
process.exit(failed ? 1 : 0);
