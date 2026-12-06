// A page the CDN keeps for minutes (pagecache, 2026-12-05;
// api/_directory.js PAGE_KEPT: a model's, a person's, Talk's) says when it
// was made, in <meta name="made"> (ms). What changes on it is the page's to
// ask for itself (counts with a model's comments, followers with Follow);
// and the person it is about (a model's owner, the person on their own
// page), given a copy made before what they changed, has it asked anew.

const MADE = Number(document.querySelector('meta[name="made"]')?.content || 0);
// The person's own copy is asked anew once it is older than this.
const STALE_MS = 60 * 1000;
// Looked at once a page: the comments are read again after each comment
// and the Follow button drawn again after each press, and a person a minute
// into their own page was not to have it loaded again under what they typed.
let looked = false;

/// Whether this page is one the CDN keeps for minutes.
export function keptPage() {
  return MADE > 0;
}

/// For the page's own person: a copy made over a minute ago asked anew,
/// once, under an address the CDN has not kept (?fresh=), and that address
/// put back to the page's own after. True while it is being asked (the
/// caller draws nothing more).
export function freshForOwner() {
  if (looked) return false;
  looked = true;
  const at = new URL(location.href);
  if (at.searchParams.has("fresh")) {
    at.searchParams.delete("fresh");
    history.replaceState(history.state, "", at);
    return false;
  }
  if (!MADE || Date.now() - MADE < STALE_MS) return false;
  at.searchParams.set("fresh", String(Date.now()));
  location.replace(at);
  return true;
}
