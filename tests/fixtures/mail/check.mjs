// Every mail through Resend, failing (mailcause, 2026-12-17): api/_mail.js sendMail, and the sign-in code's
// whole path (POST /api/otp), with Resend answering as it does when it fails. Its answers in its own error
// shape; a call that never gets through is node's own, made here against a port nobody listens on, so its
// cause is what node really puts there. Supabase is stood in; only @resend.dev addresses. Nothing leaves the
// process but the one refused connection to 127.0.0.1. Prints one line of JSON (tests/test_mail_cause.py).
process.env.SUPABASE_URL = "https://stub.supabase.test";
process.env.SUPABASE_SECRET_KEY = "stub-secret";
process.env.RESEND_API_KEY = "re_stub";
for (const name of ["EMAIL_FROM", "EMAIL_FROM_FALLBACK", "VERCEL", "VERCEL_ENV"]) delete process.env[name];

const realFetch = globalThis.fetch;
// Resend's answers, captured in its own shape (resend.com/docs/api-reference/errors).
const ANSWERS = {
  ok: [200, { id: "4ef9a417-02e9-4d39-ad75-9611e0fcc33c" }],
  limited: [429, { statusCode: 429, name: "rate_limit_exceeded", message: "Too many requests. You can only make 2 "
    + "requests per second. See rate limit response headers for more information. Or contact support to increase rate limit." }],
  quota: [429, { statusCode: 429, name: "daily_quota_exceeded", message: "You have reached your daily email sending quota." }],
  refused: [422, { statusCode: 422, name: "validation_error", message: "Invalid `to` field. The email address needs to "
    + "follow the `email@example.com` or `Name <email@example.com>` format." }],
  broken: [500, { statusCode: 500, name: "internal_server_error", message: "An unexpected error occurred." }],
  bare: [502, null],
};
// What Resend answers next, in turn; the last stays.
let plan = ["ok"];
const calls = [];
const logged = [];
const error = console.error;
console.error = (...words) => logged.push(words.map(String).join(" "));

globalThis.fetch = async (url, init = {}) => {
  const where = new URL(String(url));
  if (where.hostname === "api.resend.com") {
    const as = plan.length > 1 ? plan.shift() : plan[0];
    calls.push({ path: where.pathname, as, once: new Headers(init.headers).get("idempotency-key"), body: JSON.parse(String(init.body)) });
    // Node's own failure: a connection refused, its reason on the error's cause.
    if (as === "unreached") return realFetch("http://127.0.0.1:17099/emails", { method: "POST" });
    if (as === "timeout") throw new DOMException("The operation was aborted due to timeout", "TimeoutError");
    const [status, body] = ANSWERS[as];
    return new Response(body === null ? "<html>Bad gateway</html>" : JSON.stringify(body),
      { status, headers: { "content-type": body === null ? "text/html" : "application/json" } });
  }
  const reply = (status, body) => new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json" } });
  if (where.pathname === "/rest/v1/rpc/may_ask_for_code") return reply(200, true);
  // An address with its account already: asked its code all the same, and no sign-up raised.
  if (where.pathname === "/auth/v1/admin/users") return reply(422, { code: 422, error_code: "email_exists" });
  if (where.pathname === "/auth/v1/admin/generate_link") return reply(200, { email_otp: "12345678" });
  return reply(404, { message: "not here" });
};

const out = { helper: {}, signIn: {} };
// Absent before mailcause: the sign-in part below still runs, so the old code's answers can be read.
const helper = await import("../../../api/_mail.js").catch(() => null);
if (helper) helper.LIMIT_WAIT.ms = 5;
else out.helper = null;
const MAIL = { to: ["delivered+mailcause@resend.dev"], subject: "A check", html: "<p>A check</p>", text: "A check",
  tags: [{ name: "kind", value: "check" }] };

// 1. The helper, each way Resend fails: what it answers, what it logged, how often it asked.
if (helper) for (const [name, answers, options] of [
  ["sent", ["ok"]], ["unreached", ["unreached"]], ["timeout", ["timeout"]], ["limitedOnce", ["limited", "ok"]],
  ["limited", ["limited"]], ["quota", ["quota"]], ["refused", ["refused"]], ["broken", ["broken"]], ["bare", ["bare"]],
  ["once", ["ok"], { once: "check-once-1" }], ["batchLimited", ["limited", "ok"], { batch: true }],
]) {
  plan = [...answers];
  calls.length = 0;
  logged.length = 0;
  const went = await helper.sendMail("check", options?.batch ? [MAIL, MAIL] : MAIL, options || {});
  out.helper[name] = { state: went.state, id: went.id, status: went.status, why: went.why, logged: [...logged],
    calls: calls.length, once: calls[0]?.once || null, from: calls[0]?.body?.from ?? calls[0]?.body?.[0]?.from ?? null };
}
if (helper) {
  delete process.env.RESEND_API_KEY;
  logged.length = 0;
  out.helper.noKey = { ...(await helper.sendMail("check", MAIL)), logged: [...logged] };
  process.env.RESEND_API_KEY = "re_stub";
}

// 2. The sign-in code: POST /api/otp as the page and the studio send it, Resend answering each way.
const { default: handler } = await import("../../../api/otp.js");
const ask = async () => {
  let status = 0;
  let body = null;
  const response = { setHeader() { return response; }, status(s) { status = s; return response; },
    json(b) { body = b; return response; }, end() { return response; } };
  await handler({ method: "POST", query: {}, headers: { "x-forwarded-for": "203.0.113.9" },
    body: { email: "delivered+mailcause@resend.dev" } }, response);
  return { status, body };
};
for (const [name, answers] of [["sent", ["ok"]], ["unreached", ["unreached"]], ["limitedOnce", ["limited", "ok"]],
  ["limited", ["limited"]], ["refused", ["refused"]], ["broken", ["broken"]], ["timeout", ["timeout"]]]) {
  plan = [...answers];
  calls.length = 0;
  logged.length = 0;
  const said = await ask();
  out.signIn[name] = { ...said, logged: [...logged], calls: calls.length };
}

// 3. A welcome note that did not go keeps Resend's words, and only one Resend refused is claimed again.
{
  const { sendWelcomes } = await import("../../../api/_welcome.js");
  const asked = [];
  const kept = [];
  const before = globalThis.fetch;
  const NOW = Date.parse("2026-12-17T12:00:00Z");
  globalThis.fetch = async (url, init = {}) => {
    const where = new URL(String(url));
    const path = where.pathname.replace(/^\/rest\/v1\//, "");
    const reply = (status, body) => new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json" } });
    if (path === "rpc/site_setting") {
      const name = JSON.parse(init.body).p_name;
      return reply(200, { value: name === "welcome_note" ? "on" : "Hello. Just reply.", set_by: "x", set_at: new Date(NOW).toISOString() });
    }
    if (where.pathname === "/auth/v1/admin/users") {
      return reply(200, { users: [{ id: "00000000-0000-4000-8000-0000000000a1", email: "delivered+welcome@resend.dev",
        created_at: new Date(NOW - 30 * 3600e3).toISOString() }] });
    }
    if (path === "people") return reply(200, []);
    if (path === "welcome_notes" && init.method === "POST") return reply(200, []);
    if (path === "welcome_notes" && init.method === "PATCH") {
      asked.push(decodeURIComponent(where.search));
      if (where.searchParams.get("state") === "eq.failed") return reply(200, [{ account: "a1" }]);
      kept.push(JSON.parse(init.body));
      return reply(200, []);
    }
    return reply(404, {});
  };
  const send = async () => ({ state: "failed", id: null, why: "Resend 422 validation_error: Invalid `to` field." });
  const done = await sendWelcomes({ request: { headers: { host: "welcome.test" } }, now: NOW, send, tests: true });
  globalThis.fetch = before;
  out.welcome = { done, asked, kept };
}

console.error = error;
console.log(JSON.stringify(out));
