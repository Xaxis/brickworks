"""Every set in the catalogue a page (sets364, 2026-10-29): /library lists
every set Rebrickable's catalogue has, beside LDraw's 3D models of a few
hundred, and /library/set/<number> is each one's page.

These drive the real code with a catalogue of their own: tools/set_catalog.py
chooses the parts a set's picture is drawn from; api/_sets.js reads the
catalogue at the edge, searches and filters it, says what a person owns of a
set, and writes its page; web/card.js draws a set's card; api/share.js
answers the list, the pages and the sitemaps. tools/web/sets_flow.mjs drives
them in a browser on a deployment.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
import sys
from pathlib import Path
from typing import Any

import pytest

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

needs_node = pytest.mark.skipif(shutil.which("node") is None, reason="no node here")

# Six sets as tools/set_catalog.py writes them: a theme inside a theme, a
# set with an LDraw model, one with sets packed in it, one with no parts;
# and whose own picture is in our storage (the last column, setpics): the
# Falcon's, though its LDraw model's render is shown, and the Lamborghini's,
# though its parts could be drawn. The Galaxy Explorer has none of its own.
CATALOG = {
    "format": 1,
    "themes": {"1": ["Technic", None], "158": ["Star Wars", None], "171": ["Ultimate Collector Series", 158],
               "721": ["Icons", None], "501": ["Gear", None]},
    "sets": [
        ["10179-1", "Millennium Falcon", 2007, 171, 5205, 5, 295, 1],
        ["10497-1", "Galaxy Explorer", 2022, 721, 1278, 4, 302, 0],
        ["42115-1", "Lamborghini Sián FKP 37", 2020, 1, 3696, 0, 380, 1],
        ["4488-1", "Millennium Falcon - Mini", 2003, 158, 87, 0, 40, 0],
        ["853900-1", "Key Chain Falcon", 2019, 501, 0, 0, 0, 0],
        ["214.1-1", "Bricks and Plates", 2026, 1, 12, 0, 3, 0],
    ],
    "inside": {"10179-1": [["4488-1", 2]]},
    "picks": {"10497-1": ["3068bp58/15", "3009p50/1"], "42115-1": ["68577/82"]},
}
# LDraw's models: one of 10179-1, and another build of it.
MODELS = [
    {"id": "omr-10179-1", "set": "10179-1", "name": "Millennium Falcon", "author": "Roland Dahl",
     "page": "https://library.ldraw.org/omr/sets/320", "alternate_of": ""},
    {"id": "omr-10179-1_B", "set": "10179-1", "name": "Millennium Falcon — B model", "author": "Somebody",
     "page": "https://library.ldraw.org/omr/sets/321", "alternate_of": "10179-1"},
]


def node(script: str) -> Any:
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=120)
    assert done.returncode == 0, done.stderr[-2000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


SETS = f"""
import * as S from "./api/_sets.js";
const catalog = S.useCatalog({json.dumps(CATALOG)});
const models = S.modelsBySet({json.dumps(MODELS)});
const ids = (ask) => S.searchCatalog(catalog.sets, S.askSets(ask), models).sets.map((one) => one.set);
"""


def test_picks_are_a_set_s_rarest_parts_that_can_be_drawn() -> None:
    import set_catalog
    records = {
        "a-1": {"p": [["3001", 4, 10], ["rare", 1, 1], ["sticker", 1, 1], ["tiny", 1, 1], ["torso1", 1, 1],
                      ["torso2", 1, 1], ["torso3", 1, 1]]},
        "b-1": {"p": [["3001", 4, 2]]},
        "c-1": {"p": [["3001", 1, 1], ["rare", 1, 1]]},
    }
    parts = {
        "3001": {"mesh": "m1", "category": "Brick", "size_ldu": [80, 24, 40], "triangles": 500},
        "rare": {"mesh": "m2", "category": "Slope", "size_ldu": [40, 24, 40], "triangles": 500},
        "sticker": {"mesh": "m3", "category": "Sticker", "size_ldu": [40, 1, 40], "triangles": 10},
        "tiny": {"mesh": "m4", "category": "Plate", "size_ldu": [8, 8, 8], "triangles": 10},
        "torso1": {"mesh": "m5", "category": "Minifig", "size_ldu": [40, 32, 20], "triangles": 900},
        "torso2": {"mesh": "m6", "category": "Minifig", "size_ldu": [40, 32, 20], "triangles": 900},
        "torso3": {"mesh": "m7", "category": "Minifig", "size_ldu": [40, 32, 20], "triangles": 900},
    }
    picked = set_catalog.picks(records, parts)
    # Each torso is in one set, rarer than "rare" (two) and 3001 (three),
    # but only two of a figure's; no sticker, nothing too small to see.
    assert picked["a-1"] == ["torso1/1", "torso2/1", "rare/1", "3001/4"]
    assert picked["b-1"] == ["3001/4"]
    assert "sticker/1" not in picked["a-1"] and "tiny/1" not in picked["a-1"]


@pytest.mark.skipif(not (ROOT / "vendor" / "rebrickable" / "sets.csv.gz").exists()
                    or not (ROOT / "assets" / "generated" / "sets" / "000.json").exists(),
                    reason="no vendored catalogue or set shards here")
def test_the_whole_catalogue_is_written() -> None:
    import set_catalog
    made = set_catalog.build()
    by = {row[0]: row for row in made["sets"]}
    assert len(made["sets"]) > 25000
    # 10497-1 Galaxy Explorer, 2022, Icons: its list's parts and lots, and its figures.
    assert by["10497-1"][1:4] == ["Galaxy Explorer", 2022, 721] and by["10497-1"][4] > 1000 and by["10497-1"][5] == 4
    assert made["themes"]["171"][1] == 158
    assert len(made["picks"]["10497-1"]) == set_catalog.PICKS
    assert all(re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9.-]{0,29}", row[0]) for row in made["sets"])
    # Each row says whether the set's own picture is up (tools/set_pictures.py's list).
    assert all(len(row) == 8 and row[7] in (0, 1) for row in made["sets"])
    assert {row[0] for row in made["sets"] if row[7]} <= set_catalog.photos()


def test_the_sets_with_their_own_picture_are_those_listed_as_up(tmp_path: Path) -> None:
    import set_catalog
    listed = tmp_path / "set_pictures.json"
    assert set_catalog.photos(listed) == set()
    listed.write_text(json.dumps({"made": "2026-10-30", "sets": ["7985-1", "10497-1", 7]}))
    assert set_catalog.photos(listed) == {"7985-1", "10497-1"}
    listed.write_text("not json")
    assert set_catalog.photos(listed) == set()


@needs_node
def test_it_reads_a_set_by_its_number_and_its_theme_s_path() -> None:
    said = node(SETS + """
const one = S.catalogSet("10179-1");
console.log(JSON.stringify({ n: catalog.sets.length, theme: one.theme, plain: S.catalogSet("10497").set,
  upper: S.catalogSet("10497-1".toUpperCase())?.set ?? null, dot: S.catalogSet("214.1-1")?.name ?? null,
  none: S.catalogSet("nosuch-1"), bad: S.catalogSet("../etc"), inside: one.inside, tree: S.themeTree(catalog.sets),
  years: S.yearsOf(catalog.sets) }));""")
    assert said["n"] == 6
    assert said["theme"] == ["Star Wars", "Ultimate Collector Series"]
    assert said["plain"] == "10497-1" and said["upper"] == "10497-1" and said["dot"] == "Bricks and Plates"
    assert said["none"] is None and said["bad"] is None
    assert said["inside"] == [["4488-1", 2]]
    # Gear has no set with parts, so no pill.
    assert [one["name"] for one in said["tree"]] == ["Icons", "Star Wars", "Technic"]
    assert said["tree"][1] == {"name": "Star Wars", "n": 2, "sub": [{"name": "Ultimate Collector Series", "n": 1}]}
    # The key chain's 2019 has no set with parts in it.
    assert said["years"] == {"decades": ["2020s", "2000s"], "years": [2026, 2022, 2020, 2007, 2003]}


@needs_node
def test_it_searches_and_filters_every_set() -> None:
    said = node(SETS + """
console.log(JSON.stringify({
  browse: ids({}), newest: ids({ sort: "newest" }), number: ids({ q: "4488" }), words: ids({ q: "falcon" }), gear: ids({ q: "key chain" }),
  theme: ids({ theme: "Star Wars" }), inner: ids({ theme: "Star Wars > Ultimate Collector Series" }),
  decade: ids({ decade: "2020s" }), year: ids({ year: "2022" }), large: ids({ size: "large" }),
  model: ids({ model: "3d" }), figs: ids({ figs: "with" }), none: ids({ figs: "none", theme: "Technic" }),
  oldest: ids({ sort: "oldest" }), name: ids({ sort: "name" }),
  junk: S.askSets({ sort: "price", size: "huge", decade: "1890s", year: "12", model: "yes", figs: "x", page: "-3" }),
}));""")
    # Browsed, the sets built in 3D first, since only their picture is the set:
    # a library opened on 24 sets drawn from their parts showed no set at all.
    assert said["browse"] == ["10179-1", "214.1-1", "10497-1", "42115-1", "4488-1"]
    # Newest first when asked, and a year's biggest first; a key chain with no parts left out.
    assert said["newest"] == ["214.1-1", "10497-1", "42115-1", "10179-1", "4488-1"]
    # A number is its set first; words find the key chain too, in best match
    # order: the sets to build first, the biggest first, and the key chain after.
    assert said["number"] == ["4488-1"]
    assert said["words"] == ["10179-1", "4488-1", "853900-1"]
    assert said["gear"] == ["853900-1"]
    assert said["theme"] == ["10179-1", "4488-1"] and said["inner"] == ["10179-1"]
    assert said["decade"] == ["214.1-1", "10497-1", "42115-1"] and said["year"] == ["10497-1"]
    assert said["large"] == ["10179-1", "10497-1", "42115-1"]
    assert said["model"] == ["10179-1"]
    assert said["figs"] == ["10179-1", "10497-1"] and said["none"] == ["214.1-1", "42115-1"]
    assert said["oldest"][0] == "4488-1" and said["name"][0] == "214.1-1"
    assert said["junk"] == {"q": "", "theme": "", "decade": "", "year": 0, "size": "", "model": "", "figs": "",
                            "sort": "built", "page": 1}


@needs_node
def test_a_set_s_card_names_its_page_its_picture_and_its_3d_model() -> None:
    said = node(SETS + """
import { cardHtml } from "./web/card.js";
const card = (n) => S.catalogCard(S.catalogSet(n), models);
console.log(JSON.stringify({ falcon: card("10179-1"), explorer: card("10497-1"), chain: card("853900-1"),
  falconHtml: cardHtml(card("10179-1")), explorerHtml: cardHtml(card("10497-1")), chainHtml: cardHtml(card("853900-1")) }));""")
    assert said["falcon"]["id"] == "set-10179-1"
    assert said["falcon"]["library"]["picture"] == "/library/omr-10179-1.webp" and said["falcon"]["library"]["model3d"]
    assert said["falcon"]["modelled_by"] == {"name": "Roland Dahl", "page": "https://library.ldraw.org/omr/sets/320"}
    assert said["explorer"]["library"]["picture"] == "/library/set/10497-1.jpg"
    assert said["chain"]["library"]["picture"] == ""
    # Its own picture is in storage, but LDraw's model is the set built: the render still.
    assert "/library/set/10179-1" not in said["falcon"]["library"]["picture"]
    falcon = said["falconHtml"]
    assert 'href="/library/set/10179-1"' in falcon and 'src="/library/omr-10179-1.webp"' in falcon
    assert 'class="pill good model3d"' in falcon and 'data-model3d="yes"' in falcon
    assert '<small class="set">10179-1 · Star Wars · 2007</small>' in falcon
    explorer = said["explorerHtml"]
    assert 'href="/library/set/10497-1"' in explorer and 'src="/library/set/10497-1.jpg"' in explorer
    assert "model3d" not in explorer and "Modelled by" not in explorer
    assert "No picture" in said["chainHtml"]


@needs_node
def test_a_set_with_no_render_shows_its_own_picture_not_its_parts() -> None:
    # The owner, 2026-10-30: "it has those stupid images with a few parts in
    # them". A set LDraw has no model of shows its own picture, Rebrickable's,
    # from this site, credited; its parts are drawn only for one with none.
    said = node(SETS + """
import { cardHtml } from "./web/card.js";
const chrome = { head: "", header: "<header></header>", footer: "<footer></footer>" };
const entry = S.catalogSet("42115-1");
const card = S.catalogCard(entry, models);
console.log(JSON.stringify({ card, html: cardHtml(card), page: S.setPage({ origin: "https://brickworks.test", entry, chrome,
  cardHtml, next: [S.catalogCard(S.catalogSet("10497-1"), models)] }), photo: entry.photo,
  plain: S.setPage({ origin: "https://brickworks.test", entry: S.catalogSet("10497-1"), chrome, cardHtml }) }));""")
    assert said["photo"] is True
    assert said["card"]["library"]["picture"] == "/library/set/42115-1.webp"
    assert 'src="/library/set/42115-1.webp"' in said["html"] and ".jpg" not in said["html"]
    page = said["page"]
    # The page's own, whole on its ground, credited under it and in About this page.
    assert '<div class="picture photo"><span class="waiting"' in page
    assert 'src="/library/set/42115-1.page.webp"' in page and 'alt="Lamborghini Sián FKP 37, LEGO® set 42115-1"' in page
    assert '<p class="picture-credit">Picture: <a href="https://rebrickable.com/sets/42115-1/">Rebrickable</a></p>' in page
    assert "The set's picture is <a href=\"https://rebrickable.com/sets/42115-1/\">Rebrickable's</a>." in page
    assert '<meta property="og:image" content="https://brickworks.test/library/set/42115-1.webp">' in page
    assert "/library/set/42115-1.jpg" not in page and "drawn by Brickworks\"" not in page
    # From this site alone: no visitor's browser asks Rebrickable for it.
    assert "cdn.rebrickable" not in page
    # The set beside it with none of its own: its parts drawn, and nothing of Rebrickable's credited for it.
    assert 'src="/library/set/10497-1.jpg"' in page
    plain = said["plain"]
    assert 'src="/library/set/10497-1.jpg"' in plain and "picture-credit" not in plain and '"picture photo"' not in plain
    assert "The set's picture is" not in plain


@needs_node
def test_what_a_person_owns_is_taken_lot_by_lot() -> None:
    said = node("""
import { ownedOf } from "./api/_sets.js";
// A key as api/_owned.js keyed makes one: a mould's letter off, a part nobody knows left out.
const keyOf = ([part, colour, qty]) => (part === "unknown" ? null : { part: part.replace(/a$/, ""), colour, qty });
const rows = [["3001", 4, 10], ["3794a", 0, 3], ["3794", 0, 2], ["unknown", 1, 5], ["3003", 1, 2]];
const pool = [{ part: "3001", colour: 4, qty: 6 }, { part: "3794", colour: 0, qty: 4 }, { part: "3003", colour: 1, qty: 9 }];
console.log(JSON.stringify(ownedOf(rows, pool, keyOf)));""")
    # 3794a and 3794 share the four owned: three to the first, one to the next.
    assert said == {"pieces": 17, "have": 12, "missing": [["3001", 4, 4], ["3794", 0, 1]]}


@needs_node
def test_a_set_s_page_says_what_it_is_credits_its_data_and_sells_nothing() -> None:
    said = node(SETS + """
import { cardHtml, minifigHtml, minifigOf } from "./web/card.js";
const chrome = { head: "", header: "<header></header>", footer: "<footer></footer>" };
const page = (n, extra = {}) => S.setPage({ origin: "https://brickworks.test", entry: S.catalogSet(n), chrome,
  held: models.get(n.toLowerCase()) || null, cardHtml, ...extra });
const lots = [{ count: 48, name: "Slope Brick 31 1 x 2 x 0.667", colour_name: "Light Bluish Grey" },
  { count: 12, name: "Plate 1 x 2", colour_name: "Blue" }];
console.log(JSON.stringify({ falcon: page("10179-1", { inside: [[S.catalogSet("4488-1"), 2]] }),
  explorer: page("10497-1", { lots }), chain: page("853900-1"), dot: page("214.1-1"),
  other: page("4488-1", { held: { main: null, more: [{ id: "omr-4488-1_B", name: "Millennium Falcon - Mini — B model" }] } }),
  brief: S.starterBrief(S.catalogSet("10497-1"), lots), files: S.sitemapSets(catalog.sets, "https://b.test"),
  de: S.sitemapSets(catalog.sets, "https://b.test", "de"), fig: minifigHtml(minifigOf("Roland Dahl")) }));""")
    falcon, explorer, chain = said["falcon"], said["explorer"], said["chain"]
    for page in (falcon, explorer, chain):
        assert 'Set and inventory data: <a href="https://rebrickable.com/">Rebrickable</a>' in page
        # No href into the studio with the page's own query, which crawlers took from ~28k set pages
        # (crawlcut): only the studio's one address, the whole one in data-app (web/theme.js).
        assert not re.search(r'href="/app\?(?!lang=[a-z]{2}")', page)
        assert all('rel="nofollow"' in link for link in re.findall(r"<a [^>]*data-app=[^>]*>", page))
        data = re.findall(r'<script type="application/ld\+json">(.*?)</script>', page)
        assert data and '"@type":"CreativeWork"' in data[0] and '"@type":"BreadcrumbList"' in data[0]
        # Never a product: no offer, no price, and nobody's photograph; lego.com
        # only for its building instructions (sitefixB), never its shop.
        unshop = re.sub(r"https://www\.lego\.com/service/building-instructions/\d+\"|on lego\.com|>lego\.com<", "", page)
        assert not re.search(r"Product|offers|price|cdn\.rebrickable|lego\.com", data[0] + unshop, re.I)
        assert "LEGO® set" in page
    assert '<link rel="canonical" href="https://brickworks.test/library/set/10179-1">' in falcon
    # Its LDraw model: Build it in the app at its first step, Make your own
    # version (the model opened as a credited copy: sethub), its page, and
    # both models listed.
    assert 'href="/app" rel="nofollow" data-app="/app?new=1&amp;library=omr-10179-1&amp;build" data-build3d' in falcon
    assert '<a href="/app" rel="nofollow" data-app="/app?new=1&amp;library=omr-10179-1" data-version' in falcon
    assert ">Make your own version</a>" in falcon and ">Build it</a>" in falcon
    # One way in first, as a model's page has it (uxaudit7: seven buttons of one weight): Build it
    # the one yellow, then Instructions; I have it and I want it small toggles in a row whose More
    # holds Add to a list, Make your own version and Open its parts in the studio, each keeping its
    # words and its tooltip.
    acts = re.search(r'<div class="actions">(.*?)</div>', falcon, re.S).group(1)
    assert re.findall(r"data-(build3d|steps-page|version|bin|design)\b", acts) == ["build3d", "steps-page"]
    assert acts.count('class="cta"') == 1 and acts.index('class="cta"') < acts.index('class="cta ghost"')
    bar = re.search(r'<div class="keep-bar action-bar" data-keep="set:10179-1".*?</details></div>', falcon, re.S).group(0)
    assert re.search(r'<button type="button" class="cta ghost small" data-keep-main data-press="set_have" aria-pressed="false">.*?I have it', bar)
    assert re.search(r'<button type="button" class="cta ghost small" data-keep-want data-press="set_want" aria-pressed="false">.*?I want it', bar)
    menu = re.search(r'<details class="more-menu end set-more"><summary class="icon-btn" data-press="set_more" aria-label="More" title="More">.*?'
                     r'<div class="menu-list">(.*?)</div></details>', bar, re.S).group(1)
    assert re.findall(r"data-(keep-more|version|bin|design)\b", menu) == ["keep-more", "version", "bin", "design"]
    assert ">Add to a list</span></button>" in menu and ">Open its parts in the studio</a>" in menu
    assert 'title="Open the studio with this set&#39;s parts in its parts browser"' in menu or "this set's parts in its parts browser" in menu
    assert "credited to whoever modelled it: change it, publish it, and it is listed on this page" in menu
    assert 'href="/library/omr-10179-1">a page of its own' in falcon and "/library/omr-10179-1_B" in falcon
    # Who modelled it heads its credit, linked to LDraw's page of it (sitebold), by the
    # minifigure made from their name, as every avatar is since avatarkit (a8ddbf0be).
    assert 'class="avatar c' in said["fig"] and ' minifig" aria-hidden="true" style="background-image:url(/minifig/128/' in said["fig"]
    assert re.search(r'<div class="shared-by credit">' + re.escape(said["fig"]) + r'<div class="names">'
                     r'<p class="from modelled-by">Modelled by <b>Roland Dahl</b> for <a href="https://library\.ldraw\.org/omr/sets/\d+">', falcon)
    assert 'src="/library/omr-10179-1.cutout.webp"' in falcon
    # In 3D in the page (set3d): its picture the way into the 3D view a
    # gallery model's page has (web/start3d.js, /viewer3d.js), from its own
    # scene; a set with no model says it has none, and offers no 3D.
    assert ('<a class="picture" href="/app" rel="nofollow" data-app="/app?new=1&amp;library=omr-10179-1" data-press="set_view_3d" '
            'aria-label="View Millennium Falcon in 3D" '
            'data-scene="/library/omr-10179-1/scene.json" data-parts="0">') in falcon
    assert '<span class="go" aria-hidden="true">View in 3D</span>' in falcon and 'class="no3d"' not in falcon
    assert '<script src="/model-page.js" type="module"></script>' in falcon
    assert '<p class="no3d">No 3D model of this set yet</p>' in explorer
    assert "data-scene" not in explorer and 'class="go"' not in explorer and '<a class="picture"' not in explorer
    # Only another build of it in LDraw: that is listed under In 3D, and the page never says it has none.
    assert 'href="/library/omr-4488-1_B"' in said["other"] and 'class="no3d"' not in said["other"]
    assert 'href="/library/set/4488-1">2 × 4488-1 Millennium Falcon - Mini' in falcon
    assert ('<a data-press="set_crumb_theme" href="/library?theme=Star%20Wars%20%3E%20Ultimate%20Collector%20Series">'
            'Ultimate Collector Series</a>') in falcon
    # No model: its picture drawn from its parts, its parts into the app, and a brief to design with them.
    assert 'src="/library/set/10497-1.jpg"' in explorer and "data-build3d" not in explorer
    assert "data-version" not in explorer
    assert '<a class="cta" href="/app" rel="nofollow" data-app="/app?new=1&amp;parts=10497-1" data-bin' in explorer, "its one way in where there is nothing to build"
    assert "/app?new=1&amp;assistant=on&amp;parts=10497-1&amp;brief=Design%20something%20new" in explorer
    assert 'data-parts="/library/set/10497-1/parts.json"' in explorer and 'id="owned" data-set="10497-1"' in explorer
    # Its parts as files are downloads, not pages for a crawler to follow (robotsparts: PerplexityBot took both for
    # every set it read on 12-24, two of its every three requests).
    assert '<a href="/library/set/10497-1/parts.xml" download rel="nofollow" data-press="parts_xml">' in explorer
    assert '<a href="/library/set/10497-1/parts.csv" download rel="nofollow" data-press="parts_csv">' in explorer
    assert said["brief"].startswith("Design something new of your own with the parts of LEGO® set 10497-1 Galaxy Explorer")
    assert "48 × Slope Brick 31 1 x 2 x 0.667 in Light Bluish Grey" in said["brief"]
    # Its building instructions on every set's page with parts (sitefixB; sitewalk #1: a
    # set LDraw has no model of had no way to them): one line under its ways in, LEGO's
    # own page for the number first, Rebrickable's list second, each in a new tab with
    # nothing of ours carried; after Build it and our own Instructions where LDraw has a
    # model. A number LEGO does not file instructions under has Rebrickable's alone.
    def instructions(page: str) -> list[tuple[str, str, str]]:
        line = re.search(r'<p class="set-instructions">(.*?)</p>', page, re.S)
        assert line, "no Instructions line"
        assert re.search(r'<span class="said">.*?Building instructions</span>', line.group(1))
        links = re.findall(r'<a href="([^"]+)" target="_blank" rel="noopener noreferrer" data-instructions="([a-z]+)" '
                           r'title="([^"]+)">([^<]+)<svg[^>]*><use href="/icons.svg#away"></use></svg>'
                           r'<span class="visually-hidden"> \(opens in a new tab\)</span></a>', line.group(1))
        assert len(links) == line.group(1).count("<a "), line.group(1)
        assert all("utm_" not in href and "?" not in href for href, *_ in links)
        return [(which, href, words) for href, which, _title, words in links]
    assert instructions(explorer) == [("lego", "https://www.lego.com/service/building-instructions/10497", "lego.com"),
                                      ("rebrickable", "https://rebrickable.com/instructions/10497-1/", "Rebrickable")]
    assert instructions(falcon)[0] == ("lego", "https://www.lego.com/service/building-instructions/10179", "lego.com")
    assert falcon.index("data-build3d") < falcon.index("data-steps-page") < falcon.index('class="set-instructions"')
    assert explorer.index("data-bin") < explorer.index('class="set-instructions"') < explorer.index('class="facts')
    assert instructions(said["dot"]) == [("rebrickable", "https://rebrickable.com/instructions/214.1-1/", "Rebrickable")]
    assert 'class="set-instructions"' not in chain
    # Nothing to build: not for a search engine, and nothing to open.
    assert '<meta name="robots" content="noindex">' in chain and "data-bin" not in chain and 'id="owned"' not in chain
    assert '<meta name="robots"' not in explorer
    # Every set with parts in the sitemaps, the key chain not.
    assert said["files"] == [[f"https://b.test/library/set/{n}" for n in ["10179-1", "10497-1", "42115-1", "4488-1", "214.1-1"]]]
    # And each language's copies in files of their own.
    assert said["de"] == [[f"https://b.test/de/library/set/{n}" for n in ["10179-1", "10497-1", "42115-1", "4488-1", "214.1-1"]]]


SITE = f"""
Object.assign(process.env, {{ SUPABASE_URL: "https://db.test", SUPABASE_SECRET_KEY: "secret",
  SUPABASE_PUBLISHABLE_KEY: "public", PARTS_URL: "https://store.test/parts/" }});
delete process.env.PUBLIC_ORIGIN;
const S = await import("./api/_sets.js");
S.useCatalog({json.dumps(CATALOG)});
const shelf = JSON.stringify({{ models: [] }});
const asked = [];
globalThis.fetch = async (url) => {{
  asked.push(String(url));
  if (String(url).endsWith("library/index.json")) return new Response(shelf);
  return new Response("", {{ status: 404 }});
}};
const {{ default: handler }} = await import("./api/share.js");
async function call(query, headers = {{}}) {{
  const said = {{}};
  let status = 200, body = "";
  const response = {{
    setHeader(k, v) {{ said[k.toLowerCase()] = v; return this; }},
    status(s) {{ status = s; return this; }},
    json(o) {{ body = o; return this; }},
    end(b) {{ body = String(b); return this; }},
  }};
  await handler({{ method: "GET", query, headers: {{ host: "brickworks.test", "x-forwarded-proto": "https", ...headers }} }}, response);
  return {{ status, headers: said, body }};
}}
"""


@needs_node
def test_the_site_answers_the_list_the_pages_and_the_sitemaps() -> None:
    said = node(SITE + """
const list = await call({ op: "library", q: "falcon" });
const page = await call({ op: "catalog_set", set: "853900-1" });
const none = await call({ op: "catalog_set", set: "nosuch-1" });
const index = await call({ op: "sitemap_index" });
const first = await call({ op: "sitemap_sets", n: "1" });
const past = await call({ op: "sitemap_sets", n: "2" });
const german = await call({ op: "sitemap_sets", n: "1", lang: "de" });
const other = await call({ op: "sitemap_sets", n: "1", lang: "xx" });
const owned = await call({ op: "catalog_owned", set: "10497-1" });
console.log(JSON.stringify({ list: { status: list.status, total: list.body.total, of: list.body.of,
  ids: list.body.models.map((one) => one.id), years: list.body.years.length, credit: list.body.credit },
  page: [page.status, page.headers["cache-control"], page.body.includes("Key Chain Falcon")], none: none.status,
  index: index.body, first: (first.body.match(/<loc>/g) || []).length, past: past.status, owned: owned.status,
  german: [german.status, german.body.match(/<loc>[^<]*<\/loc>/g) || []], other: other.status,
  db: asked.filter((one) => one.startsWith("https://db.test/rest") && !one.includes("/rpc/site_setting")).length }));""")
    assert said["list"] == {"status": 200, "total": 3, "of": 6, "ids": ["set-10179-1", "set-4488-1", "set-853900-1"],
                            "years": 5, "credit": {"name": "Rebrickable", "url": "https://rebrickable.com/"}}
    assert said["page"] == [200, "public, max-age=3600, s-maxage=86400, stale-while-revalidate=604800", True]
    assert said["none"] == 404
    assert "<loc>https://brickworks.test/sitemap.xml</loc>" in said["index"]
    assert "<loc>https://brickworks.test/sitemaps/sets-1.xml</loc>" in said["index"] and "sets-2.xml" not in said["index"]
    assert said["first"] == 5 and said["past"] == 404
    # Each set page's German, French and Spanish copies, a sitemap each.
    for code in ("de", "fr", "es"):
        assert f"<loc>https://brickworks.test/sitemaps/sets-{code}-1.xml</loc>" in said["index"]
    assert said["german"][0] == 200 and len(said["german"][1]) == 5
    assert all(loc.startswith("<loc>https://brickworks.test/de/library/set/") for loc in said["german"][1])
    assert said["other"] == 404
    # What somebody owns is theirs: nobody signed in is refused, and nothing asked of the database
    # (but by the set's page, the beta's switch, said in its head for the strip: api/_settings.js
    # betaSaid, 2026-11-23).
    assert said["owned"] == 401 and said["db"] == 0


@needs_node
def test_a_set_s_page_in_each_language_of_the_site() -> None:
    # /de/library/set/<number> and its like (tools/deploy.sh routes them
    # with &lang=): the page in the copy's words and chrome, its set's name
    # as LEGO® publishes it, a theme through locale/<code>.po, and each
    # language's page naming the others with its own canonical.
    said = node(SITE + """
const de = await call({ op: "catalog_set", set: "10497-1", lang: "de" });
const es = await call({ op: "catalog_set", set: "853900-1", lang: "es" });
const en = await call({ op: "catalog_set", set: "10497-1" });
const other = await call({ op: "catalog_set", set: "10497-1", lang: "xx" });
console.log(JSON.stringify({ de: de.body, es: es.body, en: en.body, statuses: [de.status, es.status, other.status] }));""")
    assert said["statuses"] == [200, 200, 404]
    words = {code: json.loads((ROOT / "web" / code / "words.json").read_text(encoding="utf-8")) for code in ("de", "es")}
    for code, number, page in (("de", "10497-1", said["de"]), ("es", "853900-1", said["es"])):
        assert f'<html lang="{code}">' in page
        assert f'<link rel="canonical" href="https://brickworks.test/{code}/library/set/{number}">' in page
        assert f'<meta property="og:url" content="https://brickworks.test/{code}/library/set/{number}">' in page
        for other, at in (("en", ""), ("de", "/de"), ("fr", "/fr"), ("es", "/es"), ("x-default", "")):
            assert f'<link rel="alternate" hreflang="{other}" href="https://brickworks.test{at}/library/set/{number}">' in page
        # Its links stay in the language; the scripts on it read its words.
        assert (f'<a href="/{code}/gallery" data-press="set_crumb_gallery">{words[code]["Gallery"]}</a> <span aria-hidden="true">›</span> '
                f'<a href="/{code}/library" data-press="set_crumb_sets">{words[code]["Sets"]}</a>') in page
        assert re.search(rf'<script defer src="/{code}/words\.js\?v=[0-9a-f]{{10}}"></script>', page)
        assert f'<a class="skip" href="#main">{words[code]["Skip to content"]}</a>' in page
    # A copy about as heavy as the English page (sitewalk 12-10: 322 KB against 39).
    assert len(said["de"].encode()) <= 1.5 * len(said["en"].encode())
    de, es = said["de"], said["es"]
    assert '<h1 class="obj-title">Galaxy Explorer</h1>' in de and words["de"]["Open its parts in the studio"] in de
    assert "Open its parts in the studio" not in de and "every part" not in de and "Skip to content" not in es
    # Gear is a word, so said in Spanish; the set's name is a name.
    assert '<h1 class="obj-title">Key Chain Falcon</h1>' in es and f'>{words["es"]["theme\x04Gear"]}</a>' in es
    assert words["es"]["Rebrickable lists no parts for it: a book, gear or something else that is not built."] in es
    # The English page names the copies and stays its own canonical.
    assert '<html lang="en">' in said["en"] and '<link rel="canonical" href="https://brickworks.test/library/set/10497-1">' in said["en"]
    assert '<link rel="alternate" hreflang="de" href="https://brickworks.test/de/library/set/10497-1">' in said["en"]


@needs_node
def test_a_parts_list_names_each_lot_as_the_app_does_in_the_language() -> None:
    # api/_parts.js namesOf, from the names src/dev/write_part_names.gd
    # writes from the app's own words: a part, its colour and its kind,
    # each only where the app says it in the language, and a made part by
    # what its maker called it.
    names = {"parts": {"3004": "Stein 1×2"}, "colours": {"15": "Weiß"}, "categories": {"Brick": "Stein"}}
    said = node(f"""
import {{ namesOf, partNames, useNames }} from "./api/_parts.js";
const names = useNames("de", {json.dumps(names)});
console.log(JSON.stringify({{
  brick: namesOf({{ part: "3004", colour: 15, category: "Brick", custom: false }}, names),
  print: namesOf({{ part: "3004p01", colour: 4, category: "Brick", custom: false }}, names),
  made: namesOf({{ part: "3004", colour: 15, category: "Brick", custom: true }}, names),
  none: namesOf({{ part: "3004", colour: 15, category: "Brick" }}, null),
  read: partNames("de") === names, odd: [partNames("../x"), partNames("xx")] }}));""")
    assert said["brick"] == {"said": "Stein 1×2", "colour_said": "Weiß", "category_said": "Stein"}
    assert said["print"] == {"category_said": "Stein"}
    assert said["made"] == {"colour_said": "Weiß", "category_said": "Stein"}
    assert said["none"] == {} and said["read"] is True and said["odd"] == [None, None]


@needs_node
def test_a_models_own_copy_of_a_catalogue_part_is_named_as_the_catalogue_names_it() -> None:
    # A model's file may carry its own copy of a part the catalogue has: as
    # the LDraw model repository names one ("8880 - 3001.dat"), or under a
    # name of its own whose title is the part's number. Its list names it
    # by that part in a language, as a set's list does; a part the
    # catalogue does not know keeps the name its file gives it.
    table = {"parts": {"3001": ["Brick 2 x 4", 0, 0, "", "3001", "3001", "m3001"]}, "categories": ["Brick"],
             "colours": {"4": ["Red", "c91a09", "21", 5, 4, 4], "16": ["Main", "ffff80", "", -1, -1, 16]},
             "elements": {}}
    names = {"parts": {"3001": "Stein 2×4"}, "colours": {"4": "Rot"}, "categories": {"Brick": "Stein"}}
    face = "4 16 0 0 0 40 0 0 40 0 20 0 0 20"
    model = "\n".join([
        "0 FILE main.ldr", "0 Main", "0 !LDRAW_ORG Model",
        "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
        "1 4 0 0 0 1 0 0 0 1 0 0 0 1 8880 - 3001.dat",
        "1 4 0 0 0 1 0 0 0 1 0 0 0 1 mine.dat",
        "1 4 0 0 0 1 0 0 0 1 0 0 0 1 made.dat",
        "0 FILE 8880 - 3001.dat", "0 Brick  2 x  4", "0 !LDRAW_ORG Unofficial_Part", face,
        "0 FILE mine.dat", "0 3001", "0 !LDRAW_ORG Unofficial_Part", face,
        "0 FILE made.dat", "0 A Thing I Made", "0 !LDRAW_ORG Unofficial_Part", face, ""])
    said = node(f"""
import {{ inventoryOf, namesOf, useNames, useTable }} from "./api/_parts.js";
useTable({json.dumps(table)});
const names = useNames("de", {json.dumps(names)});
const lots = inventoryOf({json.dumps(model)}).lots;
console.log(JSON.stringify(lots.map((lot) => [lot.part, lot.name, namesOf(lot, names).said || null])));""")
    by = {part: (name, said_as) for part, name, said_as in said}
    # In English the app's one spelling (PartWords.english, words2): its size
    # as its tile writes it, never LDraw's "Brick 2 x 4".
    assert by["3001"] == ("Brick 2×4", "Stein 2×4")
    # Each copy as the catalogue's part in German, marked as made in English.
    assert by["8880 - 3001"] == ("Brick 2×4 (custom element)", "Stein 2×4")
    assert by["mine"] == ("Brick 2×4 (custom element)", "Stein 2×4")
    assert by["made"] == ("A Thing I Made (custom element)", None)


@needs_node
def test_the_site_serves_a_set_s_own_picture_from_our_storage() -> None:
    said = node(SITE + """
const webp = Buffer.concat([Buffer.from("RIFF"), Buffer.alloc(4), Buffer.from("WEBPVP8 "), Buffer.alloc(20)]);
globalThis.fetch = async (url) => {
  asked.push(String(url));
  if (/\\/sets\\/(card|page)\\/42115-1\\.webp$/.test(String(url))) return new Response(webp);
  if (String(url).endsWith("/sets/card/4488-1.webp")) return new Response("<html>not a picture</html>");
  return new Response("", { status: 404 });
};
const answer = async (query) => {
  const got = await call(query);
  return { status: got.status, type: got.headers["content-type"] || "", cache: got.headers["cache-control"] || "",
    riff: got.body.startsWith("RIFF") };
};
console.log(JSON.stringify({ card: await answer({ op: "catalog_photo", set: "42115-1", as: "card" }),
  page: await answer({ op: "catalog_photo", set: "42115-1".toUpperCase(), as: "page" }),
  none: await answer({ op: "catalog_photo", set: "10497-1", as: "card" }),
  html: await answer({ op: "catalog_photo", set: "4488-1", as: "card" }),
  bogus: await answer({ op: "catalog_photo", set: "42115-1", as: "../card" }),
  nosuch: await answer({ op: "catalog_photo", set: "nosuch-1", as: "card" }),
  asked: asked.filter((one) => one.includes("/sets/")) }));""")
    year = "public, max-age=604800, s-maxage=31536000, stale-while-revalidate=31536000"
    assert said["card"] == {"status": 200, "type": "image/webp", "cache": year, "riff": True}
    assert said["page"] == {"status": 200, "type": "image/webp", "cache": year, "riff": True}
    # None in the store, something that is not a WebP, a size there is not, a set there is not: nothing.
    for one in ("none", "html", "bogus", "nosuch"):
        assert said[one]["status"] == 404 and said[one]["cache"] == "no-store", one
    # Read from the parts store by the set's own number, and never from anywhere else.
    assert said["asked"] == ["https://store.test/parts/sets/card/42115-1.webp", "https://store.test/parts/sets/page/42115-1.webp",
                             "https://store.test/parts/sets/card/10497-1.webp", "https://store.test/parts/sets/card/4488-1.webp"]


@needs_node
def test_a_set_s_picture_waits_out_a_busy_store() -> None:
    # Storage answers a page of new pictures at once with 429 SlowDown
    # ("too many connections issued to the database"): seen 7 in 200, 24 at a time.
    said = node(SITE + """
const webp = Buffer.concat([Buffer.from("RIFF"), Buffer.alloc(4), Buffer.from("WEBPVP8 "), Buffer.alloc(20)]);
const slow = () => new Response('{"statusCode":"429","error":"too_many_connections","code":"SlowDown"}', { status: 429 });
const times = {};
globalThis.fetch = async (url) => {
  const name = String(url).split("/parts/")[1];
  times[name] = (times[name] || 0) + 1;
  if (name === "sets/card/42115-1.webp") return times[name] < 3 ? slow() : new Response(webp);
  if (name === "sets/page/42115-1.webp") return times[name] < 2 ? new Response("", { status: 503 }) : new Response(webp);
  if (name === "sets/card/10179-1.webp") return slow();
  return new Response("", { status: 404 });
};
const status = async (query) => (await call(query)).status;
console.log(JSON.stringify({ card: await status({ op: "catalog_photo", set: "42115-1", as: "card" }),
  page: await status({ op: "catalog_photo", set: "42115-1", as: "page" }),
  busy: await status({ op: "catalog_photo", set: "10179-1", as: "card" }),
  none: await status({ op: "catalog_photo", set: "10497-1", as: "card" }), times }));""")
    assert said["card"] == 200 and said["page"] == 200
    # Busy every time: given up after three; not there: asked once.
    assert said["busy"] == 404 and said["none"] == 404
    assert said["times"] == {"sets/card/42115-1.webp": 3, "sets/page/42115-1.webp": 2,
                             "sets/card/10179-1.webp": 3, "sets/card/10497-1.webp": 1}


@needs_node
def test_the_flat_lay_is_laid_out_in_cells() -> None:
    said = node("""
import { cells, drawFlatLay } from "./api/_flatlay.js";
const empty = drawFlatLay([], {}, { width: 40, height: 20 });
console.log(JSON.stringify({ six: cells(6, 1200, 630).map((c) => [Math.round(c.x), Math.round(c.y)]),
  four: cells(4, 1200, 630).length, one: cells(1, 1200, 630)[0].w, ground: [...empty.data.slice(0, 4)],
  foot: [...empty.data.slice(-4)] }));""")
    assert said["six"] == [[38, 38], [413, 38], [787, 38], [38, 315], [413, 315], [787, 315]]
    assert said["four"] == 4 and round(said["one"]) == 1124
    # On the renders' own ground, top to foot (site.css --render-top, --render-foot).
    assert said["ground"] == [237, 239, 244, 255]
    assert said["foot"] == [204, 211, 221, 255]
