// How many parts each LDraw file needs as the site's publish counts them
// (api/share.js checkModel: every part through its sub-models, a flexible
// part's pieces as one), for tools/library_build.py's index: a file from
// disk with too few or too many of them for either to hold half the other's
// is held to that model without fetching it (src/net/library_credit.gd).
//
//   node tools/library_needs.mjs FILE...   prints {"FILE": count or null}
//
// null for a file checkModel refuses.
import { readFileSync } from "node:fs";

const { checkModel } = await import(new URL("../api/share.js", import.meta.url).href);
const out = {};
for (const path of process.argv.slice(2)) {
  try {
    out[path] = checkModel(readFileSync(path, "utf8")).needs.reduce((all, [, , count]) => all + count, 0);
  } catch {
    out[path] = null;
  }
}
process.stdout.write(JSON.stringify(out));
