// The gallery's models: its Top, New and Following tabs (web/gallery.html,
// which switches between its lists, web/gallery.js): the models people
// listed when they shared them, a page at a time from /api/share?op=list
// (api/share.js), searched, filtered and ordered as the controls say
// (docs/SOCIAL.md U3).
//
// Which models, in which order, are the tabs: Top (the default: builds
// finished, remixes and the Tested mark, supabase/discovery.sql; never
// views), over all time, this month or this week; New; and, signed in,
// Following, the models of the people you follow. The kinds are a row of
// pills; the rest (the order, the size, instructions, Technic, Tested,
// hand-built or with the assistant, and on a phone Top's time) is in
// Filters. The time windows, Following and Made are offered only when the
// list says it can answer them (supabase/gallery_tabs.sql applied).
//
// The question lives in the address (/gallery?q=castle&kind=space&sort=newest),
// so a search can be sent to somebody and a reload asks it again; gallery.js
// puts it there and pages the list (web/pager.js).
//
// The front of it, Top over all time with nothing asked, has this week's
// pick as its first card (/api/share?op=shelves): the one the daily cron
// kept for the week (api/_featured.js), worked out from the past seven
// days' builds, remixes and Tested marks while it has none, unless the
// site's owner chose one. After the first rows, its shelves: today's
// featured model and today's set from the LDraw library, as the cron kept
// them; what a signed-in
// person can build now, every part in their collection, and small builds,
// the Size filter's Small by Top builds, once there are three of them
// (D12: a shelf of one looks broken).
//
// Signed in (web/account.js has a sign-in kept in this browser), the list
// and the shelves are asked with mine=1 and the sign-in: each card says
// whether they like it, and how much of it their collection holds; Filters
// offers Parts I own. Their own, so never kept by the CDN. A like from a
// card counts at once; signed out, it asks them to sign in first.
//
// Names, credits and tags were typed by strangers, so every one goes on
// the page as text, never as markup (web/card.js escapes what it draws); a
// link is built from the model's id alone, and only an id that is one.
// Same origin throughout: the site's content security policy lets a page
// talk to itself and a short list of others.
//
// Each card is web/card.js's, the one every page of the site draws.
import { FEED_SIZES, challengeLineHtml, counted, iconButtonHtml, langAt, likeName, modelCard, pickParts, say, sayIn, themeSaid } from "/card.js";
// The toast, and Filters closing on a click elsewhere as a "more" menu does.
import { toast } from "/kit.js";
// The pick's picture turning in 3D under a resting mouse.
import { turnOnHover } from "/turn3d.js";
// How much of each card's model they own, where an answer drew it without
// (the pick, a shelf asked before the sign-in came): canbuild.
import "/owned.js";

const ID = /^[A-Za-z0-9]{10}$/;
// A set of the LDraw library's (api/_library.js SET_ID).
const SET_ID = /^[a-z]{2,8}-[A-Za-z0-9_-]{1,120}$/;
const $ = (id) => document.getElementById(id);
// The orders this page offers; Most viewed is not one (D6: views never
// rank), though the list still answers it for the app.
const ORDERS = ["top", "newest", "likes", "builds", "remixes", "owned"];

/// "24 Oct", or "24 Oct 2025" in another year: the day a model was shared,
/// as the page's language writes it.
function sharedOn(at) {
  const lang = document.documentElement.lang;
  const year = new Date(at).getUTCFullYear() === new Date().getUTCFullYear() ? {} : { year: "numeric" };
  return new Intl.DateTimeFormat(lang && lang !== "en" ? lang : "en-GB", { day: "numeric", month: "short", timeZone: "UTC", ...year })
    .format(at);
}

/// The models' list, as gallery.js [page] switches to it: {q, grid, tests,
/// ask(), state(), eager()}.
export function modelsList(page) {
  const { q, grid, tests } = page;
  const feed = $("feed");
  const sort = $("sort");
  const size = $("size");
  const made = $("made");
  const windowed = $("window");
  const instructions = $("instructions");
  const technic = $("technic");
  const tested = $("tested");
  // I can build now (canbuild): 90% of its parts or more in their
  // collection, the most complete first; offered once the list says they
  // have one (its answer's mine).
  const can = $("can");
  const shelves = $("shelves");
  // What the front's shelves are, once asked: null until then.
  let front = null;
  let weights = null;
  // The site's sign-in (web/account.js) while this browser has one: the
  // list and the shelves are then asked with it, and mine=1.
  let own = null;
  let filled = false;
  // The shelves, which the first page waits for (askShelves), asked once.
  let hold = null;
  let asked = false;
  // Whether the front's pick is one of the first page's, drawn in its own
  // place and not again in the list's.
  let pickTaken = false;
  // What the list said it can answer: Following, Made and Top's windows.
  // Following is taken as offered to a sign-in until the list says (it
  // offers it to anybody it is asked as, api/share.js), so the tab the page
  // shows from its first frame (gallery.html, data-signed) stays (pagefinish).
  let offers = { following: true, made: false, windows: false };
  // The question's own words, beside the controls that hold the rest.
  let kind = "";
  let tag = "";
  let following = false;
  // The list's own word on each of its models (whether they like it, how
  // much of it their collection holds), for the pick, which leads the list
  // in its place.
  const listed = new Map();
  // The pick the page was served with is the front's (drawShelves): an
  // address that asks anything else (another order or tab, a search, a
  // filter, a later page) takes it away now, not once the list is asked.
  const opened = new URLSearchParams(location.search);
  if ([...opened].some(([key, value]) => (key === "sort" ? value !== "top" : key === "page" ? Number(value) > 1
    : ["following", "window", "q", "kind", "tag", "size", "made", "instructions", "technic", "tested", "can"].includes(key)))) {
    $("pick-card")?.querySelector(":scope > [data-served]")?.closest("#pick")?.setAttribute("hidden", "");
    $("pick-card")?.replaceChildren();
  }

  /// [path] of the site's API as JSON: with the sign-in and mine=1 while
  /// there is one, and once more without when the sign-in has ended.
  async function askApi(path) {
    if (own) {
      const answer = await own.call(`${path}&mine=1`).catch(() => null);
      if (answer && answer.status !== 401) return answer;
      own = null;
    }
    const reply = await fetch(path, { headers: { accept: "application/json" } });
    return { status: reply.status, body: await reply.json().catch(() => ({})) };
  }

  /// A kind's words as its pill says them ("Town and buildings"), for what
  /// the pick is (card.js pickFacts); "" until the list has filled them in.
  const kindSaid = (id) => document.querySelector(`#kinds [data-kind="${CSS.escape(id)}"]`)?.textContent.trim() || "";

  /// Why today's featured model is featured, as api/_featured.js
  /// featuredSaid says it (FEATURED_DAYS, 30), but from its numbers here, so
  /// it is in the page's language; with none, the API's own few words.
  function featuredSaid(one) {
    const why = one.why || {};
    const done = [why.likes > 0 && counted(why.likes, "like", "likes"),
      why.builds > 0 && counted(why.builds, "build finished", "builds finished"),
      why.comments > 0 && counted(why.comments, "comment", "comments"),
      why.remixes > 0 && counted(why.remixes, "remix", "remixes")].filter(Boolean);
    return done.length ? say("{done} in the past 30 days", { done: done.join(", ") }) : say(String(one.said || ""));
  }

  /// What a select says: until the first answer fills it in, what the
  /// address asked of it.
  const chosen = (select) => (filled ? select.value : select.dataset.wanted || "");
  const order = () => chosen(sort) || "top";

  /// Whether anything is asked beyond which models and their order.
  function searching() {
    return Boolean(q.value.trim() || kind || tag || chosen(size) || chosen(made)
      || instructions.checked || technic.checked || tested.checked || can.checked);
  }

  /// The front: Top over all time, everybody's, nothing asked.
  const atFront = () => order() === "top" && !following && !chosen(windowed) && !searching();

  const shownPage = () => page.state()?.last || 1;

  /// The question the controls ask, as a query string: for the list
  /// (sort always said, the list's own default being newest), or for the
  /// address (Top left out, the page's default, and the last page shown).
  /// With [over], as it would be with those changed: a tab's own address.
  function question({ address = false, over = {} } = {}) {
    const at = { kind, tag, following, sort: order(), window: chosen(windowed), page: shownPage(), ...over };
    const asked = new URLSearchParams();
    const words = q.value.trim().slice(0, 100);
    if (words) asked.set("q", words);
    if (at.kind) asked.set("kind", at.kind);
    if (chosen(size)) asked.set("size", chosen(size));
    if (chosen(made)) asked.set("made", chosen(made));
    if (instructions.checked) asked.set("instructions", "1");
    if (technic.checked) asked.set("technic", "1");
    if (tested.checked) asked.set("tested", "1");
    if (can.checked) asked.set("can", "1");
    if (at.tag) asked.set("tag", at.tag);
    if (at.following) asked.set("following", "1");
    if (!address || at.sort !== "top") asked.set("sort", at.sort);
    if (at.sort === "top" && at.window) asked.set("window", at.window);
    if (address && at.page > 1) asked.set("page", String(at.page));
    if (tests) asked.set("tests", "1");
    return asked;
  }

  /// The address of what is asked now, or with [over] changed: /de/gallery
  /// in German.
  function addressOf(over = {}) {
    const query = question({ address: true, over }).toString();
    return `${langAt()}/gallery${query ? `?${query}` : ""}`;
  }

  function fill(select, options) {
    const keep = select.dataset.wanted || select.value || "";
    select.dataset.wanted = "";
    for (const option of options || []) {
      if ([...select.options].some((o) => o.value === option.id)) continue;
      const item = document.createElement("option");
      item.value = String(option.id);
      item.textContent = say(String(option.label));
      select.append(item);
    }
    if ([...select.options].some((o) => o.value === keep)) select.value = keep;
  }

  /// Which of the models' tabs the question is.
  const tab = () => (following ? "following" : order() === "newest" ? "new" : "top");

  /// Top's window: on a phone in Filters, so the tabs have their row to
  /// themselves (beside it they showed two and a half); wider, at the
  /// tabs' end.
  const phone = matchMedia("(width < 600px)");
  function placeWindow() {
    const label = $("window-label");
    if (phone.matches) $("filters").querySelector(".menu-list").insertBefore(label, size.closest("label"));
    else document.querySelector(".gallery-bar").append(label);
    label.querySelector("span").classList.toggle("visually-hidden", !phone.matches);
  }
  /// Whether Top's window is one of Filters' now.
  const windowFiltered = () => phone.matches && !$("window-label").hidden && Boolean(chosen(windowed));

  /// The tabs' own: Following once signed in and the list can answer it,
  /// Top's window, Made, and the kinds as the question has them.
  function drawTabs() {
    const followed = $("tabs").querySelector('[data-tab="following"]');
    followed.hidden = !(own && offers.following);
    followed.dataset.decided = "";
    $("window-label").hidden = !(offers.windows && order() === "top" && !following);
    $("made-label").hidden = !offers.made;
    for (const pill of document.querySelectorAll("#kinds [data-kind]")) {
      pill.setAttribute("aria-pressed", String(pill.dataset.kind === kind));
    }
  }

  /// The kinds as pills, once the list says what they are.
  function fillKinds(kinds) {
    const row = $("kinds");
    for (const one of kinds || []) {
      if (row.querySelector(`[data-kind="${CSS.escape(String(one.id))}"]`)) continue;
      const pill = document.createElement("button");
      pill.type = "button";
      pill.className = "pill";
      pill.dataset.kind = String(one.id);
      pill.textContent = say(String(one.label));
      pill.setAttribute("aria-pressed", "false");
      row.append(pill);
    }
  }

  /// What each select now says, in its own words ("Small (under 200
  /// parts)"), or "" for its first choice; until the list has filled it
  /// in, what the address asked of it, so its chip is there from the first
  /// frame and only its words change.
  const saidBy = (select) => (!filled ? select.dataset.wanted || ""
    : chosen(select) && select.selectedIndex > 0 ? select.options[select.selectedIndex].textContent : "");

  /// How many filters are on, on the Filters button, and each as a chip
  /// to let go of: the tag, an order other than the tabs', a size, how it
  /// was made and each box ticked; Clear all once there are two.
  function sayFilters() {
    let on = [chosen(size), chosen(made), instructions.checked, technic.checked, tested.checked, can.checked,
      windowFiltered()].filter(Boolean).length;
    if (!["top", "newest"].includes(order())) on += 1;
    const n = $("filters-said");
    n.textContent = on ? String(on) : "";
    n.hidden = !on;
    $("filters").querySelector("summary").setAttribute("aria-label", on ? say("Filters, {n} on", { n: on }) : say("Filters"));
    const chips = $("chips");
    const kept = chips.contains(document.activeElement) ? [...chips.children].indexOf(document.activeElement) : -1;
    chips.replaceChildren();
    const chip = (words, said, drop, kind = "pill") => {
      const one = document.createElement("button");
      one.type = "button";
      one.className = kind;
      one.textContent = `${words} ×`;
      one.setAttribute("aria-label", said);
      one.addEventListener("click", drop);
      chips.append(one);
    };
    if (tag) chip(tag, say("Stop filtering by the tag {tag}", { tag }), () => { tag = ""; page.ask(); }, "pill tag");
    if (!["top", "newest"].includes(order())) {
      const words = saidBy(sort) || order();
      chip(words, say("Stop ordering by {words}", { words }), () => { sort.value = "top"; page.ask(); });
    }
    for (const [select, what] of [[size, say("size")], [made, say("how it was made")]]) {
      const words = saidBy(select);
      if (words) chip(words, say("Stop filtering by {what}: {words}", { what, words }), () => { select.value = ""; page.ask(); });
    }
    for (const [box, words] of [[instructions, say("Has instructions")], [technic, say("Technic or mechanism")],
      [tested, say("Tested only")], [can, say("I can build now")]]) {
      if (box.checked) chip(words, say("Stop filtering by {words}", { words }), () => { box.checked = false; page.ask(); });
    }
    if (chips.children.length > 1) {
      const all = document.createElement("button");
      all.type = "button";
      all.className = "link";
      all.textContent = say("Clear all");
      all.addEventListener("click", () => {
        for (const select of [size, made]) select.value = "";
        if (!["top", "newest"].includes(sort.value)) sort.value = "top";
        instructions.checked = technic.checked = tested.checked = can.checked = false;
        tag = "";
        page.ask();
      });
      chips.append(all);
    }
    chips.hidden = !chips.children.length;
    // A chip let go of: the focus on what took its place, never the body.
    if (kept >= 0) (chips.children[Math.min(kept, chips.children.length - 1)] || q).focus();
  }

  /// A card of the list, its like a button, and Save and your lists over
  /// its picture's foot (web/keep.js); [eager] for the first screen's. A
  /// card of the grid's is offered its picture at the width it is drawn
  /// (FEED_SIZES); the pick (drawShelves), across most of the row, the whole one.
  const card = (model, eager = false) => modelCard(model, { like: true, eager, keep: true, sizes: FEED_SIZES });

  /// The shelves, drawn from [front]: the pick as the first card and the
  /// shelves after the first rows, on the gallery's front alone.
  function drawShelves() {
    // The front's first page alone: a page opened by its address has none.
    const shown = atFront() && (page.state()?.first || 1) <= 1;
    const pick = shown && front && front.pick && front.pick.model && ID.test(String(front.pick.model.id)) ? front.pick : null;
    const small = shown && front && front.small ? (front.small.models || []).filter((m) => m && ID.test(String(m.id))) : [];
    const holder = $("pick-card");
    // The pick the page was served with (tools/web/home_shelf.mjs, seo2): at
    // the front it stays where it is until the shelves have answered, so the
    // first screen's largest picture is there before anything is asked;
    // anywhere else, or once they could not be read, it goes.
    const served = holder.querySelector(":scope > .pick-card[data-served]");
    const waiting = !front && document.documentElement.dataset.shelves !== "broken";
    // Drawn again around the served card when it is the same pick: its
    // picture, already painted, never leaves the page (no picture asked
    // again, no blank while it comes, and no second paint of the page's
    // largest picture for the browser to count as a later LCP).
    const same = Boolean(served && pick && served.dataset.id === String(pick.model.id));
    if (served && shown && waiting) {
      $("pick").hidden = false;
    } else {
      $("pick").hidden = !pick;
      if (!same) holder.replaceChildren();
    }
    if (pick) {
      // Card, marks, why, its own words and the ways into the studio: one
      // drawing with the page as served (card.js pickParts).
      const model = { ...pick.model, ...(listed.get(String(pick.model.id)) || {}) };
      let picked = modelCard(model, { like: true, eager: true, keep: true, picked: pickParts(pick, model, kindSaid) });
      if (same) {
        const frame = served.querySelector(":scope > .frame");
        const shownPicture = frame.querySelector(":scope > img");
        const fresh = picked.querySelector(":scope > .frame");
        for (const child of [...frame.children]) if (child !== shownPicture) child.remove();
        frame.append(...[...fresh.children].filter((child) => child.tagName !== "IMG"));
        frame.className = fresh.className;
        served.querySelector(":scope > .words").replaceWith(picked.querySelector(":scope > .words"));
        for (const { name, value } of [...picked.attributes]) served.setAttribute(name, value);
        served.removeAttribute("data-served");
        picked = served;
      }
      // Featured across the grid's width, turning in 3D under a resting mouse.
      turnOnHover(picked, picked.querySelector(".frame"), { id: String(pick.model.id), name: String(pick.model.name || "") });
      if (!same) holder.append(picked);
      // Not twice on one screen: the pick leads, the list goes on without it.
      grid.querySelector(`.model[data-id="${pick.model.id}"]`)?.remove();
    }
    // Today's featured model and set (api/_featured.js), each marked as
    // the pick is, and why: the featured model's in the API's words
    // (featuredSaid: only what is true of it), the set's its theme and
    // decade. A set is nobody's to like: its card has no like.
    // Today's only when the cron kept it today (UTC, as it keeps a day): a
    // day it missed leaves yesterday's shown (gallery_features_now keeps
    // two days), which says the day it was featured.
    const featuredDay = Date.parse(`${String(front?.featured?.day || "")}T00:00:00Z`);
    const featuredLabel = !Number.isFinite(featuredDay) || front.featured.day === new Date().toISOString().slice(0, 10)
      ? say("Featured today") : say("Featured {day}", { day: sharedOn(featuredDay) });
    const spot = shown && front ? [["featured", front.featured, ID, featuredLabel],
      ["library", front.library, SET_ID, sayIn("mark", "LDraw library")]]
      .filter(([, one, valid]) => one && one.model && valid.test(String(one.model.id))) : [];
    $("spotlight").hidden = spot.length === 0;
    // Its line says what is on it. A day with no model featured (none of the gallery's qualified, or the one
    // featured was taken out of it: showcase2, 2026-11-30) shows the library's set alone, under "A model from
    // the gallery and a set from the LDraw library", which was not so. The page's own line (in its language)
    // when both are there.
    const spotSaid = $("spotlight").querySelector(".shelf-said");
    if (spotSaid) {
      spotSaid.dataset.both ??= spotSaid.textContent;
      const slots = spot.map(([slot]) => slot).join(" ");
      spotSaid.textContent = slots === "featured" ? say("A model from the gallery, chosen each day.")
        : slots === "library" ? say("A set from the LDraw library, chosen each day.")
          : spotSaid.dataset.both;
    }
    $("spotlight-models").replaceChildren(...spot.map(([slot, one, , label]) => {
      const drawn = slot === "featured" ? card({ ...one.model, ...(listed.get(String(one.model.id)) || {}) })
        : modelCard(one.model);
      drawn.dataset.slot = slot;
      const frame = drawn.querySelector(".frame");
      const marks = frame.querySelector(".marks") || frame.appendChild(document.createElement("div"));
      marks.className = "marks";
      const mark = document.createElement("span");
      mark.className = "pill new";
      mark.textContent = label;
      marks.prepend(mark);
      const said = slot === "featured" ? featuredSaid(one) : [one.why?.theme && themeSaid(one.why.theme), one.why?.decade].filter(Boolean).join(", ");
      if (said) {
        const why = document.createElement("p");
        why.className = "why";
        why.textContent = said;
        (drawn.querySelector(".by") || drawn.querySelector(".words"))?.after(why);
      }
      return drawn;
    }));
    // A shelf of one or two looks broken: three at least (D12).
    $("small").hidden = small.length < 3;
    // Lazy, under the first rows: map's index is no [eager] (it made seven
    // of the eight eager, far under the first screen).
    $("small-models").replaceChildren(...(small.length < 3 ? [] : small.map((one) => card(one))));
    $("small-all").hidden = !(front && front.small && front.small.more);
    // What they can build now: signed in, every part in their collection.
    const signedIn = Boolean(shown && front && "mine" in front);
    const pool = signedIn ? front.mine : null;
    const ready = pool && front.ready ? (front.ready.models || []).filter((m) => m && ID.test(String(m.id))) : [];
    $("ready").hidden = !signedIn;
    $("ready-models").replaceChildren(...ready.map((one) => card(one)));
    $("ready-models").hidden = ready.length === 0;
    $("ready-all").hidden = !pool;
    const said = $("ready-said");
    if (!pool) {
      said.textContent = say("Tell Brickworks what you own (in the app, Build › My collection…) and this "
        + "shows what in the gallery you can build with it.");
    } else if (!ready.length) {
      said.textContent = say("Nothing in the gallery is all in your collection of {parts} yet. "
        + "Parts I own, in Filters, shows what is closest.", { parts: counted(pool.pieces, "part") });
    } else {
      said.textContent = say("Every part of these is in your collection of {parts}: the most built and remixed first.",
        { parts: counted(pool.pieces, "part") });
    }
    if (pool && pool.unknown) {
      const sets = counted(pool.unknown, "set");
      said.textContent += " " + (pool.unknown === 1
        ? say("{sets} of yours has no parts list here, so what is in it is not counted.", { sets })
        : say("{sets} of yours have no parts list here, so what is in them is not counted.", { sets }));
    }
    // Nothing listed at all: the empty gallery says so, with no shelf.
    shelves.hidden = ($("small").hidden && $("ready").hidden && $("spotlight").hidden) || grid.children.length === 0;
    feed.dataset.front = !shown ? "" : pick || !$("pick").hidden ? "pick" : "plain";
  }

  /// How Top builds weighs, said under the list while it is chosen.
  function sayScore() {
    const line = $("score-said");
    const w = weights;
    line.hidden = !(w && order() === "top" && grid.children.length);
    if (w) {
      line.textContent = say("Top builds: a build finished counts {builds}, a remix {remixes} and the "
        + "Tested mark {tested}. Views count for nothing.", { builds: w.builds, remixes: w.remixes, tested: w.tested });
    }
  }

  /// This month's challenge, in one line under the question: the one open
  /// now, or the next to open (supabase/challenges.sql).
  function sayChallenge() {
    const line = $("challenge-line");
    const challenge = front && front.challenge;
    line.hidden = !challenge;
    // One drawing with the page as served (card.js challengeLineHtml): over
    // the served pick, a line that came later pushed it down (seo2).
    line.innerHTML = challenge ? challengeLineHtml(challenge, { tests }) : "";
  }

  /// The front's shelves, asked once; drawn whenever the question changes.
  /// [draw]: false when the first page is waiting on them, to draw the pick,
  /// the challenge and the cards in one frame: each drawn as it came moved
  /// the others (the pick put in before the cards pushed every card on).
  async function askShelves({ draw = true } = {}) {
    try {
      const reply = await askApi(`/api/share?op=shelves${tests ? "&tests=1" : ""}`);
      if (reply.status !== 200) throw new Error(String(reply.status));
      front = reply.body;
      if (front.score) weights = front.score;
    } catch {
      front = null;
    }
    document.documentElement.dataset.shelves = front ? "ready" : "broken";
    if (!draw) return;
    drawShelves();
    sayScore();
    sayChallenge();
  }

  /// What an empty answer says: nothing listed at all, nothing matching,
  /// or a tab or a window with nothing in it yet, with the way on.
  function sayNone() {
    const none = grid.children.length === 0 && $("pick").hidden;
    const quiet = !searching() && (following || Boolean(chosen(windowed)));
    $("empty").hidden = !none || searching() || quiet;
    $("nothing").hidden = !none || !searching();
    $("quiet").hidden = !none || !quiet;
    if (none && quiet) {
      const go = $("quiet-go");
      if (following) {
        $("quiet-said").textContent = say("Nobody you follow has listed a model yet. Follow a designer from "
          + "their page or from beside one of their models, and what they list comes here.");
        go.textContent = say("See Top");
        go.href = addressOf({ following: false, sort: "top", window: "", page: 1 });
      } else {
        const span = windowed.value === "week" ? say("this week") : windowed.value === "month" ? say("this month") : say("lately");
        $("quiet-said").textContent = say("Nothing was built or remixed here {span} yet. A model joins Top "
          + "when somebody builds it to its last step, remixes it, or it is Tested.", { span });
        go.textContent = say("See all time");
        go.href = addressOf({ window: "", page: 1 });
      }
    }
  }

  /// The address asked what the list does not know (a kind that is not
  /// one, say, Parts I own signed out, or Following before it can be
  /// answered): the whole gallery instead, and the address put right.
  class Unknown extends Error {}

  /// Page [n] of the list as cards, once the shelves the first page waits
  /// for have come too, so the pick, the challenge and the cards are drawn
  /// in one frame (each drawn as it came moved the others).
  async function load(n) {
    const asked = question();
    asked.set("page", String(n));
    const reply = await askApi(`/api/share?op=list&${asked}`);
    if ((reply.status === 400 || reply.status === 401) && !filled && [...question({ address: true }).keys()]
      .some((key) => !["tests", "page"].includes(key))) throw new Unknown();
    if (reply.status !== 200) throw new Error(String(reply.status));
    if (hold) await hold;
    const data = reply.body;
    const eager = page.eager();
    // A card once: the front's pick leads, and the list goes on without it.
    const pick = n === 1 && atFront() && front && front.pick && front.pick.model ? String(front.pick.model.id) : "";
    const items = [];
    if (n === 1) pickTaken = false;
    for (const model of data.models || []) {
      const id = String(model && model.id);
      if (!ID.test(id)) continue;
      listed.set(id, model);
      if (id !== pick) items.push(card(model, items.length < eager));
      else pickTaken = true;
    }
    return { items, more: Boolean(data.more), data };
  }

  /// What the page says once a page of the list is drawn: on the first,
  /// the controls the list offers, the tabs, the shelves and the challenge.
  function drawn({ answer, fresh }) {
    const data = answer.data || {};
    if (fresh) {
      offers = { following: data.following === true, made: Array.isArray(data.mades),
        windows: Array.isArray(data.windows) };
      if (!filled) {
        fillKinds(data.kinds);
        fill(size, data.sizes);
        fill(sort, (data.sorts || []).filter((one) => ORDERS.includes(one.id)));
        fill(made, data.mades);
        fill(windowed, data.windows);
        filled = true;
      }
    }
    if (data.score) weights = data.score;
    // I can build now: only for somebody whose collection the list counted
    // (its answer's mine); ticked by an address, it stays to be let go of.
    $("can-label").hidden = !(data.mine || can.checked);
    // The shelves first: whether there is nothing to show reads the pick, and
    // the page is served with the deploy's pick drawn (tools/web/home_shelf.mjs)
    // until they say there is none. Said before, an empty gallery said
    // nothing over a gap where that pick had been (stale3, 2026-12-21).
    drawShelves();
    sayNone();
    if (fresh) {
      $("found").textContent = grid.children.length
        ? (data.more ? say("{models}, more below", { models: counted(grid.children.length, "model") })
          : counted(grid.children.length, "model")) : "";
    }
    drawTabs();
    sayFilters();
    sayScore();
    if (hold) {
      hold = null;
      sayChallenge();
    }
    document.documentElement.dataset.gallery = "ready";
  }

  /// A page that did not come: an address the list does not know asks the
  /// whole gallery instead; true when that is what was done.
  function failed({ trouble }) {
    if (!(trouble instanceof Unknown)) return false;
    for (const select of [size, sort, made, windowed]) select.dataset.wanted = "";
    q.value = "";
    instructions.checked = technic.checked = tested.checked = can.checked = false;
    kind = tag = "";
    following = false;
    page.ask();
    return true;
  }

  /// [select] set to [value], or, until the list has said what it may
  /// hold, wanting it.
  function choose(select, value) {
    if (!filled) select.dataset.wanted = value;
    else select.value = [...select.options].some((one) => one.value === value) ? value : select.options[0]?.value || "";
  }

  // --- a like from a card ---------------------------------------------------

  /// Every like button of model [id] on the page (the pick, the list, a
  /// shelf), drawn as [liked] with [likes].
  function drawLike(id, liked, likes) {
    for (const button of document.querySelectorAll(`[data-like="${id}"]`)) {
      const made = document.createElement("template");
      const name = button.closest(".model")?.querySelector("a.open")?.textContent || "";
      made.innerHTML = iconButtonHtml({ icon: "like", name: likeName(name), count: likes, one: "like", pressed: liked,
        small: true, attrs: `data-like="${id}"` });
      const fresh = made.content.firstElementChild;
      button.setAttribute("aria-pressed", fresh.getAttribute("aria-pressed"));
      button.setAttribute("aria-label", fresh.getAttribute("aria-label"));
      button.replaceChildren(...fresh.childNodes);
    }
  }

  async function like(button) {
    const id = button.dataset.like;
    if (!ID.test(id)) return;
    if (!own) {
      const account = await import("/account.js");
      if (!account.signedIn() && !(await account.askToSignIn(say("Sign in to like it: we email you a code, no password.")))) return;
      own = account;
    }
    const was = button.getAttribute("aria-pressed") === "true";
    // Its digits alone: 1,234 here is 1.234 in German and 1 234 in French.
    const count = Number(button.querySelector(".n")?.textContent.replace(/\D/g, "")) || 0;
    // At once, then as the server counts it.
    drawLike(id, !was, Math.max(0, count + (was ? -1 : 1)));
    button.disabled = true;
    const answer = await own.call(`/api/people?op=like&id=${id}`, { method: "POST", body: { on: !was } })
      .catch(() => ({ status: 0, body: {} }));
    button.disabled = false;
    if (answer.status === 200) {
      drawLike(id, answer.body.liked === true, Number(answer.body.likes) || 0);
      return;
    }
    drawLike(id, was, count);
    toast(answer.body && answer.body.error ? say(String(answer.body.error)) : say("That did not work just now. Try again."));
  }

  feed.addEventListener("click", (event) => {
    const button = event.target.closest("[data-like]");
    if (button) {
      event.preventDefault();
      like(button);
    }
  });

  // --- the controls ---------------------------------------------------------

  $("kinds").addEventListener("click", (event) => {
    const pill = event.target.closest("[data-kind]");
    if (!pill) return;
    kind = pill.dataset.kind;
    page.ask();
  });
  for (const control of [sort, size, made, windowed, instructions, technic, tested, can]) control.addEventListener("change", () => page.ask());
  placeWindow();
  phone.addEventListener("change", () => {
    placeWindow();
    sayFilters();
  });
  $("filters-clear").addEventListener("click", () => {
    if (windowFiltered()) windowed.value = "";
    for (const select of [size, made]) select.value = "";
    if (!["top", "newest"].includes(sort.value)) sort.value = "top";
    instructions.checked = technic.checked = tested.checked = can.checked = false;
    page.ask();
  });

  return {
    flag: "gallery",
    page: "gallery",
    noun: ["model", "models"],
    tabs: ["top", "new", "following"],
    tab,
    title: () => say("Gallery · Models built in Brickworks"),
    // The gallery's own title and line (web/gallery.html), each other shelf its own (sitefixB).
    heading: () => ({ h1: say("Gallery"),
      lede: say("Models people built and shared in Brickworks: turn one in 3D, build it step by step, or make it yours.") }),
    search: () => ({ label: say("Search the gallery"), placeholder: say("Search models, builders, tags") }),
    /// The address's question, put in the controls: what the selects may
    /// hold is filled in when the list says, so what is wanted waits on
    /// the select until then.
    enter(given) {
      const askedSort = given.get("sort") || "top";
      choose(sort, ORDERS.includes(askedSort) ? askedSort : "top");
      for (const [select, name] of [[size, "size"], [made, "made"], [windowed, "window"]]) choose(select, given.get(name) || "");
      instructions.checked = given.get("instructions") === "1";
      technic.checked = given.get("technic") === "1";
      tested.checked = given.get("tested") === "1";
      can.checked = given.get("can") === "1";
      kind = (given.get("kind") || "").slice(0, 24);
      tag = (given.get("tag") || "").slice(0, 24);
      following = given.get("following") === "1";
      // The shelves, asked once, the first time the models are shown.
      if (!asked) {
        asked = true;
        hold = askShelves({ draw: false });
      }
      drawTabs();
      sayFilters();
    },
    /// Its own taken off the page as another list takes its place.
    leave() {
      feed.dataset.front = "";
      $("pick").hidden = true;
      $("pick-card").replaceChildren();
      $("chips").hidden = true;
    },
    href: (n) => addressOf({ page: n }),
    /// Tab [which] of the models, as it would be asked.
    hrefOf: (which) => addressOf({ following: which === "following", sort: which === "top" ? "top" : "newest",
      window: "", page: 1 }),
    /// The front's own before a new question's answer: the pick, the
    /// shelves and the chips as the controls now say.
    asking() {
      sayFilters();
      drawTabs();
      drawShelves();
      sayScore();
    },
    load,
    drawn,
    failed,
    counted: () => grid.querySelectorAll(".model").length + (pickTaken && (page.state()?.first || 1) <= 1 && !$("pick").hidden ? 1 : 0),
    searching,
    clear() {
      for (const select of [size, made]) select.value = "";
      instructions.checked = technic.checked = tested.checked = can.checked = false;
      kind = tag = "";
    },
    /// The sign-in kept in this browser (web/account.js), or null.
    signIn(account) {
      own = account;
      drawTabs();
    },
  };
}
