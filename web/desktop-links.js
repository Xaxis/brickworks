// The desktop app, for a browser that has it (desktopparity, 2026-12-14): a
// link into the studio (/app, /app?copy=ID, ?view=, ?library=, Build together)
// opens in the installed app, as Zoom's and Figma's do, with the web's studio
// a press away. web/notice.js loads this only in a browser the desktop app
// itself opened a page of this site in (src/ui/outside.gd marked: ?app=desktop,
// kept here as brickworks.desktop and taken out of the address), so nobody
// else's link changes at all.
//
// The link's own address stays the web's: the app is asked through a
// brickworks: link in a frame of its own (the Linux packages register it,
// tools/release.py desktop_entry; the app reads it, src/net/app_link.gd), so the
// page stays as it is whether anything answers or not. A toast says it is
// opening there, with Open it here instead: the web's studio, as the link
// says, and this browser no longer sends its links to the app (it may not have
// it any more), until the app opens a page here again.
import { toast } from "/toast.js";

const KEY = "brickworks.desktop";
const SCHEME = "brickworks://brickworks.diy";

const say = (words) => (globalThis.brickworksLang ? globalThis.brickworksLang.say(words) : words);

function forget() {
  try {
    localStorage.removeItem(KEY);
  } catch {}
}

// A page the app opened: kept for this browser, and the word out of the address.
const here = new URL(location.href);
if (here.searchParams.get("app") === "desktop") {
  try {
    localStorage.setItem(KEY, "1");
  } catch {}
  here.searchParams.delete("app");
  history.replaceState(history.state, "", here.pathname + here.search + here.hash);
}
let kept = null;
try {
  kept = localStorage.getItem(KEY);
} catch {}

/// Where the press goes in the app: its address on this site as a brickworks:
/// link, or null for anything that is not a link into the studio.
export function inApp(link) {
  if (!(link instanceof HTMLAnchorElement) || !link.href || (link.target && link.target !== "_self")) return null;
  if (link.hasAttribute("download")) return null;
  const to = new URL(link.href, location.href);
  if (to.origin !== location.origin || to.pathname !== "/app") return null;
  return SCHEME + to.pathname + to.search;
}

/// [app] (a brickworks: link) asked of the app, the page left as it is, said
/// in a toast whose Open it here instead runs [here] and forgets the app.
function openInApp(app, here) {
  const frame = document.createElement("iframe");
  frame.hidden = true;
  frame.setAttribute("aria-hidden", "true");
  frame.dataset.desktopApp = app;
  frame.src = app;
  document.body.append(frame);
  setTimeout(() => frame.remove(), 30000);
  toast(say("Opening in the desktop app…"), {
    action: {
      label: say("Open it here instead"),
      run: () => {
        forget();
        here();
      },
    },
  });
}

document.addEventListener("click", (event) => {
  if (kept !== "1" || event.button !== 0 || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
  const link = event.target instanceof Element ? event.target.closest("a[href]") : null;
  const app = inApp(link);
  if (!app) return;
  // Before the page's own handlers (a studio fetched ahead, a phone's
  // question): the press is the app's now.
  event.preventDefault();
  event.stopImmediatePropagation();
  const web = link.href;
  openInApp(app, () => location.assign(web));
}, true);

// A model's page offers the app by name (uxaudit14 #3: a link sent in a chat
// opens the browser on Linux, and its acts all led to the web's studio): Open
// in the desktop app, beside its acts, opening this model in a tab of the app
// (src/net/app_link.gd: /m/ID). Here instead, the page stays, without it.
const model = document.querySelector("body[data-id] .model-page .actions");
const id = document.body.dataset.id || "";
if (kept === "1" && model && /^[A-Za-z0-9]{10}$/.test(id) && !model.querySelector("[data-desktop-open]")) {
  const offer = Object.assign(document.createElement("button"), { type: "button", className: "cta ghost",
    textContent: say("Open in the desktop app") });
  offer.dataset.desktopOpen = `${SCHEME}/m/${id}`;
  offer.title = say("Opens this model in a tab of the Brickworks app on this computer");
  offer.addEventListener("click", () => openInApp(offer.dataset.desktopOpen, () => offer.remove()));
  model.append(offer);
}
