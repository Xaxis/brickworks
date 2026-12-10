// The studio, fetched ahead of a click into it: the home page's (webstart14)
// and, since prestart (2026-12-10), a model's and a set's page's, whose Build
// it, Open in Brickworks and Make your own version go to the studio too.
//
// A link into the studio leads to a start that waits for its engine and
// its first pack before anything of it can run: 9.7 MB, 5.3 s of a
// desktop's first visit on broadband (webstart14, 2026-11-27, against live's
// preview). Fetched here once a visitor shows they are going (intent,
// below), they come from the browser's own cache when the visitor goes on,
// as on a return: the studio's page asks for those very addresses (the
// engine at its own /e/<hash>/, the pack under the release's /b/<sha>/, both
// kept for good), and this reads them from /app's own GODOT_CONFIG, so it
// never asks for other bytes. The data pack and the rest of the parts are
// not: they come while the studio's scripts compile, on a connection that
// can bring these.
//
// Fetched, not prerendered: a prerendered studio keeps its cross-origin
// isolation, shared memory and WebGL2, but Chrome starts no worker in a
// prerendered page until it is shown, and the engine's start waits for its
// threads' workers; nor does it draw a frame, and Web Locks, which the
// page's tab claim asks, wait for the click too. A studio prerendered for
// 40 s began its start at the click and answered 21.3 s after it, against
// 22.4 s cold (prestart's probe, Chrome 153; bench/results/prestart-2026-12-10).
//
// Not where it costs a visitor who never goes on: a connection that asks to
// save data, reads as slow or says it is a phone network, a window a
// phone's width (most are on a data plan, and WebKit has no
// navigator.connection to say), nor an iPhone or iPad, whose engine is the
// owner's switch's to choose (src/boot/shell.html). As the browser's own
// prefetches: at the lowest priority, and on through a click into the
// studio, where a fetch of this page's own was cut off with the page and
// the studio began again.
//
// Only on intent: 9.7 MB for every visit was bandwidth the site paid for
// each visitor who never went on (the lead, 2026-11-27). Anyone's once the
// pointer comes within AHEAD_NEAR_PX of a link into the studio (Start
// building, Open the app, a post's Open in the studio, a model's Build it),
// one has the focus or is pressed. On the home page also a member's, who
// is going to the studio more often than not, once the page is in and the
// browser idle ({ member: true }), and anyone's once its hero band is
// scrolled past, into the feed whose posts open in the studio ({ band }).
// <html data-studio-ahead>: skipped <why>, waiting (for intent), fetching,
// fetched or failed; data-studio-ahead-by: member, near, focus, press or
// scrolled.
import { signedIn } from "/account.js";

const html = document.documentElement;
const AHEAD_AFTER_MS = 3000;
const AHEAD_NEAR_PX = 200;
const PHONE_CUT = matchMedia("(width < 600px)");
// A link into the studio: /app, bare or with a query (?lang=de, ?view=<id>).
const STUDIO_LINK = /^\/app(\?|$)/;
function studioLinks() {
  return [...document.querySelectorAll('a[href^="/app"]')].filter((link) => STUDIO_LINK.test(link.getAttribute("href") || ""));
}
function inStudioLink(target) {
  const link = target instanceof Element ? target.closest("a[href]") : null;
  return Boolean(link && STUDIO_LINK.test(link.getAttribute("href") || ""));
}
function aheadSkipped() {
  const line = navigator.connection;
  if (line?.saveData) return "save-data";
  if (line && /(^|-)2g$|^3g$/.test(String(line.effectiveType || ""))) return "slow";
  if (line?.type === "cellular") return "cellular";
  if (PHONE_CUT.matches) return "phone";
  const agent = navigator.userAgent || "";
  if (/iPhone|iPad|iPod/.test(agent) || (/Macintosh/.test(agent) && navigator.maxTouchPoints > 1)) return "apple";
  return "";
}
async function fetchAhead(by) {
  if (html.dataset.studioAhead !== "waiting") return;
  html.dataset.studioAhead = "fetching";
  html.dataset.studioAheadBy = by;
  try {
    const page = await fetch("/app", { credentials: "same-origin" }).then((answer) => (answer.ok ? answer.text() : ""));
    const found = /const GODOT_CONFIG = (\{[^\n]*\});/.exec(page);
    const config = found ? JSON.parse(found[1]) : null;
    const engine = typeof config?.engine === "string" ? config.engine : "";
    const build = typeof config?.executable === "string" ? config.executable : "";
    if (!engine.startsWith("/e/") || !build.startsWith("/b/")) {
      html.dataset.studioAhead = "skipped unplaced";
      return;
    }
    await Promise.all([`${engine}.js`, `${build}.pck`, `${engine}.wasm`].map((address) => new Promise((done, failed) => {
      const ahead = document.createElement("link");
      ahead.rel = "prefetch";
      ahead.href = address;
      ahead.onload = done;
      ahead.onerror = () => failed(new Error(address));
      document.head.append(ahead);
    })));
    html.dataset.studioAhead = "fetched";
  } catch {
    html.dataset.studioAhead = "failed";
  }
}
/// Whether the point (x, y) is within AHEAD_NEAR_PX of a link into the
/// studio on the screen.
function nearStudioLink(x, y) {
  for (const link of studioLinks()) {
    const box = link.getBoundingClientRect();
    if (!box.width || !box.height) continue;
    const dx = Math.max(box.left - x, 0, x - box.right);
    const dy = Math.max(box.top - y, 0, y - box.bottom);
    if (dx * dx + dy * dy <= AHEAD_NEAR_PX * AHEAD_NEAR_PX) return true;
  }
  return false;
}

/// Fetches the studio ahead on this page once the visitor shows intent:
/// near, focus or press always; [member], a member signed in, after the
/// load at idle; [band], once that element is scrolled past.
export function studioAhead({ member = false, band = null } = {}) {
  const why = aheadSkipped();
  if (why) {
    html.dataset.studioAhead = `skipped ${why}`;
    return;
  }
  html.dataset.studioAhead = "waiting";
  const stop = new AbortController();
  const go = (by) => {
    stop.abort();
    fetchAhead(by);
  };
  // The pointer's place read at most every 100 ms, and always its last:
  // dropping the moves inside the 100 ms dropped where a quick move came
  // to rest, beside Start building (diag_keep_intent, webstart14).
  let looked = -Infinity;
  let last = null;
  let later = 0;
  const look = () => {
    later = 0;
    looked = performance.now();
    if (last && nearStudioLink(last.x, last.y)) go("near");
  };
  addEventListener("pointermove", (event) => {
    if (event.pointerType !== "mouse" && event.pointerType !== "pen") return;
    last = { x: event.clientX, y: event.clientY };
    const wait = 100 - (performance.now() - looked);
    if (wait <= 0) look();
    else if (!later) later = setTimeout(look, wait);
  }, { passive: true, signal: stop.signal });
  stop.signal.addEventListener("abort", () => clearTimeout(later));
  addEventListener("focusin", (event) => {
    if (inStudioLink(event.target)) go("focus");
  }, { signal: stop.signal });
  addEventListener("pointerdown", (event) => {
    if (inStudioLink(event.target)) go("press");
  }, { capture: true, signal: stop.signal });
  if (band && "IntersectionObserver" in window) {
    const past = new IntersectionObserver((seen) => {
      if (seen.some((entry) => !entry.isIntersecting && entry.boundingClientRect.bottom <= 0)) go("scrolled");
    });
    past.observe(band);
    stop.signal.addEventListener("abort", () => past.disconnect());
  }
  if (member && signedIn()) {
    const idle = window.requestIdleCallback || ((work) => setTimeout(work, 300));
    const whenIn = () => setTimeout(() => idle(() => go("member"), { timeout: 4000 }), AHEAD_AFTER_MS);
    if (document.readyState === "complete") whenIn();
    else addEventListener("load", whenIn, { once: true, signal: stop.signal });
  }
}
