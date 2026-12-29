// A month's or a week's challenge page drawn into the HTML the server sends
// (seorender, 2026-12-27). Before this, /challenge?id=N was the hub's file
// with the challenge's own head: before any script its h1 said "This month's
// challenge" and its brief was two grey bars, so a crawler that runs no
// script (and a link's preview, and a reader with scripts off) read nothing
// of the challenge. Now the page says what web/challenge.js draws:
//
//   - the head as the script draws it for a visitor (no sign-in, the
//     assistant off, as every browser starts): its status, its title as the
//     h1, its brief, the week or month beside it, its rules in words, the
//     way in, its days and countdown, its numbers. It is shown at once
//     (<html data-drawn>): the script then draws the same words in the same
//     places, so nothing moves (tools/web/challenge_drawn_check.mjs compares
//     the two, box by box);
//   - its entries as the gallery's cards (web/card.js cardHtml, the file the
//     script draws them with), each a link to its model's page with its
//     name, maker and picture; a week's template as a card of its own; how
//     it works. These are kept unseen until the script has drawn them again
//     (challenge.html), as before, should a signed-in visitor's differ
//     (their vote, their own entry): with scripts off they are shown;
//   - its structured data: a BreadcrumbList (the crumbs it shows) and the
//     challenge as an Event online (its days, its page as the place, its
//     brief, its picture, the entries it shows as the works it features).
//
// Pure: the answer is op=challenge&id=N's for a visitor (api/_challenges.js
// challengeAnswer), the words the page's (inLanguage), [now] the moment it
// is drawn. Names were typed by strangers: every one is escaped.
import { cardHtml, challengeSaid, counted, escapeHtml, iconHtml, langAt, number, rangeSaid, rulesSaid, say } from "./_card.js";
import { PAGE_SIZE } from "./_pager.js";

const ID = /^[A-Za-z0-9]{10}$/;
// The groups a visitor is shown: built by hand alone until they turn the
// assistant on (web/kit.js assistantOn, challenge.js WAYS).
const WAYS = ["hand"];
const VOID = new Set(["img", "input", "br", "hr", "meta", "link", "source"]);

// ---------------------------------------------------------------------------
// The page's elements, found by their ids.

/// [html]'s element of id [id]: where its start tag begins and ends, where
/// its end tag begins (its children between, nested ones of its own name
/// counted), or null.
function element(html, id) {
  const found = new RegExp(`<([a-z][a-z0-9]*)\\b[^>]*?\\sid="${id}"[^>]*>`).exec(html);
  if (!found) return null;
  const name = found[1];
  const start = found.index;
  const open = start + found[0].length;
  if (VOID.has(name)) return { start, open, close: open, tag: found[0] };
  const tags = new RegExp(`<(/?)${name}\\b[^>]*>`, "g");
  tags.lastIndex = open;
  let depth = 1;
  for (let one = tags.exec(html); one; one = tags.exec(html)) {
    depth += one[1] ? -1 : 1;
    if (!depth) return { start, open, close: one.index, tag: found[0] };
  }
  return null;
}

/// A start tag with [attrs] set: a string the value, true the attribute
/// bare, false or null taken out.
function withAttrs(tag, attrs) {
  let made = tag;
  for (const [name, value] of Object.entries(attrs)) {
    made = made.replace(new RegExp(`\\s${name}(?:="[^"]*")?(?=[\\s>])`), "");
    if (value === false || value === null || value === undefined) continue;
    made = made.replace(/>$/, `${value === true ? ` ${name}` : ` ${name}="${escapeHtml(value)}"`}>`);
  }
  return made;
}

/// [html] with element [id]'s attributes [attrs] set and its children
/// [inner] (HTML; undefined keeps them).
function edit(html, id, { attrs = {}, inner } = {}) {
  const at = element(html, id);
  if (!at) return html;
  return html.slice(0, at.start) + withAttrs(at.tag, attrs) + (inner === undefined ? html.slice(at.open, at.close) : inner)
    + html.slice(at.close);
}

const show = (html, id, shown = true) => edit(html, id, { attrs: { hidden: !shown } });

/// [challenge]'s [field] as the script puts it in an element: its text, and
/// lang="en" while it is English on a page in another language.
function said(challenge, field) {
  const words = challengeSaid(challenge, field);
  return { inner: escapeHtml(words.text), attrs: { lang: words.lang ? "en" : null }, text: words.text };
}

/// [words] (said) as HTML, each {name} in them [parts][name] (HTML).
function sayHtml(words, parts) {
  return words.split(/(\{\w+\})/).map((piece) => {
    const name = /^\{(\w+)\}$/.exec(piece)?.[1];
    return name && parts[name] !== undefined ? parts[name] : escapeHtml(piece);
  }).join("");
}

// ---------------------------------------------------------------------------
// Days, as the script says them (challenge.js).

const codeOf = () => (/^(?:de|fr|es)$/.test(globalThis.brickworksLang?.code || "") ? globalThis.brickworksLang.code : "en");
const startOf = (iso) => Date.parse(`${String(iso).slice(0, 10)}T00:00:00Z`);
const endOf = (iso) => startOf(iso) + 86400000;
const dayFormat = () => new Intl.DateTimeFormat(codeOf() === "en" ? "en-GB" : codeOf(), { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" });
const dayOf = (iso) => dayFormat().format(startOf(iso));
const daysOf = (from, to) => rangeSaid(dayFormat(), startOf(from), startOf(to));

const roundOf = (c) => (c.state === "open" && c.rounds ? c.round || "entries" : c.state);
const entering = (c) => c.state === "open" && (!c.rounds || roundOf(c) === "entries");
const voting = (c) => c.state === "open" && (!c.rounds || roundOf(c) === "vote");
const votable = (c, entry) => voting(c) && (!c.rounds || entry.shortlisted === true);
const all = (c) => (c.groups || []).flatMap((one) => (one.entries || []).filter((entry) => ID.test(String(entry.id))));
const shownGroups = (c) => (c.groups || []).filter((one) => WAYS.includes(one.way));
const pageOf = (id, tests) => `${langAt()}/challenge?id=${id}${tests ? "&tests=1" : ""}`;

/// The countdown to [target] at [now], as challenge.js countdown() draws it:
/// its four boxes and its label, [words](time).
function countdownHtml(html, target, now, words) {
  const left = Math.max(0, target - now);
  const parts = { days: Math.floor(left / 86400000), hours: Math.floor(left / 3600000) % 24,
    minutes: Math.floor(left / 60000) % 60, seconds: Math.floor(left / 1000) % 60 };
  const units = { days: [say("day"), say("days")], hours: [say("hour"), say("hours")], minutes: [say("min"), say("min")],
    seconds: [say("sec"), say("sec")] };
  const cells = Object.entries(parts).map(([unit, n]) => `\n\t\t\t\t\t\t<span aria-hidden="true"><b data-unit="${unit}"`
    + `${unit === "days" && n === 0 ? " data-none" : ""}>${escapeHtml(unit === "days" ? number(n) : String(n).padStart(2, "0"))}</b>`
    + `<small>${escapeHtml(units[unit][n === 1 ? 0 : 1])}</small></span>`).join("");
  const time = parts.days ? `${counted(parts.days, "day")}, ${counted(parts.hours, "hour")}`
    : `${counted(parts.hours, "hour")}, ${counted(parts.minutes, "minute")}`;
  return edit(html, "countdown", { attrs: { hidden: false, "aria-label": words(time) }, inner: `${cells}\n\t\t\t\t\t` });
}

/// How far through its days [item] is at [now]: the line and the bar.
function reachHtml(html, item, now) {
  const total = Math.round((endOf(item.ends_on) - startOf(item.starts_on)) / 86400000);
  const today = Math.min(total, Math.floor((now - startOf(item.starts_on)) / 86400000) + 1);
  const days = daysOf(item.starts_on, item.ends_on);
  const made = edit(html, "days", { inner: escapeHtml(say("{days} · day {day} of {total}", { days, day: number(today), total: number(total) })) });
  return edit(made, "reach", { attrs: { hidden: false },
    inner: `<span style="width: ${Math.max(2, Math.min(100, (today / total) * 100)).toFixed(1)}%;"></span>` });
}

/// The week beside a month, or the month beside a week, under the brief
/// (challenge.js drawBeside): its words with its title a link where [key] stands.
function besideHtml(html, item, key, tests) {
  const beside = item?.beside;
  if (!beside?.id || !beside?.said) return show(html, "beside", false);
  const code = codeOf();
  const words = beside.said[code] || beside.said.en || "";
  const title = said(beside, "title");
  const link = `<a href="${escapeHtml(pageOf(beside.id, tests))}"${title.attrs.lang ? ' lang="en"' : ""}>${title.inner}</a>`;
  return edit(html, "beside", { attrs: { hidden: false, lang: code !== "en" && !beside.said[code] ? "en" : null },
    inner: sayHtml(words, { [key]: link }) });
}

/// The crumbs, the title and the brief, for [item].
function wordsHtml(html, item) {
  const title = said(item, "title");
  const brief = said(item, "brief");
  let made = show(html, "crumbs");
  made = edit(made, "crumb", title);
  made = edit(made, "title", title);
  return edit(made, "brief", brief);
}

// ---------------------------------------------------------------------------
// A month's challenge.

function monthHead(html, c, { tests, now }) {
  const open = c.state === "open";
  const ended = c.state === "ended";
  const round = roundOf(c);
  let made = wordsHtml(html, c);
  made = edit(made, "status", { attrs: { hidden: false, class: `badge ${open ? "good" : ended ? "" : "accent"}`.trim() },
    inner: escapeHtml(round === "entries" && c.rounds ? say("Entries open") : round === "judging" ? say("Judging")
      : round === "vote" ? say("Fan vote") : open ? say("Open") : ended ? say("Ended") : say("Opens soon")) });
  made = edit(made, "eyebrow", { inner: escapeHtml(open ? say("This month’s challenge") : c.state === "upcoming"
    ? say("The next challenge") : say("A past challenge")) });
  made = besideHtml(made, c, "week", tests);
  // Who chooses the shortlist (challenge.js drawJudge).
  if (c.rounds) {
    const judge = c.judge?.name ? (c.judge.handle ? `<a href="${escapeHtml(`${langAt()}/u/${encodeURIComponent(c.judge.handle)}`)}">`
      + `${escapeHtml(c.judge.name)}</a>` : `<b>${escapeHtml(c.judge.name)}</b>`) : "";
    const chosen = c.state === "ended" || c.shortlisted;
    made = edit(made, "judge", { attrs: { hidden: false }, inner: judge
      ? sayHtml(chosen ? say("Shortlist chosen by guest judge {judge}") : say("Guest judge {judge} chooses the shortlist"), { judge })
      : escapeHtml(chosen ? say("Shortlist chosen by Brickworks") : say("Brickworks chooses the shortlist")) });
  }
  const rules = rulesSaid({ most_parts: c.rules?.most_parts, set_number: c.rules?.set?.number, set_name: c.rules?.set?.name,
    tested: c.rules?.tested });
  made = edit(made, "rules", { attrs: { hidden: !rules.length }, inner: rules.map((text) => `<li>${escapeHtml(text)}</li>`).join("") });
  made = show(made, "no-rules", !rules.length);
  made = show(made, "rules-part");
  made = show(made, "enter", entering(c));
  made = edit(made, "enter-note", { attrs: { hidden: !entering(c) }, inner: escapeHtml(say("Up to three of your models.")) });
  made = show(made, "start", c.state === "upcoming");
  made = edit(made, "to-hub", { attrs: { hidden: false, href: `${langAt()}/challenge${tests ? "?tests=1" : ""}` } });
  made = show(made, "share");
  // Where it stands (challenge.js drawHead's clock).
  made = edit(made, "clock-h", { inner: escapeHtml(round === "entries" && c.rounds ? say("Entries close in") : round === "judging"
    ? (startOf(c.votes_from) > now ? say("Fan vote opens in") : say("The judges are choosing"))
    : round === "vote" ? say("Fan vote ends in") : open ? say("Ends in") : ended ? say("Final results") : say("Opens in")) });
  made = show(made, "reach", open);
  made = roundsHtml(made, c);
  if (open && c.rounds && round !== "vote") {
    made = reachHtml(made, c, now);
    if (round === "entries") made = countdownHtml(made, endOf(c.entries_until), now, (time) => say("Entries close in {time}", { time }));
    else if (startOf(c.votes_from) > now) made = countdownHtml(made, startOf(c.votes_from), now, (time) => say("Fan vote opens in {time}", { time }));
  } else if (open) {
    made = reachHtml(made, c, now);
    made = countdownHtml(made, endOf(c.ends_on), now, (time) => (c.rounds ? say("Fan vote ends in {time}", { time }) : say("Ends in {time}", { time })));
  } else if (c.state === "upcoming") {
    made = edit(made, "days", { inner: escapeHtml(daysOf(c.starts_on, c.ends_on)) });
    made = countdownHtml(made, startOf(c.starts_on), now, (time) => say("Opens in {time}", { time }));
  } else {
    made = edit(made, "days", { inner: escapeHtml(say("Ran {days}", { days: daysOf(c.starts_on, c.ends_on) })) });
  }
  return numbersHtml(made, c);
}

/// The rounds under the countdown (challenge.js drawRounds).
function roundsHtml(html, c) {
  if (!c.rounds) return show(html, "rounds", false);
  const round = roundOf(c);
  const dayAfter = (iso) => new Date(startOf(iso) + 86400000).toISOString().slice(0, 10);
  const lastJudged = new Date(startOf(c.votes_from) - 86400000).toISOString().slice(0, 10);
  const steps = [
    ["entries", say("Entries"), daysOf(c.starts_on, c.entries_until)],
    ["judging", say("The judges’ shortlist"), c.shortlisted ? say("Out now") : dayAfter(c.entries_until) <= lastJudged
      ? daysOf(dayAfter(c.entries_until), lastJudged) : say("Before the fan vote")],
    ["vote", say("Fan vote"), daysOf(c.votes_from, c.ends_on)],
  ];
  return edit(html, "rounds", { attrs: { hidden: false }, inner: steps.map(([step, name, when]) => `<li data-round="${step}"`
    + `${step === round ? ' aria-current="step"' : ""}><b>${escapeHtml(name)}</b><span>${escapeHtml(when)}</span></li>`).join("") });
}

/// The numbers that matter, each left out at none (challenge.js numbers).
function numbersHtml(html, c) {
  const entries = all(c);
  const designers = new Set(entries.map((one) => one.by?.handle || one.author || one.id)).size;
  const votes = entries.reduce((sum, one) => sum + (Number(one.votes) || 0), 0);
  const cheers = c.state === "open" ? entries.reduce((sum, one) => sum + (Number(one.likes) || 0), 0) : 0;
  const items = [[entries.length, "entry", "entries", "entries"], [designers, "designer", "designers", "designers"],
    [cheers, "cheer", "cheers", "cheers"], [c.state === "ended" ? votes : 0, "vote", "votes", "votes"]].filter(([n]) => n > 0)
    .map(([n, one, many, what]) => `<li data-number="${what}"><b>${escapeHtml(number(n))}</b> <span>${escapeHtml(say(n === 1 ? one : many))}</span></li>`);
  return edit(html, "numbers", { attrs: { hidden: !items.length }, inner: items.join("") });
}

/// An entry's card as a visitor is shown it (challenge.js entryCard): the
/// gallery's own, with its vote line at its foot.
function entryHtml(c, entry, eager) {
  const card = cardHtml({ ...entry, won: (entry.won || []).filter((win) => win.challenge !== c.id) }, { eager });
  const line = [];
  if (c.state === "ended") {
    if (entry.winner) line.push(`<span class="badge accent winner">${iconHtml("award")}${escapeHtml(say("Winner"))}</span>`);
    else if (entry.shortlisted) line.push(`<span class="badge shortlisted">${iconHtml("award")}${escapeHtml(say("Shortlisted"))}</span>`);
    if (Number(entry.votes)) line.push(`<small class="votes">${escapeHtml(counted(entry.votes, "vote"))}</small>`);
  } else if (c.state === "open") {
    if (entry.shortlisted && c.shortlisted) line.push(`<span class="badge accent shortlisted">${iconHtml("award")}${escapeHtml(say("Shortlisted"))}</span>`);
    if (!entry.keeps) line.push(`<small class="broken">${escapeHtml(say("No longer keeps the rules: a newer version broke one"))}</small>`);
    if (entry.keeps && votable(c, entry)) {
      line.push(`<button type="button" class="cta ghost small vote" aria-label="${escapeHtml(say("Vote for “{name}”", { name: entry.name }))}">`
        + `${iconHtml("check")}${escapeHtml(say("Vote"))}</button>`);
    }
  }
  const marked = card.replace(/^<article class="([^"]*)"/, (all, names) => `<article class="${names}${entry.winner ? " won" : ""}`
    + `${entry.shortlisted && (c.shortlisted || c.state === "ended") ? " shortlisted" : ""}" data-entry="${escapeHtml(entry.id)}" data-way="${escapeHtml(entry.way || "")}"`);
  if (!line.length) return marked;
  // The vote line closes the card's words (challenge.js puts it in .words).
  const at = marked.lastIndexOf("</div>");
  return at < 0 ? marked : `${marked.slice(0, at)}<div class="vote-line">${line.join("")}</div>${marked.slice(at)}`;
}

function monthBody(html, c, { tests }) {
  let made = html;
  // The winners, once it ends (challenge.js drawWinners).
  const byWay = new Map(all(c).map((one) => [`${one.way}/${one.id}`, one]));
  const won = c.state === "ended" ? (c.winners || []).map((w) => ({ w, entry: byWay.get(`${w.way}/${w.model}`) })).filter((x) => x.entry) : [];
  made = edit(made, "winners", { attrs: { hidden: !won.length } });
  made = edit(made, "winner-cards", { inner: won.map(({ w, entry }) => `<div class="winner" data-way="${escapeHtml(w.way)}" data-entry="${escapeHtml(entry.id)}">`
    + `<p class="winner-h"><span class="glyph">${iconHtml("award")}</span><span class="words"><b>${escapeHtml(say(w.way === "assistant"
      ? "Winner, built with the assistant" : "Winner, built by hand"))}</b>${Number(w.votes) ? `<small>${escapeHtml(counted(w.votes, "vote"))}</small>` : ""}</span></p>`
    + `${cardHtml({ ...entry, won: [] })}</div>`).join("") });
  // The entries, the first page of the group shown (challenge.js drawEntries).
  made = show(made, "entries");
  // One group shown (the assistant off): no row of one tab over it, as the script hides it.
  made = show(made, "group-tabs", false);
  const groups = shownGroups(c);
  const way = WAYS.find((one) => groups.some((group) => group.way === one && (group.entries || []).length)) || "hand";
  const said = c.state === "open" && c.rounds && roundOf(c) !== "vote" ? "" : c.state === "open"
    ? say(c.rounds ? "The fan vote: everyone signed in and 13 or over has one vote, for the shortlist. Votes stay hidden until it ends."
      : "Everyone signed in and 13 or over has one vote. Votes stay hidden until it ends.")
    : c.state === "ended" && all(c).length ? say("The most voted first: the votes were counted when it ended.") : "";
  made = edit(made, "vote-said", { attrs: { hidden: !said }, inner: escapeHtml(said) });
  const order = c.state === "ended" ? "votes" : c.state === "open" ? "cheers" : "newest";
  const at = (one) => Date.parse(one.entered_at || "") || 0;
  const first = (one) => (c.rounds && (c.shortlisted || c.state === "ended") && one.shortlisted ? 0 : 1);
  const panels = groups.map((group) => {
    const entries = (group.entries || []).filter((entry) => ID.test(String(entry.id))).sort((a, b) => first(a) - first(b)
      || (order === "votes" ? (Number(b.votes) || 0) - (Number(a.votes) || 0) || at(a) - at(b)
        : order === "cheers" ? (Number(b.likes) || 0) - (Number(a.likes) || 0) || at(b) - at(a) : at(b) - at(a)) || (a.id < b.id ? -1 : 1));
    const inner = entries.length
      ? `<div class="models entries" id="entries-${group.way}">${entries.slice(0, PAGE_SIZE).map((entry, i) => entryHtml(c, entry, i < 4)).join("")}</div>`
      : `<div class="state"><p>${escapeHtml(c.state === "upcoming" ? say("Entries open with the challenge, on {day}.", { day: dayOf(c.starts_on) })
        : entering(c) ? say("Entries show here as they come in. Build yours, then enter it from here or from Share in the studio.")
          : say("It ran {days}.", { days: daysOf(c.starts_on, c.ends_on) }))}</p>`
        + `${entering(c) ? `<p class="actions"><button type="button" class="cta ghost small" data-press="challenge_page_enter">${escapeHtml(say("Enter a model"))}</button></p>` : ""}</div>`;
    return `<div class="group" id="group-${group.way}" data-way="${group.way}" role="tabpanel" aria-labelledby="tab-${group.way}"`
      + `${group.way === way ? "" : " hidden"}>${inner}</div>`;
  });
  made = edit(made, "groups", { inner: panels.join("") });
  made = show(made, "how", c.state !== "ended");
  return tabsHtml(made, { entries: true, how: c.state !== "ended" });
}

/// The page's tabs and their panels, shown once a part of each is
/// (challenge.js syncTabs), the entries' chosen.
function tabsHtml(html, { entries, how }) {
  let made = html.replace(/<div class="obj-panels" hidden>/, '<div class="obj-panels">');
  made = show(made, "tab-entries-part", entries);
  made = show(made, "tab-how-part", how);
  return made;
}

// ---------------------------------------------------------------------------
// A week's quick build.

function weekHead(html, p, { tests, now }) {
  const open = p.state === "open";
  const coming = p.state === "upcoming";
  let made = wordsHtml(html, p);
  made = edit(made, "status", { attrs: { hidden: false, class: `badge ${open ? "good" : coming ? "accent" : ""}`.trim() },
    inner: escapeHtml(open ? say("Open") : coming ? say("Opens soon") : say("Ended")) });
  made = edit(made, "eyebrow", { inner: escapeHtml(open ? say("This week’s quick build") : coming ? say("The next quick build")
    : say("A past quick build")) });
  made = besideHtml(made, p, "month", tests);
  made = edit(made, "start", { attrs: { hidden: !open || !p.start, ...(p.start ? { href: p.start } : {}) }, inner: escapeHtml(say("Start")) });
  made = edit(made, "to-hub", { attrs: { hidden: false, href: `${langAt()}/challenge${tests ? "?tests=1" : ""}` } });
  made = show(made, "share");
  made = edit(made, "clock-h", { inner: escapeHtml(open ? say("Ends in") : coming ? say("Opens in") : say("Ran")) });
  made = show(made, "reach", open);
  if (open) {
    made = reachHtml(made, p, now);
    made = countdownHtml(made, endOf(p.ends_on), now, (time) => say("Ends in {time}", { time }));
  } else if (coming) {
    made = edit(made, "days", { inner: escapeHtml(daysOf(p.starts_on, p.ends_on)) });
    made = countdownHtml(made, startOf(p.starts_on), now, (time) => say("Opens in {time}", { time }));
  } else {
    made = edit(made, "days", { inner: escapeHtml(say("Ran {days}", { days: daysOf(p.starts_on, p.ends_on) })) });
  }
  return made;
}

/// The week's template, a model of the house's that every entry starts
/// from, as a card: the link to its page (challenge.js drawPrompt draws it
/// the same way).
export function templateCard(p) {
  return p?.template && ID.test(String(p.template.id || "")) ? p.template : null;
}

function weekBody(html, p) {
  const open = p.state === "open";
  const coming = p.state === "upcoming";
  let made = edit(html, "stack", { attrs: { hidden: !p.stack } });
  if (p.stack) made = edit(made, "stack-card", { inner: cardHtml(p.stack, { eager: true }) });
  const entries = Array.isArray(p.entries) ? p.entries.filter((one) => one && ID.test(String(one.id))) : [];
  const people = entries.filter((one) => !one.example);
  made = show(made, "prompt-entries", !coming);
  made = edit(made, "prompt-count", { inner: people.length ? escapeHtml(say("{entries} by {makers}", {
    entries: counted(people.length, "entry", "entries"), makers: counted(p.makers || 1, "builder") })) : "" });
  made = edit(made, "prompt-cards", { inner: entries.map((entry, i) => cardHtml(entry, { eager: i < 4 })).join("") });
  made = show(made, "prompt-empty", !(entries.length > 0 || !open || !p.start));
  if (p.start) made = edit(made, "prompt-empty-start", { attrs: { href: p.start } });
  const template = templateCard(p);
  made = show(made, "prompt-template", Boolean(template));
  if (template) made = edit(made, "prompt-template-card", { inner: cardHtml(template) });
  made = show(made, "prompt-how", open || coming);
  return tabsHtml(made, { entries: !coming || Boolean(template), how: open || coming });
}

// ---------------------------------------------------------------------------
// What a search engine is told.

/// The page's structured data: the way to it, and the challenge as an
/// online Event. Only what the page shows: its title, brief, days, picture,
/// address, the house that sets it, and the entries it shows.
export function challengeData({ item, origin, url, image, lang, hub }) {
  const title = challengeSaid(item, "title").text;
  const brief = challengeSaid(item, "brief").text;
  const works = item.kind === "prompt" || item.prompt ? (item.entries || []).filter((one) => one && ID.test(String(one.id)))
    : all(item).filter((one) => WAYS.includes(one.way));
  const workOf = (one) => ({ "@type": "CreativeWork", name: String(one.name || ""), url: `${origin}/m/${one.id}`,
    ...(one.by?.name || one.author ? { author: { "@type": "Person", name: String(one.by?.name || one.author) } } : {}),
    ...(one.image ? { image: `${origin}/m/${one.id}.png` } : {}) });
  return {
    "@context": "https://schema.org",
    "@graph": [
      { "@type": "BreadcrumbList", itemListElement: [
        { "@type": "ListItem", position: 1, name: say("Challenges"), item: hub },
        { "@type": "ListItem", position: 2, name: title, item: url }] },
      { "@type": "Event", name: title, description: brief, url, inLanguage: lang,
        startDate: String(item.starts_on).slice(0, 10), endDate: String(item.ends_on).slice(0, 10),
        eventStatus: "https://schema.org/EventScheduled",
        eventAttendanceMode: "https://schema.org/OnlineEventAttendanceMode",
        location: { "@type": "VirtualLocation", url },
        organizer: { "@type": "Organization", name: "Brickworks", url: `${origin}/` },
        ...(image ? { image: [image] } : {}),
        ...(works.length ? { workFeatured: works.slice(0, PAGE_SIZE).map(workOf) } : {}) },
    ],
  };
}

// ---------------------------------------------------------------------------

/// [html], a challenge page with its own head (challengeHead), with
/// [answer] (op=challenge&id=N's for a visitor: {challenge} or {prompt})
/// drawn into it at [now], and its structured data. [html] as it is when
/// there is nothing to draw. In the page's language (inLanguage).
export function drawnChallenge(html, answer, { origin, tests = false, now = Date.now(), image = "" } = {}) {
  const prompt = answer?.prompt && answer.prompt.id ? answer.prompt : null;
  const c = !prompt && answer?.challenge && answer.challenge.id ? answer.challenge : null;
  if (!prompt && !c) return html;
  const item = prompt ? { ...prompt, prompt: true } : c;
  let made = prompt ? weekBody(weekHead(html, prompt, { tests, now }), prompt) : monthBody(monthHead(html, c, { tests, now }), c, { tests });
  // Shown at once, the head as the script draws it (challenge.html).
  made = made.replace(/<html\b([^>]*)>/, (all, attrs) => `<html${attrs} data-drawn data-year="no">`);
  // The page says the challenge whole with scripts off: only entering and
  // voting take them.
  made = made.replace(/<noscript><p class="state">[^<]*<\/p><\/noscript>/,
    () => `<noscript><p class="state">${escapeHtml(say("Entering, voting and sharing take a little JavaScript, which is off in this browser."))}</p></noscript>`);
  const code = codeOf();
  const url = `${origin}${pageOf(item.id, tests && item.test)}`;
  const data = challengeData({ item, origin, url, image, lang: code, hub: `${origin}${langAt()}/challenge` });
  return made.replace("</head>", () => `<script type="application/ld+json">${JSON.stringify(data).replace(/</g, "\\u003c")}</script>\n</head>`);
}
