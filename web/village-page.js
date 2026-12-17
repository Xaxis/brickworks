// The village's page (/village, api/_village.js villagePage): the picture
// turns into the village in 3D on a press (web/start3d.js), Find my house
// and Share your house show once the visitor signed in has one, and each
// house's Report opens the site's report dialog, which hides the house from
// the village until the site's owner has looked (api/people.js report, with
// village).
import { call, say, signedIn } from "/account.js";
import { openReport } from "/report.js";
import { sheetFor, wireShare } from "/share-sheet.js";
import { start3d } from "/start3d.js";

const big = document.querySelector(".village-view .big");
if (big) start3d(big);

// Find my house: the visitor's own plot, ringed, once they are known.
const mine = document.getElementById("village-mine");
const share = document.getElementById("village-share");
const tests = new URLSearchParams(location.search).has("tests");
async function findMine() {
  if (!mine || !signedIn()) return;
  const answer = await call("/api/share?op=village_mine").catch(() => null);
  const plot = Number(answer?.body?.plot) || 0;
  if (!plot) return;
  const here = Number(new URLSearchParams(location.search).get("house")) || 0;
  mine.href = `${mine.getAttribute("href").split("?")[0]}?house=${plot}${tests ? "&tests=1" : ""}`;
  mine.hidden = here === plot;
  shareMine(plot);
  window.brickworksVillage = { ...(window.brickworksVillage || {}), mine: plot };
}

// Share your house (uxaudit13 #5): the one thing the village is for, showing
// a friend, as the site's share sheet: its link (the one that unfurls as
// the house, ringed), Copy link, the places to post it and, on a phone, the
// phone's own sheet. Its owner's first act, so the page's primary; and on
// their house's own card in place of Report (nobody reports their own), which
// is where a phone opening ?house=N scrolls to.
function shareMine(plot) {
  // An account's plot never changes: wired once.
  if (!share || share.dataset.plot) return;
  share.dataset.plot = String(plot);
  const url = `${location.origin}/village?house=${plot}${tests ? "&tests=1" : ""}`;
  const sheet = sheetFor({ url, name: say("House no. {n}", { n: plot }),
    about: say("Its link opens the village with your house ringed, and shows it as a picture where you post it."),
    text: say("My first house in the Brickworks village"), image: `${location.origin}/village/${plot}.png` });
  wireShare(share, sheet);
  share.classList.remove("ghost");
  // Their house where the street's count was, "share it" opening the same
  // sheet (uxaudit14 #10: house no. 1's owner was told theirs "could be next
  // door"). Build your house, and the words that sell it, are for those
  // without one; the plot waiting is the next builder's.
  const lede = document.querySelector(".village-head .lede");
  if (lede) {
    const link = Object.assign(document.createElement("button"), { type: "button", className: "link", id: "village-lede-share",
      textContent: say("share it") });
    link.setAttribute("aria-haspopup", "dialog");
    const [before, after = ""] = say("Your house is no. {n}: {share}", { n: plot }).split("{share}");
    lede.replaceChildren(before, link, after);
    wireShare(link, sheet);
  }
  for (const pitch of document.querySelectorAll(".village-acts .cta.start, .village-head > .note")) pitch.hidden = true;
  const waiting = document.querySelector(".village-waiting[data-plot] > span:last-child");
  if (waiting) waiting.textContent = say("Plot no. {n} is waiting for the next house.", { n: waiting.parentElement.dataset.plot });
  const report = document.querySelector(`#house-${plot} [data-report-house]`);
  if (report) {
    const card = Object.assign(document.createElement("button"), { type: "button", className: "pill house-share",
      textContent: say("Share your house") });
    card.setAttribute("aria-haspopup", "dialog");
    report.replaceWith(card);
    wireShare(card, sheet);
  }
}
findMine();
addEventListener("brickworks:signed-in", findMine);

for (const button of document.querySelectorAll("[data-report-house]")) {
  button.addEventListener("click", () => openReport({ model: button.dataset.reportHouse, village: true }, say("this house")));
}

// The asked-for house in view, lit in the list (?house=N).
const lit = document.querySelector(".house.lit");
if (lit && !matchMedia("(prefers-reduced-motion: reduce)").matches) lit.scrollIntoView({ block: "nearest" });
