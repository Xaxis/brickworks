// Following a person, and what is new for you (2026-10-18,
// supabase/follows.sql): the Follow button on a profile (/u/<handle>) and
// beside a model's designer (/m/<id>), and your account in the site's
// header.
//
// A button with data-follow="<handle>" is shown once the server says who
// is asking: Follow, or Following (pressed again, letting them go). Signed
// out, it asks to sign in first; an account that may not follow is told
// why, in the server's words, beside it. Following tells the person
// followed nothing, and there is no way to write to them from here. And a
// collection, the same (2026-10-24, supabase/collection_follows.sql): a
// button with data-follow-list="<id>" on its page (/c/<id>), what is put in
// it then in your feed; its owner is told nothing. A page of them (the
// collections directory's cards, /collections) asks how all of them stand
// at once.
//
// Your account in the header (2026-10-22, docs/SOCIAL.md U7, D10): Sign in
// (a[data-account]) until you are, and then your avatar, which opens the
// account menu, row for row the studio's (uxfixJ, src/ui/account_panel.gd):
// who you are, Your profile, Your models, Settings (and for a beta tester
// the beta hub; while the beta is open Report a bug, for everyone, whether
// its bar is shown or not), for the site's owner alone Admin (the console,
// /admin), and Sign out. What is new is the bell's. On a phone the header has
// no room for a fifth thing, so Menu becomes your avatar and holds the
// same. Which of the two it is is known in this browser at once
// (account.js keeps the session), and who you are and the counts from the
// last page, so it is drawn before anything is asked. Nothing is asked of
// the server for a visitor who is not signed in.
//
// More like a designer (2026-10-30, docs/SOCIAL.md section 7, item 9): on a
// person's page, a section with data-alike="<handle>" is filled with up to
// six designers whose work is closest to theirs (api/_alike.js), each a
// row with Follow in place, never you nor anybody you follow already;
// shown only when somebody is close. On your own page it speaks to you:
// designers like you, to follow (socialtails, 2026-11-06).
//
// Block (2026-11-19, web/block.js): a profile's More menu has Block <name>
// (button[data-block]), drawn here with Follow from the same answer: hidden
// signed out and on your own page, Unblock where you blocked them. A block
// lets go of the follow both ways, so Follow is drawn again as it stands.
//
// Everything is put on the page as text, said in the visitor's language
// as the sign-in's dialogs say theirs (web/account.js say): a Follow button
// is in First steps on any page, a copy or not.
import { askToSignIn, call, email, madeUp, say, signOut, signedIn, tellFeedCount, warmSignIn } from "/account.js";
import { earlyOn } from "/early.js";
import { alikeHtml, langAt } from "/card.js";
import { avatarHtml, iconHtml, number } from "/kit.js";
import { blockPerson, drawBlockItem } from "/block.js";
import { freshForOwner } from "/fresh.js";
// The header's search, on every page this is (headsearch).
import "/site-search.js";
// A picture that does not come: asked once more, then its place's calm face
// (uxaudit8 #8).
import "/picture-faces.js";

// A press of a control the page names (data-press, the same name in every
// language) or of a link off the site, by where it goes (OUT), never its
// address (sitepress, 12-23: a set's page counted no press at all, so what
// its visitors from search did there was unknown). Heard here, on every
// page with the header, from the moment the page is read: the counter
// (web/tally.js) loads only once the page is in and idle, seconds after a
// phone's first tap, and theme.js has no room (an embed's 24 KB). A press
// is a click, which a finger, a pointer, Enter on a link and Enter or Space
// on a button each make once, or a middle click on a link. Held in
// window.brickworksPresses until the counter takes them, carried in the tab
// to the next page's counter when this one goes first (CARRIED). Passive:
// nothing stopped, nothing asked, nothing sent here; the counter's own
// beacons carry them. Not after a no (theme.js brickworksCountingNo), nor
// in an embed or the console. tools/insights_names.py reads OUT.
const OUT = [[/(^|\.)lego\.com$/, "out_lego"], [/(^|\.)rebrickable\.com$/, "out_rebrickable"],
  [/(^|\.)bricklink\.com$/, "out_bricklink"], [/./, "out_other"]];
const PRESSES_CARRIED = "brickworks.presses.carried";
if (!document.documentElement.hasAttribute("data-embed") && !/^\/(?:(?:de|fr|es)\/)?(?:oauth\/|admin)/.test(location.pathname)
  && !window.brickworksCountingNo?.() && !window.brickworksPresses) {
  window.brickworksPresses = [];
  const press = (event) => {
    if (!event.isTrusted || (event.type === "auxclick" && event.button !== 1)) return;
    const at = event.target instanceof Element ? event.target.closest("[data-press], a[href]") : null;
    if (!at) return;
    let name = at.getAttribute("data-press") || "";
    if (at.localName === "a") {
      try {
        const url = new URL(at.href, location.href);
        if (/^https?:$/.test(url.protocol) && url.host !== location.host) name = OUT.find(([to]) => to.test(url.hostname))[1];
      } catch {
        // An address that does not read: the control's own name, if any.
      }
    }
    if (/^[a-z][a-z0-9_]{1,59}$/.test(name)) window.brickworksPresses.push(name);
  };
  addEventListener("click", press, { capture: true, passive: true });
  addEventListener("auxclick", press, { capture: true, passive: true });
  addEventListener("pagehide", () => {
    const held = window.brickworksPresses;
    if (!Array.isArray(held) || !held.length) return;
    try {
      const had = JSON.parse(sessionStorage.getItem(PRESSES_CARRIED) || "[]");
      sessionStorage.setItem(PRESSES_CARRIED, JSON.stringify([...(Array.isArray(had) ? had : []), ...held].slice(-20)));
    } catch {
      // A tab that keeps nothing carries nothing.
    }
    held.length = 0;
  });
}

// The account menu's newest five, asked once a page (latestAsk below).
let latestAsked = null;
let latestKept = null;

// A follow sent and not yet answered, kept for this tab until it is
// (web295): Follow is drawn at once and the server answers 260-390 ms
// later, so the next page (Your feed, pressed at once) could be opened
// first, and leaving a page dropped what it was still asking. The next
// page sends it again (a follow says on or off, so twice is once), and
// what reads follows waits for the answer (followsSent): the feed is never
// drawn without whom you just followed.
const SENT = "brickworks.follows-sent";
// How long one is sent again for: long after any answer would have come.
const SENT_FOR_MS = 60 * 1000;
// This page's, on their way: each a promise of the server's answer.
const sending = new Map();
// The page is being left: a follow not answered now was dropped with it.
let leaving = false;
addEventListener("pagehide", () => { leaving = true; });
addEventListener("pageshow", () => { leaving = false; });

/// Every follow this page sent and the server has not answered yet,
/// settled: what is asked for of the people followed after a Follow (the
/// home's Following tab) waits on them, or it comes without them.
export function followsSettled() {
  return Promise.allSettled([...sending.values()]);
}

const sentKept = () => {
  try {
    const kept = JSON.parse(sessionStorage.getItem(SENT) || "[]");
    return Array.isArray(kept) ? kept.filter((one) => one && one.who === email() && Date.now() - one.at < SENT_FOR_MS) : [];
  } catch {
    return [];
  }
};
const keepSent = (list) => {
  try {
    if (list.length) sessionStorage.setItem(SENT, JSON.stringify(list));
    else sessionStorage.removeItem(SENT);
  } catch {
    // Not kept: this page still waits on its own.
  }
};


// What a Follow button follows: a person by their handle, or a collection
// by its id; how to ask, the counts it changes on the page, and its words.
const FOLLOWS = {
  person: {
    asked: (handle) => `/api/people?op=follows&handle=${encodeURIComponent(handle)}`,
    sent: (handle, on) => ["/api/people?op=follow", { handle, on }],
    counted: (handle) => `[data-followers="${handle}"], .person[data-handle="${handle}"] [data-followers]`,
    signIn: "Sign in to follow people: we email you a code, no password.",
    title: (on) => (on ? say("You follow them: press to stop") : say("See what they share in your feed")),
    followed: () => say("What they share is in your feed now."),
  },
  list: {
    asked: (id) => `/api/people?op=list_follows&id=${encodeURIComponent(id)}`,
    sent: (id, on) => ["/api/people?op=list_follow", { id, on }],
    counted: (id) => `[data-list-followers="${id}"]`,
    signIn: "Sign in to follow collections: we email you a code, no password.",
    title: (on) => (on ? say("You follow it: press to stop") : say("See what is put in it in your feed")),
    followed: () => say("What is put in it is in your feed now."),
  },
};

/// Follows [id] (a "person" or a "list", as [named] says) or lets them go,
/// as [on] says: the server's answer, {status, body}. Kept for this tab
/// until it is answered, and sent so that leaving the page does not drop it.
/// A request dropped as the page is left (no answer, after pagehide) stays
/// kept, so the next page sends it again and waits for it: a browser that
/// ends it there anyway (Playwright's held request on a local relay, 12-19:
/// the feed was drawn without the person just followed) drops nothing.
function send(named, id, on) {
  const key = `${named}:${id}`;
  const at = Date.now();
  keepSent([...sentKept().filter((one) => one.key !== key), { key, named, id, on, at, who: email() }]);
  const [where, body] = FOLLOWS[named].sent(id, on);
  const answer = call(where, { method: "POST", body, keepalive: true }).catch(() => ({ status: 0, body: {} }))
    .then((said) => {
      if (said.status || !leaving) keepSent(sentKept().filter((one) => !(one.key === key && one.at === at)));
      if (sending.get(key) === answer) sending.delete(key);
      return said;
    });
  sending.set(key, answer);
  return answer;
}

/// Once every follow this tab sent is answered: one an earlier page was
/// left before it heard back is sent again first. What draws follows as the
/// server has them (the feed, a Follow button, the count on your avatar)
/// asks after this.
export async function followsSent() {
  for (const one of sentKept()) if (!sending.has(one.key) && FOLLOWS[one.named]) send(one.named, one.id, one.on);
  await Promise.all(sending.values());
}

/// One Follow button, made live: drawn from [known] when the page already
/// knows how it stands (the feed's designers to follow, none of whom you
/// follow yet), else as the server says.
// Each Follow made live once (followButton): button -> how to draw it anew
// from a later [known], null while its first ask is out.
const wired = new WeakMap();

export async function followButton(button, known = null) {
  // Asked again for a Follow already live (follow.js makes every Follow live
  // as it loads, and the home feed then each of its posts'): drawn from what
  // the page knows, never a second press. Two presses opened two sign-in
  // dialogs at once, the second left over the page when the first was
  // closed (rel-m320's home feed check: its 3D button under it).
  if (wired.has(button)) {
    if (known) wired.get(button)?.(known);
    return;
  }
  wired.set(button, null);
  const named = button.dataset.followList ? "list" : "person";
  const kind = FOLLOWS[named];
  const handle = button.dataset.followList || button.dataset.follow;
  const said = button.parentElement?.querySelector(".said") || null;
  const tell = (words) => {
    if (said) said.textContent = words ? ` ${words}` : "";
  };
  let state = null;
  // Each ask and each press counted: an answer to an ask made before the
  // latest of them is stale, and dropped (sifix, 2026-11-15: an ask still
  // out when Follow was pressed drew it unpressed after it went through).
  let asks = 0;
  // A profile's Block item, beside Report it in its More menu.
  const blockItem = named === "person" ? [...document.querySelectorAll(".profile-head button[data-block]")]
    .find((one) => one.dataset.block === handle) || null : null;
  const draw = () => {
    if (blockItem) drawBlockItem(blockItem, state);
    button.textContent = state.you_follow ? say("Following") : say("Follow");
    button.setAttribute("aria-pressed", state.you_follow ? "true" : "false");
    button.title = kind.title(state.you_follow);
    button.hidden = state.mine;
    // Your own page, from a copy the CDN kept from before what you changed
    // (api/_directory.js PAGE_KEPT): asked anew.
    if (state.mine && named === "person" && button.closest(".profile-head") && freshForOwner()) return;
    // On your own page, Edit profile where Follow would be (docs/SOCIAL.md U6).
    const own = button.closest(".profile-head")?.querySelector("[data-edit-own]");
    if (own) own.hidden = !state.mine;
    for (const counted of document.querySelectorAll(kind.counted(handle))) {
      // A designer's page draws it as a tile, its number large
      // (api/people.js earnedHtml): kept so, the words beside it.
      const big = counted.querySelector("b");
      const words = counted.querySelector("span");
      // Said once there is one, as every count is.
      counted.hidden = !Number(state.followers);
      if (big && words) {
        big.textContent = number(state.followers);
        words.textContent = state.followers === 1 ? say("follower") : say("followers");
      } else {
        counted.textContent = `${number(state.followers)} ${state.followers === 1 ? say("follower") : say("followers")}`;
      }
    }
  };
  const ask = async () => {
    const mine = ++asks;
    await followsSent();
    const answer = await call(kind.asked(handle));
    if (mine !== asks) return Boolean(state);
    if (answer.status !== 200 || !answer.body.ready) return false;
    state = answer.body;
    draw();
    return true;
  };
  if (known) {
    state = { followers: 0, ...known };
    draw();
  } else if (!(await ask())) {
    // Not live: a later call may make it so.
    wired.delete(button);
    return;
  }
  wired.set(button, (next) => {
    state = { followers: 0, ...next };
    draw();
  });
  // Signed in from the header, or anywhere on the page: drawn again as it
  // stands for them (yours hidden, Following where you follow).
  addEventListener("brickworks:signed-in-done", () => {
    if (!state.signed_in) ask().catch(() => null);
  });
  blockItem?.addEventListener("click", async () => {
    tell("");
    const on = !state.you_block;
    blockItem.disabled = true;
    const done = await blockPerson(handle, blockItem.dataset.blockName || handle, on);
    blockItem.disabled = false;
    const menu = blockItem.closest("details");
    if (menu) menu.open = false;
    if (done.ok) await ask().catch(() => null);
    tell(done.said);
  });
  button.addEventListener("click", async () => {
    tell("");
    if (!state.signed_in) {
      // Signed in since it was drawn (the header, another tab): asked
      // again, not asked to sign in.
      if (!signedIn() && !(await askToSignIn(kind.signIn))) return;
      if (!(await ask())) return;
      if (state.mine || state.you_follow) return;
    }
    asks += 1;
    if (!state.you_follow && !state.may) {
      tell(say(state.why_not));
      return;
    }
    // Drawn at once, as a card's like is, then as the server says; back as
    // it was, and why, if it refuses. Waiting on it took 260-390 ms (site273).
    const was = state;
    const on = !state.you_follow;
    state = { ...state, you_follow: on, followers: Math.max(0, (Number(state.followers) || 0) + (on ? 1 : -1)) };
    draw();
    button.disabled = true;
    const answer = await send(named, handle, on);
    button.disabled = false;
    if (answer.status !== 200) {
      state = was;
      draw();
      tell(answer.body.error ? say(answer.body.error) : say("That did not work just now. Try again in a minute."));
      return;
    }
    state = { ...state, ...answer.body };
    draw();
    tell(state.you_follow ? kind.followed() : "");
  });
}

/// A person to follow, as a row (site.css .person-row): their avatar and
/// their name, each a link to their profile, a line about them ([words]:
/// text, or {html} where some of it is marked as somebody's own words),
/// and Follow, drawn at once from [known], how the page already knows it
/// stands (followButton). The feed's designers to follow, and More like.
export function personRow(one, words, known) {
  const item = document.createElement("li");
  item.className = "person-row";
  item.dataset.handle = one.handle;
  const toProfile = (inner, attrs = {}) => {
    const link = document.createElement("a");
    link.href = `${langAt()}/u/${encodeURIComponent(one.handle)}`;
    for (const [name, value] of Object.entries(attrs)) link.setAttribute(name, value);
    link.append(inner);
    return link;
  };
  const face = document.createElement("template");
  face.innerHTML = avatarHtml({ handle: one.handle, name: one.name, picture: one.picture });
  item.append(toProfile(face.content.firstElementChild, { tabindex: "-1", "aria-hidden": "true", class: "face" }));
  const names = document.createElement("div");
  names.className = "names";
  const name = document.createElement("b");
  name.textContent = String(one.name || one.handle);
  const line = document.createElement("small");
  if (words?.html) line.innerHTML = words.html;
  else line.textContent = (typeof words === "string" && words) || `@${one.handle}`;
  names.append(toProfile(name), line);
  const button = document.createElement("button");
  button.type = "button";
  button.className = "cta ghost small follow";
  button.dataset.follow = one.handle;
  button.textContent = say("Follow");
  const told = document.createElement("span");
  told.className = "said";
  told.setAttribute("role", "status");
  item.append(names, button, told);
  followButton(button, known).catch(() => null);
  return item;
}

const HANDLE = /^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$/;

/// More like the designer whose page this is: [box] (data-alike, their
/// handle) filled with whom the API finds closest, as you may be shown
/// them, and shown once there is one. html[data-alike] says how it went.
async function showAlike(box) {
  const tests = new URLSearchParams(location.search).get("tests") === "1" ? "&tests=1" : "";
  // A follow just sent from another page is in the answer.
  await followsSent();
  const answer = await call(`/api/people?op=alike&handle=${encodeURIComponent(box.dataset.alike)}${tests}`)
    .catch(() => null);
  const designers = answer && answer.status === 200 && Array.isArray(answer.body.designers)
    ? answer.body.designers.filter((one) => one && HANDLE.test(String(one.handle))) : [];
  box.querySelector(".people-list").replaceChildren(...designers.map((one) => personRow(one, { html: alikeHtml(one.alike) },
    { you_follow: false, mine: false, signed_in: signedIn(), may: true, why_not: "", ...(one.follow || {}) })));
  if (answer?.body?.yours === true && designers.length) {
    box.querySelector("h2").textContent = say("Designers like you");
    const note = box.querySelector(".note");
    if (note) note.textContent = say("Their models share the most with yours: themes, tags and parts. Follow them to see what they make next.");
    box.dataset.yours = "";
  }
  box.hidden = designers.length === 0;
  document.documentElement.dataset.alike = !answer || answer.status !== 200 ? "broken" : designers.length ? "shown" : "none";
}

// Who you are and what is new, from the last page, so the next is drawn at
// once: {email, me, count, notifications, feed}, and admin: true for the
// site's owner alone (the server says so to nobody else). me is {handle, name,
// picture}, null for an account with no profile, and undefined until the
// server has said. Kept in this browser, not only this tab: a new tab or
// the next visit, with nothing kept, drew the address's letter until the
// server answered with the name's (avatar368). Forgotten at Sign out
// (account.js).
const KEPT = "brickworks.me";
const keptState = () => {
  try {
    const kept = JSON.parse(localStorage.getItem(KEPT) || "null");
    return kept && kept.email === email() ? kept : null;
  } catch {
    return null;
  }
};
const keepState = (state) => {
  try {
    localStorage.setItem(KEPT, JSON.stringify(state));
  } catch {
    // Asked again on the next page.
  }
};
const shown = (n) => (n > 98 ? "99+" : String(n));

/// A count in the header: on the avatar, on Menu, beside a menu's link.
function badge(n, label = "") {
  const said = document.createElement("span");
  said.className = "count";
  said.textContent = shown(n);
  if (label) said.setAttribute("aria-label", label);
  else said.setAttribute("aria-hidden", "true");
  return said;
}

// Your address, as the header may show it: an orangecheck account's is made
// up (account.js madeUp), never to be shown as theirs.
const addressOf = (state) => (madeUp(state.email) ? "" : state.email || "");

/// Your avatar: your own picture, else your minifigure, else (an account
/// with no profile) the minifigure drawn from your address (minifigOf), and
/// a blank circle until the server has said which. The studio's face draws
/// the same one from the same seed (BwFace, uxfixJ: it drew the address's
/// letter where this drew the minifigure).
function avatarOf(state, size) {
  const { me } = state;
  const made = document.createElement("template");
  made.innerHTML = avatarHtml(me === undefined ? {} : me ? { handle: me.handle, name: me.name, picture: me.picture }
    : { name: addressOf(state) }, { size });
  return made.content.firstElementChild;
}

/// A bar where words will be, until the server has said them.
function bone(kind) {
  const bar = document.createElement("span");
  bar.className = `bone ${kind}`;
  return bar;
}

/// What the account menu holds: who you are and your places, the same on
/// a laptop's avatar and in a phone's Menu (Admin and Sign out after it).
function accountPart(state) {
  const part = document.createElement("div");
  part.className = "account-part";
  const whoIs = document.createElement("p");
  whoIs.className = "menu-who";
  const words = document.createElement("span");
  const name = document.createElement("b");
  const handle = document.createElement("small");
  if (state.me === undefined) {
    name.append(bone("wide"));
    handle.append(bone("short"));
  } else {
    name.textContent = state.me?.name || say("Signed in");
    handle.textContent = state.me?.handle ? `@${state.me.handle}` : addressOf(state);
  }
  words.append(name, handle);
  whoIs.append(avatarOf(state, ""), words);
  const places = document.createElement("nav");
  places.setAttribute("aria-label", say("Your account"));
  // Each place in the page's language: its copy (/de/feed).
  const at = langAt();
  // One account menu, the studio's rows (src/ui/account_panel.gd): Your
  // profile, Your models (the profile's Models tab) and Settings; then only
  // what applies (the beta's rows, Admin) and Sign out (uxaudit5: eight
  // rows here, four in the studio). Notifications and Your feed are the
  // bell's, Saved and Your lists the profile's tabs, Plans, Desktop app,
  // Send feedback and the theme the footer's.
  for (const [href, words, data] of [[`${at}/profile`, say("Your profile"), "profile"],
    [`${at}/profile?tab=models`, say("Your models"), "models"], [`${at}/settings`, say("Settings"), "settings"]]) {
    const link = document.createElement("a");
    link.href = href;
    link.dataset.place = data;
    link.append(words);
    if (location.pathname + location.search === href || (location.pathname === href && !location.search)) link.setAttribute("aria-current", "page");
    places.append(link);
  }
  // For a beta tester the beta hub (an early feature: web/early.js), the
  // beta's page since betahome, added once the server has said.
  earlyOn("beta_hub").then((on) => {
    if (!on || places.querySelector('[data-place="beta-hub"]')) return;
    const hub = document.createElement("a");
    hub.href = `${at}/beta`;
    hub.dataset.place = "beta-hub";
    hub.append(say("Beta hub"));
    if (location.pathname === hub.getAttribute("href")) hub.setAttribute("aria-current", "page");
    const report = places.querySelector('[data-place="report-bug"]');
    if (report) report.before(hub);
    else places.append(hub);
  }).catch(() => null);
  // Report a bug while the beta is open, for everyone, tester or not, and
  // there whether its bar is shown or hidden (bugbar, 2026-11-13): its
  // dialog over the page (heard below). Asked of the bar's script only
  // when theme.js asks for it too: heard off, neither is loaded.
  if (window.brickworksBeta !== "off") {
    import("/betabar.js").then(({ betaState }) => betaState()).then((heard) => {
      if (heard.beta !== "open" || places.querySelector('[data-place="report-bug"]')) return;
      const report = document.createElement("a");
      report.href = `${at}/feedback`;
      report.dataset.place = "report-bug";
      report.dataset.reportBug = "";
      report.append(say("Report a bug"));
      places.append(report);
    }).catch(() => null);
  }
  part.append(whoIs, places);
  return part;
}

/// The bell (uxfixF, as the studio has it): what is new for you, its count
/// over its corner, in [nav] just before [before], your avatar on a laptop,
/// and on a phone, where the nav shows only Open the studio and the bell,
/// just before Menu. It opens the newest five (latestPart, asked as it
/// first opens and kept across its redraws on this page), All
/// notifications, and Your feed while something new is in it. Your avatar
/// carries no count (uxaudit4: the 22 on the avatar was the only bell).
function drawBell(nav, before, state) {
  let bell = nav.querySelector(".bell-menu");
  if (!bell) {
    bell = document.createElement("details");
    bell.className = "more-menu end bell-menu";
    before.before(bell);
  }
  const n = Number(state.count) || 0;
  const summary = bell.querySelector(":scope > summary") || bell.appendChild(document.createElement("summary"));
  summary.className = "icon-btn bell-btn";
  summary.setAttribute("aria-label", n ? say("Notifications, {n} new", { n }) : say("Notifications"));
  summary.title = say("Notifications");
  summary.innerHTML = iconHtml("bell");
  if (n) summary.append(badge(n));
  const list = bell.querySelector(":scope > .menu-list") || bell.appendChild(document.createElement("div"));
  list.className = "menu-list";
  const at = langAt();
  const places = document.createElement("nav");
  places.className = "bell-places";
  places.setAttribute("aria-label", say("Notifications"));
  for (const [href, words, data] of [[`${at}/notifications`, say("All notifications"), "notifications"],
    [`${at}/feed`, say("Your feed"), "feed"]]) {
    const fresh = Number(state[data]) || 0;
    if (data === "feed" && fresh === 0) continue;
    const link = document.createElement("a");
    link.href = href;
    link.dataset.place = data;
    link.append(words);
    if (fresh > 0) link.append(" ", badge(fresh, say("{n} new", { n: fresh })));
    places.append(link);
  }
  const part = document.createElement("div");
  part.className = "bell-part";
  if (latestKept) part.append(latestPart(latestKept));
  part.append(places);
  const again = list.contains(document.activeElement) ? document.activeElement.dataset.place : "";
  list.replaceChildren(part);
  if (again) list.querySelector(`[data-place="${again}"]`)?.focus({ preventScroll: true });
  latestOnOpen(bell);
}

// ---------------------------------------------------------------------------
// The account menu's newest five (inbox, 2026-11-23): the first five groups
// of /notifications as it is now (op=notifications&most=5, which marks
// nothing seen), each its picture (or its icon), its name and its newest
// line, opening its place and reading it there, as the page's own does.
const LANG_Q = () => (/^(?:de|fr|es)$/.test(globalThis.brickworksLang?.code || "") ? `&lang=${globalThis.brickworksLang.code}` : "");

/// What a group's link followed reads (op=notifications_read), as
/// web/notifications.js sends it.
function readOf(one) {
  if (one.achievements) return { achievements: true };
  if (Number(one.announcement) > 0) return { announcement: Number(one.announcement), clicked: false };
  if (one.challenge) return { challenge: Number(one.challenge) };
  if (one.talk) return { talk: Number(one.talk) };
  return one.model ? { model: one.model } : null;
}

/// The newest five asked, once a page: {groups, view} (view the drawing's
/// own helpers, web/notice-view.js), or null.
async function latestAsk() {
  latestAsked ||= Promise.all([call(`/api/people?op=notifications&most=5${LANG_Q()}`), import("/notice-view.js")])
    .catch(() => [null, null]);
  const [answer, view] = await latestAsked;
  const groups = answer && answer.status === 200 && Array.isArray(answer.body.groups) ? answer.body.groups : null;
  if (!groups || !view) {
    latestAsked = null;
    return null;
  }
  return { groups: groups.slice(0, 5), view };
}

/// The newest five as the menu shows them, made from [kept] (latestAsk's).
function latestPart({ groups, view }) {
  const part = document.createElement("div");
  part.className = "menu-latest";
  const head = document.createElement("p");
  head.className = "menu-latest-h";
  head.textContent = say("Newest");
  const list = document.createElement("ul");
  for (const one of groups) {
    const row = (one.rows || [])[0] || {};
    const link = document.createElement("a");
    link.href = Number(one.announcement) > 0 ? view.outside(row.link || one.link) : view.here(row.link || one.link);
    link.dataset.latest = String(one.key || one.model || "");
    if (one.unread) link.classList.add("unread");
    const pic = document.createElement("span");
    pic.className = "pic";
    if (one.picture) {
      const img = document.createElement("img");
      img.src = view.here(one.picture);
      img.alt = "";
      img.width = 48;
      img.height = 36;
      img.decoding = "async";
      pic.append(img);
    } else {
      pic.innerHTML = iconHtml(one.achievements ? "award" : one.challenge ? "build" : Number(one.announcement) > 0 ? "spark"
        : one.follows ? "people" : "comment");
    }
    const words = document.createElement("span");
    words.className = "words";
    const name = document.createElement("b");
    name.textContent = String(one.name || "");
    const what = document.createElement("small");
    what.textContent = String(row.line || "").replace("{who}", String(row.who || ""));
    words.append(name, what);
    link.append(pic, words);
    const body = readOf(one);
    if (body) {
      link.addEventListener("click", () => {
        call("/api/people?op=notifications_read", { method: "POST", body, keepalive: true }).catch(() => null);
      });
    }
    const item = document.createElement("li");
    item.append(link);
    list.append(item);
  }
  if (!groups.length) {
    const none = document.createElement("li");
    none.className = "none";
    none.textContent = say("Nothing yet.");
    list.append(none);
  }
  part.append(head, list);
  return part;
}

/// The newest five drawn into the bell's menu, above All notifications.
async function latestInto() {
  const kept = await latestAsk().catch(() => null);
  if (!kept) return;
  latestKept = kept;
  for (const part of document.querySelectorAll(".site-head .bell-part")) {
    part.querySelector(".menu-latest")?.remove();
    part.prepend(latestPart(kept));
  }
}

/// A menu's opening asks for the newest five, once a page.
function latestOnOpen(menu) {
  if (menu.dataset.latest === "yes") return;
  menu.dataset.latest = "yes";
  menu.addEventListener("toggle", () => {
    if (menu.open && !latestKept) latestInto();
  });
}

/// The owner's console (/admin, docs/ADMIN.md), at the menu's foot above
/// Sign out, for the site's owner alone: drawn only when the server said
/// so (op=feed_count's admin: true, a key nobody else's answer has).
function adminPart(state) {
  if (state.admin !== true) return [];
  const part = document.createElement("div");
  part.className = "menu-owner";
  const link = document.createElement("a");
  link.href = "/admin";
  link.dataset.place = "admin";
  link.innerHTML = iconHtml("gauge");
  link.append(say("Admin"));
  part.append(link);
  return [part];
}

function signOutButton() {
  const button = document.createElement("button");
  button.type = "button";
  button.className = "sign-out";
  button.dataset.signOut = "";
  button.textContent = say("Sign out");
  button.addEventListener("click", () => {
    signOut();
    location.reload();
  });
  return button;
}

function drawSignedOut() {
  // The bar as signed out draws it: a sign-in theme.js found kept, and this
  // page found gone, no longer holds the bell's place (site.css data-signed).
  delete document.documentElement.dataset.signed;
  for (const link of document.querySelectorAll(".site-head a[data-account]")) {
    link.hidden = false;
    link.textContent = say("Sign in");
    // Where a click meant for a new tab goes: /profile, its sign-in open.
    link.href = `${langAt()}/profile?sign-in`;
  }
  for (const made of document.querySelectorAll(".site-head .account-menu, .site-head .bell-menu, .site-head .account-part, .site-head .menu .menu-owner, .site-head .menu .sign-out")) made.remove();
  // Menu as web/_shell.html draws it: three lines, named Menu (uxfixM).
  for (const menu of document.querySelectorAll(".site-head .menu summary")) {
    menu.classList.remove("account-btn");
    menu.innerHTML = iconHtml("menu");
    menu.setAttribute("aria-label", say("Menu"));
  }
}

/// The header for somebody signed in: [state] is who and what is new.
function drawSignedIn(state) {
  // What is new is the bell's (drawBell), never the avatar's.
  const label = say("Your account");
  for (const link of document.querySelectorAll(".site-head a[data-account]")) {
    link.hidden = true;
    link.textContent = say("Account");
  }
  // On a laptop: the avatar, after where Sign in was, opening the menu.
  for (const nav of document.querySelectorAll(".site-head .nav")) {
    const where = nav.querySelector("a[data-account]");
    if (!where) continue;
    let menu = nav.querySelector(".account-menu");
    if (!menu) {
      menu = document.createElement("details");
      menu.className = "more-menu end account-menu";
      where.after(menu);
    }
    // The avatar and its list kept, their insides drawn again: drawn anew,
    // the avatar the focus was on went with it, and the focus fell to the
    // page (sifix, 2026-11-15: the count answering after the sign-in did).
    const summary = menu.querySelector(":scope > summary") || menu.appendChild(document.createElement("summary"));
    summary.className = "account-btn";
    summary.setAttribute("aria-label", label);
    summary.replaceChildren(avatarOf(state, ""));
    drawBell(nav, menu, state);
    const list = menu.querySelector(":scope > .menu-list") || menu.appendChild(document.createElement("div"));
    list.className = "menu-list";
    const place = list.contains(document.activeElement) ? document.activeElement : null;
    const again = place && (place.dataset.place || (place.classList.contains("sign-out") ? "sign-out" : ""));
    list.replaceChildren(accountPart(state), ...adminPart(state), signOutButton());
    if (again) (list.querySelector(`[data-place="${again}"]`) || (again === "sign-out" ? list.querySelector(".sign-out") : null))
      ?.focus({ preventScroll: true });
  }
  // On a phone: Menu is the avatar, and holds the same.
  for (const menu of document.querySelectorAll(".site-head .menu")) {
    const summary = menu.querySelector("summary");
    summary.classList.add("account-btn");
    summary.replaceChildren(avatarOf(state, ""));
    summary.setAttribute("aria-label", say("Menu and your account"));
    const list = menu.querySelector(".menu-list");
    list.querySelector(".account-part")?.remove();
    list.querySelector(".menu-owner")?.remove();
    list.querySelector(".sign-out")?.remove();
    list.querySelector("nav")?.after(accountPart(state));
    list.append(...adminPart(state), signOutButton());
  }
}

/// Your account in the header, and what is new for you: {count,
/// notifications, feed}, or null signed out. [ask]: false on the two pages
/// that clear a count, which ask once they have opened.
export async function showFeedCount({ ask = true } = {}) {
  if (!document.querySelector(".site-head a[data-account]")) return null;
  if (!signedIn()) {
    drawSignedOut();
    return null;
  }
  const kept = keptState() || { email: email(), me: undefined, count: 0, notifications: null, feed: null };
  drawSignedIn(kept);
  if (!ask) return kept;
  const who = email();
  await followsSent();
  const answer = await call("/api/people?op=feed_count").catch(() => null);
  // Heard by the site's notice too (web/notice.js: the notices they hid).
  tellFeedCount(answer?.status === 200 && email() === who ? answer.body : null);
  // Signed out, or in as somebody else, while it was asked (in another
  // tab, m305fix: the count answered after it and drew the avatar back on
  // a tab kept for its typed words): the header as that left it.
  if (!signedIn() || email() !== who) return null;
  if (!answer || answer.status !== 200 || answer.body.signed_in === false) return kept;
  const state = { email: email(), me: answer.body.me || null, count: Number(answer.body.count) || 0,
    notifications: answer.body.notifications ?? null, feed: answer.body.feed ?? null,
    ...(answer.body.admin === true ? { admin: true } : {}) };
  keepState(state);
  drawSignedIn(state);
  return state;
}

/// The tabs of /notifications and /feed: what is new in each, said once
/// there is some ([data-count] in each tab).
export function showTabCounts(state) {
  for (const where of document.querySelectorAll(".tabs [data-count]")) {
    const n = Number(state?.[where.dataset.count]) || 0;
    where.hidden = n === 0;
    where.textContent = n === 0 ? "" : n > 98 ? "99+" : String(n);
  }
}

/// A page of collections' cards, each with its Follow (/collections): how
/// each stands asked once for all of them, not once a card. A server from
/// before that answer is asked a card at a time, as before.
async function followLists(buttons) {
  await followsSent();
  const ids = [...new Set(buttons.map((button) => button.dataset.followList))];
  const answer = await call(`/api/people?op=list_follows&ids=${ids.map(encodeURIComponent).join(",")}`).catch(() => null);
  const follows = answer && answer.status === 200 && answer.body && answer.body.follows;
  for (const button of buttons) {
    if (!follows) followButton(button).catch(() => null);
    else if (follows[button.dataset.followList]?.ready) followButton(button, follows[button.dataset.followList]).catch(() => null);
  }
}

for (const button of document.querySelectorAll("button[data-follow]")) followButton(button).catch(() => null);
for (const box of document.querySelectorAll("[data-alike]")) showAlike(box).catch(() => null);
/// Collections' Follow buttons: all asked at once when there are several.
function followAll(buttons) {
  if (buttons.length > 1) followLists(buttons).catch(() => null);
  else for (const button of buttons) followButton(button).catch(() => null);
}
followAll([...document.querySelectorAll("button[data-follow-list]")]);
// A page of cards put on the page later (web/pager.js): theirs too.
document.addEventListener("pager:drawn", (event) => {
  followAll((event.detail?.items || []).flatMap((one) => [...one.querySelectorAll("button[data-follow-list]")]));
});
// /feed and /notifications ask once they have opened (web/feed.js,
// web/notifications.js), so their own count is cleared first.
showFeedCount({ ask: ![`${langAt()}/feed`, `${langAt()}/notifications`].includes(location.pathname) }).catch(() => null);

// Sign in, in the header and the phone's Menu (signinux, 2026-11-13: the
// owner, "it then takes them to another page where they have to click
// signin again"): one click opens the sign-in dialog over the page the
// person is on. Signed in, they stay there, the header turns into their
// avatar with no reload (showFeedCount, at brickworks:signed-in), and the
// page draws what it shows somebody signed in (brickworks:signed-in-done);
// Not now leaves the page as it was. The link's /profile stays for a click
// meant for a new tab, and for a page whose scripts never ran.
// Its dialogs' code (web/sign-in.js) is not on a page until somebody signs
// in (pagecache): asked for as a pointer comes over Sign in or it has the
// focus, so the dialog does not wait on it after the press.
for (const intent of ["pointerover", "focusin", "touchstart"]) {
  document.addEventListener(intent, (event) => {
    if (event.target instanceof Element && event.target.closest(".site-head a[data-account]")) warmSignIn();
  }, { passive: true });
}
document.addEventListener("click", (event) => {
  const link = event.target instanceof Element ? event.target.closest(".site-head a[data-account]") : null;
  if (!link || signedIn() || event.defaultPrevented || event.button !== 0 || event.metaKey || event.ctrlKey
    || event.shiftKey || event.altKey) return;
  event.preventDefault();
  link.closest("details")?.removeAttribute("open");
  // The focus on the avatar the link became as the dialog goes, the page
  // where it was: the header is sticky, and a plain focus() scrolled the
  // page to its top to show it (sifix, 2026-11-15: 1829 px down at 1280
  // became 1411). The age question, if asked after, gives it back there.
  // First steps at once only where there is nothing else to do: the home
  // page, your profile and your feed; on any other page the person came to
  // do what it is for, and they wait in a snackbar (account.js later).
  const page = location.pathname.replace(/\/$/, "");
  const later = ![langAt(), `${langAt()}/profile`, `${langAt()}/feed`].includes(page);
  askToSignIn(undefined, {
    back: () => [...document.querySelectorAll(".site-head .account-btn")].find((one) => one.checkVisibility()),
    later,
  }).catch(() => { location.href = link.href; });
});

// A link that copies a model into the studio (/app?copy=<id>: a model
// page's Open in the studio, a card's Remix) goes straight there, signed in
// or not: the studio is anybody's and makes the copy on the device for a
// stranger too (trystudio, 2026-12-09). It was asked for an account here
// first (sitewalk3), and every sign-in press in the studio came before any
// part (growth1).

// Send feedback (web/feedback.js): the footer's link, the account menu's
// and /feedback's buttons, each a[data-feedback] or button[data-feedback]
// ("bug", "idea" or "question" chooses it first). And the menus' Report a
// bug (a[data-report-bug]), the beta bar's dialog with the page pictured
// (web/betabar.js reportBug), the menu closed first so it is not in the
// picture. Loaded when pressed, not before; a click meant for a new tab
// still opens /feedback there.
document.addEventListener("click", (event) => {
  const asked = event.target instanceof Element ? event.target.closest("[data-feedback], [data-report-bug]") : null;
  if (!asked || event.defaultPrevented || event.button !== 0 || event.metaKey || event.ctrlKey || event.shiftKey
    || event.altKey) return;
  event.preventDefault();
  asked.closest("details")?.removeAttribute("open");
  const opened = "reportBug" in asked.dataset ? import("/betabar.js").then(({ reportBug }) => reportBug("menu"))
    : import("/feedback.js").then(({ openFeedback }) => openFeedback({ kind: asked.dataset.feedback || "" }));
  opened.catch(() => { location.href = `${langAt()}/feedback`; });
});
addEventListener("brickworks:signed-in", () => showFeedCount().catch(() => null));
// Signed out in another tab (web/account.js): the header back to Sign in at
// once, whether or not the page is loaded again.
addEventListener("brickworks:signed-out", () => showFeedCount().catch(() => null));
