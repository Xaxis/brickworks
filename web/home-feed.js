// The home's feed (homefeed, 2026-11-23; docs/SOCIAL.md section 11): what
// builders make and say, one stream of cards, each a way into the studio.
//
// Pure: it draws and orders, and touches no page, so the deploy writes the
// first cards into the page with it under node (tools/web/home_shelf.mjs)
// and web/landing.js draws the rest with it in the browser, the same cards
// both ways. Every word anybody typed goes in as text (card.js escapeHtml);
// a link is built from an id or a handle that is one, never from an
// address an answer gave.
//
// A card is one of:
//   build      a model shared to the gallery, as quiet as Printables' and
//              MakerWorld's cards (feedcards, APP_UX13): who made it, its
//              picture (a 3D turn on hover or tap, web/landing.js), its name,
//              one line of how it was made and its size, then four controls
//              in one row: like and comments, each with its count once
//              there is one, the way into the studio every model's card has
//              (card.js goLink: Build it where it has steps, else Open in
//              the studio) and More (Remix, Parts, Share, Follow its
//              builder). What was said of it shows only
//              once something has been, the newest two lines, with a comment
//              made in the card (web/composer.js)
//   talk       a thread of Talk: who started it, on which board, its first
//              words and its latest reply, with a reply made in the card
//   challenge  the month's challenge, its days left and its entries
//   try        the studio itself, a model on it, opened in the card on a tap
//   people     builders to follow
//   photo      a photo of a real build of a model
//   moved      somebody's house moved into the village (api/_village.js)
// No card says a count of 0: a row of zeros reads as a dead site.
import {
  appAt, avatarHtml, challengeDoor, challengeSaid, counted, escapeHtml, goLink, HOUSE_HANDLE, iconButtonHtml, iconHtml, langAt, likeName, madeOf, madePublic,
  modellerOf, motionsHtml, number, ownedHtml, personOf, photoSrc, pickNoteHtml, pictureOf, rangeSaid, saidLineHtml, saidUnderTitle, say,
  studioAttrs,
} from "./card.js";

/// A build post's line of how much of it the person signed in owns
/// (canbuild): "You have 87%", from half up, as a gallery card says it
/// (card.js ownedHtml), its Build it the post's own under it, or ""
/// (signed out, under half, not counted). The same line web/owned.js puts
/// into a post drawn without it.
export const postOwnedHtml = (owned) => ownedHtml(owned, { tag: "p", className: "post-owned" });

/// The cards the deploy writes into the page: a laptop's first two rows of
/// three, a phone's first three screens. The rest come from the answers.
export const FIRST = 6;
/// Of those, the pictures asked for at once: the first only (home_shelf.mjs
/// EAGER, landing 2026-11-22: with four, a laptop's first paint was 726 ms later).
export const EAGER = 1;

const MODEL = /^[A-Za-z0-9]{10}$/;
const PHOTO = /^[A-Za-z0-9]{10}$/;
const BOARD = /^(?:show|help|ideas|challenges|news)$/;
const THREAD_PATH = /^\/talk\/t\/[1-9][0-9]{0,11}(?:\/[a-z0-9-]{1,80})?$/;
/// A thread's picture as talk_latest gives it (api/_talk.js rowPicture): a
/// model's, a challenge's or a photo of this site, nothing else.
const THREAD_PICTURE = /^\/(?:m\/[A-Za-z0-9]{10}\.(?:webp(?:\?v=[a-z0-9]+)?|png)|talk\/p\/[A-Za-z0-9]{8,40}\.card\.jpg)$/;

/// The boards' names, as Talk says them (api/_talk.js boardSaid).
const BOARDS = { show: "Show and tell", help: "Help", ideas: "Ideas", challenges: "Challenges", news: "News" };

/// How a model was made, and what it does, as the feed says it: each a
/// small pill to the docs page of the feature that made it so, so a card
/// says what the studio did as well as what the builder did. How it was
/// made only where its owner chose to say (web/card.js madePublic): no
/// card says Built by hand either, or one that says nothing would be told
/// apart by it.
export const MADE_DOCS = {
  assistant: ["Designed with the assistant", "/docs/ai"],
  brickify: ["Made with Brickify", "/docs/art-and-brickify"],
  moves: ["/docs/joints-and-mechanisms"],
  steps: ["/docs/instructions"],
};

/// "22 Nov": a day as the page's language writes it, the same however late
/// the page is read (a time ago would be stale on a page kept by the CDN).
function dayOf(iso) {
  const at = Date.parse(String(iso || ""));
  if (!Number.isFinite(at)) return "";
  const code = globalThis.brickworksLang?.code;
  const locale = code && code !== "en" ? code : "en-GB";
  try {
    return new Intl.DateTimeFormat(locale, { day: "numeric", month: "short", timeZone: "UTC" }).format(at);
  } catch {
    return "";
  }
}

const timeHtml = (iso) => {
  const day = dayOf(iso);
  return day ? `<time datetime="${escapeHtml(String(iso))}">${escapeHtml(day)}</time>` : "";
};

/// Their avatar and name, each a link to their profile, the day beside the
/// name ([when], an ISO time), and a line about what they did; Follow beside
/// them where [follow] (a photo's post: a build's is in its More,
/// buildPostHtml). The day stood at the line's end, which German and French
/// ran past a phone's card ("hat ein Thema begonnen in Hilfe · 27. N…",
/// site_lang, reds22): beside the name, as social sites put it, the name
/// gives way first and the day is whole.
function headHtml(by, line, { follow = false, author = "", when = "" } = {}) {
  const who = personOf(by);
  const at = langAt();
  const face = who ? `<a class="face" href="${at}/u/${escapeHtml(who.handle)}" tabindex="-1" aria-hidden="true">`
    + `${avatarHtml(who)}</a>` : `<span class="face">${avatarHtml({ name: author || "?" })}</span>`;
  const name = who ? `<a class="who" href="${at}/u/${escapeHtml(who.handle)}">${escapeHtml(who.name)}</a>`
    : `<span class="who">${escapeHtml(author || say("A builder"))}</span>`;
  const button = follow && who ? `<button type="button" class="cta ghost small follow" data-follow="${escapeHtml(who.handle)}" `
    + `data-follow-name="${escapeHtml(who.name)}" aria-pressed="false">${escapeHtml(say("Follow"))}</button>` : "";
  return `<header class="post-head">${face}<p class="post-who"><span class="post-name">${name}${when ? timeHtml(when) : ""}</span>`
    + `<span class="post-line">${line}</span></p>${button}</header>`;
}

/// The head of a post nobody in particular made (the studio to try, the
/// month's challenge, builders to follow): a glyph in the face's place, its
/// [name] where a person's is, and [line] (HTML) under it, so its head is
/// a person's height and every card of the feed starts its picture at the
/// same place (samecards).
function glyphHeadHtml(icon, name, line) {
  return `<header class="post-head"><span class="face glyph" aria-hidden="true">${iconHtml(icon)}</span>`
    + `<p class="post-who"><span class="post-name"><span class="who">${escapeHtml(name)}</span></span><span class="post-line">${line}</span></p></header>`;
}

/// The line that says how [model] was made and what it does, each a link to
/// its docs page: two at most, how it was made first, where its owner chose
/// to say it; then its [size] ("1,320 parts"), words alone. One quiet line
/// under the name, as a Printables card's, not a row of buttons.
export function madeHtml(model, { size = "" } = {}) {
  const said = [];
  const made = madeOf(madePublic(model));
  if (made.way === "assistant") {
    const by = made.by === "brickify" ? "brickify" : "assistant";
    const [words, docs] = MADE_DOCS[by];
    said.push(`<a class="made" href="${docs}" data-made="${by}">${escapeHtml(say(words))}</a>`);
  }
  const motions = Array.isArray(model.motions) ? model.motions.filter((one) => typeof one === "string" && one) : [];
  const moves = Array.isArray(model.moves) ? model.moves.filter((one) => typeof one === "string" && one) : [];
  if (motions.length || moves.length) {
    // A model's motions by the names its builder gave them, in whatever
    // language that is, the app's own in the page's (motionsHtml); its
    // kinds of moves in the page's. One name and how many more: two ran
    // past a phone's row in German, French and Spanish (sitelang11).
    said.push(`<a class="made" href="${MADE_DOCS.moves[0]}" data-made="moves">${escapeHtml(say("Moves:"))} ${motions.length
      ? motionsHtml(motions, 1) : escapeHtml(moves.slice(0, 2).map((word) => say(word)).join(", "))}</a>`);
  } else if (Number(model.steps) > 1) {
    said.push(`<a class="made" href="${MADE_DOCS.steps[0]}" data-made="steps">${escapeHtml(counted(Number(model.steps), "step"))}</a>`);
  }
  if (size) said.push(`<span class="post-size">${escapeHtml(size)}</span>`);
  return `<p class="post-made">${said.join("")}</p>`;
}

/// What was said of a model ([said], talk_talking's, newest first): its
/// newest two, oldest of them first, "n more" of its [count] comments
/// (opened in the card, web/composer.js), and the way to say something
/// there. Nothing said yet, it is not shown at all (site.css .post-talk):
/// the post's comment button is the way in, and an empty "Nothing said yet"
/// on every card was the feed's loudest line (feedcards).
function saidHtml(id, said, count) {
  const lines = (Array.isArray(said) ? said : said ? [said] : []).filter((one) => personOf(one?.by) && typeof one.said === "string"
    && one.said.trim()).slice(0, 2).reverse();
  const rest = Math.max(0, (Number(count) || 0) - lines.length);
  const room = `<ol class="said-lines" aria-label="${escapeHtml(say("Comments"))}"${lines.length ? "" : " hidden"}>`
    + `${lines.map((one) => saidLineHtml({ ...one, id: one.comment })).join("")}</ol>`;
  return `<div class="post-talk"><div class="said-room">${room}</div><p class="said-acts">`
    + `<button type="button" class="post-say" data-say="${escapeHtml(id)}" aria-expanded="false">${escapeHtml(say("Add a comment"))}</button>`
    + `<button type="button" class="said-more" data-more="${escapeHtml(id)}" aria-expanded="false"${rest ? "" : " hidden"}>`
    + `${escapeHtml(say("{n} more", { n: number(rest) }))}</button></p></div>`;
}

/// A model of the gallery as a post. [eager] its picture asked for at once;
/// [said] the newest comment on it; [line] what its builder did: "version"
/// (a new version of it), "entry" (entered it in the challenge), else
/// shared it; [pick] this week's pick, which says so in its place. Said
/// here, as it is drawn: compose() and feedItem() say no words, so the
/// deploy's posts (tools/web/home_shelf.mjs, one compose for every
/// language) are in each copy's (rel-m324's /de said "this week’s pick").
/// [mine] the person's own (Following's, feedItem): no Follow beside them.
export function buildPostHtml(model, { eager = false, said = null, line = "", pick = false, mine = false, note = "" } = {}) {
  const id = String(model.id);
  if (!MODEL.test(id)) return "";
  const name = String(model.name || say("A model"));
  const at = langAt();
  const picture = pictureOf(model);
  const page = `${at}/m/${id}`;
  const marks = [];
  if (pick) marks.push(`<span class="pill new">${escapeHtml(say("Week’s pick"))}</span>`);
  if (model.tested === true) marks.push(`<span class="pill good tested">✓ ${escapeHtml(say("Tested"))}</span>`);
  // The pick says so on its picture; its head says what its builder did
  // and when, as every post's does. "this week’s pick · 24 Oct" read as
  // picked on 24 Oct, a month before its week (weekpick, 2026-11-28).
  // A model of LDraw's library shared as it is (the house's copies of LEGO®
  // sets: card.js modellerOf) is said as what it is, never a build of the
  // sharer's (uxaudit16 #4).
  const what = line === "version" ? say("shared a new version")
    : line === "entry" ? say("entered the challenge")
    : modellerOf(model) ? say("shared a model from the LDraw library") : say("shared a build");
  const image = picture
    ? `<img src="${escapeHtml(picture)}" alt="${escapeHtml(name)}" width="480" height="360" ${eager
      ? 'loading="eager" fetchpriority="high"' : 'loading="lazy"'} decoding="async">`
    : `<span class="none">${escapeHtml(say("No picture"))}</span>`;
  const by = personOf(model.by);
  const credit = by ? by.name : String(model.author || "");
  // At rest, four controls in one row (feedcards, APP_UX13: the card
  // carried seven and an empty comment box): like and comments, each with
  // its count once there is one, then the way into the studio every
  // model's card has (card.js goLink, sitewalk 12-10 #7), secondary, so the
  // screen's one yellow stays the page's own (onecta), and More. Its pair
  // in a row of their own over these was five, the card two rows of
  // buttons (homefix, 12-19).
  const acts = [
    iconButtonHtml({ icon: "like", name: likeName(name), count: model.likes, one: "like", pressed: model.liked === true, small: true,
      attrs: `data-like="${id}" data-press="post_like"` }),
    iconButtonHtml({ icon: "comment", name: say("Comments on {name}", { name }), count: model.comments, one: "comment", small: true,
      attrs: `data-say="${id}" data-press="post_comment" aria-expanded="false" title="${escapeHtml(say("Add a comment"))}"` }),
  ].join("");
  const size = Number(model.parts) > 0 ? counted(Number(model.parts), "part") : "";
  // The rest of the studio's verbs, in More: a copy of it as yours to
  // change, whose page will say whose it was (api/share.js remixed_from);
  // its parts, to list and to buy
  // (the model's page's Parts: BrickLink, Rebrickable, Pick a Brick); the
  // link, shared; and its builder followed, as X's post menu does. A
  // <details> (site.css .more-menu), so it opens with no script.
  const follow = !mine && by ? `<button type="button" class="follow" data-follow="${escapeHtml(by.handle)}" data-press="post_follow" `
    + `data-follow-name="${escapeHtml(by.name)}" aria-pressed="false">${escapeHtml(say("Follow"))}</button>` : "";
  const more = `<details class="more-menu end post-more"><summary class="icon-btn small" data-press="post_more" aria-label="${escapeHtml(say("More for {name}", { name }))}" `
    + `title="${escapeHtml(say("More"))}">${iconHtml("more")}</summary><div class="menu-list">`
    + `<a ${studioAttrs(appAt(`copy=${id}`))} data-verb="remix" data-press="post_remix" title="${escapeHtml(credit
      ? say("A copy of it in the studio, yours to change; its page will say it came from {name}’s", { name: credit })
      : say("A copy of it in the studio, yours to change"))}">${escapeHtml(say("Remix"))}</a>`
    + `<a href="${page}#parts" data-verb="parts" data-press="post_parts" title="${escapeHtml(say("Its parts, to list and to buy"))}">${escapeHtml(say("Parts"))}</a>`
    + `<button type="button" data-share="${id}" data-press="post_share" data-name="${escapeHtml(name)}" aria-label="${escapeHtml(say("Share {name}", { name }))}">`
    + `${escapeHtml(say("Share"))}</button>${follow}</div></details>`;
  // Asked as the person (mine=1) with a collection: how much of it they own
  // was counted, whatever it is; web/owned.js asks for a post without.
  const pieces = Number(model.owned?.pieces);
  const counted_ = Number.isInteger(pieces) && pieces > 0
    ? ` data-owned="${Math.min(Math.max(Number(model.owned.have) || 0, 0), pieces)}/${pieces}"` : "";
  return `<article class="post build" data-kind="build" data-id="${id}"${pick ? ' data-pick="yes"' : ""}${mine ? ' data-mine="yes"' : ""}${counted_} aria-labelledby="post-${id}">`
    + headHtml(model.by, escapeHtml(what), { author: String(model.author || ""), when: model.listed_at })
    + `<div class="post-pic"><a class="pic" href="${page}" tabindex="-1" aria-hidden="true" data-scene="/m/${id}/scene.json" data-press="post_picture">${image}</a>`
    + `${marks.length ? `<div class="marks">${marks.join("")}</div>` : ""}`
    + `<button type="button" class="icon-btn small turn" data-turn="${id}" data-press="post_turn" aria-label="${escapeHtml(say("Turn {name} in 3D", { name }))}">`
    + `<span class="word" aria-hidden="true">3D</span></button></div>`
    + `<div class="post-words"><h3 class="post-title" id="post-${id}"><a href="${page}" data-press="post_title">${escapeHtml(name)}</a></h3>`
    // The pick's note, the owner's two sentences why (card.js pickNoteHtml).
    + (pick ? pickNoteHtml(note, { className: "pick-note post-note" }) : "")
    + madeHtml(model, { size })
    + postOwnedHtml(model.owned)
    + `<div class="post-acts">${acts}<span class="post-go">${goLink(model)}${more}</span></div>${saidHtml(id, said, model.comments)}</div></article>`;
}

/// Each board's glyph, on a thread's tile where it has no picture.
const BOARD_ICONS = { show: "camera", help: "help", ideas: "spark", challenges: "award", news: "news" };

/// A thread of Talk as a post (talk_latest's, with &reply=1): who started
/// it and where, the picture of what it is about where it has one (the
/// model it asks about, its challenge's, its photo: thread.picture), its
/// title, and one line under it: its latest reply, else its first words
/// (never the title again: a question titled by its first line, card.js
/// saidUnderTitle), else the way in. With no picture its first words are
/// its picture, a tile of words on its board's glyph in the picture's box
/// (samecards: a thread as tall as its words stood shorter than the builds
/// beside it, uxaudit7's blank box before that).
export function talkPostHtml(thread) {
  const n = Number(thread?.id);
  if (!Number.isSafeInteger(n) || n < 1 || !BOARD.test(String(thread.board || ""))) return "";
  const at = langAt();
  const path = THREAD_PATH.test(String(thread.path || "")) ? thread.path : `/talk/t/${n}`;
  const title = String(thread.title || "");
  const words = saidUnderTitle(title, thread.said);
  const picture = THREAD_PICTURE.test(String(thread.picture || "")) ? String(thread.picture) : "";
  const board = `<a class="pill" href="${at}/talk/b/${thread.board}">${escapeHtml(say(BOARDS[thread.board]))}</a>`;
  const line = `${escapeHtml(say("started a thread in"))} ${board}`;
  const replies = Number(thread.replies) || 0;
  const reply = thread.reply && typeof thread.reply.said === "string" ? thread.reply : null;
  // Its latest reply, once there is one; none yet, nothing is said of it
  // (site.css hides the empty room), and Reply is the way in.
  const latest = `<ol class="said-lines" aria-label="${escapeHtml(say("Replies"))}"${reply && saidLineHtml(reply) ? `>${saidLineHtml(reply)}` : " hidden>"}</ol>`;
  const link = `${at}${escapeHtml(path)}`;
  // Reply opens the composer in the post (web/composer.js replyInCard); its
  // address, the thread's own box, is where it goes without a script. The
  // count is the way to the whole thread, shown once there is a reply
  // (site.css: data-replies="0" is not shown; composer.js counts one more).
  // The tile's words are read where they are (the link round the tile is
  // the picture's, hidden from a reader as a picture's is); with none, the
  // board's name.
  const media = picture
    ? `<div class="post-pic"><a class="pic" href="${link}" tabindex="-1" aria-hidden="true">`
      + `<img src="${escapeHtml(picture)}" alt="" width="480" height="360" loading="lazy" decoding="async"></a></div>`
    : `<div class="post-pic post-tile" data-board="${thread.board}"><a class="pic" href="${link}" tabindex="-1" aria-hidden="true">`
      + `${iconHtml(BOARD_ICONS[thread.board])}</a>${words ? `<p class="post-text">${escapeHtml(words)}</p>`
      : `<p class="tile-board">${escapeHtml(say(BOARDS[thread.board]))}</p>`}</div>`;
  // Under the title, one line: the latest reply (said-room, as a row of
  // Talk has it, hidden while it holds none); with none, a pictured
  // thread's first words, else the way in.
  const under = reply ? "" : picture && words ? `<p class="post-text">${escapeHtml(words)}</p>`
    : `<p class="said-none">${escapeHtml(say("Be the first to reply"))}</p>`;
  return `<article class="post talk${picture ? "" : " bare"}" data-kind="talk" data-thread="${n}" aria-labelledby="thread-${n}">`
    + headHtml(thread.by, line, { when: thread.at })
    + media
    + `<div class="post-words"><h3 class="post-title" id="thread-${n}"><a href="${link}" data-press="thread_title">${escapeHtml(title)}</a></h3>`
    + `<div class="post-meta"><div class="said-room">${latest}</div>${under}</div>`
    + `<div class="post-acts"><a class="tally" href="${link}" data-replies="${replies}">${iconHtml("comment")}<span>${!replies ? ""
      : escapeHtml(replies === 1 ? say("1 reply") : say("{n} replies", { n: number(replies) }))}</span></a>`
    + `<a class="cta ghost small" href="${link}#reply" data-reply-thread="${n}" data-press="thread_reply" aria-expanded="false">${escapeHtml(say("Reply"))}</a></div></div></article>`;
}

/// "1–30 November" in the page's language.
export function daysOf(from, to) {
  const day = (iso) => new Date(`${iso}T12:00:00Z`);
  const code = globalThis.brickworksLang?.code;
  try {
    return rangeSaid(new Intl.DateTimeFormat(code && code !== "en" ? code : "en-GB", { day: "numeric", month: "long", timeZone: "UTC" }),
      day(from), day(to));
  } catch {
    return "";
  }
}

/// The month's challenge as a post (/api/share?op=shelves's, or /api/people
/// ?op=challenge's with its entries): its name and brief in the page's
/// language where the console gave them, else as its maker wrote them
/// (English, marked so), its days, up to four entries' pictures, and the way in.
/// With none yet, [week] (the week open now, prompt_now's) may be its way in
/// (challengeDoor). Its badges and line keep their ids, which web/landing.js
/// says again with the days left once it has asked.
export function challengePostHtml(c, entries = [], week = null) {
  if (!c || !c.title) return "";
  const at = langAt();
  // In the page's language where the console gave it its words, else in
  // English, marked so.
  const [title, brief] = [challengeSaid(c, "title"), challengeSaid(c, "brief")];
  const shown = entries.filter((one) => one && MODEL.test(String(one.id)) && pictureOf(one)).slice(0, 4);
  const span = c.starts_on && c.ends_on ? daysOf(c.starts_on, c.ends_on) : "";
  const door = shown.length || c.state !== "open" ? null : challengeDoor(c, week);
  // Every card's shape (samecards): its head the month's, its entries'
  // pictures in the picture's box (one to four, site.css .post-entries) as
  // a build's picture fills its card, See the entries over them; none yet,
  // its way in there (challengeDoor): its cover, or a week's template marked
  // A start with Start with {week} over it, so nobody meets an empty box
  // (secondary, as the card's Enter is: the screen's one yellow is the
  // home's own, Start building or Share a build; rel-m540's design check);
  // with neither, the site's empty state (card.js emptyHtml's look), not a
  // blank box (uxaudit7). Then its title, its days and brief on one line,
  // and Enter at the foot, as ever.
  const strip = shown.length
    ? `<ul class="post-entries" data-n="${shown.length}" aria-label="${escapeHtml(say("Entries"))}">${shown.map((one) => `<li><a href="${at}/m/${one.id}">`
      + `<img src="${escapeHtml(pictureOf(one))}" alt="${escapeHtml(String(one.name || ""))}" width="240" height="180" loading="lazy" decoding="async"></a></li>`).join("")}</ul>`
      + `<a class="pill entries-all" href="${at}/challenge#entries" data-press="challenge_entries">${escapeHtml(say("See the entries"))}</a>`
    : door?.cover
      ? `<ul class="post-entries" data-n="1" aria-label="${escapeHtml(say("Cover"))}"><li><a href="${at}/m/${door.cover.id}" data-press="challenge_cover">`
        + `<img src="${escapeHtml(door.cover.picture)}" alt="${escapeHtml(String(door.cover.name || ""))}" width="480" height="360" loading="lazy" decoding="async"></a></li></ul>`
      : door
        ? `<ul class="post-entries start" data-n="1" data-door="${door.linked ? "linked" : "week"}" aria-label="${escapeHtml(say("A start"))}">`
          + `<li><a ${studioAttrs(door.start)} tabindex="-1" aria-hidden="true" data-press="challenge_start_picture">`
          + `<img src="/m/${door.template}.png" alt="" width="480" height="360" loading="lazy" decoding="async"></a></li></ul>`
          + `<span class="pill new entries-mark">${escapeHtml(say("A start"))}</span>`
          + `<a class="cta ghost small entries-start" ${studioAttrs(door.start)} id="challenge-start" data-press="challenge_start">`
          + `<span>${escapeHtml(say("Start with {week}", { week: challengeSaid(door.week, "title").text }))}</span></a>`
        : `<div class="post-entries none"><span class="state-pic">${iconHtml("award")}</span>`
          + `<p>${escapeHtml(say("Build one in the studio and enter it: entries show here."))}</p></div>`;
  const badges = `<span class="badge accent" id="challenge-when">${escapeHtml(say("This month"))}</span>`
    + `<span class="badge good" id="challenge-left" hidden></span>`;
  return `<article class="post challenge" id="challenge" data-kind="challenge" aria-labelledby="challenge-h">`
    + glyphHeadHtml("award", say("The month’s challenge"), badges)
    + `<div class="post-pic entries-pic">${strip}</div>`
    + `<div class="post-words"><h3 class="post-title" id="challenge-h"${title.lang}>${escapeHtml(title.text)}</h3>`
    // Its days and brief clipped to their one line inside the line's box: on a
    // phone that box reaches 12 px over and under for a finger (samecards), and
    // the brief's second line showed in it behind Enter (challengedoor).
    + `<p class="post-meta"${brief.text ? ` title="${escapeHtml(brief.text)}"` : ""}><span class="meta-clip"><span class="note" id="challenge-days">${escapeHtml(span)}</span>`
    + `<span id="challenge-brief"${brief.lang}>${escapeHtml(brief.text)}</span></span></p>`
    + `<p class="go-on"><a class="cta ghost small" href="${at}/challenge" id="challenge-go" data-press="challenge_enter">${escapeHtml(say("Enter the challenge"))}</a></p></div></article>`;
}

/// This week's quick build at the home's front (oneroom, community1's item
/// 4: one weekly heartbeat), on the first screen under the band, in the
/// row it shares with the village (#home-now, index.html): its picture (the
/// example's, the house's own entry, marked so, or the newest entry's), its
/// name to its page, its brief, its last day, and Start, a copy of its
/// template in the studio. People's entries counted once there are any;
/// before, what to do. Written into the page at the deploy
/// (tools/web/home_shelf.mjs) and again by web/landing.js from the
/// shelves' prompt_now. [week] none, a test one or one without a page: "".
export function weekRowHtml(week) {
  if (!week || week.test || !/^[1-9][0-9]{0,15}$/.test(String(week.id)) || !week.title) return "";
  const at = langAt();
  const page = `${at}/challenge?id=${week.id}`;
  const [title, brief] = [challengeSaid(week, "title"), challengeSaid(week, "brief")];
  const shot = (Array.isArray(week.shown) ? week.shown : []).find((one) => MODEL.test(String(one?.id)) && String(one.picture || "").startsWith("/"));
  const until = week.ends_on ? new Intl.DateTimeFormat(globalThis.brickworksLang?.code && globalThis.brickworksLang.code !== "en"
    ? globalThis.brickworksLang.code : "en-GB", { day: "numeric", month: "long", timeZone: "UTC" }).format(new Date(`${week.ends_on}T12:00:00Z`)) : "";
  const people = Number(week.people ?? week.entries) || 0;
  // Start in the page's language: landing.js draws the row again after
  // theme.js has carried the language into the page's links (uxaudit13 #9:
  // /de's Loslegen opened the studio in English).
  const template = typeof week.start === "string" ? /^\/app\?copy=([A-Za-z0-9]{10})$/.exec(week.start)?.[1] : "";
  const start = template ? appAt(`copy=${template}`) : "";
  // No entry yet: the template's own picture, marked so, to its page, never a
  // placeholder (uxaudit14 #6: an empty-looking week read as a dead one).
  const pic = shot ? { href: `${at}/m/${shot.id}`, src: shot.picture, mark: shot.example ? say("Example") : "" }
    // Its .png, the picture every published model has (api/share.js op=image); the small
    // .webp only models published since the app made one have (op=thumb), and this
    // week's template had none: a broken picture on every home page (rel-m491's site).
    : template ? { href: page, src: `/m/${template}.png`, mark: say("Template"), template: true } : null;
  return `<article class="now-card week" id="home-week" data-week="${week.id}" aria-labelledby="home-week-h">`
    + `${pic ? `<a class="now-pic" href="${escapeHtml(pic.href)}" tabindex="-1" aria-hidden="true"${pic.template ? " data-template" : ""}>`
      + `<img src="${escapeHtml(pic.src)}" alt="" width="320" height="240" loading="lazy" decoding="async">`
      + `${pic.mark ? `<span class="pill new">${escapeHtml(pic.mark)}</span>` : ""}</a>` : `<span class="now-pic none">${iconHtml("award")}</span>`}`
    + `<div class="now-words"><p class="eyebrow">${escapeHtml(say("This week’s quick build"))}${until ? ` · <span class="now-until">${escapeHtml(say("until {day}", { day: until }))}</span>` : ""}</p>`
    + `<h2 class="now-title" id="home-week-h"><a href="${page}"${title.lang}>${escapeHtml(title.text)}</a></h2>`
    + `${brief.text ? `<p class="now-said"${brief.lang}>${escapeHtml(brief.text)}</p>` : ""}`
    // Start secondary: the first screen's one yellow is the home's own (Open the studio, Share a build).
    + `<p class="now-acts">${start ? `<a class="cta ghost small" href="${escapeHtml(start)}" id="home-week-start" data-press="week_start">${escapeHtml(say("Start"))}</a>` : ""}`
    + `<a class="cta ghost small" href="${page}" data-press="week_see">${escapeHtml(people ? counted(people, "entry", "entries") : say("See it"))}</a></p></div></article>`;
}

/// The studio itself in the stream: [model] on it, opened in the card on a
/// tap (web/landing.js, the app at /app?view=<id>, asked for only then).
export function tryPostHtml(model) {
  const id = String(model?.id || "");
  if (!MODEL.test(id)) return "";
  const name = String(model.name || say("A model"));
  const picture = pictureOf(model);
  return `<article class="post try" data-kind="try" data-id="${id}" aria-labelledby="try-h">`
    + glyphHeadHtml("spark", say("The studio"), escapeHtml(say("in your browser, nothing to install")))
    + `<div class="post-pic try-stage" data-try-stage>${picture ? `<img src="${escapeHtml(picture)}" alt="${escapeHtml(name)}" width="480" height="360" loading="lazy" decoding="async">` : ""}`
    + `<button type="button" class="cta ghost try-go" data-try="${id}" data-press="try_here">${iconHtml("play")}<span>${escapeHtml(say("Try it here"))}</span></button></div>`
    + `<div class="post-words"><h3 class="post-title" id="try-h">${escapeHtml(say("Try the studio, right here"))}</h3>`
    + `<p class="post-meta post-text" title="${escapeHtml(say("{name}, in the real studio: turn it, play what moves and build it step by step. Then make it yours in the whole studio.", { name }))}">`
    + `${escapeHtml(say("{name}, in the real studio: turn it, play what moves and build it step by step. Then make it yours in the whole studio.", { name }))}</p>`
    + `<p class="post-verbs"><a class="cta ghost small" ${studioAttrs(appAt(`copy=${id}`))} data-try-open="${id}" data-press="try_studio">${escapeHtml(say("Open the whole studio"))}</a>`
    // How to start as the help button beside it, so the two keep to one line
    // in a cell of the grid in every language (foryougrid).
    + `<a class="icon-btn small" href="/docs/first-model" data-press="try_help" aria-label="${escapeHtml(say("How to start"))}" title="${escapeHtml(say("How to start"))}">`
    + `${iconHtml("help")}</a></p></div></article>`;
}

/// Builders to follow, as a post: up to four, each a row of one model of
/// theirs ([one.model], {id, name} with a picture: compose finds it among
/// the models the feed was given), their name and Follow, so the post shows
/// what following them brings (uxaudit7); with none of their models known,
/// their avatar in its place. The rows are the post's picture, in the
/// picture's box (samecards: in the words' room the post was as tall as
/// its rows, not a build's height), the builders' names its head's line.
export function peoplePostHtml(designers) {
  const people = (designers || []).map((one) => {
    const who = personOf(one);
    const model = one?.model && MODEL.test(String(one.model.id)) && pictureOf(one.model) ? one.model : null;
    return who ? { ...who, model } : null;
  }).filter(Boolean).slice(0, 4);
  if (!people.length) return "";
  const at = langAt();
  const pictured = people.some((one) => one.model);
  const row = (one) => `<a class="who" href="${at}/u/${escapeHtml(one.handle)}">${escapeHtml(one.name)}</a>`
    + `<button type="button" class="cta ghost small follow" data-follow="${escapeHtml(one.handle)}" data-follow-name="${escapeHtml(one.name)}" aria-pressed="false">${escapeHtml(say("Follow"))}</button>`;
  const item = (one) => (!pictured ? `<li>${avatarHtml(one, { size: "small" })}${row(one)}</li>`
    : `<li>${one.model ? `<a class="people-pic" href="${at}/m/${escapeHtml(one.model.id)}" tabindex="-1" aria-hidden="true">`
      + `<img src="${escapeHtml(pictureOf(one.model))}" alt="" width="160" height="120" loading="lazy" decoding="async"></a>`
      : `<span class="people-pic none" aria-hidden="true">${avatarHtml(one, { size: "small" })}</span>`}${row(one)}</li>`);
  const names = `<span lang="">${escapeHtml(people.map((one) => one.name).join(", "))}</span>`;
  return `<article class="post people" data-kind="people" aria-labelledby="people-h">`
    + glyphHeadHtml("people", say("Builders to follow"), names)
    + `<div class="post-pic people-media"><ul class="post-people${pictured ? " pictured" : ""}" data-n="${people.length}">${people.map(item).join("")}</ul></div>`
    + `<div class="post-words"><h3 class="post-title" id="people-h">${escapeHtml(say("Follow a builder and what they make comes to your feed."))}</h3>`
    + `<p class="post-meta"></p>`
    + `<p class="post-verbs"><a class="cta ghost small" href="${at}/gallery" data-press="people_gallery">${escapeHtml(say("See the gallery"))}</a></p></div></article>`;
}

/// A photo of a real build as a post (/api/people?op=latest's photos): who
/// built it, the photo, and the model it is a build of.
export function photoPostHtml(photo) {
  const id = String(photo?.id || "");
  if (!PHOTO.test(id) || !MODEL.test(String(photo.model || ""))) return "";
  const at = langAt();
  const model = String(photo.model_name || say("a model"));
  const width = Number(photo.width) || 4;
  const height = Number(photo.height) || 3;
  const mine = photo.mine === true;
  return `<article class="post photo" data-kind="photo" data-photo="${id}"${mine ? ' data-mine="yes"' : ""} aria-labelledby="photo-${id}">`
    + headHtml(photo.by, escapeHtml(say("built it for real")), { follow: !mine, when: photo.at })
    + `<div class="post-pic"><a class="pic" href="${at}/m/${escapeHtml(String(photo.model))}#photo-${id}" tabindex="-1" aria-hidden="true">`
    + `<img src="${escapeHtml(photoSrc(id, { card: true }))}" alt="${escapeHtml(say("A build of {name}", { name: model }))}" width="${width}" height="${height}" loading="lazy" decoding="async"></a></div>`
    + `<div class="post-words"><h3 class="post-title" id="photo-${id}"><a href="${at}/m/${escapeHtml(String(photo.model))}#photo-${id}">`
    + `${escapeHtml(say("A build of {name}", { name: model }))}</a></h3>`
    // What they said of it, one line (its whole on the model's page), the
    // line held when they said nothing.
    + `<p class="post-meta post-text"${photo.words ? ` title="${escapeHtml(String(photo.words))}"` : ""}>${escapeHtml(String(photo.words || ""))}</p>`
    + `<p class="post-verbs"><a class="cta ghost small" ${studioAttrs(appAt(`view=${photo.model}&build`))}>${escapeHtml(say("Build it too"))}</a></p></div></article>`;
}

/// Somebody moved into the village (api/_village.js): their house's picture
/// and number, a founding builder's mark where they have one, the way to see
/// it on its plot and the way to build one's own (the guide, /app?tour). A
/// house whose maker shows no profile is "a builder"'s.
export function movedPostHtml(house) {
  const plot = Number(house?.plot) || 0;
  if (!plot || !MODEL.test(String(house.model || ""))) return "";
  const at = langAt();
  const page = `${at}/village?house=${plot}`;
  const thumb = /^\/m\/[A-Za-z0-9]{10}\.(?:webp(?:\?v=[a-z0-9]+)?|png)$/.test(String(house.thumb || "")) ? house.thumb : "";
  const founder = Number(house.founder) || 0;
  return `<article class="post moved" data-kind="moved" data-plot="${plot}" aria-labelledby="moved-${plot}">`
    + headHtml(house.by, escapeHtml(say("moved into the village")), { author: say("A builder"), when: house.at })
    + `<div class="post-pic"><a class="pic" href="${page}" tabindex="-1" aria-hidden="true">${thumb
      ? `<img src="${escapeHtml(thumb)}" alt="" width="4" height="3" loading="lazy" decoding="async">` : `<span class="none">${iconHtml("build")}</span>`}</a></div>`
    + `<div class="post-words"><h3 class="post-title" id="moved-${plot}"><a href="${page}">`
    + `${escapeHtml(say("House no. {n}: {name}", { n: number(plot), name: String(house.name || say("a house")) }))}</a></h3>`
    + `<p class="post-meta">${founder ? `<span class="pill new founder-chip">${escapeHtml(say("Founding builder · no. {n}", { n: founder }))}</span>` : ""}</p>`
    + `<p class="post-verbs"><a class="cta ghost small" href="${page}">${escapeHtml(say("See it in the village"))}</a>`
    + `<a class="cta ghost small" href="${escapeHtml(appAt("tour"))}">${escapeHtml(say("Build yours"))}</a></p></div></article>`;
}

/// What the home's village row says (index.html #village-row) from the
/// village's answer [got] (/api/share?op=village): the plot the next house
/// takes, by its number, and how many builders have one once two have; then
/// the founding number still open, while one is (uxaudit16 #7: "Every first
/// build becomes a house" stood beside a street with nobody's house in it).
/// "" when the answer names no next plot (before it did): the page's own
/// words stay, which say nothing that is not so.
export function villageSaid(got) {
  const plot = Number(got?.next) || 0;
  if (!Number.isInteger(plot) || plot < 1) return "";
  const count = Number(got.count) || 0;
  const said = [count >= 2
    ? say("{count} builders have a house in the Brickworks village: plot no. {n} is waiting for yours.", { count: number(count), n: number(plot) })
    : say("Your first house takes plot no. {n} in the village.", { n: number(plot) })];
  const founder = Number(got.founder_next) || 0;
  if (Number.isInteger(founder) && founder >= 1) said.push(say("Founding builder no. {n} is still open.", { n: number(founder) }));
  return said.join(" ");
}

/// What the home's village row says in a browser whose studio built its first
/// house (returnnext, docs/APP_UX16.md F5: the row said "Build yours" to the
/// person who had): the studio keeps the house's state for the site's pages
/// ([mark], localStorage "brickworks.house", src/ui/made_here.gd: {built,
/// put, plot}). Its number once it is in, a way to it on the street; "put it
/// in" while its file is in the studio to put in; else null, and the page's
/// own words stay. {said, links: [{href, text, press}]}.
export function houseSaid(mark) {
  if (!mark || mark.built !== true) return null;
  const plot = Number(mark.plot) || 0;
  const at = langAt();
  if (Number.isInteger(plot) && plot >= 1) {
    return { said: say("Your house is no. {n} in the village.", { n: number(plot) }),
      links: [{ href: `${at}/village?house=${plot}`, text: say("See your house"), press: "home_house_see" }] };
  }
  if (mark.put !== true) return null;
  return { said: say("Your house is built: put it in the village."),
    links: [{ href: appAt("village"), text: say("Put it in"), press: "home_house_put" },
      { href: `${at}/village`, text: say("See the village"), press: "" }] };
}

/// The newest model of the gallery's newest list ([answer]) by a builder:
/// a member's with a page (personOf), never the house's (realBuild), with
/// its picture; or null.
export const newestByPerson = (answer) => showable(answer).find((m) => realBuild(m) && personOf(m.by)) || null;

/// The person on the home's first screen (index.html #home-person; uxaudit16
/// #6: the first builder's name was under the fold): one line, the newest
/// model a builder shared (newestByPerson) with its picture, their name to
/// their page and its day. Nobody's, nothing: "".
export function personLineHtml(model) {
  const who = model ? personOf(model.by) : null;
  if (!who || !MODEL.test(String(model.id)) || !pictureOf(model)) return "";
  const at = langAt();
  const page = `${at}/m/${model.id}`;
  const links = {
    name: `<a class="who" href="${at}/u/${escapeHtml(who.handle)}">${escapeHtml(who.name)}</a>`,
    model: `<a href="${page}">${escapeHtml(String(model.name || say("A model")))}</a>`,
  };
  const said = escapeHtml(say("{name} shared {model}")).replace(/\{(name|model)\}/g, (all, key) => links[key]);
  const when = timeHtml(model.listed_at);
  return `<p class="home-person" id="home-person" data-model="${model.id}"><a class="pic" href="${page}" tabindex="-1" aria-hidden="true">`
    + `<img src="${escapeHtml(pictureOf(model))}" alt="" width="64" height="48" decoding="async"></a>`
    + `<span>${said}${when ? ` · ${when}` : ""}</span></p>`;
}

/// A post's skeleton, a build's post in bones at its size (site.css
/// .post.skeleton): its head, its picture, its title's two lines, the line
/// of how it was made and its row of controls (like, comments, the studio's
/// door, More). The home holds four in its page (web/index.html), a row at
/// the stream's widest, the fourth shown only there, until the stream is
/// drawn, and puts them back while a tab's posts come and on Retry
/// (web/landing.js); tools/web/card_check.mjs keeps the page's copies this.
export function postSkeletonHtml() {
  return '<div class="post skeleton" aria-hidden="true"><div class="post-head"><span class="bone round"></span>'
    + '<span class="bone short"></span></div><div class="post-pic"></div><div class="post-words">'
    + '<span class="post-title"><span class="bone line wide"></span><span class="bone line"></span></span>'
    + '<span class="post-made"><span class="bone line short"></span></span>'
    + '<span class="post-acts"><span class="bone round"></span><span class="bone round"></span><span class="bone button"></span>'
    + '<span class="bone round"></span></span></div></div>';
}

/// One item of the stream as HTML.
export function postHtml(item, { eager = false } = {}) {
  if (item.kind === "build") return buildPostHtml(item.model, { eager, said: item.said, line: item.line, pick: item.pick, mine: item.mine, note: item.note });
  if (item.kind === "talk") return talkPostHtml(item.thread);
  if (item.kind === "challenge") return challengePostHtml(item.challenge, item.entries, item.week);
  if (item.kind === "try") return tryPostHtml(item.model);
  if (item.kind === "people") return peoplePostHtml(item.designers);
  if (item.kind === "photo") return photoPostHtml(item.photo);
  if (item.kind === "moved") return movedPostHtml(item.house);
  return "";
}

/// What an item is, to tell two apart: its kind and its id.
export const keyOf = (item) => `${item.kind}:${item.kind === "build" || item.kind === "try" ? item.model?.id
  : item.kind === "talk" ? item.thread?.id : item.kind === "photo" ? item.photo?.id : item.kind === "moved" ? item.house?.plot : ""}`;

/// The models of a list's [answer] the feed may show: real ones with pictures.
export const showable = (answer) => (Array.isArray(answer?.models) ? answer.models : [])
  .filter((m) => m && MODEL.test(String(m.id)) && pictureOf(m));

/// Whether [model] is a builder's own, not one of the house's (Brickworks'
/// own account, card.js HOUSE_HANDLE): the gallery's seeds of October, the
/// library's sets it shared, the quick build's examples. Nor one of the
/// house's builds for BrickManBill the showcase gate passed only to be
/// listed (its card's gate, api/_showcase.js; gatefix, 2026-11-30).
export const realBuild = (model) => String(model?.by?.handle || "") !== HOUSE_HANDLE && model?.gate !== "listed";

/// Whether [model] may be the first build of For you: anybody's but one of
/// the house's own builds the showcase gate did not pass as FEATURED
/// (docs/showcase/BAR.md: front page, the week's pick, the feed's lead).
export const leads = (model) => model?.gate !== "listed";

/// [models] in their order, each maker's first ahead of any maker's second (uxaudit14 #4): one model a maker
/// first, then the rest as they came, so a stranger's first screen shows the builders, not one builder's
/// five newest. A model with no maker named counts as a maker of its own.
export function oneEachFirst(models) {
  const firsts = [];
  const rest = [];
  const seen = new Set();
  for (const m of Array.isArray(models) ? models : []) {
    const maker = String(m?.by?.handle || "") || `model:${m?.id}`;
    (seen.has(maker) ? rest : firsts).push(m);
    seen.add(maker);
  }
  return [...firsts, ...rest];
}

/// How many of builders' own lead For you before the week's pick: a row of
/// four at its widest, so the pick is on the first page however many.
const LEAD = 4;

/// The order For you takes, signed out or in: models first and most, the
/// challenge third, then a thread, the studio to try, and so on; what has
/// nothing to give is passed over, and what is left of the models after.
const FOR_YOU = ["build", "build", "challenge", "moved", "build", "talk", "try", "build", "moved", "build", "talk", "people", "photo",
  "build", "build", "talk", "moved", "build", "photo", "build", "talk", "build", "build", "photo", "build"];

/// The stream from what the server said ([given]):
///   top, newest  lists' answers (/api/share?op=list)
///   shelves      /api/share?op=shelves (the week's pick, the challenge)
///   challenge    /api/people?op=challenge (the challenge and its entries)
///   talk         /api/people?op=talk_latest&reply=1&talking=N
///   latest       /api/people?op=latest (photos of builds, builders to follow)
/// [tab] "foryou" (signed out it is the one stream) or "new": everything
/// newest first, the challenge third. [skip] the keys already shown.
/// [tests]: the page was asked with tests=1, so the checks' own challenge
/// is the one shown, as /challenge?tests=1 shows it.
export function compose(given, { tab = "foryou", skip = new Set(), tests = false } = {}) {
  // The week's pick only if it may lead (leads), as the server's shelves
  // hold it: a deploy bakes these posts from the deployment before it, whose
  // shelves may still name one of the house's LISTED builds as the pick.
  // rel-m373's preview baked live's (j4cZU8nYT4) marked Week's pick while
  // its own gallery had none (m373held).
  const pickModel = given.shelves?.pick?.model;
  const pick = pickModel && MODEL.test(String(pickModel.id)) && pictureOf(pickModel) && leads(pickModel) ? pickModel : null;
  // The owner's note on a pick they chose (api/share.js shelves, oneroom).
  const pickNote = given.shelves?.pick?.chosen === true && typeof given.shelves.pick.note === "string" ? given.shelves.pick.note : "";
  // What was said under each model, newest first: its newest two comments.
  const said = new Map();
  for (const one of Array.isArray(given.talk?.talking) ? given.talk.talking : []) {
    if (!one || !MODEL.test(String(one.model)) || one.parent) continue;
    const of = said.get(one.model) || [];
    if (of.length < 2) said.set(one.model, [...of, one]);
  }
  const seen = new Set(skip);
  const take = (item) => {
    const key = keyOf(item);
    if (seen.has(key)) return null;
    seen.add(key);
    return item;
  };
  const top = showable(given.top);
  const newest = showable(given.newest);
  const build = (m, extra = {}) => ({ kind: "build", model: m, said: said.get(m.id) || null, ...extra });
  // For you: the newest of what builders made first, newest first, so the
  // first card is the newest real build (sitewalk4, 2026-11-30: signed out
  // it led with Brickworks' own of 24 October, BrickManBill's of 2 and 5
  // days ago under them). The week's pick after LEAD of them, still on the
  // first page however many there are, then the rest of theirs; then Top
  // and New in turn, the house's seeds among them.
  // And one a maker before any maker's second (oneEachFirst; uxaudit14 #4: 3 of 3 on the first screen, and 5
  // of 5 in the studio's New in the gallery, were one builder's newest).
  const builds = [];
  if (tab === "foryou") {
    const real = oneEachFirst(newest.filter(realBuild)).map((m) => build(m, pick && m.id === pick.id ? { pick: true, note: pickNote } : {}));
    builds.push(...real.slice(0, LEAD));
    if (pick) builds.push(build(pick, { pick: true, note: pickNote }));
    builds.push(...real.slice(LEAD));
  }
  const lists = tab === "new" ? [newest, top] : [top, newest];
  for (let i = 0; i < Math.max(lists[0].length, lists[1].length); i += 1) {
    if (lists[0][i]) builds.push(build(lists[0][i]));
    if (tab !== "new" && lists[1][i]) builds.push(build(lists[1][i]));
  }
  const threads = (Array.isArray(given.talk?.threads) ? given.talk.threads : []).map((thread) => ({ kind: "talk", thread }));
  const photos = (Array.isArray(given.latest?.photos) ? given.latest.photos : []).map((photo) => ({ kind: "photo", photo }));
  const c = given.challenge?.challenge || given.shelves?.challenge || null;
  const live = c && (tests || !c.test) && ["open", "upcoming"].includes(c.state) && c.title ? c : null;
  const entries = live && Array.isArray(live.groups) ? live.groups.flatMap((group) => group.entries || []) : [];
  // The week open now, its template the month's way in while it has no
  // entries (challengeDoor).
  const week = given.challenge?.prompt_now || given.shelves?.prompt_now || null;
  const challenge = live ? [{ kind: "challenge", challenge: live, entries, week }] : [];
  // The model to try in 3D: one that may lead (leads), as the feed's first build is.
  const movers = [...top, ...newest].filter((m) => (m.motions || []).length || (m.moves || []).length);
  const tryModel = [...movers, top[0], newest[0], pick].find((m) => m && leads(m));
  const trying = tryModel && tab === "foryou" ? [{ kind: "try", model: tryModel }] : [];
  // Each builder with one model of theirs the feed was given, with its
  // picture (peoplePostHtml): their list names models by id and name only.
  const known = new Map([...top, ...newest, ...showable(given.latest)].map((m) => [String(m.id), m]));
  const designers = (Array.isArray(given.latest?.designers) ? given.latest.designers.filter((one) => personOf(one)) : [])
    .map((one) => {
      const theirs = (Array.isArray(one.models) ? one.models : []).map((m) => known.get(String(m?.id))).find(Boolean);
      return theirs ? { ...one, model: { id: theirs.id, name: theirs.name, thumb: theirs.thumb, image: theirs.image } } : one;
    });
  const people = designers.length && tab === "foryou" ? [{ kind: "people", designers }] : [];
  // Who moved into the village (/api/share?op=village, api/_village.js), newest first:
  // people, not the house's own first house (plot no. 1, villageseed), as realBuild leaves its models out.
  const moved = (Array.isArray(given.village?.houses) ? given.village.houses : [])
    .filter((house) => house && house.plot && String(house.by?.handle || "") !== HOUSE_HANDLE)
    .map((house) => ({ kind: "moved", house }));
  const queues = { build: builds, talk: threads, challenge, try: trying, people, photo: photos, moved };
  const items = [];
  const next = (kind) => {
    const queue = queues[kind];
    // For you opens on a build only one that may lead (leads): one of the
    // house's own the showcase gate passed only to be listed waits behind
    // it, and with none that may, the feed opens on what else there is.
    if (kind === "build" && tab === "foryou" && !items.length) {
      const at = queue.findIndex((item) => leads(item.model) && !seen.has(keyOf(item)));
      if (at < 0) return null;
      queue.unshift(...queue.splice(at, 1));
    }
    while (queue.length) {
      const item = take(queue.shift());
      if (item) return item;
    }
    return null;
  };
  if (tab === "new") {
    // Newest first by when each was made, the challenge third.
    const when = (item) => Date.parse(item.kind === "build" ? item.model.listed_at : item.kind === "talk"
      ? item.thread.last_at || item.thread.at : item.kind === "moved" ? item.house.at : item.photo.at) || 0;
    const all = [...builds, ...threads, ...photos, ...moved].sort((a, b) => when(b) - when(a));
    for (const item of all) if (take(item)) items.push(item);
    if (challenge.length && take(challenge[0])) items.splice(Math.min(2, items.length), 0, challenge[0]);
    return items;
  }
  for (const kind of FOR_YOU) {
    const item = next(kind);
    if (item) items.push(item);
  }
  // Nothing but builds that may not lead: they are the feed, not a blank one.
  if (!items.length) for (const item of builds.splice(0)) if (take(item)) items.push(item);
  for (const kind of ["build", "talk", "photo", "moved"]) {
    let item = next(kind);
    while (item) {
      items.push(item);
      item = next(kind);
    }
  }
  return items;
}

/// A row of the signed-in feed (/api/people?op=feed's, api/_follows.js) as
/// an item: a model or a version with its card, a photo of a build.
export function feedItem(row) {
  // The person's own (supabase/feed_self.sql): drawn as theirs, no Follow.
  const mine = row?.mine === true;
  if (row?.kind === "photo" && row.photo && PHOTO.test(String(row.photo.id))) {
    return { kind: "photo", photo: { ...row.photo, model: row.model, model_name: row.name, by: row.by, at: row.at, words: row.said, mine } };
  }
  if (row?.card && MODEL.test(String(row.card.id)) && pictureOf(row.card)) {
    return { kind: "build", model: { ...row.card, by: row.card.by || row.by }, line: ["version", "entry"].includes(row.kind) ? row.kind : "",
      mine };
  }
  return null;
}
