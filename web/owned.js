// How much of each model on a page the person signed in owns, said on its
// card or post wherever the page drew it without (canbuild, 2026-12-10):
// "You have 87% · Build it", from half up, the gallery card's own line
// (web/card.js ownedHtml). The gallery's list says it of its own cards
// (api/share.js op=list&mine=1); the home feed's Following and this week's
// pick, a profile's models, a set's versions and a model's More like this
// are drawn for everybody (a CDN keeps the pages and most answers), so what
// is the person's own is asked here, a page's worth at once
// (/api/share?op=owned&ids=..., 60 at a time), whatever draws the cards and
// whenever (a page of cards drawn later is seen as it arrives), as
// web/keep.js asks what they keep.
//
// Signed out, nothing is asked and nothing changes. Somebody with no
// collection is asked once a page: the answer says so, and nothing more is
// asked. Their share is theirs alone: the API reads the account from the
// session, never from the page.
import { call, signedIn } from "/account.js";
import { ownedHtml } from "/card.js";

const MODEL = /^[A-Za-z0-9]{10}$/;
/// Cards and posts that can say a share: a model's, with its id.
const HOLDERS = "article.post.build[data-id], article.model[data-id]";
const MOST = 60;

/// What is known: id -> {pieces, have, shaped}, or null for a model with
/// no share to say (not counted, under half is still a share: kept).
const known = new Map();
const waiting = new Set();
/// No collection: nothing to say anywhere, so nothing more is asked.
let none = false;

/// [holder]'s line, from what is known of it, once.
function paint(holder) {
  const id = holder.dataset.id;
  const share = known.get(id);
  holder.dataset.owned = share ? `${share.have}/${share.pieces}` : "";
  if (!share || holder.querySelector(".owned")) return;
  if (holder.matches("article.post")) {
    const html = ownedHtml(share, { tag: "p", className: "post-owned" });
    const after = holder.querySelector(".post-made") || holder.querySelector(".post-title");
    if (html && after) after.insertAdjacentHTML("afterend", html);
    return;
  }
  // A set of the library's card says what is owned of it its own way.
  if (holder.querySelector("[data-keep^='set:']")) return;
  const html = ownedHtml(share);
  const words = holder.querySelector(".words");
  if (!html || !words) return;
  // Over the card's ways into the studio (card.js goHtml), its Build it
  // right under the line that says how much of it they have.
  const social = words.querySelector(":scope > :is(.go, .pick-go, .social)");
  if (social) social.insertAdjacentHTML("beforebegin", html);
  else words.insertAdjacentHTML("beforeend", html);
}

/// Every card and post in [root] with no share said: painted from what is
/// known, the rest asked of the server together, a moment after the last
/// one arrives.
export function seeShares(root = document) {
  if (none || !signedIn()) return;
  const holders = [...(root.matches?.(HOLDERS) ? [root] : []), ...root.querySelectorAll(HOLDERS)];
  for (const holder of holders) {
    const id = holder.dataset.id || "";
    if (!MODEL.test(id) || holder.hasAttribute("data-owned")) continue;
    if (known.has(id)) paint(holder);
    else waiting.add(id);
  }
  if (waiting.size) {
    clearTimeout(seeShares.timer);
    seeShares.timer = setTimeout(ask, 30);
  }
}

/// The models waiting, asked MOST at a time, and each card painted.
async function ask() {
  const ids = [...waiting];
  waiting.clear();
  const asks = [];
  for (let at = 0; at < ids.length; at += MOST) asks.push(askSome(ids.slice(at, at + MOST)));
  await Promise.all(asks);
  document.documentElement.dataset.ownedShares = none ? "none" : String(known.size);
}

async function askSome(ids) {
  const answer = await call(`/api/share?op=owned&ids=${ids.join(",")}`).catch(() => null);
  if (!answer || answer.status !== 200 || !answer.body) return;
  if (answer.body.collection === false) {
    none = true;
    return;
  }
  const shares = answer.body.shares && typeof answer.body.shares === "object" ? answer.body.shares : {};
  for (const id of ids) {
    const one = shares[id];
    known.set(id, one && Number(one.pieces) > 0 ? { pieces: Number(one.pieces), have: Number(one.have) || 0,
      shaped: Number(one.shaped) || 0 } : null);
  }
  for (const holder of document.querySelectorAll(HOLDERS)) {
    if (ids.includes(holder.dataset.id) && !holder.hasAttribute("data-owned")) paint(holder);
  }
}

/// What is known of model [id] ({pieces, have, shaped}), asked now if it is
/// not: null for none, signed out or no collection. For a model's own page.
export async function shareOf(id) {
  if (!MODEL.test(String(id)) || !signedIn()) return null;
  if (!known.has(id) && !none) await askSome([id]);
  return known.get(id) || null;
}

/// The person signed in or out on this page: what was known was someone
/// else's, or no one's.
addEventListener("brickworks:signed-in-done", () => {
  known.clear();
  none = false;
  seeShares();
});

seeShares();
new MutationObserver((changes) => {
  if (none) return;
  for (const change of changes) {
    for (const node of change.addedNodes) {
      if (node.nodeType === 1 && (node.matches(HOLDERS) || node.querySelector(HOLDERS))) seeShares(node);
    }
  }
}).observe(document.body || document.documentElement, { childList: true, subtree: true });
