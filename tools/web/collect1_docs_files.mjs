// The files the docs' pictures of "Your sets and minifigures" are answered
// from (docs-site/pictures/my-sets-and-minifigures.json, collect1): made by
// the real code from this checkout's catalogues, so a picture shows what the
// site draws, and the minifigures' and sets' own pictures as our storage has
// them (tools/set_pictures.py's WebPs on this machine).
//
//   node tools/web/collect1_docs_files.mjs        writes docs-site/pictures/files/collect1-*
//
// Answers: the Minifigures tab on Star Wars (op=figs), the sets' tab on
// 10497 (op=library), a card's keeps (Galaxy Explorer had twice and
// wanted), and a profile's Collection (op=my_collection) of four sets and
// four minifigures, one wanted set.
import { copyFileSync, existsSync, mkdirSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import * as S from "../../api/_sets.js";
import * as F from "../../api/_figs.js";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const files = path.join(root, "docs-site/pictures/files");
const vendor = path.join(root, "vendor/rebrickable");
mkdirSync(files, { recursive: true });
const catalogue = S.setCatalog();
const figs = F.figCatalog();
const wrote = [];
const json = (name, value) => {
  writeFileSync(path.join(files, name), `${JSON.stringify(value, null, 1)}\n`);
  wrote.push(name);
};
const picture = (from, name) => {
  if (!existsSync(from)) throw new Error(`no picture ${from}: run tools/set_pictures.py (--figs) first`);
  copyFileSync(from, path.join(files, name));
  wrote.push(name);
};
const figPicture = (fig) => picture(path.join(vendor, "fig_pictures/cut2/card", `${fig}.webp`), `collect1-${fig}.webp`);
const setPicture = (set) => picture(path.join(vendor, "set_pictures/webp/card", `${set}.webp`), `collect1-set-${set}.webp`);

// The Minifigures tab on Star Wars: its first page, every card's picture
// shown (each one that has one in our storage).
const asked = F.askFigs({ theme: "Star Wars" });
const found = F.searchFigs(figs.figs, asked);
const shown = found.figs.slice(0, 8);
json("collect1-figs-star-wars.json", {
  figs: found.figs.map((entry) => ({ ...F.figCard(entry), figure: { ...F.figCard(entry).figure,
    picture: shown.includes(entry) ? `/library/fig/${entry.fig}.webp` : "" } })),
  total: found.total, page: 1, pages: found.pages, near: false, meant: "", per_page: F.FIGS_PER_PAGE, of: figs.figs.length,
  asked, themes: F.figThemes(figs.figs), decades: F.figDecades(figs.figs), sorts: F.FIG_SORTS, credit: S.CREDIT,
});
for (const entry of shown) figPicture(entry.fig);

// The sets' tab on 10497: Galaxy Explorer's card.
const galaxy = S.catalogSet("10497-1");
json("collect1-library-10497.json", { models: [S.catalogCard(galaxy)], total: 1, page: 1, pages: 1, near: false, meant: "",
  per_page: 24, of: catalogue.sets.length, with_3d: 0, asked: S.askSets({ q: "10497" }), themes: [], decades: [], years: [],
  sizes: {}, sorts: S.SETS_SORTS, credit: S.CREDIT });
setPicture("10497-1");

// A profile's Collection: four sets (one twice), four minifigures (one
// twice), Galaxy Explorer's neighbour wanted.
const sets = [["10497-1", 2], ["6080-1", 1], ["10297-1", 1], ["75313-1", 1]].map(([set, qty]) => [S.catalogSet(set), qty]);
const had = [["fig-000144", 2], ...shown.slice(0, 3).map((entry) => [entry.fig, 1])].map(([fig, qty]) => [F.catalogFig(fig), qty]);
const card = (entry, qty, fig) => ({ ...(fig ? F.figCard(entry) : S.catalogCard(entry)), owned_qty: qty });
const wanted = [S.catalogSet("10305-1")];
const themes = new Set([...sets.map(([one]) => one.theme[0]), ...had.map(([one]) => one.theme[0])].filter(Boolean));
json("collect1-my-collection.json", {
  totals: { sets: sets.reduce((n, [, q]) => n + q, 0), unique: sets.length,
    parts: sets.reduce((n, [one, q]) => n + one.parts * q, 0),
    figs: sets.reduce((n, [one, q]) => n + one.figs * q, 0) + had.reduce((n, [, q]) => n + q, 0),
    themes: themes.size, wanted: wanted.length },
  shows: false,
  have: { sets: sets.map(([one, q]) => ({ ...card(one, q, false), library: { ...S.catalogCard(one).library,
    picture: `/library/set/${one.set}.webp` } })),
  figs: had.map(([one, q]) => ({ ...card(one, q, true), figure: { ...F.figCard(one).figure, picture: `/library/fig/${one.fig}.webp` } })),
  others: [] },
  want: { sets: wanted.map((one) => ({ ...S.catalogCard(one), library: { ...S.catalogCard(one).library,
    picture: `/library/set/${one.set}.webp` } })), figs: [] },
});
for (const [one] of sets) if (one.set !== "10497-1") setPicture(one.set);
for (const one of wanted) setPicture(one.set);
for (const [one] of had) if (!shown.includes(one)) figPicture(one.fig);
console.log(`collect1 docs files: ${wrote.length} written to docs-site/pictures/files/`);
console.log(JSON.stringify({ figs: shown.map((one) => one.fig), had: had.map(([one]) => one.fig),
  sets: sets.map(([one]) => one.set), wanted: wanted.map((one) => one.set) }));
