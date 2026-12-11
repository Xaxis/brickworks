// Signing in on the site's own pages (the directory, 2026-10-13): the
// gallery's model pages, profiles and lists, and /profile.
//
// There is one sign-in, the app's: a code emailed by /api/otp and redeemed
// with Supabase directly, the session kept in this browser where the app
// keeps it (src/account/account.gd), so signing in here signs the app in
// and the other way round — as the sign-in page Claude sends people to
// does (web/authorize.js). Renewing a session replaces its refresh token,
// so the renewed one is put back for the app to find; and an access token
// is kept for this tab until it runs out, so a page renews once, not on
// every click.
//
// Or with orangecheck (2026-10-23): its own sign-in window, whose token
// /api/orangecheck exchanges for the same kind of session, kept the same
// way. A Bitcoin wallet, email, Google or GitHub, at orangecheck; Brickworks
// gets an id, never the address. Since 2026-10-24 the button is ours made
// orangecheck's by its own code (web/oc-button.mjs and web/oc-button.css,
// served from here): its mark, its busy state, its window opened from the
// click.
//
// Or with Google or GitHub (signin3, 2026-11-24): a link to /auth/google or
// /auth/github, which go there and back (api/_ways.js) and land on /profile,
// which takes the session the server left for it (takeWay), with the
// verifier this browser made for it as the link was drawn (wayLink), and
// goes on to the page the person was on. The same account as their code's, for the
// same address. And every sign-in also makes the person's orangecheck
// account, once, on the server (api/_oc.js ensureOrangecheck), which the
// dialog says in one line with a link, where Connect is set up: there is no
// box to tick (orangecheck Connect's box, until signin3).
//
// Nothing here is shown as markup: the pages that import it put every
// word on the page as text.
//
// After a first sign-in, one question (2026-10-18, supabase/trust.sql), as
// the app asks it: the month and year the person was born, with nothing
// before the answer to say which answer opens what. Brickworks accounts
// are for 13 and over (2026-11-03). 13 or over, the server keeps only that
// (api/account.js), and First steps follow (web/first-steps.js,
// docs/SOCIAL.md U10): a profile, what they build, and designers and
// models to start with, every one skippable. Under 13, the server deletes
// the account just made, with its address, and the dialog says to ask a
// parent or guardian to sign in with their own email and build with them;
// this browser keeps that it was told (REFUSED, nothing about the person),
// so the sign-in says so at once from then on, and a new account signed in
// here is not asked again but deleted the same way. An account that
// answered 13 or over, a parent's, signs in here as anywhere. The
// orangecheck account is made only once the answer is in: never for a child.
//
// Every word of these dialogs, and every error a person reads in them, the
// server's too, is said in the visitor's language (2026-11-01): on a page
// with a copy in it (/de/gallery) by the copy's own words, and on one with
// none (/profile, where the header's Sign in and the app's orangecheck send
// people, a model's page) by that language's table, /de/words.json, read
// before a dialog is drawn (tools/site_lang.py writes both, and refuses a
// word here said other than through say).


const KEY = "brickworks.session";
const ACCESS = "brickworks.access";
// That this browser was told accounts are for 13 and over: "1", nothing
// else, as the app keeps it (src/account/account.gd REFUSED_KEY).
const REFUSED = "brickworks.age_refused";
let project = null;

// The visitor's language's words, on a page that has none of its own in it.
let told = null;

/// The language the dialogs speak: the page's, or on a page still in
/// English, the one the visitor chose or their browser asks for (web/theme.js).
function language() {
  const lang = globalThis.brickworksLang;
  if (!lang) return "en";
  return lang.code !== "en" ? lang.code : lang.chosen();
}

/// The language's words fetched, where the page does not carry them: once.
export async function learn() {
  const code = language();
  if (told || code === "en" || globalThis.brickworksLang?.code === code) return;
  told = await fetch(`/${code}/words.json`, { signal: AbortSignal.timeout(5000) })
    .then((reply) => (reply.ok ? reply.json() : {})).catch(() => ({}));
}

/// [english] in the visitor's language, each {name} filled from [values].
export function say(english, values = {}) {
  const said = told?.[english] ?? globalThis.brickworksLang?.say(english) ?? english;
  return said.replace(/\{(\w+)\}/g, (all, name) => (name in values ? String(values[name]) : all));
}

/// [dialog] marked as in the language it speaks where the page is not.
export function speaking(dialog) {
  if (told) dialog.lang = language();
}

async function json(reply) {
  try {
    return await reply.json();
  } catch {
    return {};
  }
}

/// Where codes are redeemed: the Supabase project and its publishable key,
/// as /api/account says.
async function where() {
  if (project) return project;
  const said = await json(await fetch("/api/account"));
  if (!said.enabled || !said.url || !said.key) throw new Error(say("Brickworks cannot sign anyone in just now."));
  project = { url: said.url, key: said.key, orangecheck: said.orangecheck || { ready: false, everyone: false },
    ways: said.ways || { google: false, github: false } };
  return project;
}

function kept() {
  try {
    return JSON.parse(localStorage.getItem(KEY) || "null");
  } catch {
    return null;
  }
}

function keep(body, email) {
  try {
    localStorage.setItem(KEY, JSON.stringify({
      refresh_token: body.refresh_token,
      email: body.user?.email || email || "",
      user_id: body.user?.id || "",
      url: project.url,
      key: project.key,
    }));
  } catch {
    // A browser that keeps nothing is signed in for this page only.
  }
  keepAccess(body, email);
}

/// This tab's access token, from a sign-in or a renewal.
function keepAccess(body, email) {
  try {
    sessionStorage.setItem(ACCESS, JSON.stringify({
      token: body.access_token, until: Date.now() + (Number(body.expires_in) || 3600) * 1000 - 60000,
      email: body.user?.email || email || "",
    }));
  } catch {
    // Asked again at the next call.
  }
}

/// Whether this browser was told accounts are for 13 and over.
export function refusedHere() {
  try {
    return localStorage.getItem(REFUSED) === "1";
  } catch {
    return false;
  }
}

/// Whether this browser has a sign-in to use, without asking anybody.
export function signedIn() {
  const was = kept();
  return Boolean(was && was.refresh_token);
}

/// The address it is for, as kept.
export function email() {
  return (kept() || {}).email || "";
}

/// The account it is for, by its id (its address where none was kept).
export function accountId() {
  const was = kept() || {};
  return was.user_id || was.email || "";
}

/// This browser's notifications (web/push.js) stop with the sign-in, from
/// any Sign out (the header's, Settings', a sign-in found ended): the
/// server is told to forget the device by its endpoint and its secret,
/// which only this browser knows, so no sign-in is needed and a page that
/// is left at once still sends it; and the browser's subscription ends
/// (web/push.js ends it on the next page, if not here).
function forgetDevice() {
  let device = null;
  try {
    device = JSON.parse(localStorage.getItem("brickworks.push") || "null");
  } catch {
    device = null;
  }
  if (device && typeof device === "object" && device.endpoint && device.auth) {
    fetch("/api/people?op=push", { method: "POST", keepalive: true, headers: { "content-type": "application/json" },
      body: JSON.stringify({ on: false, endpoint: device.endpoint, auth: device.auth }) }).catch(() => null);
  }
  navigator.serviceWorker?.getRegistration("/")
    .then((registration) => registration?.pushManager?.getSubscription())
    .then((subscription) => subscription?.unsubscribe())
    .catch(() => null);
}

// The sign-in dialog open in this tab, if one is: ended as signed in when
// another tab signs in (below). False when it has ended already.
let signedInElsewhere = () => false;
// Fields somebody typed in on this page (not in a dialog): a sign-out in
// another tab does not load the page again over their words.
const typedIn = new WeakSet();
addEventListener("input", (event) => {
  if (event.isTrusted && event.target instanceof Element && !event.target.closest("dialog")) typedIn.add(event.target);
}, true);
const typedHere = () => [...document.querySelectorAll("input, textarea")]
  .some((one) => typedIn.has(one) && one.value.trim() && one.value !== one.defaultValue);
// Who a kept sign-in is (its account), or "" for none: [was] as kept, or
// its text.
const whoOf = (was) => (was && was.refresh_token ? String(was.user_id || was.email || "someone") : "");
const whoIn = (text) => {
  try {
    return whoOf(JSON.parse(text || "null"));
  } catch {
    return "";
  }
};

// Signed in or out in another tab of this browser (sifix, 2026-11-15: a tab
// kept its avatar after another signed out). The sign-in is kept in
// localStorage, so every other tab hears it change and follows at once.
// Signed in there: this tab is told as if it signed in here (the header's
// avatar, brickworks:signed-in; the page drawn for them,
// brickworks:signed-in-done), and a sign-in dialog open here closes,
// signed in. Signed out there, or in as somebody else: this tab's own
// access forgotten, brickworks:signed-out (the header back to Sign in,
// web/follow.js), and the page, drawn for whoever was signed in, loaded
// again, unless it holds words typed and not sent, or a page took the
// event (preventDefault) to draw itself again. A renewal (the same person, a
// new token) changes nothing.
addEventListener("storage", (event) => {
  if (event.key !== KEY || event.storageArea !== localStorage) return;
  const [was, now] = [whoIn(event.oldValue), whoIn(event.newValue)];
  if (was === now) return;
  if (was) {
    try {
      sessionStorage.removeItem(ACCESS);
    } catch {
      // Nothing kept here.
    }
    const out = new Event("brickworks:signed-out", { cancelable: true });
    dispatchEvent(out);
    if (!out.defaultPrevented && !typedHere()) {
      location.reload();
      return;
    }
  }
  if (now) {
    dispatchEvent(new Event("brickworks:signed-in"));
    if (!signedInElsewhere()) dispatchEvent(new Event("brickworks:signed-in-done"));
  }
});

// The renewal under way, which every script on the page that asks shares.
let renewing = null;

/// An access token for the kept sign-in: this tab's while it lasts,
/// renewed when not, once however many of the page's scripts ask at once
/// (the header, the theme and the page's own). Supabase renews only so
/// many sessions from one address (150 in five minutes, 30 at once), and
/// a page asked for three or four renewals at every load. Null when there
/// is no sign-in or it has ended.
export async function token() {
  try {
    const held = JSON.parse(sessionStorage.getItem(ACCESS) || "null");
    if (held && held.token && held.until > Date.now() && held.email === email()) return held.token;
  } catch {
    // Asked again below.
  }
  const was = kept();
  if (!was || !was.refresh_token) return null;
  renewing ||= renew(was).finally(() => {
    renewing = null;
  });
  return renewing;
}

/// The kept sign-in renewed. Refused for the rate (429) or a moment's
/// trouble (5xx), it is asked again after a wait, twice: that is not the
/// sign-in ending, and the page is not to be drawn signed out for it.
async function renew(was) {
  await where();
  for (const wait of [1500, 3000, 0]) {
    const reply = await fetch(`${project.url}/auth/v1/token?grant_type=refresh_token`, {
      method: "POST",
      headers: { apikey: project.key, "content-type": "application/json" },
      body: JSON.stringify({ refresh_token: was.refresh_token }),
    });
    const body = await json(reply);
    if (reply.ok && body.access_token) {
      // Kept only while the sign-in it renewed is still this browser's
      // (m305fix: a tab's renewal, asked when another tab signed in, was
      // answered after that tab signed out, and written back over the
      // sign-out, signing every tab in again). Signed out meanwhile, or
      // in as somebody else: nothing kept, no token. Renewed meanwhile by
      // another tab: theirs kept, this tab's token its own.
      const now = kept();
      if (!whoOf(now) || whoOf(now) !== whoOf(was)) return null;
      if (now.refresh_token === was.refresh_token) keep(body, was.email);
      else keepAccess(body, was.email);
      return body.access_token;
    }
    if (!wait || (reply.status !== 429 && reply.status < 500)) return null;
    await new Promise((done) => setTimeout(done, wait));
  }
  return null;
}

/// Whether an address is an orangecheck account's, made up by the server
/// (api/orangecheck.js): nobody's inbox, never to be shown as theirs.
export function madeUp(address) {
  return /@oc\.brickworks\.diy$/i.test(String(address || ""));
}

export function signOut() {
  forgetDevice();
  try {
    localStorage.removeItem(KEY);
    sessionStorage.removeItem(ACCESS);
    // Who the header's avatar was (web/follow.js).
    localStorage.removeItem("brickworks.me");
    // The studio's copy, kept for its other tabs (src/ui/edit_verbs.gd
    // SHARED_COPY): the next account in this browser pasted it, and the
    // parts this one made with it (pastereview F2).
    localStorage.removeItem("brickworks.clipboard");
  } catch {
    // Nothing kept, nothing to forget.
  }
}

// The avatar's count as this page last heard it (web/follow.js
// showFeedCount), for whom: web/notice.js reads the notices the person hid
// from it (notice_hidden), so it asks nothing of its own.
let countHeard = null;
const countWaiting = new Set();

/// What op=feed_count answered on this page ([body], or null when it was
/// not answered), heard by whoever waits on feedCountHeard.
export function tellFeedCount(body) {
  countHeard = { body: body && typeof body === "object" ? body : null, who: email() };
  for (const done of countWaiting) done(countHeard.body);
  countWaiting.clear();
}

/// What op=feed_count answered for the person signed in on this page:
/// at once when it was heard, else when it is, else null after [ms].
export function feedCountHeard(ms) {
  if (countHeard && countHeard.who === email()) return Promise.resolve(countHeard.body);
  return new Promise((resolve) => {
    const done = (body) => {
      clearTimeout(late);
      countWaiting.delete(done);
      resolve(body);
    };
    const late = setTimeout(() => done(null), ms);
    countWaiting.add(done);
  });
}

// What the page is doing for what a person pressed: its calls on their way,
// the account looked up (age) and the name asked before a public act
// (nameFirst), its script's loading included. First steps, put off for what
// a new person pressed, are offered once it is all done (offerFirstSteps):
// a comment's name step uncounted, they came between the comment's last call
// and its name's dialog, and the dialog opened over them (firststeps,
// 2026-11-26).
let calling = 0;

/// A call to the site's own API with the sign-in, as JSON: {status, body}.
/// [keepalive]: sent on even when the page is left before it is answered.
export async function call(path, { method = "GET", body, keepalive = false } = {}) {
  calling += 1;
  try {
    const access = await token();
    const headers = { accept: "application/json" };
    if (access) headers.authorization = `Bearer ${access}`;
    if (body !== undefined) headers["content-type"] = "application/json";
    const reply = await fetch(path, { method, headers, body: body === undefined ? undefined : JSON.stringify(body), keepalive });
    return { status: reply.status, body: await json(reply) };
  } finally {
    calling -= 1;
  }
}

// The sign-in's dialogs (web/sign-in.js, pagecache 2026-12-05): its ways
// in, its dialog and the age question, 21 KB on the wire every page loaded
// before anybody pressed anything. Loaded when somebody signs in, or a
// sign-in is asked its age; counted as the page doing what was pressed
// while it loads (offerFirstSteps waits).
let dialogsLoading = null;
function signInDialogs() {
  if (!dialogsLoading) {
    calling += 1;
    dialogsLoading = import("/sign-in.js").finally(() => {
      calling -= 1;
    }).catch((trouble) => {
      dialogsLoading = null;
      throw trouble;
    });
  }
  return dialogsLoading;
}

/// What web/sign-in.js shares of this module's own: the session as kept,
/// the project codes are redeemed with, and the hook its open dialog sets
/// for a sign-in in another tab. Not for pages.
export const signInParts = {
  REFUSED, language, json, where, kept, keep,
  whileOpen(ended) {
    signedInElsewhere = ended;
  },
};

/// The two steps of signing in, in a dialog over the page
/// (web/sign-in.js askToSignIn, which says all it does): resolves true
/// once signed in, false when the person closes it. Its code is asked for
/// here, the first time it is needed.
export async function askToSignIn(why, options = {}) {
  return (await signInDialogs()).askToSignIn(why, options);
}

/// The dialogs asked for ahead of a press that will want them (a pointer
/// over Sign in, its focus), so the dialog opens at once when it comes.
export function warmSignIn() {
  if (!signedIn()) signInDialogs().catch(() => null);
}

// What /api/account said of the beta at the last age(): {tester, early,
// open, welcome}, for the welcome that follows the age question.
let beta = null;

/// What the server keeps of this sign-in's age: {ask, over_13}, or null
/// when nobody is signed in or it does not ask here.
export async function age() {
  if (!(await token())) return null;
  const said = (await call("/api/account")).body || {};
  beta = said.signed_in && said.beta ? said.beta : null;
  profileSaid = said.signed_in && said.profile !== undefined ? { of: accountId(), profile: said.profile } : null;
  return said.signed_in && said.age ? said.age : null;
}

// The account's own profile as the last age() heard it: {of, profile}, the
// profile {handle, name} or null for none; null when it was not said.
let profileSaid = null;
// A profile known on this page ({of, profile}): asked about once.
let named = null;

/// One name before the first public act (socialloop, 2026-11-24). A
/// comment, a reply, a post in Talk or a model shared from the site goes
/// out under the account's profile; one by an account with none read "A
/// builder", and nobody could follow its author. So before it goes, an
/// account with no profile is asked for a name and a handle, in First
/// steps' own Make your profile step (web/first-steps.js): one dialog over
/// the page, what they typed still in its box. Skip, or Escape, lets the
/// act go as it is, and the next one asks again. Never asked: an account
/// the server keeps from a profile (13 or over not answered, as
/// api/_trust.js publicTrouble), which is told what it is told today when
/// it acts, nor one whose profile could not be read. Resolves with the
/// profile ({handle, name}) the act goes out under, or null for none.
export async function nameFirst() {
  if (!signedIn()) return null;
  const id = accountId();
  if (named && named.of === id) return named.profile;
  calling += 1;
  try {
    const now = await age().catch(() => null);
    if (!profileSaid || profileSaid.of !== id) return null;
    let profile = profileSaid.profile;
    if (!profile) {
      if (now && now.over_13 !== true) return null;
      const made = await import("/first-steps.js")
        .then((steps) => steps.firstSteps({ pending: true, profileOnly: true })).catch(() => null);
      profile = made && made.profile ? made.profile : null;
    }
    if (profile) named = { of: id, profile };
    return profile;
  } finally {
    calling -= 1;
  }
}

/// Whether the last age() heard the beta is open for this account: a page
/// asks nothing more of the beta when it is not (billing_flow, beta off).
export function betaOpen() {
  return beta?.open === true;
}

/// The beta's welcome (web/beta-welcome.js), when the server says it is
/// due: the beta open, a new account, not asked yet. Once a page.
async function welcomeIfDue() {
  if (!beta || beta.welcome !== true) return null;
  beta = { ...beta, welcome: false };
  return import("/beta-welcome.js").then((one) => one.betaWelcome()).catch(() => null);
}

/// The age question, if this account is to be asked it: resolves with
/// {ask, over_13} as kept after, {refused: true} when the account was
/// deleted for an answer under 13 (signed out here, the page to carry on as
/// it is for nobody), or null when there was nothing to ask or it was put
/// off. Answered 13 or over, this was a first sign-in, and First steps are
/// offered: at once on a page with nothing pressed, and where it has
/// something to do once signed in ([pending]: a like, a follow), after it
/// has done it, in a snackbar (offerFirstSteps). A browser told before is
/// not asked: the new account goes as an answer under 13 does. While the
/// beta is open, a new account is welcomed to it first, asked once whether
/// to join its testers (betajoin, 2026-11-09), never before the age
/// question and never for an account it deleted.
export async function askAgeIfAsked({ pending = false } = {}) {
  const now = await age();
  if (!now || !now.ask) {
    // The welcome waits for a page with nothing pressed (the profile's,
    // the settings', which ask this as they open).
    if (!pending) await welcomeIfDue();
    return now;
  }
  const dialogs = await signInDialogs();
  const kept = refusedHere() ? await dialogs.refuseAgain() : await dialogs.askAge();
  if (kept && kept.over_13 === true) {
    // A new account's sign-up finished, counted (web/tally.js
    // account.signed_up), as the studio's own sign-in says it.
    dispatchEvent(new Event("brickworks:signed-up"));
    if (pending) {
      keepStepsDue(email());
      offerFirstSteps().catch(() => null);
    } else {
      await welcomeIfDue();
      await import("/first-steps.js").then((steps) => steps.firstSteps()).catch(() => null);
    }
  }
  return kept;
}

// First steps put off (checkdrift, 2026-11-23): a new account that signed
// in to do something (a like, a follow, a comment) is asked its age, which
// must come first, and then what it pressed is done; First steps opened
// over the page instead and the like waited behind them, never made for
// whoever closed the window there. Kept for the address until offered, in
// a snackbar that covers nothing, once the page has done it (its calls
// answered, no dialog open), or on the next page this browser opens if
// this one went (the app's sign-in on /profile goes back to the app at
// once).
const STEPS_DUE = "brickworks.first_steps_due";
// A moment for the page to start what was pressed; then quiet for two
// looks in a row. A dialog open is a person answering it (their name, a
// list to keep it in), and a snackbar under it is never seen, so it is
// waited out however long it takes; a call that never answers is waited
// for no longer than the longest wait after the last dialog closed. A
// comment's Make your profile typed in over 20 s had First steps come and
// go under it, and offered as the comment went once it closed (firststeps).
const STEPS_LATER_MS = 1000;
const STEPS_QUIET_MS = 250;
const STEPS_LONGEST_MS = 20000;
function stepsDue() {
  try {
    return localStorage.getItem(STEPS_DUE) || "";
  } catch {
    return "";
  }
}
function keepStepsDue(address) {
  try {
    if (address) localStorage.setItem(STEPS_DUE, address);
    else localStorage.removeItem(STEPS_DUE);
  } catch {
    // A browser that keeps nothing offers them on this page alone.
  }
}

/// First steps offered as a snackbar (web/toast.js): "Welcome to
/// Brickworks" and First steps, which opens the beta's welcome where it is
/// due and then First steps, ending back on the page. Once, for the
/// address they were kept for, and only while it is signed in here.
async function offerFirstSteps() {
  const pause = (ms) => new Promise((done) => setTimeout(done, ms));
  await pause(STEPS_LATER_MS);
  let giveUp = Date.now() + STEPS_LONGEST_MS;
  const busy = () => {
    if (!document.querySelector("dialog[open]")) return calling > 0 && Date.now() < giveUp;
    giveUp = Date.now() + STEPS_LONGEST_MS;
    return true;
  };
  for (let quiet = 0; quiet < 2; quiet = busy() ? 0 : quiet + 1) await pause(STEPS_QUIET_MS);
  const address = stepsDue();
  if (!address || !signedIn() || address !== email()) return;
  keepStepsDue("");
  const { toast } = await import("/toast.js");
  toast(say("Welcome to Brickworks"), { action: { label: say("First steps"), run: async () => {
    await age().catch(() => null);
    await welcomeIfDue();
    await import("/first-steps.js").then((steps) => steps.firstSteps({ pending: true })).catch(() => null);
  } } });
}
if (stepsDue()) {
  const later = () => offerFirstSteps().catch(() => null);
  if (document.readyState === "complete") later();
  else addEventListener("load", later, { once: true });
}

