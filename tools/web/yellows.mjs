// How many yellow buttons a person sees at once (onecta, 2026-12-06): the
// site's yellow (site.css --accent, .cta) is the page's one primary action,
// so no screen shows two. uxplan13 counted four on one phone screen of the
// gallery (the beta bar's Join, Open the app, Share yours and the
// challenge's yellow banner) and three names for the way into the studio.
//
// The page is scrolled a screen at a time from its top to its end, and on
// each screen every link, button and summary a finger or a pointer could
// press is read as the browser draws it: yellow when its fill (its
// background colour or its gradient's first colour), or a pill of words
// inside it, is a saturated yellow at least half opaque, so the soft tints
// (--accent-soft) and the yellow edges are not; on the screen when its middle is, and what is drawn
// there is it (not under the sticky header or a sheet). The page is put
// back where it was.
//
//   import { yellowScreens } from "./yellows.mjs";
//   const { worst, screens } = await yellowScreens(page);   // worst: { at, names } the screen with the most
export async function yellowScreens(page, { most = 24 } = {}) {
  return page.evaluate(async (most) => {
    const yellow = (text) => {
      const found = /rgba?\(([^)]+)\)/.exec(text || "");
      if (!found) return false;
      const [r, g, b, a = 1] = found[1].split(/[ ,/]+/).filter(Boolean).map(Number);
      if (a < 0.5) return false;
      const max = Math.max(r, g, b) / 255;
      const min = Math.min(r, g, b) / 255;
      const light = (max + min) / 2;
      const sat = max === min ? 0 : (max - min) / (1 - Math.abs(2 * light - 1));
      let hue = 0;
      if (max !== min) {
        const [R, G, B] = [r / 255, g / 255, b / 255];
        hue = max === R ? 60 * (((G - B) / (max - min)) % 6) : max === G ? 60 * ((B - R) / (max - min) + 2) : 60 * ((R - G) / (max - min) + 4);
        if (hue < 0) hue += 360;
      }
      return hue >= 38 && hue <= 62 && sat >= 0.6 && light >= 0.4 && light <= 0.8;
    };
    const fill = (el) => {
      const style = getComputedStyle(el);
      if (yellow(style.backgroundColor)) return true;
      const image = style.backgroundImage;
      return Boolean(image && image !== "none" && yellow(image.slice(image.indexOf("("))));
    };
    // Yellow itself, or holding a yellow pill of words a button's size (a
    // picture's View in 3D, drawn inside the link round the picture); a
    // count's dot is smaller.
    const filled = (el) => fill(el) || [...el.querySelectorAll("*")].some((one) => {
      const box = one.getBoundingClientRect();
      return box.width >= 24 && box.height >= 16 && (one.textContent || "").trim() && fill(one);
    });
    const name = (el) => (el.getAttribute("aria-label") || el.innerText || el.textContent || "").replace(/\s+/g, " ").trim().slice(0, 40)
      || el.tagName.toLowerCase();
    const onScreen = (el) => {
      const box = el.getBoundingClientRect();
      if (box.width < 4 || box.height < 4) return false;
      const style = getComputedStyle(el);
      if (style.visibility === "hidden" || Number(style.opacity) === 0) return false;
      const x = box.left + box.width / 2;
      const y = box.top + box.height / 2;
      if (x < 0 || y < 0 || x > innerWidth || y > innerHeight) return false;
      const at = document.elementFromPoint(x, y);
      return Boolean(at) && (at === el || el.contains(at) || at.contains(el));
    };
    const takes = "a[href], button, summary, [role=button], input[type=submit], input[type=button]";
    const was = scrollY;
    const html = document.documentElement;
    const screens = [];
    const step = Math.max(200, Math.round(innerHeight * 0.75));
    for (let at = 0, n = 0; n < most; at += step, n += 1) {
      scrollTo(0, at);
      await new Promise((done) => requestAnimationFrame(() => requestAnimationFrame(done)));
      const seen = [...document.querySelectorAll(takes)].filter((el) => filled(el) && onScreen(el));
      screens.push({ at: Math.round(scrollY), names: seen.map(name) });
      if (scrollY + innerHeight >= html.scrollHeight - 2) break;
    }
    scrollTo(0, was);
    const worst = screens.reduce((top, one) => (one.names.length > top.names.length ? one : top), { at: 0, names: [] });
    return { worst, screens };
  }, most);
}
