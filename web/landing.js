// What the home page (index.html) does: the feed, and what is around it.
//
// The feed (homefeed, 2026-11-23; docs/SOCIAL.md section 11), #stream: one
// stream of posts (web/home-feed.js draws each), new builds, Talk's threads
// with their latest reply, the month's challenge and its entries, the studio
// to try and builders to follow. Its first posts are in the page as served
// (tools/web/home_shelf.mjs, at the deploy); once the page is in and idle
// the same answers are asked again (FEEDS), each post there already says
// its counts as they are now (a like's, its comments', the newest thing
// said), a number for a number in its own room, and the rest go in under
// it, a page at a time with Show more. A page with no posts in it (a
// checkout's own) draws them all in its skeletons' place. Signed in (a
// sign-in kept here, <html data-signed>, web/theme.js), Share a build and
// the tabs For you (the stream, asked as them: their likes, nobody they
// blocked), Following (/api/people?op=feed, what the people they follow
// made) and New (everything newest first).
//
// Each build's post works in place: Like, Follow and a comment, each asking
// a visitor to sign in on the spot (web/account.js askToSignIn) and going on
// where they were; Share (the device's own share, else the link copied);
// the model turned in 3D in its picture's place (web/viewer3d.js, asked for
// only then) on a hover that stays, or a tap of 3D; and Try it here, the
// studio itself in its post (the app at /app?view=<id>, asked for only on
// the tap), with Open the whole studio, which takes the visitor to it.
//
// Around it, as before (landing, 2026-11-22):
// - #find, the search: its suggestions' script (web/home-find.js) asked for
//   once the field is used, and "/" puts the cursor in it;
// - #challenge, the challenge's post: its days left (and where it runs in
//   rounds, which round and how long it has), or the next one told;
// - #beta, while the beta is open, as its place nears;
// - #sets, four of the LDraw library's biggest sets with a 3D model.
//
// Each says how it ended on <html> (data-feed-live, data-feed-tab,
// data-challenge, data-sets), which tools/web/landing_check.mjs and
// tools/web/homefeed_check.mjs wait on.
import { askToSignIn, call, signedIn } from "/account.js";
import { appAt, challengeInto, counted, escapeHtml, iconButtonHtml, langAt, likeName, number, pictureOf, rangeSaid, say, told } from "/card.js";
import { commentsInCard, replyInCard } from "/composer.js";
import { FIRST, compose, feedItem, houseSaid, keyOf, newestByPerson, personLineHtml, postHtml, postOwnedHtml, postSkeletonHtml,
  villageSaid, weekRowHtml } from "/home-feed.js";
// Signed in with a collection: how much of each post's model they own, on
// a post drawn without it (Following, this week's pick, the served page's).
import "/owned.js";
import { ago, toast } from "/kit.js";
import { studioAhead } from "/studio-ahead.js";

const SET = /^[a-z]{2,8}-[A-Za-z0-9_-]{1,120}$/;
const MODEL = /^[A-Za-z0-9]{10}$/;
const HANDLE = /^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$/;
const SETS = 4;
// Posts put in at a time: the first page's, and each Show more's.
const PAGE = 12;
// The skeletons the stream holds while its posts come, as index.html holds
// them: a row of four at its widest, the fourth shown only there.
const BONES = 4;
const html = document.documentElement;
// The checks' own pool where the address asks for it (?tests=1), as the gallery's and Talk's.
const TESTS = new URLSearchParams(location.search).get("tests") === "1" ? "&tests=1" : "";

/// What [path] answers as JSON, or null: a refusal is read too, since an
/// answer never read keeps the page busy. [mine]: asked with the sign-in
/// kept here (web/account.js call), for what is the person's own.
async function ask(path, { mine = false } = {}) {
  try {
    if (mine && signedIn()) {
      const answer = await call(path);
      return answer.status === 200 ? answer.body : null;
    }
    const reply = await fetch(path, { headers: { accept: "application/json" } });
    const body = await reply.json().catch(() => null);
    return reply.ok ? body : null;
  } catch {
    return null;
  }
}

/// Whether [img] has arrived and decoded.
async function drawn(img) {
  if (!img) return false;
  img.loading = "eager";
  try {
    await img.decode();
  } catch {
    return false;
  }
  return img.naturalWidth > 0;
}

// This week's pick and the challenge, asked once for both.
const shelves = ask(`/api/share?op=shelves${TESTS}`);
// The village (api/_village.js), asked once: the first screen's row and the
// feed's moved-in posts.
const village = ask(`/api/share?op=village${TESTS}`);
village.then(villageRow);
houseRow();

/// [line] (the village row's line) kept at the height it was drawn at while
/// its words change: a line lost moved everything under the row up 23 px on a
/// phone, 24 on a laptop (speed6's home pairs). A window made wider or
/// narrower lets it fit its words again (not a phone's bar showing or hiding
/// as it scrolls: only the height moves).
function heldAsDrawn(line) {
  if (!line || line.style.minHeight) return;
  const wide = innerWidth;
  line.style.minHeight = `${line.getBoundingClientRect().height}px`;
  const fit = () => {
    if (innerWidth === wide) return;
    line.style.minHeight = "";
    removeEventListener("resize", fit);
  };
  addEventListener("resize", fit);
}

/// The village row in a browser whose studio built its first house
/// (home-feed.js houseSaid; returnnext): "Your house is no. 4 in the village"
/// with a way to it, or "Your house is built: put it in the village" with Put
/// it in (/app?village), in place of "Build yours". Its words are this
/// device's, so the village's answer leaves them as they are (villageRow).
function houseRow() {
  const row = document.getElementById("village-row");
  const line = row?.querySelector("p");
  let mark = null;
  try { mark = JSON.parse(localStorage.getItem("brickworks.house") || "null"); } catch { mark = null; }
  const told = houseSaid(mark);
  if (!line || !told) return;
  heldAsDrawn(line);
  const said = document.createElement("span");
  said.dataset.villageSaid = "house";
  said.textContent = told.said;
  const parts = [said];
  told.links.forEach((one, n) => {
    const link = document.createElement("a");
    link.href = one.href;
    link.textContent = one.text;
    if (one.press) link.dataset.press = one.press;
    parts.push(n ? " · " : " ", link);
  });
  line.replaceChildren(...parts);
}

/// The first screen's village row (web/index.html #village-row): the plot
/// the next house takes and the founding number still open, as the answer
/// says them (home-feed.js villageSaid; how many builders have a house once
/// two have, never a count of 0 or 1), and the newest houses' pictures, each
/// a way to its plot. The row's words and link are in the page from the
/// start (written with the numbers at the deploy, tools/web/home_shelf.mjs),
/// so nothing moves when it fills.
function villageRow(got) {
  const row = document.getElementById("village-row");
  if (!row || !got) return;
  const words = villageSaid(got);
  const said = row.querySelector("[data-village-said]");
  // A page the deploy wrote without the numbers (the deployment it read from did not say them yet) keeps its own
  // words, which are true: two sentences in their place would move the feed under the row (CLS, landing_check's
  // served page). A checkout's page, written by nobody, says them.
  // This device's own house said already (houseRow) is never put back to the
  // plot the next house takes.
  const sayable = said?.dataset.villageSaid !== "house" && (said?.dataset.villageSaid === "numbered" || !served);
  if (said && words && sayable && said.textContent !== words) {
    // The words keep the height they were drawn at: the count's line is
    // shorter in every language (heldAsDrawn).
    heldAsDrawn(said.closest("p"));
    said.textContent = words;
  }
  const strip = row.querySelector("[data-village-strip]");
  const houses = (Array.isArray(got.houses) ? got.houses : [])
    .filter((one) => Number(one?.plot) > 0 && /^\/m\/[A-Za-z0-9]{10}\.(?:webp(?:\?v=[a-z0-9]+)?|png)$/.test(String(one.thumb || ""))).slice(0, 5);
  if (!strip || !houses.length) return;
  const at = langAt();
  // The plots left empty stay as they were: a street with room in it.
  const empty = [...strip.querySelectorAll(".plot")].slice(houses.length);
  strip.removeAttribute("aria-hidden");
  strip.replaceChildren(...houses.map((one) => {
    const link = document.createElement("a");
    link.href = `${at}/village?house=${Number(one.plot)}`;
    link.setAttribute("aria-label", say("House no. {n}", { n: Number(one.plot) }));
    const img = document.createElement("img");
    img.src = one.thumb;
    img.alt = "";
    img.width = 48;
    img.height = 36;
    img.decoding = "async";
    link.append(img);
    return link;
  }), ...empty);
}

// ---------------------------------------------------------------------------
// The feed.

const stream = document.getElementById("stream");
const more = document.getElementById("feed-more");
const streamSaid = document.getElementById("stream-said");
const tabList = document.getElementById("feed-tabs");
const tabs = tabList ? [...tabList.querySelectorAll('[role="tab"]')] : [];
const served = stream?.dataset.stream === "served";
// The stream drawn again for somebody who just signed in, as them: a like
// they signed in for waits on it (like).
let signedInDraw = Promise.resolve();

/// What the stream is made of, for [tab], each answer kept by the CDN for
/// somebody signed out; signed in, the lists and the latest are asked as
/// them (mine=1), so a post says what they liked and leaves out whom they
/// blocked. [page] the lists' page.
function feeds(tab, page = 1) {
  const mine = signedIn();
  const as = mine ? "&mine=1" : "";
  return {
    top: ask(`/api/share?op=list&page=${page}&sort=top${as}${TESTS}`, { mine }),
    newest: ask(`/api/share?op=list&page=${page}&sort=newest${as}${TESTS}`, { mine }),
    shelves,
    challenge: page === 1 ? ask(`/api/people?op=challenge${TESTS}`) : null,
    talk: page === 1 ? ask(`/api/people?op=talk_latest&n=6&reply=1&talking=24${TESTS}`) : null,
    latest: page === 1 ? ask(`/api/people?op=latest${as}${TESTS}`, { mine }) : null,
    village: page === 1 ? village : null,
  };
}

/// Every answer of [asked] (feeds'), once in.
async function answers(asked) {
  const keys = Object.keys(asked);
  const got = await Promise.all(keys.map((key) => asked[key]));
  return Object.fromEntries(keys.map((key, i) => [key, got[i]]));
}

/// The posts the stream holds, by what each is (home-feed.js keyOf).
function postKey(post) {
  const kind = post.dataset.kind;
  if (kind === "build" || kind === "try") return `${kind}:${post.dataset.id}`;
  if (kind === "talk") return `talk:${post.dataset.thread}`;
  if (kind === "photo") return `photo:${post.dataset.photo}`;
  return `${kind}:`;
}
const shownKeys = () => new Set([...stream.querySelectorAll(":scope > .post:not(.skeleton)")].map(postKey));

/// Whether [items] (the feed as composed now) lead with other builds than the stream's posts do: the builds
/// ahead of its first post of another kind (For you's first two, home-feed.js FOR_YOU), each by its key; the
/// live builds web/live-now.js puts at its head are no post of the feed's.
function ledOtherwise(items) {
  const lead = (keys) => {
    const builds = [];
    for (const key of keys) {
      if (!key.startsWith("build:")) break;
      builds.push(key);
    }
    return builds.join(" ");
  };
  return lead(items.map(keyOf)) !== lead([...stream.querySelectorAll(":scope > .post:not(.skeleton, .live)")].map(postKey));
}

/// Each post put in from an item, by the item it was made from: a post given
/// back to what waits (even) goes back as its item.
const itemOf = new WeakMap();

/// [items] as posts, ready to put in: each a post element, its picture not
/// yet asked for unless [eager].
function postsOf(items, { eager = 0 } = {}) {
  const made = document.createElement("template");
  return items.map((item, i) => {
    made.innerHTML = postHtml(item, { eager: i < eager });
    const post = made.content.firstElementChild;
    if (post) itemOf.set(post, item);
    return post;
  }).filter(Boolean);
}

/// The builds open to watchers this moment, which lead the stream: web/live-now.js puts them in at its head and
/// says so ("brickworks:live"), and a draw of the stream keeps them there (samecards).
const livePosts = () => [...stream.querySelectorAll(":scope > .post.live")];
/// The posts the stream shows, the live builds among them, the skeletons not.
const shownPosts = () => [...stream.querySelectorAll(":scope > .post:not(.skeleton)")];
/// How many more posts make the stream's rows whole at every width: PAGE (12) is a whole number of rows at one,
/// two, three and four columns, so the stream's posts, the live builds leading it counted, are a multiple of it
/// while there is more to show (a whole page, PAGE, when they are already).
const toWhole = () => PAGE - (shownPosts().length % PAGE);

/// The stream's rows whole again (samecards: two live builds in a row of three left a hole beside them): what
/// waits put in to the next whole page, or, with too little waiting and more to ask for, the posts past the last
/// whole page given back to what waits, for Show more. At the stream's end, its last row is what is left. Run
/// after each draw and put-in, and when the live builds change.
function even() {
  const own = [...stream.querySelectorAll(":scope > .post:not(.skeleton, .live)")];
  if (!own.length || stream.getAttribute("aria-busy") === "true") return;
  const over = shownPosts().length % PAGE;
  if (!over) return;
  if (waiting.length >= PAGE - over) {
    putIn(PAGE - over);
    return;
  }
  if (ended && !waiting.length) return;
  const back = own.slice(-over);
  if (back.length === over && back.every((post) => itemOf.has(post))) {
    waiting.unshift(...back.map((post) => itemOf.get(post)));
    for (const post of back) post.remove();
  }
  more.hidden = waiting.length === 0 && ended;
}
document.addEventListener("brickworks:live", () => even());

/// A post already in the page, told what is so now: its like (pressed for
/// whoever likes it, and its count), its comments' count, and the newest
/// thing said of it. Each in the room it has, so nothing moves.
function freshen(post, item) {
  if (item.kind !== "build") return;
  const model = item.model;
  const like = post.querySelector("[data-like]");
  if (like) drawLike(like, model.liked === true, Number(model.likes) || 0, String(model.name || ""));
  const comments = post.querySelector(".post-acts [data-say]");
  if (comments) {
    const made = document.createElement("template");
    made.innerHTML = iconButtonHtml({ icon: "comment", name: say("Comments on {name}", { name: String(model.name || "") }),
      count: model.comments, one: "comment", small: true });
    const fresh = made.content.firstElementChild;
    comments.setAttribute("aria-label", fresh.getAttribute("aria-label"));
    comments.replaceChildren(...fresh.childNodes);
  }
  // How much of it they own (canbuild), as the list asked as them said it:
  // a post the page was served with is drawn for everybody, without it.
  const pieces = Number(model.owned?.pieces);
  if (Number.isInteger(pieces) && pieces > 0 && !post.querySelector(".owned")) {
    post.dataset.owned = `${Math.min(Math.max(Number(model.owned.have) || 0, 0), pieces)}/${pieces}`;
    const line = postOwnedHtml(model.owned);
    if (line) (post.querySelector(".post-made") || post.querySelector(".post-title"))?.insertAdjacentHTML("afterend", line);
  }
  const drawnNow = postsOf([item])[0] || null;
  remark(post, drawnNow);
  // What was said, and "n more", where nobody is saying something there.
  const talk = post.querySelector(".post-talk");
  if (talk && !talk.__said) {
    const fresh = drawnNow?.querySelector(".post-talk");
    if (fresh && fresh.innerHTML !== talk.innerHTML) talk.replaceWith(fresh);
  }
}

/// A build's post told its marks as [fresh] (the same post drawn now) has
/// them: the week's pick (data-pick, its pill and the owner's note) and
/// ✓ Tested. With no [fresh] (a served post the stream no longer holds) it
/// is not the pick. The page is served with the deploy's posts
/// (tools/web/home_shelf.mjs): one drawn as that week's pick kept saying
/// Week's pick once the cron had picked another, while /gallery named the
/// new one (weekpick, stale3, 2026-12-21). On its picture, so nothing moves;
/// a stale note under the title goes.
function remark(post, fresh) {
  if (fresh?.dataset.pick === "yes") post.dataset.pick = "yes";
  else delete post.dataset.pick;
  const pic = post.querySelector(".post-pic");
  const marks = pic?.querySelector(":scope > .marks");
  if (fresh) {
    const now = fresh.querySelector(".post-pic > .marks");
    if (marks && now) {
      if (marks.innerHTML !== now.innerHTML) marks.replaceWith(now);
    } else if (now) pic?.querySelector(":scope > a.pic")?.after(now);
    else marks?.remove();
  } else {
    marks?.querySelector(".pill.new")?.remove();
    if (marks && !marks.children.length) marks.remove();
  }
  const note = post.querySelector(".pick-note");
  const noteNow = fresh?.querySelector(".pick-note") || null;
  if (note && noteNow) {
    if (note.innerHTML !== noteNow.innerHTML) note.replaceWith(noteNow);
  } else if (noteNow) post.querySelector(".post-title")?.after(noteNow);
  else note?.remove();
}

/// The times in [root]'s posts said as a time ago, in the page's language.
function sayWhen(root) {
  for (const time of root.querySelectorAll(".post time[datetime]")) {
    const said = ago(time.dateTime);
    if (said) time.textContent = said;
  }
}

// What the stream is showing: which tab, which of its lists' pages has been
// asked, and what is left of what was asked, to put in with Show more.
let tab = "foryou";
let page = 1;
let waiting = [];
let ended = false;
// Which draw is current: one begun since (another tab, a sign-in) makes an
// older one's answers stale, and they are dropped.
let run = 0;

/// The stream's skeletons in its place, while its posts are asked for.
function bones() {
  const made = document.createElement("template");
  made.innerHTML = Array.from({ length: BONES }, postSkeletonHtml).join("");
  stream.replaceChildren(...livePosts(), ...made.content.children);
}

/// The feed that did not come, said in the stream's place as one row (the
/// one loading pattern, site.css .state): [words], and Retry, which puts the
/// skeletons back and asks again.
function broken(words) {
  const row = document.createElement("p");
  row.className = "state";
  row.setAttribute("role", "alert");
  const retry = document.createElement("button");
  retry.type = "button";
  retry.className = "link";
  retry.textContent = say("Retry");
  retry.addEventListener("click", () => {
    bones();
    draw();
  });
  row.append(`${words} `, retry);
  stream.replaceChildren(...livePosts(), row);
}

/// Show more's page that did not come: said under the stream, the button
/// saying Retry, which asks for that page again, as the gallery's pager
/// does (web/pager.js trouble); "" puts Show more back.
function moreTrouble(words) {
  if (!words && !("trouble" in more.dataset)) return;
  more.toggleAttribute("data-trouble", Boolean(words));
  streamSaid.textContent = words;
  more.textContent = words ? say("Retry") : say("Show more");
}

/// Puts in up to [count] of what is waiting (what makes the rows whole: a page), under what is there, and says
/// whether there is more.
function putIn(count = toWhole()) {
  const items = waiting.splice(0, count);
  const posts = postsOf(items);
  stream.append(...posts);
  sayWhen(stream);
  liven(posts);
  more.hidden = waiting.length === 0 && ended;
  return posts.length;
}

/// The stream for [tab] from what the server says now. On the page's first
/// draw, the posts the page was served with stay where they are, told
/// their counts; the rest go in after them. Otherwise (a tab chosen, a
/// sign-in) what is there makes way for the new.
async function draw({ first = false, kept = false } = {}) {
  const mine = ++run;
  page = 1;
  ended = false;
  stream.setAttribute("aria-busy", "true");
  moreTrouble("");
  streamSaid.textContent = "";
  let items;
  // What went wrong, in words, when Following's answer did not come.
  let failed = "";
  // Whether the gallery's newest list came: only one that did may say the served posts' lead is gone.
  let listed = false;
  if (tab === "following") {
    const got = await following(mine);
    if (!got) return;
    items = got.items;
    failed = got.failed || "";
  } else {
    const got = await answers(feeds(tab, 1));
    if (mine !== run) return;
    listed = Array.isArray(got.newest?.models);
    drawPerson(got.newest);
    items = compose(got, { tab, tests: Boolean(TESTS) });
    // How much of each they own (canbuild), as the lists asked as them say
    // it, on a post made from an answer that does not (the week's pick, from
    // the shelves the CDN keeps for everybody): drawn with it, not after.
    const owned = new Map([...(got.top?.models || []), ...(got.newest?.models || [])]
      .filter((model) => model?.owned).map((model) => [String(model.id), model.owned]));
    for (const item of items) {
      if (item.kind === "build" && item.model && !item.model.owned && owned.has(String(item.model.id))) {
        item.model = { ...item.model, owned: owned.get(String(item.model.id)) };
      }
    }
    ended = !(got.top?.more || got.newest?.more);
  }
  if (mine !== run) return;
  // Kept too after a sign-in: what they were doing in a post (a comment
  // typed, a like) stays where it is, the post told what is so for them.
  // The served posts are the deploy's (tools/web/home_shelf.mjs): kept only
  // while the builds leading them still lead, or while the person is in
  // one (its 3D turning, a control of it focused). A model shared since led
  // a stranger's feed only from the next deploy (rel-m540: Benny's of 02:00Z
  // under the six of the preview's deploy at 00:22Z).
  const holding = () => first && served && (Boolean(turning) || stream.contains(document.activeElement));
  let keep = kept || (first && served && !(listed && ledOtherwise(items))) || holding();
  // A first page whose pictures are in before it goes in: drawn whole, these
  // very posts. New ones made from the same items had theirs still to come,
  // and these asked for none: made in postsOf's template, whose pictures
  // never load, and moved into the page, which asks for nothing until each
  // address is set again. The first post was pictureless as the feed said
  // it was in (its .png asked only once it was in the stream).
  let head = [];
  if (!keep) {
    waiting = items;
    head = postsOf(waiting.slice(0, Math.min(FIRST, waiting.length)), { eager: first ? 1 : 0 }).map((post) => document.adoptNode(post));
    if (first) {
      await Promise.all(head.slice(0, 3).map((post) => {
        const img = post.querySelector(".post-pic img");
        const src = img?.getAttribute("src");
        if (src) {
          img.loading = "eager";
          img.setAttribute("src", src);
        }
        return drawn(img).catch(() => false);
      }));
    }
    if (mine !== run) return;
    // Begun in a served post while those came: it stays, as above.
    keep = holding();
  }
  if (keep) {
    // Told what is so now, each served post that is still in the stream.
    const byKey = new Map(items.map((item) => [keyOf(item), item]));
    for (const post of stream.querySelectorAll(":scope > .post:not(.skeleton)")) {
      const item = byKey.get(postKey(post));
      if (item) freshen(post, item);
      else if (post.dataset.pick) remark(post, null);
    }
    const shown = shownKeys();
    waiting = items.filter((item) => !shown.has(keyOf(item)));
    html.dataset.feedLive = items.length ? "same" : "none";
    sayWhen(stream);
    liven([...stream.querySelectorAll(":scope > .post")]);
  } else {
    waiting = items.slice(head.length);
    stream.replaceChildren(...livePosts(), ...head);
    sayWhen(stream);
    liven(head);
    html.dataset.feedLive = items.length ? "changed" : "none";
  }
  // Up to a whole page, the live builds leading the stream counted: the
  // served posts made up to it, so the stream's rows are whole at one to
  // four columns while there is more (samecards: 6 and 12 more left a row
  // of two under 4 columns, Show more still there).
  if (!keep) putIn();
  else if (toWhole() < PAGE) putIn();
  more.hidden = waiting.length === 0 && ended;
  if (!stream.querySelector(".post:not(.skeleton)")) {
    more.hidden = true;
    if (tab === "following" && !failed) {
      stream.replaceChildren();
      streamSaid.textContent = say("Nothing from the people you follow yet. Follow builders from their posts, and what they make comes here.");
    } else {
      // For you and New are never empty (the house's own builds are in
      // them): nothing to show is an answer that did not come.
      broken(failed || say("Brickworks could not show the feed just now."));
    }
  } else if (tab === "following" && !followOthers) {
    // Their own posts alone (a newcomer's first build): under them, how
    // the tab fills.
    streamSaid.textContent = say("Nothing from the people you follow yet. Follow builders from their posts, and what they make comes here.");
  }
  stream.setAttribute("aria-busy", "false");
  even();
  html.dataset.feedTab = tab;
  challenge();
}

/// The person on the first screen (index.html #home-person, home-feed.js
/// personLineHtml): the line the page was served with (tools/web/
/// home_shelf.mjs) drawn again from the gallery's newest list as it is now,
/// in its place, its picture the served copy while it is the same model;
/// put in under the actions where the page had none; taken away when no
/// builder has a model there. A list that did not come changes nothing.
function drawPerson(newest) {
  if (!newest) return;
  const place = document.getElementById("home-person");
  const made = personLineHtml(newestByPerson(newest));
  if (!made) return place?.remove();
  const fresh = document.createRange().createContextualFragment(made).firstElementChild;
  if (place) {
    const before = place.querySelector("img");
    const after = fresh.querySelector("img");
    if (before && after && before.dataset.from === after.getAttribute("src")) after.replaceWith(before);
    place.replaceWith(fresh);
  } else {
    // In its cell of the row under the cards, ahead of the village (index.html).
    document.getElementById("village-row")?.before(fresh);
  }
}

/// The Following tab's posts: what the people the person follows made,
/// newest first (/api/people?op=feed, as /feed shows it, which marks it
/// seen), from [before] (the last post's time) for Show more: {items}, or
/// {items: [], failed} with what went wrong in words when the answer did not
/// come, for the caller to say in its place; null when the draw went stale.
let followBefore = null;
// Whether Following's first page had anybody's posts but the person's own.
let followOthers = true;
async function following(mine, before = null) {
  // A Follow pressed a moment ago is shown pressed at once, its answer
  // still coming: asked before it, the tab said nobody was followed
  // (checkdrift, 2026-11-23, Follow then Following at once).
  if (followModule) await (await followModule).followsSettled().catch(() => null);
  const lang = langAt() ? `&lang=${langAt().slice(1)}` : "";
  const answer = await call(`/api/people?op=feed${lang}${before ? `&before=${encodeURIComponent(before)}` : ""}`).catch(() => null);
  if (mine !== run) return null;
  if (!answer || answer.status !== 200) {
    return { items: [], failed: told(answer?.body?.error, say("Brickworks could not show your feed just now.")) };
  }
  const rows = Array.isArray(answer.body.rows) ? answer.body.rows : [];
  ended = !answer.body.more || !rows.length;
  followBefore = rows.length ? rows[rows.length - 1].at : null;
  // Their own posts come too (supabase/feed_self.sql); with nobody else's
  // among them, the tab still says how to fill it.
  if (!before) followOthers = rows.some((row) => row?.mine !== true);
  // A model shared and then given a new version is one post, its newest.
  const seen = before ? shownKeys() : new Set();
  return { items: rows.map(feedItem).filter((item) => {
    if (!item || seen.has(keyOf(item))) return false;
    seen.add(keyOf(item));
    return true;
  }) };
}

/// Show more: what was asked and not shown yet, then the lists' next page,
/// mixed as the first was. A page that did not come is said, and the button
/// stays, saying Retry: it used to go, as if the feed had ended.
async function showMore() {
  // A whole page when enough waits (or all of it at the end); else the next
  // page asked first, so Show more never leaves a short row with more to come.
  if (waiting.length >= toWhole() || (ended && waiting.length)) {
    putIn();
    return;
  }
  if (ended) {
    more.hidden = true;
    return;
  }
  const mine = run;
  moreTrouble("");
  more.setAttribute("aria-busy", "true");
  if (tab === "following") {
    const got = await following(mine, followBefore);
    more.removeAttribute("aria-busy");
    if (!got || mine !== run) return;
    if (got.failed) {
      moreTrouble(say("That page did not load just now."));
      return;
    }
    waiting = [...waiting, ...got.items];
    if (waiting.length) putIn();
    more.hidden = waiting.length === 0 && ended;
    return;
  }
  page += 1;
  const got = await answers(feeds(tab, page));
  more.removeAttribute("aria-busy");
  if (mine !== run) return;
  // Neither list answered: that page again on Retry.
  if (!got.top && !got.newest) {
    page -= 1;
    moreTrouble(say("That page did not load just now."));
    return;
  }
  ended = !(got.top?.more || got.newest?.more);
  waiting = [...waiting, ...compose(got, { tab, skip: new Set([...shownKeys(), ...waiting.map(keyOf)]), tests: Boolean(TESTS) })];
  if (!waiting.length) {
    ended = true;
    more.hidden = true;
    return;
  }
  putIn();
}

/// [chosen] shown: its tab pressed, and the stream drawn for it.
function choose(chosen, { focus = false } = {}) {
  for (const one of tabs) {
    const on = one === chosen;
    one.setAttribute("aria-selected", String(on));
    one.tabIndex = on ? 0 : -1;
  }
  if (focus) chosen.focus();
  tab = chosen.dataset.tab;
  bones();
  draw();
}

if (stream) {
  tabList?.addEventListener("click", (event) => {
    const one = event.target instanceof Element ? event.target.closest('[role="tab"]') : null;
    if (one && one.getAttribute("aria-selected") !== "true") choose(one);
  });
  // The arrows, Home and End move along the tabs, and show each.
  tabList?.addEventListener("keydown", (event) => {
    const at = tabs.indexOf(document.activeElement);
    if (at < 0) return;
    const to = { ArrowRight: at + 1, ArrowLeft: at - 1, Home: 0, End: tabs.length - 1 }[event.key];
    if (to === undefined) return;
    event.preventDefault();
    choose(tabs[(to + tabs.length) % tabs.length], { focus: true });
  });
  more.addEventListener("click", () => showMore());
  // The page's own posts first: asked again once the page is in and idle.
  const again = () => draw({ first: true });
  if (served) (window.requestIdleCallback || ((work) => setTimeout(work, 200)))(again, { timeout: 3000 });
  else again();
  // Signed in or out, here or in another part of the page: drawn for them.
  addEventListener("brickworks:signed-in", () => {
    // The visitor's band gives way to the search row (318 px to 76 at
    // 1280): the post somebody signed in from, liked or commented on, kept
    // where it is on the screen, not 242 px up and off it (checkdrift,
    // 2026-11-23). With the dialog over the page, the browser's own
    // anchoring does not hold it.
    const held = [...stream.querySelectorAll(":scope > .post")].find((post) => post.getBoundingClientRect().bottom > 0);
    const was = held?.getBoundingClientRect().top;
    html.dataset.signed = "in";
    if (held && held.isConnected) scrollBy(0, held.getBoundingClientRect().top - was);
    signedInDraw = draw({ kept: tab === "foryou" }).catch(() => null);
  });
  addEventListener("brickworks:signed-out", () => {
    delete html.dataset.signed;
    if (tab !== "foryou" && tabs[0]) choose(tabs[0]);
    else draw();
  });
}

// --- in each post -----------------------------------------------------------

/// [button], a post's like, drawn as [liked] with [likes].
function drawLike(button, liked, likes, name) {
  const made = document.createElement("template");
  made.innerHTML = iconButtonHtml({ icon: "like", name: likeName(name), count: likes, one: "like", pressed: liked, small: true });
  const fresh = made.content.firstElementChild;
  button.setAttribute("aria-pressed", fresh.getAttribute("aria-pressed"));
  button.setAttribute("aria-label", fresh.getAttribute("aria-label"));
  button.replaceChildren(...fresh.childNodes);
}

const nameOf = (post) => post?.querySelector(".post-title a")?.textContent || "";

/// A like from a post: counted at once, then as the server counts it; a
/// visitor is asked to sign in first, there and then.
async function like(button) {
  const id = button.dataset.like;
  if (!MODEL.test(id)) return;
  if (!signedIn()) {
    if (!(await askToSignIn("Sign in to like it: we email you a code, no password."))) return;
    // Signed in, the stream is drawn again as them: the like goes on the
    // post as drawn then, or a draw answered before it would take it off
    // the screen (checkdrift, 2026-11-23, once First steps stopped holding
    // it back); and liked before, it stays liked, not taken back.
    await signedInDraw;
    button = stream.querySelector(`[data-like="${id}"]`) || button;
    if (button.getAttribute("aria-pressed") === "true") return;
  }
  const name = nameOf(button.closest(".post"));
  const was = button.getAttribute("aria-pressed") === "true";
  const count = Number(button.querySelector(".n")?.textContent.replace(/\D/g, "")) || 0;
  const all = [...stream.querySelectorAll(`[data-like="${id}"]`)];
  for (const one of all) drawLike(one, !was, Math.max(0, count + (was ? -1 : 1)), name);
  // Every post of the model waits on the one answer: a press on its other
  // post while it goes would send the other way, the answers in any order.
  for (const one of all) one.disabled = true;
  const answer = await call(`/api/people?op=like&id=${id}`, { method: "POST", body: { on: !was } }).catch(() => ({ status: 0, body: {} }));
  for (const one of all) one.disabled = false;
  if (answer.status === 200) {
    for (const one of all) drawLike(one, answer.body.liked === true, Number(answer.body.likes) || 0, name);
    return;
  }
  for (const one of all) drawLike(one, was, count, name);
  toast(told(answer.body?.error, say("That did not work just now. Try again.")));
}

/// The link to [id]'s page, shared with the device's own share where it has
/// one, else copied.
async function share(button) {
  const id = button.dataset.share;
  if (!MODEL.test(id)) return;
  // Its one address: whoever opens it reads it in their own language.
  const url = `${location.origin}/m/${id}`;
  const name = button.dataset.name || nameOf(button.closest(".post"));
  if (navigator.share) {
    try {
      await navigator.share({ title: name, url });
      return;
    } catch (trouble) {
      if (trouble?.name === "AbortError") return;
    }
  }
  try {
    await navigator.clipboard.writeText(url);
    toast(say("Link copied"));
  } catch {
    toast(url);
  }
}

/// What a post's comment and reply buttons open: the composer in the post
/// (web/composer.js), the same as under a row of Talk and on the full pages.
function talkIn(pressed) {
  const post = pressed.closest(".post");
  if (!post) return;
  if (pressed.matches("[data-reply-thread]")) {
    const lang = langAt() ? langAt().slice(1) : "";
    replyInCard(post, Number(pressed.dataset.replyThread), { opener: pressed, tests: TESTS, lang });
  } else if (pressed.matches("[data-more]") && MODEL.test(pressed.dataset.more)) {
    commentsInCard(post, pressed.dataset.more, { all: true, tests: TESTS });
  } else if (MODEL.test(pressed.dataset.say)) {
    commentsInCard(post, pressed.dataset.say, { opener: pressed, tests: TESTS });
  }
}

// The people the stream's Follow buttons follow, each asked once: a page of
// posts by one builder asks about them once, not once a post.
const follows = new Map();
let followModule = null;

/// Each Follow of [posts] made live (web/follow.js followButton), drawn as
/// the server has it for whoever is signed in; signed out, Follow, which
/// asks them to sign in on the spot.
async function liven(posts) {
  const buttons = posts.flatMap((post) => [...post.querySelectorAll("button[data-follow]")]).filter((one) => !one.dataset.live);
  if (!buttons.length) return;
  followModule ||= import("/follow.js");
  const { followButton } = await followModule;
  for (const button of buttons) {
    const handle = button.dataset.follow;
    if (!HANDLE.test(handle)) continue;
    button.dataset.live = "yes";
    if (!signedIn()) {
      followButton(button, { you_follow: false, mine: false, signed_in: false, may: true, why_not: "" });
      continue;
    }
    if (!follows.has(handle)) follows.set(handle, ask(`/api/people?op=follows&handle=${encodeURIComponent(handle)}`, { mine: true }));
    follows.get(handle).then((state) => (state && state.ready ? followButton(button, state) : followButton(button)));
  }
}

// --- the model in 3D, in its picture's place --------------------------------

let turning = null;
let styled = false;

/// [post]'s model turned in 3D over its picture (web/viewer3d.js, three.js
/// and all, asked for only now; its looks web/view3d.css), turning on its
/// own until taken hold of. [how] what asked: "hover" closes it again when
/// the pointer leaves.
function turn(post, how) {
  const pic = post.querySelector(".post-pic");
  const link = pic?.querySelector("a.pic");
  if (!link || !link.dataset.scene) return;
  if (turning?.post === post) return;
  closeTurn();
  if (!styled) {
    styled = true;
    const sheet = document.createElement("link");
    sheet.rel = "stylesheet";
    sheet.href = "/view3d.css";
    document.head.append(sheet);
  }
  pic.classList.add("showcase");
  const name = nameOf(post) || say("The model");
  const shell = document.createElement("div");
  shell.className = "view3d";
  shell.dataset.state = "loading";
  shell.dataset.how = how === "hover" ? "mouse" : how;
  shell.setAttribute("aria-busy", "true");
  shell.innerHTML = '<div class="stage" tabindex="0" role="application"></div>'
    + '<div class="view3d-bar" aria-hidden="true"><span></span></div><p class="view3d-said" role="status"></p>';
  shell.querySelector(".stage").setAttribute("aria-roledescription", say("3D view"));
  shell.querySelector(".stage").setAttribute("aria-label", say("{name} in 3D", { name }));
  shell.querySelector(".view3d-said").textContent = say("Getting the model in 3D…");
  pic.append(shell);
  const button = pic.querySelector("[data-turn]");
  button?.setAttribute("aria-pressed", "true");
  const asked = Math.round(performance.now());
  const id = post.dataset.id;
  const view = import("/viewer3d.js")
    .then((made) => made.open3d(shell, { scene: link.dataset.scene, name, app: appAt(`view=${id}`), how: how === "hover" ? "mouse" : how,
      look: "app", spin: true, card: true, timings: { asked }, closed: () => { if (turning?.shell === shell) closeTurn(); } }))
    .catch(() => {
      shell.dataset.state = "failed";
      shell.querySelector(".view3d-said").textContent = say("The 3D view could not load. The picture is still here; try again in a moment.");
      setTimeout(() => { if (turning?.shell === shell) closeTurn(); }, 4000);
      return null;
    });
  turning = { post, shell, view, how };
  html.dataset.feedTurn = id;
}

function closeTurn() {
  if (!turning) return;
  const { post, shell, view } = turning;
  turning = null;
  view.then((one) => one && one.close()).catch(() => null);
  shell.remove();
  post.querySelector("[data-turn]")?.setAttribute("aria-pressed", "false");
  delete html.dataset.feedTurn;
}

// A pointer brought to a picture and resting there a moment turns it;
// leaving puts the picture back. A finger taps 3D. Somebody who asked for
// less motion is never shown it unasked. A picture that came under a
// pointer left still, the page scrolled by the wheel under it, is not
// asked for: the browser tells the page the pointer is over it all the
// same, and a laptop's visitor reading down the feed was sent three.js and
// a model's scene (/viewer3d.js, /view3d.css, /m/<id>/scene.json) at every
// pause (homefix, 12-19). The pointer's place on the screen, which a
// scroll leaves as it is, says whether it moved.
const stillPlease = matchMedia("(prefers-reduced-motion: reduce)").matches;
const finePointer = matchMedia("(hover: hover) and (pointer: fine)").matches;
let resting = null;
let restingOn = null;
let pointerWas = "";
let pointerMoved = false;
if (stream && finePointer && !stillPlease) {
  addEventListener("pointermove", (event) => {
    const at = `${event.screenX},${event.screenY}`;
    pointerMoved = at !== pointerWas;
    pointerWas = at;
  }, { capture: true, passive: true });
  stream.addEventListener("pointermove", (event) => {
    if (event.pointerType !== "mouse" || !pointerMoved) return;
    const pic = event.target instanceof Element ? event.target.closest(".post.build .post-pic") : null;
    const post = pic?.closest(".post");
    if (!post || turning?.post === post || restingOn === post) return;
    clearTimeout(resting);
    restingOn = post;
    resting = setTimeout(() => {
      restingOn = null;
      turn(post, "hover");
    }, 700);
  }, { passive: true });
  stream.addEventListener("pointerout", (event) => {
    const pic = event.target instanceof Element ? event.target.closest(".post.build .post-pic") : null;
    if (!pic || (event.relatedTarget instanceof Node && pic.contains(event.relatedTarget))) return;
    clearTimeout(resting);
    restingOn = null;
    if (turning?.post === pic.closest(".post") && turning.how === "hover") closeTurn();
  });
}

// --- the studio, in the feed ------------------------------------------------

/// The studio itself in [post]'s picture's place, on the visitor's tap: the
/// app at /app?view=<id>, the model to turn, play with and build step by
/// step; its Open in Brickworks, and the post's Open the whole studio, take
/// the whole window to the studio with it (/app?copy=<id>). Nothing of the
/// app is asked for before the tap. The page is not cross-origin isolated
/// (its sign-in popups), so the studio here starts the engine without
/// threads (src/boot/shell.html), which deploy.sh frames for the site's own
/// pages only.
function tryHere(button) {
  const post = button.closest(".post");
  const stage = post?.querySelector("[data-try-stage]");
  const id = button.dataset.try;
  if (!stage || !MODEL.test(id) || stage.querySelector("iframe")) return;
  stage.dataset.state = "loading";
  const said = document.createElement("p");
  said.className = "try-said";
  said.setAttribute("role", "status");
  said.textContent = say("Opening the studio…");
  const frame = document.createElement("iframe");
  frame.title = say("The Brickworks studio, with {name}", { name: nameOf(post) || say("a model") });
  frame.src = appAt(`view=${id}`);
  frame.allow = "fullscreen; clipboard-write";
  frame.setAttribute("allowfullscreen", "");
  // The studio's ways out (Open in Brickworks, the newest version) take the
  // whole window (src/main.gd WHOLE_WINDOW), not this frame.
  frame.addEventListener("load", () => {
    stage.dataset.state = "ready";
    html.dataset.feedTry = "open";
  }, { once: true });
  stage.append(frame, said);
  html.dataset.feedTry = "loading";
}

if (stream) {
  stream.addEventListener("click", (event) => {
    const at = event.target instanceof Element ? event.target : null;
    const pressed = at?.closest("[data-like], [data-say], [data-more], [data-reply-thread], [data-share], [data-turn], [data-try]");
    if (!pressed || pressed.disabled) return;
    // A new tab or window asked for (a middle press, Ctrl): the thread's own page.
    if (pressed.matches("a[data-reply-thread]") && (event.ctrlKey || event.metaKey || event.shiftKey || event.button !== 0)) return;
    event.preventDefault();
    if (pressed.matches("[data-like]")) like(pressed);
    else if (pressed.matches("[data-say], [data-more], [data-reply-thread]")) talkIn(pressed);
    else if (pressed.matches("[data-share]")) {
      // Chosen from a post's More (home-feed.js): the menu folds as it goes.
      const menu = pressed.closest("details.more-menu");
      if (menu) menu.open = false;
      share(pressed);
    }
    else if (pressed.matches("[data-turn]")) {
      const post = pressed.closest(".post");
      if (turning?.post === post) closeTurn();
      else turn(post, event.detail === 0 ? "key" : event.pointerType || "touch");
    } else if (pressed.matches("[data-try]")) tryHere(pressed);
  });
  addEventListener("keydown", (event) => {
    if (event.key === "Escape" && turning) closeTurn();
  });
}

// ---------------------------------------------------------------------------
// The search: "/" puts the cursor in it, as in the gallery; its suggestions
// once it is used.

const find = document.getElementById("find");
const findField = document.getElementById("find-q");
if (find && findField) {
  let started = null;
  const start = () => {
    started ||= import("/home-find.js").then(({ findAsYouType }) => findAsYouType(find, findField)).catch(() => null);
  };
  findField.addEventListener("focus", start, { once: true });
  findField.addEventListener("pointerdown", start, { once: true });
  addEventListener("keydown", (event) => {
    if (event.key !== "/" || event.ctrlKey || event.metaKey || event.altKey) return;
    const at = event.target instanceof Element ? event.target : null;
    if (at && at.closest("input, textarea, select, [contenteditable], dialog[open]")) return;
    event.preventDefault();
    findField.focus();
  });
}

// ---------------------------------------------------------------------------
// The challenge.

/// "1–30 November" in the page's language.
function days(from, to) {
  const at = (day) => new Date(`${day}T12:00:00Z`);
  const locale = globalThis.brickworksLang?.locale || "en-GB";
  try {
    return rangeSaid(new Intl.DateTimeFormat(locale === "en-US" ? "en-GB" : locale, { day: "numeric", month: "long", timeZone: "UTC" }),
      at(from), at(to));
  } catch {
    return "";
  }
}

const DAY_MS = 86400000;
/// Whole days from now to the end of [day] (UTC, the day counted), at least 1.
const daysTo = (day) => Math.max(1, Math.ceil((Date.parse(`${day}T00:00:00Z`) + DAY_MS - Date.now()) / DAY_MS));
/// "10 days left", "Last day": what is left of a stretch ending on [day].
const leftSaid = (day) => (daysTo(day) === 1 ? say("Last day") : say("{n} days left", { n: number(daysTo(day)) }));

/// The challenge open now as the home page says it: [badge, left, go], by
/// its round where it runs in rounds (entries, the judges choosing, the fan
/// vote), each with how long it has.
function standing(c) {
  const today = new Date().toISOString().slice(0, 10);
  if (c.entries_until && c.votes_from) {
    if (today <= c.entries_until) {
      return [say("Entries open"), daysTo(c.entries_until) === 1 ? say("Entries close today")
        : say("Entries close in {n} days", { n: number(daysTo(c.entries_until)) }), say("Enter the challenge")];
    }
    if (today >= c.votes_from && c.shortlisted) return [say("Fan vote"), leftSaid(c.ends_on), say("Vote for your favourite")];
    return [say("Judging"), say("The judges are choosing"), say("See the entries")];
  }
  return [say("This month"), leftSaid(c.ends_on), say("Enter the challenge")];
}

/// This month's challenge (GET /api/share?op=shelves, the gallery front's
/// own answer): its name, brief and days (in the page as served, said
/// again here in case it changed since), its days left, and the way in;
/// between challenges the next one told. Its name and brief are its
/// makers' words, as written. A test challenge is shown here only on a page
/// asked with tests=1 (compose's tests).
async function challenge() {
  const tile = document.getElementById("challenge");
  if (!tile) return;
  const answer = await shelves;
  // A tab pressed while this was asked drew the stream again and took this
  // post away: that draw says it again of its own post (sitewalk3,
  // 2026-11-26: New pressed as the home came threw "Cannot set properties
  // of null" here).
  if (!tile.isConnected) return;
  const part = (id) => tile.querySelector(`#${id}`);
  const c = answer?.challenge && (TESTS || !answer.challenge.test) && ["open", "upcoming"].includes(answer.challenge.state) ? answer.challenge : null;
  html.dataset.challenge = c ? (c.state === "open" ? "open" : "next") : "none";
  if (!c) return;
  const open = c.state === "open";
  const [badge, left, go] = open ? standing(c) : [say("Coming next"), say("Opens {day}", { day: days(c.starts_on, c.starts_on) }), ""];
  part("challenge-when").textContent = badge;
  const leftBadge = part("challenge-left");
  leftBadge.textContent = left;
  leftBadge.hidden = false;
  // In the page's language where the console gave it its words.
  challengeInto(part("challenge-h"), c, "title");
  if (c.brief) challengeInto(part("challenge-brief"), c, "brief");
  // Its days in place of the line held for them, so nothing under it moves.
  const span = days(c.starts_on, c.ends_on);
  if (span) part("challenge-days").textContent = span;
  const link = part("challenge-go");
  if (go) link.textContent = go;
  if (c.id) link.href = `${langAt()}/challenge`;
}
// Once now for a post the page was served with, and again each time the
// stream is drawn (draw), which may put the challenge's post in.
challenge();

/// This week's quick build at the front (oneroom; web/home-feed.js
/// weekRowHtml): the row the page was served with drawn again from the
/// shelves' prompt_now, as it is now, in its place; taken away when the
/// week has none. Its pictures stay the served copies where they are the same.
async function week() {
  const row = document.getElementById("home-now");
  if (!row) return;
  const answer = await shelves;
  if (!answer) return;
  const made = weekRowHtml(answer.prompt_now || null);
  const served = document.getElementById("home-week");
  if (!made) return served?.remove();
  const fresh = document.createRange().createContextualFragment(made).firstElementChild;
  const before = served?.querySelector(".now-pic img");
  const after = fresh.querySelector(".now-pic img");
  if (before && after && before.dataset.from === after.getAttribute("src")) after.replaceWith(before);
  if (served) served.replaceWith(fresh);
  else row.prepend(fresh);
}
week();

// ---------------------------------------------------------------------------
// Under the first screen.

/// [show] what goes in just above [place] once [place]'s top is out of the
/// window, under it or scrolled past, now or after a scroll, so what it puts
/// in moves nothing in view (docs/DESIGN_SYSTEM.md, Out of sight). Under the
/// window only, it never came on a screen tall enough to show [place] at the
/// top: at 1280 x 900 or 1920 x 1080 the band under the shelf stayed hidden
/// however far down a person read (landfix, 2026-11-22). Put in above, the
/// page is scrolled on by what came in, where the browser does not itself.
function whenOut(place, show) {
  const top = () => place.getBoundingClientRect().top;
  const now = () => {
    const before = place ? top() : innerHeight;
    if (before > 0 && before < innerHeight) return false;
    removeEventListener("scroll", now);
    show();
    if (before <= 0) {
      const moved = top() - before;
      if (moved) scrollBy(0, moved);
    }
    return true;
  };
  if (!now()) addEventListener("scroll", now, { passive: true });
}

/// Four real sets, each its picture and a link to its page; the tile's
/// glyph and words stay when they do not all come.
async function sets() {
  const row = document.getElementById("sets-models");
  if (!row) return;
  // How far it has come (<html data-sets-at>), for a check that waits on the page and not on a clock: asked, then
  // each picture as it is drawn (landing_check's phone sets at load 90, rel-m468).
  html.dataset.setsAt = "asked";
  const listed = await ask("/api/share?op=library&page=1&sort=largest&model=3d");
  const models = (listed?.models || []).filter((m) => m && SET.test(String(m.id)) && m.library?.model3d && pictureOf(m));
  const links = models.slice(0, SETS).map((m) => {
    const link = document.createElement("a");
    const page = /^\/library\/set\/[A-Za-z0-9][A-Za-z0-9.-]{0,29}$/.test(String(m.library.page || ""))
      ? `${langAt()}${m.library.page}` : `/library/${m.id}`;
    link.href = page;
    link.dataset.model3d = "yes";
    link.innerHTML = `<img src="${escapeHtml(pictureOf(m))}" alt="${escapeHtml(m.name)}" width="400" height="300" decoding="async">`;
    return link;
  });
  let came = 0;
  html.dataset.setsAt = `drawn 0 of ${links.length}`;
  const done = (await Promise.all(links.map(async (link) => {
    const shown = await drawn(link.querySelector("img"));
    html.dataset.setsAt = `drawn ${++came} of ${links.length}`;
    return shown ? link : null;
  }))).filter(Boolean);
  html.dataset.sets = done.length === SETS ? String(SETS) : "none";
  if (done.length === SETS) row.replaceChildren(...done);
}

/// The beta's section (#beta) as [heard] has it: the way in for whoever
/// reads it, and the line under it.
function drawBeta(heard) {
  const visitor = heard.tester ? "tester" : signedIn() ? "in" : "out";
  for (const row of document.querySelectorAll("#beta-acts > [data-visitor]")) row.hidden = row.dataset.visitor !== visitor;
  const said = document.getElementById("beta-said");
  said.textContent = heard.tester ? say("You’re a tester. Thank you: your reports and our answers are in your account.")
    : heard.left > 0 ? say("The first {cap} testers we approve get a month of Pro, free: {spots} left.",
      { cap: number(heard.cap), spots: counted(heard.left, "spot") }) : "";
  html.dataset.betaHome = visitor;
}

// The beta's own script (web/betabar.js), asked for only while the beta
// may be open: web/theme.js says when this browser heard it off in the
// last ten minutes (window.brickworksBeta), and then nothing is.
const bar = () => import("/betabar.js");

/// The beta's section, while it is open (web/betabar.js). Held since the
/// first frame where this browser had heard so (<html data-beta>,
/// web/theme.js); else put in only while its place is under the window, or
/// once it is again, so nothing in view moves. Off, it is not drawn; not
/// heard, a held one stays as it was.
async function beta() {
  const band = document.getElementById("beta");
  if (!band) return;
  if (window.brickworksBeta === "off") {
    html.dataset.betaHome = "off";
    return;
  }
  const held = html.dataset.beta === "open";
  const heard = await (await bar()).betaState();
  if (heard.beta === "off") {
    html.dataset.betaHome = "off";
    return;
  }
  if (heard.beta !== "open") {
    if (held) drawBeta(heard);
    return;
  }
  drawBeta(heard);
  if (held) return;
  whenOut(band.nextElementSibling, () => { html.dataset.beta = "open"; });
}

document.getElementById("beta")?.addEventListener("click", async (event) => {
  const pressed = event.target instanceof Element ? event.target.closest("[data-beta-join], [data-beta-report]") : null;
  if (!pressed) return;
  if (pressed.matches("[data-beta-report]")) {
    (await bar()).reportBug("home");
    return;
  }
  pressed.disabled = true;
  try {
    const now = await (await bar()).joinBeta("home");
    if (now?.tester) toast(say("You’re a tester. Thank you!"));
  } catch (trouble) {
    toast(trouble.message);
  } finally {
    pressed.disabled = false;
  }
});
// Joined, signed in or out here or in another part of the page.
const again = (fresh) => bar().then((one) => one.betaState({ fresh })).then((heard) => heard.beta === "open" && drawBeta(heard));
addEventListener("brickworks:beta", () => again(false));
addEventListener("brickworks:signed-in", () => again(true));
beta();

/// [work] once [id] is [margin] from the window: a screen and a half, or in it.
function near(id, work, margin = "150% 0px") {
  const where = document.getElementById(id);
  if (!where) return;
  if (!("IntersectionObserver" in window)) {
    work();
    return;
  }
  const watch = new IntersectionObserver((seen) => {
    if (!seen.some((one) => one.isIntersecting)) return;
    watch.disconnect();
    work();
  }, { rootMargin: margin });
  watch.observe(where);
}

// The sets' own tile, not the section it ends: the shorter home page has
// #why within a screen and a half of the top, so its four pictures (139 KB
// with their list) came with the first screen, which shows none of them.
near("sets", sets);

// --- the hero: the studio at work --------------------------------------------

// The loop of the real studio over its poster (herostudio, 2026-11-26;
// tools/site/hero_capture.py makes both): asked for only once the page is in
// (its load), the browser idle and the loop in view, so its bytes never
// compete with the first screen's. The desktop's cut, or under 600 px the
// phone's, as the poster's <source> picks; AV1 where the browser plays it,
// else H.264. Muted, looping, inline, never with controls; the poster stays
// for someone who asked for less motion or to save data, and wherever the
// browser will not play it (it fades in only once it plays, so nothing
// moves). Its captions follow the loop (#hero-loop's data-cues-*), and
// Pause stops it and its captions until Play. Signed in, the band is not
// shown and none of it is asked for. <html data-hero>: what it came to
// (poster, still, loading, playing, paused, kept-failed), which
// tools/web/hero_check.mjs reads. Each language's copy plays the studio in
// its language (#hero-loop's data-loop, /img/hero/de/studio, which
// tools/site_lang.py writes with the copy's poster): /de played the English
// studio beside German words (uxaudit9 #9). Each cut has a light take, played
// on a light page as the studio it opens is light there (uxaudit12 #9: the
// site light, the studio light, and the loop between them a dark studio):
// the poster's light <source>s under prefers-color-scheme: light, and both
// the poster and the loop follow a Light or Dark chosen here instead, and a
// change of either as it is made.
const heroLoop = document.getElementById("hero-loop");
const PHONE_CUT = matchMedia("(width < 600px)");
const LIGHT_SCHEME = matchMedia("(prefers-color-scheme: light)");
/// "light" or "dark", as the page is drawn: the choice made here, else the computer's.
const takeNow = () => (html.dataset.theme === "light" || html.dataset.theme === "dark" ? html.dataset.theme
  : LIGHT_SCHEME.matches ? "light" : "dark");
/// The first screen's light sources (the loop's poster's, the picture
/// cards'), as the page's theme says: their own media (the computer's
/// scheme) under System, always or never under a choice.
function posterTake() {
  for (const source of document.querySelectorAll("#home source[data-take='light']")) {
    source.dataset.scheme ??= source.media;
    const chosen = html.dataset.theme;
    const media = !chosen ? source.dataset.scheme : chosen === "light" ? source.dataset.cutMedia || "all" : "not all";
    if (source.media !== media) source.media = media;
  }
}
posterTake();
const CUE_WORDS = {
  drop: () => say("Drop a brick on the studs"),
  steps: () => say("Follow the steps"),
  render: () => say("Render it like a photo"),
};
/// Whether the studio's loop plays over its poster: not for a visitor who
/// asked for less motion or to save data, nor on a line that reads slow (as
/// web/studio-ahead.js reads it), where the loop's 0.4 MB on a phone and
/// 0.9 MB on a laptop took the line for 8 to 18 s of the first minute on
/// slow 3G, ahead of the feed's pictures and of the studio a tap goes to
/// (speed6's home pairs). The poster is the loop's first frame.
function loopCan() {
  const line = navigator.connection;
  return !matchMedia("(prefers-reduced-motion: reduce)").matches && !line?.saveData
    && !/(^|-)2g$|^3g$/.test(String(line?.effectiveType || ""));
}
/// [seconds, [[from, word], ...]] from a data-cues-* value ("17.2;0:drop,5.1:steps").
function cuesOf(value) {
  const [seconds, words = ""] = String(value || "").split(";");
  const cues = words.split(",").filter(Boolean).map((cue) => cue.split(":")).map(([t, w]) => [Number(t), w])
    .filter(([t, w]) => Number.isFinite(t) && CUE_WORDS[w]);
  return [Number(seconds) || 0, cues];
}
function heroVideo() {
  const frame = heroLoop.querySelector(".loop-frame");
  const say1 = document.getElementById("loop-say");
  const stop = document.getElementById("loop-stop");
  const video = document.createElement("video");
  video.className = "loop-video";
  video.muted = true;
  video.defaultMuted = true;
  video.loop = true;
  video.playsInline = true;
  // Played once it stands at the poster's frame (begin, below), not from its start.
  video.autoplay = false;
  video.preload = "auto";
  video.disablePictureInPicture = true;
  video.setAttribute("muted", "");
  video.setAttribute("playsinline", "");
  video.setAttribute("aria-hidden", "true");
  video.tabIndex = -1;
  let cut = "";
  let take = "";
  let cues = [0, []];
  const loop = heroLoop.dataset.loop || "/img/hero/studio";
  // The cut's file, in its take: studio-desktop, studio-desktop-light.
  const file = (codec) => `${loop}-${cut}${take === "light" ? "-light" : ""}.${codec}.mp4`;
  // Begun at the poster's frame (hero, 2026-12-19): the render, once it has
  // faded in over the studio (tools/site/hero_capture.json's render segment:
  // its 18 frames' fade at 30 a second, and one), so the loop takes the
  // poster's place on the same picture and plays round from there.
  // A server that answers ranges (the CDN) lets it seek there at once; one
  // that does not (a checkout's own) only once that much is in, so it is
  // sought again as the file comes, and played only once it stands there.
  const from = () => {
    const render = cues[1].find(([, w]) => w === "render");
    return render ? render[0] + 19 / 30 : 0;
  };
  // Where this cut is still to be sought before it plays; 0 once it is.
  let target = 0;
  const held = () => !stop.hidden && stop.getAttribute("aria-pressed") === "true";
  const start = () => {
    if (!held()) video.play().catch(() => {});
  };
  const there = () => Math.abs(video.currentTime - target) < 0.5;
  const inside = (ranges, t) => {
    for (let i = 0; i < ranges.length; i++) if (ranges.start(i) <= t && t <= ranges.end(i)) return true;
    return false;
  };
  video.addEventListener("loadedmetadata", () => {
    if (!target) return;
    if (target < video.duration) video.currentTime = target;
    else {
      target = 0;
      start();
    }
  });
  video.addEventListener("progress", () => {
    if (target && !video.seeking && !there() && inside(video.buffered, target)) video.currentTime = target;
  });
  video.addEventListener("seeked", () => {
    if (!target || !there()) return;
    target = 0;
    start();
  });
  const begin = (src) => {
    target = from();
    video.src = src;
    if (!target) return start();
    // A seek that never lands (a server that answers no ranges, the file not
    // yet that far in): the loop from its start, rather than the poster for good.
    const sought = target;
    setTimeout(() => {
      if (target !== sought || !video.src.endsWith(src)) return;
      target = 0;
      video.currentTime = 0;
      start();
    }, 5000);
  };
  const pick = () => {
    const now = PHONE_CUT.matches ? "phone" : "desktop";
    if (now === cut && takeNow() === take) return;
    cut = now;
    take = takeNow();
    cues = cuesOf(heroLoop.dataset[now === "phone" ? "cuesPhone" : "cuesDesktop"]);
    const av1 = video.canPlayType('video/mp4; codecs="av01.0.08M.08"');
    video.dataset.cut = cut;
    video.dataset.take = take;
    begin(file(av1 ? "av1" : "h264"));
  };
  // The caption of the moment: shown, changed, a little after each cue.
  let said = "";
  const caption = () => {
    const at = video.currentTime;
    let word = "";
    for (const [from, w] of cues[1]) if (at >= from) word = w;
    if (word === said) return;
    said = word;
    say1.classList.remove("shown");
    setTimeout(() => {
      if (said !== word) return;
      say1.textContent = word ? CUE_WORDS[word]() : "";
      say1.classList.toggle("shown", Boolean(word));
    }, 160);
  };
  video.addEventListener("timeupdate", caption);
  video.addEventListener("playing", () => {
    heroLoop.classList.add("live");
    stop.hidden = false;
    html.dataset.hero = "playing";
  });
  // A browser that said it plays AV1 and then cannot (no decoder after all)
  // is given the H.264 cut; one that plays neither keeps the poster.
  video.addEventListener("error", () => {
    if (video.src.endsWith(".av1.mp4")) {
      begin(file("h264"));
      return;
    }
    html.dataset.hero = "kept-failed";
    heroLoop.classList.remove("live");
    video.remove();
  });
  // Signed in, the band is the search alone: the loop is not shown, so it stops.
  addEventListener("brickworks:signed-in", () => video.pause());
  addEventListener("brickworks:signed-out", () => {
    if (stop.getAttribute("aria-pressed") !== "true") video.play().catch(() => {});
  });
  stop.addEventListener("click", () => {
    const paused = stop.getAttribute("aria-pressed") !== "true";
    stop.setAttribute("aria-pressed", String(paused));
    if (paused) { video.pause(); html.dataset.hero = "paused"; } else video.play().catch(() => {});
  });
  PHONE_CUT.addEventListener("change", pick);
  LIGHT_SCHEME.addEventListener("change", pick);
  new MutationObserver(pick).observe(html, { attributes: true, attributeFilter: ["data-theme"] });
  frame.insertBefore(video, say1);
  pick();
}
function hero() {
  if (!heroLoop || heroLoop.offsetParent === null) return;
  if (!loopCan()) { html.dataset.hero = "still"; return; }
  html.dataset.hero = "loading";
  try { heroVideo(); } catch { html.dataset.hero = "kept-failed"; }
}
if (heroLoop) {
  html.dataset.hero = "poster";
  new MutationObserver(posterTake).observe(html, { attributes: true, attributeFilter: ["data-theme"] });
  const idle = window.requestIdleCallback || ((work) => setTimeout(work, 300));
  const whenIn = () => idle(() => near("hero-loop", hero, "0px"), { timeout: 2500 });
  if (document.readyState === "complete") whenIn();
  else addEventListener("load", whenIn, { once: true });
}

// --- the studio, fetched ahead -------------------------------------------------
//
// Start building's studio fetched once a visitor shows they are going
// (web/studio-ahead.js, webstart14): here also a member's, once the page is
// in and the browser idle, and anyone's once the hero band (#home) is
// scrolled past, into the feed whose posts open in the studio.
studioAhead({ member: true, band: document.getElementById("home") });
