// Your collection, by theme (collect1, 2026-12-09): the one view of what a
// person has and wants, sets and minifigures, the app's My collection
// itself (GET /api/people?op=my_collection, api/_mylists.js myCollection).
// The profile's Collection tab (web/profile.js) and Your lists' I have and
// I want (web/lists.js) both draw it, so owning and wanting are one thing
// shown one way, in the same words: I have it, I want it.
//
// A section a theme, the theme with the most first, each card with its
// count and want drawn from the first frame (web/card.js haveHtml); more
// than THEME_SHOWN behind Show all; a search that narrows it as typed; and
// the minifigures a photo or a file brought, by BrickLink's number, named.
// Had or wanted from a card here, it is asked again a moment later.
import { call } from "/account.js";
import { counted, langAt, modelCard, number, say, themeSaid } from "/card.js";
// How much of each listed model they own (canbuild).
import "/owned.js";

/// A theme's cards shown before its Show all.
export const THEME_SHOWN = 8;

const make = (tag, className = "", text = "") => {
  const made = document.createElement(tag);
  if (className) made.className = className;
  if (text) made.textContent = text;
  return made;
};

/// The view drawn into [place], its empty line into [empty], narrowed by
/// [search] (an input) as typed; [onData] told each answer (null for none).
/// {show(view, {fresh}), draw(), data}: view "have" or "want".
export function collectionView(place, { empty = null, search = null, onData = null } = {}) {
  const state = { view: "have", data: null, open: new Set(), asked: null };

  async function load() {
    const asked = call("/api/people?op=my_collection").catch(() => null);
    state.asked = asked;
    const answer = await asked;
    if (state.asked !== asked) return;
    state.data = answer && answer.status === 200 && answer.body && answer.body.totals ? answer.body : null;
    onData?.(state.data);
  }

  /// The cards of the view shown that match what is typed, by their top
  /// theme, most first: [[theme, cards]].
  function groups() {
    if (!state.data) return [];
    const shown = state.data[state.view] || { sets: [], figs: [] };
    const words = String(search?.value || "").toLowerCase().split(/\s+/).filter(Boolean).slice(0, 8);
    const themeOf = (card) => String((card.library || card.figure || {}).theme || "");
    const textOf = (card) => `${card.name} ${card.id} ${themeOf(card)} ${(card.library || card.figure || {}).year || ""}`.toLowerCase();
    const by = new Map();
    for (const card of [...shown.sets, ...shown.figs]) {
      if (!words.every((word) => textOf(card).includes(word))) continue;
      const theme = themeOf(card) || say("Other");
      if (!by.has(theme)) by.set(theme, []);
      by.get(theme).push(card);
    }
    return [...by].sort((a, b) => b[1].length - a[1].length || a[0].localeCompare(b[0]));
  }

  function draw() {
    const typed = Boolean(String(search?.value || "").trim());
    const sections = groups().map(([theme, cards]) => {
      const sets = cards.filter((card) => card.library).length;
      const figs = cards.length - sets;
      const section = make("section", "coll-theme");
      const head = make("div", "scroller-head");
      const title = make("h3", "", themeSaid(theme));
      title.append(" ", make("small", "", [sets ? counted(sets, "set") : "", figs ? counted(figs, "minifigure") : ""]
        .filter(Boolean).join(" · ")));
      head.append(title);
      const all = state.open.has(theme) || cards.length <= THEME_SHOWN;
      if (!all) {
        const more = make("button", "link", say("Show all {n}", { n: number(cards.length) }));
        more.type = "button";
        more.addEventListener("click", () => {
          state.open.add(theme);
          draw();
        });
        head.append(more);
      }
      const grid = make("div", "models");
      grid.append(...(all ? cards : cards.slice(0, THEME_SHOWN)).map((card) => {
        const drawn = modelCard(card);
        // Its key as a list names an item ("set:10497-1", "fig:fig-000144").
        drawn.dataset.key = card.figure ? `fig:${card.figure.fig}` : `set:${String(card.library?.set || "").toLowerCase()}`;
        return drawn;
      }));
      section.append(head, grid);
      return section;
    });
    // The minifigures a photo or a file brought, by BrickLink's number: no
    // card of the catalogue, so by name.
    const others = state.view === "have" && state.data ? state.data.have.others : [];
    if (others.length && !typed) {
      const section = make("section", "coll-theme");
      const title = make("h3", "", say("Other minifigures"));
      title.append(" ", make("small", "", counted(others.length, "minifigure")));
      const list = make("ul", "pills");
      for (const one of others) list.append(make("li", "pill", `${one.name || one.fig}${one.qty > 1 ? ` ×${one.qty}` : ""}`));
      section.append(title, list);
      sections.push(section);
    }
    place.replaceChildren(...sections);
    place.classList.add("coll-view");
    if (empty) {
      empty.hidden = sections.length > 0;
      if (!sections.length) {
        const words = !state.data ? say("Your collection did not load just now.")
          : typed ? say("Nothing in it matches that.")
          : state.view === "want" ? say("Nothing wanted yet. Tap Want on any set or minifigure in the gallery.")
          : say("Nothing here yet. Tap I have it on any set or minifigure in the gallery, or bring in a Rebrickable, "
            + "BrickLink or Brickset list.");
        const line = make("p", "", words);
        const go = make("a", "cta ghost", say("Browse the gallery"));
        go.href = state.view === "want" || !state.data ? `${langAt()}/library` : `${langAt()}/minifigures`;
        empty.className = "state empty";
        empty.replaceChildren(line, go);
      }
    }
  }

  search?.addEventListener("input", () => draw());
  // Had or wanted from a card here: the view asked again (once, a moment on).
  let again = 0;
  addEventListener("brickworks:owned", () => {
    if (!place.isConnected || !place.classList.contains("coll-view")) return;
    clearTimeout(again);
    again = setTimeout(async () => {
      await load();
      draw();
    }, 1200);
  });

  return {
    /// The view [view] ("have" or "want"), asked first when not asked yet
    /// or [fresh].
    async show(view, { fresh = false } = {}) {
      state.view = view === "want" ? "want" : "have";
      if (fresh || !state.data) await load();
      draw();
    },
    draw,
    get data() { return state.data; },
  };
}
