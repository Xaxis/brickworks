// A picture that does not come (uxaudit8 #8). Storage answered 429 and 502
// in bursts on 2026-12-10, and for as long the home showed broken-image
// icons, a model's name in alt text across its Tested badge and grey
// circles for faces. Every picture on every page with the site's header
// (web/follow.js imports this), the server's and those scripts add later:
// an <img>'s error never bubbles, so one listener on the document in its
// capture phase sees them all, and those that failed before it was there
// (a module runs after the page is read) are found as it starts. The first
// failure is asked once more a second later, the picture out of sight
// meanwhile (never its alt text over the card); a second gives way to the
// calm face its place has with no picture: a person's minifigure
// (web/card.js avatarHtml's data-face), else the card's "No picture", else
// nothing where it is too small for words. Not in web/theme.js: an embed's
// frame runs that, and is held under 24 KB (tests/test_embed_script_budget.py).

import { say } from "/card.js";

/// [img] did not come: asked again once, then its place's calm face. Not a
/// picture that asks again itself (data-own-retry: a model's or a set's
/// page's own, web/model-page.js startPicture, which says it is coming).
function failed(img) {
  if (img.hasAttribute("data-own-retry") || !img.getAttribute("src") || /^(data|blob):/.test(img.currentSrc || img.src)) return;
  if (img.dataset.retried !== "1") {
    img.dataset.retried = "1";
    img.style.visibility = "hidden";
    img.addEventListener("load", () => { img.style.visibility = ""; }, { once: true });
    setTimeout(() => {
      // Set again as they were: the browser asks for the picture anew.
      const set = img.getAttribute("srcset");
      if (set) img.setAttribute("srcset", set);
      img.setAttribute("src", img.getAttribute("src"));
    }, 1000);
    return;
  }
  const face = img.closest(".avatar");
  if (face) {
    face.classList.remove("pictured");
    if (face.dataset.face) {
      for (const tone of [...face.classList]) if (/^c\d+$/.test(tone)) face.classList.remove(tone);
      face.classList.add("minifig", ...(face.dataset.faceTone ? [face.dataset.faceTone] : []));
      face.style.backgroundImage = face.dataset.face;
    }
    img.remove();
    return;
  }
  const held = img.parentElement?.tagName === "PICTURE" ? img.parentElement : img;
  const room = held.parentElement;
  if (img.getBoundingClientRect().width < 96 || !room) {
    img.style.visibility = "hidden";
    return;
  }
  const none = document.createElement("span");
  none.className = "none picture-none";
  none.textContent = say("No picture");
  held.replaceWith(none);
  room.classList.add("picture-gone");
  if (room.classList.contains("frame") || room.classList.contains("people-pic")) room.classList.add("none");
}

document.addEventListener("error", (event) => {
  if (event.target instanceof HTMLImageElement) failed(event.target);
}, true);
// Those broken before this listened: read, not being fetched, and nothing
// drawn (an SVG with no size of its own is left alone).
for (const img of document.images) {
  if (img.complete && img.naturalWidth === 0 && img.getAttribute("src") && !/\.svg(\?|$)/.test(img.getAttribute("src"))) failed(img);
}
