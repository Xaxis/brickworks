// Your profile, /profile (profile.html): your page as everybody sees it at
// /u/<handle>, with Edit profile, and the tabs only you see beside its
// own (docs/SOCIAL.md U6, D9). Models and Builds as everybody sees them,
// and Likes when you chose to show them (Settings); Saved (favourites,
// collections, whom you follow), Sets (what you own and what it builds),
// Insights (how your models are doing, designs.js) and Achievements (your
// level on each track and the way to the next, supabase/achievements.sql). Edit profile also puts
// a picture of your own in your avatar's place, cropped to a circle here
// (picture.js), or takes it off again.
// Signed in with no profile yet, a name and a handle to make one. The
// settings are at /settings (settings.js).
//
// Every word — a name, a handle, a collection's, a model's — goes on the
// page as text, never as markup; a link is built from an id or a handle
// only when it is one. Each tab asks for its own when it is first opened
// and draws what came, so one that cannot be read leaves the others.
import { age, askAgeIfAsked, askToSignIn, call, signOut, signedIn } from "/account.js";
import { bindWay, takeWay, wayFailed } from "/sign-in.js";
import { followsSent, showFeedCount } from "/follow.js";
import { ask, avatarHtml, awardsHtml, iconHtml, toast } from "/kit.js";
import { GRID_SIZES, appAt, counted, fitAwards, langAt, minifigOf, number, say, setPhoto, sharpPhotos, told } from "/card.js";
import { openShare, sheetFor } from "/share-sheet.js";
import { collectionView } from "/collection-view.js";
// How much of each of their models the person looking owns (canbuild).
import "/owned.js";

// A date as the page's language writes one: "October 2026".
const LOCALE = /^(?:de|fr|es)$/.test(globalThis.brickworksLang?.code || "") ? globalThis.brickworksLang.code : "en-GB";

/// [said], a sentence in the page's language (web/card.js say), into
/// [into]: each {name} in it [parts]'s element or words.
function sayInto(into, said, parts) {
  for (const piece of said.split(/(\{\w+\})/)) {
    const name = /^\{(\w+)\}$/.exec(piece)?.[1];
    if (piece) into.append(name && name in parts ? parts[name] : piece);
  }
}

// What only a signed-in page draws (card.js, designs.js), fetched as the
// page starts when this browser has a sign-in, and not at all when not:
// the page a visitor who is not signed in gets is two lines and a button.
let modelCard;
let levelName;
let TRACKS;
let showDesigns;
let drawing = null;
function drawn() {
  drawing ||= Promise.all([import("/card.js"), import("/designs.js")]).then(([cards, designs]) => {
    ({ modelCard, levelName, TRACKS } = cards);
    ({ showDesigns } = designs);
  });
  return drawing;
}
if (signedIn()) drawn();

const $ = (id) => document.getElementById(id);
const ID = /^[A-Za-z0-9]{10}$/;
const HANDLE = /^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$/;
const SINCE = new Intl.DateTimeFormat(LOCALE, { month: "long", year: "numeric", timeZone: "UTC" });
const TABS = ["models", "builds", "likes", "saved", "sets", "insights", "achievements"];
// Models are shown a row at a time on a laptop (two on a phone), so the
// page is your profile and its work, not a wall of cards (docs/SOCIAL.md
// U6: under 2,000 px at 1280): Show more for the rest, two rows a press.
function step(first) {
  const grid = $("my-models");
  // The grid's columns as drawn ("300px 300px …"), or as written while hidden.
  const said = getComputedStyle(grid).gridTemplateColumns;
  const columns = Number(/repeat\((\d+)/.exec(said)?.[1]) || said.split(" ").filter(Boolean).length || 2;
  return columns * (first && columns > 2 ? 1 : 2);
}

// What the server said of you: op=me (your profile, collections, mail,
// what your profile shows and what you may pin) and op=profile (your page
// as everybody sees it), and whether you are under 13.
let mine = null;
let shown = null;
let young = false;
// Each tab is drawn once, when first opened, and again after a change.
const drawnTabs = new Set();
let models = { queue: [], page: 0, more: false };
let liked = { page: 0, more: false };

/// An element, its class, and what is in it: text or elements.
function make(tag, className = "", ...inside) {
  const made = document.createElement(tag);
  if (className) made.className = className;
  for (const one of inside) if (one !== null && one !== undefined && one !== "") made.append(one);
  return made;
}

const handleOf = () => (mine && mine.profile && HANDLE.test(String(mine.profile.handle)) ? String(mine.profile.handle) : "");
/// Your own picture as your avatar, if you put one there (supabase/avatars.sql).
const pictureOf = () => String(mine?.avatar?.picture || "");
/// Whether your profile shows the models you liked (Settings, Privacy).
const likesShown = () => Boolean(shown && shown.liked_count !== null && shown.liked_count !== undefined);
/// Your level on each track (supabase/achievements.sql): none before the
/// file, nor under 13, whose page is shown to nobody.
const levels = () => (shown && Array.isArray(shown.levels) ? shown.levels.filter((one) => TRACKS && TRACKS[one?.track]) : []);

/// A model's card with a button under it, for something to do with it here.
function kept(model, action) {
  const box = make("div", "kept", modelCard(model));
  const button = make("button", "cta ghost small", action.label);
  button.type = "button";
  button.addEventListener("click", () => action.run(button, box));
  box.append(button);
  return box;
}

// ---------------------------------------------------------------------------
// The head: your page's, as /u/<handle> draws it (api/people.js profilePage).

/// The row of numbers: what your work earned and who follows you, each
/// said once there is one ("0 likes" never), builds finished first.
function numbersOf(body) {
  const earned = body && body.designer && Number(body.designer.models) > 0 ? body.designer : null;
  const rows = [
    ["builds", earned?.builds, say("build finished"), say("builds finished")],
    ["remixes", earned?.remixes, say("remix"), say("remixes")],
    ["models", earned ? earned.models : body?.models_count, say("model"), say("models")],
    ["likes", earned ? earned.likes : body?.likes, say("like"), say("likes")],
    ["followers", body?.followers, say("follower"), say("followers")],
    ["following", body?.following, say("following"), say("following")],
  ];
  return rows.filter(([, n]) => Number(n) > 0).map(([kind, n, one, many]) => {
    const li = make("li", "", make("b", "", number(n)), " ", make("span", "", Number(n) === 1 ? one : many));
    li.dataset.stat = kind;
    return li;
  });
}

function drawHead() {
  const person = mine.profile;
  const handle = handleOf();
  const body = shown || {};
  const name = String(body.name || person.name || "");
  $("title").textContent = name;
  $("avatar").outerHTML = avatarHtml({ handle, name, picture: pictureOf() }, { size: "huge", id: "avatar" });
  const designer = body.designer && Number(body.designer.models) > 0;
  const since = Date.parse(body.since || person.created_at || "");
  const line = $("handle-line");
  line.replaceChildren(`@${handle} · `, make("span", "", designer ? say("Designer") : say("Builder")),
    Number.isFinite(since) ? ` · ${say("building here since {when}", { when: SINCE.format(since) })}` : "");
  line.querySelector("span").dataset.role = "";
  const bio = body.bio ?? person.bio;
  $("bio-shown").textContent = bio ? String(bio) : "";
  $("bio-shown").hidden = !bio;
  const links = $("links-shown");
  links.replaceChildren(...(Array.isArray(body.links) ? body.links : []).filter((one) => /^https:\/\//.test(String(one.href)))
    .map((one) => {
      const a = make("a", "", String(one.said || one.href));
      a.href = String(one.href);
      a.rel = "ugc nofollow noopener";
      a.target = "_blank";
      return make("li", "", a);
    }));
  links.hidden = links.children.length === 0;
  $("numbers").replaceChildren(...numbersOf(body));
  // What you earned, as your page shows everybody (docs/SOCIAL.md U13):
  // none under 13, whose page is shown to nobody.
  const awards = document.createElement("template");
  awards.innerHTML = awardsHtml(Array.isArray(body.achievements) ? body.achievements : []);
  $("awards-shown").replaceChildren(document.importNode(awards.content, true));
  $("awards-shown").hidden = !$("awards-shown").childElementCount;
  // One line on a phone, the rest behind "+N", as /u/ holds them (web/person.js).
  fitAwards($("awards-shown").querySelector(".awards"));
  const banner = $("banner-shown");
  const pictured = body.banner && ID.test(String(body.banner)) ? String(body.banner) : "";
  banner.replaceChildren();
  if (pictured) {
    const img = make("img");
    // As /u/ draws it (api/people.js): cut out, on the theme's ground.
    img.src = `/m/${pictured}.cutout.png`;
    img.alt = "";
    img.width = 1200;
    img.height = 630;
    img.decoding = "async";
    banner.append(img);
  }
  banner.hidden = !pictured;
  $("me").classList.toggle("bannered", Boolean(pictured));
  $("me").classList.toggle("designer", Boolean(designer));
  const pins = (Array.isArray(body.pins) ? body.pins : []).filter((one) => ID.test(String(one.id)));
  $("pins").replaceChildren(...pins.map((card) => modelCard(card, { earned: Boolean(designer) })));
  $("pinned").hidden = pins.length === 0;
  $("view").href = `${langAt()}/u/${handle}`;
  $("edit").disabled = young;
  // The tabs' counts, once there is one.
  const counts = { models: Number(body.models_count) || 0,
    builds: (Array.isArray(body.built) ? body.built.length : 0) + (designer ? (body.designer.photos || []).length : 0),
    likes: Number(body.liked_count) || 0 };
  for (const [tab, n] of Object.entries(counts)) {
    const said = document.querySelector(`#tabs [data-tab="${tab}"] .n`);
    said.textContent = number(n);
    said.hidden = !n;
  }
}

/// Your page as everybody sees it, asked again: after a save, and once at
/// the start. Test models are asked for too: they are only ever your own.
async function readShown() {
  const handle = handleOf();
  // Under 13 your page is shown to nobody, so there is none to ask for.
  if (!handle || young) {
    shown = null;
    return;
  }
  // What you earned, said in the page's language.
  const lang = globalThis.brickworksLang?.code || "en";
  const answer = await call(`/api/people?op=profile&handle=${encodeURIComponent(handle)}&tests=1${lang === "en" ? "" : `&lang=${lang}`}`)
    .catch(() => null);
  // None for an account the site's owner took out of the gallery, or under
  // 13: the head is drawn from what you saved.
  shown = answer && answer.status === 200 ? answer.body : null;
}

// ---------------------------------------------------------------------------
// Your models: what your account keeps from the studio (api/models.js GET:
// each one's name, version, parts and when it was saved, newest first; for
// an account that keeps none here, or the checks' shared one, {models: [],
// off}). Read with your own sign-in and drawn here, so no page the CDN
// keeps carries them (the answer is private, no-store).

/// How many the row shows: the newest, as many as a laptop's two rows of
/// the scroller hold (24 to a profile's page), the rest in the studio.
const YOURS_SHOWN = 24;

/// The studio on the model your account keeps as [name], as the studio
/// opens a saved model by its file (Main._open, ?model=; CloudModels'
/// file for a name is ModelStore.SAVE_DIR + name + ".ldr").
const yoursAt = (name) => appAt(`model=${encodeURIComponent(`user://models/${name}.ldr`)}`);

/// One model your account keeps, as a gallery card is drawn: its name, the
/// link over the whole card, and its parts; its frame the build mark.
function yoursCard(one) {
  const name = String(one.name);
  const card = make("article", "model");
  card.dataset.yours = name;
  const frame = make("div", "frame none");
  frame.innerHTML = iconHtml("build");
  const open = make("a", "open", make("b", "", name));
  open.href = yoursAt(name);
  open.querySelector("b").title = name;
  open.setAttribute("aria-label", say("Open {name} in the studio", { name }));
  const parts = Number(one.parts) > 0 ? make("span", "parts", counted(one.parts, "part")) : null;
  card.append(frame, make("div", "words", open, make("span", "by", parts)));
  return card;
}

/// The row, from what GET /api/models answered ([answer], or null): shown
/// only with a model in it, never under 13.
function drawYours(answer) {
  const list = answer && answer.status === 200 && Array.isArray(answer.body?.models) ? answer.body.models : [];
  const shown = young ? [] : list.filter((one) => one && typeof one.name === "string" && one.name).slice(0, YOURS_SHOWN);
  $("yours-list").replaceChildren(...shown.map(yoursCard));
  $("yours").hidden = !shown.length;
  document.documentElement.dataset.yours = String(shown.length);
}

// ---------------------------------------------------------------------------
// The tabs.

async function drawModels() {
  const grid = $("my-models");
  grid.replaceChildren();
  const body = shown;
  const earned = Boolean(body && body.designer && Number(body.designer.models) > 0);
  models = { queue: (body && Array.isArray(body.models) ? body.models : []).filter((one) => ID.test(String(one.id))),
    page: 1, more: Boolean(body && body.more), earned };
  await showModels({ first: true });
  $("no-models").hidden = grid.children.length > 0;
}

/// The next few of your models; the next page of them asked for when the
/// ones read are all shown.
async function showModels({ focus = false, first = false } = {}) {
  const grid = $("my-models");
  if (!models.queue.length && models.more) {
    const handle = handleOf();
    const answer = await call(`/api/people?op=profile&handle=${encodeURIComponent(handle)}&tests=1&page=${models.page + 1}`)
      .catch(() => null);
    if (!answer || answer.status !== 200) {
      toast(say("That did not load just now. Try again in a minute."));
      return;
    }
    models.page += 1;
    models.more = Boolean(answer.body.more);
    models.queue = (answer.body.models || []).filter((one) => ID.test(String(one.id)));
  }
  const next = models.queue.splice(0, step(first)).map((model) => modelCard(model, { earned: models.earned, sizes: GRID_SIZES }));
  grid.append(...next);
  $("models-paging").hidden = !(models.queue.length || models.more);
  // A keyboard is taken to the first new card, not left at the end.
  if (focus) next[0]?.querySelector("a.open")?.focus({ preventScroll: true });
}

/// A photo of a real build, as a person's page shows one.
function buildFigure(photo, { by = false } = {}) {
  const img = make("img");
  img.alt = say("A build of {name}", { name: String(photo.model_name || say("a model")) });
  img.width = Number(photo.width) || 1;
  img.height = Number(photo.height) || 1;
  img.loading = "lazy";
  img.decoding = "async";
  setPhoto(img, photo, "columns");
  const open = make("a", "", img);
  open.href = `${langAt()}/m/${photo.model}#photo-${photo.id}`;
  const model = make("a", "", String(photo.model_name || say("The model")));
  model.href = `${langAt()}/m/${photo.model}`;
  const caption = make("figcaption", "", photo.words ? make("q", "", String(photo.words)) : null, model);
  if (by) {
    const who = photo.by && HANDLE.test(String(photo.by.handle)) ? make("a", "", String(photo.by.name)) : null;
    if (who) who.href = `${langAt()}/u/${photo.by.handle}`;
    sayInto(caption, say(", built by {who}"), { who: who || say("a builder") });
  }
  const figure = make("figure", "build", open, caption);
  figure.id = `photo-${photo.id}`;
  return figure;
}

function drawBuilds() {
  const body = shown || {};
  const usable = (list) => (Array.isArray(list) ? list : []).filter((one) => ID.test(String(one.id)) && ID.test(String(one.model)));
  const built = usable(body.built);
  const designer = body.designer && Number(body.designer.models) > 0 ? body.designer : null;
  const theirs = designer ? usable(designer.photos) : [];
  $("builds-strip").replaceChildren(...built.map((one) => buildFigure(one)));
  $("builds-made").hidden = built.length === 0;
  $("builds-of-strip").replaceChildren(...theirs.map((one) => buildFigure(one, { by: true })));
  $("builds-of").hidden = theirs.length === 0;
  if (theirs.length) {
    const people = Number(designer.builders) || 0;
    $("builds-of-said").textContent = say(people === 1 ? "One person posted photos of their real builds of your models."
      : "{n} people posted photos of their real builds of your models.", { n: number(people) });
  }
  $("builds-said").hidden = built.length + theirs.length > 0;
  sharpPhotos($("builds-strip"));
  sharpPhotos($("builds-of-strip"));
}

/// The models you liked, as your profile shows them: a page at a time.
async function drawLikes() {
  $("my-likes").replaceChildren();
  liked = { page: 0, more: true };
  await moreLikes();
  $("no-likes").hidden = $("my-likes").children.length > 0;
}

async function moreLikes({ focus = false } = {}) {
  const handle = handleOf();
  const answer = await call(`/api/people?op=likes&handle=${encodeURIComponent(handle)}&tests=1&page=${liked.page + 1}`)
    .catch(() => null);
  if (!answer || answer.status !== 200) {
    if (liked.page > 0) toast(say("That did not load just now. Try again in a minute."));
    liked.more = false;
    $("likes-paging").hidden = true;
    return;
  }
  liked.page += 1;
  liked.more = Boolean(answer.body.more);
  const next = (answer.body.models || []).filter((one) => ID.test(String(one.id))).map((model) => modelCard(model, { sizes: GRID_SIZES }));
  $("my-likes").append(...next);
  $("likes-paging").hidden = !liked.more;
  if (focus) next[0]?.querySelector("a.open")?.focus({ preventScroll: true });
}

async function favourites() {
  const answer = await call("/api/people?op=favourites&page=1");
  const grid = $("favourites");
  grid.replaceChildren();
  const models = (answer.status === 200 ? answer.body.models : []).filter((m) => ID.test(String(m.id)));
  for (const model of models) {
    grid.append(kept(model, { label: say("Let it go"), run: async (button, box) => {
      button.disabled = true;
      const gone = await call(`/api/people?op=favourite&id=${model.id}`, { method: "POST", body: { on: false } });
      if (gone.status === 200) box.remove();
      else button.disabled = false;
      $("no-favourites").hidden = grid.children.length > 0;
    } }));
  }
  $("no-favourites").hidden = models.length > 0;
}

function listRow(list) {
  const row = document.createElement("div");
  row.className = "list-mine";
  row.dataset.id = list.id;
  const top = document.createElement("div");
  top.className = "list-top";
  const name = document.createElement("input");
  name.value = String(list.name);
  name.maxLength = 80;
  name.setAttribute("aria-label", say("The list's name"));
  const open = document.createElement("label");
  open.className = "tick";
  const box = document.createElement("input");
  box.type = "checkbox";
  box.checked = Boolean(list.public);
  open.append(box, document.createTextNode(` ${say("Public")}`));
  if (young) box.disabled = true;
  const save = document.createElement("button");
  save.type = "button";
  save.className = "cta ghost";
  save.textContent = say("Save");
  const drop = document.createElement("button");
  drop.type = "button";
  drop.className = "cta ghost";
  drop.textContent = say("Delete");
  const page = document.createElement("a");
  page.href = `${langAt()}/c/${list.id}`;
  page.textContent = say("Its page");
  page.hidden = !list.public;
  const many = document.createElement("small");
  many.textContent = counted(list.count, "model");
  top.append(name, open, save, drop, page, many);
  const shownIn = document.createElement("details");
  const summary = document.createElement("summary");
  summary.className = "cta ghost small";
  summary.textContent = say("What is in it");
  const grid = document.createElement("div");
  grid.className = "models compact";
  shownIn.append(summary, grid);
  shownIn.addEventListener("toggle", async () => {
    if (!shownIn.open || grid.dataset.loaded) return;
    grid.dataset.loaded = "1";
    const answer = await call(`/api/people?op=collection&id=${list.id}&page=1`);
    for (const model of (answer.body.models || []).filter((m) => ID.test(String(m.id)))) {
      grid.append(kept(model, { label: say("Take it out"), run: async (button, card) => {
        button.disabled = true;
        const out = await call("/api/people?op=collect", { method: "POST",
          body: { collection: list.id, model: model.id, on: false } });
        if (out.status === 200) card.remove();
        else button.disabled = false;
      } }));
    }
  });
  save.addEventListener("click", async () => {
    save.disabled = true;
    const answer = await call("/api/people?op=collection", { method: "POST",
      body: { id: list.id, name: name.value, public: box.checked } });
    save.disabled = false;
    $("lists-said").textContent = answer.status === 200 ? say("Saved \"{name}\".", { name: answer.body.name })
      : told(answer.body.error, say("That did not work just now."));
    if (answer.status === 200) page.hidden = !answer.body.public;
  });
  drop.addEventListener("click", async () => {
    if (!(await ask({ title: say("Delete the list \"{name}\"?", { name: name.value }),
      body: say("The models in it are not touched."), yes: say("Delete"), danger: true }))) return;
    const answer = await call(`/api/people?op=uncollection&id=${list.id}`, { method: "POST", body: {} });
    if (answer.status === 200) row.remove();
    else $("lists-said").textContent = told(answer.body.error, say("That did not work just now."));
  });
  row.append(top, shownIn);
  return row;
}

/// Whom you follow, for you alone. Where the server cannot list them yet
/// (ready: false), how many, from your page's counts.
async function following() {
  await followsSent();
  const answer = await call("/api/people?op=following").catch(() => null);
  const list = $("following");
  list.replaceChildren();
  const people = answer && answer.status === 200 ? (answer.body.following || []) : null;
  if (!people) {
    $("following-said").textContent = told(answer?.body?.error, say("Whom you follow could not be read just now."));
    return;
  }
  const nobody = say("Nobody yet. Press Follow on a designer’s page, or beside their name on a model’s, and what they share comes into your feed.");
  if (answer.body.ready === false) {
    const many = shown ? Number(shown.following) || 0 : null;
    $("following-said").textContent = many
      ? say("You follow {designers}: what they share comes into your feed.", { designers: counted(many, "designer") })
      : many === 0 ? nobody : say("What the designers you follow share comes into your feed.");
    return;
  }
  for (const one of people.filter((p) => HANDLE.test(String(p.handle)))) {
    const to = make("a", "pill", String(one.name || one.handle), make("small", "", `@${one.handle}`));
    to.href = `${langAt()}/u/${one.handle}`;
    to.insertAdjacentHTML("afterbegin", avatarHtml({ handle: one.handle, name: one.name, picture: one.picture }, { size: "small" }));
    list.append(make("li", "", to));
  }
  $("following-said").textContent = people.length
    ? say("{designers}: what they share comes into your feed.", { designers: counted(people.length, "designer") }) : nobody;
}

async function drawSaved() {
  const lists = $("lists");
  lists.replaceChildren();
  for (const list of mine.collections || []) if (ID.test(String(list.id))) lists.append(listRow(list));
  await Promise.all([favourites(), following()].map((one) => one.catch(() => null)));
}

/// Your collection (collect1, 2026-12-09; was Your sets): the sets and
/// minifigures you have and want, the app's My collection itself, what it
/// adds up to, I have / I want and a search, and the view by theme that Your
/// lists' I have and I want draw too (web/collection-view.js), and what in
/// the gallery it builds, every part yours. Your profile shows it to others
/// when you switch Show it on.
const collection = { view: new URLSearchParams(location.search).get("view") === "want" ? "want" : "have", shown: null };

/// What it adds up to, and the choice to show it, from the view's answer.
function drawTotals(data) {
  const counts = $("owned-counts");
  const totals = data ? data.totals : null;
  const stat = (n, one, many) => make("li", "", make("b", "", number(n)), " ", make("span", "", counted(n, one, many).replace(/^[0-9,.\s ]+/, "")));
  if (totals) {
    counts.replaceChildren(stat(totals.sets, "set"), stat(totals.parts, "part"), stat(totals.figs, "minifigure"),
      stat(totals.themes, "theme"), stat(totals.wanted, "wanted", "wanted"));
  }
  counts.hidden = !totals;
  $("coll-shows").checked = Boolean(data && data.shows);
  $("coll-private").textContent = data && data.shows ? say("Others see your sets on your profile: switch Show it off to keep it to yourself.")
    : say("Only you see this tab.");
  $("coll-have-n").textContent = data ? number(data.have.sets.length + data.have.figs.length + data.have.others.length) : "";
  $("coll-want-n").textContent = data ? number(data.want.sets.length + data.want.figs.length) : "";
  for (const button of document.querySelectorAll("[data-coll]")) {
    button.setAttribute("aria-pressed", String(button.dataset.coll === collection.view));
  }
}

async function drawSets() {
  collection.shown ||= collectionView($("coll-themes"), { empty: $("coll-empty"), search: $("coll-q"), onData: drawTotals });
  const [, shelves] = await Promise.all([
    collection.shown.show(collection.view, { fresh: true }),
    call("/api/share?op=shelves&mine=1").catch(() => null),
  ]);
  const row = $("owned-models");
  const ready = shelves && shelves.status === 200 && shelves.body.ready
    ? (shelves.body.ready.models || []).filter((m) => m && ID.test(String(m.id))) : [];
  row.replaceChildren(...ready.map((model) => modelCard(model)));
  row.hidden = ready.length === 0;
  $("coll-builds-h").hidden = ready.length === 0;
  $("owned-more").hidden = !(collection.shown.data && collection.shown.data.totals.sets);
}

for (const button of document.querySelectorAll("[data-coll]")) {
  button.addEventListener("click", () => {
    collection.view = button.dataset.coll;
    drawTotals(collection.shown?.data || null);
    collection.shown?.show(collection.view);
  });
}
$("coll-shows").addEventListener("change", async (event) => {
  const box = event.target;
  const answer = await call("/api/people?op=owned_choice", { method: "POST", body: { shows: box.checked } }).catch(() => null);
  if (!answer || answer.status !== 200) {
    box.checked = !box.checked;
    toast(told(answer?.body?.error, say("That did not go through: try again in a moment.")));
    return;
  }
  if (collection.shown?.data) collection.shown.data.shows = box.checked;
  $("coll-private").textContent = box.checked ? say("Others see your sets on your profile: switch Show it off to keep it to yourself.")
    : say("Only you see this tab.");
  toast(box.checked ? say("Your sets are on your profile now.") : say("Your sets are yours alone now."));
});

/// Your achievements: a tile a track, in the tracks' order, each its level,
/// how far the next is, as a bar and in words, and the way to it.
function drawAchievements() {
  $("achievements").replaceChildren(...levels().map((one) => {
    const track = TRACKS[one.track];
    const n = Number(one.n) || 0;
    const level = Number(one.level) || 0;
    const next = Number(one.next) || 0;
    const award = document.createElement("template");
    award.innerHTML = iconHtml("award");
    const tile = make("li", "", make("h3", "", document.importNode(award.content, true), level ? levelName(one.track, one.reached) : say(track.name)),
      make("p", "level", level ? say("Level {level} of {of}", { level, of: Number(one.of) }) : say("Not reached yet")));
    tile.dataset.track = one.track;
    tile.dataset.level = String(level);
    const bar = make("div", "reach", make("span"));
    bar.setAttribute("aria-hidden", "true");
    bar.firstChild.style.width = `${next ? Math.min(100, Math.round((n / next) * 100)) : 100}%`;
    tile.append(bar, make("p", "", `${counted(n, ...track.what)}.`), make("p", "to-next", next
      ? say("{n} more to reach {level}.", { n: number(next - n), level: levelName(one.track, next) }) : say("Every level of it reached.")));
    if (next) {
      const how = make("p", "how");
      if (track.href) {
        const link = make("a", "", say(track.how));
        // The gallery and the challenge have a copy in each language; the docs not.
        link.href = track.href.startsWith("/docs/") ? track.href : `${langAt()}${track.href}`;
        how.append(link);
      } else how.append(say(track.how));
      tile.append(how);
    }
    return tile;
  }));
}

const DRAW = { models: drawModels, builds: drawBuilds, likes: drawLikes, saved: drawSaved, sets: drawSets,
  insights: () => showDesigns($("designs")), achievements: drawAchievements };

/// The tabs there are: Models and Builds only with a profile, Likes only
/// when it shows them, Achievements once your levels are there.
const tabsNow = () => TABS.filter((tab) => (handleOf() || !["models", "builds", "likes"].includes(tab))
  && (tab !== "likes" || likesShown()) && (tab !== "achievements" || levels().length > 0));

/// The tab a bare /profile opens: as /u/<handle> does, the first of Models
/// and Builds with something in it; else Saved.
function firstTab() {
  const counted = (tab) => Number(document.querySelector(`#tabs [data-tab="${tab}"] .n`)?.textContent.replace(/\D/g, "")) || 0;
  return handleOf() ? ["models", "builds"].find(counted) || "saved" : "saved";
}

/// Shows [tab], drawing it the first time, and says so in the address so a
/// reload or a link comes back to it. While a tab is drawn the first time,
/// a row of skeletons (#tab-loading) holds its place and it is shown whole
/// once drawn: drawn in view, its parts moved each other as they came.
async function choose(tab, { push = false } = {}) {
  const there = tabsNow();
  const first = firstTab();
  const chosen = there.includes(tab) ? tab : first;
  for (const link of document.querySelectorAll("#tabs [data-tab]")) {
    link.hidden = !there.includes(link.dataset.tab);
    if (link.dataset.tab === chosen) link.setAttribute("aria-current", "page");
    else link.removeAttribute("aria-current");
  }
  const fresh = !drawnTabs.has(chosen);
  for (const panel of document.querySelectorAll("#work [data-panel]")) panel.hidden = fresh || panel.dataset.panel !== chosen;
  const address = new URL(location.href);
  if (chosen === first) address.searchParams.delete("tab");
  else address.searchParams.set("tab", chosen);
  history[push ? "pushState" : "replaceState"](null, "", address.pathname + address.search + address.hash);
  if (fresh) {
    drawnTabs.add(chosen);
    $("tab-loading").hidden = false;
    await Promise.resolve(DRAW[chosen]()).catch(() => null);
    $("tab-loading").hidden = true;
    // Unless another tab was chosen meanwhile.
    const now = document.querySelector('#tabs [aria-current="page"]')?.dataset.tab;
    for (const panel of document.querySelectorAll("#work [data-panel]")) panel.hidden = panel.dataset.panel !== now;
  }
  return chosen;
}

for (const link of document.querySelectorAll("#tabs [data-tab]")) {
  link.addEventListener("click", (event) => {
    if (event.metaKey || event.ctrlKey || event.shiftKey || event.button) return;
    event.preventDefault();
    choose(link.dataset.tab, { push: true });
  });
}
addEventListener("popstate", () => {
  if (signedIn() && mine) choose(new URLSearchParams(location.search).get("tab") || "");
});
$("models-more").addEventListener("click", () => showModels({ focus: true }));
$("likes-more").addEventListener("click", () => moreLikes({ focus: true }));

// ---------------------------------------------------------------------------
// Making your profile, and Edit profile.

const form = $("profile-form");
const dialog = $("edit-dialog");
// What the dialog was filled with, so a save sends only what changed.
let filled = null;

/// The form as a start (a name and a handle, in the page) or as Edit
/// profile (everything your page shows, in its dialog).
function placeForm(start) {
  if (start) $("start").append(form);
  else dialog.append(form);
  for (const part of form.querySelectorAll("[data-more]")) part.hidden = start;
  $("showcase").hidden = start || !(mine.showcase && mine.showcase.ready) || young;
  $("save").textContent = start ? say("Make my profile") : say("Save");
  for (const field of form.querySelectorAll("input, textarea, select, button[type=submit]")) field.disabled = young;
}

function fillForm() {
  const person = mine.profile || {};
  $("name").value = person.name ? String(person.name) : "";
  $("handle").value = person.handle ? String(person.handle) : "";
  $("bio").value = person.bio ? String(person.bio) : "";
  $("handle-shown").textContent = $("handle").value || say("your-handle");
  drawPicture();
  const showcase = mine.showcase || {};
  const choices = (showcase.models || []).filter((one) => ID.test(String(one.id)));
  const fill = (select, chosen, pictured) => {
    select.replaceChildren(make("option", "", say("None")));
    select.firstChild.value = "";
    for (const one of choices) {
      if (pictured && !one.picture) continue;
      const option = make("option", "", String(one.name));
      option.value = one.id;
      select.append(option);
    }
    select.value = choices.some((one) => one.id === chosen) ? chosen : "";
  };
  fill($("banner"), showcase.banner, true);
  for (const [at, select] of [...form.querySelectorAll("select[data-pin]")].entries()) fill(select, showcase.pins?.[at], false);
  $("link-1").value = showcase.links?.[0] || "";
  $("link-2").value = showcase.links?.[1] || "";
  filled = showcaseFields();
  $("profile-said").textContent = "";
}

// ---------------------------------------------------------------------------
// Your own picture as your avatar (picture.js, api/_avatars.js).

/// The avatar in Edit profile, and what can be done with it.
function drawPicture() {
  const picture = pictureOf();
  $("avatar-edit").outerHTML = avatarHtml({ handle: $("handle").value, name: $("name").value || "?", picture },
    { size: "big", id: "avatar-edit" });
  const ready = Boolean(mine?.avatar?.ready) && !young;
  $("avatar-acts").hidden = !ready;
  $("avatar-remove").hidden = !picture;
  const made = Boolean(picture && mine?.avatar?.minifig);
  $("avatar-make").textContent = made ? say("Change your minifig") : say("Make a minifig");
  $("avatar-choose").textContent = picture && !made ? say("Choose another") : say("Choose a picture");
  $("avatar-remove").textContent = made ? say("Remove your minifig") : say("Remove the picture");
  $("avatar-said").textContent = made
    ? say("Your minifig, wherever your name is: your profile, your cards, your comments.")
    : picture ? say("Your picture, in a circle, wherever your name is: your profile, your cards, your comments.")
      : mine?.avatar?.removed ? say("Your picture was taken out by Brickworks, as against the guidelines: your avatar is "
        + "made from your handle again. You may choose another.")
        : ready ? say("Your avatar is a minifig made from your handle. Make your own minifig, or choose a picture of "
          + "your own: a JPEG, a PNG or a WebP, at most 8 MB, cropped to a circle.")
          : say("Your avatar is a minifig made from your handle.");
}

/// After the picture changed: your page, your header, Edit profile.
function pictureChanged(said) {
  mine.avatar = { ready: true, picture: said.picture || null, removed: false, minifig: said.minifig || null };
  if (shown) shown.picture = said.picture || undefined;
  drawPicture();
  if (handleOf()) drawHead();
  showFeedCount().catch(() => null);
}

// A minifig of your own (web/minifig-maker.js): kept as your picture, with
// what it was made of, so the maker opens on it again.
$("avatar-make").addEventListener("click", async () => {
  const note = $("avatar-note");
  note.textContent = "";
  const { makeMinifig } = await import("/minifig-maker.js");
  const { base64Of } = await import("/picture.js");
  const start = (pictureOf() && mine?.avatar?.minifig) || minifigOf(handleOf() || $("handle").value);
  // A hair of their own removed that the avatar wore: the avatar's figure
  // as the account has it now, so the maker opens on it next time.
  const made = await makeMinifig($("minifig-dialog"), start, { avatarChanged: (minifig) => {
    if (mine?.avatar) mine.avatar.minifig = minifig;
  } });
  if (!made) return;
  $("avatar-make").disabled = true;
  note.textContent = say("Saving your minifig…");
  const answer = await call("/api/people?op=avatar", { method: "POST",
    body: { picture: await base64Of(made.blob), type: "image/png", minifig: made.recipe } }).catch(() => null);
  $("avatar-make").disabled = false;
  if (!answer || answer.status !== 200) {
    note.textContent = told(answer?.body?.error, say("That did not work just now. Try again in a minute."));
    return;
  }
  note.textContent = "";
  pictureChanged({ ...answer.body, minifig: answer.body.minifig || made.recipe });
  toast(say("Your minifig is your avatar now"));
});
$("avatar-choose").addEventListener("click", () => $("avatar-file").click());
$("avatar-file").addEventListener("change", async () => {
  const file = $("avatar-file").files[0];
  $("avatar-file").value = "";
  if (!file) return;
  const note = $("avatar-note");
  note.textContent = "";
  const { base64Of, cropPicture } = await import("/picture.js");
  let made;
  try {
    made = await cropPicture(file, $("crop-dialog"));
  } catch (trouble) {
    note.textContent = String(trouble?.message || say("That picture would not do: try another."));
    return;
  }
  if (!made) return;
  $("avatar-choose").disabled = true;
  note.textContent = say("Saving your picture…");
  const answer = await call("/api/people?op=avatar", { method: "POST",
    body: { picture: await base64Of(made.blob), type: "image/jpeg" } }).catch(() => null);
  $("avatar-choose").disabled = false;
  if (!answer || answer.status !== 200) {
    note.textContent = told(answer?.body?.error, say("That did not work just now. Try again in a minute."));
    return;
  }
  note.textContent = "";
  pictureChanged(answer.body);
  toast(say("Your picture is your avatar now"));
});
$("avatar-remove").addEventListener("click", async () => {
  if (!(await ask({ title: say("Take your picture off?"), body: say("Your avatar is made from your handle again."),
    yes: say("Take it off"), danger: true }))) return;
  $("avatar-remove").disabled = true;
  const answer = await call("/api/people?op=avatar_remove", { method: "POST", body: {} }).catch(() => null);
  $("avatar-remove").disabled = false;
  if (!answer || answer.status !== 200) {
    $("avatar-note").textContent = told(answer?.body?.error, say("That did not work just now."));
    return;
  }
  pictureChanged(answer.body);
  toast(say("Your picture is off: your avatar is made from your handle"));
});

function showcaseFields() {
  return { links: [$("link-1").value, $("link-2").value].map((one) => one.trim()).filter(Boolean),
    banner: $("banner").value || null,
    pins: [...new Set([...form.querySelectorAll("select[data-pin]")].map((select) => select.value).filter(Boolean))] };
}

function openEdit() {
  if (!handleOf() || young) return;
  fillForm();
  placeForm(false);
  dialog.showModal();
  $("name").focus();
}

$("edit").addEventListener("click", openEdit);
$("cancel").addEventListener("click", () => dialog.close());
$("handle").addEventListener("input", () => {
  $("handle-shown").textContent = $("handle").value.trim().toLowerCase() || say("your-handle");
});
form.addEventListener("submit", async (event) => {
  event.preventDefault();
  const start = !handleOf();
  $("save").disabled = true;
  const said = (words) => {
    $("profile-said").textContent = words;
    $("save").disabled = false;
  };
  const answer = await call("/api/people?op=profile", { method: "POST", body: {
    handle: $("handle").value.trim().toLowerCase(), name: $("name").value, bio: start ? "" : $("bio").value } });
  if (answer.status !== 200) return said(told(answer.body.error, say("That did not work just now.")));
  // Links, the banner and pins: only what was changed, so a pin the list
  // here cannot offer (a model taken out of the gallery since) is kept.
  if (!start && mine.showcase && mine.showcase.ready && !young) {
    const now = showcaseFields();
    const changed = {};
    if (JSON.stringify(now.links) !== JSON.stringify(filled.links)) changed.links = now.links;
    if (now.banner !== filled.banner) changed.banner = now.banner;
    if (JSON.stringify(now.pins) !== JSON.stringify(filled.pins)) changed.pins = now.pins;
    if (Object.keys(changed).length) {
      const kept = await call("/api/people?op=showcase", { method: "POST", body: changed });
      if (kept.status !== 200) {
        await refresh();
        return said(say("Your name was saved; the rest was not: {why}", { why: told(kept.body.error, say("that did not work just now.")) }));
      }
    }
  }
  said(say("Saved."));
  await refresh();
  if (dialog.open) dialog.close();
  toast(start ? say("Your profile is made") : say("Saved. Your page shows it within a minute."));
});

/// Everything asked again and drawn: after a save, your page shows it at
/// once, with no reload.
async function refresh() {
  const answer = await call("/api/people?op=me");
  if (answer.status === 200) mine = answer.body;
  await readShown();
  draw();
  for (const tab of ["models", "builds", "likes", "achievements"]) drawnTabs.delete(tab);
  await choose(new URLSearchParams(location.search).get("tab") || "");
}

/// Your first public act, the card after Make my profile (profile.html
/// #first-act; uxaudit16 #8): shown while you have a profile and nothing in
/// the gallery, never under 13. Its line says the founding number still
/// open while you have none (op=me's founder: supabase/founders.sql), else
/// what the gallery gives a model.
function drawFirstAct() {
  const card = $("first-act");
  const listed = Number(shown?.designer?.models) > 0 || (Array.isArray(shown?.models) && shown.models.length > 0);
  card.hidden = !handleOf() || young || !shown || listed;
  const next = Number(mine?.founder?.next) || 0;
  if (!card.hidden && !mine?.founder?.no && Number.isInteger(next) && next >= 1) {
    $("first-act-said").textContent = say("Founding builder no. {n} is still open: the first 100 builders to make something public carry the mark on their page for good.",
      { n: number(next) });
  }
  document.documentElement.dataset.firstAct = card.hidden ? "none" : next >= 1 && !mine?.founder?.no ? `founder-${next}` : "shown";
}

/// The page for what is known: the start or your profile's head.
function draw() {
  const handle = handleOf();
  $("start").hidden = Boolean(handle);
  $("me").hidden = !handle;
  if (handle) {
    drawHead();
    if (!dialog.open) placeForm(false);
  } else {
    fillForm();
    placeForm(true);
  }
  drawFirstAct();
}

// Your awards fitted again as the window turns, as /u/ fits them (web/person.js).
let refit = 0;
addEventListener("resize", () => {
  cancelAnimationFrame(refit);
  refit = requestAnimationFrame(() => fitAwards($("awards-shown").querySelector(".awards")));
});

// Sent here by the app's sign-in screen to sign in with orangecheck
// (src/ui/sign_in_form.gd), as /profile?then=/app…: the app's page keeps
// the isolation its threads need, which orangecheck's window cannot answer,
// so the person signs in here and is taken back, signed in there too. Only
// ever back to the app: never an address the link itself names elsewhere.
//
// Or back from Google or GitHub (signin3, ?with=google or github: api/_ways.js
// sends every sign-in with them here): the session the server left this
// browser taken (takeWay) with the verifier of take, its challenge, the age
// question if it is to be asked, and on to the page they were on: then, any
// page of this site, never another's. GitHub come to an account it has not
// signed in to (failed=confirm): signed in with a code first, then GitHub's
// id kept for the account (bindWay), then on.
const via = new URLSearchParams(location.search).get("with") || "";
const byWay = via === "google" || via === "github";
const back = (() => {
  const then = new URLSearchParams(location.search).get("then") || "";
  if (byWay) return /^\/(?![/\\])[^\s\\]{0,600}$/.test(then) && !/^\/profile(\?|$)/.test(then) ? then : "";
  return /^\/app(\?[^#\s]*)?$/.test(then) ? then : "";
})();
// Refused there or on the way back: why, in words, for the sign-in to say.
const wayRefused = byWay ? new URLSearchParams(location.search).get("failed") || "" : "";
const wayChallenge = byWay ? new URLSearchParams(location.search).get("take") || "" : "";
let wayTaken = false;
let wayBinding = wayRefused === "confirm";

// Come from the app's Sign in with orangecheck (src/ui/sign_in_form.gd):
// its button first, and words for the one more press its window needs.
const forOrangecheck = via === "orangecheck";

// Come to sign in: the header's Sign in where its script did not run, or
// opened in a new tab (/profile?sign-in), or the app (then=, with=). Asked
// once: the address loses ?sign-in as the dialog opens, so a sign-out here
// later, or a reload, does not open it again.
let askedHere = (() => {
  const asked = new URLSearchParams(location.search);
  return asked.has("sign-in") || asked.has("then") || asked.has("with");
})();

// Signed in, the skeleton (profile.html #loading) holds the page's place
// while your profile, your page as others see it and the first tab are
// asked, and the page is drawn whole once they have come: each part drawn
// as it came moved the rest (site273, /profile at 390 px 0.99). Then the
// age question, if this account is to be asked it, over the page.
//
// Signed out, the sign-in opens at once when the visit came for it
// (askedHere: signinux, 2026-11-13, so nobody presses Sign in twice); a
// visit that did not (a bookmark, a sign-out from the account menu here, a
// sign-in that ran out) is the page with its own Sign in, never a dialog
// nobody asked for (sifix, 2026-11-15). Not now leaves the page's own Sign
// in, with the focus. [ask] false: not opened again (the account just
// deleted for an answer under 13).
async function load({ ask = true } = {}) {
  // Back from Google or GitHub: signed in here at once, asked the age
  // question, then on to where they were; refused, the sign-in says why.
  let wayWords = "";
  if (byWay && !wayTaken) {
    wayTaken = true;
    const took = wayRefused ? { error: wayFailed(wayRefused, via) } : await takeWay(wayChallenge);
    if (took.error) {
      wayWords = took.error;
    } else {
      const asked = await askAgeIfAsked({ pending: true }).catch(() => null);
      if (asked?.refused) {
        showFeedCount().catch(() => null);
        return load({ ask: false });
      }
      if (!back) {
        // Signed in on /profile itself: the address without what brought it here.
        history.replaceState(null, "", location.pathname);
      }
    }
  }
  // Signed in with a code just now: GitHub's id kept, then on. Signed in
  // before that, the code is asked for first (the server wants one emailed
  // in the last five minutes).
  // Not now: on, without it. Refused: said here, on this page.
  let wayStay = false;
  if (wayBinding && signedIn()) {
    const bound = await bindWay();
    // Signed in with the code, brickworks:signed-in-done (below) binds it.
    if (bound.fresh === false && (await askToSignIn(wayFailed("confirm", via), { then: back }))) return;
    wayBinding = false;
    if (bound.error) {
      toast(bound.error);
      wayStay = true;
      history.replaceState(null, "", location.pathname);
    }
  }
  if (back && signedIn() && !wayStay) {
    location.replace(back);
    return;
  }
  if (!signedIn()) {
    $("loading").hidden = true;
    $("signed-out").hidden = false;
    $("signed-in").hidden = true;
    document.documentElement.dataset.profile = "signed-out";
    if (!ask || !askedHere) return;
    askedHere = false;
    if (new URLSearchParams(location.search).has("sign-in")) {
      const address = new URL(location.href);
      address.searchParams.delete("sign-in");
      history.replaceState(history.state, "", address.pathname + address.search + address.hash);
    }
    const why = wayWords || (!back ? undefined : forOrangecheck
      ? "Sign in with orangecheck: its button opens its window, then you go back to the app, signed in."
      : byWay ? undefined : "Sign in with your email or with orangecheck, and you go back to the app signed in.");
    // Signed in, brickworks:signed-in-done (below) draws the page, or goes back.
    if (!(await askToSignIn(why, { prefer: forOrangecheck ? "orangecheck" : "", then: back }))) $("sign-in").focus();
    return;
  }
  // The skeleton at once, never the signed-out page under a dialog just
  // closed while the page is asked.
  $("signed-out").hidden = true;
  if ($("signed-in").hidden) $("loading").hidden = false;
  const ageNow = age().catch(() => null);
  const yoursNow = call("/api/models").catch(() => null);
  const [answer] = await Promise.all([call("/api/people?op=me"), drawn()]);
  if (answer.status === 401) {
    signOut();
    return load();
  }
  mine = answer.body;
  // Under 13, no public profile or public list here (the server refuses
  // them too).
  const known = await ageNow;
  young = Boolean(known && known.over_13 === false);
  $("young").hidden = !young;
  document.documentElement.dataset.young = young ? "yes" : "no";
  await readShown();
  draw();
  // Drawn with the rest, so it never moves the page as it comes.
  drawYours(await yoursNow);
  drawnTabs.clear();
  await choose(new URLSearchParams(location.search).get("tab") || "");
  $("loading").hidden = true;
  $("signed-out").hidden = true;
  $("signed-in").hidden = false;
  // The age question, if this account has not answered it; answered under
  // 13, the account is gone, and the page drawn again for nobody.
  if (known && known.ask) {
    const answered = await askAgeIfAsked().catch(() => null);
    if (answered && answered.refused) {
      showFeedCount().catch(() => null);
      return load({ ask: false });
    }
  }
  // From Settings' Edit profile.
  if (new URLSearchParams(location.search).get("edit") === "1") {
    const address = new URL(location.href);
    address.searchParams.delete("edit");
    history.replaceState(null, "", address.pathname + address.search);
    openEdit();
  }
  document.documentElement.dataset.profile = "ready";
}

// Share your page: the sheet every page's Share opens (web/share-sheet.js),
// made for your /u/ page as it is now, its banner the picture a post pins.
for (const button of document.querySelectorAll("[data-share-page]")) button.addEventListener("click", () => {
  const banner = $("banner-shown").querySelector("img")?.getAttribute("src")?.match(/^\/m\/([A-Za-z0-9]{10})\./)?.[1];
  const name = mine?.profile?.name || handleOf();
  openShare(sheetFor({ url: `${location.origin}${langAt()}/u/${handleOf()}`, name, text: say("{name} on Brickworks", { name }),
    about: say("Its link opens your page, as everybody sees it: your models, your builds and your lists."),
    image: banner ? `${location.origin}/m/${banner}.png` : "" }));
});
$("sign-in").addEventListener("click", () => askToSignIn());
// Signed in by any dialog on this page (its own Sign in, the header's, the
// one it opened itself): drawn for them, or back to the app.
addEventListener("brickworks:signed-in-done", () => load());
$("new-list").addEventListener("submit", async (event) => {
  event.preventDefault();
  const name = $("new-name").value.trim();
  if (!name) return;
  const answer = await call("/api/people?op=collection", { method: "POST", body: { name, public: false } });
  if (answer.status !== 200) {
    $("lists-said").textContent = told(answer.body.error, say("That did not work just now."));
    return;
  }
  $("new-name").value = "";
  $("lists").prepend(listRow({ id: answer.body.id, name: answer.body.name, public: false, count: 0 }));
});

load();
