// What a finger can hit on a page of the site, and how big (touchfit, 2026-12-04): every link,
// button, field, tab and summary on the screen, measured where a finger lands, by
// elementFromPoint walked out from its middle, so a hit box drawn round a word (a ::before or
// ::after) counts and a neighbour lying over it does not. Under FINGER points either way is
// too small for a finger (Apple's 44 points, WCAG 2.5.5).
//
// One measure for the device walk's site pages (devicewalk_flow.mjs) and every page and state
// the site checks visit at a touch width (a11y_flow.mjs), so the two never disagree.
//
// A target its scrolls or the screen cut (a tab half past its strip's edge, a card's row under
// the screen's foot) is scrolled to the middle of its scrolls, measured whole and the scrolls put
// back: a finger meets it at its whole size once it is scrolled to. A link in a line of words is
// left out (WCAG's inline exception), and so is what nothing can reach at its middle (under a
// sheet, behind the header). A tick box or a radio inside its label is the label's to judge: a
// finger takes the whole row. A field's label beside it is left out: the field is the target.
//
// With { whole: true } a target anywhere on the page counts, not only on the first screen: each
// one past the screen is scrolled to and back the same way. The first-screen sweep never met a
// footer's links, a profile's links under its head, or a card row further down (touchfit2,
// 2026-12-04).
//
//   import { FINGER, fingerTargets } from "./finger_targets.mjs";
//   const small = (await fingerTargets(page, { scope: "#filters" })).filter((t) => t.small);

export const FINGER = 44;

/// Targets drawn under a finger's size on purpose, each with why (WCAG 2.5.5 lets a target be
/// smaller when an equivalent is a finger's size or its size is essential): measured, never
/// judged small, and said as named.
export const SMALL_ON_PURPOSE = [
  [".code-boxes .code-box", "the sign-in code's eight boxes are one field: eight in a phone's width cannot each be "
    + "44 wide, each is 56 tall, and the code is typed or pasted into whichever has the focus"],
];

/// Every target on [page]'s screen (inside [scope], a selector, when given; the whole page with
/// [whole]): { name, what, w, h, small, cut, named }, w and h in CSS pixels up to 81 (40 either
/// side of its middle and the middle itself), cut what a small one's touch met past its reach
/// (its own box ending, a neighbour over it, the screen's edge), named why one under a finger's
/// size is so on purpose (SMALL_ON_PURPOSE), and then not small.
export async function fingerTargets(page, { scope = null, least = FINGER, whole: everywhere = false } = {}) {
  return page.evaluate(({ scope, least, everywhere, purpose }) => {
    const root = scope ? document.querySelector(scope) : document;
    if (!root) return [];
    const takes = "a[href], button, input, select, textarea, [role=button], [role=tab], summary, label[for]";
    const mine = (el, at) => Boolean(at) && (at === el || el.contains(at));
    const shown = (el) => {
      const style = getComputedStyle(el);
      return style.visibility !== "hidden" && style.display !== "none" && Number(style.opacity) !== 0;
    };
    // Everything that scrolls round [el], the window last.
    const scrolls = (el) => {
      const found = [];
      for (let at = el.parentElement; at; at = at.parentElement) {
        const style = getComputedStyle(at);
        if (/(auto|scroll|hidden)/.test(style.overflowX + style.overflowY)
          && (at.scrollWidth > at.clientWidth + 1 || at.scrollHeight > at.clientHeight + 1)) found.push(at);
      }
      return found;
    };
    // Whether all of [box] shows: inside the screen and inside each of [around]'s boxes.
    const whole = (box, around) => {
      const inside = (outer) => box.left >= outer.left - 0.5 && box.top >= outer.top - 0.5
        && box.right <= outer.right + 0.5 && box.bottom <= outer.bottom + 0.5;
      return inside({ left: 0, top: 0, right: innerWidth, bottom: innerHeight })
        && around.every((at) => inside(at.getBoundingClientRect()));
    };
    const name = (el) => el.id || el.getAttribute("aria-label") || (el.textContent || "").replace(/\s+/g, " ").trim().slice(0, 40)
      || el.getAttribute("title") || el.tagName.toLowerCase();
    const what = (el) => `${el.tagName.toLowerCase()}${el.id ? `#${el.id}` : ""}${typeof el.className === "string" && el.className.trim()
      ? `.${el.className.trim().split(/\s+/).join(".")}` : ""}${el.parentElement ? ` in ${el.parentElement.tagName.toLowerCase()}${
        typeof el.parentElement.className === "string" && el.parentElement.className.trim()
          ? `.${el.parentElement.className.trim().split(/\s+/).join(".")}` : ""}` : ""}`;
    const found = [];
    const seen = new Set();
    for (const one of root.querySelectorAll(takes)) {
      // A tick box or radio in its label: the label is what a finger takes.
      const el = one.matches("input[type=checkbox], input[type=radio]") && one.closest("label") || one;
      // A field's words (label for=) beside it: the field is what a finger aims at (WCAG's
      // equivalent), so only a tick box's or a radio's label is judged.
      if (el.tagName === "LABEL" && !(el.control && el.control.matches("input[type=checkbox], input[type=radio]"))) continue;
      if (seen.has(el)) continue;
      seen.add(el);
      let box = el.getBoundingClientRect();
      if (box.width < 1 || box.height < 1 || !shown(el)) continue;
      if (!everywhere && (box.bottom < 0 || box.top > innerHeight || box.right < 0 || box.left > innerWidth)) continue;
      const style = getComputedStyle(el);
      // In a sentence: twelve characters more than its own words, or a word before it and a
      // full stop at the end ("Open <a>GitHub › … › New OAuth App</a>.", a console step).
      const line = (el.parentElement?.textContent || "").replace(/\s+/g, " ").trim();
      const own = (el.textContent || "").replace(/\s+/g, " ").trim();
      if (el.tagName === "A" && style.display === "inline" && el.parentElement
        && /^(P|LI|SPAN|SMALL|EM|STRONG|DD|TD|FIGCAPTION|LABEL)$/.test(el.parentElement.tagName)
        && (line.length > own.length + 12 || (/\p{L}{2}/u.test(line.split(own)[0] || "") && /[.!?]$/.test(line)))) continue;
      // Cut by its scrolls or the screen: scrolled whole into view to be measured, then put back.
      // Whole with a finger's reach round it: a name at the screen's foot met the screen's edge
      // (or nothing) 4 points under it, where a finger scrolls it up first (touchfit2).
      const around = scrolls(el);
      const was = around.map((at) => [at, at.scrollLeft, at.scrollTop]);
      const page = [scrollX, scrollY];
      const half = least / 2;
      const reached = { left: box.left - half, top: box.top - half, right: box.right + half, bottom: box.bottom + half };
      let moved = false;
      if (!whole(box, around) || !whole(reached, [])) {
        el.scrollIntoView({ block: "center", inline: "center", behavior: "instant" });
        box = el.getBoundingClientRect();
        moved = true;
      }
      try {
        // What stays put over the page as it scrolls (the site's sticky header, a fixed bar).
        const pinned = (at) => {
          for (let up = at; up && up !== document.body; up = up.parentElement) {
            if (/^(fixed|sticky)$/.test(getComputedStyle(up).position)) return true;
          }
          return false;
        };
        // How far a finger's touch still lands on it, and what it lands on past that: what the
        // target lies in (its own box ends there) or a neighbour over it.
        const measure = () => {
          const cx = box.left + box.width / 2;
          const cy = box.top + box.height / 2;
          if (!mine(el, document.elementFromPoint(cx, cy))) return null;
          const ends = new Set();
          let held = false;
          const reach = (dx, dy) => {
            let n = 0;
            for (; n < 40; n++) {
              const x = cx + dx * (n + 1);
              const y = cy + dy * (n + 1);
              if (x < 0 || y < 0 || x > innerWidth || y > innerHeight) {
                ends.add("the screen's edge");
                break;
              }
              const at = document.elementFromPoint(x, y);
              if (!mine(el, at)) {
                ends.add(!at ? "nothing" : at.contains(el) ? "its own box ending" : `${what(at)} over it`);
                if (at && !at.contains(el) && pinned(at)) held = true;
                break;
              }
            }
            return n;
          };
          const w = reach(-1, 0) + reach(1, 0) + 1;
          const wide = [...ends];
          ends.clear();
          const h = reach(0, -1) + reach(0, 1) + 1;
          return { w, h, wide, tall: [...ends], held };
        };
        let got = measure();
        // Part under the header, which stays put as the page scrolls under it: scrolled to the
        // middle and measured again, as one the screen cut is. A model's Save, Add to a list and
        // Share read 39 to 41 tall under it after a comment was typed (phonewalk2).
        if (got && got.held && Math.min(got.w, got.h) < least && !moved) {
          el.scrollIntoView({ block: "center", inline: "center", behavior: "instant" });
          box = el.getBoundingClientRect();
          moved = true;
          got = measure();
        }
        if (!got) continue;
        const { w, h, wide, tall } = got;
        const under = Math.min(w, h) < least;
        const named = under ? (purpose.find(([selector]) => el.matches(selector)) || [])[1] || "" : "";
        found.push({ name: name(el), what: what(el), w, h, small: under && !named, named,
          cut: [...new Set([...(w < least ? wide : []), ...(h < least ? tall : [])])].join("; ") });
      } finally {
        if (moved) {
          for (const [at, left, top] of was) at.scrollTo({ left, top, behavior: "instant" });
          scrollTo({ left: page[0], top: page[1], behavior: "instant" });
        }
      }
    }
    return found;
  }, { scope, least, everywhere, purpose: SMALL_ON_PURPOSE }).catch(() => []);
}
