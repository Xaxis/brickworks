// A response reaches the member (commfixA; uxaudit16's TEN.md 1 to 3), in a
// real browser and over the API: asked at their first public act, told of a
// follow, told their founding number, and mailed the day's email of both,
// with its one-press stop.
//
//   tools/export.sh web       (not needed: --site, the default here, is the site alone)
//   node --env-file=.env tools/web/relay_server.mjs 9260 --static=build/web --live-db &
//   node --env-file=.env tools/web/responses_flow.mjs --url=http://127.0.0.1:9260 --out=DIR
//   BW_BYPASS=$VERCEL_BYPASS node tools/web/responses_flow.mjs --url=<preview> --out=DIR
//
// It writes, so on the live project it goes through the live-db lock
// (tools/release/live_db.sh). Throwaway accounts at Resend test addresses
// (their day's email a dry run: rendered and kept, never sent), deleted at
// the end with their models: Ada lists her first model saying yes to the
// ask, Cy lists hers saying no, Bob (never asked) follows Ada and comments
// on her model.
//
//   1. Ada's first listed model: the answer tells her founding builder
//      number and keeps her yes (comments, own versions, follows by email);
//      asked again, she is not offered it. Cy's no is kept: asked, nothing on.
//   2. Bob follows Ada, then comments: her notifications have "Bob Responses
//      started following you" in a group of the day, beside the comment, and
//      her count has both. Nobody's list of followers is shown anywhere.
//      Ada follows Bob, who was never asked and never chose follows: he is
//      told nothing and his count stays, so a site or app from before the
//      file never counts a row it has no words for.
//   3. The comment tells her at once, a dry run: the day's email names the
//      comment and the follow, and has its one-press stop where this
//      deployment signs one (NEWS_UNSUB_SECRET).
//   4. /notifications at 1280 and 390: the follow's group drawn, its line
//      linking Bob's page; Settings' grid has the follow's row, its email
//      ticked for Ada.
//   5. The stop: opened in a browser it asks first (a link checker changes
//      nothing); pressed, everything the day's email tells of is off.
//
// Before supabase/responses_reach.sql is applied the ask is not offered
// (ready false) and nothing is told of a follow: each of 1 to 5 fails.
//
// Pictures in --out.
import { launch } from "./browser.mjs";
import { deleteAccount, mintSession, STORAGE_KEY } from "./session.mjs";
import { mkdirSync, readFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
import path from "node:path";
import { fileURLToPath } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "../..");
const site = String(args.url || "http://127.0.0.1:9260").replace(/\/+$/, "").replace(/\/app$/, "");
if (/^https:\/\/(?:www\.)?brickworks\.diy\b/.test(site) && !args.live) {
  console.error("responses_flow: never against brickworks.diy without --live");
  process.exit(2);
}
const out = path.resolve(String(args.out || "shots/responses"));
mkdirSync(out, { recursive: true });
const bypass = process.env.BW_BYPASS || "";
const headers = bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};
const SUPABASE = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
const SECRET = process.env.SUPABASE_SECRET_KEY || "";
const rand = randomBytes(4).toString("hex");
const adaEmail = `delivered+bw-reach-ada-${rand}@resend.dev`;
const bobEmail = `delivered+bw-reach-bob-${rand}@resend.dev`;
const cyEmail = `delivered+bw-reach-cy-${rand}@resend.dev`;
const ADA = `bwr-ada-${rand}`;
const BOB = `bwr-bob-${rand}`;
const CY = `bwr-cy-${rand}`;
const ON = /^On: once a day we email you at .+ when someone comments, makes their own version or follows you\.$/;

let failed = 0;
const check = (what, ok) => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failed += 1;
  return ok;
};
const errors = [];
const picture = readFileSync(path.join(root, "web/share.png")).toString("base64");
const model = (name) => `0 ${name}\r\n0 Name: reach.ldr\r\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\r\n0 STEP\r\n`
  + `1 1 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\r\n0 STEP\r\n0 // responses flow ${rand} ${name}\r\n`;

const browser = await launch({ quiet: true, signedOut: true });

async function context({ as = null, width = 1280, height = 900, phone = false, theme = "light" } = {}) {
  const made = await browser.newContext({ viewport: { width, height }, extraHTTPHeaders: headers, colorScheme: theme,
    ...(phone ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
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
    if (/SCRIPT ERROR|Parse Error|Content Security Policy|Refused to/.test(m.text())) errors.push(`${who}: ${m.text().slice(0, 220)}`);
  });
}

const shot = (page, name, full = false) => page.screenshot({ path: path.join(out, name), fullPage: full, timeout: 90000 })
  .catch((trouble) => console.log(`  --    no picture ${name}: ${String(trouble).split("\n")[0]}`));
const sideways = (page) => page.evaluate(() => document.documentElement.scrollWidth > document.documentElement.clientWidth + 1);

async function api(pathname, { method = "GET", token, body, redirect = "follow" } = {}) {
  const sent = { ...headers };
  if (token) sent.authorization = `Bearer ${token}`;
  if (body !== undefined) sent["content-type"] = "application/json";
  const reply = await fetch(`${site}${pathname}`, { method, headers: sent, redirect,
    body: body === undefined ? undefined : JSON.stringify(body) });
  return { status: reply.status, location: reply.headers.get("location") || "", body: await reply.json().catch(() => ({})) };
}

async function until(page, test, what, seconds = 30, arg = null) {
  const end = Date.now() + seconds * 1000;
  for (;;) {
    const value = await page.evaluate(test, arg).catch(() => null);
    if (value) return value;
    if (Date.now() > end) throw new Error(`${what}: not within ${seconds} s`);
    await page.waitForTimeout(300);
  }
}

/// [owner]'s day's email the API said it told ([id]), as the project kept
/// it (comment_digest_kept, with the secret key: no key reads comment_digests).
async function digestOf(owner, id) {
  if (!id) return null;
  const reply = await fetch(`${SUPABASE}/rest/v1/rpc/comment_digest_kept`, { method: "POST",
    headers: { apikey: SECRET, authorization: `Bearer ${SECRET}`, "content-type": "application/json" },
    body: JSON.stringify({ one: id }) }).catch(() => null);
  const row = reply && reply.ok ? await reply.json().catch(() => null) : null;
  return row && row.owner === owner ? row : null;
}

/// /notifications as drawn: [{key, follows, name, rows: [{kind, text, href, avatar}]}].
const listDrawn = (page) => page.evaluate(() => [...document.querySelectorAll("ol.notices .notice")].map((li) => ({
  key: li.dataset.key || "", follows: li.dataset.follows || "", name: li.querySelector(".row-title a")?.textContent.trim() || "",
  icon: li.querySelector(".pic svg.icon use")?.getAttribute("href") || "",
  rows: [...li.querySelectorAll(".lines li")].map((row) => ({ kind: row.dataset.kind,
    text: (row.querySelector(".what")?.textContent || "").replace(/\s+/g, " ").trim(),
    href: row.querySelector("a")?.getAttribute("href") || "", avatar: Boolean(row.querySelector(".avatar")) })) })));

let ada = null;
let bob = null;
let cy = null;
const made = [];
try {
  // --- 1. the ask at the first public act ----------------------------------
  console.log("Ada lists her first model and says yes; Cy lists hers and says no");
  [ada, bob, cy] = await Promise.all([mintSession(adaEmail), mintSession(bobEmail), mintSession(cyEmail)]);
  const profiles = await Promise.all([[ada, ADA, "Ada Responses"], [bob, BOB, "Bob Responses"], [cy, CY, "Cy Responses"]]
    .map(([who, handle, name]) => api("/api/people?op=profile", { method: "POST", token: who.access_token, body: { handle, name } })));
  check(`profiles: ${profiles.map((one) => one.status).join(", ")}`, profiles.every((one) => one.status === 200));
  const before = await api("/api/people?op=responses_mail", { token: ada.access_token });
  check(`never asked, Ada is offered the ask: ${before.status} ${JSON.stringify(before.body)}`,
    before.status === 200 && before.body.ready === true && before.body.asked === false && before.body.on === false);
  const tower = await api("/api/share", { method: "POST", token: ada.access_token,
    body: { name: "Responses Flow Tower", author: "Ada Responses", model: model("Responses Flow Tower"), image: picture,
      listed: true, responses_mail: true } });
  made.push([tower.body.id, ada]);
  check(`her tower in the gallery: ${tower.status} /m/${tower.body.id}`, tower.status === 201 && Boolean(tower.body.id));
  check(`its answer tells her founding builder number: ${tower.body.founder}`, Number.isInteger(tower.body.founder) && tower.body.founder >= 1);
  check(`...and keeps her yes: ${JSON.stringify(tower.body.responses_mail)}`, tower.body.responses_mail?.asked === true
    && tower.body.responses_mail?.on === true && tower.body.responses_mail?.email === adaEmail);
  const again = await api("/api/share", { method: "POST", token: ada.access_token,
    body: { id: tower.body.id, name: "Responses Flow Tower", author: "Ada Responses", model: model("Responses Flow Tower"),
      image: picture, listed: true } });
  check(`published again, it says no number twice (${again.status}, founder ${again.body.founder ?? "none"})`,
    again.status === 200 && again.body.founder === undefined);
  const after = await api("/api/people?op=responses_mail", { token: ada.access_token });
  check(`asked once: not offered again (${JSON.stringify(after.body)})`, after.body.asked === true && after.body.on === true);
  const mail = await api("/api/people?op=me", { token: ada.access_token });
  check(`Settings reads her yes back: comments ${mail.body.mail?.comments}, remixes ${mail.body.mail?.remixes}`,
    mail.body.mail?.comments === true && mail.body.mail?.remixes === true);
  const prefs = await api("/api/people?op=notification_prefs", { token: ada.access_token });
  check(`...and a follow by email among the twelve kinds: ${JSON.stringify(prefs.body.email)}`,
    prefs.body.ready === true && prefs.body.kinds?.includes("follow") && prefs.body.email?.includes("follow")
    && prefs.body.here?.includes("follow"));
  const shed = await api("/api/share", { method: "POST", token: cy.access_token,
    body: { name: "Responses Flow Shed", author: "Cy Responses", model: model("Responses Flow Shed"), image: picture,
      listed: true, responses_mail: false } });
  made.push([shed.body.id, cy]);
  check(`Cy's no is kept: ${shed.status} ${JSON.stringify(shed.body.responses_mail)}`, shed.status === 201
    && shed.body.responses_mail?.asked === true && shed.body.responses_mail?.on === false);

  // --- 2. a follow and a comment ------------------------------------------
  console.log("Bob follows Ada, and comments on her tower");
  const follow = await api("/api/people?op=follow", { method: "POST", token: bob.access_token, body: { handle: ADA, on: true } });
  check(`Bob follows her: ${follow.status}, ${follow.body.followers} follower`, follow.status === 200 && follow.body.followers === 1);
  const comment = await api("/api/people?op=comment", { method: "POST", token: bob.access_token,
    body: { model: tower.body.id, version: 1, body: "Love the tower. Following you for the next one." } });
  check(`his comment: ${comment.status}, and Ada told at once, a dry run (${JSON.stringify(comment.body.told)})`,
    comment.status === 201 && comment.body.told?.state === "dry" && Boolean(comment.body.told?.id));
  // Counted before her list is opened, which marks what it shows seen.
  const counts = await api("/api/people?op=feed_count", { token: ada.access_token });
  check(`her count has both: ${JSON.stringify({ count: counts.body.count, notifications: counts.body.notifications })}`,
    counts.body.notifications >= 2);
  const listed = await api("/api/people?op=notifications", { token: ada.access_token });
  const followed = (listed.body.groups || []).find((one) => one.follows);
  const row = followed?.rows?.[0];
  check(`her notifications: a group of the day's followers, "${followed?.name}", key ${followed?.key}`,
    listed.status === 200 && Boolean(followed) && followed.name === "New followers today"
    && /^follows-\d{4}-\d{2}-\d{2}$/.test(String(followed.key || "")));
  check(`...its line "${row?.line?.replace("{who}", row?.who)}" → ${row?.link}`, row?.kind === "follow"
    && row.line === "{who} started following you" && row.who === "Bob Responses" && row.link === `/u/${BOB}`
    && followed.rows.length === 1);
  check("...beside the comment on her tower", (listed.body.groups || []).some((one) => one.model === tower.body.id
    && one.rows.some((r) => r.kind === "comment" && /Following you for the next one/.test(r.said || ""))));
  // Never asked, never chose: Bob hears of no follow, so a site or app from
  // before supabase/responses_reach.sql never counts one it has no words for.
  const bobBefore = await api("/api/people?op=feed_count", { token: bob.access_token });
  const back = await api("/api/people?op=follow", { method: "POST", token: ada.access_token, body: { handle: BOB, on: true } });
  const bobAfter = await api("/api/people?op=feed_count", { token: bob.access_token });
  const bobList = await api("/api/people?op=notifications", { token: bob.access_token });
  const bobPrefs = await api("/api/people?op=notification_prefs", { token: bob.access_token });
  check(`Ada follows Bob, never asked: ${back.status}; his count ${bobBefore.body.notifications} → ${bobAfter.body.notifications}, `
    + `no follow group (${(bobList.body.groups || []).filter((one) => one.follows).length}), here without a follow`,
    back.status === 200 && bobAfter.body.notifications === bobBefore.body.notifications
    && !(bobList.body.groups || []).some((one) => one.follows) && !bobPrefs.body.here?.includes("follow"));
  const list = await api(`/api/people?op=follows&handle=${ADA}`);
  check(`her followers stay a count: ${list.body.followers}, and nobody named (${Object.keys(list.body).join(",")})`,
    list.body.followers === 1 && !JSON.stringify(list.body).includes(BOB));

  // --- 3. the day's email -------------------------------------------------
  console.log("the day's email: the comment and the follow");
  const digest = await digestOf(ada.kept.user_id, comment.body.told?.id);
  const body = String(digest?.body || "");
  check(`kept, a dry run: "${digest?.subject}"`, digest?.state === "dry"
    && digest.subject === "Brickworks: a comment on your model, and one more thing for you");
  check("...naming Bob's comment and his follow, each with its link",
    /Love the tower\. Following you for the next one\./.test(body) && body.includes("Bob Responses started following you")
    && body.includes(`/u/${BOB}`) && body.includes(`/m/${tower.body.id}#comment-`));
  const stop = /Stop them in one press: (\S+)/.exec(body)?.[1] || "";
  if (stop) check(`...with its one-press stop: ${stop.replace(/t=[^&#.]+|\.[A-Za-z0-9_-]{20,}/, "…")}`,
    /\/settings\?stop=[0-9a-f-]{36}\.[A-Za-z0-9_-]{20,64}#email-part$/.test(stop));
  else check("...its foot says Settings, where this deployment signs no stop (no NEWS_UNSUB_SECRET)",
    /Turn them off there\./.test(body));
  // Never knocked (op=digest): on the live project the knock sends every
  // owner's real email that is due.

  // --- 4. the pages -------------------------------------------------------
  console.log("her notifications and Settings");
  const adaSite = await context({ as: ada });
  const page = await adaSite.newPage();
  listen(page, "Ada");
  await page.goto(`${site}/notifications`, { waitUntil: "load" });
  await until(page, () => document.documentElement.dataset.notifications === "ready", "her list");
  const drawn = await listDrawn(page);
  const day = drawn.find((one) => one.follows);
  check(`drawn: "${day?.name}", the people icon ${day?.icon}, "${day?.rows[0]?.text}" → ${day?.rows[0]?.href}, his avatar ${day?.rows[0]?.avatar}`,
    day?.name === "New followers today" && /#people$/.test(day.icon) && /^Bob Responses started following you/.test(day.rows[0]?.text || "")
    && day.rows[0].href === `/u/${BOB}` && day.rows[0].avatar);
  await shot(page, "1_notifications_follow-1280-light.png", true);
  await page.click('#kinds a[data-kind="followers"]').catch(() => {});
  await page.waitForTimeout(500);
  const only = await listDrawn(page);
  check(`Show: Followers leaves the day's followers alone (${only.length} groups shown of ${drawn.length})`,
    await page.evaluate(() => [...document.querySelectorAll("#groups > .notice")].filter((li) => !li.hidden)
      .every((li) => "follows" in li.dataset)));
  const phoneSite = await context({ as: ada, width: 390, height: 844, phone: true, theme: "dark" });
  const phone = await phoneSite.newPage();
  listen(phone, "Ada's phone");
  await phone.goto(`${site}/notifications`, { waitUntil: "load" });
  await until(phone, () => document.documentElement.dataset.notifications === "ready", "her list at 390");
  check(`at 390 px: the follow's group, nothing sideways`, (await listDrawn(phone)).some((one) => one.follows) && !(await sideways(phone)));
  await shot(phone, "2_notifications_follow-390-dark.png");
  await page.goto(`${site}/settings#notifications`, { waitUntil: "load" });
  const grid = await until(page, () => {
    const row = document.querySelector('#kinds tr[data-notice="follow"]');
    const boxes = row ? [...row.querySelectorAll("input[data-channel]")] : [];
    return boxes.length === 3 && boxes.every((box) => !box.disabled)
      ? { name: row.querySelector("th").textContent.trim(), on: boxes.map((box) => `${box.dataset.channel}:${box.checked}`) } : null;
  }, "Settings' follow row", 30).catch(() => null);
  check(`Settings: "${grid?.name}" ${grid?.on.join(", ")}`, grid?.name === "People who start following you"
    && grid.on.join(",") === "here:true,push:false,email:true");
  await page.locator('#kinds tr[data-notice="follow"]').scrollIntoViewIfNeeded().catch(() => {});
  await shot(page, "3_settings_follow-1280-light.png");

  // --- 5. the one-press stop ----------------------------------------------
  if (stop) {
    console.log("the one-press stop");
    const asked = new URL(stop);
    const [a, t] = String(asked.searchParams.get("stop") || "").split(".");
    const looked = await api(`/api/people?op=digest_stop&a=${a}&t=${t}`, { redirect: "manual" });
    check(`opened by a link checker: ${looked.status} to ${looked.location}, nothing stopped`, looked.status === 303
      && looked.location === `/settings?stop=${a}.${t}#email-part`
      && (await api("/api/people?op=responses_mail", { token: ada.access_token })).body.on === true);
    const visitor = await context();
    const stopPage = await visitor.newPage();
    listen(stopPage, "the stop");
    await stopPage.goto(`${site}/settings?stop=${a}.${t}#email-part`, { waitUntil: "load" });
    await until(stopPage, () => document.querySelector("#unsubscribe-go") && !document.querySelector("#unsubscribed").hidden, "the stop's ask");
    const words = await stopPage.evaluate(() => [document.querySelector("#unsubscribed").textContent.trim(),
      document.querySelector("#unsubscribe-go").textContent.trim()]);
    check(`it asks first: "${words[0]}" [${words[1]}]`, words[0] === "Stop the day’s email from Brickworks to this address?"
      && words[1] === "Stop these emails");
    await shot(stopPage, "4_stop_ask-1280-light.png");
    await stopPage.click("#unsubscribe-go");
    await until(stopPage, () => /^Stopped:/.test(document.querySelector("#unsubscribed").textContent), "stopped");
    const off = await api("/api/people?op=responses_mail", { token: ada.access_token });
    const kinds = await api("/api/people?op=notification_prefs", { token: ada.access_token });
    check(`pressed: everything off (${JSON.stringify(off.body)}, email ${JSON.stringify(kinds.body.email)}), asked kept`,
      off.body.on === false && off.body.asked === true && Array.isArray(kinds.body.email) && kinds.body.email.length === 0);
    const forged = await api(`/api/people?op=digest_stop&a=${a}&t=${"x".repeat(32)}`, { method: "POST", body: {} });
    check(`a link that is not one of ours: ${forged.status}`, forged.status === 400);
  }
} catch (trouble) {
  failed += 1;
  console.log(`  FAIL  ${String(trouble.stack || trouble).split("\n").slice(0, 3).join(" | ")}`);
} finally {
  for (const [id, who] of made) {
    if (id && who) await api(`/api/share?op=unpublish&id=${id}`, { method: "POST", token: who.access_token }).catch(() => {});
  }
  await browser.close();
  for (const email of [adaEmail, bobEmail, cyEmail]) await deleteAccount(email).catch(() => {});
}
for (const error of errors) console.log(`  page: ${error}`);
check("no page errors", errors.length === 0);
console.log(failed ? `${failed} FAILED` : "responses: asked at the first public act, a follow told, the founder said, the day's email and its stop");
process.exit(failed ? 1 : 0);
