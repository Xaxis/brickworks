// The ask, where the law wants a yes before counting (insights, 2026-11-18;
// web/counting.js, /counting): a strip at the page's top, the whole width,
// over the header, in a room the page holds for it from its first frame
// (<html data-countask>, decided by web/theme.js before anything is drawn;
// site.css .count-ask), so it covers nothing and moves nothing: it scrolls
// away with the page (uxaudit12 #6: a card floating at the window's foot sat
// over a model's description at 1440, the home's feed at 1024 and a phone's
// first post). Its two answers alike, neither yellow: the page's one yellow
// button stays the page's. Asked on site pages only, never in the studio,
// and only once a browser has said neither. Its answer is kept in this
// browser and can be changed in Settings › Privacy, which this wires too
// (#counting-on). Its × is "Ask me later": not asked again this visit, asked
// again on one later visit at most (web/counting.js laterHeld).
//
// By keyboard (inreview M5): the strip is the page's first stop, before the
// skip link, so it is reached at once and not after the whole page; Escape
// closes it as its × does; and once it is gone focus goes back where it was
// before it came into the strip, or, when it came from nowhere, on to the
// stop after it, so the next Tab goes on through the page.
import { iconHtml, langAt, say } from "/card.js";
import { askLater, askNow, asked, browserSaysNo, countingState, setCounting } from "/counting.js";

let card = null;
const root = document.documentElement;
// What a key can stop on, in the page's order.
const STOPS = "a[href], button:not([disabled]), input:not([disabled]):not([type=hidden]), select:not([disabled]), "
  + "textarea:not([disabled]), [tabindex]:not([tabindex='-1'])";

/// The room fitted to the strip: held at site.css's guess for the window and
/// pointer, made taller only where the strip's words need more (a language
/// or a width it did not guess), as the page is first drawn.
function fit() {
  if (!card) return;
  root.style.removeProperty("--countask-row");
  const room = parseFloat(getComputedStyle(root).getPropertyValue("--countask-row")) || 0;
  const tall = card.getBoundingClientRect().height;
  if (tall > room + 0.5) root.style.setProperty("--countask-row", `${Math.ceil(tall)}px`);
}

/// The strip and its room gone.
function gone() {
  card?.remove();
  card = null;
  delete root.dataset.countask;
  root.style.removeProperty("--countask-row");
  removeEventListener("resize", fit);
}

/// The ask shown, unless it is answered, shown already, or the browser said no.
export function ask() {
  if (card) return;
  // Asked nothing (answered in another tab, a × holding it, a crawler): the room goes.
  if (!askNow()) {
    gone();
    return;
  }
  card = document.createElement("aside");
  card.className = "count-ask";
  card.setAttribute("aria-label", say("Counting visits"));
  const words = document.createElement("p");
  words.className = "words";
  words.textContent = say("May Brickworks count how you use it? Never your models, what you type, your email address or your IP address.");
  const more = document.createElement("a");
  more.href = `${langAt()}/counting`;
  more.textContent = say("What is counted");
  words.append(" ", more);
  const yes = document.createElement("button");
  yes.type = "button";
  yes.className = "cta ghost small";
  yes.textContent = say("Yes, count");
  const no = document.createElement("button");
  no.type = "button";
  no.className = "cta ghost small";
  no.textContent = say("No");
  const close = document.createElement("button");
  close.type = "button";
  close.className = "icon-btn small";
  close.setAttribute("aria-label", say("Ask me later"));
  close.innerHTML = iconHtml("close");
  // Where focus was before it came into the card.
  let before = null;
  card.addEventListener("focusin", (event) => {
    if (!before && event.relatedTarget instanceof HTMLElement && !card.contains(event.relatedTarget)) before = event.relatedTarget;
  });
  // [keyed]: answered by a key, so focus lands where a key can go on from.
  const answer = (on, keyed) => {
    if (on !== null) setCounting(on);
    else askLater();
    const had = card.contains(document.activeElement);
    gone();
    if (!had) return;
    if (before?.isConnected && before !== document.body) before.focus({ preventScroll: true });
    else if (keyed) {
      const stop = [...document.body.querySelectorAll(STOPS)].find((el) => el.getClientRects().length || el.matches(".skip"));
      stop?.focus({ preventScroll: true });
    }
  };
  // A click by Enter or Space has no pointer (its detail is 0).
  yes.addEventListener("click", (event) => answer(true, event.detail === 0));
  no.addEventListener("click", (event) => answer(false, event.detail === 0));
  // Closed unanswered: later. Nothing is counted, and this visit is not asked again.
  close.addEventListener("click", (event) => answer(null, event.detail === 0));
  card.addEventListener("keydown", (event) => {
    if (event.key !== "Escape" || event.defaultPrevented) return;
    event.preventDefault();
    answer(null, true);
  });
  const row = document.createElement("div");
  row.className = "row";
  row.append(yes, no);
  const body = document.createElement("div");
  body.className = "body";
  body.append(words, row);
  const inner = document.createElement("div");
  inner.className = "in";
  inner.append(body, close);
  card.append(inner);
  // First in the page, so first by Tab; drawn in the room held for it, so where it sits moves nothing.
  root.dataset.countask = "shown";
  document.body.prepend(card);
  asked();
  fit();
  addEventListener("resize", fit);
  document.fonts?.ready.then(fit).catch(() => null);
  requestAnimationFrame(() => requestAnimationFrame(() => card?.classList.add("shown")));
}

/// Settings › Privacy: the choice, as this browser has it, and changed.
export function wireSetting(box = document.getElementById("counting-on"), said = document.getElementById("counting-said")) {
  if (!box) return;
  const draw = () => {
    const state = countingState();
    box.checked = state === "yes" || state === "on";
    box.disabled = state === "browser";
    if (said) {
      said.textContent = state === "browser"
        ? say("Your browser asks sites not to track it (Do Not Track or Global Privacy Control), so nothing is counted.")
        : state === "check" ? say("This browser is driven by a program, so nothing is counted.")
          : box.checked ? say("Counted in this browser.") : say("Not counted in this browser.");
    }
  };
  box.addEventListener("change", () => {
    if (browserSaysNo()) return draw();
    setCounting(box.checked);
    // The ask, if it is up, has its answer.
    if (card) gone();
    draw();
  });
  draw();
}

if (document.getElementById("counting-on")) wireSetting();
// A page the browser kept (back, forward) after it was answered or put off on another: the strip goes.
addEventListener("pageshow", (event) => { if (event.persisted && card && !askNow()) gone(); });
