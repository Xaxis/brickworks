// The documentation's pages (tools/docs_site.py writes them): the pages list
// on a phone, search over every page, what is on this page as you read, and
// a Copy on each block of code. The pages read whole without it; this is
// what makes them quick to move about in.
//
// Search is the docs' own, in the browser: /docs/search.json, every page cut
// at its headings, fetched the first time search opens. Ctrl+K (Cmd+K on a
// Mac) or / opens it anywhere on a docs page; the arrows choose, Enter goes.
//
// A docs page's copy in German, French or Spanish (/de/docs/<page>,
// tools/docs_site.py) says this script's words in its language
// (web/theme.js brickworksLang.say), and its search goes to the copy's pages.
(() => {
  const mac = /Mac|iPhone|iPad/.test(navigator.platform || navigator.userAgent);
  const say = window.brickworksLang?.say
    || ((english, values = {}) => english.replace(/\{(\w+)\}/g, (all, name) => (name in values ? String(values[name]) : all)));
  // Where this copy's pages are: /de before /docs/<page>, none in English.
  const code = (document.documentElement.lang || "en").slice(0, 2);
  const at = /^(de|fr|es)$/.test(code) ? `/${code}` : "";

  // -- a section that moved to another page (docs-site/_moved.json) -----------
  // A link to it, or a desktop app's Help for its panel, still lands there:
  // a fragment never reaches the server, so this page sends it on.
  let moved = {};
  try {
    moved = JSON.parse(document.getElementById("main")?.dataset.moved || "{}");
  } catch {
    moved = {};
  }
  const followMoved = () => {
    const id = decodeURIComponent(location.hash.slice(1));
    if (id && !document.getElementById(id) && Object.hasOwn(moved, id)) location.replace(moved[id]);
  };
  followMoved();
  window.addEventListener("hashchange", followMoved);

  // -- the pages list, behind Browse the docs under 900 px ------------------
  const side = document.getElementById("docs-side");
  const browse = document.querySelector(".docs-menu-button");
  if (side && browse) {
    browse.addEventListener("click", () => {
      const open = browse.getAttribute("aria-expanded") !== "true";
      browse.setAttribute("aria-expanded", String(open));
      side.classList.toggle("open", open);
      if (open) side.querySelector('a[aria-current="page"], a')?.focus();
    });
    side.addEventListener("keydown", (event) => {
      if (event.key === "Escape" && side.classList.contains("open")) {
        browse.click();
        browse.focus();
      }
    });
  }

  // -- the message a model's page kept for Claude (claudelink) ---------------
  // "No connector yet? Connect Claude" under a model's With your Claude came
  // here with the message kept (web/model-page.js startClaude): on the
  // connect pages it waits at the top, to copy once Claude is connected,
  // with the way back to the model. A week at most; Forget it ends it.
  const kept = (() => {
    try {
      const said = JSON.parse(localStorage.getItem("brickworks.claude.ask") || "null");
      return said && typeof said.text === "string" && Date.now() - Number(said.at) < 7 * 86400000 ? said : null;
    } catch {
      return null;
    }
  })();
  const head = document.querySelector(".docs-article > .docs-head");
  if (kept && head && /^(?:\/(?:de|fr|es))?\/docs\/connect(-claude)?$/.test(location.pathname.replace(/\.html$/, ""))) {
    const box = document.createElement("aside");
    box.className = "callout accent kept-ask";
    // In the copy's language, inside a page whose own words are English.
    box.lang = code;
    box.setAttribute("aria-label", say("Your message for Claude"));
    const title = document.createElement("p");
    title.className = "callout-title";
    title.textContent = say("Your message for Claude");
    const words = document.createElement("p");
    words.textContent = say("About “{name}”: once Claude has the Brickworks connector, paste it into a new chat there.",
      { name: String(kept.name || say("the model")) });
    const text = document.createElement("textarea");
    text.readOnly = true;
    text.rows = 5;
    text.value = kept.text;
    text.setAttribute("aria-label", say("Your message for Claude"));
    const row = document.createElement("p");
    row.className = "actions";
    const copyIt = document.createElement("button");
    copyIt.type = "button";
    copyIt.className = "cta ghost small";
    copyIt.textContent = say("Copy it");
    copyIt.addEventListener("click", async () => {
      try {
        await navigator.clipboard.writeText(kept.text);
        copyIt.textContent = say("Copied");
      } catch {
        text.select();
        copyIt.textContent = say("Select it");
      }
      setTimeout(() => { copyIt.textContent = say("Copy it"); }, 1600);
    });
    row.append(copyIt);
    if (/^https?:\/\/[^/]+\/(?:[a-z]{2}\/)?m\/[A-Za-z0-9]{10}/.test(String(kept.url || ""))
      && new URL(kept.url).origin === location.origin) {
      const back = document.createElement("a");
      back.className = "cta ghost small";
      back.href = kept.url;
      back.textContent = say("Back to the model");
      row.append(back);
    }
    const forget = document.createElement("button");
    forget.type = "button";
    forget.className = "link";
    forget.textContent = say("Forget it");
    forget.addEventListener("click", () => {
      try {
        localStorage.removeItem("brickworks.claude.ask");
      } catch {
        // Storage refused: it goes with the week.
      }
      box.remove();
      head.querySelector("h1")?.focus?.();
    });
    row.append(forget);
    box.append(title, words, text, row);
    head.after(box);
  }

  // -- Copy on a block of code -------------------------------------------------
  for (const block of document.querySelectorAll(".code")) {
    const button = document.createElement("button");
    button.type = "button";
    button.className = "cta ghost small copy";
    button.lang = code;
    button.textContent = say("Copy");
    button.setAttribute("aria-label", say("Copy the code"));
    button.addEventListener("click", async () => {
      try {
        await navigator.clipboard.writeText(block.querySelector("code").textContent);
        button.textContent = say("Copied");
      } catch {
        button.textContent = say("Select it");
      }
      setTimeout(() => { button.textContent = say("Copy"); }, 1600);
    });
    block.append(button);
  }

  // -- what is on this page: the section being read, marked -------------------
  const toc = document.querySelector(".docs-toc");
  if (toc && "IntersectionObserver" in window) {
    const links = new Map([...toc.querySelectorAll("a")].map((a) => [decodeURIComponent(a.hash.slice(1)), a]));
    const heads = [...links.keys()].map((id) => document.getElementById(id)).filter(Boolean);
    // Where a heading lands when it is gone to (a link here, or scrolled
    // into view): under the root's scroll padding and its own scroll margin,
    // 153 px down. A fixed 140 marked the section before it, and was right
    // only when the page could not scroll that far (site356: a taller footer
    // let it, and docs_flow saw "swing" left unmarked).
    const landed = (head) => parseFloat(getComputedStyle(document.documentElement).scrollPaddingTop || "0")
      + parseFloat(getComputedStyle(head).scrollMarginTop || "0") + 8;
    const mark = () => {
      let current = heads[0];
      for (const head of heads) {
        if (head.getBoundingClientRect().top < landed(head)) current = head;
      }
      // At the foot of the page, the last section, however short.
      if (innerHeight + scrollY >= document.scrollingElement.scrollHeight - 2) current = heads[heads.length - 1];
      for (const a of links.values()) a.removeAttribute("aria-current");
      if (current) links.get(current.id)?.setAttribute("aria-current", "true");
    };
    const watch = new IntersectionObserver(mark, { rootMargin: "0px 0px -60% 0px" });
    heads.forEach((head) => watch.observe(head));
    addEventListener("scroll", mark, { passive: true });
    mark();
  }

  // -- search -------------------------------------------------------------------
  const dialog = document.querySelector("dialog.docs-search");
  if (!dialog) return;
  const input = dialog.querySelector("input");
  const list = dialog.querySelector(".docs-results");
  const said = dialog.querySelector(".docs-search-said");
  let index = null;
  let loading = null;
  let found = [];
  let active = -1;

  if (mac) {
    for (const k of document.querySelectorAll(".docs-search-open kbd.keys kbd:first-child")) k.textContent = "⌘";
  }

  const escape = (text) => text.replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
  const words = (text) => text.toLowerCase().split(/[^a-z0-9®]+/).filter((w) => w.length > 0);

  function load() {
    loading ||= fetch("/docs/search.json")
      .then((r) => (r.ok ? r.json() : Promise.reject(new Error(String(r.status)))))
      .then((rows) => {
        index = rows.map((row) => ({ ...row, hl: row.h.toLowerCase(), pl: row.p.toLowerCase(), tl: row.t.toLowerCase() }));
        return index;
      })
      .catch(() => {
        loading = null;
        said.textContent = say("Search could not load. Try again in a moment.");
        return null;
      });
    return loading;
  }

  // A page's own entry is headed by its title, as a section is by its
  // heading, and a heading that is the words typed comes before one that
  // holds them. Without that, 48 of the 52 pages' titles found a section
  // first: "Build together" the section of that name on A model's page.
  function score(row, terms, phrase) {
    const head = row.h ? row.hl : row.pl;
    let total = head === phrase ? 25 : 0;
    for (const term of terms) {
      const inHead = head.includes(term);
      const inPage = row.pl.includes(term);
      const inText = row.tl.includes(term);
      if (!inHead && !inPage && !inText) return 0;
      if (inHead) total += 10 + (new RegExp(`\\b${term}`).test(head) ? 5 : 0);
      if (inPage) total += 4;
      if (inText) total += 2;
    }
    if (terms.length > 1) {
      if (head.includes(phrase)) total += 25;
      else if (row.tl.includes(phrase)) total += 10;
    }
    if (!row.h) total += 1; // a page's own entry, when it ties with a section
    return total;
  }

  function snippet(row, terms) {
    const at = Math.max(0, Math.min(...terms.map((t) => row.tl.indexOf(t)).filter((i) => i >= 0)));
    const start = Math.max(0, at - 60);
    let text = (start > 0 ? "…" : "") + row.t.slice(start, start + 170) + (row.t.length > start + 170 ? "…" : "");
    text = escape(text);
    for (const term of terms) {
      text = text.replace(new RegExp(`(${term.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")})`, "gi"), "<mark>$1</mark>");
    }
    return text;
  }

  function choose(n) {
    const items = list.querySelectorAll("li");
    if (!items.length) return;
    active = (n + items.length) % items.length;
    items.forEach((li, i) => li.setAttribute("aria-selected", String(i === active)));
    input.setAttribute("aria-activedescendant", items[active].id);
    items[active].scrollIntoView({ block: "nearest" });
  }

  async function run() {
    const query = input.value.trim().toLowerCase();
    const rows = index || (await load());
    if (!rows) return;
    const terms = words(query);
    if (!terms.length) {
      list.replaceChildren();
      said.textContent = "";
      input.setAttribute("aria-expanded", "false");
      input.removeAttribute("aria-activedescendant");
      return;
    }
    found = rows.map((row) => [score(row, terms, query), row]).filter(([s]) => s > 0)
      .sort((a, b) => b[0] - a[0]).slice(0, 20).map(([, row]) => row);
    // A copy's results are its own pages (/de/docs/<page>), their words English.
    list.innerHTML = found.map((row, i) => `<li id="docs-hit-${i}" role="option" aria-selected="false"${at ? ' lang="en"' : ""}>
      <a href="${escape(at + row.u)}" tabindex="-1"><small>${escape(row.s)} › ${escape(row.p)}</small>
      <b>${escape(row.h || row.p)}</b>${snippet(row, terms)}</a></li>`).join("");
    said.textContent = !found.length ? say("Nothing found for “{words}”.", { words: input.value.trim() })
      : found.length === 20 ? say("The first 20 results") : found.length === 1 ? say("1 result")
        : say("{n} results", { n: found.length });
    input.setAttribute("aria-expanded", String(found.length > 0));
    list.dataset.for = input.value.trim();
    active = -1;
    if (found.length) choose(0);
  }

  function go(n) {
    const row = found[n];
    if (!row) return;
    const here = new URL(at + row.u, location.href);
    dialog.close();
    if (here.pathname === location.pathname && here.hash) {
      location.hash = here.hash;
      document.getElementById(decodeURIComponent(here.hash.slice(1)))?.focus?.();
    } else {
      location.href = at + row.u;
    }
  }

  let opener = null;
  function open() {
    if (dialog.open) return;
    opener = document.activeElement;
    dialog.showModal();
    input.select();
    load();
  }

  for (const button of document.querySelectorAll("[data-docs-search]")) button.addEventListener("click", open);
  addEventListener("keydown", (event) => {
    const typing = /^(INPUT|TEXTAREA|SELECT)$/.test(event.target.tagName) || event.target.isContentEditable;
    if ((event.key === "k" || event.key === "K") && (event.metaKey || event.ctrlKey) && !event.altKey) {
      event.preventDefault();
      dialog.open ? dialog.close() : open();
    } else if (event.key === "/" && !typing && !dialog.open) {
      event.preventDefault();
      open();
    }
  });
  dialog.addEventListener("close", () => opener?.focus?.());
  dialog.addEventListener("click", (event) => { if (event.target === dialog) dialog.close(); });
  let pending = 0;
  input.addEventListener("input", () => {
    clearTimeout(pending);
    pending = setTimeout(run, 80);
  });
  input.addEventListener("keydown", (event) => {
    if (event.key === "ArrowDown") { event.preventDefault(); choose(active + 1); }
    else if (event.key === "ArrowUp") { event.preventDefault(); choose(active - 1); }
    else if (event.key === "Enter") {
      event.preventDefault();
      if (active >= 0) go(active);
    }
  });
  dialog.querySelector("form").addEventListener("submit", (event) => {
    if (event.submitter?.value !== "close") event.preventDefault();
  });
  list.addEventListener("click", (event) => {
    const li = event.target.closest("li");
    if (!li) return;
    event.preventDefault();
    go([...list.children].indexOf(li));
  });
})();
