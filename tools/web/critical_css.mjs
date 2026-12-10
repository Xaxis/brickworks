// The first screen's CSS written into the site's own pages (seo2,
// 2026-12-10): the home and the gallery, in every language, each carrying
// the rules of the stylesheets it names that it could be drawn with, and
// naming the sheets themselves so that no browser waits for them before it
// draws (api/_critical.js says how and why).
//
//   node tools/web/critical_css.mjs OUT                 the pages in OUT, rewritten
//   node tools/web/critical_css.mjs --script-words FILE  the words of the scripts the
//                                                       functions' pages name, for
//                                                       tools/package_api.sh
//
// OUT is the site put together (tools/site.py OUT, then whatever else writes
// its pages: tools/web/home_shelf.mjs's first posts and the gallery's first
// cards). tools/deploy.sh runs it after them all, as the last step that
// writes a page: a rule for markup written into a page after it would be
// left to the sheet. Its sheets are read from OUT under the names the pages
// give them (/site.<hash>.css), and its scripts' words from OUT too. A page
// it cannot read, or one already drawn so, is left as it is and said.
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { PAGE_SCRIPTS, SHEETS, firstScreen, importsOf, scriptTableOf, scriptWords, scriptsOf } from "../../api/_critical.js";

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "../..");
/// The pages drawn so, in English and in each language's copy. Not the
/// home: its first screen is the studio's poster, and with its 99 KB of
/// rules inline Lighthouse's phone put that picture 0.4-0.7 s later in each
/// of nine runs against three before it (seo2), the sheets asked late or
/// not; it waits for site.css as before.
export const PAGES = ["gallery.html"];
const LANGS = ["", "de", "fr", "es"];

/// [out]'s file at the site's address [src], or null.
const fileOf = (out, src) => {
  const path = join(out, src);
  return path.startsWith(out) && existsSync(path) ? readFileSync(path, "utf8") : null;
};

/// Each of PAGES in [out] drawn first by its own CSS: [{page, inline, before, after}].
export function writePages(out) {
  const sheet = (href) => {
    const name = (/^\/([a-z0-9]+)(?:\.[0-9a-f]{10})?\.css$/.exec(href) || [])[1];
    return SHEETS.includes(name) ? fileOf(out, href) : null;
  };
  const known = new Map();
  const words = (src) => {
    if (!known.has(src)) {
      const all = new Set();
      for (const one of scriptsOf([src], (s) => importsOf(s, fileOf(out, s) ?? ""))) {
        for (const word of scriptWords(fileOf(out, one) ?? "")) all.add(word);
      }
      known.set(src, fileOf(out, src) === null ? null : all);
    }
    return known.get(src);
  };
  const done = [];
  for (const lang of LANGS) {
    for (const name of PAGES) {
      const path = join(out, lang, name);
      if (!existsSync(path)) continue;
      const before = readFileSync(path, "utf8");
      const after = firstScreen(before, { sheet, words });
      const inline = (/<style data-critical>([\s\S]*?)<\/style>/.exec(after) || ["", ""])[1].length;
      if (after !== before) writeFileSync(path, after);
      done.push({ page: join(lang, name), inline, before: before.length, after: after.length });
    }
  }
  return done;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const args = process.argv.slice(2);
  if (args[0] === "--script-words") {
    if (!args[1]) {
      console.error("critical_css: --script-words FILE");
      process.exit(2);
    }
    const read = (src) => (existsSync(join(ROOT, "web", src)) ? readFileSync(join(ROOT, "web", src), "utf8") : null);
    writeFileSync(args[1], JSON.stringify(scriptTableOf(PAGE_SCRIPTS, read)));
    process.exit(0);
  }
  const out = args.find((a) => !a.startsWith("--"));
  if (!out || !existsSync(out)) {
    console.error("critical_css: name the site put together (tools/site.py OUT)");
    process.exit(2);
  }
  const done = writePages(resolve(out));
  for (const one of done) {
    console.log(`critical_css: ${one.page}: ${one.inline ? `${one.inline} bytes of its sheets inline` : "left as it was"}`);
  }
  if (!done.length) {
    console.error("critical_css: no page to draw (gallery.html)");
    process.exit(1);
  }
}
