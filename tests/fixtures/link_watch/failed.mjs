// A link-watch mail that does not go (polishC, 2026-12-17): growthA's 1440 run recorded its one mail "failed"
// ("link watch: a mail did not go: fetch failed") and nothing ever tried it again. api/_link_watch.js driven
// in node over tools/web/held_tables.mjs, as check.mjs drives it, with Resend answering as it did or as it
// refuses: the call that never got through (node's own "fetch failed", its cause a name not found), a rate
// limit and a refused address, in Resend's own error shape. Only @resend.dev test addresses. Prints one line
// of JSON (tests/test_link_watch.py reads it).
process.env.SUPABASE_URL = "https://stub.supabase.test";
process.env.SUPABASE_SECRET_KEY = "stub-secret";
process.env.SUPABASE_PUBLISHABLE_KEY = "stub-publishable";
process.env.RESEND_API_KEY = "re_stub";
delete process.env.LINK_MAIL;
delete process.env.UNLISTED_OWNER_EMAIL;

const ADA = "11111111-1111-4111-8111-111111111111";
const users = { [ADA]: "delivered+ada@resend.dev" };
const model = (id, name) => ({ id, name, owner: ADA, published: true, barred: false, has_thumb: true, has_image: true });
const models = { NextOpen01: model("NextOpen01", "Tower"), Knocked001: model("Knocked001", "Bridge"),
  Refused001: model("Refused001", "Mill") };
const views = { NextOpen01: 3, Knocked001: 0, Refused001: 0 };

// Resend as it answers: "ok", or as it failed.
let resend = "ok";
const tried = [];
const delivered = [];
const reply = (status, value) => new Response(JSON.stringify(value), { status, headers: { "content-type": "application/json" } });
const unreached = () => {
  // What node's fetch throws when the call never gets through (undici): the reason is on its cause.
  const cause = Object.assign(new Error("getaddrinfo EAI_AGAIN api.resend.com"), { code: "EAI_AGAIN", syscall: "getaddrinfo" });
  return new TypeError("fetch failed", { cause });
};
globalThis.fetch = async (url, init = {}) => {
  const where = new URL(String(url));
  const q = where.searchParams;
  if (where.hostname === "api.resend.com") {
    const mail = JSON.parse(String(init.body));
    tried.push({ to: mail.to, subject: mail.subject, as: resend });
    if (resend === "unreached") throw unreached();
    if (resend === "limited") {
      return reply(429, { statusCode: 429, name: "rate_limit_exceeded",
        message: "Too many requests. You can only make 2 requests per second." });
    }
    if (resend === "refused") {
      return reply(422, { statusCode: 422, name: "validation_error", message: "Invalid `to` field." });
    }
    delivered.push(mail.subject);
    return reply(200, { id: `re_${delivered.length}` });
  }
  const user = /\/auth\/v1\/admin\/users\/([0-9a-f-]{36})$/.exec(where.pathname);
  if (user) return users[user[1]] ? reply(200, { id: user[1], email: users[user[1]] }) : reply(404, {});
  if (where.pathname === "/rest/v1/model_stats") {
    const id = /^eq\.(.*)$/.exec(q.get("model") || "")?.[1];
    return reply(200, id in views ? [{ views: views[id] }] : []);
  }
  if (where.pathname === "/rest/v1/shared_models") {
    if (q.get("remixed_from")) return reply(200, []);
    const id = /^eq\.(.*)$/.exec(q.get("id") || "")?.[1];
    if (String(init.method || "GET") === "PATCH") return reply(200, []);
    return reply(200, models[id] ? [models[id]] : []);
  }
  return reply(404, { message: "not here" });
};

const { hold, rowsOf } = await import("../../../tools/web/held_tables.mjs");
hold(["link_watch", "link_mail"]);
const w = await import("../../../api/_link_watch.js");
// Every sender's reason, and a rate limit's one wait (none here), are api/_mail.js's (mailcause).
const { LIMIT_WAIT, whyFailed } = await import("../../../api/_mail.js");
LIMIT_WAIT.ms = 0;
const out = {};
let clock = Date.parse("2026-12-17T10:00:00.000Z");
const deps = { ...w.DEPS, now: () => clock };
const origin = "https://brickworks.test";
const answer = () => {
  const r = { code: 0, body: null, headers: {} };
  r.status = (n) => { r.code = n; return r; };
  r.setHeader = (k, v) => { r.headers[k.toLowerCase()] = v; return r; };
  r.json = (v) => { r.body = v; return r; };
  r.send = (v) => { r.body = v; return r; };
  return r;
};
const ask = (id) => w.watchWrite({ method: "POST", body: { id, on: true }, query: {}, headers: { "x-real-ip": "10.0.0.7",
  "user-agent": "Mozilla/5.0 (X11; Linux x86_64) Stub" } }, answer(), { claims: { sub: ADA, email: users[ADA] }, adopt: async () => [] });
const watchOf = (id) => rowsOf("link_watch").find((row) => row.model === id);
const mailsOf = (id) => rowsOf("link_mail").filter((row) => row.model === id).map(({ kind, state, why }) => ({ kind, state, why: why ?? null }));
const open = async (id, as) => {
  views[id] += 1;
  return w.linkNews(id, "opened", { origin, asker: as.repeat(64), deps });
};
for (const id of Object.keys(models)) await ask(id);

// A. The call never gets through; the next open, a minute on, sends it. Then nothing twice.
resend = "unreached";
out.a = { first: await open("NextOpen01", "a") };
out.a.watchAfter = (({ mailed_at, waiting, views_mailed }) => ({ mailed_at, waiting, views_mailed }))(watchOf("NextOpen01"));
resend = "ok";
clock += 60 * 1000;
out.a.second = await open("NextOpen01", "b");
clock += 60 * 1000;
out.a.third = await open("NextOpen01", "c");
out.a.knock = await w.sendLinkSummaries({ origin, deps });
out.a.mails = mailsOf("NextOpen01");
out.a.tried = tried.filter((one) => /Tower/.test(one.subject)).length;

// B. Rate limited, and nobody opens it again: the hourly knock sends it, as the one open it was, once.
resend = "limited";
out.b = { first: await open("Knocked001", "d") };
resend = "ok";
clock += 3600 * 1000;
out.b.knock = await w.sendLinkSummaries({ origin, deps });
clock += 3600 * 1000;
out.b.knockAgain = await w.sendLinkSummaries({ origin, deps });
out.b.mails = mailsOf("Knocked001");
out.b.subjects = delivered.filter((subject) => /Bridge/.test(subject));

// C. Refused every time: three tries, then the day stays taken and the news waits for its summary.
resend = "refused";
out.c = { tries: [] };
for (const as of ["e", "f", "g", "h"]) out.c.tries.push(await open("Refused001", as));
out.c.knockSameDay = await w.sendLinkSummaries({ origin, deps });
out.c.attemptsDay1 = tried.filter((one) => /Mill/.test(one.subject)).length;
out.c.watchAfter = (({ waiting, views_mailed }) => ({ waiting, views_mailed }))(watchOf("Refused001"));
clock += 25 * 3600 * 1000;
resend = "ok";
out.c.knockNextDay = await w.sendLinkSummaries({ origin, deps });
out.c.mails = mailsOf("Refused001");
out.c.subjects = delivered.filter((subject) => /Mill/.test(subject));

// The words of each failure.
out.why = {
  unreached: whyFailed({ trouble: unreached() }),
  timeout: whyFailed({ trouble: Object.assign(new Error("The operation was aborted due to timeout"), { name: "TimeoutError" }) }),
  limited: whyFailed({ reply: { status: 429 }, said: { name: "rate_limit_exceeded", message: "Too many requests." } }),
  bare: whyFailed({ reply: { status: 500 }, said: null }),
};
console.log(JSON.stringify(out));
