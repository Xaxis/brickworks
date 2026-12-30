// Build together (2026-10-24): two people build one model at once, live,
// each in their own browser or desktop app (src/net/together.gd,
// supabase/together.sql, docs/TOGETHER.md).
//
// The owner of a model starts a session and is given a link with a secret
// in it; a signed-in person who opens the link joins. Every change either
// side makes is sent here and numbered, in the one order everybody puts
// them down in, and each side asks for the changes after the last number it
// has, waiting here until there are some (looked for every 100 ms): the
// relay's way (api/mcp.js), a row per message in the database and a request
// that waits on it, so it runs on Vercel, the desktop and a browser alike,
// with nothing reaching the database but this server
// (supabase/no_client_access.sql).
//
// All POST, with the person's session ("Authorization: Bearer …"):
//
//   ?op=start   {title, snapshot}  the owner begins; answered with the link
//   ?op=join    {s}                join by the link's secret: the model as it
//                                  began, who is in it, and from which number
//   ?op=send    {s, client, ops}   changes, each {cid, changes}; their numbers
//   ?op=poll    {s, after, seen}   the changes after [after], waiting up to
//                                  ~20 s for one, or for who is in it to
//                                  change from [seen]; and whether it ended
//                                  {..., stream: true} the same, but who is
//                                  in it and where each is working comes a
//                                  line at a time as it changes, and the
//                                  poll waits on (poll, below)
//   ?op=end     {s}                the owner ends it
//   ?op=leave   {s}                someone leaves
//   ?op=remove  {s, who}           the owner takes someone out of it: refused
//                                  from then on, by the same link too
//   ?op=link    {s, off}           the owner turns the link off (nobody new
//                                  joins by it) or on again (togetherguest)
//   ?op=member  {s, pass}          a guest who signed in since they joined
//                                  (reds10): their account in it from now on,
//                                  never joined again; with no pass, an
//                                  account in it asks its chat words again
//
// And with no sign-in, somebody sent the link joins with a name alone
// (togetherguest, GUEST_OPS below):
//
//   ?op=guest_join {s, name, device}  in, as a guest: the join's answer and
//                                  {guest: {pass, client, name}}; join, send,
//                                  poll, point, leave and snapshot then with
//                                  "Authorization: Guest <pass>"
//
// A change is {uid: state | null}: a part, by the id the session calls it,
// set to [part, colour, [12 numbers of its transform], group, unit, step],
// or taken off. Each side keeps its own changes shown until they come back
// numbered (src/net/together.gd), so a part two people move at once ends
// where the later of the two put it, on both sides. And what the model is
// besides its parts, each a key of its own with its words as the file has
// them: "~title", "~floor", "~hidden" (the colours of hidden parts),
// "~motions", "~looks" (the booklet's), "~unit_steps", "~broken" (sections
// broken out), "~lights" (the lights placed in it), "~sublines:<name>" (a
// sub-model's own lights and views: a key each, so two people changing two
// sub-models' at once both keep theirs), "~frame:<path>" (where those stand
// for one copy of it, a key each, so two people moving two copies at once
// both keep theirs), "~moved" (the whole model's move by the drives kept since
// the session began, 12 numbers, which no file has), and "~part:<id>" for a part
// made in the app, its LDraw
// files, so the other side can put it down.
//
// Chat: an op of "~chat" alone, a line of words, kept in the same log. The
// rule is comments' (supabase/comments.sql comments_guard): an account that
// answered the age question 13 or over and was not taken out of the
// gallery, the words a stranger may not be shown refused (api/_names.js).
// And stricter, because a chat is private and live where a comment is
// public and can be reported: an account under 13 is not shown the chat at
// all (its ops come to it with the words taken out), and is told why. A
// comment pinned to a part ("~pin:<id>") is words to the others too: the
// same rule to pin or resolve one, and an account under 13 is sent none
// (taken out of its ops, and of the model it joins on). The owner's own,
// in the model a session starts on, are held back by the same rule.
//
//   ?op=point   {s, at, sel, view} where this person is working now: a point
//                                  in the model's space, or null; the parts
//                                  they have selected, by uid; and their view
//                                  (CadCamera.aim). Shown to the others with
//                                  their name, in a colour each, and followed
//                                  by whoever presses Follow on their name;
//                                  told at once to every poll waiting in the
//                                  session (channelOf, below)
//               {..., look}        and a part pointed out to the others
//                                  (pointat, APP_UX8 #17): {n, sel, at, age,
//                                  claude}, its parts by uid, shown to the
//                                  others with the pointer's name for
//                                  LOOK_MS from when it was pointed out, its
//                                  age then; null or left out, none. Each
//                                  poll gives it as each person's look
//                                  ({n, sel, at, claude, age}) while it is
//                                  that young, and leaves the key out after.
//
// A model over 4 MB (Vercel takes at most 4.5 MB a request, and as much an
// answer) starts in parts (supabase/together_big.sql):
//
//   ?op=start   {title, stored: n, bytes, pins}  the owner begins with no
//                                  snapshot; [pins] its comments' keys and
//                                  words, those not to be sent answered in
//                                  [held]
//   ?op=upload  {s, n, text}       the owner sends its part n, 0 to n - 1, a
//                                  slice of the snapshot's JSON of 3 MB at
//                                  most, with no comments in it
//   ?op=snapshot {s, n}            whoever joins reads part n back
//
// and join answers {stored: n, bytes, pins} where the snapshot would be: the
// comments checked here, kept in the session's row, and taken out of it for
// an account under 13; whoever joins takes none from the parts. Until that
// file is applied, such a model is refused as before.
//
// And comments pinned to parts (src/assembly/pinned_comments.gd), each a key
// of its own, "~pin:<id>", with its words, so two people pinning at once
// both keep theirs; "" when one is taken back.
//
// Who is in it is shown by the name of their profile when a visitor may be
// shown it (api/_trust.js shownPublicly: never one under 13), and otherwise
// as "Builder 2": never an email. An account under 13 builds together like
// anyone, as it shares a model by link like anyone (supabase/trust.sql);
// only its name is never shown.
import { noted } from "./_noted.js";
import { createCipheriv, createDecipheriv, createHash, createHmac, createPrivateKey, createPublicKey, hkdfSync, randomBytes,
  sign as signEd } from "node:crypto";
import { AuthError, authConfigured, bearer, isTestAccount, verify } from "./_auth.js";
import { standingBetween } from "./_blocks.js";
import { storeRoot } from "./_omr_credit.js";
import { db, dbConfigured, dbCount } from "./_db.js";
import { ageOf, shownPublicly } from "./_trust.js";
import { namesTrouble } from "./_names.js";

const TOKEN = /^[A-Za-z0-9_-]{32}$/;
const CLIENT = /^[a-z0-9]{6,16}$/;
const UID = /^[a-z0-9]{1,16}\.[0-9]{1,9}$/;
const WHO = /^[0-9a-f]{8}$/;

// Guests (togetherguest, 2026-12-10; supabase/togetherguest.sql): somebody
// sent the link joins with the name they type, no account and no code
// (?op=guest_join {s, name, device}, no sign-in). They are given a pass of
// their own, sent from then on as "Authorization: Guest <pass>", for the ops
// in GUEST_OPS and no others: a guest builds, points and leaves, and never
// starts, ends, takes anybody out, opens the session to watchers, chats or
// comments (CHAT_WORDS.guest; chat and comments need an account that answered
// the age question). Their name is checked as a profile's is (guestName), and
// shown only to the others in the session: never to its watchers, its page
// or anywhere else. Their changes are numbered under the session's owner,
// whose model it is, as a build party's are, from a client the server gave
// them ("g" and 15 hex digits, which no account's client is), so each side
// knows a guest's change by it (authorOf). The owner takes a guest out as
// anybody (op=remove), and a guest from that device or address is kept out
// of the session from then on; turns the link off and on (op=link); and
// joins without an account are counted per link and per address
// (together_guest_join).
const GUEST_PASS = /^Guest\s+([A-Za-z0-9_-]{32})$/i;
const GUEST_CLIENT = /^g[0-9a-f]{15}$/;
const GUEST_NAME_MOST = 40;
const GUEST_OPS = new Set(["join", "send", "poll", "point", "leave", "snapshot"]);
// A device's own random name, which the app keeps (Together.guest_device).
const DEVICE = /^[a-z0-9]{8,32}$/;
// Joins without an account: at most this many by one link, and from one
// address across every session, in WINDOW_MINUTES; and at most this many
// guests in a session at once (together_guest_join).
const GUEST_PER_LINK = 10;
const GUEST_PER_ADDRESS = 20;
const GUESTS_MOST = 8;
const GUEST_WINDOW_MINUTES = 10;
// A name that is a web address or an email, or passes for the session's own
// words for somebody: never a guest's.
const LINKISH = /:\/\/|www\.|@|\b[a-z0-9-]+\.(com|net|org|io|co|me|ly|gg|tv|xyz|info|biz|app|dev|site|online|link|shop|store|club|live|top|ru|cn|uk|de|fr|es|us|ai)\b/i;
const PASSING = /^(the owner|its owner|owner|you|me|brickworks|a guest|guest|a builder|builder \d+|admin|moderator)$/i;
// Control characters, no-break and zero-width spaces, line and paragraph
// separators, direction marks and the byte order mark: one space each in a
// name. Made from their code points: written as characters, a line separator
// ends the line the source is on.
const UNSEEN = new RegExp(`[${[[0x0, 0x1f], [0x7f, 0xa0], [0x200b, 0x200f], [0x2028, 0x202e], [0x2060, 0x2069],
  [0xfeff, 0xfeff]].map(([from, to]) => `${String.fromCharCode(from)}-${String.fromCharCode(to)}`).join("")}]+`, "g");
const GUEST_REFUSED = {
  ended: [410, "the owner has ended this session"],
  off: [403, "The owner turned this link off, so nobody new joins by it"],
  barred: [403, "the owner has taken you out of this session"],
  link: [429, "Too many people joined by this link just now. Try again in a few minutes"],
  address: [429, "Too many joins from here just now. Try again in a few minutes"],
  full: [409, "This build has as many guests as it takes now. Sign in to join it"],
};
const GUEST_MISSING = "Joining without an account is not open here yet. Sign in to join";
const isGuest = (me) => String(me).startsWith("gc:");
// Who made a change: a guest by their client, else its author.
const authorOf = (row) => (GUEST_CLIENT.test(String(row.client)) ? `gc:${row.client}` : row.author);
// A person's own row in session [id]: their account's, or a guest's.
const rowOf = (id, me) => (isGuest(me) ? `together_guests?session=eq.${id}&client=eq.${String(me).slice(3)}`
  : `together_people?session=eq.${id}&account=eq.${me}`);
// [text] keyed with this server's secret: sixteen hex digits that say nothing
// of it to anybody without the key.
const keyed = (text) => createHmac("sha256", String(process.env.SUPABASE_SECRET_KEY || "")).update(text).digest("hex")
  .slice(0, 16);
// The model's own state besides its parts, and how long each may be.
const META = { "~title": 120, "~floor": 200, "~hidden": 50_000, "~motions": 200_000, "~looks": 200_000,
  "~unit_steps": 50_000, "~broken": 200_000,
  // lights (APP_UX5 #7): at most 8 lights of about 250 characters each.
  "~lights": 8_000,
  // drive3 (drvcheck3 T): 12 numbers of a move, each at most 6 decimals.
  "~moved": 400 };
// pcfix: one sub-model's own lights and views (Together._sublines_words), by
// its name: no control character, "/" or "#".
const SUBLINES = /^~sublines:[^\u0000-\u001f\u007f/#]{1,200}$/;
const SUBLINES_MOST = 200_000;
// pcredesign: where the frame those are in stands for one copy of it
// (Together._frame_words), by the copy's path ("Box#1/Sub#2", as a part's
// unit is), as Godot writes a Transform3D: twelve finite numbers.
const FRAME = /^~frame:[^\u0000-\u001f\u007f]{1,400}$/;
const FRAME_MOST = 400;
const FRAME_WORDS = /^Transform3D\(\s*(-?[0-9][0-9.e+-]*\s*,\s*){11}-?[0-9][0-9.e+-]*\s*\)$/;
const MADE_PART = /^~part:[A-Za-z0-9_.-]{1,80}$/;
const MADE_PART_MOST = 1_000_000;
const PIN = /^~pin:[a-z0-9]{1,16}$/;
const PIN_MOST = 4_000;
const CHAT_MOST = 280;
// A pointer is shown while it was sent within this long.
const POINTER_MS = 15_000;
// pointat (APP_UX8 #17): a part pointed out is shown this long from when it
// was pointed out, on every side; and names at most this many parts.
const LOOK_MS = 5_000;
const LOOK_MOST = 50;
// A model's snapshot, its text and parts, at most this much: under Vercel's
// 4.5 MB for a request's body.
const SNAPSHOT_MOST = 4_000_000;
// A bigger one in parts of this many characters at most, and at most this
// many parts (together_big.sql).
const PART_MOST = 3_000_000;
const PARTS_MOST = 64;
// A poll's answer, at most about this much: a long history after a big
// paste came back in one answer over Vercel's 4.5 MB.
const ANSWER_MOST = 3_000_000;
// The parts a person has selected that the others are shown, at most.
const SELECTED_MOST = 500;
const SEND_MOST = 500;
const CHANGES_MOST = 20_000;
const WAIT_MS = 20_000;
const POLL_MS = 100;
// Who is in it and where each is working, read again this often while a
// poll waits; a pointer moved is told at once besides (channelOf). And the
// session itself, whether it ended, this often. While somebody else's
// pointer is moving (it moved within LIVELY_MS), a poll not listening on
// the channel yet reads who is in it at every step of the wait instead: a
// session nobody points in costs no more.
const PEOPLE_MS = 250;
const LIVELY_MS = 2_000;
const SESSION_MS = 1_000;
// How long a poll waits before it looks at its person's name again, where
// it was fixed at their first join (walk256 BT1). A profile saved names
// them in their sessions at once (api/people.js saveProfile); this catches
// the rest, such as being taken out of the gallery. Once a poll, and only
// one that waits this long: it costs two trips to the database.
const NAME_MS = 5_000;
// Heard from within this long: here.
const HERE_MS = 45_000;

class Refusal extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

const sleep = (ms) => new Promise((done) => setTimeout(done, ms));
const idOf = (token) => createHash("sha256").update(token).digest("hex");
// A person as the others see them in this session: never their account.
const whoOf = (id, account) => createHash("sha256").update(`${id}:${account}`).digest("hex").slice(0, 8);

// Where each person is working goes from their point to every poll waiting
// in the session at once, on the session's own channel of the database's
// Realtime: a pointer moved reaches the others in about one network trip.
// Written to the database and read back, it waited for the next read of
// who is in it, 100 to 250 ms apart and each a trip of its own (presence,
// 2026-10-30: half of a pointer's time between two pages was there). The
// channel is named by the session's id signed with the secret key, so only
// this server can say anything on it; a poll takes what is said there only
// for somebody its last read has in the session and not taken out, and
// nothing goes there but what each person in it is shown anyway. A poll
// not listening yet, or a word lost, and the reads find the pointer as
// before.
const channelOf = (id) => `together:${createHmac("sha256", String(process.env.SUPABASE_SECRET_KEY || ""))
  .update(id).digest("hex").slice(0, 32)}`;
const realtime = () => `${String(process.env.SUPABASE_URL || "").replace(/\/+$/, "")}/realtime/v1`;

// [said] ({account, pointer, pointer_at}) to every poll listening in session [id].
async function tell(id, said) {
  const key = process.env.SUPABASE_SECRET_KEY;
  await fetch(`${realtime()}/api/broadcast`, {
    method: "POST",
    headers: { apikey: key, authorization: `Bearer ${key}`, "content-type": "application/json" },
    body: JSON.stringify({ messages: [{ topic: channelOf(id), event: "point", payload: said, private: false }] }),
    signal: AbortSignal.timeout(2000),
  }).catch(() => null);
}

// Session [id]'s channel, [heard] called with each pointer told on it, until
// closed. joined() is whether it is listening yet; over() whether it is, or
// cannot be (refused, or its socket failed or closed); ready(ms) waits until
// over(), or [ms] have passed.
function listen(id, heard) {
  const key = process.env.SUPABASE_PUBLISHABLE_KEY;
  const none = { joined: () => false, over: () => true, ready: async () => {}, close() {} };
  if (typeof WebSocket !== "function" || !key) return none;
  let socket;
  try {
    socket = new WebSocket(`${realtime().replace(/^http/, "ws")}/websocket?apikey=${encodeURIComponent(key)}&vsn=1.0.0`);
  } catch {
    return none;
  }
  const topic = `realtime:${channelOf(id)}`;
  let joined = false;
  let over = false;
  let settle;
  const settled = new Promise((done) => {
    settle = () => {
      over = true;
      done();
    };
  });
  socket.addEventListener("open", () => socket.send(JSON.stringify({ topic, event: "phx_join", ref: "1", join_ref: "1",
    payload: { config: { broadcast: { self: false, ack: false }, presence: { key: "" }, postgres_changes: [],
      private: false } } })));
  socket.addEventListener("message", (event) => {
    let said;
    try { said = JSON.parse(String(event.data)); } catch { return; }
    if (said?.topic !== topic) return;
    if (said.event === "phx_reply" && said.ref === "1") {
      joined = said.payload?.status === "ok";
      settle();
    } else if (said.event === "broadcast" && said.payload?.event === "point") heard(said.payload.payload);
  });
  socket.addEventListener("error", () => settle());
  socket.addEventListener("close", () => settle());
  const ready = (ms) => new Promise((done) => {
    const timer = setTimeout(done, ms);
    settled.then(() => {
      clearTimeout(timer);
      done();
    });
  });
  return { joined: () => joined, over: () => over, ready, close: () => { settle(); try { socket.close(); } catch {} } };
}

function secretOf(body) {
  const token = String(body?.s || "");
  if (!TOKEN.test(token)) throw new Refusal(404, "no such session");
  return token;
}

async function sessionRow(id) {
  const [row] = await db(`together_sessions?id=eq.${id}&select=id,owner,title,last_seq,ended_at`) || [];
  return row || null;
}

// Whether somebody else's pointer moved just now, for [me]'s poll to read
// who is in it more often.
function lively(rows, me) {
  const now = Date.now();
  return rows.some((row) => row.account !== me && row.pointer_at && now - Date.parse(row.pointer_at) < LIVELY_MS);
}

async function peopleRows(id) {
  return await db(`together_people?session=eq.${id}&select=account,name,joined_at,seen_at,left_at,removed_at,`
    + "pointer,pointer_at&order=joined_at.asc") || [];
}

// Session [id]'s guests, each as a person's row is, its account "gc:" and
// its client; none where togetherguest.sql is not applied.
async function guestRows(id) {
  const rows = await db(`together_guests?session=eq.${id}&select=client,name,joined_at,seen_at,left_at,removed_at,`
    + "pointer,pointer_at&order=joined_at.asc").catch(() => null) || [];
  return rows.map((row) => ({ ...row, account: `gc:${row.client}`, guest: true }));
}

// Everybody in session [id], as the people in it are shown them: accounts
// and guests, in the order they joined. Only for those in it: its watchers
// and its page are told of accounts alone (peopleRows), never a guest's name.
async function everyoneRows(id) {
  const [people, guests] = await Promise.all([peopleRows(id), guestRows(id)]);
  return guests.length === 0 ? people
    : [...people, ...guests].sort((a, b) => Date.parse(a.joined_at) - Date.parse(b.joined_at));
}

// Who is in it, as each side shows them; and a short signature of that, for
// a poll to come back as soon as it changes.
function peopleOut(id, session, rows, me) {
  const now = Date.now();
  let n = 0;
  const out = [];
  for (const row of rows) {
    if (row.removed_at) continue;
    n += 1;
    const here = !row.left_at && now - Date.parse(row.seen_at) < HERE_MS;
    // [x, y, z] as the first pointers were kept, or {at, sel, view}.
    const kept = Array.isArray(row.pointer) ? { at: row.pointer } : row.pointer || {};
    const fresh = here && row.pointer_at && now - Date.parse(row.pointer_at) < POINTER_MS;
    out.push({
      who: whoOf(id, row.account),
      name: row.name || (row.account === session.owner ? "The owner" : `Builder ${n}`),
      // In with a name alone (togetherguest): shown so, and never the owner.
      ...(row.guest ? { guest: true } : {}),
      owner: row.account === session.owner,
      me: row.account === me,
      here,
      at: fresh && Array.isArray(kept.at) ? kept.at : null,
      // What they have selected, and how they are looking: kept while they
      // are here, as a selection stays put while its person looks away.
      sel: here && Array.isArray(kept.sel) ? kept.sel : [],
      view: here && kept.view && typeof kept.view === "object" ? kept.view : null,
      // pointat: the part they pointed out, while it is shown (lookOf).
      ...lookOut(here ? kept.look : null, now),
    });
  }
  return out;
}
// A signature changes with a part pointed out and its going; with none, as
// it always was (pointat).
const signatureOf = (people) => createHash("sha256")
  .update(JSON.stringify(people.map((one) => [one.who, one.name, one.here, one.at, one.sel, one.view,
    ...(one.look ? [one.look.n] : [])])))
  .digest("hex").slice(0, 12);

// pointat (APP_UX8 #17): a part pointed out, as a person's point sends it
// ({n, sel, at, age, claude}), kept with their pointer as {n, sel, at,
// claude, since}: when it was pointed out, by this server's clock less its
// age on theirs, so a point sent again as the pointer moves keeps its time.
function lookOf(look) {
  if (look === null || look === undefined) return null;
  if (typeof look !== "object" || Array.isArray(look) || !Number.isSafeInteger(look.n) || look.n < 0
      || !Array.isArray(look.sel) || look.sel.length === 0 || look.sel.length > LOOK_MOST
      || !look.sel.every((uid) => typeof uid === "string" && UID.test(uid))
      || !(look.at === null || look.at === undefined || (Array.isArray(look.at) && look.at.length === 3
        && look.at.every((n) => typeof n === "number" && Number.isFinite(n) && Math.abs(n) < 1e6)))
      || (look.age !== undefined && !(typeof look.age === "number" && Number.isFinite(look.age)))
      || (look.claude !== undefined && typeof look.claude !== "boolean")) {
    throw new Refusal(400, `a part pointed out is {n, sel: 1 to ${LOOK_MOST} parts by uid, at: [x, y, z], age: ms}`);
  }
  const age = Math.min(LOOK_MS, Math.max(0, Math.round(look.age || 0)));
  return { n: look.n, sel: look.sel, at: look.at ?? null, claude: look.claude === true,
    since: new Date(Date.now() - age).toISOString() };
}
// What a poll says of a kept look: {look: {n, sel, at, claude, age}} while it
// is younger than LOOK_MS, else nothing.
function lookOut(kept, now) {
  const since = kept && typeof kept === "object" ? Date.parse(kept.since) : NaN;
  if (!Number.isFinite(since) || now - since >= LOOK_MS || !Array.isArray(kept.sel)) return {};
  return { look: { n: kept.n, sel: kept.sel, at: kept.at ?? null, claude: kept.claude === true,
    age: Math.max(0, now - since) } };
}

async function shownName(account) {
  if (!(await shownPublicly(account).catch(() => false))) return "";
  const [person] = await db(`people?account=eq.${account}&select=name`) || [];
  return person?.name ? String(person.name).slice(0, 40) : "";
}

function checkState(state) {
  if (state === null) return true;
  if (!Array.isArray(state) || state.length !== 6) return false;
  const [part, colour, at, group, unit, step] = state;
  return typeof part === "string" && part.length > 0 && part.length <= 64
    && Number.isInteger(colour)
    && Array.isArray(at) && at.length === 12 && at.every((n) => typeof n === "number" && Number.isFinite(n))
    && typeof group === "string" && group.length <= 200
    && typeof unit === "string" && unit.length <= 400
    && Number.isInteger(step);
}

// How long a value of the model's own state [key] may be; 0 for no key a
// session carries.
function metaMost(key) {
  if (META[key]) return META[key];
  if (MADE_PART.test(key)) return MADE_PART_MOST;
  if (PIN.test(key)) return PIN_MOST;
  if (SUBLINES.test(key)) return SUBLINES_MOST;
  if (FRAME.test(key)) return FRAME_MOST;
  return 0;
}

// Whether [key] is the model's own state besides its parts, set to [value]:
// "ok", "long" for a value longer than it may be, or "no". Up to 2026-11-12
// a value too long was refused as no state at all, and a client stopped
// sending every key of its kind (pc2check T9).
function checkMeta(key, value) {
  const most = metaMost(key);
  if (!most) return "no";
  if (value === null) return MADE_PART.test(key) ? "no" : "ok";
  if (typeof value !== "string") return "no";
  if (value.length > most) return "long";
  if (FRAME.test(key) && value !== "" && !(FRAME_WORDS.test(value) && value.slice(12, -1).split(",")
    .every((n) => Number.isFinite(Number(n))))) return "no";
  return "ok";
}

// The ops' shape; whether any is a chat line or a pinned comment's words.
function checkOps(ops) {
  if (!Array.isArray(ops) || ops.length < 1 || ops.length > SEND_MOST) {
    throw new Refusal(400, `send between 1 and ${SEND_MOST} changes`);
  }
  let parts = 0;
  let chat = false;
  for (const op of ops) {
    if (!op || !Number.isInteger(op.cid) || op.cid < 0 || !op.changes || typeof op.changes !== "object"
        || Array.isArray(op.changes)) {
      throw new Refusal(400, "a change is {cid, changes}");
    }
    const keys = Object.keys(op.changes);
    if (keys.includes("~chat")) {
      if (keys.length !== 1 || typeof op.changes["~chat"] !== "string") throw new Refusal(400, "a chat line goes alone");
      chat = true;
      continue;
    }
    for (const [uid, state] of Object.entries(op.changes)) {
      parts += 1;
      const meta = uid.startsWith("~") ? checkMeta(uid, state) : "";
      // Named whole, so the client leaves out that one change (Together._drop_long).
      if (meta === "long") throw new Refusal(400, `that is too long to carry: ${uid}`);
      const ok = uid.startsWith("~") ? meta === "ok" : UID.test(uid) && checkState(state);
      if (!ok) throw new Refusal(400, `that is not a part's state: ${uid.slice(0, 20)}`);
      if (PIN.test(uid) && state) chat = true;
    }
  }
  if (parts > CHANGES_MOST) throw new Refusal(413, `at most ${CHANGES_MOST} parts changed in one send`);
  return chat;
}

// A pinned comment's words, as chat's are: nothing a stranger may not be
// shown (api/_names.js).
function checkPin(said) {
  let pin;
  try { pin = JSON.parse(said); } catch { throw new Refusal(400, "that is not a pinned comment"); }
  const words = namesTrouble({ "Your comment": [String(pin?.text || ""), "words"] });
  if (words) throw new Refusal(422, words);
}

// A snapshot without the comments pinned to its parts [kept] does not keep:
// their keys, and their lines in its file (src/assembly/pinned_comments.gd).
// A big model's (in parts) is left as it is.
function pinsOut(snapshot, kept = () => false) {
  if (!snapshot || typeof snapshot !== "object") return snapshot;
  if (snapshot.stored !== undefined) {
    // A big model's: its parts carry none (the owner takes them out, and
    // whoever joins reads none from them), its comments here.
    const { pins, ...rest } = snapshot;
    const still = Object.entries(pins || {}).filter(([key, said]) => kept(key, said));
    return still.length > 0 ? { ...rest, pins: Object.fromEntries(still) } : rest;
  }
  const meta = snapshot.meta && typeof snapshot.meta === "object" ? snapshot.meta : {};
  const gone = new Set(Object.keys(meta).filter((key) => PIN.test(key) && !kept(key, meta[key])));
  if (gone.size === 0) return snapshot;
  const ids = new Set([...gone].map((key) => key.slice(5)));
  const text = String(snapshot.text || "").split("\n").filter((line) => {
    if (!line.startsWith(PIN_LINE)) return true;
    try { return !ids.has(String(JSON.parse(line.slice(PIN_LINE.length)).id)); } catch { return false; }
  }).join("\n");
  return { ...snapshot, text, meta: Object.fromEntries(Object.entries(meta).filter(([key]) => !gone.has(key))) };
}
const PIN_LINE = "0 !BRICKWORKS PIN ";

const CHAT_WORDS = {
  ask_first: "Brickworks asks everyone one question first. Sign in again to answer it, then chat.",
  under_13: "Chat is for people 13 and over. Building together, your models and sharing by link are all yours.",
  barred: "Brickworks took this account out of the gallery, so it cannot chat.",
  // togetherguest: a guest sees no chat and says nothing, until they have an
  // account and answered the age question.
  guest: "Chat opens once you sign in and answer one question. Building is yours already.",
};

// The keys that are words to the others, which a guest is never sent and
// never says: a chat line, a pinned comment, and a watcher's ask, name, seat
// and its sealed key.
const WORDS_KEYS = new Set(["~chat", "~ask", "~by", "~seat", "~key"]);
const wordsKey = (key) => WORDS_KEYS.has(key) || PIN.test(key);

// Why [me] may not chat, or null: comments' rule (comments_guard).
async function chatTrouble(me) {
  const age = await ageOf(me);
  if (age.ready && age.over_13 === false) return CHAT_WORDS.under_13;
  if (age.ready && age.over_13 !== true) return CHAT_WORDS.ask_first;
  if (await db("rpc/is_barred", { method: "POST", body: { account: me } }).catch(() => false) === true) {
    return CHAT_WORDS.barred;
  }
  return null;
}

// A chat line made plain: one line, printable, 1 to CHAT_MOST characters,
// and nothing a stranger may not be shown.
function chatLine(said) {
  const text = String(said).replace(/[\u0000-\u001f\u007f\u200b-\u200f\u202a-\u202e\u2066-\u2069]+/g, " ")
    .replace(/\s+/g, " ").trim();
  if (text.length === 0) throw new Refusal(400, "Say something first.");
  if ([...text].length > CHAT_MOST) throw new Refusal(400, `A chat line is at most ${CHAT_MOST} characters.`);
  const words = namesTrouble({ "Your message": [text, "words"] });
  if (words) throw new Refusal(422, words);
  return text;
}

// The session as this person may use it: there, not ended, and they are in it
// (the owner always is) and not taken out of it.
async function inSession(id, me, { joining = false } = {}) {
  const session = await sessionRow(id);
  if (!session) throw new Refusal(404, "no such session");
  if (session.ended_at) throw new Refusal(410, "the owner has ended this session");
  const [mine] = await db(`${rowOf(id, me)}&select=removed_at`) || [];
  if (mine?.removed_at) throw new Refusal(403, "the owner has taken you out of this session");
  if (!mine && !joining && session.owner !== me) throw new Refusal(403, "join the session by its link first");
  return session;
}

// Whether the owner turned session [id]'s link off (togetherguest); off
// nowhere togetherguest.sql is not applied.
async function linkOff(id) {
  const [row] = await db(`together_sessions?id=eq.${id}&select=link_off`).catch(() => null) || [];
  return row?.link_off === true;
}

// A guest's name as the others are shown it: one line, printable, 1 to
// GUEST_NAME_MOST characters (refused, never cut), never a web address or an
// email, never the session's own words for somebody, and a profile's name's
// rules (api/_names.js: no word the gallery does not show, no name somebody
// else owns).
function guestName(said) {
  const text = String(typeof said === "string" ? said : "")
    .replace(UNSEEN, " ").replace(/\s+/g, " ").trim();
  if (!text) throw new Refusal(400, "Tell the others your name first");
  if ([...text].length > GUEST_NAME_MOST) throw new Refusal(422, `A name is at most ${GUEST_NAME_MOST} characters`);
  if (LINKISH.test(text)) throw new Refusal(422, "A name is never a web address or an email: say it another way");
  if (PASSING.test(text)) throw new Refusal(422, "That is what the session calls somebody: choose another name");
  const trouble = namesTrouble({ "That name": [text, "name"] });
  if (trouble) throw new Refusal(422, trouble);
  return text;
}

// What a guest's changes say in words besides chat (refused above): the
// model's title, which is never a web address, and the names of its
// sub-models and its made parts, each passing what a name the gallery shows
// must. A guest is nobody's account, so nothing they write may be what an
// account's comment could not say.
function guestWords(ops) {
  const said = [];
  for (const op of ops) {
    for (const [key, value] of Object.entries(op.changes)) {
      if (key === "~title") {
        const title = String(value ?? "");
        if (LINKISH.test(title)) throw new Refusal(422, "A model's name is never a web address or an email");
        said.push(title);
      } else if (SUBLINES.test(key)) said.push(key.slice(10));
      else if (MADE_PART.test(key)) said.push(key.slice(6));
      else if (!key.startsWith("~") && Array.isArray(value)) said.push(String(value[3] || ""), String(value[4] || ""));
    }
  }
  const words = [...new Set(said.filter(Boolean))].join("\n");
  const trouble = words ? namesTrouble({ "What you put in the model": [words, "words"] }) : "";
  if (trouble) throw new Refusal(422, trouble);
}

// The address a request came from, keyed (Vercel writes x-forwarded-for
// itself), or "" for none: never the address.
function addressOf(request) {
  const headers = request.headers || {};
  const said = String(headers["x-real-ip"] || String(headers["x-forwarded-for"] || "").split(",")[0]).trim();
  return said ? keyed(`address:${said}`) : "";
}

// The guest a request's pass names in the session its body names: their
// "gc:" and client, the pass's hash kept on the request for the database's
// own check (together_guest_append). A pass nobody was given, or another
// session's, is 401; a guest the owner took out, 403.
async function guestOf(request, pass) {
  const id = idOf(secretOf(request.body));
  let rows;
  try {
    rows = await db(`together_guests?session=eq.${id}&guest=eq.${idOf(pass)}&select=client,removed_at`);
  } catch (trouble) {
    if (notMade(trouble)) throw new Refusal(503, GUEST_MISSING);
    throw trouble;
  }
  const [row] = rows || [];
  if (!row) throw new Refusal(401, "that guest pass is not this session's: join again by its link");
  if (row.removed_at) throw new Refusal(403, "the owner has taken you out of this session");
  request.guest = { key: idOf(pass), client: row.client };
  return `gc:${row.client}`;
}

// The link a session is sent by (invitepage, 2026-12-09): its own page,
// which shows whose build of what before anybody signs in, and opens the
// studio on /app?together=<s> from Join the build. A watcher given a seat is
// sent straight to the studio (watchSeat): they have seen the build.
const inviteLink = (request, token) => `${originOf(request)}/together/${token}`;

function originOf(request) {
  const host = String(request.headers?.["x-forwarded-host"] || request.headers?.host || "brickworks.diy");
  const local = /^(127\.0\.0\.1|localhost)(:\d+)?$/.test(host);
  return `${local ? "http" : "https"}://${host}`;
}

// Whether the parts of a big model have somewhere to go: together_big.sql
// applied to the project this talks to.
async function partsKept() {
  try {
    await db("together_snapshot_parts?select=n&limit=1");
    return true;
  } catch {
    return false;
  }
}

async function start(request, me) {
  const body = request.body || {};
  let snapshot = body.snapshot;
  const stored = Number(body.stored);
  if (snapshot === undefined && Number.isInteger(stored)) {
    // A big model, its snapshot to come in parts (upload).
    if (stored < 1 || stored > PARTS_MOST || !Number.isInteger(body.bytes) || body.bytes < 1
        || body.bytes > stored * PART_MOST) {
      throw new Refusal(400, `a model in parts is 1 to ${PARTS_MOST} parts of ${PART_MOST} characters`);
    }
    if (!(await partsKept())) throw new Refusal(413, "that model is too big to build together yet");
    snapshot = { stored, bytes: body.bytes };
  } else {
    if (!snapshot || typeof snapshot !== "object" || typeof snapshot.text !== "string"
        || !Array.isArray(snapshot.bricks)) {
      throw new Refusal(400, "start with the model: {title, snapshot: {text, lift, bricks}}");
    }
    if (JSON.stringify(snapshot).length > SNAPSHOT_MOST) {
      throw new Refusal(413, "that model is too big to build together yet");
    }
  }
  // The owner's comments on its parts are words to whoever joins: chat's
  // rule for them too, and each one's words as a chat line's. One that may
  // not be said stays in the owner's model and out of the session's: taken
  // out here, or by the owner before it sends a big model's parts (it names
  // them in [pins]).
  const given = snapshot.meta ? snapshot.meta : body.pins && typeof body.pins === "object" ? body.pins : {};
  const pins = Object.entries(given).filter(([key, said]) => PIN.test(key) && typeof said === "string" && said)
    .slice(0, CHANGES_MOST);
  const trouble = pins.length > 0 ? await chatTrouble(me) : null;
  const held = pins.filter(([, said]) => {
    if (trouble || said.length > PIN_MOST) return true;
    try { checkPin(said); return false; } catch { return true; }
  }).map(([key]) => key);
  if (snapshot.stored !== undefined && pins.length > 0) snapshot = { ...snapshot, pins: Object.fromEntries(pins) };
  if (held.length > 0) snapshot = pinsOut(snapshot, (key) => !held.includes(key));
  const token = randomBytes(24).toString("base64url");
  const id = idOf(token);
  await db("together_sessions", {
    method: "POST",
    body: { id, owner: me, title: String(body.title || "").slice(0, 120), snapshot },
  });
  await db("together_people", { method: "POST", body: { session: id, account: me, name: await shownName(me) } });
  if (Math.random() < 0.1) await db("rpc/together_sweep", { method: "POST", body: {} }).catch(() => null);
  return { s: token, link: inviteLink(request, token),
    ...(trouble ? { chat: trouble } : {}), ...(held.length > 0 ? { held } : {}) };
}

async function join(request, me) {
  const token = secretOf(request.body);
  const id = idOf(token);
  const session = await inSession(id, me, { joining: true });
  if (isGuest(me)) {
    // A guest back in by their pass (guestOf found them in it).
    await db(rowOf(id, me), { method: "PATCH", body: { seen_at: new Date().toISOString(), left_at: null } });
    return await joinedAs(request, token, session, me);
  }
  const [mine] = await db(`together_people?session=eq.${id}&account=eq.${me}&select=account`) || [];
  if (mine) {
    // Back in, by the name their profile has now.
    await db(`together_people?session=eq.${id}&account=eq.${me}`, {
      method: "PATCH", body: { seen_at: new Date().toISOString(), left_at: null, name: await shownName(me) },
    });
  } else {
    // The owner turned the link off: nobody new joins by it (togetherguest).
    if (session.owner !== me && await linkOff(id)) throw new Refusal(403, GUEST_REFUSED.off[1]);
    await db("together_people", { method: "POST", body: { session: id, account: me, name: await shownName(me) } });
  }
  return await joinedAs(request, token, session, me);
}

// What a join answers [me], in session [token] now: its model as it began
// (no comments pinned to parts for an account under 13 or a guest, as they
// are not shown the chat), who is in it, and from which number.
async function joinedAs(request, token, session, me) {
  const id = idOf(token);
  const [whole] = await db(`together_sessions?id=eq.${id}&select=snapshot`) || [];
  const people = peopleOut(id, session, await everyoneRows(id), me);
  const chat = isGuest(me) ? CHAT_WORDS.guest : (await chatTrouble(me)) || "";
  const hidden = chat === CHAT_WORDS.under_13 || chat === CHAT_WORDS.guest;
  return {
    title: session.title, owner: session.owner === me,
    snapshot: (hidden ? pinsOut(whole?.snapshot) : whole?.snapshot) || null,
    after: 0, seq: session.last_seq, people, seen: signatureOf(people), chat,
    link: inviteLink(request, token),
  };
}

// ?op=guest_join {s, name, device}, with no sign-in (togetherguest): let in
// with the name typed, given a pass and a client of their own; or why not,
// in words (GUEST_REFUSED). Answered as a join is, and {guest: {pass,
// client, name}}.
async function guestJoin(request) {
  const body = request.body || {};
  const token = secretOf(body);
  const id = idOf(token);
  const session = await sessionRow(id);
  if (!session) throw new Refusal(404, "no such session");
  if (session.ended_at) throw new Refusal(410, "the owner has ended this session");
  const name = guestName(body.name);
  const device = DEVICE.test(String(body.device || "")) ? keyed(`device:${body.device}`) : "";
  const pass = randomBytes(24).toString("base64url");
  const client = `g${randomBytes(8).toString("hex").slice(0, 15)}`;
  let said;
  try {
    said = await db("rpc/together_guest_join", { method: "POST", body: { p_session: id, p_guest: idOf(pass),
      p_client: client, p_name: name, p_device: device, p_address: addressOf(request), per_link: GUEST_PER_LINK,
      per_address: GUEST_PER_ADDRESS, most_here: GUESTS_MOST, window_minutes: GUEST_WINDOW_MINUTES } });
  } catch (trouble) {
    if (notMade(trouble) || /PGRST202|Could not find the function/.test(String(trouble?.message))) {
      throw new Refusal(503, GUEST_MISSING);
    }
    throw trouble;
  }
  if (said !== "ok") {
    const [status, words] = GUEST_REFUSED[said] || [409, "Could not join just now. Try again in a minute"];
    throw new Refusal(status, words);
  }
  return { ...await joinedAs(request, token, session, `gc:${client}`), guest: { pass, client, name } };
}

// ?op=member {s, pass}, signed in (reds10): somebody in the session as a guest
// who signed in since, by the pass the guest was given, their account a
// member of it from now on without joining again: in as a join puts an
// account in (not one the owner took out: inSession), even with the link
// turned off since, as they were in already. The guest they were has left,
// and their parts stay named as the guest's (authorOf, by the guest's
// client). Answered with who is in it and the account's chat words
// (chatTrouble: chat opens once the account answered the age question, 13
// or over). With no pass, an account in it asks its chat words again: the
// app asks once the age question is answered, which no poll tells it.
async function member(request, me) {
  const body = request.body || {};
  const id = idOf(secretOf(body));
  const session = await inSession(id, me, { joining: true });
  const pass = String(body.pass ?? "");
  const [mine] = await db(`together_people?session=eq.${id}&account=eq.${me}&select=account`) || [];
  if (pass) {
    if (!TOKEN.test(pass)) throw new Refusal(400, "which guest pass?");
    let rows;
    try {
      rows = await db(`together_guests?session=eq.${id}&guest=eq.${idOf(pass)}&select=client,removed_at`);
    } catch (trouble) {
      if (notMade(trouble)) throw new Refusal(503, GUEST_MISSING);
      throw trouble;
    }
    const [guest] = rows || [];
    if (!guest) throw new Refusal(401, "that guest pass is not this session's: join again by its link");
    if (guest.removed_at) throw new Refusal(403, "the owner has taken you out of this session");
    const now = new Date().toISOString();
    // Their profile's name, as a join names an account (a poll names it so
    // again within seconds); with none, the app offers the guest's name to
    // keep as their profile's (Build together's name field).
    const name = await shownName(me);
    if (mine) {
      await db(`together_people?session=eq.${id}&account=eq.${me}`, {
        method: "PATCH", body: { seen_at: now, left_at: null, name } });
    } else {
      await db("together_people", { method: "POST", body: { session: id, account: me, name } });
    }
    await db(`together_guests?session=eq.${id}&client=eq.${guest.client}`, { method: "PATCH", body: { left_at: now } });
  } else if (!mine && session.owner !== me) {
    throw new Refusal(403, "join the session by its link first");
  }
  const people = peopleOut(id, session, await everyoneRows(id), me);
  return { people, seen: signatureOf(people), chat: (await chatTrouble(me)) || "", owner: session.owner === me };
}

// ?op=link {s, off}: the owner turns the session's link off (nobody new joins
// by it, with an account or without) or on again (togetherguest).
async function linkSwitch(request, me) {
  const body = request.body || {};
  const id = idOf(secretOf(body));
  const session = await inSession(id, me);
  if (session.owner !== me) throw new Refusal(403, "only the owner turns the link off or on");
  if (typeof body.off !== "boolean") throw new Refusal(400, "off: true or false");
  try {
    await db(`together_sessions?id=eq.${id}`, { method: "PATCH", body: { link_off: body.off } });
  } catch (trouble) {
    if (/link_off|PGRST204|42703/.test(String(trouble?.message))) throw new Refusal(503, GUEST_MISSING);
    throw trouble;
  }
  return { off: body.off };
}

// The owner's part [n] of a big model's snapshot.
async function upload(request, me) {
  const body = request.body || {};
  const id = idOf(secretOf(body));
  const session = await inSession(id, me);
  if (session.owner !== me) throw new Refusal(403, "only the owner sends the model");
  const [whole] = await db(`together_sessions?id=eq.${id}&select=snapshot`) || [];
  const parts = Number(whole?.snapshot?.stored);
  const n = Number(body.n);
  if (!Number.isInteger(parts) || !Number.isInteger(n) || n < 0 || n >= parts) {
    throw new Refusal(400, "that is not a part of this session's model");
  }
  if (typeof body.text !== "string" || body.text.length < 1 || body.text.length > PART_MOST) {
    throw new Refusal(400, `a part is 1 to ${PART_MOST} characters`);
  }
  await db(`together_snapshot_parts?on_conflict=session,n`, {
    method: "POST", body: { session: id, n, text: body.text }, prefer: "resolution=merge-duplicates",
  });
  return { n };
}

// Part [n] of a big model's snapshot, for whoever is in the session.
async function snapshotPart(request, me) {
  const body = request.body || {};
  const id = idOf(secretOf(body));
  await inSession(id, me);
  const n = Number(body.n);
  if (!Number.isInteger(n) || n < 0 || n >= PARTS_MOST) throw new Refusal(400, "which part?");
  const [part] = await db(`together_snapshot_parts?session=eq.${id}&n=eq.${n}&select=text`) || [];
  if (!part) throw new Refusal(409, "the session's model is still on its way; try again in a moment");
  return { n, text: part.text };
}

async function send(request, me) {
  const body = request.body || {};
  // Somebody watching holds the show's name, never the session's secret: an
  // edit from them is refused (buildlive).
  if (body.w !== undefined && body.s === undefined) throw new Refusal(403, WATCH_WORDS.read_only);
  const id = idOf(secretOf(body));
  const client = String(body.client || "");
  if (!CLIENT.test(client)) throw new Refusal(400, "send from which client?");
  const guest = isGuest(me);
  // A guest's client is the one they were given; an account's never looks
  // like one, so a change is a guest's by its client alone (authorOf).
  if (guest ? client !== request.guest?.client : GUEST_CLIENT.test(client)) {
    throw new Refusal(400, "send from which client?");
  }
  const talks = checkOps(body.ops);
  if (guest && body.ops.some((op) => Object.keys(op.changes).some(wordsKey))) throw new Refusal(403, CHAT_WORDS.guest);
  if (guest) guestWords(body.ops);
  if (talks) {
    // Words to the others, a chat line or a comment pinned to a part:
    // comments' rule, and the words filtered.
    const trouble = await chatTrouble(me);
    if (trouble) throw new Refusal(422, trouble.replace(/^Chat is/, "Chat and comments are"));
    for (const op of body.ops) {
      if (op.changes["~chat"] !== undefined) op.changes["~chat"] = chatLine(op.changes["~chat"]);
      for (const [key, said] of Object.entries(op.changes)) if (PIN.test(key) && said) checkPin(said);
    }
  }
  // together_append itself refuses an ended session and an account not in
  // it, so a send costs one round trip to the database; the refusal is put
  // in words only when there is one.
  try {
    // And whether it is open to watchers, at the same time (watchedNow keeps
    // it a moment): each change goes to them as it is numbered.
    const ops = body.ops.map(({ cid, changes }) => ({ cid, changes }));
    const [seqs, show] = await Promise.all([guest
      ? db("rpc/together_guest_append", { method: "POST", body: { p_session: id, p_guest: request.guest.key, p_ops: ops } })
      : db("rpc/together_append", { method: "POST", body: { p_session: id, p_author: me, p_client: client, p_ops: ops } }),
    watchedNow(id)]);
    if (show && Array.isArray(seqs) && seqs.length === body.ops.length) {
      const who = whoOf(id, me);
      await tellWatchers(show, id, Number(seqs[0]), Number(seqs[seqs.length - 1]),
        body.ops.map((op, k) => ({ seq: Number(seqs[k]), who, changes: op.changes })));
    }
    return { seqs, at: Date.now() };
  } catch (trouble) {
    // Ended, or not in it: said as such.
    await inSession(id, me);
    throw trouble;
  }
}

async function poll(request, me, response = null) {
  const body = request.body || {};
  const id = idOf(secretOf(body));
  const after = Math.max(0, Math.floor(Number(body.after) || 0));
  const seen = String(body.seen || "");
  // A page that reads its answer a line at a time (src/net/together.gd
  // _ask_page) is sent who is in it and where each is working the moment
  // it changes, a line of its own ({more: true, people, seen, at}), and the
  // poll waits on; it ends as before, with changes, the session's end or
  // the wait's, in its last line. Answered for each pointer moved, the next
  // poll was asked only once the page had the answer, at the end of a frame
  // of its own, and a pointer moved meanwhile waited out that whole
  // turnaround (presence, 2026-10-30). Not where the answer cannot be
  // written a line at a time (tools/web/relay_server.mjs): answered whole.
  const streams = body.stream === true && typeof response?.write === "function";
  let told = seen;
  // Pointers told on the session's channel, by account: each stands over
  // what the last read had until a read has one as new.
  const moved = new Map();
  // pointfix: each pointer as this poll came to have it, by account: when
  // the server had it (its pointer_at), when this poll did, and how: told
  // on the channel, or read from the database. Said beside each part
  // pointed out (pointed, by who, in ms), so a check times the relay's own
  // legs: the point to the server, the server to this poll, the line out.
  const learned = new Map();
  const learn = (account, pointerAt, via) => {
    const at = Date.parse(pointerAt);
    if (!Number.isFinite(at) || (learned.get(account)?.[0] ?? -1) >= at) return;
    learned.set(account, [at, Date.now(), via]);
  };
  let wake = null;
  // A streaming poll's line for a pointer told, said the moment it is told
  // (tellNow, below), whether the poll rests or is reading the database.
  // Told only while it rested, a pointer told mid-read waited out that read
  // before its line went: the server's own "say" leg was 377, 648 and 1144
  // ms in three rounds of 440 (rel-m313, pollreads, smalls4), each one
  // slow read, and 40-80 ms in a third of the rest (smalls7, 2026-11-19).
  let tellNow = null;
  // Listened on from the start, and who is in it read once it listens: what
  // was told before then is in that read, and what is told after is heard.
  // Read first and listened on after, a pointer told in between was heard
  // by neither, and waited for the next read of who is in it: a point 356
  // ms from the server to the poll, against 20-50 told (the preview's round
  // 15, pointfix, 2026-11-15). A poll begins again after every change it
  // gives, so a room at work was often between the two. Read at once and
  // again when it joined, as pointfix first had it, each poll that waited
  // read who is in it twice as it began: Realtime's join takes longer than
  // a read (pollreads, 2026-11-16).
  const opened = Date.now();
  const channel = listen(id, (said) => {
    if (typeof said?.account !== "string" || typeof said.pointer_at !== "string" || !Date.parse(said.pointer_at)) return;
    const was = moved.get(said.account);
    if (was && Date.parse(was.pointer_at) >= Date.parse(said.pointer_at)) return;
    moved.set(said.account, said);
    learn(said.account, said.pointer_at, "told");
    (tellNow || wake)?.();
  });
  // This person heard from (their row, if they are in it and not taken
  // out), then the session and who is in it at once. A poll begins again
  // after every change it gives, so what it costs to begin is in every
  // change. The second waits for the channel, but never past when who is in
  // it would have been read again (PEOPLE_MS): a channel slower than that is
  // not waited for, and what is told before it joins is read then, as
  // before pointfix. The changes do not wait for it: read at once and at
  // each step meanwhile, as before, and a change found then answered at
  // once, with who is in it read for it. Waited for too, each change made
  // as a poll began (as the next is, just after the last arrives) waited
  // out the join: 516 ms from browser to browser at p50, against 432
  // (pollreads, 2026-11-16).
  const readOps = () => db(`together_ops?session=eq.${id}&seq=gt.${after}&order=seq.asc&limit=${SEND_MOST}`
    + "&select=seq,author,client,cid,changes").then((got) => got || []);
  let mine;
  let all;
  let session;
  let early = [];
  // When the changes were last read: the next read is due POLL_MS after it
  // ended, as live's poll has always read them, the trip and then the wait.
  let opsDone = 0;
  const guest = isGuest(me);
  try {
    [mine] = (await db(`${rowOf(id, me)}&removed_at=is.null`, {
      method: "PATCH", body: { seen_at: new Date().toISOString(), left_at: null }, prefer: "return=representation",
    })) || [];
    for (const until = opened + PEOPLE_MS; ;) {
      early = await readOps();
      opsDone = Date.now();
      if (early.length > 0 || channel.over() || Date.now() >= until) break;
      await channel.ready(Math.min(opsDone + POLL_MS, until) - Date.now());
      // Woken by its channel, or by when it waits no longer, not for the
      // next read of the changes: who is in it read now. (By the clock, a
      // timer to [until] can end a millisecond before it: the changes were
      // read again 30 ms after the last, 3 runs in 20, pollreads.) Less 2 ms
      // for a timer's and a clock's rounding.
      if (channel.over() || Date.now() - opsDone < POLL_MS - 2) break;
    }
    [session, all] = await Promise.all([sessionRow(id), everyoneRows(id)]);
    if (!mine || !session || session.ended_at) session = await inSession(id, me);
  } catch (error) {
    channel.close();
    throw error;
  }
  // An account under 13 is not shown the chat (above), nor the comments
  // pinned to parts: their words taken out.
  // Asked only of a poll that has a chat line to give, not of every poll: a
  // trip to the database each, on every side, for every change.
  // And a guest neither (togetherguest): no words to the others at all.
  let noChat = guest ? true : null;
  const chatHidden = async () => {
    if (noChat === null) {
      const age = await ageOf(me);
      noChat = age.ready && age.over_13 === false;
    }
    return noChat;
  };
  const began = Date.now();
  const until = began + WAIT_MS;
  let people = peopleOut(id, session, all, me);
  let checked = Date.now();
  let looked = Date.now();
  let named = false;
  const withMoved = (rows) => moved.size === 0 ? rows : rows.map((row) => {
    const said = moved.get(row.account);
    if (!said || (row.pointer_at && Date.parse(row.pointer_at) >= Date.parse(said.pointer_at))) return row;
    return { ...row, pointer: said.pointer, pointer_at: said.pointer_at,
      seen_at: Date.parse(row.seen_at) >= Date.parse(said.pointer_at) ? row.seen_at : said.pointer_at };
  });
  // Had before the poll began, or told while its channel joined and read.
  for (const row of all) learn(row.account, row.pointer_at, Date.parse(row.pointer_at) < opened ? "began" : "read");
  const pointed = () => {
    const out = {};
    for (const row of withMoved(all)) {
      const one = learned.get(row.account);
      if (one && row.pointer?.look && one[0] === Date.parse(row.pointer_at)) out[whoOf(id, row.account)] = one;
    }
    return Object.keys(out).length ? { pointed: out } : {};
  };
  const say = (signature) => {
    told = signature;
    if (!response.headersSent) response.setHeader("Content-Type", LINES);
    response.write(`${JSON.stringify({ more: true, people, seen: signature, at: Date.now(), ...pointed() })}\n`);
  };
  if (streams) {
    tellNow = () => {
      const now = peopleOut(id, session, withMoved(all), me);
      const signature = signatureOf(now);
      if (signature === told) return;
      people = now;
      say(signature);
    };
  }
  const answer = async (rows, signature) => {
    // No more than about ANSWER_MOST at once: the rest at the next poll.
    let size = 0;
    const fits = rows.findIndex((row) => (size += JSON.stringify(row.changes).length) > ANSWER_MOST);
    if (fits >= 0) rows.length = Math.max(1, fits);
    const talk = guest ? wordsKey : (key) => key === "~chat" || PIN.test(key);
    const hide = rows.some((row) => Object.keys(row.changes || {}).some(talk)) && await chatHidden();
    return {
      ended: false,
      ops: rows.map((row) => ({ seq: Number(row.seq), who: whoOf(id, authorOf(row)), client: row.client,
        cid: row.cid, changes: hide ? Object.fromEntries(Object.entries(row.changes || {})
          .filter(([key]) => !talk(key))) : row.changes })),
      people, seen: signature, ...(hide ? { chat: guest ? CHAT_WORDS.guest : CHAT_WORDS.under_13 } : {}), at: Date.now(),
      ...pointed(),
    };
  };
  // Until the next read; a pointer told meanwhile goes out at once: a line,
  // or the answer (true).
  const rest = (ms) => new Promise((done) => {
    const timer = setTimeout(() => {
      wake = null;
      done(false);
    }, ms);
    wake = () => {
      const now = peopleOut(id, session, withMoved(all), me);
      const signature = signatureOf(now);
      if (signature === told) return;
      people = now;
      if (streams) return say(signature);
      clearTimeout(timer);
      wake = null;
      done(true);
    };
  });
  try {
    for (;;) {
      // A guest's name is the one they typed as they joined, never another.
      if (!named && !guest && Date.now() - began > NAME_MS) {
        named = true;
        const now = await shownName(me).catch(() => null);
        if (now !== null && now !== String(mine?.name ?? "")) {
          await db(`together_people?session=eq.${id}&account=eq.${me}`, { method: "PATCH", body: { name: now } });
          checked = 0;
        }
      }
      // The changes, and who is in it and the session when they are due, read
      // at once: a pointer is seen a trip to the database sooner, and the
      // database asked no more. Read at every step while somebody else
      // points, unless the channel tells this poll where they are.
      const quick = lively(withMoved(all), me) && !channel.joined();
      const due = Date.now() - checked > (quick ? POLL_MS : PEOPLE_MS);
      const sessionDue = due && Date.now() - looked > SESSION_MS;
      // The changes no sooner than POLL_MS after they were last read (as
      // the channel joined, just before), and those found then given now.
      // Less 2 ms for a timer's and a clock's rounding.
      const opsDue = early.length === 0 && Date.now() - opsDone >= POLL_MS - 2;
      if (due) checked = Date.now();
      if (sessionDue) looked = Date.now();
      const [rows, fresh, standing] = await Promise.all([
        opsDue ? readOps() : early,
        due ? everyoneRows(id) : null,
        sessionDue ? sessionRow(id) : null,
      ]);
      if (opsDue) opsDone = Date.now();
      early = [];
      if (due) {
        if (sessionDue) {
          session = standing;
          if (!session || session.ended_at) return { ended: true, ops: [], people, seen: signatureOf(people) };
        }
        all = fresh;
        for (const row of all) learn(row.account, row.pointer_at, "read");
        if (all.some((row) => row.account === me && row.removed_at)) {
          throw new Refusal(403, "the owner has taken you out of this session");
        }
      }
      people = peopleOut(id, session, withMoved(all), me);
      const signature = signatureOf(people);
      if (streams && signature !== told && rows.length === 0) say(signature);
      if (rows.length > 0 || signature !== told || Date.now() > until) return await answer(rows, signature);
      // Until the changes are due again: a step that did not read them (who
      // is in it read as the channel joined) rests what is left of POLL_MS,
      // not all of it. Resting all of it, a change made as a poll began
      // waited up to two of them (pollreads: browser to browser p50 830 and
      // 843 ms on the preview, 2026-11-17).
      if (await rest(Math.max(0, opsDone + POLL_MS - Date.now()))) return await answer([], signatureOf(people));
    }
  } finally {
    wake = null;
    tellNow = null;
    channel.close();
  }
}

async function end(request, me) {
  const id = idOf(secretOf(request.body));
  const session = await sessionRow(id);
  if (!session) throw new Refusal(404, "no such session");
  if (session.owner !== me) throw new Refusal(403, "only the owner ends the session");
  if (!session.ended_at) {
    await db(`together_sessions?id=eq.${id}`, { method: "PATCH", body: { ended_at: new Date().toISOString() } });
  }
  // Its show, if it had one, ends with it: its pages told, and the studio
  // told how many watched, for the version it ends as (buildlive).
  const show = await closeShow(id, { ended: true });
  return { ended: true, ...(show ? { watched: { watch: show.watch, peak: Number(show.peak) || 0, model: show.model || null } } : {}) };
}

async function leave(request, me) {
  const id = idOf(secretOf(request.body));
  await db(rowOf(id, me), {
    method: "PATCH", body: { left_at: new Date().toISOString() },
  });
  return { left: true };
}

async function remove(request, me) {
  const body = request.body || {};
  const id = idOf(secretOf(body));
  const who = String(body.who || "");
  if (!WHO.test(who)) throw new Refusal(400, "remove whom?");
  const session = await inSession(id, me);
  if (session.owner !== me) throw new Refusal(403, "only the owner takes someone out of the session");
  // A guest as anybody: and from then on one from that device or address is
  // kept out of the session (together_guest_join), the same pass refused.
  const rows = await everyoneRows(id);
  const row = rows.find((one) => whoOf(id, one.account) === who);
  if (!row || row.account === me) throw new Refusal(404, "nobody like that is in this session");
  await db(rowOf(id, row.account), {
    method: "PATCH", body: { removed_at: new Date().toISOString() },
  });
  return { people: peopleOut(id, session, await everyoneRows(id), me) };
}

const finite = (n) => typeof n === "number" && Number.isFinite(n) && Math.abs(n) < 1e7;

// A view as CadCamera.aim says it, or null.
function viewOf(view) {
  if (view === null || view === undefined) return null;
  if (typeof view !== "object" || Array.isArray(view) || !["yaw", "pitch", "distance"].every((k) => finite(view[k]))
      || !Array.isArray(view.focus) || view.focus.length !== 3 || !view.focus.every(finite)
      || (view.size !== undefined && !finite(view.size))) {
    throw new Refusal(400, "a view is {yaw, pitch, distance, focus: [x, y, z], size}");
  }
  return { yaw: view.yaw, pitch: view.pitch, distance: view.distance, focus: view.focus, size: view.size ?? 0 };
}

async function point(request, me) {
  const body = request.body || {};
  const id = idOf(secretOf(body));
  const at = body.at;
  if (at !== null && !(Array.isArray(at) && at.length === 3 && at.every((n) => typeof n === "number" && Number.isFinite(n)
      && Math.abs(n) < 1e6))) {
    throw new Refusal(400, "a pointer is [x, y, z] or null");
  }
  const sel = body.sel ?? [];
  if (!Array.isArray(sel) || sel.length > SELECTED_MOST || !sel.every((uid) => typeof uid === "string" && UID.test(uid))) {
    throw new Refusal(400, `a selection is at most ${SELECTED_MOST} parts, by uid`);
  }
  const view = viewOf(body.view);
  // pointat: a part pointed out, kept with the pointer while it is sent.
  const look = lookOf(body.look);
  // One trip a few times a second: the row of someone in it, not taken out;
  // and told to the polls waiting in it at the same time (channelOf). Kept
  // only over an older one: a part pointed out goes beside a send of the
  // pointer still on its way (Together._point), and the database may take
  // the two in either order (pointfix, 2026-11-15).
  const now = new Date().toISOString();
  const pointer = { at, sel, view, ...(look ? { look } : {}) };
  const [[mine]] = await Promise.all([
    db(`${rowOf(id, me)}&removed_at=is.null`
      + `&or=(pointer_at.is.null,pointer_at.lt.%22${now}%22)`, {
      method: "PATCH", body: { pointer, pointer_at: now, seen_at: now }, prefer: "return=representation",
    }).then((got) => got || []),
    tell(id, { account: me, pointer, pointer_at: now }),
  ]);
  if (!mine) await inSession(id, me);
  return { ok: Boolean(mine) };
}

// -- Build party (APP_UX5 buildparty, 2026-11-06) ---------------------------
//
// Several phones build one shared model together: Build it, Build together,
// on the model's link (src/ui/share_view.gd, src/net/build_party.gd). One
// phone starts a party and is given a short code to say across the table;
// up to three more on the same link join by it, with no account. The phone
// that started deals the model out, each builds its own share a part at a
// time and sees the others' progress, and the step that joins them is shown
// to all once each is done (src/net/build_party.gd says how it is dealt).
//
// Through this relay's own log: a party is a session here, its id the
// SHA-256 of "party:<link>:<code>", so a code works only on its own link,
// and each phone's word is an op in it, numbered by together_append in the
// one order every phone folds them in. The phones have no accounts, so the
// party is kept under the link's owner, whose model it is, as the link's
// own views are. Each op names its phone by a random id that phone keeps
// for the link (client), which is never sent to the others: they see a
// short hash of it (who). A phone that leaves and joins again with the same
// id has its seat, its share and its place back.
//
// All POST, with no sign-in:
//
//   ?op=party_start {link, phone, name}   a party on the shared model [link]:
//                                         its code, and the phone in seat 1
//   ?op=party_join  {link, code, phone, name}  a seat, or the phone's own
//                                         again: every word said so far
//   ?op=party_send  {link, code, phone, cid, said}  one word, as a phone
//                                         in it: {deal: n} (seat 1, once:
//                                         the shares fixed for n phones),
//                                         {at: {done, of, page, part,
//                                         finished}} or {left: true}
//   ?op=party_poll  {link, code, after}   the words after [after], waiting
//                                         up to ~15 s for one
//
// A name is a person's own words to the others at the table: one line, 20
// characters at most, nothing a stranger may not be shown (api/_names.js);
// none is "Builder 2" on every phone. A party takes no new phone once dealt
// or with four, and none at all a day after it began.
const PARTY_LINK = /^[A-Za-z0-9]{10}$/;
// Said aloud and typed on a phone: no vowels (no words), no 0, O, 1 or I.
const PARTY_LETTERS = "BCDFGHJKLMNPQRSTVWXZ23456789";
const PARTY_CODE = new RegExp(`^[${PARTY_LETTERS}]{4}$`);
const PARTY_PHONES = 4;
const PARTY_NAME_MOST = 20;
const PARTY_HOURS = 24;
// Live parties on one link at most: past it, a start is refused.
const PARTIES_MOST = 40;
const PARTY_WAIT_MS = 15_000;
const PARTY_POLL_MS = 150;
const PARTY_WORDS_MOST = 4_000;

const partyIdOf = (link, code) => idOf(`party:${link}:${code}`);
const partyWho = (id, phone) => createHash("sha256").update(`${id}:${phone}`).digest("hex").slice(0, 8);

function partyCode() {
  const bytes = randomBytes(4);
  return [...bytes].map((byte) => PARTY_LETTERS[byte % PARTY_LETTERS.length]).join("");
}

// The link, the code and the phone of a request, each as it must be.
function partyAsked(body, { code = true, phone = true } = {}) {
  const link = String(body?.link || "");
  if (!PARTY_LINK.test(link)) throw new Refusal(404, "no such model");
  const given = String(body?.code || "").toUpperCase().replace(/[\s-]+/g, "");
  if (code && !PARTY_CODE.test(given)) throw new Refusal(404, "There is no build with that code on this model");
  const device = String(body?.phone || "");
  if (phone && !CLIENT.test(device)) throw new Refusal(400, "which phone?");
  return { link, code: given, phone: device };
}

// A name as the others are shown it: one line, printable, at most
// PARTY_NAME_MOST characters, and nothing a stranger may not be shown.
function partyName(said) {
  const text = String(said ?? "").replace(/[\u0000-\u001f\u007f​-‏‪-‮⁦-⁩]+/g, " ")
    .replace(/\s+/g, " ").trim();
  const name = [...text].slice(0, PARTY_NAME_MOST).join("");
  const trouble = name ? namesTrouble({ "Your name": [name, "words"] }) : "";
  if (trouble) throw new Refusal(422, trouble);
  return name;
}

// The party on [link] with [code], as a phone may use it: there, not ended,
// begun within PARTY_HOURS.
async function partyRow(link, code) {
  const id = partyIdOf(link, code);
  const [row] = await db(`together_sessions?id=eq.${id}&select=id,owner,title,created_at,ended_at`) || [];
  if (!row || row.title !== `party:${link}`) throw new Refusal(404, "There is no build with that code on this model");
  if (row.ended_at || Date.now() - Date.parse(row.created_at) > PARTY_HOURS * 3600_000) {
    throw new Refusal(410, "That build is over. Start a new one");
  }
  return row;
}

// Every word in party [id], in order.
async function partyWords(id) {
  return await db(`together_ops?session=eq.${id}&order=seq.asc&limit=${PARTY_WORDS_MOST}&select=seq,client,changes`) || [];
}

// Who has a seat (their phones, in the order they first joined) and how
// many the party was dealt for (0 until it is).
function partySeats(rows) {
  const seats = [];
  let dealt = 0;
  for (const row of rows) {
    const said = row.changes || {};
    if (said.join && !seats.includes(row.client)) seats.push(row.client);
    else if (said.deal && !dealt && row.client === seats[0]) dealt = Number(said.deal);
  }
  return { seats, dealt };
}

const partyOut = (id, rows) => rows.map((row) => ({ seq: Number(row.seq), who: partyWho(id, row.client),
  said: row.changes }));

async function partyAppend(row, phone, cid, said) {
  const [seq] = await db("rpc/together_append", {
    method: "POST", body: { p_session: row.id, p_author: row.owner, p_client: phone, p_ops: [{ cid, changes: said }] },
  });
  return Number(seq);
}

// The party as [phone] has it once in: every word, and which seat is theirs.
async function partyAnswer(row, link, code, phone) {
  const rows = await partyWords(row.id);
  const { seats } = partySeats(rows);
  return { code, link, me: partyWho(row.id, phone), seat: seats.indexOf(phone) + 1, ops: partyOut(row.id, rows),
    seq: rows.length > 0 ? Number(rows[rows.length - 1].seq) : 0 };
}

async function partyStart(request) {
  const body = request.body || {};
  const { link, phone } = partyAsked(body, { code: false });
  const name = partyName(body.name);
  const [model] = await db(`shared_models?id=eq.${link}&published=is.true&select=id,owner`) || [];
  if (!model) throw new Refusal(404, "no such model");
  const live = await db(`together_sessions?title=eq.party:${link}&ended_at=is.null&select=id`) || [];
  if (live.length >= PARTIES_MOST) throw new Refusal(429, "Too many builds on this model just now. Try again later");
  // A code taken already on this link is drawn again.
  for (let tries = 0; tries < 6; tries += 1) {
    const code = partyCode();
    const id = partyIdOf(link, code);
    try {
      await db("together_sessions", { method: "POST",
        body: { id, owner: model.owner, title: `party:${link}`, snapshot: { party: 1, link } } });
    } catch (trouble) {
      if (/: 409$/.test(String(trouble?.message))) continue;
      throw trouble;
    }
    const row = { id, owner: model.owner };
    await partyAppend(row, phone, 0, { join: { name } });
    if (Math.random() < 0.1) await db("rpc/together_sweep", { method: "POST", body: {} }).catch(() => null);
    return await partyAnswer(row, link, code, phone);
  }
  throw new Refusal(503, "No code was free. Try again");
}

async function partyJoin(request) {
  const body = request.body || {};
  const { link, code, phone } = partyAsked(body);
  const name = partyName(body.name);
  const row = await partyRow(link, code);
  const { seats, dealt } = partySeats(await partyWords(row.id));
  if (!seats.includes(phone)) {
    if (dealt) throw new Refusal(409, "That build has started. Ask for a new code, or build it on your own");
    if (seats.length >= PARTY_PHONES) throw new Refusal(409, `That build has ${PARTY_PHONES} phones already`);
  }
  // Back in, or in: said as a word, so every phone folds it in its place.
  await partyAppend(row, phone, 0, { join: { name } });
  const answer = await partyAnswer(row, link, code, phone);
  // Two joining at once as the fourth and the fifth: the later is not seated.
  if (answer.seat < 1 || answer.seat > PARTY_PHONES) throw new Refusal(409, `That build has ${PARTY_PHONES} phones already`);
  return answer;
}

const whole = (n, least, most) => Number.isInteger(n) && n >= least && n <= most;

async function partySend(request) {
  const body = request.body || {};
  const { link, code, phone } = partyAsked(body);
  const said = body.said;
  const keys = said && typeof said === "object" && !Array.isArray(said) ? Object.keys(said) : [];
  const at = said?.at;
  const ok = keys.length === 1 && whole(body.cid, 0, 1_000_000) && (
    (keys[0] === "deal" && whole(said.deal, 1, PARTY_PHONES))
    || (keys[0] === "left" && said.left === true)
    || (keys[0] === "at" && at && typeof at === "object" && whole(at.done, 0, 100_000) && whole(at.of, 0, 100_000)
      && whole(at.page, 0, 100_000) && whole(at.part, -1, 100_000) && typeof at.finished === "boolean"
      && Object.keys(at).length === 5));
  if (!ok) throw new Refusal(400, "a word is {deal: n}, {at: {done, of, page, part, finished}} or {left: true}");
  const row = await partyRow(link, code);
  const { seats, dealt } = partySeats(await partyWords(row.id));
  if (!seats.includes(phone)) throw new Refusal(403, "Join the build by its code first");
  if (keys[0] === "deal" && seats[0] !== phone) throw new Refusal(403, "The phone that started the build deals it");
  if (keys[0] === "deal" && dealt) throw new Refusal(409, "That build is dealt already");
  return { seq: await partyAppend(row, phone, body.cid, said) };
}

async function partyPoll(request) {
  const body = request.body || {};
  const { link, code } = partyAsked(body, { phone: false });
  const after = Math.max(0, Math.floor(Number(body.after) || 0));
  const row = await partyRow(link, code);
  const until = Date.now() + PARTY_WAIT_MS;
  for (;;) {
    const rows = await db(`together_ops?session=eq.${row.id}&seq=gt.${after}&order=seq.asc&limit=${PARTY_WORDS_MOST}`
      + "&select=seq,client,changes") || [];
    if (rows.length > 0 || Date.now() > until) {
      return { ops: partyOut(row.id, rows), seq: rows.length > 0 ? Number(rows[rows.length - 1].seq) : after };
    }
    await sleep(PARTY_POLL_MS);
  }
}

const PARTY_OPS = { party_start: partyStart, party_join: partyJoin, party_send: partySend, party_poll: partyPoll };
// -- end of Build party ------------------------------------------------------

// -- Watching (buildlive, 2026-11-23) ----------------------------------------
//
// Building now: the owner of a session opens it to watchers from the studio
// (supabase/together_watch.sql, web/live.js, docs/TOGETHER.md "Watching").
// It is listed first in the home feed and on their profile (op=live), and
// anyone may watch at /live/<watch>: the model drawn in the site's light 3D
// viewer, each part landing as it is put down, and the chat. An account 13
// or over may chat there, and anyone signed in may ask to build; the owner
// gives a seat to somebody who asked (op=seat), who then builds in it as
// anyone who joined by its link does.
//
// A watcher never holds the session's secret, so nothing they send is an
// edit: a send by the show's name is refused (send, below), and what a
// watcher says goes through together_watch_append, which takes a chat line,
// an ask or a seat and nothing else. Their lines are in the session's own
// log, from the client "watching", so every builder's poll reads them where
// it reads the rest.
//
// The parts reach the watchers at once, on the show's own channel of the
// database's Realtime, as each send is numbered: one message to every
// watcher, not a poll each (each a function and a trip to the database a
// few times a second). Anybody who knows a public channel's name may say
// something on it, so every message is signed here with a key of this
// server's (Ed25519, from the secret key), and a page takes only what it can
// check against the key the relay gave it (web/live.js): a watcher cannot
// put a part, or a line, in front of the others. What a page misses (asleep,
// a message lost) it reads back by number (op=watch_ops), which it also
// asks every WATCH_HEARD_MS to be counted among the watchers.
//
//   ?op=watch_open  {s, model}  the owner opens the show: its name and address;
//                               [model] the shared model it builds, if theirs
//   ?op=watch_close {s}         the owner closes it (ending the session does too)
//   ?op=seat        {s, who}    the owner gives a seat to [who], who asked
//   GET ?op=live[&handle=h]     the shows open now, the newest first: kept 4 s
//   GET ?op=watching&w=W        the show as it stands: kept 2 s
//   ?op=watch_ops   {w, after, viewer}  the lines after [after], and how many watch
//   ?op=watch_me    {w}         signed in: who they are in it, and what they may do
//   ?op=watch_say   {w, text}   signed in, 13 or over: a chat line
//   ?op=watch_ask   {w}         signed in: ask to build
//   ?op=watch_seat  {w}         signed in: the session's link, once given a seat
const WATCH = /^[A-Za-z0-9]{12}$/;
const WATCH_LETTERS = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789";
const VIEWER = /^[a-z0-9]{8,32}$/;
const MODEL_ID = /^[A-Za-z0-9]{10}$/;
const WATCH_CLIENT = "watching";
// A page says it is there this often, and is counted while it said so within
// WATCHED_MS.
const WATCH_HEARD_MS = 20_000;
const WATCHED_MS = 60_000;
// A show is listed while its owner's studio was heard from within this long
// (a poll marks it every 20 s at most): a tab closed without ending it goes.
const OWNER_HEARD_MS = 90_000;
const LIVE_MOST = 24;
// What a watcher may say: this many lines a minute, an ask this often.
const SAY_PER_MINUTE = 8;
const ASK_EVERY_MS = 120_000;
// The chat lines and asks a page is given as it opens.
const CHAT_KEPT = 50;
// Changes read for the model as it stands, at most: a page past it is told
// to open the model in the studio instead.
const WATCH_OPS_MOST = 40_000;
// A message on the channel at most this long; past it, the pages are told
// only its numbers and read it back (watch_ops).
const MESSAGE_MOST = 200_000;
const WATCH_WORDS = {
  missing: "Watching opens on Brickworks soon.",
  closed: "This build is not open to watchers.",
  read_only: "Watching shows the model as it is built; nothing you do here changes it. Ask to build for a seat.",
  blocked: "You can’t chat in this build.",
  too_fast: "That is a lot of chat at once: wait a moment.",
  asked: "You asked a moment ago: the designer has it.",
  owner: "It is your own build: open it in the studio.",
  removed: "The designer took you out of this build.",
  nobody: "Nobody like that asked to build.",
  ended: "The designer has ended this build.",
};

// The key every message to the watchers is signed with: Ed25519, its seed
// from the server's secret key, so every function signs with the same one
// and nothing else holds it.
let watchKeys = null;
function signer() {
  if (watchKeys) return watchKeys;
  const secret = String(process.env.SUPABASE_SECRET_KEY || "");
  if (!secret) return null;
  const seed = Buffer.from(hkdfSync("sha256", secret, "brickworks", "buildlive: the watchers' messages", 32));
  const privateKey = createPrivateKey({ key: Buffer.concat([Buffer.from("302e020100300506032b657004220420", "hex"), seed]),
    format: "der", type: "pkcs8" });
  const raw = createPublicKey(privateKey).export({ format: "der", type: "spki" }).subarray(-32);
  watchKeys = { privateKey, pub: Buffer.from(raw).toString("base64url") };
  return watchKeys;
}
const signedBy = (text) => signEd(null, Buffer.from(text), signer().privateKey).toString("base64url");

// A seat's link kept in the log it is given in, sealed with a key of this
// server's (AES-256-GCM, from the secret key): the log alone gives nobody a
// way in, and only the person given it is told it (watch_seat).
function sealKey() {
  return Buffer.from(hkdfSync("sha256", String(process.env.SUPABASE_SECRET_KEY || ""), "brickworks",
    "buildlive: a seat's link", 32));
}
function seal(token) {
  const iv = randomBytes(12);
  const cipher = createCipheriv("aes-256-gcm", sealKey(), iv);
  const body = Buffer.concat([cipher.update(token, "utf8"), cipher.final()]);
  return Buffer.concat([iv, cipher.getAuthTag(), body]).toString("base64url");
}
function unseal(sealed) {
  try {
    const raw = Buffer.from(String(sealed), "base64url");
    const decipher = createDecipheriv("aes-256-gcm", sealKey(), raw.subarray(0, 12));
    decipher.setAuthTag(raw.subarray(12, 28));
    const token = Buffer.concat([decipher.update(raw.subarray(28)), decipher.final()]).toString("utf8");
    return TOKEN.test(token) ? token : null;
  } catch {
    return null;
  }
}

// The show's channel, by its name signed with the secret key, as a
// session's own is (channelOf).
const showChannelOf = (watch) => `live:${createHmac("sha256", String(process.env.SUPABASE_SECRET_KEY || ""))
  .update(`watch:${watch}`).digest("hex").slice(0, 32)}`;

function watchName() {
  const bytes = randomBytes(12);
  return [...bytes].map((b) => WATCH_LETTERS[b % WATCH_LETTERS.length]).join("");
}

function watchAsked(request) {
  const w = String(request.body?.w || request.query?.w || "");
  if (!WATCH.test(w)) throw new Refusal(404, "no such build");
  return w;
}

const WATCH_ROW = "session,watch,owner,title,model,opened_at,closed_at,peak";

// Whether together_watch.sql is applied: a table it makes, missing, is
// PostgREST's 404 (PGRST205) or 42P01.
const notMade = (trouble) => /PGRST205|42P01|does not exist|Could not find the table/.test(String(trouble?.message || trouble));

async function showOf(w, { session = false } = {}) {
  let rows;
  try {
    rows = await db(`together_watch?watch=eq.${w}&select=${WATCH_ROW}${session ? ",together_sessions(last_seq,ended_at)" : ""}`);
  } catch (trouble) {
    if (notMade(trouble)) throw new Refusal(404, "no such build");
    throw trouble;
  }
  if (!rows?.[0]) throw new Refusal(404, "no such build");
  return rows[0];
}

// Whether session [id] is open to watchers, as a send asks it: its show's
// row or null, kept a moment in this instance so a send costs no more trips
// for it (a show opened on another instance is told to its pages from the
// first send after the moment, and they read back what came before).
const watchedKept = new Map();
const WATCHED_KEPT_MS = 3_000;
async function watchedNow(id) {
  const kept = watchedKept.get(id);
  if (kept && Date.now() - kept.at < WATCHED_KEPT_MS) return kept.row;
  let row = null;
  try {
    [row] = await db(`together_watch?session=eq.${id}&closed_at=is.null&select=${WATCH_ROW}`) || [];
  } catch {
    row = null;
  }
  watchedKept.set(id, { row: row || null, at: Date.now() });
  if (watchedKept.size > 500) watchedKept.delete(watchedKept.keys().next().value);
  return row || null;
}

// What a watcher is shown of [changes]: each part as [part, colour, its 12
// numbers] or null for taken off, the title, and the chat, asks and seats;
// never a seat's link, a comment's words or a made part's files.
function forWatchers(changes) {
  const out = {};
  for (const [key, value] of Object.entries(changes || {})) {
    if (!key.startsWith("~")) out[key] = Array.isArray(value) ? value.slice(0, 3) : null;
    else if (["~chat", "~ask", "~by", "~seat", "~title"].includes(key)) out[key] = value;
  }
  return out;
}

// The parts and colours [ops] name, as the viewer draws them (api/_parts.js
// meshRowsOf), read only once a show has parts to tell.
let partsModule = null;
async function meshesOf(ops) {
  const ids = new Set();
  const codes = new Set();
  for (const op of ops) {
    for (const [key, value] of Object.entries(op.changes || {})) {
      if (key.startsWith("~") || !Array.isArray(value)) continue;
      ids.add(String(value[0]));
      codes.add(Number(value[1]));
    }
  }
  if (ids.size === 0) return { meshes: {}, colours: {} };
  partsModule ||= await import("./_parts.js");
  return partsModule.meshRowsOf([...ids], [...codes]);
}

// The names chat lines are said by: a watcher's own (~by), else a builder's.
async function namesFor(id, ops) {
  if (!ops.some((op) => op.changes?.["~chat"] !== undefined && op.changes?.["~by"] === undefined)) return {};
  const names = {};
  for (const row of await peopleRows(id)) names[whoOf(id, row.account)] = row.name || "A builder";
  return names;
}

// Rows of the log as the watchers are shown them.
function watcherOps(id, rows) {
  return rows.map((row) => ({ seq: Number(row.seq), who: whoOf(id, authorOf(row)), changes: forWatchers(row.changes) }))
    .filter((op) => Object.keys(op.changes).length > 0);
}

// [ops] (numbered [from] to [to]) to every page watching [show], signed.
// Past MESSAGE_MOST, only the numbers: the pages read them back.
async function tellWatchers(show, id, from, to, ops, extra = {}) {
  if (!signer()) return;
  const shown = ops.map((op) => ({ ...op, changes: forWatchers(op.changes) }))
    .filter((op) => Object.keys(op.changes).length > 0);
  const [{ meshes, colours }, names] = await Promise.all([meshesOf(shown), namesFor(id, shown)]);
  let d = JSON.stringify({ w: show.watch, from, to, ops: shown, meshes, colours, names, at: Date.now(), ...extra });
  if (d.length > MESSAGE_MOST) d = JSON.stringify({ w: show.watch, from, to, ops: [], more: true, at: Date.now(), ...extra });
  const key = process.env.SUPABASE_SECRET_KEY;
  await fetch(`${realtime()}/api/broadcast`, {
    method: "POST",
    headers: { apikey: key, authorization: `Bearer ${key}`, "content-type": "application/json" },
    body: JSON.stringify({ messages: [{ topic: showChannelOf(show.watch), event: "show", payload: { d, sig: signedBy(d) },
      private: false }] }),
    signal: AbortSignal.timeout(2000),
  }).catch(() => null);
}

// A line from [me] in session [id]'s log: its number.
async function watchAppend(id, me, changes) {
  try {
    return Number(await db("rpc/together_watch_append", { method: "POST",
      body: { p_session: id, p_author: me, p_changes: changes } }));
  } catch (trouble) {
    if (/together:ended/.test(String(trouble?.message))) throw new Refusal(410, WATCH_WORDS.ended);
    if (/together:closed/.test(String(trouble?.message))) throw new Refusal(409, WATCH_WORDS.closed);
    if (notMade(trouble) || /PGRST202|Could not find the function/.test(String(trouble?.message))) {
      throw new Refusal(503, WATCH_WORDS.missing);
    }
    throw trouble;
  }
}

// Counted by the database (a HEAD, no rows): read as rows, each watcher's
// heartbeat cost a row for every other watcher, which grows as their square.
async function watchersOf(id) {
  const since = new Date(Date.now() - WATCHED_MS).toISOString();
  return dbCount(`together_watchers?session=eq.${id}&seen_at=gt.${since}`).catch(() => 0);
}

async function watchOpen(request, me) {
  const body = request.body || {};
  const token = secretOf(body);
  const id = idOf(token);
  const session = await inSession(id, me);
  if (session.owner !== me) throw new Refusal(403, "only the designer opens their build to watchers");
  // Watching is public, as the gallery is: 13 and over, the age question
  // answered, never an account taken out of the gallery.
  const trouble = await chatTrouble(me);
  if (trouble) {
    throw new Refusal(403, trouble === CHAT_WORDS.under_13 ? "Watching is for people 13 and over. Building together is yours."
      : trouble.replace(/chat\.?$/, "open it to watchers."));
  }
  const model = MODEL_ID.test(String(body.model || "")) ? String(body.model) : null;
  let mine = null;
  if (model) {
    const [row] = await db(`shared_models?id=eq.${model}&select=owner`).catch(() => []) || [];
    mine = row?.owner === me ? model : null;
  }
  let [row] = [];
  try {
    [row] = await db(`together_watch?session=eq.${id}&select=${WATCH_ROW}`) || [];
  } catch (trouble2) {
    if (notMade(trouble2)) throw new Refusal(503, WATCH_WORDS.missing);
    throw trouble2;
  }
  if (row) {
    [row] = await db(`together_watch?session=eq.${id}`, { method: "PATCH", prefer: "return=representation",
      body: { closed_at: null, ...(row.closed_at ? { opened_at: new Date().toISOString() } : {}),
        title: session.title, ...(mine ? { model: mine } : {}) } }) || [row];
  } else {
    [row] = await db("together_watch", { method: "POST", prefer: "return=representation",
      body: { session: id, watch: watchName(), owner: me, title: session.title, model: mine,
        tests: isTestAccount(request.claims) } }) || [];
  }
  watchedKept.delete(id);
  return { watch: row.watch, link: `${originOf(request)}/live/${row.watch}`, watchers: await watchersOf(id), model: row.model || null };
}

// How many watch the owner's session now, for the studio's Build together
// panel while it is open: one read of the session and one of its watchers.
async function watchCount(request, me) {
  const id = idOf(secretOf(request.body));
  const session = await inSession(id, me);
  if (session.owner !== me) throw new Refusal(403, "only the designer counts their watchers");
  const show = await watchedNow(id);
  return { open: Boolean(show), watchers: show ? await watchersOf(id) : 0 };
}

async function watchClose(request, me) {
  const id = idOf(secretOf(request.body));
  const session = await inSession(id, me);
  if (session.owner !== me) throw new Refusal(403, "only the designer closes their build to watchers");
  return { closed: Boolean(await closeShow(id, { closed: true })) };
}

// The show of session [id] closed, if it was open, and its pages told: the
// row as it was, or null.
async function closeShow(id, said) {
  let row;
  try {
    [row] = await db(`together_watch?session=eq.${id}&closed_at=is.null`, { method: "PATCH",
      prefer: "return=representation", body: { closed_at: new Date().toISOString() } }) || [];
  } catch {
    return null;
  }
  watchedKept.delete(id);
  if (!row) return null;
  const [session] = await db(`together_sessions?id=eq.${id}&select=last_seq`).catch(() => []) || [];
  const at = Number(session?.last_seq) || 0;
  await tellWatchers(row, id, at, at, [], said);
  return row;
}

// The owner gives a seat to [who], who asked to build: in the session from
// now, and told its link (watch_seat).
async function seat(request, me) {
  const body = request.body || {};
  const token = secretOf(body);
  const id = idOf(token);
  const who = String(body.who || "");
  if (!WHO.test(who)) throw new Refusal(400, "a seat for whom?");
  const session = await inSession(id, me);
  if (session.owner !== me) throw new Refusal(403, "only the designer gives a seat");
  const asks = await db(`together_ops?session=eq.${id}&client=eq.${WATCH_CLIENT}&order=seq.desc&limit=500`
    + "&select=author,changes") || [];
  const asked = asks.find((row) => row.changes?.["~ask"] !== undefined && whoOf(id, row.author) === who);
  if (!asked || asked.author === me) throw new Refusal(404, WATCH_WORDS.nobody);
  const [there] = await db(`together_people?session=eq.${id}&account=eq.${asked.author}&select=removed_at`) || [];
  if (there?.removed_at) throw new Refusal(409, "You took them out of this session.");
  if (!there) {
    // In it from now, shown away until they open it.
    await db("together_people", { method: "POST", body: { session: id, account: asked.author,
      name: await shownName(asked.author), seen_at: new Date(0).toISOString() } });
  }
  const seq = await watchAppend(id, me, { "~seat": who, "~key": seal(token) });
  const show = await watchedNow(id);
  if (show) await tellWatchers(show, id, seq, seq, [{ seq, who: whoOf(id, me), changes: { "~seat": who } }]);
  return { seq, who };
}

// A show's picture, from its model's row (shared_models: id, has_image,
// has_thumb, updated_at), as web/card.js pictureOf names a card's: its
// .webp at its version, else its page's .png, else null for none.
function pictureOfShow(card) {
  if (!card || !MODEL_ID.test(String(card.id || ""))) return null;
  if (card.has_thumb === true) return `/m/${card.id}.webp?v=${(Date.parse(card.updated_at || "") || 0).toString(36)}`;
  return card.has_image === true ? `/m/${card.id}.png` : null;
}

// The shows open now, the newest first, as the home feed and a profile list
// them: {live: [{watch, link, title, model, picture (its model's, or null:
// pictureOfShow), designer: {name, handle}, watchers, since}]}.
async function live(request, response) {
  const query = request.query || {};
  const tests = String(query.tests || "") === "1";
  const handle = String(query.handle || "");
  response.setHeader("Cache-Control", tests ? "private, no-store" : "public, max-age=0, s-maxage=4, stale-while-revalidate=4");
  let rows;
  try {
    rows = await db(`together_watch?closed_at=is.null&tests=is.${tests}&order=opened_at.desc&limit=${LIVE_MOST * 2}`
      + `&select=${WATCH_ROW}`) || [];
  } catch {
    return { live: [] };
  }
  if (handle) {
    if (!/^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$/.test(handle)) return { live: [] };
    const [person] = await db(`people?handle=eq.${handle}&select=account`).catch(() => []) || [];
    rows = person ? rows.filter((row) => row.owner === person.account) : [];
  }
  if (rows.length === 0) return { live: [] };
  const ids = rows.map((row) => row.session);
  const owners = [...new Set(rows.map((row) => row.owner))];
  const models = [...new Set(rows.map((row) => row.model).filter((id) => MODEL_ID.test(String(id || ""))))];
  const [sessions, owning, profiles, cards] = await Promise.all([
    db(`together_sessions?id=in.(${ids.join(",")})&ended_at=is.null&select=id,title`),
    db(`together_people?session=in.(${ids.join(",")})&account=in.(${owners.join(",")})&select=session,account,seen_at,left_at`),
    db(`people?account=in.(${owners.join(",")})&select=account,handle,name`),
    // Which pictures each show's model has, as /m/ serves them (a published
    // link's): a card guessed /m/<model>.webp, a 404 for a model shared
    // from the site, which has none (picguess). Beside the rest, no wait.
    models.length ? db(`shared_models?id=in.(${models.join(",")})&published=is.true&select=id,has_image,has_thumb,updated_at`)
      .catch(() => []) : [],
  ]);
  const open = new Map((sessions || []).map((one) => [one.id, one]));
  const heard = new Map((owning || []).filter((one) => !one.left_at).map((one) => [`${one.session}:${one.account}`, Date.parse(one.seen_at)]));
  const named = new Map((profiles || []).map((one) => [one.account, one]));
  const pictured = new Map((cards || []).map((one) => [one.id, one]));
  const out = [];
  for (const row of rows) {
    if (!open.has(row.session) || Date.now() - (heard.get(`${row.session}:${row.owner}`) || 0) > OWNER_HEARD_MS) continue;
    const person = named.get(row.owner);
    // Shown only by a name a visitor may be shown (watch_open asks it).
    if (!person?.handle || !(await shownPublicly(row.owner).catch(() => false))) continue;
    out.push({ watch: row.watch, link: `/live/${row.watch}`, title: open.get(row.session).title || row.title || "",
      model: row.model || null, picture: pictureOfShow(pictured.get(row.model)),
      designer: { name: String(person.name || person.handle), handle: person.handle },
      session: row.session, since: row.opened_at });
    if (out.length >= LIVE_MOST) break;
  }
  // How many watch each one listed, counted by the database: a read of the
  // watchers' rows grew with every page watching.
  const counts = await Promise.all(out.map((one) => watchersOf(one.session)));
  return { live: out.map(({ session, ...one }, n) => ({ ...one, watchers: counts[n] })) };
}

// The model of session [id] as it stands, every change applied to the
// parts it began with: {bricks: Map uid -> [part, colour, 12 numbers],
// title, seq, chat, asks, seats}.
// The parts session [id] began with: Map uid -> [part, colour, 12 numbers].
async function startedWith(id) {
  const [whole] = await db(`together_sessions?id=eq.${id}&select=snapshot`) || [];
  let snapshot = whole?.snapshot || {};
  if (snapshot.stored !== undefined) {
    const parts = await db(`together_snapshot_parts?session=eq.${id}&order=n.asc&select=n,text`) || [];
    try { snapshot = JSON.parse(parts.map((part) => part.text).join("")); } catch { snapshot = {}; }
  }
  const bricks = new Map();
  for (const entry of Array.isArray(snapshot.bricks) ? snapshot.bricks : []) {
    if (Array.isArray(entry) && UID.test(String(entry[0])) && checkState(entry.slice(1))) {
      bricks.set(entry[0], entry.slice(1, 4));
    }
  }
  return bricks;
}

async function standing(id, session) {
  const bricks = await startedWith(id);
  let title = session.title || "";
  const chat = [];
  const asks = [];
  const seats = [];
  let seq = 0;
  for (let after = 0; after < WATCH_OPS_MOST;) {
    const rows = await db(`together_ops?session=eq.${id}&seq=gt.${after}&order=seq.asc&limit=1000`
      + "&select=seq,author,client,changes") || [];
    for (const row of rows) {
      seq = Number(row.seq);
      for (const [key, value] of Object.entries(row.changes || {})) {
        if (!key.startsWith("~")) {
          if (Array.isArray(value)) bricks.set(key, value.slice(0, 3));
          else bricks.delete(key);
        } else if (key === "~title" && typeof value === "string") title = value;
      }
      const said = row.changes || {};
      const who = whoOf(id, authorOf(row));
      if (typeof said["~chat"] === "string") chat.push({ seq, who, by: typeof said["~by"] === "string" ? said["~by"] : null, text: said["~chat"] });
      if (said["~ask"] !== undefined) asks.push({ seq, who, by: typeof said["~by"] === "string" ? said["~by"] : "" });
      if (typeof said["~seat"] === "string") seats.push({ seq, who: said["~seat"] });
    }
    if (rows.length < 1000) break;
    after = seq;
  }
  return { bricks, title, seq: Math.max(seq, 0), chat: chat.slice(-CHAT_KEPT), asks: asks.slice(-20), seats: seats.slice(-20) };
}

// GET ?op=watching&w=W: the show as a page opens on it, the same for every
// visitor (kept by the CDN 2 s): the model as it stands, its parts' and
// colours' looks, the chat, who builds, how many watch, and how to hear the
// rest (the channel, its key, and the key its messages are signed with).
async function watching(request, response) {
  const w = watchAsked(request);
  response.setHeader("Cache-Control", "public, max-age=0, s-maxage=2, stale-while-revalidate=8");
  const show = await showOf(w);
  const id = show.session;
  const session = await sessionRow(id);
  if (!session) return { w, ended: true, title: show.title, model: show.model || null };
  const ended = Boolean(session.ended_at);
  const [state, rows, [person], watchers] = await Promise.all([standing(id, session), peopleRows(id),
    db(`people?account=eq.${show.owner}&select=handle,name`).then((got) => got || []), watchersOf(id)]);
  const names = {};
  const people = [];
  for (const row of rows) {
    if (row.removed_at) continue;
    const who = whoOf(id, row.account);
    names[who] = row.name || (row.account === show.owner ? "The designer" : "A builder");
    people.push({ who, name: names[who], owner: row.account === show.owner });
  }
  const bricks = [...state.bricks.entries()].map(([uid, value]) => [uid, ...value]);
  const { meshes, colours } = await meshesOf([{ changes: Object.fromEntries(state.bricks) }]);
  const shown = await shownPublicly(show.owner).catch(() => false);
  return {
    w, title: state.title || show.title, model: show.model || null, ended, closed: Boolean(show.closed_at),
    designer: shown && person ? { name: String(person.name || person.handle || ""), handle: person.handle || "" } : null,
    seq: state.seq, bricks, meshes, colours, root: storeRoot(),
    chat: state.chat.map((line) => ({ ...line, by: line.by ?? names[line.who] ?? "A builder" })),
    asks: state.asks, seats: state.seats, people, watchers, since: show.opened_at,
    channel: { url: `${realtime().replace(/^http/, "ws")}/websocket`, key: String(process.env.SUPABASE_PUBLISHABLE_KEY || ""),
      topic: showChannelOf(w), event: "show" },
    verify: signer()?.pub || "", heard_ms: WATCH_HEARD_MS,
  };
}

// The lines after [after] (each as the watchers are shown it), how many
// watch, and whether it ended; and the page [viewer] counted among them.
async function watchOps(request) {
  const body = request.body || {};
  const w = watchAsked(request);
  const after = Math.max(0, Math.floor(Number(body.after) || 0));
  const viewer = String(body.viewer || "");
  // The show and its session in one read; the log only when it has gone
  // past [after]. Most calls are a page's heartbeat with nothing new: the
  // show, the count and the page's own row, and no rows of the log.
  const show = await showOf(w, { session: true });
  const id = show.session;
  const session = show.together_sessions || null;
  if (!session) return { w, ended: true, ops: [], seq: after };
  const rows = Number(session.last_seq) > after
    ? await db(`together_ops?session=eq.${id}&seq=gt.${after}&order=seq.asc&limit=${SEND_MOST}&select=seq,author,client,changes`)
    : [];
  if (VIEWER.test(viewer)) {
    await db("together_watchers?on_conflict=session,viewer", { method: "POST", prefer: "resolution=merge-duplicates",
      body: { session: id, viewer: createHash("sha256").update(`${id}:${viewer}`).digest("hex").slice(0, 16),
        seen_at: new Date().toISOString() } }).catch(() => null);
  }
  const ops = watcherOps(id, rows || []);
  const watchers = await watchersOf(id);
  if (watchers > (Number(show.peak) || 0)) {
    db(`together_watch?session=eq.${id}`, { method: "PATCH", body: { peak: watchers } }).catch(() => null);
  }
  const [{ meshes, colours }, names] = await Promise.all([meshesOf(ops), namesFor(id, ops)]);
  // As far as the rows read go: the session's own last number, read beside
  // them, can be past a change that committed between the two reads.
  const last = rows?.length ? Number(rows[rows.length - 1].seq) : after;
  return { w, ops, meshes, colours, names, seq: last, more: rows?.length === SEND_MOST, watchers,
    ended: Boolean(session.ended_at), closed: Boolean(show.closed_at) };
}

// Signed in: who they are in this show (as its log names them), whether
// they may chat (or why not), whether they asked, and whether they have a
// seat.
async function watchMe(request, me) {
  const show = await showOf(watchAsked(request));
  const id = show.session;
  const who = whoOf(id, me);
  const [chat, standingNow, [there]] = await Promise.all([chatTrouble(me), standingBetween(me, show.owner),
    db(`together_people?session=eq.${id}&account=eq.${me}&select=removed_at`).then((got) => got || [])]);
  return { who, owner: show.owner === me, chat: standingNow ? WATCH_WORDS.blocked : chat || "",
    seated: Boolean(there && !there.removed_at), removed: Boolean(there?.removed_at) };
}

// What a watcher may not send: anything but their words.
function refuseEdits(body) {
  if (body && (body.ops !== undefined || body.changes !== undefined || body.s !== undefined)) {
    throw new Refusal(403, WATCH_WORDS.read_only);
  }
}

async function watchSay(request, me) {
  const body = request.body || {};
  refuseEdits(body);
  const show = await showOf(watchAsked(request));
  if (show.closed_at) throw new Refusal(409, WATCH_WORDS.closed);
  const id = show.session;
  const trouble = await chatTrouble(me);
  if (trouble) throw new Refusal(422, trouble);
  if (await standingBetween(me, show.owner)) throw new Refusal(403, WATCH_WORDS.blocked);
  const text = chatLine(body.text);
  const minute = new Date(Date.now() - 60_000).toISOString();
  const recent = await db(`together_ops?session=eq.${id}&author=eq.${me}&client=eq.${WATCH_CLIENT}&at=gt.${minute}&select=seq`) || [];
  if (recent.length >= SAY_PER_MINUTE) throw new Refusal(429, WATCH_WORDS.too_fast);
  const by = (await shownName(me)) || "A watcher";
  const changes = { "~chat": text, "~by": by };
  const seq = await watchAppend(id, me, changes);
  await tellWatchers(show, id, seq, seq, [{ seq, who: whoOf(id, me), changes }]);
  return { seq, who: whoOf(id, me), by };
}

async function watchAsk(request, me) {
  const body = request.body || {};
  refuseEdits(body);
  const show = await showOf(watchAsked(request));
  if (show.closed_at) throw new Refusal(409, WATCH_WORDS.closed);
  if (show.owner === me) throw new Refusal(409, WATCH_WORDS.owner);
  const id = show.session;
  const [there] = await db(`together_people?session=eq.${id}&account=eq.${me}&select=removed_at`) || [];
  if (there?.removed_at) throw new Refusal(403, WATCH_WORDS.removed);
  if (there) return { seated: true, who: whoOf(id, me) };
  if (await standingBetween(me, show.owner)) throw new Refusal(403, WATCH_WORDS.blocked);
  const since = new Date(Date.now() - ASK_EVERY_MS).toISOString();
  const recent = await db(`together_ops?session=eq.${id}&author=eq.${me}&client=eq.${WATCH_CLIENT}&at=gt.${since}`
    + "&select=changes") || [];
  if (recent.some((row) => row.changes?.["~ask"] !== undefined)) throw new Refusal(429, WATCH_WORDS.asked);
  const by = (await shownName(me)) || "A watcher";
  const changes = { "~ask": by, "~by": by };
  const seq = await watchAppend(id, me, changes);
  await tellWatchers(show, id, seq, seq, [{ seq, who: whoOf(id, me), changes }]);
  return { seq, who: whoOf(id, me), asked: true };
}

// The session's link, for somebody the designer gave a seat.
async function watchSeat(request, me) {
  refuseEdits(request.body);
  const show = await showOf(watchAsked(request));
  const id = show.session;
  const who = whoOf(id, me);
  const [there] = await db(`together_people?session=eq.${id}&account=eq.${me}&select=removed_at`) || [];
  if (!there) return { seated: false, who };
  if (there.removed_at) throw new Refusal(403, WATCH_WORDS.removed);
  const seats = await db(`together_ops?session=eq.${id}&client=eq.${WATCH_CLIENT}&author=eq.${show.owner}`
    + "&order=seq.desc&limit=200&select=changes") || [];
  const given = seats.find((row) => row.changes?.["~seat"] === who && row.changes?.["~key"]);
  const token = given ? unseal(given.changes["~key"]) : null;
  if (!token || idOf(token) !== id) return { seated: false, who };
  return { seated: true, who, link: `${originOf(request)}/app?together=${token}` };
}

// -- A link's own page ---------------------------------------------------------
//
// ?op=invite {s}   anybody, signed in or not (invitepage, 2026-12-09): what
//                  the page a Build together link opens (/together/<s>,
//                  web/together.html) shows of the session before anybody
//                  joins: its title, and the model it began with (never what
//                  was built since): how many parts, and the parts as the
//                  watch page draws them (each [part, colour, 12 numbers], no
//                  uid, never a comment, a chat line or a made part's files), and
//                  who invites: the owner by the name a visitor may be shown
//                  (shownName: never one under 13), else "" for "a builder".
//                  Nothing else: not who else is in it, nor any account. A link
//                  nobody made is 404 and an ended session 410, as join says
//                  them. With a sign-in (the site's pages send theirs), one the
//                  owner took out is 403, as join refuses them, and the owner
//                  and one already in it are told so ({you: "owner" | "in"}).
//
// The page asks by POST, the secret in its body: the secret is already in the
// page's own address, which is never sent on (no-referrer, deploy.sh).

// A model bigger than this is told by its count alone: the page shows no 3D.
const INVITE_PARTS_MOST = 6_000;

// The account a request's bearer names, or "" signed out or not readable: a
// page's sign-in that lapsed still shows the invitation.
async function signedInOrNot(request) {
  const token = bearer(request);
  if (!token || !authConfigured()) return "";
  try {
    const me = String((await verify(token, request)).sub || "");
    return /^[0-9a-f-]{36}$/i.test(me) ? me : "";
  } catch {
    return "";
  }
}

async function invite(request) {
  const id = idOf(secretOf(request.body));
  const session = await sessionRow(id);
  if (!session) throw new Refusal(404, "no such session");
  if (session.ended_at) throw new Refusal(410, "the owner has ended this session");
  const me = await signedInOrNot(request);
  let you = "";
  if (me === session.owner) you = "owner";
  else if (me) {
    const [mine] = await db(`together_people?session=eq.${id}&account=eq.${me}&select=removed_at`) || [];
    if (mine?.removed_at) throw new Refusal(403, "the owner has taken you out of this session");
    if (mine) you = "in";
  }
  // The model as the session began, never as it stands: one the owner took
  // out, opening the link signed out, sees nothing built since.
  const [began, by, off] = await Promise.all([startedWith(id), shownName(session.owner), linkOff(id)]);
  const bricks = [...began.values()];
  const drawn = bricks.length > 0 && bricks.length <= INVITE_PARTS_MOST;
  const { meshes, colours } = drawn ? await meshesOf([{ changes: Object.fromEntries(began) }])
    : { meshes: {}, colours: {} };
  // off: the owner turned the link off (togetherguest), so nobody new joins.
  return { title: session.title || "", parts: bricks.length, by, you, off,
    ...(drawn ? { bricks, meshes, colours, root: storeRoot() } : {}) };
}

// Signed in or not, by GET or POST: the show and the listing. Signed in:
// the rest.
const WATCH_OPEN_OPS = { live, watching, watch_ops: watchOps };
const WATCH_SIGNED_OPS = { watch_me: watchMe, watch_say: watchSay, watch_ask: watchAsk, watch_seat: watchSeat };
// -- end of Watching ---------------------------------------------------------

const OPS = { start, join, send, poll, end, leave, remove, point, upload, snapshot: snapshotPart,
  watch_open: watchOpen, watch_close: watchClose, watch_count: watchCount, seat, link: linkSwitch, member,
  ...WATCH_SIGNED_OPS };
const LINES = "application/x-ndjson";

async function handler(request, response) {
  response.setHeader("Cache-Control", "private, no-store");
  response.setHeader("Access-Control-Allow-Origin", "*");
  if (request.method === "OPTIONS") {
    return response.status(204)
      .setHeader("Access-Control-Allow-Headers", "content-type, authorization")
      .setHeader("Access-Control-Allow-Methods", "GET, POST, OPTIONS").end();
  }
  try {
    // A build party's: no sign-in (above).
    const party = PARTY_OPS[String(request.query?.op || "")];
    if (party) {
      if (!dbConfigured()) throw new Refusal(503, "building together is not configured here");
      if (request.method !== "POST") throw new Refusal(405, "POST only");
      return response.status(200).json(await party(request));
    }
    // A show and the listing of them: for anybody, signed in or not (buildlive).
    const open = WATCH_OPEN_OPS[String(request.query?.op || "")];
    if (open) {
      if (!dbConfigured()) throw new Refusal(503, "watching is not configured here");
      if (request.method !== "POST" && request.method !== "GET") throw new Refusal(405, "GET or POST");
      return response.status(200).json(await open(request, response));
    }
    // A link's own page: for anybody, a sign-in read if it is sent (invite).
    if (String(request.query?.op || "") === "invite") {
      if (!dbConfigured()) throw new Refusal(503, "building together is not configured here");
      if (request.method !== "POST") throw new Refusal(405, "POST only");
      return response.status(200).json(await invite(request));
    }
    // Joining with a name alone: no sign-in (togetherguest).
    if (String(request.query?.op || "") === "guest_join") {
      if (!dbConfigured()) throw new Refusal(503, "building together is not configured here");
      if (request.method !== "POST") throw new Refusal(405, "POST only");
      return response.status(200).json(await guestJoin(request));
    }
    if (!authConfigured() || !dbConfigured()) throw new Refusal(503, "building together is not configured here");
    if (request.method !== "POST") throw new Refusal(405, "POST only");
    const named = String(request.query?.op || "");
    const op = Object.hasOwn(OPS, named) ? OPS[named] : null;
    if (!op) throw new Refusal(400, "which op?");
    // A guest's pass, for what a guest may do and nothing else.
    const pass = GUEST_PASS.exec(String(request.headers?.authorization || request.headers?.Authorization || "").trim());
    let me;
    if (pass) {
      if (!GUEST_OPS.has(named)) throw new Refusal(403, "Sign in for that: a guest builds, and that is all");
      me = await guestOf(request, pass[1]);
    } else {
      let claims;
      try {
        claims = await verify(bearer(request), request);
      } catch (error) {
        throw new Refusal(error instanceof AuthError ? error.status || 401 : 401, error.message);
      }
      me = String(claims.sub || "");
      if (!/^[0-9a-f-]{36}$/i.test(me)) throw new Refusal(401, "that sign-in names nobody");
      request.claims = claims;
    }
    const answer = await op(request, me, response);
    // A poll answering a line at a time ends with its last line.
    if (response.headersSent) return response.end(`${JSON.stringify(answer)}\n`);
    return response.status(200).json(answer);
  } catch (trouble) {
    const status = trouble instanceof Refusal ? trouble.status : 502;
    const error = trouble instanceof Refusal ? trouble.message : String(trouble?.message || trouble).slice(0, 200);
    // Its status is gone with its first line: said in its last.
    if (response.headersSent) return response.end(`${JSON.stringify({ refused: status, error })}\n`);
    return response.status(status).json({ error });
  }
}

// Each 5xx kept for the owner's server-errors notification (api/_noted.js).
export default noted("together", handler);
