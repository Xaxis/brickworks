// The beta's state written into every page the site serves as a file
// (pagefinish, 2026-12-28), as the server writes it into its own pages
// (api/_settings.js sayBeta: <meta name="brickworks-beta"> just before
// web/theme.js, and when it was said), so web/theme.js holds the beta strip's
// room from the first frame, or holds none, on a first visit to /profile, the
// home or the docs too. Before, a file page could not know: it held 32 px on
// a guess and let them go when betabar.js heard the beta was off, moving the
// whole page (CLS 0.023 at 1280). The pages stay files, kept by the CDN; no
// request is made for it on any visit.
//
//   node tools/web/beta_stamp.mjs OUT --beta=open|off
//   node tools/web/beta_stamp.mjs OUT --from=https://brickworks.diy
//
// OUT is the site put together (tools/site.py OUT): every .html under it but
// the app's builds (b/, e/). --from asks that site's GET /api/plans?op=beta_spots
// once (where the pages will be served: tools/deploy.sh passes the live
// site, whose pages these become when the release is promoted). What was
// read, and when, is written; a page already saying it is left as it is.
// Not read (no answer, an odd one), no page is written and that is said:
// theme.js then holds no room on a guess, and an open beta's strip comes on
// a visit's second page. A switch flipped in the console after a deploy
// reaches the files with the next deploy, or a day after this one, when
// theme.js no longer takes the page's word and asks; a browser that heard it
// since (any page the server makes, or the strip's own ask) takes what it heard.
import { readdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { sayBeta } from "../../api/_settings.js";

const args = process.argv.slice(2);
const out = args.find((a) => !a.startsWith("--"));
const option = (name) => (args.find((a) => a.startsWith(`--${name}=`)) || "").slice(name.length + 3);
const given = option("beta");
const from = option("from").replace(/\/+$/, "");
if (!out || (!given && !from) || (given && !["open", "off"].includes(given))) {
  console.log("beta_stamp: OUT --beta=open|off, or OUT --from=ORIGIN");
  process.exit(2);
}

/// The beta as [origin] says it now: "open", "off", or "" (not read).
async function asked(origin) {
  for (let attempt = 0; attempt < 2; attempt++) {
    try {
      const reply = await fetch(`${origin}/api/plans?op=beta_spots`, { headers: { accept: "application/json" },
        signal: AbortSignal.timeout(20000) });
      const body = reply.ok ? await reply.json().catch(() => null) : null;
      return ["open", "off"].includes(body?.beta) ? body.beta : "";
    } catch {
      // Once more: a kept-alive socket the far end closed fails the first.
    }
  }
  return "";
}

/// Every page under [dir], the app's builds left out.
function pages(dir, top = true) {
  const found = [];
  for (const name of readdirSync(dir)) {
    if (top && (name === "b" || name === "e")) continue;
    const at = join(dir, name);
    if (statSync(at).isDirectory()) found.push(...pages(at, false));
    else if (name.endsWith(".html")) found.push(at);
  }
  return found;
}

const said = given || (await asked(from));
if (!said) {
  console.log(`beta_stamp: the beta not read from ${from}: no page says it (theme.js holds no room on a guess)`);
  process.exit(0);
}
const at = Date.now();
let stamped = 0;
let kept = 0;
let without = 0;
for (const file of pages(out)) {
  const page = readFileSync(file, "utf8");
  if (page.includes('<meta name="brickworks-beta"')) {
    kept += 1;
    continue;
  }
  const made = sayBeta(page, said, at);
  if (made === page) {
    // No web/theme.js (a page that draws no strip): nothing to say.
    without += 1;
    continue;
  }
  writeFileSync(file, made);
  stamped += 1;
}
console.log(`beta_stamp: the beta ${said}${given ? "" : ` (as ${from} said it)`}: ${stamped} pages say so`
  + `${kept ? `, ${kept} said it already` : ""}${without ? `, ${without} without theme.js` : ""}`);
