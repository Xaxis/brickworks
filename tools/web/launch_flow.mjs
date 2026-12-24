// The console's Launch board (/admin#launch, launchboard, 2026-12-23; web/admin-launch.js,
// api/_console_launch.js, api/_launch.js; docs/ADMIN.md) in a real browser, used as its owner uses it,
// against a local relay holding supabase/launch.sql (tools/web/launch_stand_in.mjs). Local only: it sets
// the server's own variables and releases.json, which no deployment lets a check do.
//
//   set -a; . ./.env; set +a
//   node tools/web/relay_server.mjs 17870 --hold=launch --owner=delivered+bw-launch-owner@resend.dev &
//   node tools/web/launch_flow.mjs --url=http://127.0.0.1:17870 --owner=delivered+bw-launch-owner@resend.dev --out=DIR
//
//   1. The gate: ?op=launch and ?op=launch_note answer 401 signed out, and nothing is kept.
//   2. The box's facts written by tools/launch_facts.py into the stand-in (its PostgREST), the launch draft's two
//      (docs/LAUNCH_DAY.md: launch.plan and launch.capacity) among them.
//   3. /admin with no section opens on Launch: "N of M done", the bar, and the areas. With no OAuth keys,
//      Sign in with Google and GitHub wait on the owner, with the callback to paste; with a releases.json of
//      Linux alone, the download page offers 1 of 3; the weekly build is Done from the box's status line. Launch
//      day: the draft waits on the owner, linked on GitHub; the site holds a launch day says what breaks first.
//   4. Google's two keys set on the server (stand-in values): Google is Done, GitHub still waits.
//   5. A releases.json with all three systems: the download page, macOS and Windows are Done.
//   6. A note to the lead, a choice (the leftovers: Delete them) and "I've done my part" (macOS signing),
//      each kept, shown under its item with its time, in the audit, and read back by tools/launch_status.py.
//   7. Pictures at 1280 (light and dark) and 390, in --out.
//
// The minted owner (a Resend test address the relay was given as its owner) is deleted at the end. It
// passes when it ends "launch_flow: all ok".
import { launch } from "./browser.mjs";
import { deleteAccount, mintSession, STORAGE_KEY } from "./session.mjs";
import { mkdirSync, readFileSync } from "node:fs";
import { spawnSync } from "node:child_process";
import path from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = String(args.url || "").replace(/\/+$/, "");
const owner = String(args.owner || "").trim().toLowerCase();
if (!/^http:\/\/(127\.0\.0\.1|localhost):\d+$/.test(site) || !/^[^@]+@resend\.dev$/.test(owner)
  || owner === String(process.env.MASTER_EMAIL || "").trim().toLowerCase()) {
  console.error("launch_flow: --url=http://127.0.0.1:PORT (a relay --hold=launch) and --owner=<the resend.dev address it was given>");
  process.exit(2);
}
const out = args.out || "shots/launch";
mkdirSync(out, { recursive: true });

let failed = 0;
const check = (what, ok, said = "") => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}${said ? `: ${said}` : ""}`);
  if (!ok) failed += 1;
  return ok;
};
const errors = [];
const until = (page, test, arg = null, timeout = 30000) => page.waitForFunction(test, arg, { timeout }).then(() => true, () => false);

async function api(pathname, { method = "GET", token, body } = {}) {
  const sent = {};
  if (token) sent.authorization = `Bearer ${token}`;
  if (body !== undefined) sent["content-type"] = "application/json";
  const reply = await fetch(site + pathname, { method, headers: sent, body: body === undefined ? undefined : JSON.stringify(body) });
  return { status: reply.status, json: await reply.json().catch(() => null) };
}
const held = (body) => api("/__held/launch", body ? { method: "POST", body } : {}).then((one) => one.json);

/// A releases.json offering [systems], from the checkout's own (its newest release, a file a system).
function releasesFor(systems) {
  const mine = JSON.parse(readFileSync(path.join(ROOT, "web/releases.json"), "utf8"));
  const newest = mine.releases[0];
  const files = systems.map((os) => ({ os, arch: "x86_64", kind: { linux: "AppImage", macos: "dmg", windows: "installer" }[os],
    name: `Brickworks-${newest.version}-${os}`, size: 1, sha256: "0".repeat(64), url: `${newest.page}#${os}` }));
  return { ...mine, offered: systems, releases: [{ ...newest, files }, ...mine.releases.slice(1)] };
}

const items = (page) => page.evaluate(() => Object.fromEntries([...document.querySelectorAll(".launch-item")].map((card) => [
  card.id.replace(/^launch-/, ""), { state: card.dataset.state, pill: card.querySelector("header .pill")?.textContent,
    next: card.querySelector(".next")?.textContent, how: card.querySelector(".how")?.textContent, text: card.textContent }])));

const browser = await launch({ signedOut: true });
let who = null;
try {
  // A run starts from nothing held: an earlier run's notes, facts and acts taken away.
  await held({ reset: true });
  console.log("1. The gate");
  for (const [op, method] of [["launch", "GET"], ["launch_note", "POST"]]) {
    const said = await api(`/api/admin?op=${op}`, { method, body: method === "POST" ? { item: "general", note: "a stranger" } : undefined });
    check(`?op=${op} signed out`, said.status === 401, String(said.status));
  }
  check("...and nothing was kept", (await held()).notes.length === 0);

  console.log("2. The box's facts, written by tools/launch_facts.py");
  const facts = spawnSync("python3", [path.join(ROOT, "tools/launch_facts.py"), "--quiet", "--repo=/mnt/Projects/brickworks"], {
    env: { ...process.env, SUPABASE_URL: `${site}/__held/launch`, SUPABASE_SECRET_KEY: "stand-in" }, encoding: "utf8", timeout: 120000 });
  check("launch_facts.py wrote them", facts.status === 0, facts.stderr.trim().slice(0, 200));
  const keys = (await held()).facts.map((one) => one.key).sort().join(", ");
  check("...six facts held, the launch draft's two among them", keys === "cost.guard, desktop.builds, desktop.nightly, launch.capacity, launch.plan, signing.keys", keys);

  console.log("3. /admin opens on Launch");
  await held({ env: { GOOGLE_CLIENT_ID: null, GOOGLE_CLIENT_SECRET: null, GITHUB_CLIENT_ID: null, GITHUB_CLIENT_SECRET: null },
    releases: releasesFor(["linux"]) });
  who = await mintSession(owner, { welcome: false });
  const context = await browser.newContext({ viewport: { width: 1280, height: 900 }, colorScheme: "light" });
  await context.addInitScript(([key, value]) => {
    try {
      if (!localStorage.getItem(key)) localStorage.setItem(key, value);
    } catch { /* nothing kept */ }
  }, [STORAGE_KEY, JSON.stringify(who.kept)]);
  const page = await context.newPage();
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
  page.on("console", (m) => { if (m.type() === "error" && !/Failed to load resource/.test(m.text())) errors.push(m.text().slice(0, 200)); });
  await page.goto(`${site}/admin`, { waitUntil: "load", timeout: 120000 });
  const drawn = await until(page, () => /^\d+$/.test(document.getElementById("launch-done")?.textContent || "")
    && document.querySelectorAll(".launch-item").length > 10, null, 90000);
  check("the board drew", drawn, await page.evaluate(() => document.getElementById("gate-note")?.textContent || ""));
  const head = await page.evaluate(() => ({ shown: !document.querySelector('[data-section="launch"]').hidden,
    current: document.querySelector('[data-go="launch"]').getAttribute("aria-current"), done: document.getElementById("launch-done").textContent,
    of: document.getElementById("launch-of").textContent, meter: [document.getElementById("launch-meter").value, document.getElementById("launch-meter").max],
    areas: [...document.querySelectorAll(".launch-area h3")].map((h) => h.textContent), title: document.title }));
  check("Launch is the section shown, first in the bar", head.shown && head.current === "true", head.title);
  check(`"${head.done} ${head.of}" and the bar at it`, /^of \d+ done$/.test(head.of) && head.meter[0] === Number(head.done), head.meter.join("/"));
  check("the areas", head.areas.join(", ") === "Web app, Desktop downloads, Sign-in, Payments, Legal, Operations, Launch day", head.areas.join(", "));
  let seen = await items(page);
  check("Sign in with Google waits on you, with its callback to paste", seen.google_sign_in?.state === "you"
    && seen.google_sign_in.text.includes("https://brickworks.diy/auth/callback/google"), seen.google_sign_in?.pill);
  check("...known from this deployment's variables", /this deployment's variables, by name/.test(seen.google_sign_in?.how || ""), seen.google_sign_in?.how);
  check("the download page: 1 of 3 offered (Linux alone)", seen.download_all?.state === "todo" && /1 of 3 offered \(Linux\)/.test(seen.download_all.next),
    seen.download_all?.next);
  check("macOS waits on signing", seen.mac_build?.state === "todo" && seen.mac_signing?.state === "you", `${seen.mac_build?.pill}; ${seen.mac_signing?.pill}`);
  check("the weekly build, from the box's status line", seen.desktop_weekly?.state === "done" && /0\.0\.1223|READY/.test(seen.desktop_weekly.next),
    seen.desktop_weekly?.next);
  check("the cost guard, from the box's facts", ["done", "lead"].includes(seen.cost_guard?.state) && /\$\d/.test(seen.cost_guard.next), seen.cost_guard?.next);
  check("the live release read", seen.studio_returning?.state === "done", seen.studio_returning?.how);
  check("no value of a secret on the page", !(await page.content()).includes(process.env.SUPABASE_SECRET_KEY || "\u0000"));
  // Launch day: the lead's draft (docs/LAUNCH_DAY.md) waits on the owner, linked on GitHub, and the lead's reading
  // of what a launch day costs and breaks says what is open.
  const draftLink = (id) => page.evaluate((one) => [...document.querySelectorAll(`#launch-${one} a`)].map((a) => a.href)
    .find((href) => href.endsWith("/docs/LAUNCH_DAY.md")) || "", id);
  check("Where and when it is announced: the draft waits on you", seen.announce?.state === "you" && /Where: .*LDraw/.test(seen.announce.next),
    `${seen.announce?.pill}; ${seen.announce?.next}`);
  check("...linked on GitHub's main", (await draftLink("announce")) === "https://github.com/Xaxis/brickworks/blob/main/docs/LAUNCH_DAY.md");
  check("The site holds a launch day: what breaks first, from the lead's reading", /^Next: First to break: .+, at .+\./.test(seen.launch_capacity?.next || "")
    && /the lead's reading of \d{4}-\d\d-\d\d \d\d:\d\dZ/.test(seen.launch_capacity?.how || ""), `${seen.launch_capacity?.pill}; ${seen.launch_capacity?.next}`);
  check("...your call on the surge line, with its two choices", seen.launch_capacity?.state === "you"
    && /Raise the surge line for the day.*Keep it at 6 GB an hour/.test(seen.launch_capacity.text) && Boolean(await draftLink("launch_capacity")),
    seen.launch_capacity?.pill);
  await page.screenshot({ path: path.join(out, "launch_1280_light.png"), fullPage: true });
  await page.locator(".launch-area", { hasText: "Launch day" }).screenshot({ path: path.join(out, "launch_1280_launchday.png") });

  console.log("4. Google's keys set on the server");
  await held({ env: { GOOGLE_CLIENT_ID: "stand-in-id", GOOGLE_CLIENT_SECRET: "stand-in-secret" } });
  await page.click("#again");
  await until(page, () => document.querySelector("#launch-google_sign_in")?.dataset.state === "done");
  seen = await items(page);
  check("Google is Done, GitHub still waits", seen.google_sign_in?.state === "done" && seen.github_sign_in?.state === "you",
    `${seen.google_sign_in?.pill}; ${seen.github_sign_in?.pill}`);
  check("...and the stand-in value is nowhere on the page", !(await page.content()).includes("stand-in-secret"));

  console.log("5. A releases.json with all three systems");
  await held({ releases: releasesFor(["linux", "macos", "windows"]) });
  await page.click("#again");
  await until(page, () => document.querySelector("#launch-download_all")?.dataset.state === "done");
  seen = await items(page);
  check("every system offered: the download page, macOS and Windows Done", ["download_all", "mac_build", "win_build"].every((id) => seen[id]?.state === "done"),
    ["download_all", "mac_build", "win_build"].map((id) => seen[id]?.pill).join("; "));
  await held({ releases: releasesFor(["linux"]) });
  await page.click("#again");
  await until(page, () => document.querySelector("#launch-download_all")?.dataset.state === "todo");

  console.log("6. A note, a choice and I've done my part");
  const words = `From launch_flow: the general note ${Date.now()}`;
  await page.fill("#launch-general-note", words);
  await page.click('#launch-general button[type="submit"]');
  check("the note to the lead is kept and shown", await until(page, (w) => document.getElementById("launch-general-notes").textContent.includes(w), words));
  await page.locator("#launch-test_data button.pill", { hasText: "Delete them" }).click();
  check("the leftovers' choice: Delete them, pressed, and the lead's", await until(page, () => {
    const card = document.querySelector("#launch-test_data");
    return card?.dataset.state === "lead" && card.querySelector('button.pill[aria-pressed="true"]')?.textContent === "Delete them";
  }));
  await page.locator("#launch-mac_signing button", { hasText: "I've done my part" }).click();
  check("macOS signing: I've done my part makes it the lead's", await until(page, () => document.querySelector("#launch-mac_signing")?.dataset.state === "lead"));
  const card = await page.evaluate(() => document.querySelector("#launch-mac_signing .launch-notes")?.textContent || "");
  check("...said under the item with its time", /I've done my part/.test(card) && /\d/.test(card), card.slice(0, 120));
  // A note on an item, by its own box.
  await page.locator("#launch-github_sign_in details summary", { hasText: /note/i }).click();
  await page.locator("#launch-github_sign_in details textarea").fill("GitHub: next week, from launch_flow");
  await page.locator("#launch-github_sign_in details button[type=submit]").click();
  check("an item's own note kept", await until(page, () => /GitHub: next week/.test(document.querySelector("#launch-github_sign_in .launch-notes")?.textContent || "")));
  const kept = await held();
  check("four notes held, the owner's, none a test's", kept.notes.length === 4 && kept.notes.every((one) => one.by === owner && !one.test),
    kept.notes.map((one) => `${one.item}:${one.choice || "note"}`).join(", "));
  check("each in the audit", kept.audit.length === 4 && kept.audit.every((one) => one.status === 200), JSON.stringify(kept.audit));
  const status = spawnSync("python3", [path.join(ROOT, "tools/launch_status.py"), "--since=1h"], {
    env: { ...process.env, SUPABASE_URL: `${site}/__held/launch`, SUPABASE_SECRET_KEY: "stand-in" }, encoding: "utf8", timeout: 120000 });
  console.log(status.stdout.split("\n").slice(0, 9).map((line) => `        ${line}`).join("\n"));
  check("launch_status.py reads them back, newest first", status.status === 0 && status.stdout.includes(words)
    && /Chose: Delete them\./.test(status.stdout) && /I've done my part\./.test(status.stdout)
    && status.stdout.indexOf("GitHub: next week") < status.stdout.indexOf(words), status.stderr.trim().slice(0, 200));
  await page.screenshot({ path: path.join(out, "launch_1280_noted.png"), fullPage: true });

  console.log("7. Dark, and a phone");
  await page.emulateMedia({ colorScheme: "dark" });
  await page.screenshot({ path: path.join(out, "launch_1280_dark.png"), fullPage: false });
  const phone = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true,
    colorScheme: "light" });
  await phone.addInitScript(([key, value]) => {
    try {
      if (!localStorage.getItem(key)) localStorage.setItem(key, value);
    } catch { /* nothing kept */ }
  }, [STORAGE_KEY, JSON.stringify(who.kept)]);
  const small = await phone.newPage();
  small.on("pageerror", (e) => errors.push(`390: ${String(e).slice(0, 200)}`));
  await small.goto(`${site}/admin`, { waitUntil: "load", timeout: 120000 });
  await until(small, () => document.querySelectorAll(".launch-item").length > 10, null, 90000);
  // What sticks out past the screen, not inside a scroller of its own (the console's section row is one), deepest first.
  const sticking = () => small.evaluate(() => {
    const clipped = (el) => {
      for (let up = el.parentElement; up && up !== document.body; up = up.parentElement) {
        if (getComputedStyle(up).overflowX !== "visible") return true;
      }
      return false;
    };
    return { wide: document.documentElement.scrollWidth, out: [...document.querySelectorAll("body *")].filter((el) => {
      const box = el.getBoundingClientRect();
      return box.width && box.right > innerWidth + 0.5 && !clipped(el)
        && ![...el.children].some((child) => child.getBoundingClientRect().right > innerWidth + 0.5);
    }).slice(0, 4).map((el) => `${el.tagName.toLowerCase()}${el.id ? `#${el.id}` : ""}.${String(el.className).split(" ")[0]} ${Math.round(el.getBoundingClientRect().right)}`) };
  });
  const launch390 = await sticking();
  check("at 390 nothing of Launch sticks out past the screen", launch390.out.length === 0, `${launch390.wide} px ${launch390.out.join(", ")}`);
  // The page's own width beside the Overview's, the console's section before Launch: the same frame.
  await small.goto(`${site}/admin#overview`, { waitUntil: "load", timeout: 120000 });
  await until(small, () => !document.querySelector('[data-section="overview"]').hidden, null, 60000);
  const overview390 = await sticking();
  check("...and the page is no wider than the Overview at 390", launch390.wide <= Math.max(390, overview390.wide),
    `Launch ${launch390.wide} px, Overview ${overview390.wide} px`);
  await small.goto(`${site}/admin`, { waitUntil: "load", timeout: 120000 });
  await until(small, () => document.querySelectorAll(".launch-item").length > 10, null, 90000);
  await small.screenshot({ path: path.join(out, "launch_390_top.png") });
  await small.locator("#launch-google_sign_in").scrollIntoViewIfNeeded();
  await small.screenshot({ path: path.join(out, "launch_390_google.png") });
  await small.locator("#launch-mac_signing").scrollIntoViewIfNeeded();
  await small.screenshot({ path: path.join(out, "launch_390_mac.png") });
  await small.locator("#launch-launch_capacity").scrollIntoViewIfNeeded();
  await small.screenshot({ path: path.join(out, "launch_390_launchday.png") });
  check("no script errors", errors.length === 0, errors.slice(0, 3).join(" | "));
} catch (trouble) {
  check(`it ran to its end: ${String(trouble?.stack || trouble).slice(0, 400)}`, false);
} finally {
  await browser.close().catch(() => {});
  await held({ env: { GOOGLE_CLIENT_ID: null, GOOGLE_CLIENT_SECRET: null }, releases: null }).catch(() => null);
  if (who) await deleteAccount(owner).catch(() => null);
}
console.log(failed ? `launch_flow: ${failed} FAIL` : "launch_flow: all ok");
process.exit(failed ? 1 : 0);
