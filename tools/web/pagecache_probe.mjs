#!/usr/bin/env node
// What the CDN keeps of the site's pages, and what it never keeps, on a
// deployment (pagecache, 2026-12-06):
//
//   BW_BYPASS=$VERCEL_BYPASS node tools/web/pagecache_probe.mjs --url=<a preview> [--out=DIR] [--wait=330]
//
// 1. Nothing asked with a session is kept: a model's page, the gallery's
//    list and Talk asked with an Authorization header answer
//    "private, no-store" (and the CDN says BYPASS); the answers only a
//    signed-in person gets (their like, their comments' state) are
//    private, no-store; a model shared by link only is kept nowhere.
// 2. A model taken down, out of the gallery, or gone with its account is
//    not given from the CDN again: its page answers 410 / 404 / no-store at
//    once (api/_directory.js forgetPages), and still does after the page's
//    five minutes (--wait seconds), never the copy kept before.
// 3. The page's own refresh shows the counts as they are and the like as
//    the person looking has it: never the last viewer's.
//
// Test models (test accounts) are kept the half minute unless asked with
// kept=1, which keeps one the way a real model's page is kept (api/share.js).
// Every header asked is written to DIR/headers.txt. Run under heavy (a
// browser for part 3). Exit 1 on any FAIL.

import { mkdirSync, writeFileSync } from "node:fs";
import path from "node:path";
import { randomBytes } from "node:crypto";
import { launch } from "./browser.mjs";
import { deleteAccount, mintSession, STORAGE_KEY } from "./session.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const base = String(args.url || "").replace(/\/+$/, "");
if (!/^https:\/\//.test(base)) {
  console.error("pagecache_probe: --url=<a deployment>; the CDN is what is checked, and a local server has none");
  process.exit(2);
}
const out = String(args.out || path.join("bench/results", `pagecache_probe-${Date.now()}`));
mkdirSync(out, { recursive: true });
const WAIT = Number(args.wait || 330);
const bypass = process.env.BW_BYPASS || "";

let failures = 0;
let checks = 0;
const check = (ok, what) => {
  checks += 1;
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}`);
  if (!ok) failures += 1;
};
const seen = [];

/// [where] asked as a visitor's browser asks it, through the CDN; [token] a
/// session's Authorization. What it answered and the headers that say how it
/// was kept, written down under [label].
async function ask(label, where, { method = "GET", token, body } = {}) {
  const headers = {};
  if (bypass) headers["x-vercel-protection-bypass"] = bypass;
  if (token) headers.authorization = `Bearer ${token}`;
  if (body !== undefined) headers["content-type"] = "application/json";
  const reply = await fetch(where.startsWith("http") ? where : base + where, {
    method, headers, body: body === undefined ? undefined : JSON.stringify(body), redirect: "manual",
  });
  const text = await reply.text();
  let json = null;
  try {
    json = JSON.parse(text);
  } catch {
    json = null;
  }
  const said = { status: reply.status, cache: reply.headers.get("cache-control") || "", cdn: reply.headers.get("x-vercel-cache") || "",
    age: reply.headers.get("age") || "", text, json };
  if (label) {
    const line = `${new Date().toISOString()}  ${label}: ${method} ${where}${token ? " (Authorization)" : ""} -> ${said.status}, `
      + `cache-control: ${said.cache}, x-vercel-cache: ${said.cdn}, age: ${said.age}`;
    seen.push(line);
    console.log(`        ${line.slice(25)}`);
  }
  return said;
}

// Vercel gives a browser "public, max-age=0" of PAGE_KEPT (s-maxage and
// stale-while-revalidate are its own): kept is public and nothing private,
// and the second visit given from the CDN says the rest.
const kept = (said) => /public/.test(said.cache) && !/private|no-store/.test(said.cache);
const keptNowhere = (said) => /private/.test(said.cache) && /no-store/.test(said.cache);
const sleep = (ms) => new Promise((done) => setTimeout(done, ms));

// How soon a purge reaches the CDN (forgetPages is Vercel's
// dangerouslyDeleteByTag: it is asked, and lands seconds later, 2026-12-06).
const GONE_WITHIN = 60;

/// [where] asked each second until [gone] says what it answered is no longer
/// the page kept before, at most GONE_WITHIN s: how many seconds that took,
/// and the last answer.
async function goneWithin(label, where, gone) {
  const from = Date.now();
  let said = null;
  for (;;) {
    said = await ask(`${label}, ${((Date.now() - from) / 1000).toFixed(1)} s on`, where);
    if (gone(said) || Date.now() - from > GONE_WITHIN * 1000) break;
    await sleep(1000);
  }
  return { seconds: (Date.now() - from) / 1000, said };
}

const rand = randomBytes(3).toString("hex");
const emails = {
  owner: `delivered+bw-pagecache-a-${rand}@resend.dev`,
  viewer: `delivered+bw-pagecache-b-${rand}@resend.dev`,
  leaver: `delivered+bw-pagecache-c-${rand}@resend.dev`,
};
const MODEL = "0 Pagecache probe\r\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\r\n1 1 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\r\n";
const PICTURE = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==";

async function publish(token, extra) {
  const said = await ask("", "/api/share", { method: "POST", token,
    body: { name: `Pagecache ${rand}`, author: "Probe Builder", model: MODEL, image: PICTURE, ...extra } });
  if (!said.json?.id) throw new Error(`publish: ${said.status} ${said.text.slice(0, 200)}`);
  return said.json.id;
}

/// A model's page asked twice as a visitor: kept (PAGE_KEPT), and the second
/// given from the CDN.
/// Asked again a few seconds on while the CDN still forgets it: the publish's
/// own purge (forgetPages) lands seconds after its answer, and takes the copy
/// a visit just after it made.
async function keptTwice(id, label) {
  let first = null;
  let again = null;
  for (let round = 1; round <= 6; round += 1) {
    first = await ask(`${label}, visit`, `/m/${id}?kept=1`);
    again = await ask(`${label}, visit again`, `/m/${id}?kept=1`);
    if (/HIT|STALE/.test(again.cdn)) break;
    await sleep(3000);
  }
  check(first.status === 200 && kept(first), `${label}: kept by the CDN as a real model's page is (${first.cache})`);
  check(again.status === 200 && /HIT|STALE/.test(again.cdn), `${label}: and given from it the second time (${again.cdn})`);
}

const sessions = {};
let browser = null;
const made = [];
try {
  for (const [who, email] of Object.entries(emails)) sessions[who] = await mintSession(email);
  const owner = sessions.owner.access_token;
  const viewer = sessions.viewer.access_token;

  // --- 1. Nothing signed in or private is kept. ---------------------------
  console.log("1. nothing asked with a session, nor private, is kept");
  const x = await publish(owner, { listed: true });
  made.push(x);
  await keptTwice(x, "a model in the gallery");
  let said = await ask("its page, asked with a session", `/m/${x}?kept=1`, { token: viewer });
  check(said.status === 200 && keptNowhere(said) && said.cdn !== "HIT",
    `its page asked with a session: ${said.cache}, ${said.cdn} (never the CDN's copy, never kept)`);
  said = await ask("the gallery's list, signed out", "/api/share?op=list&sort=newest");
  check(said.status === 200 && kept(said), `the gallery's list signed out is kept (${said.cache})`);
  said = await ask("the gallery's list, with a session", "/api/share?op=list&sort=newest", { token: viewer });
  check(said.status === 200 && keptNowhere(said) && said.cdn !== "HIT", `with a session: ${said.cache}, ${said.cdn}`);
  said = await ask("the shelves, with a session", "/api/share?op=shelves", { token: viewer });
  check(said.status === 200 && keptNowhere(said) && said.cdn !== "HIT", `the shelves with a session: ${said.cache}, ${said.cdn}`);
  said = await ask("Talk, signed out", "/talk");
  check(said.status === 200 && kept(said), `Talk signed out is kept (${said.cache})`);
  said = await ask("Talk, with a session", "/talk", { token: viewer });
  check(said.status === 200 && keptNowhere(said) && said.cdn !== "HIT", `Talk with a session: ${said.cache}, ${said.cdn}`);
  said = await ask("its comments, signed out", `/api/people?op=comments&id=${x}&v=1`);
  check(said.status === 200 && /no-store/.test(said.cache) && !/public/.test(said.cache),
    `its comments (and counts) signed out: never kept (${said.cache})`);
  said = await ask("its comments, as its owner", `/api/people?op=comments&id=${x}&v=1`, { token: owner });
  check(said.status === 200 && keptNowhere(said) && said.json?.you?.owner === true,
    `its comments as its owner, who is told so: ${said.cache}`);
  said = await ask("the like state, as a viewer", `/api/people?op=marks&id=${x}`, { token: viewer });
  check(said.status === 200 && keptNowhere(said), `a viewer's own like and lists: ${said.cache}`);
  said = await ask("the owner's own list", "/api/share?op=mine", { token: owner });
  check(said.status === 200 && keptNowhere(said), `the owner's own models: ${said.cache}`);
  const w = await publish(owner, { listed: true });
  made.push(w);
  await keptTwice(w, "a second model in the gallery");
  await publish(owner, { id: w, listed: false });
  let left = await goneWithin("the second, shared by link only now", `/m/${w}?kept=1`, (one) => keptNowhere(one));
  check(left.said.status === 200 && keptNowhere(left.said) && left.said.cdn !== "HIT",
    `taken out of the gallery, its page is kept nowhere within ${left.seconds.toFixed(1)} s: ${left.said.cache}, ${left.said.cdn}`);
  said = await ask("and again", `/m/${w}?kept=1`);
  check(said.status === 200 && keptNowhere(said) && said.cdn !== "HIT", `and asked again, still from the function: ${said.cdn}`);

  // --- 2. Taken down: never given from the CDN again. ---------------------
  console.log("2. a model taken down, or gone with its account, is not given again");
  const z = await publish(owner, { listed: true });
  made.push(z);
  await keptTwice(z, "a model to take down");
  said = await ask("", `/api/share?op=unpublish&id=${z}`, { method: "POST", token: owner });
  check(said.status === 200 && said.json?.published === false, "taken down by its owner");
  const downAt = Date.now();
  left = await goneWithin("its page", `/m/${z}?kept=1`, (one) => one.status !== 200);
  check(left.said.status === 410, `its page within ${left.seconds.toFixed(1)} s: ${left.said.status} (${left.said.cdn}), not the page the CDN kept`);
  const leaver = sessions.leaver.access_token;
  const y = await publish(leaver, { listed: true });
  await keptTwice(y, "a model whose account is deleted");
  said = await ask("", "/api/account?op=delete", { method: "POST", token: leaver, body: { confirm: emails.leaver } });
  check(said.status === 200 && said.json?.deleted === true, `its account deleted by its owner (${said.status})`);
  left = await goneWithin("its page", `/m/${y}?kept=1`, (one) => one.status !== 200);
  check(left.said.status === 404 || left.said.status === 410, `its page within ${left.seconds.toFixed(1)} s: ${left.said.status} (${left.said.cdn})`);

  // --- 3. Counts and the like, as they are, for whoever looks. ------------
  console.log("3. the page's own refresh: counts as they are, the like as the one looking has it");
  said = await ask("", `/api/people?op=like&id=${x}`, { method: "POST", token: viewer, body: { on: true } });
  check(said.status === 200 && said.json?.liked === true && said.json?.likes === 1, `a viewer likes it (${said.json?.likes})`);
  said = await ask("its page after the like (the copy kept before it)", `/m/${x}?kept=1`);
  check(/HIT|STALE/.test(said.cdn), `the page given is the CDN's copy from before the like (${said.cdn})`);
  browser = await launch({ signedOut: true });
  const context = await browser.newContext({ viewport: { width: 1280, height: 900 },
    extraHTTPHeaders: bypass ? { "x-vercel-protection-bypass": bypass } : {} });
  const page = await context.newPage();
  const likeOf = () => page.evaluate(() => {
    const like = document.querySelector('[data-mark="like"]');
    return like ? { pressed: like.getAttribute("aria-pressed"), n: like.querySelector(".n")?.textContent || "0" } : null;
  });
  async function shown(expect, label, seconds = 40) {
    const end = Date.now() + seconds * 1000;
    let last = null;
    while (Date.now() < end) {
      last = await likeOf().catch(() => null);
      if (last && last.pressed === expect.pressed && last.n === expect.n) break;
      await sleep(400);
    }
    check(last?.pressed === expect.pressed && last?.n === expect.n,
      `${label}: Like ${last?.pressed === "true" ? "pressed" : "not pressed"}, count ${last?.n} (wanted ${expect.pressed === "true" ? "pressed" : "not pressed"}, ${expect.n})`);
  }
  const open = async () => page.goto(`${base}/m/${x}?kept=1`, { waitUntil: "domcontentloaded", timeout: 90000 });
  await open();
  await shown({ pressed: "false", n: "1" }, "signed out, from the copy kept before the like");
  await page.evaluate(([name, value]) => localStorage.setItem(name, value), [STORAGE_KEY, JSON.stringify(sessions.viewer.kept)]);
  await open();
  await shown({ pressed: "true", n: "1" }, "signed in as the viewer who liked it");
  await page.screenshot({ path: path.join(out, "liked_by_viewer.png") }).catch(() => {});
  await page.evaluate((name) => localStorage.removeItem(name), STORAGE_KEY);
  await open();
  await shown({ pressed: "false", n: "1" }, "the same browser after that viewer signed out");
  await page.evaluate(([name, value]) => localStorage.setItem(name, value), [STORAGE_KEY, JSON.stringify(sessions.owner.kept)]);
  await open();
  await shown({ pressed: "false", n: "1" }, "the same browser signed in as somebody else (its owner)");
  await page.screenshot({ path: path.join(out, "seen_by_owner.png") }).catch(() => {});
  await page.evaluate((name) => localStorage.removeItem(name), STORAGE_KEY);
  said = await ask("", `/api/people?op=like&id=${x}`, { method: "POST", token: viewer, body: { on: false } });
  check(said.status === 200 && said.json?.likes === 0, `the viewer takes the like back (${said.json?.likes})`);
  await open();
  await shown({ pressed: "false", n: "0" }, "signed out again, the like taken back");
  await browser.close();
  browser = null;

  // --- 2, after the page's five minutes. ----------------------------------
  const rest = WAIT * 1000 - (Date.now() - downAt);
  if (rest > 0) {
    console.log(`2, again: waiting ${Math.round(rest / 1000)} s, until ${WAIT} s after it was taken down`);
    await sleep(rest);
  }
  for (let n = 1; n <= 3; n += 1) {
    said = await ask(`the taken-down page, ${WAIT} s on, visit ${n}`, `/m/${z}?kept=1`);
    check(said.status === 410, `${Math.round((Date.now() - downAt) / 1000)} s after it was taken down, visit ${n}: ${said.status} (${said.cdn}), never the kept page`);
    said = await ask(`the deleted account's page, visit ${n}`, `/m/${y}?kept=1`);
    check(said.status === 404 || said.status === 410, `the deleted account's model, visit ${n}: ${said.status} (${said.cdn})`);
    said = await ask(`the unlisted page, visit ${n}`, `/m/${w}?kept=1`);
    check(said.status === 200 && keptNowhere(said) && said.cdn !== "HIT", `the page shared by link only, visit ${n}: ${said.cdn}`);
  }
} catch (trouble) {
  check(false, `the probe stopped: ${String(trouble?.stack || trouble).split("\n").slice(0, 3).join(" | ")}`);
} finally {
  if (browser) await browser.close().catch(() => {});
  for (const id of made) await ask("", `/api/share?op=unpublish&id=${id}`, { method: "POST", token: sessions.owner?.access_token }).catch(() => {});
  for (const email of Object.values(emails)) await deleteAccount(email).catch(() => false);
  writeFileSync(path.join(out, "headers.txt"), `${seen.join("\n")}\n`);
}
console.log(`pagecache probe: ${checks - failures} passed, ${failures} failed (headers: ${path.join(out, "headers.txt")})`);
process.exit(failures ? 1 : 0);
