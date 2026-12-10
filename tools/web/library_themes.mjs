// /library's every theme, written into the page as it is served (seo2,
// 2026-12-10): each top theme of the catalogue a plain link to its own page,
// /library?theme=<name> (api/_sets.js hubHtml), which lists every set of it
// by year, so every set is three clicks from the home for a crawler that
// runs no script: home > /library > a theme > a set. Before, /library and
// its lists were drawn by web/library.js, and no set was within three
// clicks (seoaudit).
//
//   node tools/web/library_themes.mjs OUT
//
// OUT is the site put together (tools/site.py OUT): its library.html and
// each language's (OUT/de/library.html, ...), where tools/browse_pages.py
// left the mark (THEMES_MARK). tools/deploy.sh runs it after tools/site.py,
// from the catalogue this deploy ships beside the functions
// (assets/generated/set_catalog.json), so the themes and their counts are
// the deployed catalogue's, never a committed copy that goes stale; in each
// language's words (web/<code>/words.json). A page without the mark is
// refused and said; no catalogue leaves the mark as it is, and says so.
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { SITE_LANGS, inLanguage, siteWords } from "../../api/_directory.js";
import { THEMES_MARK, setCatalog, themesHtml } from "../../api/_sets.js";

const out = process.argv[2];
if (!out) {
  console.log("library_themes: name the site's folder (tools/site.py OUT)");
  process.exit(2);
}
const catalogue = setCatalog();
if (!catalogue) {
  console.log("library_themes: no set catalogue (assets/generated/set_catalog.json): /library left without its themes");
  process.exit(0);
}
let trouble = 0;
for (const lang of ["en", ...SITE_LANGS]) {
  const file = join(out, lang === "en" ? "" : lang, "library.html");
  if (!existsSync(file)) continue;
  const page = readFileSync(file, "utf8");
  if (!page.includes(THEMES_MARK)) {
    console.log(`library_themes: ${file} has no ${THEMES_MARK} (tools/browse_pages.py): not written`);
    trouble += 1;
    continue;
  }
  const at = lang === "en" ? "" : `/${lang}`;
  const made = inLanguage(lang, lang === "en" ? null : siteWords(lang), () => themesHtml(catalogue.sets, at));
  writeFileSync(file, page.replace(THEMES_MARK, made));
  console.log(`library_themes: ${file}: ${(made.match(/<li>/g) || []).length} themes`);
}
process.exit(trouble ? 1 : 0);
