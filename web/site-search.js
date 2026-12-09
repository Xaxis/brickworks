// The site's one search, in every page's header (headsearch, 2026-12-06;
// docs/APP_UX14.md block 3). A visitor on a model's page, a profile or Talk
// could not search the site; GitHub, Printables and Reddit put one box atop
// every page. web/follow.js, the header's own script, brings this in.
//
// - The box (web/_shell.html's form[data-site-search]) is in the header of
//   every page, and a plain form with no script: Enter opens /search?q=.
//   Under 1100 px it is a magnifier that opens it across the bar; Cancel or
//   Escape closes it.
// - "/" puts the cursor in it anywhere, unless the page has its own search
//   for "/" (the gallery's, the home's, the docs'), which the list in view
//   is filtered by. Where that search is in the page's head (the gallery
//   and its tabs, /search) the header's box is not shown at all (uxfixM,
//   site.css "One search a page"): one box a page, one "/".
// - On the signed-in home, whose own box under the header is this same
//   search, it steps back while that box is in view (cede), so a screen
//   shows one search box (sitelane).
// - As it is typed: what it finds in five groups, models, builders, sets,
//   Talk's threads and the docs, the best group first (api/_suggest.js),
//   from api/share.js op=suggest, which the CDN keeps for everybody. An
//   answer once had is kept while the page is open, so typing back is
//   instant, and while the next is asked the rows say what is typed now.
//   An answer to an older question than the field's is never shown.
// - A combobox as ARIA has it: the arrows move along the rows
//   (aria-activedescendant), Enter opens the one moved to or every result
//   (/search), Escape closes the list.
// - The last searches are kept on this device (localStorage
//   "brickworks.search.recent", six at most), offered when the box is
//   empty, with Clear.
// - /search (web/search.html): the same groups as tabs, more of each.
import { avatarHtml, emptyHtml, escapeHtml, langAt, say } from "/card.js";

const KEY = "brickworks.search.recent";
const RECENT_MOST = 6;
const LEAST = 2;
const KINDS = ["builds", "builders", "sets", "figs", "talk", "docs"];
/// A group's name, in the page's language.
const titleOf = (kind) => ({ builds: say("Models"), builders: say("Builders"), sets: say("Sets"), figs: say("Minifigures"), talk: say("Talk"),
  docs: say("Docs") })[kind];
/// Where each group's every result is, for "more" on the results page, in
/// the page's language.
const moreOf = (kind) => ({ builds: `${langAt()}/gallery`, builders: `${langAt()}/gallery`, sets: `${langAt()}/library`,
  figs: `${langAt()}/minifigures`,
  talk: `${langAt()}/talk` })[kind] || "";

/// What was typed, as it is asked (api/_suggest.js askedOf).
export const asked = (typed) => String(typed ?? "").replace(/[​-‍⁠﻿]/g, "").replace(/\s+/g, " ").trim().slice(0, 100);

/// Kept answers, by what was asked, while the page is open.
const answers = new Map();

/// What [q] finds: {groups}, or null when it could not be asked.
export async function found(q, { all = false, signal } = {}) {
  const key = `${all ? "all" : "few"}:${q}`;
  if (answers.has(key)) return answers.get(key);
  try {
    const reply = await fetch(`/api/share?op=suggest&q=${encodeURIComponent(q)}${all ? "&n=all" : ""}`,
      { headers: { accept: "application/json" }, signal });
    const body = reply.ok ? await reply.json() : null;
    if (!body || !Array.isArray(body.groups)) return null;
    const said = { groups: body.groups.filter((group) => KINDS.includes(group?.kind) && Array.isArray(group.rows)) };
    answers.set(key, said);
    return said;
  } catch {
    return null;
  }
}

/// A row's address on this site only, in the page's language where the
/// page has copies.
function hrefOf(row) {
  const href = String(row?.href || "");
  if (!/^\/(?:m|u|library|talk|docs)(?:[/#?]|$)/.test(href)) return "";
  return /^\/docs/.test(href) ? href : `${langAt()}${href}`;
}

const picture = (src) => (/^\/(?:m|library)\/[A-Za-z0-9._/?=-]+$/.test(String(src || ""))
  ? `<img src="${escapeHtml(src)}" alt="" width="48" height="36" loading="lazy" decoding="async">`
  : '<span class="pic" aria-hidden="true"></span>');

/// One row as the box draws it: its picture, its name and a line under.
function rowHtml(kind, row, id) {
  const href = hrefOf(row);
  if (!href) return "";
  let lead = "";
  let under = "";
  if (kind === "builds") {
    lead = picture(row.picture);
    under = row.by ? say("by {name}", { name: row.by }) : "";
  } else if (kind === "builders") {
    lead = avatarHtml({ handle: row.handle, name: row.name, picture: row.picture }, { size: "small" });
    under = `@${row.handle}`;
  } else if (kind === "sets" || kind === "figs") {
    lead = picture(row.picture);
    under = row.number || "";
  } else if (kind === "talk") {
    lead = '<span class="pic" aria-hidden="true"><svg class="icon" focusable="false"><use href="/icons.svg#comment"></use></svg></span>';
    under = say("Talk");
  } else {
    lead = '<span class="pic" aria-hidden="true"><svg class="icon" focusable="false"><use href="/icons.svg#book"></use></svg></span>';
    under = row.page || say("Docs");
  }
  return `<a role="option" id="${id}" aria-selected="false" href="${escapeHtml(href)}">${lead}`
    + `<span class="words"><b translate="no">${escapeHtml(row.name)}</b><small>${escapeHtml(under)}</small></span></a>`;
}

/// The list's rows for [q] and what it [got], as HTML: a group a kind, then
/// every result for it.
export function rowsHtml(q, got, prefix = "site-search") {
  let n = 0;
  const parts = [];
  for (const group of got?.groups || []) {
    const rows = group.rows.map((row) => rowHtml(group.kind, row, `${prefix}-${n++}`)).filter(Boolean).join("");
    if (!rows) continue;
    const title = titleOf(group.kind);
    parts.push(`<div role="group" aria-label="${escapeHtml(title)}"><p class="kind" aria-hidden="true">${escapeHtml(title)}</p>${rows}</div>`);
  }
  parts.push(`<a role="option" id="${prefix}-${n++}" aria-selected="false" class="all" href="${escapeHtml(searchPage(q))}">`
    + `<span class="pic" aria-hidden="true"><svg class="icon" focusable="false"><use href="/icons.svg#search"></use></svg></span>`
    + `<span class="words"><b>${escapeHtml(say("Every result for “{q}”", { q }))}</b></span></a>`);
  return parts.join("");
}

/// The results page for [q], in the page's language.
const searchPage = (q) => `${langAt()}/search${q ? `?q=${encodeURIComponent(q)}` : ""}`;

/// The searches kept on this device, newest first.
export function recent() {
  try {
    const kept = JSON.parse(localStorage.getItem(KEY) || "[]");
    return Array.isArray(kept) ? kept.map(asked).filter((one) => one.length >= LEAST).slice(0, RECENT_MOST) : [];
  } catch {
    return [];
  }
}

/// [q] kept as the newest search on this device.
export function keep(q) {
  const one = asked(q);
  if (one.length < LEAST) return;
  try {
    localStorage.setItem(KEY, JSON.stringify([one, ...recent().filter((other) => other.toLowerCase() !== one.toLowerCase())]
      .slice(0, RECENT_MOST)));
  } catch {
    // Storage refused: nothing kept.
  }
}

function recentHtml(prefix = "site-search") {
  const kept = recent();
  if (!kept.length) return "";
  const title = say("Recent searches");
  return `<div role="group" aria-label="${escapeHtml(title)}"><p class="kind" aria-hidden="true">${escapeHtml(title)}`
    + `<button type="button" class="link small" data-forget>${escapeHtml(say("Clear all"))}</button></p>`
    + kept.map((q, i) => `<a role="option" id="${prefix}-r${i}" aria-selected="false" href="${escapeHtml(searchPage(q))}" data-recent>`
      + `<span class="pic" aria-hidden="true"><svg class="icon" focusable="false"><use href="/icons.svg#search"></use></svg></span>`
      + `<span class="words"><b>${escapeHtml(q)}</b></span></a>`).join("") + "</div>";
}

/// The header's box on [form]: suggestions as it is typed, its keys, and
/// on a phone its magnifier.
export function startBox(form) {
  const field = form.querySelector('input[name="q"]');
  const list = form.querySelector('[role="listbox"]');
  if (!field || !list || form.dataset.started) return;
  form.dataset.started = "yes";
  const opener = form.querySelector(".site-search-open");
  const cancel = form.querySelector(".site-search-close");
  let question = 0;
  let pending = null;
  let shown = null;
  const options = () => [...list.querySelectorAll('[role="option"]')];
  const close = () => {
    list.hidden = true;
    field.setAttribute("aria-expanded", "false");
    field.removeAttribute("aria-activedescendant");
  };
  const fill = (html) => {
    list.innerHTML = html;
    delete list.dataset.for;
    list.hidden = !html;
    field.setAttribute("aria-expanded", String(Boolean(html)));
    field.removeAttribute("aria-activedescendant");
  };
  const move = (to) => {
    const all = options();
    if (!all.length) return;
    const at = (to + all.length) % all.length;
    all.forEach((one, i) => one.setAttribute("aria-selected", String(i === at)));
    field.setAttribute("aria-activedescendant", all[at].id);
    all[at].scrollIntoView({ block: "nearest" });
  };
  const show = async () => {
    const q = asked(field.value);
    const mine = ++question;
    if (q.length < LEAST) {
      if (document.activeElement === field) fill(recentHtml());
      else close();
      return;
    }
    pending?.abort();
    pending = "AbortController" in window ? new AbortController() : null;
    const got = await found(q, { signal: pending?.signal });
    if (mine !== question || !got) return;
    shown = got;
    fill(rowsHtml(q, got));
    // Whose answer the rows are (a check reads it: the rows of an older
    // answer, shown while this one was asked, are not it).
    list.dataset.for = q;
  };
  field.addEventListener("input", () => {
    // An answer on its way is for what was typed before: never shown.
    question += 1;
    const q = asked(field.value);
    if (q.length >= LEAST && answers.has(`few:${q}`)) {
      shown = answers.get(`few:${q}`);
      fill(rowsHtml(q, shown));
      list.dataset.for = q;
      return;
    }
    // Until it comes, the rows found say what is typed now.
    if (shown && !list.hidden && q.length >= LEAST) fill(rowsHtml(q, shown));
    // Asked at once: the one before is aborted, so a wait coalesced
    // nothing a person types (a key every 150 ms or more) and only added
    // its 40 ms to every answer (p95 158 ms on a preview, bar 150; sitelane).
    show();
  });
  field.addEventListener("keydown", (event) => {
    const all = options();
    const at = all.findIndex((one) => one.getAttribute("aria-selected") === "true");
    if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      if (list.hidden) {
        if (!list.innerHTML) return;
        list.hidden = false;
        field.setAttribute("aria-expanded", "true");
      }
      event.preventDefault();
      move(event.key === "ArrowDown" ? at + 1 : at < 0 ? all.length - 1 : at - 1);
    } else if (event.key === "Escape") {
      if (!list.hidden) {
        event.preventDefault();
        close();
      } else if (form.classList.contains("open")) {
        event.preventDefault();
        shut();
      }
    } else if (event.key === "Enter" && !list.hidden && at >= 0) {
      event.preventDefault();
      if (!all[at].hasAttribute("data-recent")) keep(field.value);
      location.assign(all[at].href);
    }
  });
  // Sent: every result, in the page's language.
  form.addEventListener("submit", (event) => {
    event.preventDefault();
    const q = asked(field.value);
    if (q.length < 1) {
      field.focus();
      return;
    }
    keep(q);
    location.assign(searchPage(q));
  });
  list.addEventListener("click", (event) => {
    const forget = event.target instanceof Element && event.target.closest("[data-forget]");
    if (forget) {
      event.preventDefault();
      try {
        localStorage.removeItem(KEY);
      } catch {
        // Nothing kept to clear.
      }
      fill("");
      field.focus();
      return;
    }
    const row = event.target instanceof Element && event.target.closest('[role="option"]');
    if (row && !row.hasAttribute("data-recent")) keep(field.value);
  });
  field.addEventListener("focus", () => {
    if (asked(field.value).length >= LEAST) {
      if (list.innerHTML && shown) {
        list.hidden = false;
        field.setAttribute("aria-expanded", "true");
      } else {
        show();
      }
    } else {
      fill(recentHtml());
    }
  });
  form.addEventListener("focusout", (event) => {
    if (!form.contains(event.relatedTarget)) close();
  });
  document.addEventListener("pointerdown", (event) => {
    if (!form.contains(event.target)) {
      close();
      if (form.classList.contains("open") && !asked(field.value)) shut();
    }
  });
  // On a phone (and under 1100 px): the magnifier opens the box across
  // the bar, Cancel shuts it.
  const open = () => {
    form.classList.add("open");
    opener?.setAttribute("aria-expanded", "true");
    field.focus();
  };
  const shut = () => {
    form.classList.remove("open");
    opener?.setAttribute("aria-expanded", "false");
    close();
    opener?.focus();
  };
  opener?.addEventListener("click", (event) => {
    event.preventDefault();
    open();
  });
  cancel?.addEventListener("click", () => {
    field.value = "";
    shut();
  });
  form.searchOpen = open;
}

/// The signed-in home's own search (index.html .home-acts .find) is this
/// same search: while it is in view under the header, the header's box
/// steps back (site.css [data-ceded]), so a screen shows one box, and it
/// comes back once the home's has gone under the header. Never while it is
/// open or holds the focus. Signed out the home's box is not shown, so it
/// is never "in view", and the header's stays.
function cede(form) {
  const own = document.querySelector(".home-acts > form.find");
  if (!own) return;
  if (!("IntersectionObserver" in window)) {
    form.dataset.ceded = "no";
    return;
  }
  let seen = false;
  const set = () => {
    const busy = form.classList.contains("open") || form.contains(document.activeElement);
    form.dataset.ceded = seen && !busy ? "yes" : "no";
  };
  const head = Math.round(document.querySelector(".site-head")?.getBoundingClientRect().height || 60);
  new IntersectionObserver(([entry]) => {
    seen = entry.isIntersecting;
    set();
  }, { rootMargin: `-${head}px 0px 0px 0px` }).observe(own);
  // Read once the focus has gone where it was going.
  form.addEventListener("focusout", () => setTimeout(set, 0));
}

/// Whether the box shows only as its magnifier just now.
const folded = (form) => {
  const opener = form.querySelector(".site-search-open");
  return Boolean(opener && opener.offsetParent !== null);
};

/// "/" anywhere: the page's own search when it has one for "/" in view,
/// else the header's. The page's own takes it here too, so a page whose
/// script binds no "/" of its own (/search) still has it; the gallery's and
/// the home's put the cursor in the same field.
function slash(form) {
  addEventListener("keydown", (event) => {
    if (event.key !== "/" || event.ctrlKey || event.metaKey || event.altKey || event.defaultPrevented) return;
    const at = event.target instanceof Element ? event.target : null;
    if (at && at.closest("input, textarea, select, [contenteditable], dialog[open]")) return;
    const own = [...document.querySelectorAll('[aria-keyshortcuts="/"], [aria-keyshortcuts*="/ "]')]
      .find((one) => !form.contains(one) && one.getClientRects().length);
    if (document.querySelector(".docs-search-open")) return;
    event.preventDefault();
    if (own) {
      own.focus();
      own.select?.();
      return;
    }
    const field = form.querySelector('input[name="q"]');
    if (folded(form)) form.searchOpen?.();
    else {
      field?.focus();
      field?.select();
    }
  });
}

// -- the results page (/search) ------------------------------------------------

/// A result as the page lists it: a bigger row of the same.
function resultHtml(kind, row) {
  const href = hrefOf(row);
  if (!href) return "";
  return `<li>${rowHtml(kind, row, "").replace('role="option" id="" aria-selected="false" ', "")}</li>`;
}

/// Rows of bones while the results are asked, a column's worth on a phone and
/// three of each column's from 900 px.
const BONES = 6;

/// The results' place while they are asked (the one loading pattern,
/// site.css .skeleton): rows in bones the shape of a result's (its picture,
/// its name and a line under), a bone holding the tabs' bar, and one where
/// the line that says what was found will be; "Searching…" for a screen
/// reader alone. The bare word stood where the results would be.
function searching(said, tabs, panels) {
  const status = document.createElement("span");
  status.className = "visually-hidden";
  status.textContent = say("Searching…");
  const line = document.createElement("span");
  line.className = "bone short";
  line.setAttribute("aria-hidden", "true");
  said.replaceChildren(status, line);
  tabs.innerHTML = '<span class="bone" aria-hidden="true"></span>';
  tabs.setAttribute("aria-busy", "true");
  tabs.hidden = false;
  panels.innerHTML = `<ul class="search-results skeleton" aria-hidden="true">${('<li><a><span class="pic bone"></span>'
    + '<span class="words"><span class="bone"></span><span class="bone short"></span></span></a></li>').repeat(BONES)}</ul>`;
}

async function resultsPage(main) {
  const params = new URLSearchParams(location.search);
  const q = asked(params.get("q"));
  const field = main.querySelector('input[name="q"]');
  const said = main.querySelector("[data-search-said]");
  const tabs = main.querySelector("[data-search-tabs]");
  const panels = main.querySelector("[data-search-panels]");
  if (!field || !said || !tabs || !panels) return;
  field.value = q;
  // Sent again: this page for the new words, in the page's language.
  field.form?.addEventListener("submit", (event) => {
    event.preventDefault();
    const again = asked(field.value);
    if (again) {
      keep(again);
      location.assign(searchPage(again));
    }
  });
  if (q.length < 1) {
    said.textContent = say("Type what you are looking for: a model, a builder, a set, a thread in Talk or a page of the docs.");
    field.focus();
    return;
  }
  document.title = `${say("Search")}: ${q} · Brickworks`;
  keep(q);
  await ask(q, { said, tabs, panels });
}

/// The results for [q] asked, and drawn in their place. An answer that did
/// not come is said there as one row, with Retry, which asks again.
async function ask(q, { said, tabs, panels }) {
  searching(said, tabs, panels);
  const got = await found(q, { all: true });
  tabs.removeAttribute("aria-busy");
  if (!got) {
    tabs.hidden = true;
    tabs.replaceChildren();
    said.textContent = "";
    const row = document.createElement("p");
    row.className = "state";
    row.setAttribute("role", "alert");
    const retry = document.createElement("button");
    retry.type = "button";
    retry.className = "link";
    retry.textContent = say("Retry");
    retry.addEventListener("click", () => ask(q, { said, tabs, panels }));
    row.append(`${say("Search could not answer just now.")} `, retry);
    panels.replaceChildren(row);
    return;
  }
  const groups = got.groups.filter((group) => group.rows.some((row) => hrefOf(row)));
  if (!groups.length) {
    tabs.hidden = true;
    tabs.replaceChildren();
    // The one empty state (emptyHtml): the search's picture, a line and a way on.
    panels.innerHTML = emptyHtml({ icon: "search", line: say("Try fewer words, or a set’s number."),
      action: say("See the gallery"), href: `${langAt()}/gallery` });
    said.textContent = say("Nothing found for “{q}”.", { q });
    return;
  }
  said.textContent = say("Results for “{q}”", { q });
  tabs.innerHTML = groups.map((group, i) => `<a role="tab" id="tab-${group.kind}" href="#${group.kind}" aria-controls="${group.kind}"`
    + ` aria-selected="${i === 0}"${i === 0 ? "" : ' tabindex="-1"'}>${escapeHtml(titleOf(group.kind))}`
    + ` <span class="n">${group.rows.length}</span></a>`).join("");
  // The rest of a group, at its own place's search.
  const elsewhere = { builds: say("Search the gallery for “{q}”", { q }), builders: say("Search the gallery for “{q}”", { q }),
    sets: say("Search the sets for “{q}”", { q }), figs: say("Search the minifigures for “{q}”", { q }),
    talk: say("Search Talk for “{q}”", { q }) };
  panels.innerHTML = groups.map((group, i) => {
    const more = moreOf(group.kind) ? `<p class="more"><a href="${escapeHtml(`${moreOf(group.kind)}?q=${encodeURIComponent(q)}`)}">`
      + `${escapeHtml(elsewhere[group.kind])}</a></p>` : "";
    return `<section role="tabpanel" id="${group.kind}" aria-labelledby="tab-${group.kind}"${i === 0 ? "" : " hidden"}>`
      + `<ul class="search-results">${group.rows.map((row) => resultHtml(group.kind, row)).join("")}</ul>${more}</section>`;
  }).join("");
  tabs.hidden = false;
  const { startTabs } = await import("/tabs.js");
  startTabs(tabs);
}

for (const form of document.querySelectorAll("form[data-site-search]")) {
  startBox(form);
  slash(form);
  cede(form);
}
const page = document.querySelector("main[data-search-page]");
if (page) resultsPage(page);
