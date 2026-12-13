// The welcome note (api/_welcome.js) against a stand-in database and mailer:
// what tests/test_welcome_note.py reads. Prints one JSON object.
//
// Every request the module makes goes to the stub fetch below, which plays
// PostgREST (site_setting, people, welcome_notes) and Supabase's admin users
// list; the mailer is a function that only counts. Nothing leaves the
// process.
process.env.SUPABASE_URL = "https://stub.supabase.test";
process.env.SUPABASE_SECRET_KEY = "stub";
process.env.MASTER_EMAIL = "owner@example.com";
delete process.env.RESEND_API_KEY;

const NOW = Date.parse("2026-12-13T12:00:00Z");
const hoursAgo = (h) => new Date(NOW - h * 3600e3).toISOString();
const world = {
  setting: null,
  words: null,
  users: [
    { id: "00000000-0000-4000-8000-00000000000a", email: "ada@example.com", created_at: hoursAgo(30) },
    { id: "00000000-0000-4000-8000-00000000000b", email: "bo@example.com", created_at: hoursAgo(2) },
    { id: "00000000-0000-4000-8000-00000000000c", email: "check@resend.dev", created_at: hoursAgo(30) },
    { id: "00000000-0000-4000-8000-00000000000d", email: "owner@example.com", created_at: hoursAgo(30) },
    { id: "00000000-0000-4000-8000-00000000000e", email: "old@example.com", created_at: hoursAgo(24 * 9) },
  ],
  claimed: new Set(),
  asked: [],
};
globalThis.fetch = async (url, init = {}) => {
  const u = new URL(String(url));
  const path = u.pathname.replace(/^\/rest\/v1\//, "");
  world.asked.push(`${init.method || "GET"} ${path}`);
  const json = (body, status = 200) => new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json" } });
  if (path === "rpc/site_setting") {
    const name = JSON.parse(init.body).p_name;
    const value = name === "welcome_note" ? world.setting : world.words;
    return json(value === null ? null : { value, set_by: "owner@example.com", set_at: hoursAgo(1) });
  }
  if (u.pathname === "/auth/v1/admin/users") return json({ users: world.users });
  if (path === "people") return json([{ account: "00000000-0000-4000-8000-00000000000a", name: "Ada" }]);
  if (path === "welcome_notes" && init.method === "POST") {
    const { account } = JSON.parse(init.body);
    if (world.claimed.has(account)) return json([]);
    world.claimed.add(account);
    return json([{ account }]);
  }
  if (path === "welcome_notes" && init.method === "PATCH") return json([]);
  return json({ message: "not here" }, 404);
};

const { sendWelcomes, welcomeMail, welcomeSwitch, DRAFT } = await import("../../../api/_welcome.js");
// Each phase asks from its own host: a setting is kept a few seconds an instance, by its scope.
const from = (host) => ({ headers: { host } });
const sent = [];
const send = async (email, mail) => {
  sent.push({ email, subject: mail.subject, text: mail.text });
  return { state: "sent", id: "x" };
};
const out = {};

// Never set: off. One setting read, nothing else, nobody sent it.
out.never_set = await sendWelcomes({ request: from("never.test"), now: NOW, send });
out.never_set_asked = world.asked.splice(0);
// Set off by the owner: the same.
world.setting = "off";
out.off = await sendWelcomes({ request: from("off.test"), now: NOW, send });
out.off_asked = world.asked.splice(0);
out.sent_while_off = sent.length;
// On: only the account made 20 to 48 hours before, not the checks', the owner's, a new or an old one.
world.setting = "on";
world.words = "I'm Bill. What are you building? Just reply.";
out.on = await sendWelcomes({ request: from("on.test"), now: NOW, send });
out.sent = sent.map((one) => one.email);
out.mail = sent[0] || null;
// Run again: claimed already, so nobody is sent a second.
out.again = await sendWelcomes({ request: from("on.test"), now: NOW, send });
out.sent_after_again = sent.length;
// The draft's mail, with no name.
out.draft = welcomeMail({ words: DRAFT });
// Turning it on with nowhere for replies to go is refused.
delete process.env.BETA_REPLY_TO;
try {
  await welcomeSwitch({ headers: { host: "brickworks.diy" }, body: { on: true } }, null, { email: "owner@example.com" });
  out.switch_without_reply_to = "allowed";
} catch (trouble) {
  out.switch_without_reply_to = `${trouble.status} ${trouble.message}`;
}
console.log(JSON.stringify(out));
