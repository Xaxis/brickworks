// api/_link_watch.js driven in node over tools/web/held_tables.mjs (link_watch and link_mail held as a relay
// holds them), with the real project, the auth admin API and Resend stood in by a stub fetch: what the mail
// rule does, to whom, and its unsubscribe. Prints one line of JSON (tests/test_link_watch.py reads it).
process.env.SUPABASE_URL = "https://stub.supabase.test";
process.env.SUPABASE_SECRET_KEY = "stub-secret";
process.env.SUPABASE_PUBLISHABLE_KEY = "stub-publishable";
process.env.RESEND_API_KEY = "re_stub";
delete process.env.LINK_MAIL;
delete process.env.UNLISTED_OWNER_EMAIL;

const ADA = "11111111-1111-4111-8111-111111111111";
const BOB = "22222222-2222-4222-8222-222222222222";
const LINKS = "33333333-3333-4333-8333-333333333333";
const users = { [ADA]: "delivered+ada@resend.dev", [BOB]: "bob@oc.brickworks.diy", [LINKS]: "unlisted-links@brickworks.diy" };
const models = {
  AdaHouse01: { id: "AdaHouse01", name: "My first house", owner: ADA, published: true, barred: false, has_thumb: true, has_image: true },
  BobShed001: { id: "BobShed001", name: "Shed", owner: BOB, published: true, barred: false, has_thumb: false, has_image: true },
  LinksOne01: { id: "LinksOne01", name: "Stray", owner: LINKS, published: true, barred: false, has_thumb: false, has_image: false },
};
const views = { AdaHouse01: 3, BobShed001: 0, LinksOne01: 0 };
const remixes = { AdaHouse01: [], BobShed001: [], LinksOne01: [] };
const sent = [];
const reply = (status, value) => new Response(JSON.stringify(value), { status, headers: { "content-type": "application/json" } });
globalThis.fetch = async (url, init = {}) => {
  const where = new URL(String(url));
  const q = where.searchParams;
  if (where.hostname === "api.resend.com") {
    sent.push(JSON.parse(String(init.body)));
    return reply(200, { id: `re_${sent.length}` });
  }
  const user = /\/auth\/v1\/admin\/users\/([0-9a-f-]{36})$/.exec(where.pathname);
  if (user) return users[user[1]] ? reply(200, { id: user[1], email: users[user[1]] }) : reply(404, {});
  if (where.pathname === "/rest/v1/model_stats") {
    const id = /^eq\.(.*)$/.exec(q.get("model") || "")?.[1];
    return reply(200, id in views ? [{ views: views[id] }] : []);
  }
  if (where.pathname === "/rest/v1/shared_models") {
    const from = /^eq\.(.*)$/.exec(q.get("remixed_from") || "")?.[1];
    if (from) return reply(200, (remixes[from] || []).map((id) => ({ id })));
    const id = /^eq\.(.*)$/.exec(q.get("id") || "")?.[1];
    if (String(init.method || "GET") === "PATCH") return reply(200, []);
    return reply(200, models[id] ? [models[id]] : []);
  }
  return reply(404, { message: "not here" });
};

const { hold, liveRowsOf, rowsOf } = await import("../../../tools/web/held_tables.mjs");
hold(["link_watch", "link_mail"]);
const w = await import("../../../api/_link_watch.js");
const out = {};
let clock = Date.parse("2026-12-17T10:00:00.000Z");
const deps = { ...w.DEPS, now: () => clock };
const origin = "https://brickworks.test";

// The token: its own account and link only.
const t = w.watchToken("AdaHouse01", ADA);
out.token = { round: w.tokenOk("AdaHouse01", ADA, t), otherLink: w.tokenOk("BobShed001", ADA, t),
  otherAccount: w.tokenOk("AdaHouse01", BOB, t), cut: w.tokenOk("AdaHouse01", ADA, t.slice(0, 40)), none: w.tokenOk("AdaHouse01", ADA, "") };

// Who gets it.
const watch = { model: "AdaHouse01", account: ADA, off_at: null };
out.who = {
  ada: w.whoGets({ watch, model: models.AdaHouse01, email: users[ADA] }),
  off: w.whoGets({ watch: { ...watch, off_at: "2026-12-17T00:00:00Z" }, model: models.AdaHouse01, email: users[ADA] }),
  notOwner: w.whoGets({ watch: { ...watch, account: BOB }, model: models.AdaHouse01, email: users[BOB] }),
  links: w.whoGets({ watch: { ...watch, account: LINKS }, model: models.LinksOne01, email: users[LINKS] }),
  oc: w.whoGets({ watch: { ...watch, account: BOB }, model: models.BobShed001, email: users[BOB] }),
  barred: w.whoGets({ watch, model: { ...models.AdaHouse01, barred: true }, email: users[ADA] }),
  unpublished: w.whoGets({ watch, model: { ...models.AdaHouse01, published: false }, email: users[ADA] }),
  realPerson: w.whoGets({ watch, model: models.AdaHouse01, email: "ada@example.com" }),
  offHere: w.whoGets({ watch, model: models.AdaHouse01, email: users[ADA], env: { LINK_MAIL: "off" } }),
};

// Ada asks on her link (op=watch): from now, her own browser's key kept.
const request = (body, extra = {}) => ({ method: "POST", body, query: {}, headers: { "x-real-ip": "10.0.0.7",
  "user-agent": "Mozilla/5.0 (X11; Linux x86_64) Stub", ...extra } });
const answer = () => {
  const r = { code: 0, body: null, headers: {} };
  r.status = (n) => { r.code = n; return r; };
  r.setHeader = (k, v) => { r.headers[k.toLowerCase()] = v; return r; };
  r.json = (v) => { r.body = v; return r; };
  r.send = (v) => { r.body = v; return r; };
  return r;
};
const asked = answer();
await w.watchWrite(request({ id: "AdaHouse01", on: true }), asked, { claims: { sub: ADA, email: users[ADA] }, adopt: async () => [] });
out.asked = { code: asked.code, body: asked.body, row: rowsOf("link_watch")[0] };
let refused = "";
try {
  await w.watchWrite(request({ id: "AdaHouse01", on: true }), answer(), { claims: { sub: BOB, email: users[BOB] }, adopt: async () => [] });
} catch (trouble) {
  refused = `${trouble.status} ${trouble.message}`;
}
out.notYours = refused;

// Her own look at her page: counted, never mailed.
views.AdaHouse01 += 1;
out.own = await w.linkNews("AdaHouse01", "opened", { origin, asker: w.askerKey(request({}), "AdaHouse01"), deps });
// A friend opens it: one mail at once.
views.AdaHouse01 += 1;
out.first = await w.linkNews("AdaHouse01", "opened", { origin, asker: "f".repeat(64), deps });
// A second friend and a version, the same day: no mail, waiting.
views.AdaHouse01 += 1;
out.second = await w.linkNews("AdaHouse01", "opened", { origin, asker: "e".repeat(64), deps });
remixes.AdaHouse01.push("Remix00001");
out.remix = await w.linkNews("AdaHouse01", "remixed", { origin, by: BOB, deps });
out.mailsAfterDay1 = sent.length;
out.waitingAfterDay1 = rowsOf("link_watch")[0].waiting;
// The knock within the day sends nothing; a day later, one summary of what came.
out.knockEarly = await w.sendLinkSummaries({ origin, deps });
clock += 25 * 3600 * 1000;
out.knockLate = await w.sendLinkSummaries({ origin, deps });
out.knockAgain = await w.sendLinkSummaries({ origin, deps });
out.mails = sent.map((one) => ({ to: one.to, subject: one.subject, unsubscribe: one.headers?.["List-Unsubscribe"] || "",
  post: one.headers?.["List-Unsubscribe-Post"] || "", tag: one.tags?.[0]?.value || "", from: one.from,
  hasUnsubscribeInText: /Unsubscribe: https:\/\/brickworks\.test\/api\/share\?op=watch_off/.test(one.text || "") }));
out.recorded = rowsOf("link_mail").map((one) => ({ kind: one.kind, state: one.state, subject: one.subject }));

// Two opens at the same moment a day on: one mail between them.
clock += 25 * 3600 * 1000;
views.AdaHouse01 += 2;
const both = await Promise.all([w.linkNews("AdaHouse01", "opened", { origin, deps }), w.linkNews("AdaHouse01", "opened", { origin, deps })]);
out.together = both.map((one) => one.state).sort();

// The mail's unsubscribe (GET), then an open: nothing more.
const before = sent.length;
const off = answer();
const [link] = sent[0].headers["List-Unsubscribe"].match(/https?:[^>]+/);
const at = new URL(link);
await w.watchOff({ method: "GET", query: Object.fromEntries(at.searchParams), headers: {} }, off, { origin });
out.off = { code: off.code, says: /no more email about “My first house”/.test(String(off.body)), row: Boolean(rowsOf("link_watch")[0].off_at) };
clock += 25 * 3600 * 1000;
views.AdaHouse01 += 1;
out.afterOff = await w.linkNews("AdaHouse01", "opened", { origin, deps });
out.mailsAfterOff = sent.length - before;
// A HEAD of a link, and a token cut short: nobody unsubscribed, the page says it is not whole.
liveRowsOf("link_watch")[0].off_at = null;
await w.watchOff({ method: "HEAD", query: Object.fromEntries(at.searchParams), headers: {} }, answer(), { origin });
out.headKeeps = rowsOf("link_watch")[0].off_at === null;
const bad = answer();
await w.watchOff({ method: "POST", query: { ...Object.fromEntries(at.searchParams), t: "0".repeat(64) }, headers: {} }, bad, { origin });
out.badToken = { code: bad.code, keeps: rowsOf("link_watch")[0].off_at === null };
// A one-click POST: off.
const click = answer();
await w.watchOff({ method: "POST", query: Object.fromEntries(at.searchParams), headers: {} }, click, { origin });
out.oneClick = { code: click.code, body: click.body, off: Boolean(rowsOf("link_watch")[0].off_at) };

// Words.
const came = { opens: 2, versions: 1 };
out.words = {
  opened: w.mailWords({ kind: "opened", id: "AdaHouse01", name: "My first house", origin, off: { page: "x" } }).subject,
  remixed: w.mailWords({ kind: "remixed", id: "AdaHouse01", name: "My first house", origin, off: { page: "x" } }).subject,
  summary: w.mailWords({ kind: "summary", id: "AdaHouse01", name: "My first house", came, origin, off: { page: "x" } }).subject,
  summaryText: w.mailWords({ kind: "summary", id: "AdaHouse01", name: "My first house", came, origin, off: { page: "x" } }).text.split("\n")[0],
  onlyVersions: w.mailWords({ kind: "summary", id: "AdaHouse01", name: "Shed", came: { opens: 0, versions: 2 }, origin, off: { page: "x" } }).text.split("\n")[0],
  kinds: [w.kindOf("opened", { opens: 1, versions: 0 }), w.kindOf("remixed", { opens: 0, versions: 1 }), w.kindOf("opened", { opens: 2, versions: 0 })],
};
console.log(JSON.stringify(out));
