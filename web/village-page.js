// The village's page (/village, api/_village.js villagePage): the picture
// turns into the village in 3D on a press (web/start3d.js), Find my house
// shows once the visitor signed in has one, and each house's Report opens
// the site's report dialog, which hides the house from the village until
// the site's owner has looked (api/people.js report, with village).
import { call, say, signedIn } from "/account.js";
import { openReport } from "/report.js";
import { start3d } from "/start3d.js";

const big = document.querySelector(".village-view .big");
if (big) start3d(big);

// Find my house: the visitor's own plot, ringed, once they are known.
const mine = document.getElementById("village-mine");
const tests = new URLSearchParams(location.search).has("tests");
async function findMine() {
  if (!mine || !signedIn()) return;
  const answer = await call("/api/share?op=village_mine").catch(() => null);
  const plot = Number(answer?.body?.plot) || 0;
  if (!plot) return;
  const here = Number(new URLSearchParams(location.search).get("house")) || 0;
  mine.href = `${mine.getAttribute("href").split("?")[0]}?house=${plot}${tests ? "&tests=1" : ""}`;
  mine.hidden = here === plot;
  window.brickworksVillage = { ...(window.brickworksVillage || {}), mine: plot };
}
findMine();
addEventListener("brickworks:signed-in", findMine);

for (const button of document.querySelectorAll("[data-report-house]")) {
  button.addEventListener("click", () => openReport({ model: button.dataset.reportHouse, village: true }, say("this house")));
}

// The asked-for house in view, lit in the list (?house=N).
const lit = document.querySelector(".house.lit");
if (lit && !matchMedia("(prefers-reduced-motion: reduce)").matches) lit.scrollIntoView({ block: "nearest" });
