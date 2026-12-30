// Building now, listed (buildlive, 2026-11-23): the builds open to watchers
// at this moment, first in the home feed (web/index.html) and on their
// designer's profile (api/people.js, data-live-handle), each a card that
// opens its watch page (/live/<watch>, web/live.js). From
// /api/together?op=live, which the CDN keeps 4 s, so a build opened is
// listed within about ten: asked as the page opens, and again every 30 s
// while the page is in view. Nothing shows while nothing is being built.
// Every word goes on the page as text. On the home (data-live-as="posts")
// each is a post of the feed at the head of the stream itself (#stream),
// the stream's posts filling the rest of its row, and the box says Building
// now over them (samecards: a row of small cards over the feed's was the
// one card of another size, and two posts in a row of their own left a
// hole beside them); web/landing.js keeps them there and keeps its rows
// whole ("brickworks:live"). On a profile, a row of small cards.
import { avatarHtml, escapeHtml, iconHtml, langAt, say } from "/card.js";

const box = document.querySelector("[data-live-now]");
// The home's stream, which the live builds lead; none on a profile.
const stream = box?.dataset.liveAs === "posts" ? document.getElementById("stream") : null;
// What the stream was last given, so a poll with nothing new moves nothing.
let given = "";

/// [shows] at the head of the stream, in place of the ones there, and
/// web/landing.js told how many lead it now.
function lead(shows) {
  const said = shows.map((one) => `${one.watch}:${one.watchers}:${one.title}:${pictureOf(one)}`).join("|");
  if (said === given) return;
  given = said;
  for (const old of stream.querySelectorAll(":scope > .post.live")) old.remove();
  stream.prepend(...shows.map(post));
  document.dispatchEvent(new CustomEvent("brickworks:live", { detail: shows.length }));
}
const TESTS = new URLSearchParams(location.search).get("tests") === "1" ? "&tests=1" : "";
const HANDLE = /^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$/;
const WATCH = /^[A-Za-z0-9]{12}$/;
// A show's picture as op=live names it (api/together.js pictureOfShow): its
// model's .webp or its page's .png, asked only where the model has one. It
// guessed /m/<model>.webp, a 404 for a model shared from the site, which
// has none (picguess); none now wears the mark a post with no picture wears
// (web/home-feed.js), in a box of the same size.
const PICTURE = /^\/m\/[A-Za-z0-9]{10}\.(?:webp(?:\?v=[a-z0-9]+)?|png)$/;
const pictureOf = (show) => (PICTURE.test(String(show.picture || "")) ? show.picture : "");
const EVERY = 30_000;

function card(show) {
  const link = document.createElement("a");
  link.className = "live-card";
  link.href = `${langAt()}/live/${show.watch}${TESTS ? "?tests=1" : ""}`;
  const pic = document.createElement("span");
  pic.className = "live-pic";
  if (pictureOf(show)) {
    const img = document.createElement("img");
    img.src = pictureOf(show);
    img.alt = "";
    img.width = 160;
    img.height = 120;
    img.loading = "lazy";
    img.decoding = "async";
    pic.append(img);
  } else {
    pic.insertAdjacentHTML("beforeend", `<span class="none">${iconHtml("build")}</span>`);
  }
  const badge = document.createElement("span");
  badge.className = "live-tag";
  badge.textContent = say("Live");
  pic.append(badge);
  const words = document.createElement("span");
  words.className = "live-words";
  const title = document.createElement("b");
  title.textContent = show.title || say("A build");
  const by = document.createElement("span");
  by.textContent = say("{name} is building it now", { name: show.designer?.name || show.designer?.handle || "" });
  const count = document.createElement("span");
  count.className = "live-count";
  const n = Number(show.watchers) || 0;
  count.textContent = n === 0 ? say("Be the first to watch") : n === 1 ? say("1 watching") : say("{n} watching", { n });
  words.append(title, by, count);
  link.append(pic, words);
  link.setAttribute("aria-label", say("{title} by {name}, building now: watch", { title: title.textContent,
    name: show.designer?.name || "" }));
  return link;
}

/// [show] as a post of the home's feed (web/home-feed.js's shape, site.css
/// .post): who is building it, its picture marked Live, its title, how
/// many watch, and Watch at its foot, each a way to its watch page.
function post(show) {
  const href = `${langAt()}/live/${show.watch}${TESTS ? "?tests=1" : ""}`;
  const name = show.designer?.name || show.designer?.handle || "";
  const title = show.title || say("A build");
  const n = Number(show.watchers) || 0;
  const count = n === 0 ? say("Be the first to watch") : n === 1 ? say("1 watching") : say("{n} watching", { n });
  const picture = pictureOf(show)
    ? `<img src="${escapeHtml(pictureOf(show))}" alt="" width="480" height="360" loading="lazy" decoding="async">`
    : `<span class="none">${iconHtml("build")}</span>`;
  const made = document.createElement("template");
  made.innerHTML = `<article class="post live" data-kind="live" aria-labelledby="live-${show.watch}">`
    + `<header class="post-head"><span class="face">${avatarHtml({ name: name || "?", picture: String(show.designer?.picture || "") })}</span>`
    + `<p class="post-who"><span class="post-name"><span class="who">${escapeHtml(name)}</span></span>`
    + `<span class="post-line">${escapeHtml(say("Building now"))}</span></p></header>`
    + `<div class="post-pic"><a class="pic" href="${escapeHtml(href)}" tabindex="-1" aria-hidden="true">${picture}</a>`
    + `<div class="marks"><span class="live-tag">${escapeHtml(say("Live"))}</span></div></div>`
    + `<div class="post-words"><h3 class="post-title" id="live-${show.watch}"><a href="${escapeHtml(href)}">${escapeHtml(title)}</a></h3>`
    + `<p class="post-meta">${escapeHtml(count)}</p>`
    + `<p class="post-verbs"><a class="cta ghost small" href="${escapeHtml(href)}" aria-label="${escapeHtml(say("{title} by {name}, building now: watch",
      { title, name }))}">${escapeHtml(say("Watch"))}</a></p></div></article>`;
  return made.content.firstElementChild;
}

async function draw() {
  if (!box) return;
  const handle = HANDLE.test(String(box.dataset.liveHandle || "")) ? box.dataset.liveHandle : "";
  let shows = [];
  try {
    const reply = await fetch(`/api/together?op=live${handle ? `&handle=${handle}` : ""}${TESTS}`, { headers: { accept: "application/json" } });
    shows = reply.ok ? ((await reply.json())?.live || []).filter((one) => WATCH.test(String(one?.watch))) : [];
  } catch {
    shows = [];
  }
  box.dataset.liveCount = String(shows.length);
  if (stream) lead(shows);
  if (shows.length === 0) {
    box.hidden = true;
    box.replaceChildren();
    return;
  }
  const head = document.createElement("h2");
  head.className = "live-now-h";
  const dot = document.createElement("span");
  dot.className = "dot";
  dot.setAttribute("aria-hidden", "true");
  head.append(dot, document.createTextNode(say("Building now")));
  if (stream) {
    box.replaceChildren(head);
    box.hidden = false;
    return;
  }
  const row = document.createElement("div");
  row.className = "live-now-row";
  row.append(...shows.map(card));
  box.replaceChildren(head, row);
  box.hidden = false;
}

draw();
setInterval(() => document.visibilityState === "visible" && draw(), EVERY);
document.addEventListener("visibilitychange", () => document.visibilityState === "visible" && draw());
