// api/together.js's guests (togetherguest, 2026-12-10), its handler as Vercel
// calls it, against the same held tables the relay keeps
// (tools/web/held_tables.mjs: together_sessions, together_ops,
// together_people and together_guests, with together_append,
// together_guest_join and together_guest_append as supabase/together.sql and
// supabase/togetherguest.sql make them), and the sign-in's keys, the age
// question and the profile names stood in for. Every attack on a guest the
// brief names: a forged pass, a guest's chat and comments, a guest past the
// rate limits, a removed guest back by the same device or address, the link
// turned off, and a guest's name kept inside the session. Prints one line of
// JSON (tests/test_together_guest.py).
import { createHash, webcrypto } from "node:crypto";

process.env.SUPABASE_URL = "http://db.test";
process.env.SUPABASE_SECRET_KEY = "secret";
process.env.SUPABASE_PUBLISHABLE_KEY = "publishable";

const OWNER = "11111111-1111-4111-8111-111111111111";
const MEMBER = "22222222-2222-4222-8222-222222222222";
const STRANGER = "33333333-3333-4333-8333-333333333333";
// A new account that has not answered the age question yet (reds10), until
// it has: NEWBIE_AGE.over_13 set true below.
const NEWBIE = "44444444-4444-4444-8444-444444444444";
const NEWBIE_AGE = { ask: true, over_13: null };
// An account with no profile, not yet asked its age.
const UNASKED = "55555555-5555-4555-8555-555555555555";
const NAMES = { [OWNER]: "Ann", [MEMBER]: "Bo", [NEWBIE]: "Kit Ray" };

const pair = await webcrypto.subtle.generateKey({ name: "ECDSA", namedCurve: "P-256" }, true, ["sign", "verify"]);
const jwk = { ...(await webcrypto.subtle.exportKey("jwk", pair.publicKey)), kid: "k1", alg: "ES256" };
const b64 = (bytes) => Buffer.from(bytes).toString("base64url");
const head = b64(JSON.stringify({ alg: "ES256", kid: "k1", typ: "JWT" }));
async function tokenOf(sub) {
  const claims = b64(JSON.stringify({ sub, aud: "authenticated", iss: "http://db.test/auth/v1",
    email: `${sub.slice(0, 4)}@example.test`, exp: Math.floor(Date.now() / 1000) + 3600 }));
  const signature = await webcrypto.subtle.sign({ name: "ECDSA", hash: "SHA-256" }, pair.privateKey,
    new TextEncoder().encode(`${head}.${claims}`));
  return `${head}.${claims}.${b64(signature)}`;
}
const tokens = { [OWNER]: await tokenOf(OWNER), [MEMBER]: await tokenOf(MEMBER), [STRANGER]: await tokenOf(STRANGER),
  [NEWBIE]: await tokenOf(NEWBIE), [UNASKED]: await tokenOf(UNASKED) };

// The project besides the held tables: the sign-in's keys, the age question
// (everyone 13 or over), nobody barred, and Ann's and Bo's profile names.
const json = (value, status = 200) => new Response(value === undefined ? "" : JSON.stringify(value),
  { status, headers: { "content-type": "application/json" } });
globalThis.fetch = async (url, options = {}) => {
  const where = new URL(String(url));
  if (where.pathname === "/auth/v1/.well-known/jwks.json") return json({ keys: [jwk] });
  if (where.pathname === "/realtime/v1/api/broadcast") return new Response("", { status: 202 });
  const table = where.pathname.replace("/rest/v1/", "");
  const body = options.body ? JSON.parse(options.body) : {};
  if (table === "rpc/age_of") return json(body.account === NEWBIE ? NEWBIE_AGE : body.account === UNASKED ? { ask: true, over_13: null } : { ask: false, over_13: true });
  if (table === "rpc/is_barred") return json(false);
  if (table === "rpc/shown_publicly") return json(Boolean(NAMES[body.account]));
  if (table === "rpc/together_sweep") return json(0);
  if (table === "people") {
    const account = (where.searchParams.get("account") || "").replace("eq.", "");
    return json(NAMES[account] ? [{ name: NAMES[account], handle: NAMES[account].toLowerCase() }] : []);
  }
  if (table === "together_watch" || table === "together_snapshot_parts") return json([]);
  return json({ message: `not stood in for: ${table}` }, 404);
};
// The poll's channel: nothing heard, and it says so at once.
globalThis.WebSocket = class extends EventTarget {
  constructor() { super(); setTimeout(() => this.dispatchEvent(new Event("close")), 1); }
  send() {}
  close() {}
};

const held = await import("../../../tools/web/held_tables.mjs");
held.hold(["together_sessions", "together_ops", "together_people", "together_guests"]);
const { default: handler } = await import(process.env.TOGETHER_API || "../../../api/together.js");

async function ask(op, body, { who = null, pass = null, from = "" } = {}) {
  const response = {
    statusCode: 200, body: null, headersSent: false, headers: {},
    setHeader(name, value) { this.headers[name.toLowerCase()] = value; return this; },
    status(code) { this.statusCode = code; return this; },
    write() { this.headersSent = true; return true; },
    json(value) { this.body = value; this.headersSent = true; return this; },
    end(text) { this.headersSent = true; if (text) this.body = JSON.parse(text.trim().split("\n").at(-1)); return this; },
  };
  const headers = {};
  if (who) headers.authorization = `Bearer ${tokens[who]}`;
  if (pass) headers.authorization = `Guest ${pass}`;
  if (from) headers["x-forwarded-for"] = from;
  await handler({ method: "POST", query: { op }, headers, body }, response);
  return { status: response.statusCode, body: response.body };
}
const said = (got) => ({ status: got.status, error: got.body?.error || "" });
const brick = (part = "3001") => [part, 4, [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -24, 0], "", "", 0];
const PIN_WORDS = JSON.stringify({ id: "pinone", text: "Mind the roof", by: "Ann" });

async function started() {
  const got = await ask("start", { title: "Lighthouse", snapshot: { text: "0 Lighthouse\n", lift: 0,
    bricks: [["own00001.1", "3001", 4, [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0], "", "", 0]],
    meta: { "~pin:pinone": PIN_WORDS } } }, { who: OWNER });
  return got.body.s;
}
const guestIn = (s, name, extra = {}, from = "") => ask("guest_join", { s, name, ...extra }, { from });
const everything = [];
const keep = (got) => { everything.push(JSON.stringify(got.body || {})); return got; };

const out = {};
const s = await started();

// 1. In with a name, no account: a pass and a client of their own, the model
// with no comment, chat off, and named so to the others.
const robin = keep(await guestIn(s, "  Robin​  Vale ", { device: "devrobin1" }, "203.0.113.5"));
const pass = robin.body?.guest?.pass || "";
const client = robin.body?.guest?.client || "";
out.join = { status: robin.status, pass: /^[A-Za-z0-9_-]{32}$/.test(pass), client,
  name: robin.body?.guest?.name, chat: robin.body?.chat,
  pin_sent: JSON.stringify(robin.body?.snapshot || {}).includes("Mind the roof"),
  me: robin.body?.people?.find((one) => one.me) || null,
  pass_kept: JSON.stringify(held.rowsOf("together_guests")).includes(pass) };

// 2. The name rules, each refused in words and never cut.
const names = { empty: "   ", link: "see https://spam.example", domain: "buy at bricks.com", email: "me@mail.test",
  rude: "fuck", owner: "The owner", builder: "Builder 2", long: "R".repeat(41), owned: "Batman" };
out.names = {};
for (const [what, name] of Object.entries(names)) out.names[what] = said(await guestIn(s, name, {}, "203.0.113.200"));
out.unseen_kept = held.rowsOf("together_guests").some((row) => /[​ ]/.test(row.name));

// 3. A part put down by the guest: numbered under the owner, from the
// guest's client, and named as theirs to the owner.
const sent = keep(await ask("send", { s, client, ops: [{ cid: 0, changes: { [`${client}.0`]: brick() } }] }, { pass }));
const row = held.rowsOf("together_ops").find((one) => one.client === client);
const ownerPoll = await ask("poll", { s, after: 0, seen: "" }, { who: OWNER });
const op = ownerPoll.body?.ops?.find((one) => one.client === client);
const guestShown = ownerPoll.body?.people?.find((one) => one.guest);
out.send = { status: sent.status, author: row?.author, client: row?.client,
  who_is_guest: Boolean(op && guestShown && op.who === guestShown.who), name: guestShown?.name,
  owner_who: ownerPoll.body?.people?.find((one) => one.owner)?.who === op?.who };

// 4. Words to the others: never from a guest, and none sent to one.
out.chat = said(await ask("send", { s, client, ops: [{ cid: 1, changes: { "~chat": "hello" } }] }, { pass }));
out.pin = said(await ask("send", { s, client, ops: [{ cid: 1, changes: { "~pin:pintwo": PIN_WORDS } }] }, { pass }));
out.unpin = said(await ask("send", { s, client, ops: [{ cid: 1, changes: { "~pin:pinone": "" } }] }, { pass }));
const ownerChat = await ask("send", { s, client: "ownclient1", ops: [{ cid: 0, changes: { "~chat": "Welcome!" } }] },
  { who: OWNER });
const guestPoll = keep(await ask("poll", { s, after: 0, seen: "" }, { pass }));
out.hear = { owner_said: ownerChat.status, ops: guestPoll.body?.ops?.length,
  words_heard: JSON.stringify(guestPoll.body?.ops || []).includes("Welcome!"), chat: guestPoll.body?.chat };

// 4b. What a guest's changes say in words: the model's name never a web
// address, and no name the gallery does not show for it or a sub-model.
out.model_words = {
  title_link: said(await ask("send", { s, client, ops: [{ cid: 1, changes: { "~title": "visit bricks.com now" } }] }, { pass })),
  title_rude: said(await ask("send", { s, client, ops: [{ cid: 1, changes: { "~title": "fuck this" } }] }, { pass })),
  group_rude: said(await ask("send", { s, client, ops: [{ cid: 1,
    changes: { [`${client}.9`]: ["3001", 4, [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -48, 0], "fuck", "", 0] } }] }, { pass })),
  title_fine: said(await ask("send", { s, client, ops: [{ cid: 1, changes: { "~title": "Lighthouse with a pier" } }] }, { pass })),
};

// 5. Forged and borrowed passes, a guest's pass for what is not a guest's,
// and clients that are not one's own.
const forged = "x".repeat(32);
const other = await started();
out.forged = {
  send: said(await ask("send", { s, client, ops: [{ cid: 2, changes: { [`${client}.1`]: brick() } }] }, { pass: forged })),
  poll: said(await ask("poll", { s, after: 0, seen: "" }, { pass: forged })),
  other_session: said(await ask("poll", { s: other, after: 0, seen: "" }, { pass })),
  as_bearer: said(await ask("poll", { s, after: 0, seen: "" }, { who: null, pass: null, from: "" })),
  start: said(await ask("start", { title: "x", snapshot: { text: "", bricks: [] } }, { pass })),
  end: said(await ask("end", { s }, { pass })),
  remove: said(await ask("remove", { s, who: guestShown?.who }, { pass })),
  link: said(await ask("link", { s, off: true }, { pass })),
  watch_open: said(await ask("watch_open", { s }, { pass })),
  others_client: said(await ask("send", { s, client: "ownclient1", ops: [{ cid: 3, changes: { "x.1": null } }] }, { pass })),
  account_as_guest_client: said(await ask("send", { s, client: "g0123456789abcde",
    ops: [{ cid: 0, changes: { "g0123456789abcde.0": brick() } }] }, { who: OWNER })),
};
// A pass sent as a sign-in: no account's.
const asBearer = await (async () => {
  const response = { statusCode: 200, body: null, headersSent: false, setHeader() { return this; },
    status(code) { this.statusCode = code; return this; }, json(value) { this.body = value; return this; }, end() { return this; } };
  await handler({ method: "POST", query: { op: "poll" }, headers: { authorization: `Bearer ${pass}` },
    body: { s, after: 0, seen: "" } }, response);
  return response.statusCode;
})();
out.forged.as_bearer = asBearer;

// 6. The owner turns the link off: nobody new, with an account or without;
// whoever is in builds on; and on again.
out.link_off = said(await ask("link", { s, off: true }, { who: OWNER }));
out.off = {
  guest: said(await guestIn(s, "Sam", { device: "devsam001" }, "203.0.113.9")),
  account: said(await ask("join", { s }, { who: STRANGER })),
  in_still: said(await ask("send", { s, client, ops: [{ cid: 4, changes: { [`${client}.2`]: brick("3003") } }] }, { pass })),
  invite_says: (await ask("invite", { s })).body?.off,
};
out.link_on = said(await ask("link", { s, off: false }, { who: OWNER }));
out.on_again = said(await guestIn(s, "Sam", { device: "devsam001" }, "203.0.113.9"));

// 7. The owner takes Robin out: refused from then on, and kept out from the
// same device or the same address; their parts stay in the log.
const removed = await ask("remove", { s, who: guestShown?.who }, { who: OWNER });
out.remove = { status: removed.status, listed: removed.body?.people?.some((one) => one.name === "Robin Vale") };
out.removed = {
  send: said(await ask("send", { s, client, ops: [{ cid: 5, changes: { [`${client}.3`]: brick() } }] }, { pass })),
  poll: said(await ask("poll", { s, after: 0, seen: "" }, { pass })),
  join: said(await ask("join", { s }, { pass })),
  same_device: said(await guestIn(s, "Robin", { device: "devrobin1" }, "198.51.100.1")),
  same_address: said(await guestIn(s, "Robbie", { device: "devrobin2" }, "203.0.113.5")),
  parts_kept: held.rowsOf("together_ops").filter((one) => one.client === client).length,
};

// 8. The rate limits: GUEST_PER_LINK joins by one link in the window (each
// leaving, so the session never fills), then the next refused; the guests
// in a session at once; and GUEST_PER_ADDRESS from one address across
// sessions.
const busy = await started();
const perLink = [];
for (let n = 0; n < 11; n += 1) {
  const got = await guestIn(busy, `Visitor ${String.fromCharCode(65 + n)}`, {}, `198.51.100.${10 + n}`);
  perLink.push(got.status);
  if (got.status === 200) await ask("leave", { s: busy }, { pass: got.body.guest.pass });
}
out.per_link = { statuses: perLink, error: said(await guestIn(busy, "Late", {}, "198.51.100.99")).error };
const crowded = await started();
const here = [];
for (let n = 0; n < 9; n += 1) here.push((await guestIn(crowded, `Friend ${String.fromCharCode(65 + n)}`, {}, `192.0.2.${n + 1}`)).status);
out.full = { statuses: here };
const perAddress = [];
for (let round = 0; round < 3; round += 1) {
  const room = await started();
  for (let n = 0; n < 7 && perAddress.length < 20; n += 1) {
    const got = await guestIn(room, `Pupil ${round} ${String.fromCharCode(65 + n)}`, {}, "203.0.113.77");
    perAddress.push(got.status);
    if (got.status === 200) await ask("leave", { s: room }, { pass: got.body.guest.pass });
  }
}
const lastRoom = await started();
out.per_address = { statuses: perAddress, next: said(await guestIn(lastRoom, "Pupil late", {}, "203.0.113.77")),
  elsewhere: said(await guestIn(lastRoom, "Pupil home", {}, "203.0.113.78")) };

// 9. A guest's name only inside the session: never on its page, never to its
// watchers' list of who builds (accounts alone), never an email to a guest.
const inviteOf = await ask("invite", { s });
out.private = {
  invite_names_guest: JSON.stringify(inviteOf.body).includes("Robin") || JSON.stringify(inviteOf.body).includes("Sam"),
  email_to_guest: everything.some((text) => /@example\.test|@/.test(text)),
  stored: held.rowsOf("together_guests").map((one) => Object.keys(one).sort().join(","))[0],
  address_kept: JSON.stringify(held.rowsOf("together_guests")).includes("203.0.113"),
};

// 10. A guest who signs in mid-session (reds10): op=member with the account's
// sign-in and the guest's pass makes the account a member without joining
// again, the guest they were gone and their parts still theirs; chat opens
// once the account answered the age question. Nobody else's pass, a
// removed guest's, or an account not in it.
const party = await started();
const kit = await guestIn(party, "Kit", { device: "devkit0001" }, "198.51.100.150");
const kitPass = kit.body?.guest?.pass || "";
const kitClient = kit.body?.guest?.client || "";
await ask("send", { s: party, client: kitClient, ops: [{ cid: 0, changes: { [`${kitClient}.0`]: brick() } }] },
  { pass: kitPass });
const became = await ask("member", { s: party, pass: kitPass }, { who: NEWBIE });
const kitMe = became.body?.people?.find((one) => one.me);
const kitGuest = became.body?.people?.find((one) => one.guest);
const chatEarly = said(await ask("send", { s: party, client: "kitacct01", ops: [{ cid: 0, changes: { "~chat": "hi" } }] },
  { who: NEWBIE }));
NEWBIE_AGE.ask = false;
NEWBIE_AGE.over_13 = true;
const again = await ask("member", { s: party }, { who: NEWBIE });
const chatNow = said(await ask("send", { s: party, client: "kitacct01", ops: [{ cid: 1, changes: { "~chat": "hi all" } }] },
  { who: NEWBIE }));
const partyPoll = await ask("poll", { s: party, after: 0, seen: "" }, { who: OWNER });
const kitOp = partyPoll.body?.ops?.find((one) => one.client === kitClient);
const kitShown = partyPoll.body?.people?.find((one) => one.guest);
const removedPass = pass;
out.member = {
  status: became.status, chat: became.body?.chat, me: kitMe ? { guest: Boolean(kitMe.guest), name: kitMe.name } : null,
  guest_left: kitGuest ? kitGuest.here === false : null,
  chat_before_age: chatEarly, again: { status: again.status, chat: again.body?.chat }, chat_after_age: chatNow,
  part_still_guests: Boolean(kitOp && kitShown && kitOp.who === kitShown.who),
  joined_again: held.rowsOf("together_people").filter((one) => one.account === NEWBIE).length,
  forged: said(await ask("member", { s: party, pass: "y".repeat(32) }, { who: MEMBER })),
  removed_pass: said(await ask("member", { s, pass: removedPass }, { who: MEMBER })),
  not_in: said(await ask("member", { s: party }, { who: MEMBER })),
  as_guest: said(await ask("member", { s: party, pass: kitPass }, { pass: kitPass })),
  bad_pass: said(await ask("member", { s: party, pass: "short" }, { who: MEMBER })),
};
// An account with no profile name, and one not yet asked its age, are named
// as a join names an account (the session's own word, a name kept as "",
// which the column holds): never the guest's, which a poll would undo, and
// the app offers it to keep as their profile's.
const pip = await guestIn(party, "Pip", { device: "devpip0001" }, "198.51.100.151");
const pipMember = await ask("member", { s: party, pass: pip.body?.guest?.pass || "" }, { who: STRANGER });
out.member.unnamed = pipMember.body?.people?.find((one) => one.me)?.name;
const lou = await guestIn(party, "Lou", { device: "devlou0001" }, "198.51.100.152");
const louMember = await ask("member", { s: party, pass: lou.body?.guest?.pass || "" }, { who: UNASKED });
out.member.not_asked_age = louMember.body?.people?.find((one) => one.me)?.name;
out.member.stored_names = held.rowsOf("together_people").filter((one) => [STRANGER, UNASKED].includes(one.account))
  .map((one) => one.name);
console.log(JSON.stringify(out));
