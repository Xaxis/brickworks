// A model's or a set's parts bought in one press (uxaudit8 #4), as the
// studio's parts list has done since rel-m432 (src/ui/exports.gd
// _to_bricklink): Add to a BrickLink wanted list puts the wanted list on the
// clipboard and opens BrickLink's upload page, where Upload BrickLink XML
// format takes it pasted; Brick Owl wishlist beside it downloads the same
// file and opens Brick Owl's wishlists, whose Import reads it. The page
// offered only "BrickLink XML" and "Rebrickable CSV", files a visitor had to
// know what to do with; they are under More lists now (api/_sets.js
// buyHtml draws the bar, web/model-page.js and web/set-page.js wire it).
//
// A browser lets a page write the clipboard and open a tab only in the
// press itself, so the list is asked for before it (as the bar nears the
// screen, or the pointer the buttons): the press copies what is in hand and
// opens BrickLink at once. Where it was not in hand yet, it is asked, then
// copied and opened while the press still counts; where the browser still
// refuses, the line under the bar says so and offers BrickLink's page as a
// link, and the list itself to copy by hand.

import { counted, say } from "/card.js";

/// Where a builder pastes a BrickLink wanted list's XML (Wanted › Upload),
/// and where Brick Owl keeps a person's wishlists, whose Import reads it:
/// the studio's own (src/ui/exports.gd).
export const BRICKLINK_UPLOAD = "https://www.bricklink.com/v2/wanted/upload.page";
export const BRICKOWL_WISHLISTS = "https://www.brickowl.com/wishlist";

/// [text] on the clipboard within the press: a selected field copied, which
/// is done before this returns, so the tab opened after it never takes the
/// focus the copy needs. True when it is.
function copyNow(text) {
  const box = document.createElement("textarea");
  box.value = text;
  box.setAttribute("readonly", "");
  box.className = "visually-hidden";
  document.body.append(box);
  box.select();
  let done = false;
  try {
    done = document.execCommand("copy");
  } catch {
    done = false;
  }
  box.remove();
  return done;
}

/// [url] in a tab of its own, cut off from this page: null where the
/// browser refused it.
function openTab(url) {
  const tab = window.open(url, "_blank");
  if (tab) tab.opener = null;
  return tab;
}

/// The lots a BrickLink wanted list asks for: its ITEMs.
const lotsIn = (xml) => (String(xml).match(/<ITEM>/g) || []).length;

/// [said] (the line under the bar) saying [words], then a link to [href]
/// in its own words where one is wanted, then the list to copy by hand.
function tell(said, words, { href = "", link = "", text = "" } = {}) {
  if (!said) return;
  said.replaceChildren(words);
  if (href) {
    const a = document.createElement("a");
    a.href = href;
    a.target = "_blank";
    a.rel = "noopener";
    a.textContent = link;
    said.append(" ", a);
  }
  if (text) {
    const box = document.createElement("textarea");
    box.className = "buy-text";
    box.readOnly = true;
    box.rows = 4;
    box.value = text;
    box.setAttribute("aria-label", say("The BrickLink wanted list, to copy"));
    said.append(box);
    box.focus();
    box.select();
  }
  said.hidden = false;
}

/// What the last press did, for a check (tools/web/model_page_flow.mjs):
/// "opened", "copied", "shown", "none", "failed" or "brickowl".
function done(said, how) {
  if (said) said.dataset.bought = how;
  document.documentElement.dataset.bought = how;
  return how;
}

/// Add to a BrickLink wanted list with the list [text] in hand: copied, and
/// BrickLink's upload page opened, in the press. [late] when it was asked
/// for after the press began: the field's copy is the press's alone then,
/// and the clipboard's own way is asked instead. [missing] when it is only
/// what the visitor is missing. What happened is said in [said], as the
/// studio's line says it.
export async function addToBricklink(text, said, { late = false, missing = false } = {}) {
  const lots = lotsIn(text);
  if (!lots) {
    tell(said, say("No lot has a BrickLink number: nothing to put on a wanted list."));
    return done(said, "none");
  }
  let copied = !late && copyNow(text);
  if (!copied && navigator.clipboard && window.isSecureContext) {
    copied = await navigator.clipboard.writeText(text).then(() => true, () => false);
  }
  const what = missing ? say("the {lots} you're missing", { lots: counted(lots, "lot") }) : counted(lots, "lot");
  if (!copied) {
    tell(said, say("Your browser would not copy it: copy this list, then on BrickLink's upload page choose Upload BrickLink XML format, paste, and Proceed."),
      { href: BRICKLINK_UPLOAD, link: say("Open BrickLink's upload page"), text });
    return done(said, "shown");
  }
  if (openTab(BRICKLINK_UPLOAD)) {
    tell(said, say("Copied {what} for BrickLink, and its upload page opened: choose Upload BrickLink XML format, paste, and Proceed.",
      { what }));
    return done(said, "opened");
  }
  tell(said, say("Copied {what} for BrickLink: on its upload page, choose Upload BrickLink XML format, paste, and Proceed.", { what }),
    { href: BRICKLINK_UPLOAD, link: say("Open BrickLink's upload page") });
  return done(said, "copied");
}

/// The bar's buy acts ([box], .parts-buy) made to work. [said] is the line
/// that says what each did; [mine]() gives {text, name} of only what the
/// visitor is missing while that is what the list shows (a model page's
/// Missing), else null, and then the whole list (data-xml) is bought.
export function wireBuy(box, said, { mine = () => null } = {}) {
  if (!box || box.dataset.wired) return;
  box.dataset.wired = "1";
  const at = box.dataset.xml;
  let whole = null;
  let asking = null;
  const ask = () => {
    asking ||= fetch(at).then((answer) => {
      if (!answer.ok) throw new Error(String(answer.status));
      return answer.text();
    }).then((text) => {
      whole = text;
      return text;
    }).catch((trouble) => {
      asking = null;
      throw trouble;
    });
    return asking;
  };
  const early = () => {
    if (!whole) ask().catch(() => {});
  };
  // In hand before the press: as the bar nears the screen, and on the
  // pointer or the keys reaching a button.
  if ("IntersectionObserver" in window) {
    const near = new IntersectionObserver((seen) => {
      if (!seen.some((one) => one.isIntersecting)) return;
      near.disconnect();
      early();
    }, { rootMargin: "400px" });
    near.observe(box);
  } else {
    early();
  }
  box.addEventListener("pointerenter", early);
  box.addEventListener("focusin", early);

  box.querySelector('[data-buy="bricklink"]')?.addEventListener("click", async () => {
    const only = mine();
    if (only?.text) return addToBricklink(only.text, said, { missing: true });
    if (whole) return addToBricklink(whole, said);
    let text;
    try {
      text = await ask();
    } catch {
      tell(said, say("BrickLink's list could not be made just now. Try again in a moment."));
      return done(said, "failed");
    }
    return addToBricklink(text, said, { late: true });
  });

  // Brick Owl: its link downloads the list as it always would, and its
  // wishlists open beside it; only what is missing, while that is shown.
  box.querySelector('[data-buy="brickowl"]')?.addEventListener("click", (event) => {
    const only = mine();
    if (only?.text) {
      event.preventDefault();
      const link = document.createElement("a");
      link.href = URL.createObjectURL(new Blob([only.text], { type: "application/xml" }));
      link.download = only.name || "missing-brickowl.xml";
      document.body.append(link);
      link.click();
      link.remove();
      setTimeout(() => URL.revokeObjectURL(link.href), 1000);
    }
    if (openTab(BRICKOWL_WISHLISTS)) {
      tell(said, say("The list downloaded for Brick Owl, and your wishlists opened: Import, and choose the file."));
    } else {
      tell(said, say("The list downloaded for Brick Owl: on your wishlists, Import, and choose the file."),
        { href: BRICKOWL_WISHLISTS, link: say("Open your Brick Owl wishlists") });
    }
    done(said, "brickowl");
  });
}
