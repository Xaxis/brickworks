// See it with an example, on /instructions-maker (makerpages, 2026-12-22):
// the page's result for a visitor with no model file, laid out right there.
// ChatGPT began sending people to the page on 12-21, 7 of its 8 landings
// phones, and the page's one act was Choose a file, which a person on a
// phone who asked how to make LEGO® instructions has none of; none chose
// one (bench/results/funnel-2026-12-22 q19).
//
// The example is a real booklet: a library model's (the Ice Cream Cart, set
// 6601, Robert Paciorek's LDraw model from the Official Model Repository,
// CCAL 2.0), opened from its file in the studio of a local export and laid
// out by the studio's own booklet, its PNG pages and its PDF saved as a person
// saves them (tools/web/booklet_flow.mjs --model; web/example/). Shown in place
// of the page's picture, a page at a time: Back and Next, the arrow keys, a
// swipe across the page; and Save the PDF, the booklet's own PDF.
//
// And the plain way to make one without a file: "Build one in the studio".
// Each is counted as the page's act (web/tally.js PAGE_ACTS): the example
// shown, its PDF saved, the studio gone to; a file chosen is open-file.js's.
//
// What a check reads (tools/web/makerpages_flow.mjs): window.brickworksExample,
// {shown, page, pages, drawn: [page numbers whose picture decoded], errors}.

import { say } from "/card.js";
import { saidAct } from "/open-file.js";

const box = document.querySelector("[data-example]");
const show = document.querySelector("[data-example-show]");
const pages = Number(box?.dataset.pages) || 0;
const state = window.brickworksExample = { shown: false, page: 0, pages, drawn: [], errors: [] };

if (box && show && pages) start();
// The way in with no file at all: to the studio, counted as it leaves.
document.querySelector("[data-to-studio]")?.addEventListener("click", () => saidAct("instructions_studio", true));

function start() {
  const instead = document.querySelector("[data-example-instead]");
  const picture = box.querySelector("[data-example-page]");
  const told = box.querySelector("[data-example-n]");
  const back = box.querySelector("[data-example-back]");
  const next = box.querySelector("[data-example-next]");
  const at = (n) => `/example/ice-cream-cart-${n}.webp`;
  const alt = (n) => (n === 1 ? say("The booklet’s cover: the Ice Cream Cart, 36 parts in 8 steps")
    : n === pages ? say("The booklet’s last page: every part, with its LEGO® element number")
      : say("Page {n} of the booklet: its steps, each with the parts it adds", { n }));
  picture.addEventListener("load", () => {
    const n = Number(picture.dataset.n);
    if (n && !state.drawn.includes(n)) state.drawn.push(n);
  });
  picture.addEventListener("error", () => state.errors.push(`page ${picture.dataset.n} did not load`));

  const turn = (n) => {
    n = Math.min(pages, Math.max(1, n));
    if (n === state.page) return;
    state.page = n;
    picture.dataset.n = String(n);
    picture.src = at(n);
    picture.alt = alt(n);
    told.textContent = say("Page {n} of {pages}", { n, pages });
    back.disabled = n === 1;
    next.disabled = n === pages;
    // The next page fetched while this one is read, so Next is at once.
    if (n < pages) new Image().src = at(n + 1);
  };

  show.addEventListener("click", () => {
    if (!state.shown) {
      state.shown = true;
      box.hidden = false;
      if (instead) instead.hidden = true;
      show.setAttribute("aria-expanded", "true");
      turn(1);
      saidAct("instructions_example");
    }
    // On a phone the booklet is below the drop zone, out of sight.
    if (box.getBoundingClientRect().top > innerHeight * 0.6 || box.getBoundingClientRect().bottom < 0) {
      box.scrollIntoView({ behavior: matchMedia("(prefers-reduced-motion: reduce)").matches ? "auto" : "smooth", block: "start" });
    }
  });
  back.addEventListener("click", () => turn(state.page - 1));
  next.addEventListener("click", () => turn(state.page + 1));
  box.addEventListener("keydown", (event) => {
    if (event.key === "ArrowLeft") turn(state.page - 1);
    else if (event.key === "ArrowRight") turn(state.page + 1);
    else return;
    event.preventDefault();
  });
  // A swipe across the page turns it, as a finger turns a booklet's.
  let from = null;
  const page = box.querySelector(".example-page");
  page.addEventListener("pointerdown", (event) => { from = { x: event.clientX, y: event.clientY }; });
  page.addEventListener("pointerup", (event) => {
    if (!from) return;
    const dx = event.clientX - from.x;
    const dy = event.clientY - from.y;
    from = null;
    if (Math.abs(dx) > 40 && Math.abs(dx) > Math.abs(dy) * 1.5) turn(state.page + (dx < 0 ? 1 : -1));
  });
  page.addEventListener("pointercancel", () => { from = null; });
  box.querySelector("[data-example-pdf]")?.addEventListener("click", () => saidAct("instructions_pdf"));
}
