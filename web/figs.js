// The gallery's Minifigures (collect1, 2026-12-09, the owner: "users can
// easily browse the gallery and add which sets and minifigures ... they have
// ... highly intuitive and searchable"): every minifigure there is, its tab at
// /minifigures (web/gallery.html, switched in place by web/gallery.js), 48 to
// a page from /api/share?op=figs (api/_figs.js), each card with I have it
// and I want it (web/card.js haveHtml, web/keep.js).
//
// One search box, the gallery's, results as you type: a name or a word of
// one, misspelt or run together; a theme; a year (2019); its number
// (fig-000123); "4 parts". The theme pills under it, and Filters for the
// order and the decade. The question lives in the address
// (/minifigures?q=clone&theme=Star+Wars), so it can be sent and reloaded.
import { counted, langAt, modelCard, number, say, themeSaid } from "/card.js";

const FIG = /^fig-[0-9]{6}$/;
const $ = (id) => document.getElementById(id);

/// The minifigures' list, as gallery.js [page] switches to it.
export function figsList(page) {
  const { q, grid, tests } = page;
  const sort = $("fig-sort");
  const decade = $("fig-decade");
  const FIRST_SORT = "newest";
  const MATCH_SORT = "match";
  let ownSort = "";
  let theme = "";
  let filled = false;
  let every = 0;
  const typed = () => Boolean(q.value.trim());
  const defaultSort = () => (typed() ? MATCH_SORT : FIRST_SORT);
  const order = () => (ownSort && !(ownSort === MATCH_SORT && !typed()) ? ownSort : defaultSort());
  const chosen = (select) => (filled ? select.value : select.dataset.wanted || "");

  function question({ address = false, n = page.state()?.last || 1 } = {}) {
    const asked = new URLSearchParams();
    const words = q.value.trim().slice(0, 100);
    if (words) asked.set("q", words);
    if (theme) asked.set("theme", theme);
    if (chosen(decade)) asked.set("decade", chosen(decade));
    if (!address || order() !== defaultSort()) asked.set("sort", order());
    if (address && n > 1) asked.set("page", String(n));
    if (tests) asked.set("tests", "1");
    return asked;
  }

  function addressOf(n) {
    const query = question({ address: true, n }).toString();
    return `${langAt()}/minifigures${query ? `?${query}` : ""}`;
  }

  function fill(select, options) {
    const keep = select.dataset.wanted || select.value || "";
    select.dataset.wanted = "";
    for (const [value, label] of options) {
      if ([...select.options].some((o) => o.value === value)) continue;
      select.append(new Option(say(String(label)), String(value)));
    }
    if ([...select.options].some((o) => o.value === keep)) select.value = keep;
  }

  /// The themes as pills, most minifigures first, each with how many on hover.
  function fillThemes(themes) {
    const row = $("fig-themes");
    for (const one of themes || []) {
      const name = String(one.name);
      if (row.querySelector(`[data-pick="${CSS.escape(name)}"]`)) continue;
      const pill = document.createElement("button");
      pill.type = "button";
      pill.className = "pill";
      pill.dataset.pick = name;
      pill.textContent = themeSaid(name);
      pill.title = counted(Number(one.n) || 0, "minifigure");
      pill.setAttribute("aria-pressed", "false");
      row.append(pill);
    }
  }

  function drawThemes() {
    for (const pill of document.querySelectorAll("#fig-themes [data-pick]")) {
      pill.setAttribute("aria-pressed", String(pill.dataset.pick === theme));
    }
  }

  function showSort() {
    const best = [...sort.options].find((one) => one.value === MATCH_SORT);
    if (best) best.disabled = !typed();
    sort.dataset.wanted = filled ? "" : order();
    if ([...sort.options].some((one) => one.value === order())) sort.value = order();
  }

  function sayFilters() {
    const on = [chosen(decade), order() !== defaultSort()].filter(Boolean).length;
    const n = $("fig-filters-said");
    n.textContent = on ? String(on) : "";
    n.hidden = !on;
    $("fig-filters").querySelector("summary").setAttribute("aria-label", on ? say("Filters, {n} on", { n: on }) : say("Filters"));
  }

  const searching = () => Boolean(q.value.trim() || theme || chosen(decade));

  async function load(n) {
    const asked = question();
    asked.set("page", String(n));
    const reply = await fetch(`/api/share?op=figs&${asked}`, { headers: { accept: "application/json" } });
    if (reply.status !== 200) throw new Error(String(reply.status));
    const data = await reply.json();
    if (Number.isFinite(data.page) && data.page !== n) return { items: [], pages: Number(data.pages) || 1, data };
    const eager = page.eager();
    const items = (data.figs || []).filter((card) => FIG.test(String(card && card.id)))
      .map((card, i) => modelCard(card, { eager: i < eager }));
    return { items, pages: Number(data.pages) || 1, total: Number(data.total) || 0, data };
  }

  function drawn({ answer, fresh }) {
    const data = answer.data || {};
    if (!filled) {
      fillThemes(data.themes);
      fill(sort, Object.entries(data.sorts || {}));
      showSort();
      fill(decade, (data.decades || []).map((one) => [one, one]));
      filled = true;
    }
    every = Number(data.of) || every;
    if (fresh) {
      const total = Number(data.total) || 0;
      const many = !total ? "" : searching()
        ? say("{figs} of {every}", { figs: counted(total, "minifigure"), every: number(every) }) : counted(total, "minifigure");
      const meant = typeof data.meant === "string" ? data.meant.slice(0, 100) : "";
      if (total && data.near === true) {
        $("found-said").replaceChildren(say("No minifigure has every word you typed. The nearest: {figs}", { figs: many }));
      } else if (total && meant) {
        const words = document.createElement("strong");
        words.textContent = meant;
        $("found-said").replaceChildren(say("Showing minifigures for "), words, ` · ${many}`);
      } else {
        $("found-said").textContent = many;
      }
    }
    $("nothing").hidden = grid.children.length > 0;
    drawThemes();
    sayFilters();
    document.documentElement.dataset.figs = "ready";
  }

  $("fig-themes").addEventListener("click", (event) => {
    const pill = event.target.closest("[data-pick]");
    if (!pill) return;
    theme = pill.dataset.pick;
    page.ask();
  });
  q.addEventListener("input", () => {
    if (page.on() === "figs") showSort();
  });
  decade.addEventListener("change", () => page.ask());
  sort.addEventListener("change", () => {
    ownSort = sort.value === defaultSort() ? "" : sort.value;
    page.ask();
  });
  $("fig-filters-clear").addEventListener("click", () => {
    decade.value = "";
    ownSort = "";
    showSort();
    page.ask();
  });

  return {
    flag: "figs",
    page: "minifigures",
    noun: ["minifigure", "minifigures"],
    tabs: ["figs"],
    tab: () => "figs",
    title: () => say("Minifigures · Every LEGO® minifigure, in Brickworks"),
    // Its shelf's own title and line (sitefixB), as tools/browse_pages.py writes them in /minifigures.
    heading: () => ({ h1: say("Minifigures"),
      lede: say("Every LEGO® minifigure there is, with the sets it comes in: keep the ones you have and want.") }),
    search: () => ({ label: say("Search every minifigure"),
      placeholder: say("Search minifigures by name, number, theme or year"), short: say("Search minifigures") }),
    enter(given) {
      ownSort = given.get("sort") || "";
      if (filled) decade.value = given.get("decade") || "";
      else decade.dataset.wanted = given.get("decade") || "";
      theme = (given.get("theme") || "").slice(0, 300).trim();
      showSort();
      drawThemes();
      sayFilters();
    },
    leave() {},
    href: addressOf,
    hrefOf: () => addressOf(1),
    asking() {
      showSort();
      sayFilters();
      drawThemes();
    },
    load,
    drawn,
    failed: () => false,
    searching,
    clear() {
      decade.value = "";
      theme = "";
      ownSort = "";
      showSort();
    },
  };
}
