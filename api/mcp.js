// Claude, as the client, driving a Brickworks tab: the connector relay.
//
// Someone on a Claude plan adds Brickworks to Claude as a connector
// (claude.ai or the Claude apps, or Claude Code), then asks Claude to build
// something. Claude sends MCP requests here; a Brickworks tab of theirs
// collects them, answers them with the same code that serves the desktop's
// MCP tools (CommandSocket), and posts the answers back. This endpoint only
// carries messages between the two. It never sees an API key or a Claude
// login, and it never calls a model: Claude is the client, on the person's
// own plan, which is ordinary use of Anthropic's products.
//
// Two ways in (2026-10-11):
//
//   https://brickworks.diy/api/mcp          one address for everybody.
//       Claude signs in to it with OAuth (api/oauth.js): asked with no
//       token, this answers 401 and names where to sign in, Claude sends
//       the person to Brickworks to sign in and allow it, and is given a
//       token for their account. Each call goes to one of that account's
//       open tabs, on any device — which one is below ("Several tabs").
//       The app opens claude.ai's "Add custom connector" with this
//       address filled in.
//   https://brickworks.diy/api/mcp?t=<token>  one tab's private address,
//       made by the tab and pasted into Claude by hand: the way from
//       2026-10-09, kept working for everyone who added one.
//
// Routes, all POST to this one function:
//   /api/mcp                  an MCP request from Claude signed in to an
//                             account ("Authorization: Bearer <token>")
//   /api/mcp?t=T              an MCP request from Claude (Streamable HTTP,
//                             JSON responses, stateless)
//   /api/mcp?t=T&op=hello     the tab switches on: its answers to initialize
//                             and tools/list, and which page load it is (?i=).
//                             Signed in: it carries the person's session
//                             ("Authorization: Bearer …"), and the account
//                             it names becomes the connector's owner
//   /api/mcp?t=T&op=next      the tab asks for work; waits up to ~25 s.
//                             401 once the sign-in it said hello with has
//                             ended: it says hello again
//   /api/mcp?t=T&op=answer    the tab answers request ?id=
//   /api/mcp?t=T&op=state     the page is alive, and in or out of view
//                             (?visible=0|1): sent by the page itself every
//                             ten seconds and whenever it goes in or out of
//                             view, whatever the app is busy with; and by
//                             the desktop app's window every ten seconds
//   /api/mcp?t=T&op=close     the tab stops listening, or the page has gone;
//                             closed until it says hello again
//   /api/mcp?t=T&op=chats     which Claude chats work in this tab
//   /api/mcp?t=T&op=keep&chat=C  the person keeps chat C in this tab; any
//                             other chat working in it is moved off
//
// Every tab listens on its own token's channel, either way; a call for an
// account is put on the channel of that account's tab.
//
// Several tabs (2026-10-13). One account often has more than one tab open,
// each on a model of its own — in one browser, or on two computers. Each
// tab is its own connector now (its token is kept with the tab's own
// working state, src/parts/tab_session.gd), registered with a short id and
// its model's name (&tab=, and &model= with every word that it is alive),
// and which tab a session's calls go to is exact:
//
//   tabs         a tool of the relay's: the account's open tabs, by id,
//                model, in view or not, and when the person last used each
//   select_tab   another: this session's calls go to that tab from now on
//   target       an argument every tool takes: this call, in that tab
//
// A session stays with the tab it chose (relay_picks, keyed by the
// Mcp-Session-Id this hands out at initialize, or by the connection for a
// client that sends none) — so the person clicking into another tab while
// Claude works does not split the work between two models. If that tab
// closes, the next call says so and does nothing, rather than carrying on
// in another model. Every answer begins by naming the tab and model it
// acted on (the tab says which in the answer's _meta).
//
// Two chats, two tabs (2026-10-17). The owner: "two brickworks studio tabs
// open with separate projects, and two claude.ai tabs open, how does the
// user map a given claude session to the right tab so they dont
// interfere". A new chat's first call went to the tab used most recently,
// which is often the tab another chat is building in (the person clicked
// into it to watch), and the two chats then edited one model. Now:
//
//   - A chat that has not chosen, with one tab open, works in it (and is
//     told when another chat works there too).
//   - With several open, its first call that would change a model does
//     nothing and is answered with the tabs, which chat holds each and
//     since when, and how to choose. A call that only looks goes ahead in
//     the most recent tab no other chat holds, says which, and binds
//     nothing.
//   - A tab is chosen by its id or its model's name ("the castle tab"):
//     select_tab, or target on a call, which also binds a chat that had
//     not chosen. A chat started from a tab (the app's "New chat for this
//     tab") opens with a first message naming it, so its first call does.
//   - The tab is told which chats work in it (brickworks/chats, and the
//     chat on every call's _meta) and who each is (brickworks/who on every
//     call, from the connection: docs/ANY_ASSISTANT.md U1, never what the
//     client put there) and shows them; with two, the person
//     keeps one (op=keep), and the other's next call is told it was moved
//     off and does nothing until it chooses a tab again.
//   - A resumed chat is a new chat here (2026-10-19). Claude Code starts a
//     new session when a chat resumes and sends nothing that says it is the
//     same chat: a new Mcp-Session-Id, no conversation id, no close of the
//     old one (measured with Claude Code 2.1.303, claude -p --resume). So
//     it chooses its tab again, and the tab's undo (AppTools._undo) takes
//     what it did before as another chat's. A chat's first choice says so
//     (RESUMED) where the account has another chat's pick, as a resumed
//     chat's old self always leaves one.
//
// A browser stops drawing a tab it is not showing, and the app runs on
// drawing. While the connector is on the page now keeps the app running
// out of view (src/net/claude_connector.gd), and says every ten seconds
// that it is alive. So a tab is open while its page says so, in view or
// not: judging it by the app's requests for work called a tab "not open"
// while it built a large design, and while it woke from being out of
// view, and Claude told the person Brickworks was not connected while it
// plainly was. Only a page that has stopped altogether — closed, or a
// browser that froze it anyway — is not; a call then says which. Claude
// adds a connector and lists its tools from claude.ai's settings, so
// those are answered here, from what the tab sent when it switched on.
//
// The tools change with the build (2026-10-13). A conversation lists them
// once, when it connects, and a tab reloaded into a newer build says hello
// with other ones; the conversation went on with the old list for good,
// since this said listChanged: false. Now it says true, and remembers which
// list each conversation was given (relay_lists, by the key its tab is
// picked by). The first call after the tab it works in said hello with
// another list is answered as an event stream with
// notifications/tools/list_changed ahead of the answer — Streamable HTTP
// lets a server send its own messages before the answer to a POST — and a
// client that supports it lists the tools again. A client that takes JSON
// alone is told in words, at the end of that call's answer. Once each time.
// There is no stream to say it in between calls: a stateless function
// holds no connection open (GET is refused).
//
// A tab's token is long, random, made in the tab, and never stored: the
// queue (supabase/relay.sql) is keyed by its SHA-256. Anyone holding a
// private address can build in that tab, which is what the address is
// for, and no more.
//
// And a connector belongs to an account. Everyone who uses Brickworks
// signs in, and only a signed-in tab can switch a connector on: op=hello
// carries the session's access token, verified here as api/_auth.js
// verifies every token, and relay_tabs records whose connector it is
// (owner). An address one account switched on cannot be switched on by
// another, and a tab that never said hello while signed in is handed no
// work. That owner is what a call signed in to an account is routed by.
//
// And it ends with that sign-in (2026-11-18, smalls6). The tab's asks for
// work and its answers carry no token, so a tab switched on before Sign out
// everywhere went on serving its address for as long as the page stayed
// open. Now the hello's session is kept with the row (relay_tabs.session,
// supabase/relay_session.sql), and once Supabase no longer has it — Sign
// out everywhere, signing out on that device, the account deleted, or, for
// a session orangecheck started, every session ended on orangecheck — the
// tab is closed and handed nothing, its ask for work is told to say hello
// again (401), which only a new sign-in passes, and Claude's calls through
// the address are told what happened and what to do, nothing reaching the
// tab: within the 5 s api/_auth.js holds a session's read (signedOut).
//
// The model, shown beside a call (2026-10-14). A client that shows a
// server's own pages inline (MCP Apps: claude.ai, the Claude apps) is
// handed one, a viewer of the model (api/_viewer.js): resources/list and
// resources/read are answered here, without the tab, and the tools whose
// answer is the model as it now stands name it in their _meta. Such a
// client's calls to those tools ask the tab for the viewer's share of the
// answer — the parts count, the model packed and a picture, in the
// answer's _meta — and no other client's do, so what any other client sees
// is what it saw before.
//
// And the page asks for what it shows itself (2026-10-15), since a host
// need not hand it _meta and most of claude.ai's sessions do not say they
// show pages: through the host, tools/call to the viewer's own tools, which
// a session that shows pages is listed with _meta.ui.visibility ["app"] so
// its model is never given them, or resources/read of brickworks://viewer/…
// from a host that will not call a tool its model was not given. Either
// goes to the session's tab as a call of the viewer's, answered at once.
//
// Needs SUPABASE_URL and SUPABASE_SECRET_KEY on the project, and
// SUPABASE_PUBLISHABLE_KEY for accounts.

import { noted } from "./_noted.js";
import { createHash, randomBytes } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { AuthError, SESSION_HELD_MS, bearer, sessionOf as signInOf, verify } from "./_auth.js";
import { db, dbConfigured } from "./_db.js";
import { tallyCall } from "./_analytics.js";
import { challenge, clientLabel, grantOf, isClaude, originOf, resourceOf } from "./_oauth.js";
import {
  ASK_VIEWS, EXTENSION, VIEWER_ONLY, asRead, asksViews, isViewerOnly, partRead, sessionFor, sessionShows,
  showsApps, viewerAsked, viewerListed, viewerPart, viewerRead, withPartsRoot, withViewer,
} from "./_viewer.js";

const TOKEN = /^[A-Za-z0-9_-]{40,96}$/;
const INSTANCE = /^[A-Za-z0-9_-]{8,40}$/;
// A tab's id (TabSession.SHAPE), and the session id handed to Claude.
const TAB_ID = /^[a-z2-9]{4,12}$/;
const SESSION = /^[A-Za-z0-9_-]{16,128}$/;
// A pick made for a connection rather than a session is a conversation's
// only for so long: a client that sends no session id starts the next
// conversation with the tab used most recently, not yesterday's.
const CONNECTION_PICK_MS = 2 * 60 * 60 * 1000;
// How long a chat that has said nothing still holds the tab it works in:
// another chat is kept out of it unless chosen, and the tab shows it. Ten
// minutes (mcpreach2, APP_UX9): at thirty, each one-turn `claude -p --resume`
// of the MCP walk was a chat of its own still "working in" the tab half an
// hour on, and by y8 every answer began "19 other chats have been working in
// it"; a session spent a call looking at the model for it (t3), and two told
// the person about "25 other chats" that were their own earlier turns.
const HELD_MS = 10 * 60 * 1000;
// A chat's pick, as the tab and the lists read it.
const PICK = "key,channel,picked_at,called_at,did,moved_at";
// How long Claude's request waits for the tab, and how long the tab's ask
// for work waits for Claude. Both well inside the function's 300 s.
// Long, because a large submit_design is checked and built in the tab: three
// Orthanc runs of 2,700-2,900 parts timed out at a shorter limit, and a
// design that times out gets rebuilt coarser to beat the clock.
const ANSWER_WAIT_MS = 240_000;
const WORK_WAIT_MS = 25_000;
// How often each side looks in the queue for what it waits on, when nothing
// in this instance has woken it first (wake, below). Claude's call looks
// soon and then less often, up to POLL_MS: most answers land within a
// second (2026-10-29, relay338: a fixed 350 ms cost a call 175 ms on
// average for nothing). A tab's ask for work looks every ACTIVE_POLL_MS
// while it answered a call in the last ACTIVE_MS (answered_at, once
// relay_cost.sql's columns are there), and every POLL_MS otherwise, so an
// idle tab costs the database what it did.
const POLL_MS = 350;
const FIRST_POLL_MS = 40;
const ACTIVE_POLL_MS = 100;
const ACTIVE_MS = 60_000;
// A page that has said nothing in this long — no request for work, no
// answer and no word that it is alive, which it sends every ten seconds —
// has stopped answering: "quiet", not closed. Its call waits QUIET_WAIT_MS
// for it to speak again, and it keeps its chats. Closed is a page that said
// it has gone (op=close), or one silent for TAB_LOST_MS, which no working
// tab is: a desktop window or a page whose thread was held up by its own
// work, and one whose last word was a minute before. The Charger's 1,118
// part edit was a job; its tab was asked how it went, waited the job's 45 s
// for it, answered, and the session's next call, a second later, beat the
// tab's next ask for work to the relay, found its last word 48 s old, and
// was told the tab had closed with its whole build in it (bigedit,
// 2026-11-06). Its window had no word of its own then; it has now.
const TAB_GONE_MS = 45_000;
const TAB_LOST_MS = 180_000;
const QUIET_WAIT_MS = 30_000;
// How long a call waits for a stopped tab out of view to come back, and
// for any tab to take a call at all, before Claude is told why not.
const HIDDEN_WAIT_MS = 20_000;
const UNTAKEN_MS = 30_000;
const PROTOCOL = "2025-06-18";
// What this server does, said at initialize: the tool list can change
// (below), and it serves the model's viewer, a resource, to a client that
// shows such pages.
const CAPABILITIES = { tools: { listChanged: true }, resources: {}, extensions: { [EXTENSION]: {} } };

const sleep = (ms) => new Promise((done) => setTimeout(done, ms));

// Who is waiting in this instance, and on what: a tab's ask for work on its
// channel ("channel:<hash>"), Claude's call on its row ("row:<id>"). What
// lands here wakes them at once — a call queued for a channel, an answer to
// a row — so one instance serving both sides (the local relay always, a
// warm deployment often) hands each over without waiting out a poll. What
// lands in another instance is found by the next look in the queue, which
// stays the only word on what is there: a wake only ends a wait early.
// A wake while the waiter is busy looking, not napping, is kept for a minute
// (woke): a nap after a look begun before it does not start. A nap says
// whether it was woken (true) or ran its time (false).
const napping = new Map();
const woke = new Map();

function nap(key, ms, looked) {
  if ((woke.get(key) || 0) >= looked) return Promise.resolve(true);
  return new Promise((done) => {
    const sleepers = napping.get(key) || new Set();
    napping.set(key, sleepers);
    const up = (woken) => {
      clearTimeout(timer);
      sleepers.delete(up);
      if (!sleepers.size && napping.get(key) === sleepers) napping.delete(key);
      done(woken);
    };
    const timer = setTimeout(() => up(false), ms);
    sleepers.add(up);
  });
}

function wake(key) {
  const now = Date.now();
  woke.set(key, now);
  for (const [one, at] of woke) if (now - at > 60_000) woke.delete(one);
  for (const up of [...(napping.get(key) || [])]) up(true);
}

function channelOf(token) {
  return createHash("sha256").update(token).digest("hex");
}

// When a tab was last used, from how many seconds ago its page says.
function usedFrom(value) {
  const seconds = Number(value);
  if (value === undefined || value === "" || !Number.isFinite(seconds) || seconds < 0) return null;
  return new Date(Date.now() - Math.min(seconds, 30 * 86400) * 1000).toISOString();
}

// What a tab says its model is called, kept short.
function modelFrom(value) {
  return typeof value === "string" ? value.slice(0, 120) : null;
}

// The Streamable HTTP session Claude was given at initialize, if it sends one.
function sessionOf(request) {
  const said = String(request.headers?.["mcp-session-id"] || "");
  return SESSION.test(said) ? said : null;
}

function rpcError(id, code, message) {
  return { jsonrpc: "2.0", id, error: { code, message } };
}

// Whether Claude takes an event stream for its answer, as the spec asks
// every client to.
function streams(request) {
  return String(request.headers?.accept || "").includes("text/event-stream");
}

// Which tools a tab serves, in short: compared, never shown. The tab's own
// list, before the relay adds its own tools to it (toolsWithTabs).
function listOf(tools) {
  return createHash("sha256").update(JSON.stringify(Array.isArray(tools) ? tools : [])).digest("hex").slice(0, 24);
}

const LIST_CHANGED = { jsonrpc: "2.0", method: "notifications/tools/list_changed" };
const CHANGED_WORDS =
  "Brickworks has been updated since this conversation listed its tools, and its tools have changed. " +
  "List them again to see the new ones. If they do not appear, a new conversation has them; failing " +
  "that, the person disconnects and connects Brickworks on its page in Claude (Customize, Connectors, " +
  "Brickworks), or in Claude Code runs /mcp and Reconnect. Not Disconnect Claude in Brickworks: that " +
  "ends the connection, and they have to connect it and allow it again.";

// Whether this conversation is to be told that its tools have changed: the
// tab it works in serves another list than the one it was last given, and
// it has not been told of that list yet. Remembered on the way, so it is
// told once. [row] is listsOf(key), read beside the call's other reads.
async function listsOf(key) {
  const rows = await db(`relay_lists?key=eq.${encodeURIComponent(key)}&select=listed,told`);
  return (rows && rows[0]) || null;
}

async function toBeTold(key, served, row) {
  if (!row || row.listed === served || row.told === served) return false;
  await db(`relay_lists?key=eq.${encodeURIComponent(key)}`, {
    method: "PATCH", body: { told: served, at: new Date().toISOString() },
  });
  return true;
}

// The list a conversation has just been given (initialize, tools/list).
async function listGiven(key, served) {
  await db("relay_lists", {
    method: "POST",
    body: { key, listed: served, told: served, at: new Date().toISOString() },
    prefer: "resolution=merge-duplicates",
  });
}

// The answer to a request, and, when [changed], the word that the tools
// have changed: ahead of it in an event stream, or in its words.
function answerWith(response, body, changed, stream) {
  if (!changed || !body || body.id === undefined || body.id === null) {
    return response.status(200).json(body);
  }
  if (stream) {
    const event = (message) => `event: message\ndata: ${JSON.stringify(message)}\n\n`;
    response.setHeader("content-type", "text/event-stream");
    return response.status(200).end(event(LIST_CHANGED) + event(body));
  }
  const content = body.result && Array.isArray(body.result.content) ? body.result.content : null;
  if (content) content.push({ type: "text", text: CHANGED_WORDS });
  return response.status(200).json(body);
}

// What Claude is told when the tab is not there to answer. In words, since
// a person reads it through Claude.
function toolTrouble(id, text) {
  return { jsonrpc: "2.0", id, result: { isError: true, content: [{ type: "text", text }] } };
}

// A tab whose assistant is off (Settings, Assistant (AI)) holds its
// connector off and is not open to Claude, so these say how to turn it on:
// a first visit builds by hand.
const NOT_OPEN =
  "The Brickworks tab this connector belongs to is not open, or its " +
  "assistant or its Claude connector is off. Ask the person to turn the " +
  "assistant on — Settings, Assistant, or open brickworks.diy/app?assistant=on — " +
  "sign in, and switch on the connector under \"Or with your Claude plan\", " +
  "on the same browser they set it up in, so the address is the one this " +
  "connector uses. Then try again.";

// The same, for Claude signed in to an account: any of its tabs will do.
const notOpenFor = (origin) =>
  "No Brickworks tab is open with its assistant on for the account this " +
  "connector is signed in to. Ask the person to open Brickworks, signed in " +
  "with the email address they connected Claude with, and turn the assistant " +
  `on — Settings, Assistant, or open ${origin.replace(/^https?:\/\//, "")}/app?assistant=on — ` +
  "Claude finds the tab by itself, on any computer; if its panel says Claude is " +
  "\"switched off in this tab\", they turn on the switch beside \"Or with your Claude plan\". " +
  "Nothing needs disconnecting. Then try again.";

const HIDDEN =
  "The Brickworks tab is open, but this browser has paused it out of view, " +
  "so it cannot build until it is shown again. Ask the person to bring the " +
  "Brickworks tab into view for a moment — it carries on by itself — then " +
  "call again.";

// A tab whose sign-in has ended (smalls6, 2026-11-18): Sign out everywhere
// (/admin's, admin_sign_out), signing out on that device, or the account
// deleted, took the session its connector was switched on with. Nothing
// reaches the tab after, and the tab's own asks for work are told to say
// hello again, which only a new sign-in does. [taken]: the call was in the
// tab as it ended, so it may have been done there; its answer is not
// passed on.
const signedOutWords = (taken = false) => (taken
  ? "The person was signed out of Brickworks while this call was in their tab, which ended this "
    + "connector's link to it: it may have been done there, but its answer is not passed on. "
  : "Nothing was done: the person was signed out of Brickworks (Sign out everywhere, or signing out "
    + "on the device this tab is on), which ended this connector's link to their tab. ")
  + "Ask them to sign in to Brickworks again in that tab and switch the connector on there, under "
  + "\"Or with your Claude plan\"; then call again. Nothing needs changing in Claude, and nothing "
  + "they built is lost: the tab keeps its model.";

// What the tab's ask for work is told then (op=next, 401): it says hello
// again, refused with the old sign-in, and switches off saying to sign in.
const TAB_SIGNED_OUT = "you were signed out of Brickworks, which ended this tab's connector: "
  + "sign in and switch it on again";

// While that sign-in cannot be checked (signedOut is UNSURE): a call is
// refused for now, and an answer that came then is not passed on [taken].
// Never let through (s6review L1).
const unsureWords = (taken = false) => (taken
  ? "The person's tab answered, but Brickworks could not check just then that they are still signed "
    + "in there, so its answer is not passed on: it may have been done in the tab. Call again in a "
    + "minute, and look before doing it again (look_at_model says what the tab holds). "
  : "Nothing was done: Brickworks could not check just now that the person is still signed in, in "
    + "their tab (its database did not answer in time), and nothing goes to a tab without that. "
    + "Call again in a minute. ")
  + "Nothing needs changing in Claude or in the tab.";

// What the tab's ask for work is told then (op=next, 503): it asks again a
// few seconds later (ClaudeConnector), still switched on.
const TAB_UNSURE = "Brickworks could not check this tab's sign-in just now: ask again";

// The words for a call refused, or an answer not passed on, as signedOut
// found the tab's sign-in [out].
const endedWords = (out, taken = false) => (out === UNSURE ? unsureWords(taken) : signedOutWords(taken));

// Whether the sign-in [tab]'s connector was switched on with has ended:
// true once it is gone from Supabase, as api/_auth.js asks of every token
// (sessionOf, read once in SESSION_HELD_MS an instance, and a session found
// gone held so for good), or, for one orangecheck started, ended on
// orangecheck as api/_oc.js judges a read (sessionStanding). False while it
// stands, and for a row with no session (a hello from before
// relay_session.sql: the tab's next ask for work is told to say hello
// again, which writes it). UNSURE while Supabase cannot say: rpc/
// oc_session_of failed, or took longer than SESSION_READ_S, on both of its
// tries (api/_auth.js SESSION_TRIES). That was false
// until s6review, so a call went through unchecked; it is truthy, so
// nothing takes it for standing: a call is refused for now (unsureWords),
// the tab's ask for work is handed nothing and asks again, and nothing is
// closed.
const UNSURE = "unsure";

async function signedOut(tab) {
  if (!tab || !tab.session) return false;
  try {
    const session = await signInOf(tab.session);
    if (session?.exists === false) return true;
    if (session?.exists !== true) return UNSURE;
    if (!session.bound) return false;
    const { sessionStanding } = await import("./_oc.js");
    return (await sessionStanding({ session_id: tab.session, email: "" }, "GET")).status === 401;
  } catch (trouble) {
    console.error(`mcp: a tab's sign-in was not read: ${String(trouble?.message || trouble).slice(0, 120)}`);
    return UNSURE;
  }
}

// [tab] closed once its sign-in has ended, as op=close closes it: listed
// nowhere and handed nothing until a hello signed in again opens it. Only
// while the row is still that sign-in's: a hello since wrote its own.
async function endTab(tab) {
  await db(`relay_tabs?channel=eq.${tab.channel}&session=eq.${tab.session}`, {
    method: "PATCH", body: { open: false },
  });
}

// An account's [tabs], each whose sign-in has ended (signedOut) closed
// (endTab) and set aside before any is chosen (s6review L2): marked
// {open: false, ended: true}, so nothing picks, lists or counts it, as if it
// had closed, and a call goes to a tab of the account still signed in
// rather than being refused for the one picked first. Kept in the list, for
// a call that names it or works in it to be told why. Every tab's session
// is asked at once, and each is read once in SESSION_HELD_MS an instance
// (api/_auth.js sessionOf), so this costs no more than one read a session
// in that time, and the chosen tab's own ask after it none. One that cannot
// be read (UNSURE) is kept as it is: a call it is chosen for is refused for
// now.
async function setAside(tabs) {
  const out = await Promise.all(tabs.map((tab) => signedOut(tab)));
  const ended = tabs.filter((tab, at) => out[at] === true);
  await Promise.all(ended.map((tab) => endTab(tab)));
  return tabs.map((tab, at) => (out[at] === true ? { ...tab, open: false, ended: true } : tab));
}

// A set-aside tab ([tabs], setAside) the words [said] name, for a chat that
// named one; null for none.
const namedEnded = (tabs, said) => named(tabs, said, (tab) => tab.ended === true).tab;

// A tab's row, without its hello: that is the app's whole guidance and
// tool list, read only when it is what is wanted (helloOf). Its session is
// supabase/relay_session.sql's column (2026-11-18, smalls6): the sign-in the
// tab's hello came with, which its connector ends with (signedOut). It is
// applied on the one database every deployment shares, so it is always read
// and written: asking first whether it was there skipped every session check
// on an instance for a minute after one failed ask (s6review L1).
const TAB = "channel,seen_at,instance,visible,open,owner,tab,model,used_at,session";

// supabase/relay_cost.sql's two columns of relay_tabs (2026-10-29,
// relay338), used once they are there and not before:
//   list         which tools the tab's hello serves (listOf), kept beside
//                it when it is written (helloFromTab), so a call need not
//                read a quarter of a megabyte of tools to learn it, the
//                largest single cost of a call; null where another hello
//                has been written since, and then the hello is read. And
//                how this deployment's own build's guidance is found
//                (guidanceOf), with no tool list read.
//   answered_at  when the tab last answered a call (ACTIVE_MS)
// Whether they are there is asked once an instance, and again a minute
// after a no, so a relay deployed before the file is applied goes on as
// it was and takes them up within a minute of it.
const COLUMNS_AGAIN_MS = 60_000;
let columnsAsked = null;

function columns() {
  const asked = columnsAsked;
  if (asked && (asked.yes || Date.now() - asked.at < COLUMNS_AGAIN_MS)) return asked.there;
  const now = { at: Date.now(), yes: false };
  now.there = db("relay_tabs?select=list,answered_at&limit=0").then(() => (now.yes = true), () => false);
  columnsAsked = now;
  return now.there;
}

async function tabColumns() {
  return (await columns()) ? `${TAB},list` : TAB;
}

async function tabOf(channel) {
  const rows = await db(`relay_tabs?channel=eq.${channel}&select=${await tabColumns()}`);
  return rows && rows.length ? rows[0] : null;
}

async function helloOf(channel) {
  const rows = await db(`relay_tabs?channel=eq.${channel}&select=hello`);
  return rows && rows.length ? rows[0].hello : null;
}

// The tools of the app build this deployment serves, as tools/list gives
// them (CommandSocket.served_tools): tools/mcp_tools.json, which mcp_sync
// holds to what the app serves, beside this file in a deployment
// (deploy.sh) and in tools/ in a checkout. Each tool's keys in the order
// the database keeps a hello's (jsonb: shorter first, then by bytes), so
// the list hashes (listOf) as a tab of this build's hello does. Null where
// there is none.
let ownList;

function ownTools() {
  if (ownList !== undefined) return ownList;
  ownList = null;
  for (const where of ["./_mcp_tools.json", "../tools/mcp_tools.json"]) {
    const url = new URL(where, import.meta.url);
    if (!existsSync(url)) continue;
    ownList = JSON.parse(readFileSync(url, "utf8")).map((one) => keptOrder({
      name: one.name || "", title: String((one.annotations || {}).title ?? one.name ?? ""),
      description: one.description || "", inputSchema: one.input_schema || {}, annotations: one.annotations || {},
    }));
    break;
  }
  return ownList;
}

const byKept = (a, b) => a.length - b.length || (a < b ? -1 : a > b ? 1 : 0);

function keptOrder(value) {
  if (Array.isArray(value)) return value.map(keptOrder);
  if (!value || typeof value !== "object") return value;
  return Object.fromEntries(Object.keys(value).sort(byKept).map((key) => [key, keptOrder(value[key])]));
}

// And the guidance that goes with them: the instructions of the latest
// hello of this very list, whoever's tab said it, since the app's guidance
// is the same for everyone. Found by the short hash of the tools kept
// beside each hello (list, above), so one row's instructions are read and
// no tool list: it read the twenty latest hellos' whole tool lists, 4.3 MB
// in 1.7 to 6 s, and found none once twenty newer hellos were other
// builds' (2026-11-10, mcpinit). None until a tab of this build has said
// hello, nor where that column is not there yet. Kept once found; looked
// for again a minute after a miss, and on the next ask after a failure.
//
// Never what a handshake hangs on. A lookup that failed or was slow failed
// initialize itself (502 after 9.2 s on a preview, 2026-11-10), and a
// client whose handshake fails is taken for one that shows no pages. It
// is waited for GUIDANCE_WAIT_MS, three times its read; past that the
// handshake goes without guidance, and a lookup still under way is kept
// for the next ask, not made again.
const GUIDANCE_AGAIN_MS = 60_000;
const GUIDANCE_WAIT_MS = 500;
let ownGuidance = null;
let guidanceLooking = null;

async function guidanceOf(tools) {
  const known = ownGuidance;
  if (known && (known.text !== null || Date.now() - known.at < GUIDANCE_AGAIN_MS)) return known.text || "";
  // One at a time, but none held a minute: an instance can be frozen
  // between requests partway through a read.
  if (!guidanceLooking || Date.now() - guidanceLooking.at > GUIDANCE_AGAIN_MS) {
    const looking = { at: Date.now() };
    looking.done = lookForGuidance(tools).then(
      (text) => { ownGuidance = { at: Date.now(), text }; },
      (trouble) => console.error(`relay guidance: ${String(trouble?.message || trouble).slice(0, 160)}`),
    ).finally(() => { if (guidanceLooking === looking) guidanceLooking = null; });
    guidanceLooking = looking;
  }
  let timer;
  await Promise.race([guidanceLooking.done, new Promise((resolve) => { timer = setTimeout(resolve, GUIDANCE_WAIT_MS); })]);
  clearTimeout(timer);
  return (ownGuidance && ownGuidance.text) || "";
}

// The instructions of the latest hello of [tools], or null for none.
async function lookForGuidance(tools) {
  if (!(await columns())) return null;
  const [said] = await db(`relay_tabs?list=eq.${listOf(tools)}&owner=not.is.null`
    + "&select=instructions:hello->>instructions&order=seen_at.desc&limit=1") || [];
  return said ? String(said.instructions || "") : null;
}

// "closed", "hidden", "quiet" or "ready". Alive is ready, in view or not; a
// page that has stopped is "hidden" when it was last out of view, which is a
// browser that paused it, and "quiet" when it was in view: busy, or stuck,
// and not gone until TAB_LOST_MS. A tab no signed-in page has switched on,
// or whose page said it has gone, is closed whatever it says: it is handed
// no work, so a call waiting for it would wait four minutes for nothing.
function stateOf(tab) {
  if (!tab || !tab.open || !tab.owner) return "closed";
  const silent = Date.now() - Date.parse(tab.seen_at);
  if (silent <= TAB_GONE_MS) return "ready";
  if (!tab.visible) return "hidden";
  return silent <= TAB_LOST_MS ? "quiet" : "closed";
}

// How long [tab] has said nothing, in words: "50 s".
function silence(tab) {
  const s = Math.max(0, Math.round((Date.now() - Date.parse(tab.seen_at || "")) / 1000));
  return s < 90 ? `${s} s` : `${Math.round(s / 60)} min`;
}

// A call for a quiet tab: what it is told, nothing done and the chat still
// in that tab.
function quietSaying(tab) {
  return `Nothing was done: tab ${idOf(tab)}${tab.model ? ` (${modelOf(tab)})` : ""} has not `
    + `answered for ${silence(tab)}. It is still open: the app is busy with something long, or `
    + "its page is held up. Call again in a minute; this chat stays in that tab. If it still does "
    + "not answer, ask the person to look at the tab. Nothing it has built is lost: Brickworks "
    + "keeps each tab's model as it goes, and reloading the tab brings it back.";
}

// Wait, up to QUIET_WAIT_MS, for a quiet [tab] to speak again: the tab as
// it is then.
async function untilHeard(tab) {
  const until = Date.now() + QUIET_WAIT_MS;
  let now = tab;
  while (now && stateOf(now) === "quiet" && Date.now() < until) {
    await sleep(1000);
    now = await tabOf(now.channel);
  }
  return now;
}

// What a tab is called to Claude: the id it registered with, or, for a
// page from before tabs had ids, the start of its channel.
function idOf(tab) {
  return (tab && (tab.tab || String(tab.channel || "").slice(0, 6))) || "?";
}

function modelOf(tab, answered) {
  const said = answered && typeof answered === "string" ? answered : (tab && tab.model) || "";
  return said ? `“${said}”` : "an unnamed model";
}

// When the person last used it, as a number to sort by.
function usedAt(tab) {
  return Date.parse(tab.used_at || "") || Date.parse(tab.seen_at || "") || 0;
}

function ago(when) {
  const s = Math.max(0, Math.round((Date.now() - when) / 1000));
  if (s < 20) return "just now";
  if (s < 90) return `${s} s ago`;
  if (s < 5400) return `${Math.round(s / 60)} min ago`;
  if (s < 129600) return `${Math.round(s / 3600)} h ago`;
  return `${Math.round(s / 86400)} days ago`;
}

// The tab the person used most recently: one answering before one paused.
function lastUsed(tabs) {
  const live = tabs.filter((tab) => stateOf(tab) !== "closed");
  live.sort((a, b) => (stateOf(b) === "ready") - (stateOf(a) === "ready") || usedAt(b) - usedAt(a));
  return live[0] || null;
}

// A chat, to the tab: a short name for its session that says nothing of it.
function chatOf(key) {
  return createHash("sha256").update(String(key)).digest("hex").slice(0, 8);
}

// When a chat last did anything in its tab: its last call, or its choice.
function lastOf(pick) {
  return Math.max(Date.parse(pick.called_at || "") || 0, Date.parse(pick.picked_at || "") || 0);
}

// A chat still working in its tab: not moved off it, and heard from lately.
function holds(pick) {
  return Boolean(pick && pick.channel && !pick.moved_at && Date.now() - lastOf(pick) < HELD_MS);
}

// The chats other than [key] working in [tab], most recent first.
function heldBy(tab, picks, key) {
  return (picks || []).filter((one) => one.channel === tab.channel && one.key !== key && holds(one))
    .sort((a, b) => lastOf(b) - lastOf(a));
}

function minutes(since) {
  const m = Math.max(0, Math.round((Date.now() - since) / 60000));
  return m < 1 ? "under a minute" : m < 90 ? `${m} min` : `${Math.round(m / 60)} h`;
}

// Other chats in a tab, in words: "another chat has been working in it for
// 25 min, last call 1 min ago". How long is the one there longest's, and the
// last call the newest's ([others] most recent first, as heldBy gives them):
// the walk's "19 other chats have been working in it for under a minute"
// gave the newest chat's time for all of them (mcpreach2).
function heldWords(others) {
  if (!others.length) return "";
  const longest = Math.min(...others.map((one) => Date.parse(one.picked_at) || lastOf(one)));
  const who = others.length === 1 ? "another chat has been working in it"
    : `${others.length} other chats have been working in it, the first`;
  return `${who} for ${minutes(longest)}, last call ${ago(lastOf(others[0]))}`;
}

// When this chat began in [tab]: its pick of it, or now for a chat whose
// first call there this is (its pick is made as the call goes, after the
// picks were read). In a tab not its own (target=), when that tab first
// answered it ([heard], which the tab says: brickworks/heard).
function beganIn(tab, picks, key, heard = null) {
  if (homeIn(tab, picks, key)) {
    return Date.parse((picks || []).find((one) => one.key === key).picked_at) || Date.now();
  }
  return Date.parse(heard || "") || Date.now();
}

// Whether [tab] is the chat's own: its pick, not moved off.
function homeIn(tab, picks, key) {
  const own = key ? (picks || []).find((one) => one.key === key) : null;
  return Boolean(own && own.channel === tab.channel && !own.moved_at);
}

// Chats the tab heard from only before this one began, in words. Claude Code
// starts a new session each time a chat is resumed, and sends nothing that
// says it is the same chat (measured again with 2.1.326 by mcpreach2: a new
// Mcp-Session-Id, no conversation id, no DELETE of the old session at exit),
// so to the relay a resumed chat's earlier self is another chat, one that went
// quiet as this one began. The two cannot be told apart here, and a chat that
// was told "19 other chats" of its own earlier turns looked at the model first
// and passed the count on to the person (APP_UX9's walk, t3, y3 and n7). So no
// count, and what the session itself knows decides: whether its conversation
// called Brickworks before. One still calling after this chat began is
// another chat for certain, and is said as such (header).
// The rerun's t3 still looked at the model before its change, as the walk's
// had for "two other chats": so it says too that none has called since this
// chat began, and that any that does will be said.
function quietWords(before) {
  const one = before.length === 1;
  return `Before this chat's first call here, ${one ? "another chat" : "other chats"} called in this tab, `
    + `last heard ${ago(lastOf(before[0]))}; none has called since. Brickworks counts a conversation as a `
    + "new chat each time it connects again (resumed or restarted), so if this conversation called "
    + `Brickworks earlier, ${one ? "that was its own call" : "those were its own calls"}. Should another `
    + "chat call in this tab while this one works, every answer says so.";
}

// The open tabs, one line each, newest use first, with which chat holds each.
// Two tabs each saying "another chat" read as one chat in both, and a new
// chat told the person so (tabwalk, 2026-10-19): a chat works in one tab at
// a time, which is said when more than one tab has a chat in it.
function listing(tabs, current, picks = [], key = null) {
  const live = tabs.filter((tab) => stateOf(tab) !== "closed")
    .sort((a, b) => usedAt(b) - usedAt(a));
  const held = live.filter((tab) => heldBy(tab, picks, key).length).length;
  return live.map((tab) => {
    const where = stateOf(tab) === "hidden"
      ? "paused out of view by the browser"
      : stateOf(tab) === "quiet" ? `busy: not answered for ${silence(tab)}`
        : tab.visible ? "in view" : "out of view";
    const mine = current && tab.channel === current.channel ? " — this chat's" : "";
    const others = heldWords(heldBy(tab, picks, key));
    return `- ${idOf(tab)}: ${modelOf(tab)}, ${where}, used ${ago(usedAt(tab))}${mine}${others ? ` — ${others}` : ""}`;
  }).join("\n") + (held > 1 ? "\nA chat works in one tab at a time, so the chats in these tabs are different chats." : "");
}

// The line every answer starts with: which tab and model it acted on, that
// there are others when there are, and that another chat works in this one:
// one heard from since this chat began, for certain; one heard from only
// before, as quietWords says. "Both" only for two.
export function header(tab, answered, tabs, picks = [], key = null, heard = null) {
  const others = tabs.filter((one) => stateOf(one) !== "closed" && one.channel !== tab.channel).length;
  const shared = heldBy(tab, picks, key);
  const began = beganIn(tab, picks, key, heard);
  const along = shared.filter((one) => lastOf(one) > began);
  const before = shared.filter((one) => lastOf(one) <= began);
  return `Tab ${idOf(tab)}, ${modelOf(tab, answered)}.`
    + (others ? ` ${others} other tab${others === 1 ? " is" : "s are"} open; tabs lists them.` : "")
    + (along.length ? ` Careful: ${heldWords(along)}, on this same model since this chat began; the tab `
      + `shows ${along.length === 1 ? "both chats" : "every chat"} and the person can keep one.`
      : before.length && firstHere(tab, picks, key, heard) ? ` ${quietWords(before)}` : "");
}

// Whether this is the chat's first call in [tab]: no pick of its own there
// as the call was read, or none called since it was made (select_tab to it
// again). The chats heard only before it began are said then, once, as
// quietWords promises that any calling while it works will be (along,
// above). Said on every answer, it was 420 characters on each of one chat's
// seven calls (APP_UX10's walk, t9; mcpreach3). In a tab not its own
// (target=), its pick says nothing of its calls there: the tab says whether
// it answered this chat before ([heard]), and the line was on every call
// without it (m3review L1).
function firstHere(tab, picks, key, heard = null) {
  if (!homeIn(tab, picks, key)) return !(key && Date.parse(heard || ""));
  const own = picks.find((one) => one.key === key);
  if (!own.called_at) return true;
  return (Date.parse(own.called_at) || 0) < (Date.parse(own.picked_at) || 0);
}

function withHeader(answer, tab, tabs, picks = [], key = null, more = "") {
  const result = answer && answer.result;
  if (!result || typeof result !== "object") return answer;
  const meta = result._meta && typeof result._meta === "object" ? result._meta : {};
  const content = Array.isArray(result.content) ? result.content : [];
  // When the tab first answered this chat (src/net/claude_connector.gd), for
  // the header alone: the session is not told it.
  const heard = typeof meta["brickworks/heard"] === "string" ? meta["brickworks/heard"] : null;
  delete meta["brickworks/heard"];
  const said = header(tab, meta["brickworks/model"], tabs, picks, key, heard) + (more ? ` ${more}` : "");
  result.content = [{ type: "text", text: said }, ...content];
  return answer;
}

// A tab named by a person or by Claude: its id, or its model's name ("the
// castle tab", "Castle", "castle"). Exactly one open tab, or every one that
// would do, for Claude to be shown.
function plain(words) {
  return String(words || "").toLowerCase().replace(/[“”"'‘’`]/g, " ")
    .replace(/^\s*the\s+/, "").replace(/\s+tab\s*$/, "").replace(/\s+/g, " ").trim();
}

function named(tabs, said, among = (tab) => stateOf(tab) !== "closed") {
  const live = tabs.filter(among);
  const wanted = plain(said);
  if (!wanted) return { tab: null, matches: [] };
  const byId = live.filter((tab) => idOf(tab) === wanted);
  if (byId.length === 1) return { tab: byId[0], matches: byId };
  const exact = live.filter((tab) => tab.model && plain(tab.model) === wanted);
  if (exact.length) return { tab: exact.length === 1 ? exact[0] : null, matches: exact };
  const part = wanted.length >= 2 ? live.filter((tab) => tab.model && plain(tab.model).includes(wanted)) : [];
  return { tab: part.length === 1 ? part[0] : null, matches: part };
}

// Why a name chose no tab, in words, with the open ones.
function notNamed(said, found, tabs, current, picks, key) {
  const which = found.matches.length > 1
    ? `${found.matches.length} open tabs match “${said}”, so nothing was done. Name one by its id:`
    : `No open tab is called “${said}”, so nothing was done. Open now:`;
  return `${which}\n${listing(found.matches.length > 1 ? found.matches : tabs, current, picks, key)}`;
}

// Tools the relay answers itself, about the tabs; and the argument every
// tool of the app's gains, saying which tab to do it in.
const TARGET = {
  type: "string",
  description: "Which Brickworks tab to do this in: its id (such as k7qd) or its model's name " +
    "(such as castle). With more than one tab open, pass it on every call: it keeps this chat " +
    "in its own tab even when another chat shares this connection.",
};
const RELAY_TOOLS = [
  {
    name: "tabs",
    description: "The Brickworks tabs open for this account, each with its id, its model's " +
      "name, whether it is in view, when the person last used it and whether another chat " +
      "is working in it, and which one this chat's calls go to. Call it when the person has " +
      "more than one tab open, or when an answer names a tab or model you did not expect.",
    inputSchema: { type: "object", properties: {} },
    // As the app's own tools carry theirs (CommandSocket.served_tools and
    // HINTS): neither of these changes any model, or anything but which tab
    // this session uses.
    title: "List the open tabs",
    annotations: { title: "List the open tabs", readOnlyHint: true, openWorldHint: false },
  },
  {
    name: "select_tab",
    description: "Work in this Brickworks tab from now on: its id (such as k7qd) or its " +
      "model's name (such as castle), as tabs lists them. Call it first when the person names " +
      "a tab or a model, or opens the chat with one. To do one call elsewhere, pass target on " +
      "that call instead.",
    inputSchema: {
      type: "object",
      properties: { tab: { type: "string", description: "The tab's id, or its model's name." } },
      required: ["tab"],
    },
    title: "Work in another tab",
    annotations: { title: "Work in another tab", readOnlyHint: true, openWorldHint: false },
  },
];

// [schema] with every array saying what its items are: an array that does
// not is refused by OpenAI's function calling ("array schema missing
// items"), and the app's attach.align is one (a direction word or a
// vector, either). {} is anything, which is what it already meant.
function itemsSaid(schema) {
  if (Array.isArray(schema)) return schema.map(itemsSaid);
  if (!schema || typeof schema !== "object") return schema;
  const out = {};
  for (const [key, value] of Object.entries(schema)) {
    out[key] = key === "properties" && value && typeof value === "object" && !Array.isArray(value)
      ? Object.fromEntries(Object.entries(value).map(([name, one]) => [name, itemsSaid(one)]))
      : ["items", "additionalProperties", "anyOf", "oneOf", "allOf", "not"].includes(key) ? itemsSaid(value) : value;
  }
  if (out.type === "array" && out.items === undefined) out.items = {};
  return out;
}

// What a client other than Claude's is given (ChatGPT, 2026-10-29): the
// same tools, in the JSON Schema OpenAI's function calling takes, and with
// all three of the hints OpenAI asks every tool to state ("set readOnlyHint,
// destructiveHint, and openWorldHint to explicit boolean values"): a tool
// that only looks destroys nothing. Claude is given the list as it always
// was, word for word.
export function portable(tool) {
  const hints = tool.annotations && typeof tool.annotations === "object" ? tool.annotations : {};
  return {
    ...tool,
    inputSchema: itemsSaid(tool.inputSchema),
    annotations: hints.readOnlyHint === true && hints.destructiveHint === undefined
      ? { ...hints, destructiveHint: false } : hints,
  };
}

// [shows]: the session's client shows pages, and is given the viewer's
// own tools too, for its page alone. [claude]: the client is one of
// Claude's, which is given the list exactly as it always was; any other is
// given it portable.
export function toolsWithTabs(tools, shows = false, claude = true) {
  const own = (Array.isArray(tools) ? tools : []).map((tool) => {
    const schema = tool && tool.inputSchema && typeof tool.inputSchema === "object" ? tool.inputSchema : {};
    return withViewer({
      ...tool,
      inputSchema: { type: "object", ...schema, properties: { ...(schema.properties || {}), target: TARGET } },
    });
  });
  const all = [...own, ...RELAY_TOOLS, ...(shows ? VIEWER_ONLY : [])];
  return claude ? all : all.map(portable);
}

// Which tab a session is working in (relay_picks): set by its first call
// and by select_tab; dropped once that tab has closed and it has been told.
async function pickOf(key) {
  if (!key) return null;
  const rows = await db(`relay_picks?key=eq.${encodeURIComponent(key)}&select=${PICK}`);
  const row = rows && rows[0];
  if (!row) return null;
  if (key.startsWith("connection:") && Date.now() - Date.parse(row.picked_at) > CONNECTION_PICK_MS) return null;
  return row;
}

// An account's open tabs, the latest seen first.
async function tabsOf(owner) {
  return await db(`relay_tabs?owner=eq.${owner}&open=is.true&select=${await tabColumns()}`
    + "&order=seen_at.desc&limit=20") || [];
}

// Every chat's pick for an account, for the lists to say which chat holds
// which tab.
async function picksOf(owner) {
  if (!owner) return [];
  return await db(`relay_picks?owner=eq.${owner}&select=${PICK}&order=picked_at.desc&limit=50`) || [];
}

// [key] works in [channel] from now on, and both tabs it touches are told.
async function pick(key, owner, channel, was = null) {
  if (!key) return;
  await db("relay_picks", {
    method: "POST",
    body: { key, owner, channel, picked_at: new Date().toISOString(), moved_at: null },
    prefer: "resolution=merge-duplicates",
  });
  await Promise.all([tellChats(channel), was && was !== channel ? tellChats(was) : null]);
}

async function unpick(key) {
  if (key) await db(`relay_picks?key=eq.${encodeURIComponent(key)}`, { method: "DELETE" });
}

// A chat's call, kept with its pick: when, which tool, and counted, for the
// chat and for its account's day (supabase/console2.sql relay_call_note;
// the owner's console reads them, /admin#connector). Before that file, as
// it was: when and which tool.
async function noteCall(key, name) {
  if (!key || !name) return;
  try {
    await db("rpc/relay_call_note", { method: "POST", body: { p_key: key, p_did: String(name).slice(0, 60) } });
  } catch (trouble) {
    if (!/: 404$/.test(String(trouble?.message || ""))) throw trouble;
    await db(`relay_picks?key=eq.${encodeURIComponent(key)}`, {
      method: "PATCH", body: { called_at: new Date().toISOString(), did: String(name).slice(0, 60) },
    });
  }
}

// The chats working in a tab, as the tab is shown them: a short name each,
// since when, its last call and what that was. None of a session's own id.
async function chatsIn(channel) {
  // The newest twenty, oldest first: the oldest twenty were read before
  // (picked_at.asc), and once a tab had had twenty chats, every one resumed
  // turn of the walk's adding one, the tab was shown only chats long gone.
  const rows = (await db(`relay_picks?channel=eq.${channel}&select=${PICK}&order=picked_at.desc&limit=20`) || [])
    .reverse();
  return rows.filter(holds).map((one) => ({
    chat: chatOf(one.key), since: one.picked_at, last: new Date(lastOf(one)).toISOString(),
    did: one.called_at ? one.did || "" : "",
  }));
}

// Tells the tab which chats work in it now: a notification, which it shows.
async function tellChats(channel) {
  if (!channel) return;
  await db("relay", {
    method: "POST",
    body: { channel, request: { jsonrpc: "2.0", method: "brickworks/chats", params: { chats: await chatsIn(channel) } } },
  });
  wake(`channel:${channel}`);
}

// Where Claude's requests go. Two ways in:
//
//   one tab     an address with a token in it (?t=), made by one tab:
//               that tab, and no other — the way since 2026-10-09, kept
//               for everyone who added such an address
//   an account  Claude signed in with OAuth (api/oauth.js), at the one
//               address everybody adds: the account's tabs, on any device,
//               chosen between as the head of this file says
//
// Each says which tabs there are, what to answer the handshake and the
// tool list with, what to tell Claude when there is no tab, and what the
// list of tools each conversation was given is kept by (listKey): its
// session, or, for a client that sends none, its connection or address.
function oneTab(channel, session) {
  const listKey = session ? `session:${session}` : `address:${channel}`;
  let read = null;
  return {
    shows: sessionShows(session),
    // A tab's own address is pasted into Claude: its list as it always was.
    // Who has the address is not known, so the tab is told no name.
    claude: true,
    who: "",
    tabs: async () => {
      read = await tabOf(channel);
      return read ? [read] : [];
    },
    // Whether the sign-in of the tab a call is for has ended (signedOut).
    // An address has its one tab, so it says why it no longer reaches it
    // whatever state the tab is in, closed or not.
    ended: (tab) => signedOut(tab || read),
    pick: async () => null,
    lists: () => listsOf(listKey),
    hello: async (tab) => (tab ? await helloOf(tab.channel) : await helloOf(channel)),
    notOpen: NOT_OPEN,
    key: null,
    listKey,
    owner: null,
    picks: async () => [],
    used: async () => {},
  };
}

// [early]: what readsAhead began for this call, each taken once; a later
// ask reads again.
function accountTabs(grant, origin, session, early = null) {
  const key = session ? `session:${session}` : `connection:${grant.id}`;
  const ahead = (name) => {
    const begun = early && early[name];
    if (begun) early[name] = null;
    return begun;
  };
  const label = clientLabel(grant);
  return {
    shows: sessionShows(session),
    // Which app signed in (api/oauth.js): Claude's are given the tool list
    // as they always were, any other (ChatGPT) the portable one.
    claude: isClaude(label),
    // What the tab calls whoever is calling: the same label.
    who: label,
    // Each ended is set aside before one is chosen (setAside); the tab
    // chosen is asked after again as a call waits, as an address's is.
    tabs: async () => setAside(await (ahead("tabs") || tabsOf(grant.owner))),
    ended: (tab) => (tab && tab.ended ? true : signedOut(tab)),
    pick: () => ahead("pick") || pickOf(key),
    lists: () => ahead("lists") || listsOf(key),
    // The handshake and the tool list: the tab's own once it has said
    // hello. Before that — no tab open, or one yet to say hello — those of
    // the app build this deployment serves, which are the tools the
    // person's tab will have, so Claude can add the connector before the
    // person has opened Brickworks at all. Never another tab's: the fullest
    // anyone had sent was once a test build's, with a tool no person's app
    // has (2026-10-29), and an account's own last tab may be an older build.
    async hello(tab) {
      const its = tab ? await helloOf(tab.channel) : null;
      if (its) return its;
      const tools = ownTools();
      return tools ? { instructions: await guidanceOf(tools), tools } : null;
    },
    notOpen: notOpenFor(origin),
    // This conversation's pick when Claude sends the session id it was
    // given, and the connection's when it sends none.
    key,
    listKey: key,
    owner: grant.owner,
    picks: () => ahead("picks") || picksOf(grant.owner),
    // What the account panel shows of the connection: when Claude last
    // used it, what it called itself, and the tab it builds in.
    async used(message, tab) {
      const change = {};
      if (!grant.used_at || Date.now() - Date.parse(grant.used_at) > 60_000) {
        change.used_at = new Date().toISOString();
      }
      const info = message.method === "initialize" ? message.params?.clientInfo : null;
      if (info && typeof info === "object") {
        const said = {
          name: String(info.name || "").slice(0, 80),
          version: String(info.version || "").slice(0, 40),
        };
        if (JSON.stringify(said) !== JSON.stringify(grant.client_info || {})) change.client_info = said;
      }
      if (tab && message.method === "tools/call" && tab.channel !== grant.channel) {
        change.channel = tab.channel;
      }
      if (Object.keys(change).length) {
        Object.assign(grant, change);
        await db(`oauth_grants?id=eq.${grant.id}`, { method: "PATCH", body: change });
      }
    },
  };
}

// Lets the tab show that Claude has reached it, for the requests answered
// here without it. A notification: the tab answers nothing.
async function tellTab(channel, asked) {
  await db("relay", {
    method: "POST",
    body: { channel, request: { jsonrpc: "2.0", method: "brickworks/claude_here", params: { asked } } },
  });
  wake(`channel:${channel}`);
}

// A call's _meta as the tab is to read it: what the client sent, but none
// of the keys the relay tells the tab things by ("brickworks/…"), which a
// client could otherwise write itself (its name in the history, another
// chat's undo); and who is calling, from the connection, where that is
// known.
export function callerMeta(params, who) {
  const sent = params && params._meta && typeof params._meta === "object" && !Array.isArray(params._meta)
    ? params._meta : {};
  const meta = Object.fromEntries(Object.entries(sent).filter(([key]) => !key.startsWith("brickworks/")));
  if (who) meta["brickworks/who"] = who;
  return meta;
}

function text(id, words, isError = false) {
  return { jsonrpc: "2.0", id, result: { isError, content: [{ type: "text", text: words }] } };
}

// The relay's own tools: the list of tabs, and choosing one. [used] is the
// connection's use being kept (where.used), read beside.
async function relayTool(where, message, response, used) {
  const id = message.id;
  const name = message.params?.name;
  const [tabs, picks, picked] = await Promise.all([where.tabs(), where.picks(), where.pick(), used]);
  // An address whose tab's sign-in has ended, or cannot be checked, lists
  // nothing; so does an account whose every tab's has ended (setAside).
  const out = await where.ended(null);
  if (out) return response.status(200).json(text(id, endedWords(out), true));
  const live = tabs.filter((tab) => stateOf(tab) !== "closed");
  const mine = picked && !picked.moved_at ? live.find((tab) => tab.channel === picked.channel) : null;
  if (!live.length) {
    return response.status(200).json(text(id, tabs.some((tab) => tab.ended) ? signedOutWords() : where.notOpen, true));
  }
  if (name === "tabs") {
    const count = live.length === 1 ? "One Brickworks tab is open" : `${live.length} Brickworks tabs are open`;
    const moved = picked && picked.moved_at ? live.find((tab) => tab.channel === picked.channel) : null;
    const goes = mine ? `This chat's calls go to ${idOf(mine)}.`
      : moved ? `The person moved this chat off ${idOf(moved)} to keep another chat there; `
        + "ask them which tab to work in, then call select_tab."
      : live.length === 1 || !where.key ? `This chat's calls go to ${idOf(live[0])}, the only one open.`
      : "This chat has not chosen a tab: its first change waits for one. Ask the person which, "
        + "unless they have said, and call select_tab with its id or its model's name.";
    return response.status(200).json(text(id, `${count}:\n${listing(tabs, mine, picks, where.key)}\n${goes}`
      + (live.length > 1 && mine
        ? " Pass target on a call to do it in another tab, or call select_tab to move this chat there."
        : "")));
  }
  const wanted = String(message.params?.arguments?.tab || "").trim();
  const found = named(tabs, wanted);
  const chosen = found.tab;
  if (!chosen && !found.matches.length && namedEnded(tabs, wanted)) {
    return response.status(200).json(text(id, signedOutWords(), true));
  }
  if (!chosen) {
    return response.status(200).json(text(id, notNamed(wanted, found, tabs, mine, picks, where.key), true));
  }
  if (!where.key) {
    return response.status(200).json(text(id, `This connector's address reaches one tab, `
      + `${idOf(chosen)} (${modelOf(chosen)}), and its calls go there already.`));
  }
  await pick(where.key, where.owner, chosen.channel, picked ? picked.channel : null);
  const resumed = picked ? "" : resumedWords(picks, where.key);
  return response.status(200).json(text(id, `${header(chosen, null, tabs, picks, where.key)} This chat's calls `
    + `go to tab ${idOf(chosen)} now, on ${modelOf(chosen)}.`
    + (live.length > 1 ? ` ${SAY_TARGET(chosen)}` : "") + (resumed ? ` ${resumed}` : "")));
}

// Claude's apps can share one connection between chats (one Mcp-Session-Id
// for two conversations is reported of claude.ai, claudeissues.com/issue/
// 41836, 2026), and nothing then tells the two apart here. A chat that names
// its tab on every call stays in it whatever another chat chooses.
const SAY_TARGET = (tab) => `While more than one tab is open, pass target: "${idOf(tab)}" on every `
  + "call in this chat too, so it stays here even if another chat shares this connection.";

// What a closed tab leaves, said with it: the Charger's session, told only
// that its tab had closed, ended "I didn't save the model before the tab
// went away" (bigedit, 2026-11-06). The model was in the tab's autosave
// (ModelStore, 2.5 s after each change), which the tab, or the app or site
// opened again in its place (TabSession), reopens.
const KEPT_WORDS = "What it built is not lost: Brickworks keeps each tab's model as it goes, "
  + "a few seconds after each change, and when the person opens it again (reloads the tab, or "
  + "opens the site or the app anew) that model comes back. A change made in the moments before "
  + "it closed may need making again: look_at_model there says what came back. ";

// A session's tab has closed: said once, with nothing done, and the
// session let go of it, so its next call without a choice is treated as a
// new chat's: in the one tab left, or, with several, after it chooses.
async function closedSaying(where, tab, tabs, taken = false) {
  await unpick(where.key);
  const live = tabs.filter((one) => one.channel !== tab.channel && stateOf(one) !== "closed");
  return `The tab this chat was working in, ${idOf(tab)}${tab.model ? ` (${modelOf(tab)})` : ""}, `
    + (taken ? "closed before it answered, so whether it was done is not known. "
      : "has closed, so nothing was done. ")
    + KEPT_WORDS
    + (live.length > 1
      ? `Open now:\n${listing(live, null, await where.picks(), where.key)}\nAsk the person which tab to `
        + "work in, then call select_tab with its id or its model's name, or pass target."
      : live.length === 1
        ? `One tab is open: ${idOf(live[0])} (${modelOf(live[0])}); a call goes there unless you choose.`
        : where.notOpen);
}

// A resumed chat is a new one to the relay ("Two chats, two tabs"), told so
// on its first choice: said where the account has another chat's pick,
// since a resumed chat's earlier self always leaves one.
const RESUMED = "If this chat was resumed from an earlier one, Brickworks counts it as a new chat: "
  + "it chooses its tab again, and it cannot undo what it did before the resume (the person can, "
  + "with Undo in the tab).";

function resumedWords(picks, key) {
  return key && (picks || []).some((one) => one.key !== key) ? RESUMED : "";
}

// A new chat with several tabs open and none chosen: nothing done, and how
// to choose. The person may have said; else Claude asks.
function chooseFirst(tabs, picks, key) {
  const live = tabs.filter((tab) => stateOf(tab) !== "closed");
  const resumed = resumedWords(picks, key);
  return `Nothing was done: ${live.length} Brickworks tabs are open and this chat has not chosen one. `
    + `Open now:\n${listing(tabs, null, picks, key)}\n`
    + "If the person named a tab or a model, call select_tab with its id or its model's name "
    + "(such as select_tab \"castle\"), or pass target on this call; otherwise ask them which tab "
    + "this chat is for. Then make this call again." + (resumed ? ` ${resumed}` : "");
}

// The person kept another chat in the tab this one worked in.
function movedOff(tab, tabs, picks, key) {
  return `The person moved this chat off tab ${idOf(tab)} (${modelOf(tab)}) to keep another chat `
    + "working there, so nothing was done. Open now:\n"
    + `${listing(tabs, null, picks, key)}\nAsk the person which tab this chat should work in `
    + "(they can open a new one for it), then call select_tab with its id or its model's name.";
}

// Whether a tool only looks: the tab says so in its list (readOnlyHint).
function looksOnly(hello, name) {
  if (isViewerOnly(name)) return true;
  const tools = hello && Array.isArray(hello.tools) ? hello.tools : [];
  const tool = tools.find((one) => one && one.name === name);
  return Boolean(tool && tool.annotations && tool.annotations.readOnlyHint === true);
}

// Claude's call put in the queue for [channel], and the tab woken if it
// waits in this instance. [beside] are writes that only keep count of the
// call (its chat's last call, the connection's last use), made alongside it
// rather than ahead of it; should one fail, the call is taken back out and
// the failure is the answer, as when they went first and it never went in.
async function enqueue(channel, message, beside) {
  const [put, ...kept] = await Promise.allSettled([
    db("relay", { method: "POST", body: { channel, request: message }, prefer: "return=representation" }),
    ...beside,
  ]);
  const failed = kept.find((one) => one.status === "rejected");
  if (put.status === "fulfilled" && failed) {
    await db(`relay?id=eq.${put.value[0].id}`, { method: "DELETE" }).catch(() => {});
  }
  if (put.status === "rejected") throw put.reason;
  if (failed) throw failed.reason;
  wake(`channel:${channel}`);
  return put.value[0];
}

// Claude's side: put the request in the queue and wait for the tab.
async function fromClaude(where, message, response, sessionToGive = null, stream = false) {
  if (Array.isArray(message)) {
    return response.status(200).json(rpcError(null, -32600, "batches are not supported"));
  }
  if (!message || typeof message !== "object" || message.jsonrpc !== "2.0") {
    return response.status(400).json(rpcError(null, -32600, "not a JSON-RPC request"));
  }
  // A notification wants no answer, and the tab needs none of them.
  if (message.id === undefined || message.id === null) {
    return response.status(202).end();
  }
  const id = message.id;
  const began = Date.now();
  // Claude Code's first request, before initialize: server/discover, of a
  // newer protocol (2026-07-28) whose sessions have no initialize, and so no
  // session id to keep a chat in its tab by. This speaks the older one, so
  // the method is not found, said here without waking the tab, and Claude
  // goes on to initialize (measured with Claude Code 2.1.303). It was put to
  // the tab like a call, a round trip for every chat that connected.
  if (message.method === "server/discover") {
    return response.status(200).json(rpcError(id, -32601, "Method not found"));
  }
  // A host reading what the viewer would otherwise call for: that call,
  // made in the session's tab and answered as a read.
  let readFor = "";
  if (message.method === "resources/read") {
    const asked = viewerAsked(message.params?.uri);
    if (asked) {
      readFor = String(message.params.uri);
      message = { ...message, method: "tools/call", params: { name: asked.name, arguments: asked.arguments } };
    }
  }
  const calling = message.method === "tools/call";
  const name = calling ? String(message.params?.name || "") : "";
  // The card's own call: no header, and never the one that hears the tools
  // have changed, which is Claude's to hear.
  const viewerCall = calling && isViewerOnly(name);
  // Counted for /admin › Analytics (api/_analytics.js): each tool call, its
  // name, whether it went (null: not told) and how long it took; awaited
  // before the handler ends, so the count is never cut off with it.
  const counted = (ok) => (calling && !viewerCall ? tallyCall(where.owner, name, ok, Date.now() - began, where.host) : null);
  // The model's viewer, served here: the tab need not be open to read it.
  if (["resources/list", "resources/read", "resources/templates/list"].includes(message.method)) {
    await where.used(message, null);
    if (message.method === "resources/list") {
      return response.status(200).json({ jsonrpc: "2.0", id, result: { resources: [viewerListed()] } });
    }
    if (message.method === "resources/templates/list") {
      return response.status(200).json({ jsonrpc: "2.0", id, result: { resourceTemplates: [] } });
    }
    const uri = String(message.params?.uri || "");
    const part = viewerPart(uri);
    if (part) {
      const geometry = await partRead(part, uri);
      return response.status(200).json(geometry ? { jsonrpc: "2.0", id, result: geometry }
        : rpcError(id, -32002, `no part geometry ${part}`));
    }
    const read = viewerRead(uri);
    return response.status(200).json(read ? { jsonrpc: "2.0", id, result: read }
      : rpcError(id, -32002, `no resource ${uri.slice(0, 200)}`));
  }
  if (calling && RELAY_TOOLS.some((tool) => tool.name === name)) {
    // Whether it went, from what it answered (inreview L6).
    let said = null;
    const heard = { status: (code) => ({ json: (body) => {
      said = body;
      return response.status(code).json(body);
    } }) };
    const answered = await relayTool(where, message, heard, where.used(message, null));
    await counted(said ? !said.error && said.result?.isError !== true : null);
    return answered;
  }
  // What the call is placed by, read at once rather than one after another
  // (2026-10-29, relay338: each a round trip to the database): the tabs,
  // this chat's pick and every chat's, and the tools it was last given.
  const telling = Boolean(where.listKey) && (calling || stream) && !viewerCall
    && !["initialize", "tools/list"].includes(message.method);
  const [tabs, picked, allPicks, lists] = await Promise.all([
    where.tabs(), where.pick(), calling ? where.picks() : [], telling ? where.lists() : null,
  ]);
  const live = tabs.filter((one) => stateOf(one) !== "closed");

  // Which tab: the one named on this call, else the one this chat works
  // in, else — for a chat that has chosen none — the only one open, or,
  // with several, none until it chooses (a look goes ahead in the most
  // recent tab no other chat holds). See "Two chats, two tabs" above.
  let tab = null;
  let picks = [];
  // Said after the header: where a look went before this chat chose.
  let note = "";
  // The tab this chat works in, once this call is placed.
  let home = null;
  // The chat's last call being kept (noteCall), alongside the rest.
  let noted = null;
  if (calling) {
    const given = message.params?.arguments;
    const args = given && typeof given === "object" && !Array.isArray(given) ? { ...given } : {};
    const target = typeof args.target === "string" ? args.target.trim() : "";
    delete args.target;
    message = { ...message,
      params: { ...message.params, arguments: args, _meta: callerMeta(message.params, where.who) } };
    // A client that shows the viewer: the tab adds what it shows, to the
    // answer of a call that became a job too once it has ended (job).
    if (asksViews(name) && (where.shows || showsApps(message))) {
      const meta = message.params._meta && typeof message.params._meta === "object" ? message.params._meta : {};
      message.params._meta = { ...meta, [ASK_VIEWS]: true };
    }
    picks = allPicks;
    home = picked && !picked.moved_at ? picked : null;
    const refuse = async (words) => {
      await where.used(message, null);
      const tally = counted(false);
      const sent = response.status(200).json(text(id, words, true));
      await tally;
      return sent;
    };
    if (target) {
      const found = named(tabs, target);
      // One named whose sign-in has ended (setAside) is told so below, not
      // that no tab is called that.
      tab = found.tab || (found.matches.length ? null : namedEnded(tabs, target));
      if (!tab) {
        return await refuse(live.length ? notNamed(target, found, tabs, null, picks, where.key) : where.notOpen);
      }
      // Named, by a chat that had not chosen or was moved off: its tab now.
      if (where.key && !viewerCall && !home && !tab.ended) {
        await pick(where.key, where.owner, tab.channel, picked ? picked.channel : null);
        home = { key: where.key, channel: tab.channel, picked_at: new Date().toISOString() };
        if (!picked) note = resumedWords(picks, where.key);
      }
    } else if (home) {
      tab = tabs.find((one) => one.channel === home.channel) || await tabOf(home.channel);
      // Its sign-in ended (setAside): told so below, not that it closed.
      if (!tab || (stateOf(tab) === "closed" && !tab.ended)) {
        return await refuse(await closedSaying(where, tab || { channel: home.channel }, tabs));
      }
    } else if (picked && picked.moved_at && !viewerCall) {
      const was = tabs.find((one) => one.channel === picked.channel) || { channel: picked.channel };
      return await refuse(movedOff(was, tabs, picks, where.key));
    } else if (!where.key || live.length <= 1) {
      // With none open but one whose sign-in has ended (setAside): told
      // that, as when it was the one picked.
      tab = lastUsed(tabs) || tabs.find((one) => one.ended) || null;
      if (tab && where.key && !viewerCall && !tab.ended) {
        await pick(where.key, where.owner, tab.channel, picked ? picked.channel : null);
        home = { key: where.key, channel: tab.channel, picked_at: new Date().toISOString() };
        if (!picked) note = resumedWords(picks, where.key);
      }
    } else if (viewerCall || looksOnly(await where.hello(lastUsed(tabs)), name)) {
      const free = live.filter((one) => !heldBy(one, picks, where.key).length);
      tab = lastUsed(free.length ? free : live);
      note = `This chat has not chosen a tab, so this look was made in ${idOf(tab)}, the tab used most `
        + `recently${free.length ? " that no other chat is working in" : ""}. Before changing anything, `
        + "call select_tab with a tab's id or its model's name.";
    } else {
      return await refuse(chooseFirst(tabs, picks, where.key));
    }
    // The tab is told which chat this is, in the chat's own tab or one it
    // named, and the chat's pick keeps its last call in its own.
    const own = Boolean(home && tab && home.channel === tab.channel);
    if (where.key && !viewerCall && tab && (own || target)) {
      const meta = message.params._meta && typeof message.params._meta === "object" ? message.params._meta : {};
      message.params._meta = { ...meta,
        "brickworks/chat": { chat: chatOf(where.key), since: own ? home.picked_at : new Date().toISOString() } };
      if (own) {
        noted = noteCall(where.key, name);
        // Awaited before any answer; caught here so a failure is that
        // answer's, not the process's.
        noted.catch(() => {});
      }
    }
  } else {
    // The handshake and the list from the tab this session works in, so the
    // tools it is given are the ones its calls reach.
    tab = (picked && live.find((one) => one.channel === picked.channel)) || lastUsed(tabs);
  }
  // The sign-in the tab switched its connector on with has ended (signedOut):
  // nothing reaches it, and the tab is closed. The handshake and the tool
  // list are still answered from its hello, so the connector stays listed in
  // Claude, but the tab is not told of them.
  // While it cannot be checked (UNSURE), the same, but nothing is closed.
  const out = await where.ended(tab);
  if (out) {
    if (tab && tab.open && out !== UNSURE) await endTab(tab);
    tab = tab && { ...tab, open: false };
    if (!["initialize", "tools/list", "ping"].includes(message.method)) {
      if (noted) await noted.catch(() => {});
      await where.used(message, null);
      return response.status(200).json(calling ? text(id, endedWords(out), true)
        : rpcError(id, -32000, endedWords(out)));
    }
  }
  // A call needs only which tools its tab serves, which the tab's row says
  // once relay_cost.sql's columns are there (list); the handshake and the
  // tool list need the whole hello.
  const hello = calling && tab && tab.list ? null : await where.hello(tab);

  // Which tools this conversation was given, and whether it is to be told
  // they have changed: on any answer that can carry the word, which for a
  // client taking JSON alone is a call's.
  const served = hello ? listOf(hello.tools) : calling && tab && tab.list ? tab.list : "";
  let changed = false;
  if (served && where.listKey) {
    if (["initialize", "tools/list"].includes(message.method)) {
      await listGiven(where.listKey, served);
    } else if ((calling || stream) && !viewerCall) {
      changed = await toBeTold(where.listKey, served, lists);
    }
  }
  const send = async (answer) => {
    await noted;
    const tally = counted(!answer?.error && answer?.result?.isError !== true);
    const rooted = withPartsRoot(answer);
    const sent = answerWith(response, readFor ? asRead(rooted, readFor) : rooted, changed, stream);
    await tally;
    return sent;
  };

  // The handshake and the tool list, from what the tab sent when it
  // switched on: answered whether or not the tab is awake to answer.
  if (hello && ["initialize", "tools/list", "ping"].includes(message.method)) {
    await Promise.all([where.used(message, null), tab && tab.open ? tellTab(tab.channel, message.method) : null]);
    if (message.method === "ping") {
      return send({ jsonrpc: "2.0", id, result: {} });
    }
    if (message.method === "tools/list") {
      return send({ jsonrpc: "2.0", id, result: { tools: toolsWithTabs(hello.tools, where.shows, where.claude) } });
    }
    if (sessionToGive) response.setHeader("mcp-session-id", sessionToGive);
    return send({
      jsonrpc: "2.0", id,
      result: {
        protocolVersion: message.params?.protocolVersion || PROTOCOL,
        capabilities: CAPABILITIES,
        serverInfo: { name: "brickworks", version: "1" },
        instructions: hello.instructions || "",
      },
    });
  }

  let state = stateOf(tab);
  if (state === "hidden" && calling) {
    // Often only a moment: they have gone to look at the tab.
    const until = Date.now() + HIDDEN_WAIT_MS;
    while (state === "hidden" && Date.now() < until) {
      await sleep(1000);
      tab = await tabOf(tab.channel);
      state = stateOf(tab);
    }
    if (state === "hidden") {
      return send(toolTrouble(id, `${header(tab, null, tabs)} ${HIDDEN}`));
    }
  }
  if (state === "quiet" && calling) {
    // Busy, as a rule: its own work held the page up. Waited for as a
    // paused tab is, and if it stays quiet the chat is told so and keeps it.
    tab = (await untilHeard(tab)) || tab;
    state = stateOf(tab);
    if (state === "quiet") {
      await where.used(message, null);
      return send(toolTrouble(id, quietSaying(tab)));
    }
    if (state === "closed" && home && home.channel === tab.channel) {
      await where.used(message, null);
      return send(text(id, await closedSaying(where, tab, tabs), true));
    }
  }
  if (state !== "ready") {
    await where.used(message, null);
    // Enough to be added as a connector with the tab closed; nothing that
    // pretends the tab is there.
    if (message.method === "initialize") {
      if (sessionToGive) response.setHeader("mcp-session-id", sessionToGive);
      return send({
        jsonrpc: "2.0", id,
        result: {
          protocolVersion: message.params?.protocolVersion || PROTOCOL,
          capabilities: CAPABILITIES,
          serverInfo: { name: "brickworks", version: "1" },
          instructions: where.notOpen,
        },
      });
    }
    if (message.method === "ping") {
      return send({ jsonrpc: "2.0", id, result: {} });
    }
    if (calling) {
      return send(toolTrouble(id, where.notOpen));
    }
    return send(rpcError(id, -32000, where.notOpen));
  }
  const channel = tab.channel;
  const row = await enqueue(channel, message, [noted, where.used(message, tab)]);
  const asked = Date.now();
  const until = asked + ANSWER_WAIT_MS;
  let checked = asked;
  let pause = FIRST_POLL_MS;
  let looked = asked;
  while (Date.now() < until) {
    await nap(`row:${row.id}`, pause, looked);
    pause = Math.min(POLL_MS, Math.round(pause * 1.5));
    looked = Date.now();
    // The answer, if it has come, taken out of the queue in the same step.
    const [answered] = await db(`relay?id=eq.${row.id}&response=not.is.null&select=response`, {
      method: "DELETE", prefer: "return=representation",
    });
    if (answered) {
      // Not passed on once the tab's sign-in has ended, however late in
      // the call that was, nor while it cannot be checked.
      const out = await where.ended(tab);
      if (out) {
        return send(calling ? text(id, endedWords(out, true), true) : rpcError(id, -32000, endedWords(out, true)));
      }
      return send(calling && !viewerCall
        ? withHeader(answered.response, tab, tabs, picks, where.key, note) : answered.response);
    }
    // The page has said it is closing, or, not taken at all, has stopped
    // since, or its sign-in has ended: say so now rather than at the end of
    // four minutes.
    if (Date.now() - checked <= 5_000) continue;
    checked = Date.now();
    const [[done], row_, ended] = await Promise.all([db(`relay?id=eq.${row.id}&select=taken_at`), tabOf(channel),
      where.ended(tab)]);
    if (ended === true) {
      await db(`relay?id=eq.${row.id}`, { method: "DELETE" });
      const taken = Boolean(done && done.taken_at);
      return send(calling ? text(id, signedOutWords(taken), true) : rpcError(id, -32000, signedOutWords(taken)));
    }
    // While it cannot be checked, a call the tab has not taken is taken
    // back, if it still has not been, and refused for now; one it has is
    // waited for, and its answer is not passed on until it can be.
    if (ended && !(done && done.taken_at)) {
      const [back] = await db(`relay?id=eq.${row.id}&taken_at=is.null`, {
        method: "DELETE", prefer: "return=representation",
      }) || [];
      if (back) return send(calling ? text(id, unsureWords(), true) : rpcError(id, -32000, unsureWords()));
    }
    if (done) {
      const now = stateOf(row_);
      const shut = row_ && row_.open === false;
      if (shut || (now !== "ready" && !done.taken_at && Date.now() - asked > UNTAKEN_MS)) {
        await db(`relay?id=eq.${row.id}`, { method: "DELETE" });
        if (calling && now === "closed") {
          return send(text(id,
            await closedSaying(where, row_ || tab, tabs, Boolean(done.taken_at)), true));
        }
        if (now === "quiet") {
          return send(calling ? toolTrouble(id, quietSaying(row_)) : rpcError(id, -32000, quietSaying(row_)));
        }
        const why = now === "hidden" ? HIDDEN : where.notOpen;
        return send(calling
          ? toolTrouble(id, `${header(tab, null, tabs)} ${why}`) : rpcError(id, -32000, why));
      }
    }
  }
  // Gone, so that a tab waking later does not do what Claude has stopped
  // waiting for and may be about to ask for again.
  await db(`relay?id=eq.${row.id}`, { method: "DELETE" });
  return send(calling
    ? toolTrouble(id, `${header(tab, null, tabs)} The Brickworks tab did not answer in time. If it is ` +
        "out of view, ask the person to bring it into view; then try again.")
    : rpcError(id, -32000, "the Brickworks tab did not answer in time"));
}

// Whose each token is, as this instance last found it: its connection and
// that connection's account, by the token's SHA-256. A token stays one
// connection's and a connection one account's, so what is kept here is
// never wrong, only unused once the token stops passing grantOf, which
// every request still asks first. It lets a tool call's reads of the
// account go out beside that check rather than after it (readsAhead);
// none is used unless the check passes and names the same connection.
// Kept ten minutes from when it was last confirmed.
const OWNER_MS = 10 * 60 * 1000;
const owners = new Map();

function ownerOf(token) {
  const hash = createHash("sha256").update(token).digest("hex");
  const kept = owners.get(hash);
  if (kept && Date.now() - kept.at > OWNER_MS) owners.delete(hash);
  return { hash, ...(owners.get(hash) || {}) };
}

function knowOwner(hash, grant) {
  const now = Date.now();
  owners.set(hash, { owner: grant.owner, id: grant.id, at: now });
  if (owners.size > 1000) for (const [one, kept] of owners) if (now - kept.at > OWNER_MS) owners.delete(one);
}

// The reads a tool call is placed by (fromClaude), begun for the account
// [known] says, while grantOf checks the token. Only for a tool call: the
// rest read little.
function readsAhead(known, session, request) {
  const message = request.body;
  if (!known || !known.owner || request.method !== "POST" || !message || message.method !== "tools/call") {
    return null;
  }
  const key = session ? `session:${session}` : `connection:${known.id}`;
  const quiet = (promise) => {
    promise.catch(() => {});
    return promise;
  };
  return {
    owner: known.owner, id: known.id,
    tabs: quiet(tabsOf(known.owner)), picks: quiet(picksOf(known.owner)),
    pick: quiet(pickOf(key)), lists: quiet(listsOf(key)),
  };
}

// Claude signed in with OAuth, at the address with no token in it. With
// no token, or one that does not do, the answer is a 401 naming where to
// sign in (the protected resource metadata), which is what starts Claude's
// sign-in; with one, the call goes to the account's tab.
async function forAccount(request, response) {
  const origin = originOf(request);
  // Browser-based MCP clients read the challenge across origins.
  response.setHeader("access-control-allow-origin", "*");
  response.setHeader("access-control-expose-headers", "www-authenticate, mcp-session-id");
  if (request.method === "OPTIONS") {
    return response.status(204)
      .setHeader("access-control-allow-headers",
        "authorization, content-type, mcp-protocol-version, mcp-session-id")
      .setHeader("access-control-allow-methods", "POST, GET, DELETE, OPTIONS")
      .end();
  }
  const presented = bearer(request);
  const session = sessionOf(request);
  const known = presented ? ownerOf(presented) : null;
  const early = readsAhead(known, session, request);
  const grant = presented ? await grantOf(presented, resourceOf(origin)) : null;
  if (grant) knowOwner(known.hash, grant);
  if (!grant) {
    response.setHeader("www-authenticate", presented
      ? challenge(origin, "the token is unknown, expired, or its connection was disconnected")
      : challenge(origin));
    return response.status(401).json({
      error: presented ? "invalid_token" : "unauthorized",
      error_description: "Sign in to Brickworks: Claude asks you to when you add this address as a connector.",
    });
  }
  // A connection approved while signed in with orangecheck, which cannot
  // be vouched for just now (api/_oauth.js): a moment's wait, not a sign-in.
  if (grant.unsure) {
    return response.status(503).setHeader("retry-after", "30").json({
      error: "temporarily_unavailable",
      error_description: "Brickworks could not check this connection's orangecheck sign-in just now. Try again in a minute.",
    });
  }
  if (request.method === "GET") return response.status(405).setHeader("allow", "POST").end();
  if (request.method === "DELETE") return response.status(204).end();
  if (request.method !== "POST") return response.status(405).end();
  // A session id for each conversation, handed out at initialize: what
  // keeps one conversation's calls in the tab it chose (relay_picks).
  const give = request.body && request.body.method === "initialize" && !session
    ? sessionFor(showsApps(request.body), randomBytes(24).toString("base64url")) : null;
  const begun = early && early.owner === grant.owner && early.id === grant.id ? early : null;
  const where = { ...accountTabs(grant, origin, session || give, begun), host: hostOf(request) };
  return await fromClaude(where, request.body, response, give,
    streams(request));
}

// The tab switching on: what it would answer to initialize and tools/list,
// and which page load it is. The latest page load to switch on is the one
// that listens; an older one asking for work is told it has been replaced.
//
// Only while signed in. The session's access token comes with it and is
// verified before anything is written; the account it names becomes the
// connector's owner, and an address another account owns is refused.
async function helloFromTab(channel, instance, request, response) {
  let claims;
  try {
    claims = await verify(bearer(request), request);
  } catch (trouble) {
    const status = trouble instanceof AuthError ? trouble.status : 401;
    return response.status(status).json({
      error: "sign in to Brickworks to connect Claude",
      reason: trouble.message,
    });
  }
  const body = request.body;
  if (!body || typeof body !== "object" || !Array.isArray(body.tools)) {
    return response.status(400).json({ error: "hello needs tools" });
  }
  // The connector ends with this sign-in (signedOut), so it is written with
  // the row; a token that names no session, which Supabase never hands a
  // person, has nothing to end with and switches nothing on.
  if (!claims.session_id) {
    return response.status(401).json({
      error: "sign in to Brickworks to connect Claude",
      reason: "that sign-in names no session. Sign in again.",
    });
  }
  const tab = await tabOf(channel);
  if (tab && tab.owner && tab.owner !== claims.sub) {
    return response.status(403).json({
      error: "this connector address belongs to another Brickworks account",
    });
  }
  // Which tab it is, to Claude: its id and its model's name.
  const id = String(request.query?.tab || "");
  const listing = await columns();
  const [kept] = await db(listing ? "relay_tabs?select=tools:hello->tools" : "relay_tabs", {
    method: "POST",
    body: {
      channel, seen_at: new Date().toISOString(), instance, visible: true, open: true,
      owner: claims.sub,
      session: claims.session_id,
      hello: { instructions: String(body.instructions || ""), tools: body.tools },
      tab: TAB_ID.test(id) ? id : null,
      model: modelFrom(body.model),
      used_at: usedFrom(request.query?.used) || new Date().toISOString(),
    },
    prefer: listing ? "resolution=merge-duplicates,return=representation" : "resolution=merge-duplicates",
  }) || [];
  // Which tools it serves, for a call to read with its row (list): of the
  // tools as kept, as a call would read them from the hello. Only while
  // this page's hello is the one there: another page's since leaves its own.
  if (listing) {
    await db(`relay_tabs?channel=eq.${channel}&instance=eq.${instance}`, {
      method: "PATCH", body: { list: listOf(kept.tools) },
    });
  }
  return response.status(204).end();
}

// The tab's side: say it is listening, then take the next request.
async function nextForTab(channel, instance, request, response) {
  const seen = { seen_at: new Date().toISOString() };
  const used = usedFrom(request.query?.used);
  const model = modelFrom(request.query?.model);
  if (used) seen.used_at = used;
  if (model !== null) seen.model = model;
  // Seen, in the one step that checks it may be: this page is the one
  // listening, a signed-in page switched the connector on, and it has not
  // closed since. Where any is not so nothing is written, and why is read
  // after.
  //
  // A tab that has closed stays closed until it says hello again
  // (2026-10-29, relay338). An ask for work used to mark it open, and one
  // that reached the relay after the page's close (a long poll still on its
  // way as the page went, or a close beacon that overtook it) opened a tab
  // that was gone: a chat's next call waited on it, or a new chat was told
  // two tabs were open and asked to choose. A page that is in fact still
  // there, one the browser kept to go back to, is told to say hello
  // (claude_connector.gd does on a 401), and its hello opens it.
  const mine = instance ? `&or=(instance.is.null,instance.eq.${instance})` : "";
  const said = `${(await columns()) ? "answered_at" : "channel"},session`;
  const [marked] = await db(`relay_tabs?channel=eq.${channel}&owner=not.is.null&open=is.true${mine}`
    + `&select=${said}`, { method: "PATCH", body: seen, prefer: "return=representation" }) || [];
  let standing = marked;
  if (!marked) {
    const tab = await tabOf(channel);
    if (instance && tab && tab.instance && tab.instance !== instance) {
      return response.status(409).json({ error: "another page took over this connector" });
    }
    // Work goes only to a connector a signed-in page switched on. Without
    // this, the check on hello would be one a page could step round by
    // never saying hello.
    if (!tab || !tab.owner) {
      return response.status(401).json({
        error: "switch the connector on while signed in to Brickworks",
      });
    }
    if (!tab.open) {
      return response.status(401).json({ error: "this tab's connector has closed: say hello to open it again" });
    }
    // Opened again in between, by a hello: seen, as it is now.
    await db(`relay_tabs?channel=eq.${channel}&open=is.true`, { method: "PATCH", body: seen });
    standing = tab;
  }
  // Handed work only while the sign-in it was switched on with stands
  // (signedOut): ended, the tab is closed and told so, and says hello
  // again (ClaudeConnector does on a 401), which only a new sign-in passes.
  // A row from before relay_session.sql names none: told the same, its
  // hello writes it.
  // And asked again while it waits, once in SESSION_HELD_MS, so a tab
  // waiting as its sign-in ends is told within seconds, not at the end of
  // its wait. While it cannot be checked (UNSURE), the tab is handed
  // nothing and told to ask again (503), still open.
  const signIn = { channel, session: standing.session };
  const ended = async (out) => {
    if (out === UNSURE) return response.status(503).json({ error: TAB_UNSURE });
    await endTab(signIn);
    return response.status(401).json({ error: TAB_SIGNED_OUT });
  };
  if (!signIn.session) {
    return response.status(401).json({
      error: "say hello again: this connector was switched on before Brickworks kept whose sign-in it is",
    });
  }
  const first = await signedOut(signIn);
  if (first) return await ended(first);
  let stood = Date.now();
  if (Math.random() < 0.05) await db("rpc/relay_sweep", { method: "POST", body: {} });
  // A tab a chat is working with looks often; an idle one as it did.
  const answered = Date.parse((marked && marked.answered_at) || "");
  const every = Date.now() - answered < ACTIVE_MS ? ACTIVE_POLL_MS : POLL_MS;
  const until = Date.now() + WORK_WAIT_MS;
  let woken = false;
  while (Date.now() < until) {
    const looked = Date.now();
    // Woken by something queued for it here, it is all but sure to take
    // it: whether the page is still open is read beside the take, not after.
    // So is whether its sign-in still stands, when it is due.
    const asking = looked - stood >= SESSION_HELD_MS;
    const [taken, beside, out] = await Promise.all([
      db("rpc/relay_take", { method: "POST", body: { p_channel: channel } }), woken ? tabOf(channel) : null,
      asking ? signedOut(signIn) : false,
    ]);
    if (asking) stood = looked;
    if (out) {
      // What it took goes back: for Claude to be told why not, or, while
      // the sign-in cannot be checked, for the tab's next ask to take.
      if (taken && taken.length > 0) {
        await db(`relay?id=eq.${taken[0].id}`, { method: "PATCH", body: { taken_at: null } });
      }
      return await ended(out);
    }
    if (taken && taken.length > 0) {
      const { id, request } = taken[0];
      // The page said it was closing while this ask was waiting: the call
      // goes back, for Claude to be told, not to a page that has gone.
      const still = beside || await tabOf(channel);
      if (!still || still.open === false) {
        await db(`relay?id=eq.${id}`, { method: "PATCH", body: { taken_at: null } });
        return response.status(204).end();
      }
      // A notification is delivered once and wants no answer, so it is
      // not left to be handed out again.
      if (request.id === undefined || request.id === null) {
        await db(`relay?id=eq.${id}`, { method: "DELETE" });
      }
      return response.status(200).json({ id, request });
    }
    woken = await nap(`channel:${channel}`, every, looked);
  }
  return response.status(204).end();
}

async function handler(request, response) {
  response.setHeader("cache-control", "no-store");
  if (!dbConfigured()) {
    return response.status(503).json({ error: "the connector is not configured on this deployment" });
  }
  const token = String(request.query?.t || "");
  if (token === "") {
    try {
      return await forAccount(request, response);
    } catch (trouble) {
      return await stopped(request, response, trouble);
    }
  }
  if (!TOKEN.test(token)) {
    return response.status(404).json({ error: "no such connector" });
  }
  // Streamable HTTP's server-to-client stream, which a stateless server
  // does not offer.
  if (request.method === "GET") {
    return response.status(405).setHeader("allow", "POST").end();
  }
  if (request.method === "DELETE") return response.status(204).end();
  if (request.method !== "POST") return response.status(405).end();

  const channel = channelOf(token);
  const op = String(request.query?.op || "");
  const instance = INSTANCE.test(String(request.query?.i || "")) ? String(request.query.i) : null;
  // Only the page load that is listening may say it is out of view or gone.
  const mine = instance ? `&or=(instance.is.null,instance.eq.${instance})` : "";
  try {
    if (op === "") {
      // A session id here too, for the list of tools each conversation was
      // given; the tab is the address's either way.
      const session = sessionOf(request);
      const give = request.body && request.body.method === "initialize" && !session
        ? sessionFor(showsApps(request.body), randomBytes(24).toString("base64url")) : null;
      return await fromClaude({ ...oneTab(channel, session || give), host: hostOf(request) }, request.body, response, give,
        streams(request));
    }
    if (op === "hello") {
      if (!instance) return response.status(400).json({ error: "hello needs ?i=" });
      return await helloFromTab(channel, instance, request, response);
    }
    if (op === "next") return await nextForTab(channel, instance, request, response);
    if (op === "state") {
      // Also the page's word that it is alive, so it counts as seen; and
      // when it was last used, and what its model is called now.
      const said = { visible: String(request.query?.visible) !== "0", seen_at: new Date().toISOString() };
      const used = usedFrom(request.query?.used);
      const model = modelFrom(request.query?.model);
      if (used) said.used_at = used;
      if (model !== null) said.model = model;
      await db(`relay_tabs?channel=eq.${channel}${mine}`, { method: "PATCH", body: said });
      return response.status(204).end();
    }
    if (op === "answer") {
      const id = Number(request.query?.id);
      const answer = request.body;
      if (!Number.isInteger(id) || !answer || typeof answer !== "object") {
        return response.status(400).json({ error: "answer what?" });
      }
      const at = new Date().toISOString();
      // The model's name as the call left it: a call can begin, open or
      // name one, and the list of tabs should say so at once. When the tab
      // last answered, which keeps its asks for work looking often. And
      // that it was seen: an answer is the tab speaking, and one given after
      // a job's 45 s wait left the tab's last word, its ask for that call,
      // older than TAB_GONE_MS as the session's next call came in (bigedit).
      // All written beside the answer, which wakes the call waiting on it.
      const named = modelFrom(answer.result?._meta?.["brickworks/model"]);
      const tab = {
        seen_at: at,
        ...(named !== null ? { model: named } : {}),
        ...((await columns()) ? { answered_at: at } : {}),
      };
      await Promise.all([
        db(`relay?id=eq.${id}&channel=eq.${channel}`, {
          method: "PATCH",
          body: { response: answer, answered_at: at },
        }).then(() => wake(`row:${id}`)),
        db(`relay_tabs?channel=eq.${channel}`, { method: "PATCH", body: tab }),
      ]);
      return response.status(204).end();
    }
    // Which chats work in this tab, for it to show (also sent to it as
    // brickworks/chats whenever a chat chooses it or leaves it).
    if (op === "chats") {
      return response.status(200).json({ chats: await chatsIn(channel) });
    }
    // The person keeps one chat in this tab: every other chat working in it
    // is moved off, and its next call is told so and does nothing.
    if (op === "keep") {
      const kept = String(request.query?.chat || "");
      if (!/^[0-9a-f]{8}$/.test(kept)) return response.status(400).json({ error: "keep which chat?" });
      const rows = await db(`relay_picks?channel=eq.${channel}&select=${PICK}`) || [];
      if (!rows.some((one) => chatOf(one.key) === kept && holds(one))) {
        return response.status(404).json({ error: "that chat is not working in this tab", chats: await chatsIn(channel) });
      }
      const moved = rows.filter((one) => chatOf(one.key) !== kept && holds(one));
      for (const one of moved) {
        await db(`relay_picks?key=eq.${encodeURIComponent(one.key)}`, {
          method: "PATCH", body: { moved_at: new Date().toISOString() },
        });
      }
      return response.status(200).json({ moved: moved.length, chats: await chatsIn(channel) });
    }
    if (op === "close") {
      // Kept, for its hello: Claude can still list the tools, and a call
      // is told the tab is shut.
      await db(`relay_tabs?channel=eq.${channel}${mine}`, {
        method: "PATCH",
        body: { open: false },
      });
      return response.status(204).end();
    }
    return response.status(400).json({ error: `no op ${op}` });
  } catch (trouble) {
    return await stopped(request, response, trouble);
  }
}

/// The host [request] came to: the live site's, or a preview's (a tool
/// call there is a check's, api/_analytics.js testOf).
function hostOf(request) {
  return String(request.headers?.["x-forwarded-host"] || request.headers?.host || "").split(",")[0].trim();
}

/// A request that stopped on [trouble]: said, and a tool call counted as
/// failed, its account not known here (/admin › Analytics, api/_analytics.js).
async function stopped(request, response, trouble) {
  const counted = request.body?.method === "tools/call" ? tallyCall(null, request.body.params?.name, false, null, hostOf(request))
    : null;
  const sent = response.status(502).json({ error: String(trouble.message || trouble) });
  await counted;
  return sent;
}

// Each 5xx kept for the owner's server-errors notification (api/_noted.js).
export default noted("mcp", handler);
