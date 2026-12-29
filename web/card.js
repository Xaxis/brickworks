// A shared model's card, the one every page draws (site.css .model): the
// gallery, the landing page's strip, a profile, a collection, a model's
// remixes, your account. Its picture with its marks over a corner (Tested,
// and 3D for a set LDraw has modelled: one row of them, and Tested not
// when nearly every card shown carries it) and, in the gallery, its like
// button over the other; its name; who made it with their avatar and a
// link to their profile, its size and its numbers once there are any
// (likes, builds finished, comments, each an icon and a count), all on one
// line; then what it has
// (how much of it your collection holds, what it won, what moves in it).
// It ended in a row holding only an empty heart, a fifth of its height
// (site273).
//
// One renderer for the server and the browser: cardHtml is a pure string
// function, so api/people.js and api/share.js put it in the pages they
// make and modelCard parses the same string here. There were three that
// differed (docs/SOCIAL.md, section 1); tools/web/card_check.mjs proves a
// server-made card and a browser-made one are the same markup. A
// deployment copies this file alone beside its functions (tools/deploy.sh),
// so it imports nothing: the kit's avatar and icons are made here, and
// web/kit.js passes them on.
//
// The card is an article, not a link: its name is the link to the model's
// page, stretched over the whole card (site.css), so the designer's name
// and the like button inside it can be links and buttons of their own.
//
// A mark is said when it tells a card apart. When 90% or more of the
// cards on a page carry one (every model in the gallery was Tested,
// site273), <body data-quiet> names it and site.css leaves it off: the
// server's pages say so as they are made (quietMarks), and in a browser it
// is said again, before the page is drawn, whenever cards made by
// modelCard come onto it. How a model was made is no mark of its card's
// (the owner, 2026-11-02: the gallery leans on the models, not on AI): its
// own page says it (api/share.js, madeOf).
//
// Names and credits were typed by strangers, so every word is escaped;
// the link is built from the model's id alone, and the caller passes only
// an id that is one.

/// Text as HTML text or an attribute's value.
export const escapeHtml = (text) => String(text).replace(/[&<>"']/g, (c) => ({
  "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
})[c]);

/// [words] in the page's language (web/theme.js brickworksLang: a page's
/// copy in German, French or Spanish carries its words, tools/site_lang.py),
/// each {name} in them filled from [values]. As written on a server's page.
export function say(words, values = {}) {
  const said = globalThis.brickworksLang ? globalThis.brickworksLang.say(words) : words;
  return said.replace(/\{(\w+)\}/g, (all, name) => (name in values ? String(values[name]) : all));
}

/// A theme of the catalogue as the app's Library draws it, LEGO® and
/// LEGOLAND® marked (tools/library_build.py with_marks), in the page's
/// language: its words by its entry (locale/<code>.po, context "theme"), a
/// product line's or a licence's name as it is. The entry is the theme's
/// own, not a word's: Space the theme stays Space where Space the kind of
/// model is Weltraum.
export function themeSaid(name) {
  return sayIn("theme", String(name).replace(/\bLEGO\b(?!®| Group)/g, "LEGO®").replace(/\bLegoland\b|\bLEGOLAND\b(?!®)/g, "LEGOLAND®"));
}

/// [words] as the page's language says them in one place of their own
/// (gettext's context: "mark\u0004LDraw library"), where that place wants
/// them worded its own way: a card's mark short ("LDraw-Set") where the
/// crumb names the library ("LDraw-Bibliothek"). English as written.
export function sayIn(context, words) {
  const key = `${context}\u0004${words}`;
  const said = globalThis.brickworksLang ? globalThis.brickworksLang.say(key) : key;
  return said === key ? words : said;
}

/// [n] as the page's language writes a number: 1,234, 1.234 or 1 234.
export const number = (n) => Number(n).toLocaleString(globalThis.brickworksLang?.locale || "en-US");

/// What a designer shares with the person ([alike], api/_alike.js alikeOf),
/// in a line under their name, as HTML: "Castles and fantasy, Space ·
/// knights · many of the same parts". The themes in the page's language,
/// three at most and how many more ("+2"); the tags as their builders wrote
/// them, in whatever language that is (lang=""), never translated. The line
/// wraps where it has no room (site.css .person-row .names small): it was
/// cut mid-word at 1280 in French (sitelang11).
export const ALIKE_THEMES = 3;
export function alikeHtml({ themes = [], tags = [], parts = false } = {}) {
  const said = [
    themes.length ? { text: themes.slice(0, ALIKE_THEMES).map((theme) => say(String(theme))).join(", ")
      + (themes.length > ALIKE_THEMES ? ` +${themes.length - ALIKE_THEMES}` : "") } : null,
    tags.length ? { text: tags.join(", "), theirs: true } : null,
    parts ? { text: say("many of the same parts") } : null,
  ].filter(Boolean);
  return said.map(({ text, theirs }, at) => {
    const shown = escapeHtml(at ? text : text[0].toUpperCase() + text.slice(1));
    return theirs ? `<span lang="">${shown}</span>` : shown;
  }).join(" · ");
}

/// "1 part", "1,234 parts".
export function counted(n, one, many) {
  const value = Number(n) || 0;
  return `${number(value)} ${say(value === 1 ? one : many || `${one}s`)}`;
}

/// What the server answered in words ([words]: an error, why something may
/// not be done), in the page's language: each sentence an answer gives has
/// its entry (tools/site_lang.py TOLD); [otherwise] when it said none.
export const told = (words, otherwise = "") => (words ? say(String(words)) : otherwise);

/// The rules a challenge has, in words: "At most 200 parts", ... [rules] as
/// challenges.sql keeps them: {most_parts, set_number, set_name, tested}.
export function rulesSaid(rules) {
  const said = [];
  if (rules?.most_parts) said.push(say("At most {parts}", { parts: counted(rules.most_parts, "part") }));
  if (rules?.set_number) {
    said.push(say(rules.set_name ? "Only parts of set {set}, {name}: no more of each, in its colour, than the set has"
      : "Only parts of set {set}: no more of each, in its colour, than the set has", { set: rules.set_number, name: rules.set_name }));
  }
  if (rules?.tested) said.push(say("Marked Tested: it stands at every step, and every part is made in its colour"));
  return said;
}

/// The rules [check] (challenge_check) says a model breaks, each in words:
/// [{rule, said}]. A part short of a set's is named by its number and its
/// colour's name ([check].set.short's colour_name, which the server puts in).
export function brokenSaid(check) {
  const broken = [];
  const whole = (value) => Number(value) || 0;
  if (check?.parts && !check.parts.ok) {
    broken.push({ rule: "parts", said: say("It has {parts}: this challenge allows at most {most}.",
      { parts: counted(check.parts.has, "part"), most: number(whole(check.parts.most)) }) });
  }
  if (check?.set && !check.set.ok) {
    const set = check.set.name ? say("set {set} ({name})", { set: check.set.number, name: check.set.name })
      : say("set {set}", { set: check.set.number });
    if (!check.set.counted) {
      broken.push({ rule: "set", said: say("Its parts have not been counted yet, so they cannot be held to {set}: "
        + "share it again from the app, then enter it.", { set }) });
    } else {
      const lots = (check.set.short || []).slice(0, 5).map((one) => say("{part} in {colour} (it needs {need}, the set has {have})",
        { part: one.part, colour: one.colour_name || say("colour {code}", { code: one.colour }), need: number(whole(one.need)),
          have: number(whole(one.have)) }));
      const more = whole(check.set.short_lots) - lots.length;
      broken.push({ rule: "set", said: say(whole(check.set.short_lots) === 1 ? "{n} of its parts is not in {set}, or not as many: {lots}."
        : "{n} of its parts are not in {set}, or not as many: {lots}.", { n: number(whole(check.set.short_lots)), set,
        lots: lots.join("; ") + (more > 0 ? `; ${say("and {n} more", { n: more })}` : "") }) });
    }
  }
  if (check?.tested && !check.tested.ok) {
    broken.push({ rule: "tested", said: say("Its newest version is not marked Tested: the app tests a model as it is "
      + "shared (it stands at every step, every part made in its colour).") });
  }
  return broken;
}

/// Which of the eight avatar tiles a handle has (1-8): the same every time
/// and on every page, spread evenly (FNV-1a of the handle).
export function avatarTone(handle) {
  let hash = 0x811c9dc5;
  for (const c of String(handle || "").toLowerCase()) {
    hash ^= c.codePointAt(0);
    hash = Math.imul(hash, 0x01000193) >>> 0;
  }
  return (hash % 8) + 1;
}

// Where a person's own picture is (api/_faces.js pictureAt): this site's,
// never an address from anywhere else.
const PICTURE = /^\/api\/people\?op=avatar&id=[A-Za-z0-9]{10}$/;

// A minifigure for an avatar (avatarkit, 2026-11-23; the owner: "a brickworks
// avatar generator that is obviously lego minifig themed"). Built of real
// parts of the LDraw library (CC BY), each drawn once by the site's own 3D
// (tools/web/minifig_layers.mjs) from the same camera into a layer of its
// own, its hidden parts cut away by the parts in front of it: the legs, the
// torso in its colour with its arms and yellow hands, its print, the head
// with its face, the hair or hat. A browser lays them over each other as the
// avatar's backgrounds (no script, no request of the API, every layer a file
// the CDN keeps for good), on one of the eight avatar colours. Each choice is
// named by its part's LDraw number and colours by their LDraw codes, so a
// layer's file says what it is, and a choice appended to a list never moves
// another's.
//
// A person makes their own in Edit profile (web/minifig-maker.js), kept as
// their picture with its recipe (api/_avatars.js); everybody else is shown
// one made from their handle (minifigOf), the same everywhere and every time.
// The site's parts, credited as every part is; never our own mark or mascot
// (docs/TRADEMARKS.md, Decision 3).
/// Brickworks' own account (api/_prompts.js talk_house): shown as the mark.
export const HOUSE_HANDLE = "brickworks";

export const MINIFIG = {
  // Faces, on the classic yellow head (3626c).
  faces: ["3626cp01", "3626cp7g", "3626cp8c", "3626cp71", "3626cp87", "3626cp88", "3626cp84", "3626cp8b", "3626cp7c",
    "3626cp73"],
  // Hair in a hair colour, or a hat in its own colour; "" for none.
  hair: ["3901", "40251", "6093a", "62711", "53981", "21778", "23186", "36806", "41334", "3833", "61506", "3878", "3624",
    "2514", ""],
  hats: { 41334: 4, 3833: 14, 61506: 70, 3878: 0, 3624: 0, 2514: 72 },
  hairColours: [0, 308, 70, 19, 484, 71],
  // A torso's print over its colour ("" for plain): the print's own colours,
  // the rest the torso's.
  prints: ["", "973p13", "973p18", "973p9c", "973p1a", "973pcf", "973p0b", "973pd7f"],
  // The torso's colours and the legs'.
  colours: [4, 1, 2, 14, 0, 15, 72, 25, 272, 320, 322, 30],
  // The avatar colours (site.css --avatar-1..8), one set for both themes.
  backgrounds: ["#b42318", "#1f5fbf", "#1f7a3d", "#7a3fb0", "#9a4a00", "#0e6f8a", "#a3175a", "#4b5563"],
  // The two sizes each layer is drawn at, CSS px times what a sharp screen
  // needs: 128 for every avatar up to the header's 36 px, 256 above it and
  // for a picture made of one.
  sizes: [128, 256],
};

const hashOf = (text, salt) => {
  let hash = 0x811c9dc5 ^ salt;
  for (const c of String(text || "").toLowerCase()) {
    hash ^= c.codePointAt(0);
    hash = Math.imul(hash, 0x01000193) >>> 0;
  }
  hash ^= hash >>> 15;
  hash = Math.imul(hash, 0x2c1b3c6d) >>> 0;
  return (hash ^ (hash >>> 12)) >>> 0;
};

/// The minifigure made from [handle]: the same every time and on every
/// page, its background the handle's avatar colour (avatarTone).
export function minifigOf(handle) {
  const pick = (list, salt) => list[hashOf(handle, salt) % list.length];
  const hair = pick(MINIFIG.hair.filter(Boolean), 2);
  return { v: 1, face: pick(MINIFIG.faces, 1), hair, hairColour: pick(MINIFIG.hairColours, 3),
    print: pick(MINIFIG.prints, 4), torso: pick(MINIFIG.colours, 5), legs: pick(MINIFIG.colours, 6),
    background: avatarTone(handle) };
}

/// [recipe] as the maker makes one, or null for anything else: what a
/// request's body may say is held to the lists, never passed on as it came.
export function minifigShape(recipe) {
  if (!recipe || typeof recipe !== "object" || Array.isArray(recipe)) return null;
  const { face, hair, hairColour, print, torso, legs, background } = recipe;
  const ok = MINIFIG.faces.includes(face) && MINIFIG.hair.includes(hair) && MINIFIG.hairColours.includes(hairColour)
    && MINIFIG.prints.includes(print) && MINIFIG.colours.includes(torso) && MINIFIG.colours.includes(legs)
    && Number.isInteger(background) && background >= 1 && background <= MINIFIG.backgrounds.length;
  return ok ? { v: 1, face, hair, hairColour, print, torso, legs, background } : null;
}

/// The files [recipe]'s layers are, at [side] (MINIFIG.sizes), top first:
/// hair or hat, head, print, torso, legs.
export function minifigLayers(recipe, side = 128) {
  const at = `/minifig/${side}/`;
  const hat = MINIFIG.hats[recipe.hair];
  return [
    recipe.hair ? `${at}hair-${recipe.hair}-${hat ?? recipe.hairColour}.webp` : "",
    `${at}face-${recipe.face}.webp`,
    recipe.print ? `${at}print-${recipe.print}.webp` : "",
    `${at}torso-${recipe.torso}.webp`,
    `${at}legs-${recipe.legs}.webp`,
  ].filter(Boolean);
}

/// A minifigure's avatar as HTML: its layers as the backgrounds of the
/// avatar's circle, in its background colour.
export function minifigHtml(recipe, { size = "", id = "" } = {}) {
  const side = size === "big" || size === "huge" ? 256 : 128;
  const layers = minifigLayers(recipe, side).map((file) => `url(${file})`).join(",");
  return `<span class="${["avatar", size, `c${recipe.background}`, "minifig"].filter(Boolean).join(" ")}"`
    + `${id ? ` id="${escapeHtml(id)}"` : ""} aria-hidden="true" style="background-image:${layers}"></span>`;
}

/// A person's avatar: their picture when they have one (supabase/avatars.sql),
/// which may be a minifigure they made; else the minifigure made from their
/// handle (minifigOf). Given none of the three, somebody not known yet (your
/// own in the header before the server has said who you are, or an
/// orangecheck account's with no profile): the circle blank, nothing that
/// might not be theirs. [size] is "small", "", "big" or "huge"; it is
/// decoration beside their name, so hidden from a screen reader.
export function avatarHtml({ handle = "", name = "", picture = "" } = {}, { size = "", id = "" } = {}) {
  const pictured = PICTURE.test(String(picture || ""));
  const known = Boolean(handle || name || pictured);
  // Brickworks' own account is shown as its mark: a minifigure is never
  // ours (docs/TRADEMARKS.md Decision 3).
  if (handle === HOUSE_HANDLE && !pictured) {
    return `<span class="${["avatar", size, "house"].filter(Boolean).join(" ")}"${id ? ` id="${escapeHtml(id)}"` : ""} aria-hidden="true"></span>`;
  }
  if (known && !pictured) return minifigHtml(minifigOf(handle || name), { size, id });
  const classes = ["avatar", size, known ? `c${avatarTone(handle || name)}` : "unknown", pictured ? "pictured" : ""]
    .filter(Boolean).join(" ");
  // Their picture not coming (storage failing just then), the minifigure
  // made from their handle stands in (web/theme.js; uxaudit8 #8): grey
  // circles with a broken-picture icon were what the home showed.
  let face = "";
  if (pictured && known) {
    const recipe = minifigOf(handle || name);
    const layers = minifigLayers(recipe, size === "big" || size === "huge" ? 256 : 128).map((file) => `url(${file})`).join(",");
    face = ` data-face="${escapeHtml(layers)}" data-face-tone="c${escapeHtml(String(recipe.background))}"`;
  }
  return `<span class="${classes}"${id ? ` id="${escapeHtml(id)}"` : ""}${face} aria-hidden="true">${pictured
    ? `<img src="${escapeHtml(picture)}" alt="" width="112" height="112" loading="lazy" decoding="async">` : ""}</span>`;
}

/// A person as a card or a line names them: {handle, name, picture} when
/// [by]'s handle is one, else null.
export const personOf = (by) => (by && typeof by === "object" && HANDLE.test(String(by.handle || ""))
  ? { handle: String(by.handle), name: String(by.name || by.handle), picture: String(by.picture || "") } : null);

/// One thing somebody said, as a card or a row shows it (web/composer.js
/// puts in what is posted there the same way): their face and name, a
/// link to them, and their words, one line in the card's room. [one]
/// {by, name, said, id}: [by] {handle, name, picture} when they have a
/// page, else [name]. [pending] posted here, not yet answered; [reply] a
/// reply under a comment. Here, not in web/home-feed.js, so the composer
/// on a model's page does not bring the feed with it (pagecache).
export function saidLineHtml(one, { pending = false, reply = false } = {}) {
  const words = typeof one?.said === "string" ? one.said.trim() : "";
  if (!words) return "";
  const who = personOf(one.by);
  const name = who ? `<a class="who" href="${langAt()}/u/${escapeHtml(who.handle)}">${escapeHtml(who.name)}</a>`
    : `<b class="who">${escapeHtml(String(one.name || say("A builder")))}</b>`;
  const id = Number.isSafeInteger(Number(one.id)) && Number(one.id) > 0 ? ` data-line="${Number(one.id)}"` : "";
  return `<li class="said-line${pending ? " pending" : ""}${reply ? " reply" : ""}"${id}>${avatarHtml(who || { name: String(one.name || "?") }, { size: "small" })}`
    + `<p>${name} <span lang="">${escapeHtml(words)}</span>${pending ? ` <small class="said-wait">${escapeHtml(say("Posting…"))}</small>` : ""}</p></li>`;
}

/// What a thread's first post [said] says under its [title]: its words
/// without a first line that is the title itself, so "" when that line is
/// all it says. A question asked from the studio or a set's page is titled
/// by its first line (src/ui/share_panel.gd title_of, web/set-page.js
/// titleOf), so a one-line question was its title said twice in every list
/// of threads ("How should I build this?" under "How should I build
/// this?", uxaudit7). A title cut short there ends in "…".
export function saidUnderTitle(title, said) {
  const words = String(said || "").trim();
  const head = String(title || "").trim();
  if (!words || !head) return words;
  const [first, ...rest] = words.split("\n");
  const line = first.trim();
  const cut = head.endsWith("…") ? head.slice(0, -1).trim() : "";
  if (line !== head && !(cut && line.startsWith(cut))) return words;
  return rest.join("\n").trim();
}

/// A page's head (site.css .page-hero, listkit 2026-11-23), for a page the
/// server or a script makes, as the site's own pages write it: [title] and
/// its one line [lede] at the left, [acts] (markup: a button, a search) at
/// the right, [tabs] (markup: a nav.tabs) on the band's foot. Text is
/// escaped here; [acts] and [tabs] are the caller's markup.
export function pageHeadHtml({ title, lede = "", acts = "", tabs = "" }) {
  return `<div class="page-hero"><div class="wrap"><div class="page-head"><div class="page-title">`
    + `<h1>${escapeHtml(title)}</h1>${lede ? `<p class="lede">${escapeHtml(lede)}</p>` : ""}</div>`
    + `${acts ? `<div class="page-acts">${acts}</div>` : ""}</div>${tabs}</div></div>`;
}

/// The icons there are (web/icons.svg).
export const ICONS = ["like", "save", "share", "comment", "more", "build", "search", "filter", "award", "zoom-in", "zoom-out",
  "stand", "gear", "move", "file", "book", "people", "devices", "camera", "spark", "eye", "monitor", "gauge", "globe", "library",
  "download", "check", "back", "next", "away", "reset", "expand", "shrink", "close", "plus", "down", "pause", "play", "remix", "help", "news", "bell",
  "menu"];

/// An icon from the sprite, in the words' colour.
export function iconHtml(name) {
  if (!ICONS.includes(name)) throw new Error(`no icon named ${name}`);
  return `<svg class="icon" aria-hidden="true" focusable="false"><use href="/icons.svg#${name}"></use></svg>`;
}

/// The one empty state (site.css .state.empty; uxfixJ, uxaudit5: "Nothing
/// yet." in a dashed box, a field, a plain sentence on one page): a list
/// with nothing in it as its picture ([icon], one of the sprite's), one
/// line of [line], and at most one way on, [action] to [href]. A list's
/// page that is not yet drawn by a script writes the same markup.
export function emptyHtml({ icon, line, action = "", href = "" }) {
  return `<div class="state empty"><span class="state-pic">${iconHtml(icon)}</span><p>${escapeHtml(line)}</p>`
    + `${action && href ? `<a class="cta ghost" href="${escapeHtml(href)}">${escapeHtml(action)}</a>` : ""}</div>`;
}

/// An icon button: its icon and its count beside it once there is one,
/// its name and count its label ("Like, 12 likes"; "Like" at none). A
/// toggle ([pressed] true or false) is aria-pressed. [labelled] shows a
/// word for it between the two, [word] (its name unless said), which is
/// in its label. [zero] shows a quiet 0 at none, where a row of them
/// (the gallery card's) would read as counts missing.
export function iconButtonHtml({ icon, name, count = 0, one = "", many = "", pressed = null, small = false, labelled = false,
  word = name, attrs = "", zero = false }) {
  const n = Number(count) || 0;
  const said = n ? `${name}, ${counted(n, one, many)}` : name;
  return `<button type="button" class="icon-btn${small ? " small" : ""}${labelled ? " labelled" : ""}" aria-label="${escapeHtml(said)}"`
    + `${pressed === null ? "" : ` aria-pressed="${pressed ? "true" : "false"}"`}${attrs ? ` ${attrs}` : ""}>`
    + `${iconHtml(icon)}${labelled ? `<span class="word">${escapeHtml(word)}</span>` : ""}${countHtml(n, zero)}</button>`;
}

/// An icon button's count: its number, a quiet 0 at none when [zero], else
/// nothing. Its label says it (aria-hidden).
const countHtml = (n, zero) => (n ? `<span class="n" aria-hidden="true">${escapeHtml(number(n))}</span>`
  : zero ? `<span class="n zero" aria-hidden="true">${escapeHtml(number(0))}</span>` : "");

/// What a person earned, as the row of pills under their numbers on their
/// page and on yours (docs/SOCIAL.md U13): each the award icon and its
/// name, what it means on hover; a challenge won is a link to the model that
/// won it. [awards] as api/people.js achievementsOf makes them: [{id, name,
/// said, model?, level?}]. "" when there is none. [row]: the kit's row that
/// scrolls where it has no room (a profile's head on a phone: web/scroller.js
/// gives it the keyboard while it overflows, its fade and its bar).
export function awardsHtml(awards, { id = "", row = false } = {}) {
  const shown = (awards || []).filter((one) => one && one.name);
  if (!shown.length) return "";
  return `<ul class="pills awards${row ? " scroller inset" : ""}"${id ? ` id="${escapeHtml(id)}"` : ""} aria-label="${escapeHtml(say("Achievements"))}">${shown.map((one) => {
    // Its name in a span of its own, which a narrow row cuts with an
    // ellipsis, so the pill keeps its finger's box round it (site.css).
    const inside = `${iconHtml("award")}<span>${escapeHtml(one.name)}</span>`;
    const said = one.said ? ` title="${escapeHtml(one.said)}"` : "";
    const level = Number(one.level) > 0 ? ` data-level="${Number(one.level)}"` : "";
    return `<li data-award="${escapeHtml(one.id)}"${level}${one.model ? ` data-won="${escapeHtml(one.model)}"` : ""}>${one.model
      ? `<a class="pill new" href="${langAt()}/m/${escapeHtml(one.model)}"${said}>${inside}</a>` : `<span class="pill"${said}>${inside}</span>`}</li>`;
  }).join("")}</ul>`;
}

/// A person's awards held to the room their head gives them on a phone
/// (directory.css .profile-head .awards, its height clamped there from the
/// first paint, so nothing under it moves): those past it
/// hidden, and "+N" in the last place that fits, which shows them all. A
/// window wide enough for every one shows every one. Asked again on resize.
export function fitAwards(list) {
  if (!list || list.dataset.fitted === "all") return;
  list.querySelector(":scope > .more-awards")?.remove();
  const items = [...list.children];
  for (const li of items) li.hidden = false;
  const foot = list.getBoundingClientRect().top + list.clientHeight + 1;
  const past = (li) => li.getBoundingClientRect().bottom > foot;
  const hidden = items.filter(past);
  if (!hidden.length) return;
  for (const li of hidden) li.hidden = true;
  const more = document.createElement("li");
  more.className = "more-awards";
  const button = document.createElement("button");
  button.type = "button";
  button.className = "pill";
  more.append(button);
  list.append(more);
  const told = () => {
    button.textContent = `+${number(hidden.length)}`;
    button.setAttribute("aria-label", say("{n} more", { n: number(hidden.length) }));
  };
  told();
  // "+N" itself past the box's foot: it takes the place of the last shown.
  const shown = items.filter((li) => !li.hidden);
  while (past(more) && shown.length) {
    const last = shown.pop();
    last.hidden = true;
    hidden.unshift(last);
    told();
  }
  button.addEventListener("click", () => {
    list.dataset.fitted = "all";
    for (const li of items) li.hidden = false;
    more.remove();
    // The focus where the shown ones begin, never lost with the button.
    const link = hidden[0]?.querySelector("a");
    if (link) link.focus();
    else {
      list.tabIndex = -1;
      list.focus();
    }
  });
}

/// The tracks of achievements (supabase/achievements.sql, docs/SOCIAL.md
/// section 7), in its order: each its name, what a level's number counts
/// ([one, many]: "Designer · 10 models"), what the number is, and the way
/// to the next level, with a page that helps.
/// Each track's words, said in the page's language (say): its name, what it
/// counts, the first of it, what each is, and how to earn it.
export const TRACKS = {
  designer: { name: "Designer", unit: ["model", "models"], first: "first model",
    what: ["model listed in the gallery", "models listed in the gallery"],
    how: "Share a model from the app and list it in the gallery.", href: "/docs/sharing#share" },
  built: { name: "Built", unit: ["time", "times"], first: "once",
    what: ["build finished to the last step", "builds finished to the last step"],
    how: "Each build of one of your models that somebody finishes counts.", href: "" },
  builder: { name: "Builder", unit: ["build", "builds"], first: "first build", what: ["photo of a real build", "photos of real builds"],
    how: "Build a model from the gallery and post a photo of it on its page.", href: "/gallery" },
  remixed: { name: "Remixed", unit: ["time", "times"], first: "once", what: ["remix", "remixes"],
    how: "Each remix of one of your models counts.", href: "" },
  tested: { name: "Tested", unit: ["model", "models"], first: "first model", what: ["model marked Tested", "models marked Tested"],
    how: "A model is marked Tested when it stands at every step as it is shared.", href: "/docs/sharing#tested" },
  challenger: { name: "Challenger", unit: ["challenge", "challenges"], first: "first challenge",
    what: ["challenge entered", "challenges entered"], how: "Enter this month's building challenge.", href: "/challenge" },
  // Weeks in a row with an entry in the weekly quick build (supabase/challenge_prompts.sql).
  streak: { name: "Streak", unit: ["week", "weeks"], first: "first week", what: ["week in a row with a quick build", "weeks in a row with a quick build"],
    how: "Publish an entry to the weekly quick build, week after week.", href: "/challenge" },
};

/// A level as its pill says it: "Designer · 10 models", "Designer · first
/// model", "Built · once".
export function levelName(track, n) {
  const one = TRACKS[track];
  if (!one) return "";
  const value = Number(n) || 0;
  return `${say(one.name)} · ${value === 1 ? say(one.first) : counted(value, ...one.unit)}`;
}

/// The levels a person reached, as awardsHtml's pills, the highest first
/// (the tracks' order between equals). [levels] as achievement_levels gives
/// them: [{track, n, level, of, reached, next}].
export function levelAwards(levels) {
  return (Array.isArray(levels) ? levels : [])
    .filter((one) => one && TRACKS[one.track] && Number(one.level) > 0)
    .sort((a, b) => Number(b.level) - Number(a.level))
    .map((one) => ({ id: one.track, level: Number(one.level), name: levelName(one.track, one.reached),
      said: say("Level {level} of {of}: {what}", { level: Number(one.level), of: Number(one.of), what: counted(one.n, ...TRACKS[one.track].what) }) }));
}

/// Where Share's sheet posts a page (docs/SOCIAL.md section 7), as
/// Sketchfab's and Mecabricks' do: each network's own page for sharing a
/// link, opened in a tab of its own, so nothing of theirs loads here and
/// nothing goes to them until somebody chooses one (D13). [text] is what
/// the post says; Pinterest pins a picture, so it is offered only with one.
export function shareTargets({ url, text, image = "" }) {
  const u = encodeURIComponent(url);
  const t = encodeURIComponent(text);
  return [
    ["reddit", "Reddit", `https://www.reddit.com/submit?url=${u}&title=${t}`],
    ["bluesky", "Bluesky", `https://bsky.app/intent/compose?text=${encodeURIComponent(`${text} ${url}`)}`],
    image ? ["pinterest", "Pinterest", `https://www.pinterest.com/pin/create/button/?url=${u}`
      + `&media=${encodeURIComponent(image)}&description=${t}`] : null,
    ["x", "X", `https://x.com/intent/tweet?url=${u}&text=${t}`],
    ["facebook", "Facebook", `https://www.facebook.com/sharer/sharer.php?u=${u}`],
    ["email", say("Email"), `mailto:?subject=${t}&body=${u}`],
  ].filter(Boolean);
}

/// The places a model's designer can take a kit to post it (unit postkit,
/// web/post-kit.js): each its key and its name, in the page's language.
/// Brickworks posts nothing to any of them; the kit is made in the
/// designer's browser.
export const postPlaces = () => [["legomoc", "r/legomoc"], ["lego", "r/lego"], ["instagram", "Instagram"],
  ["ideas", say("LEGO® Ideas")], ["rebrickable", "Rebrickable"], ["flickr", "Flickr"]];

/// Share's sheet, every page's (docs/SOCIAL.md U14 and section 7): the
/// site's dialog with the page's link and Copy, the networks to post it to
/// (shareTargets), the code that embeds it where it has one ([embed]), and
/// a way to the phone's own share sheet, which web/share-sheet.js shows
/// where the browser has one. [name] heads it, [about] says what the link
/// opens, [text] is what a post says. Closed, and inert with no script.
/// With [post], a model's: Post it elsewhere (postPlaces), hidden until
/// its page knows the person looking is its designer (web/model-page.js).
/// [url] is given as its one address (sharedLink), whichever language's
/// page gives it, and so is every place it is posted to.
export function shareSheetHtml({ url: asked, name, about = "", text = name, image = "", embed = "", post = false }) {
  const url = sharedLink(asked);
  const places = post ? `<div class="post-kits" id="post-kits" role="group" aria-labelledby="post-kits-h" hidden>`
    + `<p id="post-kits-h">${escapeHtml(say("Post it elsewhere"))} <small>${escapeHtml(say("A kit for each place, in its own "
      + "form and rules, with this link: its pictures, its words and its files. You post it, from your own account."))}</small></p>`
    + postPlaces().map(([key, label]) => `<button type="button" class="cta ghost small" data-kit="${key}" `
      + `aria-haspopup="dialog">${escapeHtml(label)}</button>`).join("")
    + `</div>` : "";
  const to = shareTargets({ url, text, image }).map(([key, label, href]) => `<a class="cta ghost small" data-to="${key}" `
    + `href="${escapeHtml(href)}"${key === "email" ? "" : ' target="_blank" rel="noopener noreferrer"'}>${escapeHtml(label)}`
    + `${key === "email" ? "" : `<span class="visually-hidden"> ${escapeHtml(say("(opens in a new tab)"))}</span>`}</a>`).join("");
  return `<dialog class="share-sheet" id="share-sheet" aria-labelledby="share-h" data-title="${escapeHtml(text)}">`
    + `<h2 id="share-h">${escapeHtml(say("Share {name}", { name }))}</h2>`
    + (about ? `<p>${escapeHtml(about)}</p>` : "")
    + `<form method="dialog">`
    + `<div class="copy-row"><label>${escapeHtml(say("Its link"))}<input id="share-link" value="${escapeHtml(url)}" readonly spellcheck="false"></label>`
    + `<button type="button" class="cta" data-copy="share-link">${escapeHtml(say("Copy link"))}</button></div>`
    + `<div class="share-to" role="group" aria-labelledby="share-to-h"><p id="share-to-h">${escapeHtml(say("Post it to"))}</p>${to}</div>`
    + places
    + (embed ? `<div class="copy-row"><label>${escapeHtml(say("Embed it in a page"))} <small>${escapeHtml(say("Its picture and name, "
      + "opening it here, light or dark to suit whoever looks at it"))}</small>`
      + `<textarea id="share-embed" rows="4" readonly spellcheck="false">${escapeHtml(embed)}</textarea></label>`
      + `<button type="button" class="cta ghost" data-copy="share-embed">${escapeHtml(say("Copy code"))}</button></div>` : "")
    + `<p class="said" role="status"></p>`
    + `<div class="actions"><button type="button" class="cta ghost" data-share-app hidden>${iconHtml("share")}${escapeHtml(say("More ways to share"))}</button>`
    + `<button class="cta ghost" value="close">${escapeHtml(say("Close"))}</button></div>`
    + `</form></dialog>`;
}

/// A card's like, as a screen reader says it: "Like Watchtower".
export const likeName = (name) => (String(name || "").trim() ? say("Like {name}", { name: String(name).trim() }) : say("Like it"));

/// A count as a card shows it: its icon and its number, with its words for
/// a screen reader and on hover ("4 built"); "" at none, never "0".
function tallyHtml(icon, n, one, many) {
  const value = Number(n) || 0;
  if (!value) return "";
  const words = counted(value, one, many);
  return `<span class="tally" title="${escapeHtml(words)}">${iconHtml(icon)}`
    + `<span class="n">${escapeHtml(number(value))}</span>`
    + `<span class="visually-hidden">${escapeHtml(words.slice(words.indexOf(" ")))}</span></span>`;
}

/// What the asker's collection holds of a card's model ([owned]: {have,
/// pieces}, by part and colour, the gallery's count), in a line: "You have
/// 87%" from half its parts up, "✓ You have every part" at all of them, and
/// "" below half (ownedparts: a builder acts on what they can nearly build;
/// a row of "You have 3%" says nothing), signed out, or not counted. The
/// share is rounded down, so 99.9% is never "every part".
export function ownedLine(owned) {
  const pieces = Number(owned?.pieces);
  if (!owned || owned.pieces === null || !Number.isFinite(pieces) || pieces < 1) return "";
  const have = Math.min(Math.max(Number(owned.have) || 0, 0), pieces);
  if (have >= pieces) return `✓ ${say("You have every part")}`;
  if (2 * have < pieces) return "";
  return say("You have {share}", { share: shareSaid(have, pieces) });
}

/// A share of a model's parts as the site says it, in the page's language:
/// "87%", whole percent rounded down, never 100% while one piece is short
/// (percentOf). The one way a card, a post, a model's page and a set's page
/// say how much of something is owned (canbuild).
export function shareSaid(have, pieces) {
  return (percentOf(have, pieces) / 100)
    .toLocaleString(globalThis.brickworksLang?.locale || "en-US", { style: "percent", maximumFractionDigits: 0 });
}

/// The card's line of [owned] (ownedLine), with the count it is made of on
/// hover, or "": a gallery card's, and the home feed's build posts', the one
/// way. Its Build it (canbuild: the guided build, one press from what they
/// nearly have) is the card's own, under it (goLink): the line said
/// "· Build it" too until the card had one (sitewalk 12-10 #7).
export function ownedHtml(owned, { tag = "small", className = "" } = {}) {
  const line = ownedLine(owned);
  if (!line) return "";
  const pieces = Number(owned.pieces);
  const have = Math.min(Math.max(Number(owned.have) || 0, 0), pieces);
  const count = say("You have {have} of its {pieces} parts", { have: number(have), pieces: number(pieces) });
  const classes = [className, have >= pieces ? "owned all" : "owned"].filter(Boolean).join(" ");
  return `<${tag} class="${classes}" title="${escapeHtml(count)}" data-share="${have}/${pieces}">`
    + `<span>${escapeHtml(line)}</span></${tag}>`;
}

/// The names the app gives the motions it offers a model (src/assembly/
/// motion_player.gd suggest, DRIVE_NAME), as a list says them. A motion so
/// named, or numbered apart ("Open the door 2"), has the app's words, said
/// in the page's language as the app says them in its own; any other name
/// is its builder's, or their assistant's (sitelang11).
export const APP_MOTIONS = ["open the door", "open the doors", "steer left and right", "lift the boom",
  "turn the turntable", "turn the gears", "drive the rack", "drive and turn left"];

/// A model's motions as a card or its page says them, as HTML: "open the
/// dome, extend the telescope and 1 more", each begun in lower case when it
/// begins with a plain word (not "R2" or "LED"), [most] at most and how
/// many more. The app's names (APP_MOTIONS) in the page's language; the
/// rest as their builder wrote them, in whatever language that is
/// (lang=""), never translated.
export function motionsHtml(names, most = 3) {
  const shown = names.slice(0, most).map((name) => {
    const plain = /^[A-Z][a-z]*\b/.test(name) ? name[0].toLowerCase() + name.slice(1) : name;
    const [, base, n = ""] = /^(.*?)( \d+)?$/.exec(plain);
    return APP_MOTIONS.includes(base.toLowerCase()) ? escapeHtml(`${say(base.toLowerCase())}${n}`)
      : `<span lang="">${escapeHtml(plain)}</span>`;
  });
  return shown.join(", ") + (names.length > most ? ` ${escapeHtml(say("and {n} more", { n: names.length - most }))}` : "");
}

/// The small picture when there is one, a few KB, and the big one when
/// not: a page of cards is quick on a phone. "" when it has neither. A set
/// of the LDraw library (api/_library.js) has its cover, drawn by the app.
export function pictureOf(model) {
  // One the page chose for it, of this site (a set's versions: web/set-page.js).
  if (typeof model.picture === "string" && /^\/(library|m)\/[A-Za-z0-9._/-]+$/.test(model.picture)) return model.picture;
  // A set of the whole catalogue (api/_sets.js catalogCard) names its own:
  // its LDraw model's cover, else its own picture, else the one drawn of
  // its parts, or none.
  if (isSet(model) && typeof model.library.picture === "string") {
    return /^\/library\/[A-Za-z0-9._/-]+$/.test(model.library.picture) ? model.library.picture : "";
  }
  if (isSet(model)) return `/library/${model.id}.webp`;
  const version = typeof model.thumb === "string" ? (model.thumb.split("?v=")[1] || "") : "";
  return model.thumb ? `/m/${model.id}.webp${/^[a-z0-9]+$/.test(version) ? `?v=${version}` : ""}`
    : model.image ? `/m/${model.id}.png` : "";
}

/// A model's small picture is 480 by 360 (the app's share_panel.gd THUMB);
/// a card in a grid of four at 1280 px draws it 290 wide, a profile's 230,
/// so a page of them carried 260 KB it never showed (seo2). These narrower
/// copies are made from it on the server (api/share.js op=thumb&w=, through
/// the CDN, never the bucket) and kept a day, at an address that says which
/// version they are. Only these widths: a card asks for one of them.
export const THUMB_WIDTHS = [240, 320];
/// The thumb's own width, the widest a card is offered.
export const THUMB_WIDTH = 480;
/// How wide a grid draws a card's picture, never narrower than it is, so a
/// browser takes a copy at least that wide. Never "auto": a card a script
/// makes (modelCard) chooses its picture before it is in the page, so
/// Chrome read "auto" as the whole window and took the whole thumb for every
/// lazy card of the gallery (seo2's look at 1280 px). The gallery's one, two,
/// three and then four across (web/gallery.html .feed), one on a phone the
/// window less its 16 px gutters. Each the window less its gutters (32 px
/// from 1200, 24 from 600) and the gaps (24 from 900, else 16), its .wrap
/// 1600 at most: as 25vw, Lighthouse's 1350 px window asked 337 for a card
/// drawn 303 and took the whole thumb.
export const FEED_SIZES = "(min-width: 1200px) min(calc(25vw - 34px), 382px), (min-width: 900px) calc(33.4vw - 32px), "
  + "(min-width: 600px) calc(50vw - 32px), calc(100vw - 32px)";
/// .models' two, three and then four across (web/site.css), a profile's
/// at least 220 px each from 900 px (web/directory.css .obj-main .models);
/// on a phone two in the window less its gutters and the 16 px gap between
/// (171 at 390 px: as 50vw, Chrome took the whole thumb at 1.75 DPR).
export const GRID_SIZES = "(min-width: 900px) max(220px, calc(25vw - 34px)), (min-width: 600px) 34vw, calc(50vw - 24px)";

/// [picture] (pictureOf) as a card's <img> asks for it: its src, and, where
/// the page says how wide its grid draws the card ([sizes], FEED_SIZES or
/// GRID_SIZES) and the picture is a model's small one at an address that
/// says its version, a srcset of the narrower copies and that sizes, so a
/// browser takes the one its card is drawn at. A card drawn anywhere else
/// (a feed's row, the week's pick across most of a row) says no sizes and
/// keeps the whole thumb, as a guess too narrow would draw it soft.
/// Escaped, for the tag.
export function thumbAttrs(picture, { sizes = "" } = {}) {
  const src = `src="${escapeHtml(picture)}"`;
  if (!sizes || !/^\/m\/[A-Za-z0-9]{10}\.webp\?v=[a-z0-9]+$/.test(picture)) return src;
  const set = [...THUMB_WIDTHS.map((w) => `${picture}&w=${w} ${w}w`), `${picture} ${THUMB_WIDTH}w`].join(", ");
  return `${src} srcset="${escapeHtml(set)}" sizes="${escapeHtml(sizes)}"`;
}

/// Whether a card is a set of the LDraw library (api/_library.js setCard):
/// its page is /library/<id>, and it says which set it is.
const isSet = (model) => Boolean(model.library) && typeof model.library === "object";

/// A set's page: a set of the catalogue's own (api/_sets.js catalogCard,
/// /library/set/<number>), in the page's language where it is not English
/// (/de/library/set/<number>), else its LDraw model's, /library/<id>.
const setPageOf = (model, id) => {
  if (typeof model.library.page !== "string" || !/^\/library\/set\/[A-Za-z0-9][A-Za-z0-9.-]{0,29}$/.test(model.library.page)) {
    return `/library/${id}`;
  }
  return `${langAt()}${model.library.page}`;
};

/// Where the page's language's copies are: "/de" on a German page, or one
/// the server makes in German (api/_directory.js inLanguage), "" in
/// English. A model's page has one in each (api/share.js sharePage).
export const langAt = () => {
  const code = globalThis.brickworksLang?.code;
  return /^(?:de|fr|es)$/.test(code || "") ? `/${code}` : "";
};

/// A challenge's [field], "title" or "brief", in the page's language: its
/// words in it where the console gave them (the API's [challenge].words,
/// supabase/challenge_words.sql), else as it was set, in English. {text,
/// lang}: lang is ' lang="en"' for English on a page in another language,
/// to put in its element, else "".
export function challengeSaid(challenge, field) {
  const code = (globalThis.document?.documentElement?.lang || globalThis.brickworksLang?.code || "en").slice(0, 2);
  const own = code !== "en" ? challenge?.words?.[code]?.[field] : "";
  if (typeof own === "string" && own.trim()) return { text: own.trim(), lang: "" };
  return { text: String(challenge?.[field] ?? ""), lang: code === "en" ? "" : ' lang="en"' };
}

/// The range from [from] to [to] as [format] (an Intl.DateTimeFormat) says
/// it, said one way wherever it is said: each run of spaces beside its dash
/// one thin space, whatever the ICU wrote. Node's ICU puts thin spaces there
/// and Chromium's plain ones, so the days the server drew grew wider when
/// the page's script said them again, and the German week of 28 December to
/// 3 January wrapped and moved the bar under it (rangefix, 2026-12-29). A
/// range with no spaces round its dash ("1.–31. Dezember") keeps none. Every
/// formatRange of the site's goes through here (tests/test_range_said.py).
export const rangeSaid = (format, from, to) => format.formatRange(from, to)
  .replace(/\s*\u2013\s*/g, (dash) => dash.replace(/\s+/g, "\u2009"));

/// [node] saying [challenge]'s [field] as challengeSaid says it, marked
/// lang="en" only while it is English on a page in another language. The
/// words said.
export function challengeInto(node, challenge, field) {
  const said = challengeSaid(challenge, field);
  node.textContent = said.text;
  if (said.lang) node.lang = "en";
  else node.removeAttribute("lang");
  return said.text;
}

/// Whether challenge [c] takes entries now: open, and in rounds only in its
/// round of entries (op=challenge's round; the shelves' entries_until, a day
/// in UTC, the last one included). Pure but for today.
export function challengeEntering(c, today = new Date().toISOString().slice(0, 10)) {
  if (!c || c.state !== "open") return false;
  if (c.rounds === true && (c.round || "entries") !== "entries") return false;
  return !/^\d{4}-\d{2}-\d{2}$/.test(String(c.entries_until || "")) || today <= String(c.entries_until);
}

/// A month [c] with no entries yet: the way in its picture's box shows
/// (challengedoor, 2026-12-27: 0 presses of Enter in 14 days of 274 home
/// views, over a grey box that said "entries show here"), in this order of
/// what there is: the month's own cover ({cover}, the owner's choice,
/// {id, picture, name}); else the week open now ([week], prompt_now's) that
/// runs beside it by its plan (c.beside, api/_prompt_plan.js: Wheels beside
/// It moves), its template a start to build on ({template, start, week,
/// linked: true}); else the open week's template as weekRowHtml finds it
/// (Rooftop at midnight's chimney beside Winter village, linked false);
/// else null, the plain empty state. start opens a copy in the studio in
/// the page's language (appAt). Pure but for the page's language.
export function challengeDoor(c, week) {
  const cover = c?.cover && MODEL_ID.test(String(c.cover.id)) && String(c.cover.picture || "").startsWith("/") ? c.cover : null;
  if (cover) return { cover };
  // A start only while it takes entries: a month in rounds whose judges are
  // choosing, or whose fan vote is open, offers none (as /challenge's own
  // entering()). op=challenge says its round; the shelves' line its last
  // day of entries.
  if (!challengeEntering(c)) return null;
  // A test week only beside a test month (a page asked with tests=1).
  if (!week || (week.test && !c?.test) || !/^[1-9][0-9]{0,15}$/.test(String(week.id)) || !week.title) return null;
  const template = typeof week.start === "string" ? /^\/app\?copy=([A-Za-z0-9]{10})$/.exec(week.start)?.[1] : "";
  if (!template) return null;
  return { template, start: appAt(`copy=${template}`), week, linked: Number(c?.beside?.id) === Number(week.id) };
}

/// [href] (a path, or an address) as a link to give somebody: the page's
/// one address, without the language of the page it was taken from, so
/// whoever opens it reads it in their own (web/theme.js moves it there;
/// sitewalk 12-10: a French member's link sent every reader to French).
export function sharedLink(href) {
  const url = new URL(String(href), globalThis.location?.origin || "https://brickworks.diy");
  url.pathname = url.pathname.replace(/^\/(?:de|fr|es)(?=\/|$)/, "") || "/";
  return url.href;
}

/// A link into the app with [query], in the language web/theme.js
/// carries into the links a page is served with (brickworksLang.app: the
/// one chosen, else the page's, else the browser's where not English): a
/// link drawn later, a card's, the pick's or the feed's, is not among
/// those (sitebold, 2026-11-23). On a page the server makes, the page's.
export const appAt = (query = "") => {
  const code = globalThis.brickworksLang?.app?.() || langAt().slice(1);
  const asked = [query, code ? `lang=${code}` : ""].filter(Boolean).join("&");
  return `/app${asked ? `?${asked}` : ""}`;
};

/// The attributes of a link into the studio at [to], an address with the
/// page's own query (/app?view=<id>, ?new=1&parts=<set>, ?copy=<id>): its
/// href the studio's one address in [to]'s language, nofollow, and [to] in
/// data-app until a person presses it, focuses it or keys it (web/theme.js;
/// never on a hover, which a crawler's browser makes at 0,0 as a page loads).
/// Crawlers that take every href opened ~20,600 studios in 6 hours from such
/// links on set and model pages, 8.5 MB each (crawlcut, 2026-12-20). [rel]:
/// what else the link's rel says (noopener).
export function studioAttrs(to, rel = "") {
  return `href="${bareStudio(to)}" rel="${["nofollow", rel].filter(Boolean).join(" ")}" data-app="${escapeHtml(to)}"`;
}

/// [link] made a link into the studio at [to], as studioAttrs writes one.
export function toStudio(link, to) {
  link.href = bareStudio(to);
  link.rel = "nofollow";
  link.dataset.app = to;
}

// The studio's one address in the language [to] asks for.
function bareStudio(to) {
  const lang = /[?&]lang=(de|fr|es)(?=&|#|$)/.exec(String(to))?.[1];
  return lang ? `/app?lang=${lang}` : "/app";
}

/// Where [link], a link into the studio, goes: studioAttrs' data-app until
/// web/theme.js has made it the href.
export const studioOf = (link) => link.dataset.app || link.getAttribute("href") || "";

/// The tags that say a model was made with the assistant or Brickify, as
/// the guidelines ask a designer to tag it (web/guidelines.html), read for
/// a model whose app did not say (docs/SOCIAL.md D7). The gallery's "With
/// the assistant" filter reads the same two (api/_directory.js,
/// supabase/made_with.sql gallery_models).
export const ASSISTANT_TAGS = ["ai-designed", "brickify"];

/// Who laid a model's parts, as its app says as it publishes (2026-10-24,
/// docs/SOCIAL.md U16, supabase/made_with.sql): by hand, Claude, Brickify.
export const MADE_WITH = ["hand", "assistant", "brickify"];

/// How [model] was made, and who says so: {way, by, said}. way is
/// "assistant" for one made with the assistant or Brickify and "hand" for
/// every other; by is "brickify" for Brickify's alone; said is "app" when
/// its app said it as it was published, else "tags". The app is believed
/// over the tags: a hand-built model tagged ai-designed is hand-built.
export function madeOf(model) {
  if (MADE_WITH.includes(model.made_with)) {
    return { way: model.made_with === "hand" ? "hand" : "assistant", by: model.made_with, said: "app" };
  }
  const tags = Array.isArray(model.tags) ? model.tags : [];
  const brickify = tags.includes("brickify") && !tags.includes("ai-designed");
  return { way: tags.some((tag) => ASSISTANT_TAGS.includes(tag)) ? "assistant" : "hand",
    by: brickify ? "brickify" : tags.includes("ai-designed") ? "assistant" : "hand", said: "tags" };
}

/// [model] as anybody may be told of it. How it was made is its owner's to
/// say (the owner, 2026-11-23: not "unless a user wants to share it that
/// way"): until they chose to show it (made_with_shown,
/// supabase/made_with_shown.sql) its made_with is not said and the tags
/// that say it are left off, so madeOf finds it built by hand, as it does
/// any model that never said. Before that file is applied no model says it
/// is shown, and none is. made_with is still kept, for its owner.
export function madePublic(model) {
  if (!model || typeof model !== "object") return model;
  if (model.made_with_shown === true) return model;
  return { ...model, made_with: null, made_with_shown: false,
    tags: Array.isArray(model.tags) ? model.tags.filter((tag) => !ASSISTANT_TAGS.includes(tag)) : model.tags };
}

/// The marks a card for [model] carries over its picture that a page may
/// leave off: "tested".
export function marksOf(model) {
  return model.tested === true ? ["tested"] : [];
}

/// The marks that tell none of a page's cards apart, as <body data-quiet>
/// says them ("tested", or ""): each carried by 90% or more of the
/// cards, [carried] being each card's marks (marksOf). Under four cards
/// each card says its own.
export function quietMarks(carried) {
  const all = [...carried];
  if (all.length < 4) return "";
  return ["tested"].filter((mark) => all.filter((marks) => marks.includes(mark)).length >= 0.9 * all.length).join(" ");
}

/// Says on <body> which marks the cards on this page now leave off.
export function quietPage() {
  const cards = [...document.querySelectorAll(".model")].map((card) => (card.dataset.tested === "yes" ? ["tested"] : []));
  const quiet = quietMarks(cards);
  if (quiet) document.body.dataset.quiet = quiet;
  else delete document.body.dataset.quiet;
}

// What the Tested mark means, said on hover.
const TESTED_SAYS = "Stands at every step · every step reachable · every part made in its colour · nothing loose";
// A handle, as api/people.js keeps one: only such a one makes a link.
const HANDLE = /^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$/;

/// The one-tap way to keep a set or a model (lists1, docs/LISTS.md,
/// web/keep.js): over the picture's foot, a split button. Its first half the
/// state that matters most, pressed while it is so: Own for a set (with how
/// many once more than one), Save for a model; its second half the lists,
/// a box to tick for each (I own, I want, Saved, your own) and a new one.
/// Drawn the same for everybody (the page is kept by the CDN): web/keep.js
/// asks what the person has and presses what is so. [key] "set:<number>"
/// or "model:<id>"; [name] its name, in each button's label so a page of
/// them says which.
export function keepHtml(key, name) {
  const what = String(name || "").trim();
  const main = what ? say("Save {name}", { name: what }) : say("Save it");
  const more = what ? say("Add {name} to a list", { name: what }) : say("Add it to a list");
  return `<div class="keep" data-keep="${escapeHtml(key)}" data-name="${escapeHtml(what)}">`
    + `<button type="button" class="keep-main" data-keep-main aria-pressed="false" aria-label="${escapeHtml(main)}" `
    + `title="${escapeHtml(say("Save it"))}">${iconHtml("save")}`
    + `<span class="word">${escapeHtml(say("Save"))}</span><span class="n" aria-hidden="true" hidden></span></button>`
    + `<button type="button" class="keep-more" data-keep-more aria-haspopup="dialog" aria-expanded="false" aria-label="${escapeHtml(more)}" `
    + `title="${escapeHtml(say("Your lists"))}">${iconHtml("down")}</button></div>`;
}

/// I have it and I want it on a set's or a minifigure's card (collect1,
/// 2026-12-09, the owner: "add which sets and minifigures ... they have in
/// their personal collections ... highly intuitive"): a row at the card's
/// foot, always there, each one tap (web/keep.js). Had, I have it becomes
/// how many, stepped in place: − n +, the minus at one taking it out with an
/// Undo. [key] "set:<number>" or "fig:<number>"; [name] in each label, so a
/// page of them says which; [lists] the lists button (a set's: a minifigure
/// is never in a list of the person's own). Each says a short word of its
/// own on the card, "Have" and "Want" (sayIn "card"), kept on a phone's two
/// to a row in every language (sitefixB; sitewalk #8: they went to a bare +
/// and heart there), each the start of its name for a screen reader too.
export function haveHtml(key, name, { lists = true, had = 0, wanted = false } = {}) {
  const what = String(name || "").trim();
  // How many the person has, and whether they want it, where the page that
  // draws the card knows it already (their Collection tab): drawn so from
  // the first frame, never "I have it" flipping to − n + as keep.js asks.
  const n = Number.isInteger(had) && had > 0 ? had : 0;
  return `<div class="keep have" data-keep="${escapeHtml(key)}" data-name="${escapeHtml(what)}" role="group" `
    + `aria-label="${escapeHtml(say("{name} in your collection", { name: what }))}"${n ? " data-had" : ""}>`
    + `<button type="button" class="have-it" data-keep-main aria-pressed="${n ? "true" : "false"}" aria-label="${escapeHtml(say("I have {name}", { name: what }))}" `
    + `title="${escapeHtml(say("I have it"))}"><span class="off">${iconHtml("plus")}</span><span class="on">${iconHtml("check")}</span>`
    + `<span class="word">${escapeHtml(sayIn("card", "Have"))}</span></button>`
    + `<span class="have-n" data-keep-count${n ? "" : " hidden"} role="group" aria-label="${escapeHtml(n
      ? say("You have {n} of {name}", { n, name: what }) : say("How many you have"))}">`
    + `<button type="button" data-keep-step="-1" aria-label="${escapeHtml(say("One fewer"))}">−</button>`
    + `<b class="n-shown">${n || 1}</b>`
    + `<button type="button" data-keep-step="1" aria-label="${escapeHtml(say("One more"))}">+</button></span>`
    + `<button type="button" class="want-it" data-keep-want aria-pressed="${wanted ? "true" : "false"}" aria-label="${escapeHtml(say("I want {name}", { name: what }))}" `
    + `title="${escapeHtml(say("I want it"))}">${iconHtml("like")}<span class="word">${escapeHtml(sayIn("card", "Want"))}</span></button>`
    + (lists ? `<button type="button" class="lists" data-keep-more aria-haspopup="dialog" aria-expanded="false" `
      + `aria-label="${escapeHtml(say("Add {name} to a list", { name: what }))}" title="${escapeHtml(say("Your lists"))}">${iconHtml("more")}</button>` : "")
    + "</div>";
}

/// A minifigure's card (api/_figs.js figCard): its picture on white, its
/// name's first part (who it is) with the rest on hover, its theme and
/// year, its parts and how many sets it comes in, and I have it and I want
/// it. One with no picture of its own yet is the site's minifigure outline.
export function figCardHtml(model, { eager = false } = {}) {
  const fig = model.figure;
  const number = /^fig-[0-9]{6}$/.test(String(fig.fig)) ? String(fig.fig) : "";
  const full = String(model.name || number);
  const short = full.split(",")[0].trim() || full;
  const picture = typeof fig.picture === "string" && /^\/library\/fig\/fig-[0-9]{6}(\.page)?\.webp$/.test(fig.picture) ? fig.picture : "";
  const page = `${langAt()}/library/fig/${number}`;
  // One line: "Star Wars · 2008 · 8 parts"; a card too narrow for it puts
  // the theme on a line of its own (web/site.css .model.fig .by), never a
  // part count or a dot alone.
  const theme = fig.theme ? escapeHtml(themeSaid(fig.theme)) : "";
  const rest = [Number(fig.year) ? String(Number(fig.year)) : "", Number(model.parts) > 0 ? counted(model.parts, "part") : ""]
    .filter(Boolean).map((one) => `<span class="fig-fact">${escapeHtml(one)}</span>`).join(" · ");
  const said = theme && rest ? `<span class="fig-theme">${theme}</span><span class="fig-sep"> · </span>${rest}` : theme || rest;
  const sets = Number(fig.sets) || 0;
  return `<article class="model fig" data-id="${escapeHtml(number)}" data-fig="${escapeHtml(number)}">`
    + `<div class="frame fig-frame${picture ? "" : " none"}">${picture
      ? `<img src="${escapeHtml(picture)}" alt="${escapeHtml(full)}" width="640" height="480" ${eager
        ? 'loading="eager" fetchpriority="high"' : 'loading="lazy"'} decoding="async">`
      : `<span class="fig-none" aria-hidden="true"></span><span class="visually-hidden">${escapeHtml(say("No picture"))}</span>`}</div>`
    + `<div class="words"><a class="open" href="${escapeHtml(page)}"><b title="${escapeHtml(full)}">${escapeHtml(short)}</b></a>`
    + `${said ? `<span class="by"><span class="meta">${said}</span></span>` : ""}`
    + `${sets ? `<small class="set">${escapeHtml(say("In {sets}", { sets: counted(sets, "set") }))}</small>` : ""}`
    + `${number ? haveHtml(`fig:${number}`, short, { lists: false, had: Number(model.owned_qty) || 0, wanted: model.wanted === true }) : ""}</div></article>`;
}

/// A set of the library's catalogue (api/_sets.js catalogCard): its number,
/// lower-cased as a list keeps it; "" for anything else.
const catalogueSet = (model) => (isSet(model) && typeof model.library.set === "string"
  && /^\/library\/set\//.test(String(model.library.page || "")) ? model.library.set.toLowerCase() : "");

/// The card for [model] (a card as /api/share and /api/people send one),
/// as HTML.
///
/// [earned]: a designer's page's card (supabase/designers.sql), which leads
/// with what the model earned, builds finished and remixes, then comments
/// and likes, in words, and never its views.
/// [like]: its like is a button (data-like, the model's id), pressed when
/// model.liked; the gallery's script makes it work. Elsewhere it is a count.
/// [eager]: one of the first screen's cards, whose picture is asked for at
/// once and first (fetchpriority) rather than when the browser finds it in
/// view: a lazy picture in the first screen came last (site273).
/// [keep]: a model's card carries Save and your lists (keepHtml), the
/// gallery's; a set of the catalogue always carries Own and your lists.
/// [pick]: this week's pick (/api/share?op=shelves), first on the home
/// page's shelf: Week's pick its first mark, as the gallery's front marks it.
/// [inWords]: a set's own Versions (web/set-page.js): a model somebody
/// modelled and another shares says "Modelled by" them, in words.
/// [sizes]: how wide the page's grid draws the card (FEED_SIZES,
/// GRID_SIZES), so its picture is offered narrower copies (thumbAttrs);
/// none, the whole thumb.
/// [picked]: the gallery's front's pick across the grid (pickParts): Week's
/// pick its first mark, why it is picked and what it is under its maker,
/// and the ways into the studio at its foot.
/// [lead]: a grid's first card drawn large, its best (a person's page,
/// site.css .models.led): the same card, marked .lead.
export function cardHtml(model, { earned = false, like = false, eager = false, keep = false, pick = false, inWords = false,
  sizes = "", picked = null, lead = false } = {}) {
  if (model.figure && typeof model.figure === "object") return figCardHtml(model, { eager });
  const id = String(model.id);
  const name = escapeHtml(model.name);
  const picture = pictureOf(model);
  const data = [`data-id="${escapeHtml(id)}"`, `data-builds="${Number(model.builds) || 0}"`];
  if (earned) data.push(`data-remixes="${Number(model.remixes) || 0}"`, `data-comments="${Number(model.comments) || 0}"`);
  // Over the picture's corner: the week's pick, the Tested mark.
  const marks = [];
  if (picked) {
    marks.push(`<span class="pill new">${escapeHtml(say("Week’s pick"))}</span>`);
    data.push(`data-chosen="${picked.chosen ? "yes" : "no"}"`);
  }
  if (pick) {
    marks.push(`<span class="pill new">${escapeHtml(say("Week’s pick"))}</span>`);
    data.push('data-pick="yes"');
  }
  // A quick build's example, the house's own entry shown first from the
  // week's first minute (api/_prompts.js isExample, oneroom).
  if (model.example === true) {
    marks.push(`<span class="pill new">${escapeHtml(say("Example"))}</span>`);
    data.push('data-example="yes"');
  }
  // Marked Tested: its newest version passed the four tests the app ran
  // as it was published (api/_tested.js), said on hover.
  if (model.tested === true) {
    marks.push(`<span class="pill good tested" title="${escapeHtml(say(TESTED_SAYS))}">✓ ${escapeHtml(say("Tested"))}</span>`);
    data.push('data-tested="yes"');
  }
  // Still being built (supabase/wip.sql): said on its picture, so Newest
  // never passes one off as finished.
  if (model.wip === true) {
    marks.push(`<span class="pill wip" title="${escapeHtml(say("Its designer is still building it, and shares each version"))}">${escapeHtml(say("Work in progress"))}</span>`);
    data.push('data-wip="yes"');
  }
  // A set of the LDraw library: its number, its theme and its year, each
  // where the index knows it.
  const set = isSet(model) ? model.library : null;
  // A set of the catalogue LDraw has a 3D model of (sets364).
  if (set && set.model3d === true) {
    marks.push(`<span class="pill good model3d" title="${escapeHtml(say("LDraw has a 3D model of it, to build in Brickworks"))}">3D</span>`);
    data.push('data-model3d="yes"');
  }
  // Who made it: whoever modelled it, when its sharer shares LDraw's model
  // as it is (the app's Library's model it is: supabase/modelled_by.sql),
  // as words that wrap on a phone's narrow card rather than end in "…";
  // else whoever shares it: their avatar and name, a link to their
  // profile, when they have one shown in public (supabase directory_card's
  // by); else the name they credited it to, as words; else nobody. A
  // version its sharer changed is theirs, and says under it whose model it
  // was changed from: Marc modelled LDraw's model, not their version.
  const by = model.by && typeof model.by === "object" && HANDLE.test(String(model.by.handle || "")) ? model.by : null;
  const modeller = modellerOf(model);
  const changedFrom = changedFromOf(model);
  const sharer = by ? by.name || by.handle : model.author || "";
  // A model somebody shares that a person modelled (a set from LDraw's
  // library, shared by the house): that person leads, as a sharer would,
  // their initial for an avatar, and who shares it is said under it, small
  // (sitebold, 2026-11-23: forty such cards read "Brickworks", the gallery
  // one company's posts). A set's own card names them in words
  // ([inWords]: its page's Versions, sethub), "Modelled by" them.
  const led = modeller && sharer && sharer !== modeller && !inWords;
  const who = led
    ? `<span class="who modeller" data-modelled-by title="${escapeHtml(say("Modelled by {name}", { name: modeller }))}">`
      + `${avatarHtml({ name: modeller }, { size: "small" })}<span>${escapeHtml(modeller)}</span></span>`
    : modeller
    ? `<span class="who" data-modelled-by>${escapeHtml(say("Modelled by {name}", { name: modeller }))}</span>`
    : by
    ? `<a class="who" href="${langAt()}/u/${escapeHtml(by.handle)}">${avatarHtml({ handle: by.handle, name: by.name || by.handle,
      picture: by.picture }, { size: "small" })}`
      + `<span>${escapeHtml(by.name || by.handle)}</span></a>`
    : model.author ? `<span class="who">${escapeHtml(model.author)}</span>` : "";
  const lines = [];
  if (led) lines.push(`<small class="via">${escapeHtml(say("Shared by {name}", { name: sharer }))}</small>`);
  if (changedFrom) {
    lines.push(`<small class="changed-from" data-changed-from>${escapeHtml(say("Changed from LDraw's model by {name}",
      { name: changedFrom }))}</small>`);
  }
  if (set) {
    const said = [set.set, set.theme && themeSaid(set.theme), Number(set.year) ? String(Number(set.year)) : ""].filter(Boolean).join(" · ");
    if (said) lines.push(`<small class="set">${escapeHtml(said)}</small>`);
  }
  if (earned) {
    // Said once there is one, in words: the designer's page counts them.
    const said = [];
    const say = (n, one, many) => { if (Number(n)) said.push(counted(n, one, many)); };
    say(model.builds, "built", "built");
    say(model.remixes, "remix", "remixes");
    say(model.comments, "comment");
    say(model.likes, "like");
    lines.push(`<small>${escapeHtml(said.join(" · "))}</small>`);
  }
  // Signed in with a collection: how much of it is theirs already, from
  // half up; what was counted is on the card whatever it is.
  const theirs = ownedHtml(model.owned);
  if (theirs) lines.push(theirs);
  if (model.owned && Number(model.owned.pieces) >= 1) {
    data.push(`data-owned="${Number(model.owned.have) || 0}/${Number(model.owned.pieces)}"`);
  }
  // What it won in the monthly challenges (supabase/challenges.sql).
  const won = Array.isArray(model.won) ? model.won : [];
  for (const win of won) {
    lines.push(`<small class="won">${escapeHtml(say(win.way === "assistant" ? "Won “{title}”, with the assistant" : "Won “{title}”, by hand",
      { title: String(win.title) }))}</small>`);
  }
  if (won.length) data.push('data-won="yes"');
  // Something to play with: its own motions by name, read from its file
  // as it was published (supabase/motions.sql), played by a button each on
  // its link; else what moves in it, as its app found from its joints
  // (supabase/play.sql), to be taken hold of and moved there. The names
  // are its builder's, marked as theirs in the line (motionsHtml): a title
  // can mark no words of its own, so it says only the page's.
  const moves = Array.isArray(model.moves) ? model.moves.filter((word) => typeof word === "string") : [];
  const motions = Array.isArray(model.motions) ? model.motions.filter((one) => typeof one === "string" && one) : [];
  if (motions.length || moves.length) {
    const title = motions.length ? say(motions.length === 1 ? "Open it and play it" : "Open it and play them")
      : say("Open it and drag what moves, as it was built");
    lines.push(`<small class="moves" title="${escapeHtml(title)}">${escapeHtml(say("Moves:"))} ${motions.length ? motionsHtml(motions, 3)
      : escapeHtml(moves.map((word) => say(word)).join(", "))}</small>`);
    data.push(`data-moves="${escapeHtml(moves.join(","))}"`);
    if (motions.length) data.push(`data-motions="${escapeHtml(motions.join("|"))}"`);
  }
  // Its numbers as icons, each once there is one, on the designer's line:
  // likes (where the like is not a button), builds finished to the last
  // step, once per device (supabase/builds.sql), and comments. Views are
  // never shown or ranked (docs/SOCIAL.md D6).
  // Where the page makes the like a button (the gallery's), the card ends in
  // a row of what people do with a model, as a social site's post does
  // (sitebold, 2026-11-23): Like, its comments and Remix into the studio,
  // each with its count once there is one, then its builds; the picture
  // carries only its marks. No count says 0: sixteen cards of "♡0 💬0 ⑂0"
  // read as a dead site (feedcards, APP_UX13). The row sits at the card's
  // foot (site.css .model .social), level with its neighbours' in a row.
  const social = like && !earned && !set && MODEL_ID.test(id);
  const tallies = earned || social ? "" : (like ? "" : tallyHtml("like", model.likes, "like"))
    + tallyHtml("build", model.builds, "built", "built") + tallyHtml("comment", model.comments, "comment");
  // The like, named with the model: twenty cards' "Like" in a row say which
  // they like.
  const liked = social ? iconButtonHtml({ icon: "like", name: likeName(model.name), count: model.likes, one: "like",
    pressed: model.liked === true, small: true, attrs: `data-like="${escapeHtml(id)}"` }) : "";
  const doing = social ? `<div class="social">${liked}${iconLinkHtml({ icon: "comment", href: `${langAt()}/m/${id}#comments`,
    name: say("Comments on {name}", { name: model.name }), count: model.comments, one: "comment" })}`
    + `${iconLinkHtml({ icon: "remix", href: appAt(`copy=${id}`), studio: true, name: say("Remix {name} in the studio", { name: model.name }),
      count: model.remixes, one: "remix", many: "remixes", attrs: `title="${escapeHtml(say("Remix it: a copy of your own to change, in the studio"))}"` })}`
    + `${tallyHtml("build", model.builds, "built", "built")}</div>` : "";
  // A set of the catalogue: I have it, I want it and your lists, a row at
  // the card's foot (haveHtml, collect1). A model: Save and your lists,
  // over the picture's foot.
  const owned = catalogueSet(model);
  const kept = !owned && keep && !set && MODEL_ID.test(id) ? keepHtml(`model:${id}`, model.name) : "";
  if (owned) lines.push(haveHtml(`set:${owned}`, model.name, { had: Number(model.owned_qty) || 0, wanted: model.wanted === true }));
  return `<article class="model${picked ? " pick-card" : ""}${lead ? " lead" : ""}" ${data.join(" ")}>`
    + `<div class="frame${picture ? "" : " none"}">${picture
      ? `<img ${thumbAttrs(picture, { sizes })} alt="${name}" width="1200" height="630" ${eager
        ? 'loading="eager" fetchpriority="high"' : 'loading="lazy"'} decoding="async">`
      : escapeHtml(say("No picture"))}${marks.length ? `<div class="marks">${marks.join("")}</div>` : ""}${kept}</div>`
    + `<div class="words"><a class="open" href="${escapeHtml(set ? setPageOf(model, id) : `${langAt()}/m/${id}`)}" `
    + `data-press="${set ? "card_set" : "card_model"}"><b title="${name}">${name}</b></a>`
    + `<span class="by">${who}${Number(model.parts) > 0 ? `<span class="parts">${escapeHtml(counted(model.parts, "part"))}</span>` : ""}`
    + `${tallies ? `<small class="acts">${tallies}</small>` : ""}</span>`
    + `${picked ? picked.under : ""}${lines.join("")}${picked ? picked.go : goHtml(model)}${doing}</div></article>`;
}

/// A model's id as a link is built from (api/share.js newId).
const MODEL_ID = /^[A-Za-z0-9]{10}$/;

/// The way into the studio on a model's card, the same wherever the card is
/// (sitewalk 12-10 #7: the home feed offered "Open in the studio", on a
/// phone a bare "Studio", the gallery's pick Build it, Instructions and Open
/// in the studio, a profile's and More by's cards none, so a stranger who
/// learnt Build it in the gallery could not find it on the home page). One:
/// Build it where it has steps to build by, else Open in the studio, in a
/// model page's own words, to its own places (api/share.js: the guided
/// build from step 1; a copy of your own to change). Both on every card
/// made a build post five controls with like, comments and More, a row of
/// buttons more than the card's rule of four (homefix, 12-19); the copy is
/// a press away still, on the model's page and in a post's More (Remix).
/// [primary]: the screen's one yellow (the gallery's pick, featured across
/// the grid); else secondary and small, so a page's own yellow stays its
/// own. "" for anything but a shared model (a set, a figure, the LDraw
/// library's).
export function goLink(model, { primary = false } = {}) {
  const id = String(model?.id ?? "");
  if (!MODEL_ID.test(id)) return "";
  // Named for a press by its verb (web/tally.js): card_build or card_open.
  const link = (href, title, words, verb) => `<a class="cta${primary ? "" : " ghost small"}" ${studioAttrs(href)} `
    + `data-verb="${verb}" data-press="${verb === "build" ? "card_build" : "card_open"}" title="${escapeHtml(title)}">${escapeHtml(words)}</a>`;
  return Number(model.steps) > 1
    ? link(appAt(`view=${id}&build`), say("Build it with real bricks, one step at a time from step 1: no account needed"), say("Build it"), "build")
    : link(appAt(`copy=${id}`), say("Copy it into your own models, to change and make yours"), say("Open in the studio"), "open");
}

/// A card's way into the studio (goLink) in its own row, or "".
export function goHtml(model, { primary = false, className = "go" } = {}) {
  const link = goLink(model, { primary });
  return link ? `<p class="${className}">${link}</p>` : "";
}

/// Whoever modelled [model] when that is not who shares it (the app's
/// Library's model it is: supabase/modelled_by.sql), by name; "" for none,
/// and for a version its sharer changed, which is theirs (sethub).
const modelledOf = (model) => (model && model.modelled_by && typeof model.modelled_by === "object"
  && typeof model.modelled_by.name === "string" ? model.modelled_by : null);
export const modellerOf = (model) => {
  const modelled = modelledOf(model);
  return modelled && modelled.changed !== true ? modelled.name.trim() : "";
};
/// Whose LDraw model a changed version was changed from; "" for any other.
export const changedFromOf = (model) => {
  const modelled = modelledOf(model);
  return modelled && modelled.changed === true ? modelled.name.trim() : "";
};

/// An icon link, an icon button's look (iconButtonHtml): its icon, then its
/// count once there is one; its name and count its label.
function iconLinkHtml({ icon, href, name, count = 0, one = "", many = "", attrs = "", studio = false }) {
  const n = Number(count) || 0;
  return `<a class="icon-btn small" ${studio ? studioAttrs(href) : `href="${escapeHtml(href)}"`} aria-label="${escapeHtml(n ? `${name}, ${counted(n, one, many)}` : name)}"`
    + `${attrs ? ` ${attrs}` : ""}>${iconHtml(icon)}${countHtml(n, false)}</a>`;
}

// When a build was posted, as a card says it: "30 Oct 2026", as the page's
// language writes a date.
const POSTED = new Map();
const posted = (at) => {
  const locale = globalThis.brickworksLang?.code && globalThis.brickworksLang.code !== "en" ? globalThis.brickworksLang.code : "en-GB";
  if (!POSTED.has(locale)) POSTED.set(locale, new Intl.DateTimeFormat(locale, { day: "numeric", month: "short", year: "numeric", timeZone: "UTC" }));
  return POSTED.get(locale).format(at);
};

/// A photo of a real build's address (api/people.js ?op=photo_file). With
/// [card], its copy for the cards (cardSize); without, the whole kept photo.
export const photoSrc = (id, { card = false } = {}) =>
  `/api/people?op=photo_file&id=${encodeURIComponent(String(id))}${card ? "&size=card" : ""}`;

/// A photo's addresses in an API's answer: url, the whole kept photo; card,
/// its copy for the cards.
export const photoUrls = (origin, id) => ({ url: `${origin}${photoSrc(id)}`, card: `${origin}${photoSrc(id, { card: true })}` });

/// The box a photo's copy for the cards covers: a 4:3 card filled at 480 px.
export const CARD_BOX = { width: 480, height: 360 };

/// The size of the copy for the cards of a photo [width] x [height]: just
/// large enough to cover CARD_BOX, its shape kept, never larger than the
/// photo; {width: 0, height: 0} for a photo of no size. api/_photo.js
/// cardOf makes the copy at this size. Pure.
export function cardSize(width, height) {
  const w = Math.floor(Number(width) || 0);
  const h = Math.floor(Number(height) || 0);
  if (w < 1 || h < 1) return { width: 0, height: 0 };
  const scale = Math.min(1, Math.max(CARD_BOX.width / w, CARD_BOX.height / h));
  return { width: Math.max(1, Math.round(w * scale)), height: Math.max(1, Math.round(h * scale)) };
}

/// Each place a photo is drawn: [sizes], how wide (CSS sizes, never
/// narrower than web/site.css and web/directory.css draw it), and where the
/// photo is cut to fill its box (object-fit: cover), [shape], the narrowest
/// that box gets, its width over its height.
export const PHOTO_PLACES = {
  // The gallery's Builds tab (.models in .wrap.wide, a 4:3 frame): 2, 3,
  // then 4 across.
  card: { sizes: "(min-width: 900px) min(25vw, 382px), (min-width: 600px) 34vw, 50vw", shape: 4 / 3 },
  // Under a model's picture (.media-strip .thumb): 96 by 72, 80 by 60 on a phone.
  thumb: { sizes: "96px", shape: 4 / 3 },
  // A model's builds (.build-strip): min(260px, 72vw) by 190.
  strip: { sizes: "min(260px, 72vw)", shape: 1.2 },
  // Who built it, on Designs (.design-builders): min(200px, 60vw) by 140.
  builders: { sizes: "min(200px, 60vw)", shape: 4 / 3 },
  // Columns of builds, each photo whole (.build-grid in .wrap.wide): a
  // person's Builds, Latest.
  columns: { sizes: "(min-width: 716px) min(34vw, 526px), (min-width: 484px) 50vw, 100vw", shape: 0 },
  // The feed (.feed-photo): whole, at most 600 wide.
  feed: { sizes: "min(600px, 100vw)", shape: 0 },
};

/// A photo as [place] draws it: its copy for the cards and the whole
/// photo, each described by how wide it is once cut to the place's shape,
/// so a browser takes the copy only where it is not drawn larger than it
/// is. A [lazy] one's sizes begin "auto", the box itself, where a browser
/// measures it; Chrome reads an eager one's "auto" as the whole window.
/// {src, srcset, sizes, card ("WxH"), whole}: the whole alone for a photo
/// of no size, the copy alone for one no larger than it. Pure.
export function photoPicture(photo, place, { lazy = true } = {}) {
  const { sizes, shape } = PHOTO_PLACES[place];
  const card = photoSrc(photo.id, { card: true });
  const whole = photoSrc(photo.id);
  const width = Math.floor(Number(photo.width) || 0);
  const height = Math.floor(Number(photo.height) || 0);
  const small = cardSize(width, height);
  if (!small.width) return { src: whole, srcset: "", sizes: "", card: "", whole: "" };
  const across = (w, h) => Math.max(1, Math.floor(shape ? Math.min(w, h * shape) : w));
  const near = across(small.width, small.height);
  const far = across(width, height);
  if (far <= near) return { src: card, srcset: "", sizes: "", card: "", whole: "" };
  return { src: card, srcset: `${card} ${near}w, ${whole} ${far}w`, sizes: lazy ? `auto, ${sizes}` : sizes,
    card: `${small.width}x${small.height}`, whole };
}

/// photoPicture's attributes for a page's <img>, escaped.
export function photoAttrs(photo, place, options) {
  const made = photoPicture(photo, place, options);
  return `src="${escapeHtml(made.src)}"` + (made.srcset ? ` srcset="${escapeHtml(made.srcset)}" sizes="${escapeHtml(made.sizes)}" `
    + `data-card="${escapeHtml(made.card)}" data-whole="${escapeHtml(made.whole)}"` : "");
}

/// photoPicture on an <img> made in a browser, after its loading is set.
export function setPhoto(img, photo, place) {
  const made = photoPicture(photo, place, { lazy: img.loading === "lazy" });
  if (made.srcset) {
    img.sizes = made.sizes;
    img.srcset = made.srcset;
    img.dataset.card = made.card;
    img.dataset.whole = made.whole;
  }
  img.src = made.src;
}

// Chrome takes the smaller of two pictures until the screen's pixels pass
// the geometric mean of theirs (Blink's srcset SelectionLogic), so a srcset
// alone still drew a card's copy up to half again its size. Each photo
// photoPicture made is watched as its box changes, and where its copy
// would be drawn larger than it is, given the whole photo, which it keeps.
let sharpening = null;

/// Watch every photo under [root] (an element or the document) as sharpPhotos says.
export function sharpPhotos(root) {
  if (typeof ResizeObserver !== "function" || !root?.querySelectorAll) return;
  sharpening ||= new ResizeObserver((seen) => {
    const dpr = globalThis.devicePixelRatio || 1;
    for (const { target, contentRect } of seen) {
      const [w, h] = String(target.dataset.card || "").split("x").map(Number);
      if (!w || !h || !target.dataset.whole || !contentRect.width) continue;
      if (Math.max((contentRect.width * dpr) / w, (contentRect.height * dpr) / h) <= 1) continue;
      sharpening.unobserve(target);
      target.removeAttribute("srcset");
      target.removeAttribute("sizes");
      target.src = target.dataset.whole;
      delete target.dataset.whole;
    }
  });
  const photos = [...root.querySelectorAll("img[data-whole]")];
  if (root.matches?.("img[data-whole]")) photos.push(root);
  for (const img of photos) sharpening.observe(img);
}

/// A photo of a real build as a card (site.css .build-card), the gallery's
/// Builds tab: the model card's shape, so the tab reads as the gallery
/// does. The photo, cut to the card's 4:3 as a model's picture is and
/// shown whole on its model's page, which the card opens at it; the
/// model's name; who built it, their avatar a link to their profile (or "A
/// builder", with no profile shown); when; and what they said of it. The
/// caller passes ids that are ids: the links are made from them alone.
export function buildCardHtml(photo, { eager = false } = {}) {
  const id = escapeHtml(String(photo.id));
  const model = escapeHtml(String(photo.model));
  const name = String(photo.model_name || say("A model"));
  const by = photo.by && typeof photo.by === "object" && HANDLE.test(String(photo.by.handle || "")) ? photo.by : null;
  const builder = by ? String(by.name || by.handle) : "";
  const who = by
    ? `<a class="who" href="${langAt()}/u/${escapeHtml(by.handle)}">${avatarHtml({ handle: by.handle, name: builder, picture: by.picture },
      { size: "small" })}<span>${escapeHtml(say("Built by {name}", { name: builder }))}</span></a>`
    : `<span class="who">${escapeHtml(say("Built by a builder"))}</span>`;
  const at = Date.parse(String(photo.at || ""));
  const when = Number.isFinite(at)
    ? `<time class="when" datetime="${escapeHtml(new Date(at).toISOString())}">${escapeHtml(posted(at))}</time>` : "";
  return `<article class="model build-card" data-id="${id}" data-model="${model}">`
    + `<div class="frame"><img ${photoAttrs(photo, "card", { lazy: !eager })} `
    + `alt="${escapeHtml(builder ? say("A build of {name} by {builder}", { name, builder }) : say("A build of {name}", { name }))}" `
    + `width="${Number(photo.width) || 4}" height="${Number(photo.height) || 3}" ${eager
      ? 'loading="eager" fetchpriority="high"' : 'loading="lazy"'} decoding="async"></div>`
    + `<div class="words"><a class="open" href="${langAt()}/m/${model}#photo-${id}"><b title="${escapeHtml(name)}">${escapeHtml(name)}</b></a>`
    + `<span class="by">${who}${when}</span>`
    + `${photo.words ? `<q class="said">${escapeHtml(photo.words)}</q>` : ""}</div></article>`;
}

/// buildCardHtml's card as an element, in a browser.
export function buildCard(photo, options) {
  const made = document.createElement("template");
  made.innerHTML = buildCardHtml(photo, options);
  return document.importNode(made.content.firstElementChild, true);
}

/// A collection's cover: up to four of its models' pictures kept wide, or
/// what it waits for (site.css .mosaic). [eager]: in the first screen,
/// asked at once and first (a lazy one came last). The server's pages draw
/// it too (api/_lists.js, a collection's page).
export function mosaicHtml(pictures, { eager = false } = {}) {
  return `<div class="mosaic n${pictures.length}">${pictures.length ? pictures.map((src) =>
    `<img src="${escapeHtml(src)}" alt="" width="1200" height="630" ${eager ? 'loading="eager" fetchpriority="high"'
      : 'loading="lazy"'} decoding="async">`).join("")
    : `<span>${escapeHtml(say("No pictures yet"))}</span>`}</div>`;
}

// A model's or a set's picture as a collection's cover has it (api/_lists.js
// coversOf, pictureOf): only such an address is drawn.
const COVER = /^\/(?:m\/[A-Za-z0-9]{10}\.(?:webp|png)(?:\?v=[a-z0-9]+)?|library\/set\/[A-Za-z0-9][A-Za-z0-9.-]{0,29}\.(?:webp|jpg)|library\/[a-z]{2,8}-[A-Za-z0-9_-]{1,120}\.webp)$/;

/// A public collection as a card (site.css .collection-card), the gallery's
/// Collections tab: the model card's shape, so the tab reads as the gallery
/// does. Its cover in the frame, up to four of its models' pictures; its
/// name, a link to its page; whose, their avatar a link to their profile;
/// how many models, and followers once there is one; and Follow, which
/// web/follow.js shows once it knows who is asking (not inside the link: a
/// button in a link is neither). The caller passes an id that is one: the
/// links are made from it alone.
export function collectionCardHtml(list, { eager = false } = {}) {
  const id = escapeHtml(String(list.id));
  const at = langAt();
  const name = escapeHtml(String(list.name || ""));
  const covers = (Array.isArray(list.covers) ? list.covers : []).filter((src) => COVER.test(String(src))).slice(0, 4);
  const by = list.by && typeof list.by === "object" && HANDLE.test(String(list.by.handle || "")) ? list.by : null;
  const who = by
    ? `<a class="who" href="${at}/u/${escapeHtml(by.handle)}">${avatarHtml({ handle: by.handle, name: by.name || by.handle,
      picture: by.picture }, { size: "small" })}<span>${escapeHtml(by.name || by.handle)}</span></a>`
    : "";
  const followers = Number(list.followers) || 0;
  return `<article class="model collection-card" data-id="${id}">`
    + `<div class="frame">${mosaicHtml(covers, { eager })}</div>`
    + `<div class="words"><a class="open" href="${at}/c/${id}"><b title="${name}">${name}</b></a>`
    + `<span class="by">${who}<span class="parts">${escapeHtml(listCount(list))}</span>`
    + `<span class="parts" data-list-followers="${id}"${followers ? "" : " hidden"}>${escapeHtml(counted(followers, "follower"))}</span></span>`
    + `<p class="follow-line"><button type="button" class="cta ghost small follow" data-follow-list="${id}" hidden>${escapeHtml(say("Follow"))}</button>`
    + `<span class="said" role="status"></span></p></div></article>`;
}

/// How many a list holds as its card says it: "3 sets, 2 models", each once
/// there is one; "1 model" for a list of models alone, as before.
export function listCount(list) {
  const sets = Number(list.sets) || 0;
  const models = list.models === undefined ? Number(list.count) || 0 : Number(list.models) || 0;
  return [sets ? counted(sets, "set") : "", models || !sets ? counted(models, "model") : ""].filter(Boolean).join(", ");
}

/// collectionCardHtml's card as an element, in a browser.
export function collectionCard(list, options) {
  const made = document.createElement("template");
  made.innerHTML = collectionCardHtml(list, options);
  return document.importNode(made.content.firstElementChild, true);
}

/// How many of a list's cards are its first screen's, drawn [eager]: two
/// rows of six on a wide window, two of five and more at 1280, six rows of
/// two on a phone (site277's grid: 2 to 6 a row). The gallery counts the
/// places on its own first screen instead (18 at 1920, three rows of six).
export const FIRST_SCREEN = 12;

/// A card's skeleton (site.css .skeleton-card): the card's frame and its
/// words as bars, in a card's place until the list it stands for comes.
/// Not a .model: nothing that counts the cards counts it. The pages hold
/// it in their HTML (gallery, index, profile and feed), each copy this
/// markup: tools/web/card_check.mjs fails one that is not.
export function skeletonHtml() {
  return '<div class="skeleton-card skeleton" aria-hidden="true"><div class="frame"></div><div class="words">'
    + '<span class="bone wide"></span><span class="bone"></span><span class="bone short"></span><span class="bone tiny"></span></div></div>';
}

/// The card for [model] as an element, in a browser: cardHtml's markup,
/// made this page's own. A template's content belongs to a document of its
/// own with no window, where a picture never loads and decode() refuses:
/// the landing page's strip waited on its cards' pictures before showing,
/// and stayed hidden with all seven refused (walk180, 2026-10-23).
///
/// Once a card is made here, the page's quiet marks are said again
/// whenever cards come onto the page, before it is drawn (quietPage): the
/// landing page's strip puts its cards in only once their pictures have
/// decoded, frames after they were made.
export function modelCard(model, options) {
  const made = document.createElement("template");
  made.innerHTML = cardHtml(model, options);
  if (!watching) {
    watching = true;
    new MutationObserver((changes) => {
      if (changes.some((change) => [...change.addedNodes].some((node) => node.nodeType === 1
        && (node.matches(".model") || node.querySelector(".model"))))) quietPage();
    }).observe(document.body, { childList: true, subtree: true });
  }
  // Own, Save and your lists on it: their behaviour, asked for once, by
  // the first card that has them (web/keep.js; a server page names it).
  if (!keeping && made.content.querySelector("[data-keep]")) {
    keeping = true;
    import("/keep.js").catch(() => { keeping = false; });
  }
  return document.importNode(made.content.firstElementChild, true);
}
let watching = false;
let keeping = false;

/// A week, as the pick's week is counted: the past seven days.
const WEEK_MS = 7 * 24 * 3600 * 1000;

/// "24 Oct", or "24 Oct 2025" in another year: the day a model was shared,
/// as the page's language writes it.
function sharedOn(at) {
  const lang = globalThis.document?.documentElement?.lang || globalThis.brickworksLang?.code || "en";
  const year = new Date(at).getUTCFullYear() === new Date().getUTCFullYear() ? {} : { year: "numeric" };
  return new Intl.DateTimeFormat(lang && lang !== "en" ? lang : "en-GB", { day: "numeric", month: "short", timeZone: "UTC", ...year })
    .format(at);
}

/// Why the pick is the pick, in a line of only what is true of it: what
/// its week was; with nothing done with it this week, that it is new this
/// week (listed in the past seven days, as gallery_week counts a week),
/// else the day it was shared; and that the site's owner chose it. A
/// quiet week's pick is often older: the cron kept a cactus of 24 Oct
/// for the week of 23 Nov, and this said "New this week, and Tested"
/// (weekpick, 2026-11-28).
export function whyPicked(pick, now = Date.now()) {
  const times = (n) => (n === 1 ? say("once") : n === 2 ? say("twice") : say("{n} times", { n: number(n) }));
  const week = pick.week || {};
  const said = [];
  if (week.builds) said.push(say("built {times} this week", { times: times(week.builds) }));
  if (week.remixes) said.push(say("remixed {times} this week", { times: times(week.remixes) }));
  const listed = Date.parse(String(pick.model?.listed_at || ""));
  if (!said.length && Number.isFinite(listed)) {
    if (now - listed <= WEEK_MS) said.push(week.tested ? say("new this week, and Tested") : say("new this week"));
    else said.push(week.tested ? say("shared {day}, and Tested", { day: sharedOn(listed) }) : say("shared {day}", { day: sharedOn(listed) }));
  }
  const line = said.join(", ");
  if (pick.chosen) return line ? `${say("Chosen by Brickworks")} · ${line}` : say("Chosen by Brickworks");
  return line ? line[0].toUpperCase() + line.slice(1) : "";
}

/// Why the owner picked it, in their words (supabase/pick_notes.sql,
/// oneroom; community1's item 4: recognition by a person, with a reason):
/// the same quote on the pick's card, the home's post, its page and its
/// maker's profile, [className] its place's. "" for no note: the rule's
/// pick says only its why line. Every word escaped.
export function pickNoteHtml(note, { className = "pick-note", lead = "" } = {}) {
  const words = typeof note === "string" ? note.replace(/\s+/g, " ").trim().slice(0, 400) : "";
  if (!words) return "";
  return `<blockquote class="${escapeHtml(className)}" data-pick-note>${lead ? `<p class="pick-note-lead">${lead}</p>` : ""}`
    + `<p>“${escapeHtml(words)}”</p><footer>${escapeHtml(say("Why Brickworks picked it this week"))}</footer></blockquote>`;
}

/// What the pick is, in one quiet line under its words: its kind as the
/// kinds' pills name it ([kindSaid], the pill's words for a kind's id),
/// its steps, and what moves ("Town and buildings · 81 steps · Moves:
/// doors"); "" for none of them.
export function pickFacts(model, kindSaid = () => "") {
  const said = [];
  const kind = model.kind ? kindSaid(String(model.kind)) : "";
  if (kind) said.push(kind);
  if (Number(model.steps) > 1) said.push(counted(Number(model.steps), "step"));
  const moves = Array.isArray(model.moves) ? model.moves.filter((one) => typeof one === "string" && one) : [];
  if (moves.length) said.push(`${say("Moves:")} ${moves.slice(0, 2).map((one) => say(one)).join(", ")}`);
  return said.join(" · ");
}

/// This month's challenge in one line over the gallery's cards (web/models.js
/// sayChallenge, supabase/challenges.sql): the one open now, or the next to
/// open, its title a link to it; the same in the page as served
/// (tools/web/home_shelf.mjs, seo2), so it is there before the pick under
/// it and never pushes it down. [tests]: a probe's page, which links the
/// challenge's tests copy.
export function challengeLineHtml(challenge, { tests = false } = {}) {
  const lang = globalThis.document?.documentElement?.lang || globalThis.brickworksLang?.code || "en";
  const day = (iso) => new Intl.DateTimeFormat(lang === "en" ? "en-GB" : lang, { day: "numeric", month: "long", timeZone: "UTC" })
    .format(new Date(`${String(iso).slice(0, 10)}T00:00:00Z`));
  const title = challengeSaid(challenge, "title");
  const link = `<a href="${escapeHtml(`${langAt()}/challenge${tests ? "?tests=1" : ""}`)}"${title.lang}>${escapeHtml(title.text)}</a>`;
  return challenge.state === "open"
    ? `${escapeHtml(say("This month’s challenge: "))}${link}${escapeHtml(say(", open until {day}. Enter a model of yours, or vote.", { day: day(challenge.ends_on) }))}`
    : `${escapeHtml(say("The next challenge: "))}${link}${escapeHtml(say(", opens on {day}.", { day: day(challenge.starts_on) }))}`;
}

/// The gallery's front's pick, drawn across the grid (cardHtml [picked]),
/// the same in the browser (web/models.js drawShelves) and in the page as
/// served (tools/web/home_shelf.mjs, seo2: its picture the first screen's
/// largest, there before the list is asked): {chosen, under, go}. [model]
/// is the pick's model with the list's own word on it; [kindSaid] as
/// pickFacts. Featured across the grid's width (sitebold, 2026-11-23): its
/// picture large, and the way into the studio every model's card has
/// (goLink), the screen's yellow here alone: "Open in Brickworks"
/// told a newcomer on Brickworks nothing (sitewalk2), and its Instructions
/// beside them made the gallery's card unlike every other (sitewalk 12-10
/// #7; the steps page is a model page's Steps tab's). Its own words and
/// what it is under why it is picked, so its half of the row says
/// something (uxaudit7: half of it was blank under the why).
export function pickParts(pick, model = pick.model, kindSaid = () => "", now = Date.now()) {
  const words = String(pick.model?.description || "").trim();
  const facts = pickFacts(pick.model || model, kindSaid);
  return {
    chosen: Boolean(pick.chosen),
    under: `<p class="why">${escapeHtml(whyPicked(pick, now))}</p>`
      + pickNoteHtml(pick.chosen ? pick.note : "")
      + (words ? `<p class="pick-about">${escapeHtml(words)}</p>` : "")
      + (facts ? `<p class="pick-facts">${escapeHtml(facts)}</p>` : ""),
    go: goHtml({ ...model, steps: pick.model?.steps ?? model.steps }, { primary: true, className: "pick-go" }),
  };
}

// ---------------------------------------------------------------------------
// What a model is based on (api/_bases.js, docs/SOCIAL.md section 7, item 5).

/// How a model is based on something, as its line begins.
export const HOWS = { alternate: "An alternate build of", changed: "Changed from", inspired: "Inspired by" };
// Each line whole, in the page's language.
const HOW_SET = { alternate: "An alternate build of {set}", changed: "Changed from {set}", inspired: "Inspired by {set}" };
const HOW_MODEL = { alternate: "An alternate build of {model}", changed: "Changed from {model}", inspired: "Inspired by {model}" };

/// A model's lines under its remix line, one a thing it is based on: "An
/// alternate build of set 6080-1 King's Castle", "Changed from “A castle”
/// by Someone (CC BY 4.0)". "" for none. Every word escaped. An alternate
/// build of a set says what the count found (altbuilds, api/_alts.js): with
/// [share] ({have, pieces}) ": every part from the set" or ": 97% from the
/// set"; with [short] (its designer's own answer alone) how many of its
/// parts the set does not hold.
export function basedHtml(said) {
  if (!said.length) return "";
  const filled = (english, name, html) => escapeHtml(say(english)).replace(`{${name}}`, html);
  const counted_ = (one) => {
    if (one.how !== "alternate" || !one.set) return "";
    if (Number(one.short) > 0) {
      return ` <span class="alt-short" data-short="${Number(one.short)}">${escapeHtml(say("(uses {parts} not in the set)",
        { parts: counted(Number(one.short), "part") }))}</span>`;
    }
    const share = one.share;
    if (!share || !(share.pieces > 0)) return "";
    return escapeHtml(share.have >= share.pieces ? say(": every part from the set")
      : say(": {n}% from the set", { n: percentOf(share.have, share.pieces) }));
  };
  const line = (one) => (one.set
    ? filled(HOW_SET[one.how], "set", `<a href="${escapeHtml(one.href)}">${escapeHtml(say("set {set}", { set: one.name ? `${one.set} ${one.name}` : one.set }))}</a>`)
      + counted_(one)
    : filled(HOW_MODEL[one.how], "model", `<a href="${escapeHtml(one.href)}" rel="nofollow ugc noopener">“${escapeHtml(one.name)}”</a>`)
      + `${one.author ? ` ${escapeHtml(say("by {name}", { name: one.author }))}` : ""}${one.licence ? ` (${escapeHtml(one.licence)})` : ""}`);
  return `<ul class="from based-on" id="based-on" aria-label="${escapeHtml(say("What it is based on"))}">`
    + `${said.map((one) => `<li data-how="${one.how}">${line(one)}</li>`).join("")}</ul>`;
}

// ---------------------------------------------------------------------------
// Built from a real set, counted (altbuilds, api/_alts.js).

/// A share as a page says it: whole percent, never 100 short of every piece
/// (199 of 200 is 99%). api/_alts.js percentOf is this one.
export function percentOf(have, pieces) {
  if (!(pieces > 0)) return 0;
  if (have >= pieces) return 100;
  return Math.min(99, Math.floor((100 * have) / pieces));
}

/// A set as an alternate build's line names it: its number without the
/// "-1" every first version has, and its name ("31009 Small Cottage").
export const setTitle = (set, name) => `${String(set).replace(/-1$/, "")}${name ? ` ${name}` : ""}`;

/// Sets one after another in words: "A and B", "A, B and C".
function andSaid(parts) {
  if (parts.length < 2) return parts[0] || "";
  return say("{first} and {last}", { first: parts.slice(0, -1).join(", "), last: parts[parts.length - 1] });
}

/// A model's line under its credit, from what was counted ([said]:
/// api/_alts.js altSaid, each set with {set, name, href}): "An alternate
/// build of 31009 Small Cottage: every part from the set", "An alternate
/// build of 42115 and 42054", "97% from 31009 Small Cottage"; each set
/// linking its page. "" for none.
export function altHtml(said) {
  if (!said || !Array.isArray(said.sets) || !said.sets.length || !(said.pieces > 0)) return "";
  const link = (one) => `<a href="${escapeHtml(one.href)}">${escapeHtml(setTitle(one.set, one.name))}</a>`;
  const mark = "\u0000";
  const fill = (words, html) => escapeHtml(words).split(mark).join(html);
  let line;
  if (said.how === "whole") line = fill(say("An alternate build of {set}: every part from the set", { set: mark }), link(said.sets[0]));
  // A version of the set itself (sethub): its own LDraw model, published.
  else if (said.how === "version") line = fill(say("A version of LEGO® set {set}", { set: mark }), link(said.sets[0]));
  else if (said.how === "group") {
    const names = said.sets.map((_, at) => `${mark}${at}${mark}`);
    line = escapeHtml(say("An alternate build of {sets}", { sets: andSaid(names) }))
      .replace(new RegExp(`${mark}(\\d)${mark}`, "g"), (_, at) => link(said.sets[Number(at)]));
  } else {
    line = fill(say("{n}% from {set}", { n: percentOf(said.sets[0].have, said.pieces), set: mark }), link(said.sets[0]));
  }
  return `<p class="from alt-build" id="alt-build" data-alt="${escapeHtml(said.how)}">${line}</p>`;
}

/// How a card on a set's page is built from the set (api/_bases.js altCard),
/// in a few words under it: "Every part from this set", "With 6111 and
/// 8186", "97% of its parts from this set", or how its designer says it is
/// based on it. "" for none.
export function altCardSaid(alt, based) {
  if (alt && alt.pieces > 0) {
    if (alt.role === "group" && Array.isArray(alt.with) && alt.with.length) {
      return say("{n}% from this set, the rest from {sets}", { n: percentOf(alt.have, alt.pieces),
        sets: andSaid(alt.with.map((one) => setTitle(one.set))) });
    }
    if (alt.have >= alt.pieces) return say("Every part from this set");
    return say("{n}% of its parts from this set", { n: percentOf(alt.have, alt.pieces) });
  }
  if (based === "alternate") return say("An alternate build of it");
  if (based === "changed") return say("Changed from it");
  if (based === "inspired") return say("Inspired by it");
  return "";
}

// ---------------------------------------------------------------------------
// @mentions in a comment (api/_comments.js, docs/SOCIAL.md section 7, item 6).

/// @handle in a comment's words: a handle as people.sql allows one, not
/// inside a word or an address (ada@example.org names nobody), and not run
/// on into more of one.
const MENTION = /(^|[^A-Za-z0-9_.@/-])@([A-Za-z0-9][A-Za-z0-9-]{1,22}[A-Za-z0-9])(?![A-Za-z0-9_-])/g;

/// The handles [text] names, lower case, each once, in the order named.
export function mentionsIn(text) {
  const found = [];
  for (const match of String(text || "").matchAll(MENTION)) {
    const handle = match[2].toLowerCase();
    if (!handle.includes("--") && !found.includes(handle)) found.push(handle);
  }
  return found;
}

/// [text] in pieces for a page to draw: a string for words, and
/// {handle, name, at} for each @handle that is one of [mentions] (whom the
/// server told), [at] as it was typed. A handle nobody was told of stays
/// words.
export function mentionPieces(text, mentions) {
  const told = new Map((mentions || []).filter((one) => one && one.handle).map((one) => [String(one.handle), one]));
  const pieces = [];
  let from = 0;
  const words = String(text || "");
  for (const match of told.size ? words.matchAll(MENTION) : []) {
    const one = told.get(match[2].toLowerCase());
    if (!one) continue;
    const start = match.index + match[1].length;
    if (start > from) pieces.push(words.slice(from, start));
    pieces.push({ handle: one.handle, name: one.name || one.handle, at: words.slice(start, start + 1 + match[2].length) });
    from = start + 1 + match[2].length;
  }
  if (from < words.length) pieces.push(words.slice(from));
  return pieces;
}

// ---------------------------------------------------------------------------
// A comment pinned to a part (partpins, 2026-11-23, api/_comments.js,
// supabase/comment_pins.sql): which part of a version it is on, and which
// part of another version it is on there. The one rule the model's page,
// its 3D view, the server and the app (src/net/pin_place.gd, the same
// numbers) all keep, held to real models' version pairs by
// tests/test_partpins.py (tools/pin_pairs.mjs).
//
// A pin keeps the part as the file had it on the version it was made on:
// its number, its colour, where it stood (at, LDraw's coordinates, LDU),
// how it was turned (turn, pinTurn's), its place in the file (section and
// line), where the other parts of its number and colour stood within
// PIN.near of it (near; full false when there were more than PIN.most), and
// which parts of another number or colour stood where it stood (with: a
// window's glass in its frame). Shown on a version, it is on:
//   - the part of its number and colour standing where it stood (within
//     PIN.slack), turned as it was where others of its kind stood there too
//     (a ring of curved parts about one point): the same part;
//   - else, when nothing new stands there and every one of its neighbours
//     of its kind is still where it was, the one part of its number and
//     colour within PIN.reach of it that was not one of them: the part
//     moved since;
//   - else on no part. Then it is listed as said on its version, never on
//     a part it was not made on: a part recoloured, swapped, taken off, or
//     moved beside another of its kind that moved too.

export const PIN = { slack: 2, reach: 20, near: 24, most: 48, turned: 0.05 };

/// A part's number as the rule compares two: lower case, without a folder
/// or ".dat".
export function pinPart(id) {
  return String(id ?? "").trim().toLowerCase().replace(/\\/g, "/").replace(/^.*\//, "").replace(/\.(dat|ldr)$/, "");
}

const apart = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]);
const kindOf = (one) => `${pinPart(one.part)} ${Number(one.colour)}`;

/// How a part is turned, as a pin keeps it: LDraw's nine numbers (a b c d e
/// f g h i, a row at a time), each column made a unit, and a mirrored part's
/// first column turned back (as the 3D view's scene keeps it, api/_parts.js
/// placeOf), each to four places. Null for nine that are not numbers.
export function pinTurn(nine) {
  if (!Array.isArray(nine) || nine.length !== 9 || !nine.every((v) => Number.isFinite(Number(v)))) return null;
  const r = nine.map(Number);
  for (let c = 0; c < 3; c += 1) {
    const n = Math.hypot(r[c], r[3 + c], r[6 + c]) || 1;
    for (let k = 0; k < 3; k += 1) r[k * 3 + c] /= n;
  }
  const det = r[0] * (r[4] * r[8] - r[5] * r[7]) - r[1] * (r[3] * r[8] - r[5] * r[6]) + r[2] * (r[3] * r[7] - r[4] * r[6]);
  if (det < 0) for (const k of [0, 3, 6]) r[k] = -r[k];
  return r.map((v) => Math.round(v * 1e4) / 1e4 + 0);
}

/// pinTurn's of a turn as the 3D view's scene keeps it: a unit quaternion
/// [x, y, z, w] in the app's axes, LDraw's turned by diag(1, -1, -1).
export function pinTurnOfQuaternion(q) {
  const [x, y, z, w] = q.map(Number);
  const m = [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w),
    2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w),
    2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)];
  const f = [1, -1, -1];
  return pinTurn(m.map((v, k) => v * f[Math.floor(k / 3)] * f[k % 3]));
}

const sameTurn = (a, b) => !a || !b || a.every((v, k) => Math.abs(v - b[k]) <= PIN.turned);

/// Where [pin] is among [bricks] ([{part, colour, at, turn}], a version's
/// parts, at in LDraw's coordinates, turn pinTurn's or none): {index,
/// moved}, or null for on none.
export function pinPlace(pin, bricks) {
  if (!pin || !Array.isArray(pin.at) || pin.at.length !== 3 || !Array.isArray(bricks)) return null;
  const at = pin.at.map(Number);
  if (!at.every(Number.isFinite)) return null;
  const kind = kindOf(pin);
  const near = (Array.isArray(pin.near) ? pin.near : []).filter((p) => Array.isArray(p) && p.length === 3);
  // Others of its kind where it stood: then only its turn tells it apart.
  const twins = near.some((p) => apart(p, at) <= PIN.slack);
  const turn = Array.isArray(pin.turn) && pin.turn.length === 9 ? pin.turn : null;
  const beside = new Set((Array.isArray(pin.with) ? pin.with : []).map((one) => kindOf({ part: one?.[0], colour: one?.[1] })));
  let kept = -1;
  let keptOff = Infinity;
  let other = false;
  const same = [];
  for (let i = 0; i < bricks.length; i += 1) {
    const one = bricks[i];
    if (!one || !Array.isArray(one.at)) continue;
    const off = apart(one.at, at);
    const alike = kindOf(one) === kind;
    if (off <= PIN.slack) {
      if (!alike) {
        if (!beside.has(kindOf(one))) other = true;
      } else if ((!twins || sameTurn(turn, one.turn)) && off < keptOff) {
        kept = i;
        keptOff = off;
      }
    }
    if (alike && off <= PIN.near + PIN.slack) same.push(i);
  }
  if (kept >= 0) return { index: kept, moved: false };
  if (other || twins || pin.full === false) return null;
  for (const p of near) if (!same.some((i) => apart(bricks[i].at, p) <= PIN.slack)) return null;
  const moved = same.filter((i) => {
    const off = apart(bricks[i].at, at);
    return off > PIN.slack && off <= PIN.reach && !near.some((p) => apart(bricks[i].at, p) <= PIN.slack);
  });
  return moved.length === 1 ? { index: moved[0], moved: true } : null;
}

/// The pin for the part [index] of [bricks] (a version's parts, each
/// {part, colour, at, turn, section, line}): its number, colour, place,
/// turn and line, where the others of its kind stood near it, and what else
/// stood where it stood.
export function pinOf(bricks, index) {
  const one = bricks[index];
  const near = [];
  const beside = new Map();
  const round = (p) => p.map((v) => Math.round(v * 100) / 100 + 0);
  for (let i = 0; i < bricks.length; i += 1) {
    const other = bricks[i];
    if (i === index || !other) continue;
    const off = apart(other.at, one.at);
    if (kindOf(other) === kindOf(one)) {
      if (off <= PIN.near) near.push(round(other.at));
    } else if (off <= PIN.slack && beside.size < 16) {
      beside.set(kindOf(other), [String(other.part), Number(other.colour)]);
    }
  }
  near.sort((a, b) => apart(a, one.at) - apart(b, one.at));
  return { part: String(one.part), colour: Number(one.colour), at: round(one.at), turn: one.turn || null,
    section: String(one.section ?? ""), line: Number(one.line) || 0, near: near.slice(0, PIN.most),
    full: near.length <= PIN.most, with: [...beside.values()] };
}

/// A part's name said after "the", its size written as the app writes one
/// (PinPlace.part_said, PartWords.english; words2: "2 × 4" here, "2×4" on
/// its tile): "2×4 brick" for a plain "Brick  2 x  4" (a kind and its
/// size, as LDraw names the common ones), else its name, LDraw's marks and
/// padding out and each "x" between two numbers a "×". "" for none.
export function partSaid(name) {
  const named = String(name ?? "").trim().replace(/^[=~_|]+/, "").trim().replace(/\s+/g, " ")
    .replace(/(\d)\s*[x×]\s*(?=\d)/gi, "$1×").replaceAll("Slope Brick ", "Slope ");
  const plain = /^(brick|plate|tile|slope|panel|wedge plate|round brick|round plate|round tile)\s+(\d+(?:×\d+){1,2})$/i
    .exec(named);
  return plain ? `${plain[2]} ${plain[1].toLowerCase()}` : named;
}

/// Where a pinned comment is, in words: "on the 2×4 brick, step 12",
/// "on the 2×4 brick", "on a part, step 12", with [name] the part's name
/// (the page's or the app's, partSaid's) or "" while it is not known.
export function pinSaid(name, step) {
  const part = partSaid(name);
  if (part && step) return say("on the {part}, step {step}", { part, step });
  if (part) return say("on the {part}", { part });
  return step ? say("on a part, step {step}", { step }) : say("on a part");
}
