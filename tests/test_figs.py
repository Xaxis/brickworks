"""Every minifigure in the gallery, and keeping your collection in one tap
(collect1, 2026-12-09).

The owner: "research sites like Brickset, I want you to make it so users can
easily browse the gallery and add which sets and minifigures and everything
they have in their personal collections ... highly intuitive and searchable
and a feature of the gallery."

These drive the real code with a catalogue of their own: api/_figs.js reads
the minifigures at the edge, searches them as the gallery's Minifigures
asks, makes a card and a page; api/collection.js's op own keeps a minifigure
as the app keeps one (fig: true); api/_mylists.js adds a collection up for
the profile's Collection tab; web/card.js draws I have it and I want it on
every set's and minifigure's card. tools/set_catalog.py writes the file.
"""

from __future__ import annotations

import json
import shutil
import subprocess
import sys
from pathlib import Path
from typing import Any

import pytest

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

needs_node = pytest.mark.skipif(shutil.which("node") is None, reason="no node here")

SETS = {
    "format": 1,
    "themes": {"158": ["Star Wars", None], "171": ["Ultimate Collector Series", 158], "52": ["City", None]},
    "sets": [
        ["10179-1", "Millennium Falcon", 2007, 171, 5205, 5, 295, 1],
        ["60316-1", "Police Station", 2022, 52, 668, 5, 200, 1],
        ["75313-1", "AT-AT", 2021, 158, 6785, 9, 400, 1],
    ],
    "inside": {},
    "picks": {},
}
FIGS = {
    "format": 1,
    "figs": [
        ["fig-000144", "Luke Skywalker, White Robe", 4, 2007, 171, 1],
        ["fig-000298", "Han Solo, Hoth Outfit", 4, 2021, 158, 0],
        ["fig-001234", "Police Officer, Female", 4, 2022, 52, 1],
        ["fig-009999", "Clone Trooper, Phase 2", 5, 2021, 158, 1],
        ["fig-012345", "Kai, Golden Ninja", 6, 0, 0, 0],
    ],
    "fig_sets": {"fig-000144": [["10179-1", 1]], "fig-000298": [["75313-1", 2]], "fig-001234": [["60316-1", 1]],
                 "fig-009999": [["75313-1", 1]]},
}


def node(script: str) -> Any:
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=120)
    assert done.returncode == 0, done.stderr[-2000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


HEAD = f"""
import * as S from "./api/_sets.js";
import * as F from "./api/_figs.js";
const sets = S.useCatalog({json.dumps(SETS)});
const figs = F.useFigs({json.dumps(FIGS)}, sets);
const found = (ask) => F.searchFigs(figs.figs, F.askFigs(ask)).figs.map((one) => one.fig);
"""


@needs_node
def test_it_reads_every_minifigure_by_its_number_and_its_theme_s_path() -> None:
    got = node(HEAD + """
console.log(JSON.stringify({
  n: figs.figs.length, first: figs.figs[0].fig,
  luke: F.catalogFig("fig-000144"), digits: F.catalogFig("144")?.fig, padded: F.catalogFig("FIG-000144")?.fig,
  none: F.catalogFig("sw0001"), bad: F.catalogFig("10179-1"),
}));""")
    assert got["n"] == 5
    # Newest first, as the tab opens.
    assert got["first"] in ("fig-001234",)
    assert got["luke"]["theme"] == ["Star Wars", "Ultimate Collector Series"]
    assert got["luke"]["sets"] == [["10179-1", 1]] and got["luke"]["photo"] is True
    assert got["digits"] == "fig-000144" and got["padded"] == "fig-000144"
    assert got["none"] is None and got["bad"] is None


@needs_node
def test_it_searches_by_name_theme_year_number_and_parts() -> None:
    got = node(HEAD + """
console.log(JSON.stringify({
  luke: found({ q: "luke" }), misspelt: found({ q: "skywalkr" }), theme: found({ theme: "Star Wars" }),
  city: found({ theme: "City" }), year: found({ q: "2021" }), number: found({ q: "fig-000298" }),
  six: found({ q: "6 parts" }), five: found({ q: "clone 5 pieces" }), decade: found({ decade: "2000s" }),
  sorted: found({ sort: "name" }), page: F.askFigs({ page: "-3", sort: "nonsense" }),
  parts: F.partsTyped("luke 4 parts"),
}));""")
    assert got["luke"] == ["fig-000144"]
    assert got["misspelt"] == ["fig-000144"]
    assert set(got["theme"]) == {"fig-000144", "fig-000298", "fig-009999"}
    assert got["city"] == ["fig-001234"]
    assert set(got["year"]) >= {"fig-000298", "fig-009999"}
    assert got["number"] == ["fig-000298"]
    assert got["six"] == ["fig-012345"]
    assert got["five"] == ["fig-009999"]
    assert got["decade"] == ["fig-000144"]
    assert got["sorted"][0] == "fig-009999"
    assert got["page"]["page"] == 1 and got["page"]["sort"] == "newest"
    assert got["parts"] == {"q": "luke", "parts": 4}


@needs_node
def test_a_card_and_a_page_offer_i_have_it_and_i_want_it() -> None:
    got = node(HEAD + """
import * as C from "./web/card.js";
const luke = F.catalogFig("fig-000144");
const card = F.figCard(luke);
const html = C.cardHtml(card);
const setHtml = C.cardHtml(S.catalogCard(S.catalogSet("10179-1")));
const page = F.figPage({ origin: "https://brickworks.diy", entry: luke, cardHtml: C.cardHtml,
  chrome: { head: "", header: "", footer: "" } });
const han = C.cardHtml(F.figCard(F.catalogFig("fig-000298")));
console.log(JSON.stringify({ card, html, setHtml, page, han }));""")
    card, html = got["card"], got["html"]
    assert card["figure"]["picture"] == "/library/fig/fig-000144.webp"
    assert card["figure"]["page"] == "/library/fig/fig-000144"
    # The card: who it is, theme and year, its page, the two taps; no list of
    # one's own for a minifigure.
    assert 'data-keep="fig:fig-000144"' in html and "data-keep-main" in html and "data-keep-want" in html
    assert "data-keep-count" in html and "data-keep-more" not in html
    assert 'aria-label="I have Luke Skywalker"' in html and 'aria-label="I want Luke Skywalker"' in html
    assert 'href="/library/fig/fig-000144"' in html
    # Its facts read as one line, "Star Wars · 2007 · 4 parts", the theme a span a narrow card puts on its own line.
    import re
    meta = re.search(r'<span class="meta">(.*?)</span></span>', html).group(1)
    assert re.sub(r"<[^>]+>", "", meta) == "Star Wars · 2007 · 4 parts"
    assert '<span class="fig-theme">Star Wars</span><span class="fig-sep"> · </span>' in meta
    # One with no picture of its own is drawn, never asked of anywhere else.
    assert "fig-none" in got["han"] and "rebrickable.com" not in got["han"]
    # A set's card: the same row at its foot, and its lists.
    assert 'class="keep have" data-keep="set:10179-1"' in got["setHtml"] and "data-keep-more" in got["setHtml"]
    page = got["page"]
    assert 'data-keep="fig:fig-000144"' in page and "data-keep-want" in page
    assert "/library/set/10179-1" in page and "Comes in 1 set" in page
    assert "<script" not in page.split("<body")[1].split("</main>")[0]


@needs_node
def test_i_have_it_keeps_a_minifigure_as_the_app_keeps_one() -> None:
    got = node(HEAD + """
import { applyOp, ownedOf } from "./api/collection.js";
const have = { there: true, rev: 1, recent: [], parts: [],
  sets: [{ set: "10179-1", qty: 1, spares: false, src: "hand" }, { set: "sw0001a", qty: 1, spares: false, fig: true, name: "Luke", src: "hand" }] };
const run = (h, body) => { try { const made = applyOp(structuredClone(h), body); return { done: made.done, sets: made.next ? made.next.sets : null }; }
  catch (e) { return { status: e.status ?? null, error: e.message }; } };
const one = run(have, { op: "own", set: "fig-000144", fig: true, was: 0, qty: 1 });
const two = run({ ...have, sets: one.sets }, { op: "own", set: "fig-000144", fig: true, was: 1, qty: 3 });
const down = run({ ...have, sets: two.sets }, { op: "own", set: "fig-000144", fig: true, was: 3, qty: 0 });
console.log(JSON.stringify({
  one, two, down,
  stale: run({ ...have, sets: one.sets }, { op: "own", set: "fig-000144", fig: true, was: 0, qty: 2 }),
  bad: run(have, { op: "own", set: "sw0001a", fig: true, was: 1, qty: 2 }),
  many: run(have, { op: "own", set: "fig-000144", fig: true, was: 0, qty: 100 }),
  asSet: run({ ...have, sets: one.sets }, { op: "own", set: "fig-000144", was: 0, qty: 1 }),
  removed: run({ ...have, sets: one.sets }, { op: "remove_set", set: "fig-000144", fig: true, src: "hand", was: 1 }),
  counted: ownedOf({ sets: two.sets }, "fig-000144"), setCounted: ownedOf({ sets: two.sets }, "10179-1"),
}));""")
    one = got["one"]
    assert one["done"] == {"owned": 1}
    kept = [s for s in one["sets"] if s["set"] == "fig-000144"]
    # As the app's My collection reads a figure (src/collection/collection.gd
    # _read_set_marks): fig true and its name, the catalogue's.
    assert kept == [{"set": "fig-000144", "qty": 1, "spares": False, "fig": True, "name": "Luke Skywalker, White Robe",
                     "src": "hand"}]
    assert got["two"]["done"] == {"owned": 3}
    assert [s for s in got["down"]["sets"] if s["set"] == "fig-000144"] == []
    # The other figure and the set are as they were.
    assert {s["set"] for s in got["down"]["sets"]} == {"10179-1", "sw0001a"}
    assert got["stale"]["status"] == 409
    assert got["bad"]["status"] == 400 and "catalogue" in got["bad"]["error"]
    assert got["many"]["status"] == 400
    # Never read as a set's number.
    assert got["asSet"]["status"] == 400
    # The app takes it out as it takes out any figure: by its number and source.
    assert got["removed"]["done"] == {"removed_sets": 1}
    assert got["counted"] == 3 and got["setCounted"] == 1


@needs_node
def test_a_collection_adds_up_for_the_profile_tab() -> None:
    got = node(HEAD + """
import { collectionOf, collectionTotals } from "./api/_mylists.js";
const kept = collectionOf([
  { set: "10179-1", qty: 2, src: "hand" }, { set: "60316-1", qty: 1, src: "rebrickable" },
  { set: "unknown-1", qty: 1 }, { set: "fig-000144", qty: 2, fig: true, name: "Luke" },
  { set: "sw0001a", qty: 1, fig: true, name: "Luke Skywalker (Tatooine)" },
]);
console.log(JSON.stringify({ sets: kept.sets.map((one) => [one.entry.set, one.qty]), figs: kept.figs.map((one) => [one.fig, one.qty]),
  others: kept.others, totals: collectionTotals(kept, 3) }));""")
    assert got["sets"] == [["10179-1", 2], ["60316-1", 1]]
    assert got["figs"] == [["fig-000144", 2]]
    assert got["others"] == [{"fig": "sw0001a", "name": "Luke Skywalker (Tatooine)", "qty": 1}]
    # Sets as copies, parts as copies' parts, minifigures had and in the sets.
    assert got["totals"] == {"sets": 3, "unique": 2, "parts": 2 * 5205 + 668, "figs": 2 * 5 + 5 + 2 + 1, "themes": 2,
                             "wanted": 3}


def test_the_catalogue_writes_every_minifigure_with_its_sets() -> None:
    import set_catalog
    rows = [["10179-1", "Millennium Falcon", 2007, 171, 5205, 5, 295, 1], ["75313-1", "AT-AT", 2021, 158, 6785, 9, 400, 1]]
    if not (set_catalog.rb.VENDOR / "minifigs.csv.gz").exists():
        pytest.skip("no Rebrickable minifigs table here (tools/fetch_data.sh)")
    figs, comes_in = set_catalog.minifigures(rows, {"10179-1": "-1", "75313-1": "-2"})
    assert len(figs) > 10000
    assert all(len(row) == 6 and row[0].startswith("fig-") for row in figs[:50])
    # No inventory given matches, so no figure is in a set and none has a year.
    assert comes_in == {} and all(row[3] == 0 for row in figs[:50])


@needs_node
def test_the_header_search_finds_minifigures_beside_the_sets() -> None:
    got = node(HEAD + """
import { suggestGroups, KINDS } from "./api/_suggest.js";
const figCards = F.searchFigs(figs.figs, F.askFigs({ q: "luke" })).figs.map(F.figCard);
const setCards = S.searchCatalog(sets.sets, S.askSets({ q: "luke" })).sets.map((one) => S.catalogCard(one));
console.log(JSON.stringify({ kinds: KINDS, groups: suggestGroups("luke", { sets: setCards, figs: figCards }) }));""")
    assert got["kinds"][:4] == ["builds", "builders", "sets", "figs"]
    figs = [group for group in got["groups"] if group["kind"] == "figs"]
    assert figs and figs[0]["rows"][0] == {"href": "/library/fig/fig-000144", "name": "Luke Skywalker",
                                            "number": "Star Wars · 2007", "picture": "/library/fig/fig-000144.webp"}


@needs_node
def test_a_card_that_knows_what_is_had_draws_it_so_from_the_first_frame() -> None:
    got = node(HEAD + """
import * as C from "./web/card.js";
const had = C.cardHtml({ ...F.figCard(F.catalogFig("fig-000144")), owned_qty: 2, wanted: true });
const none = C.cardHtml(F.figCard(F.catalogFig("fig-000144")));
const set = C.cardHtml({ ...S.catalogCard(S.catalogSet("10179-1")), owned_qty: 1 });
console.log(JSON.stringify({ had, none, set }));""")
    had, none, card = got["had"], got["none"], got["set"]
    assert "data-had" in had and '<b class="n-shown">2</b>' in had and 'aria-label="You have 2 of Luke Skywalker"' in had
    assert 'data-keep-want aria-pressed="true"' in had and 'data-keep-main aria-pressed="true"' in had
    assert "data-had" not in none and "data-keep-count hidden" in none and 'data-keep-want aria-pressed="false"' in none
    assert "data-had" in card and 'data-keep-want aria-pressed="false"' in card


@needs_node
def test_a_minifigure_s_picture_is_kept_by_the_cdn_a_year_and_read_once_from_storage() -> None:
    # Storage egress stopped the organisation on 2026-11-12: a picture named by
    # its number is kept by the CDN a year and never asked again (immutable), so
    # Storage is read once a region; its page a week, as a set's.
    got = node(f"""
Object.assign(process.env, {{ SUPABASE_URL: "https://db.test", SUPABASE_SECRET_KEY: "secret",
  SUPABASE_PUBLISHABLE_KEY: "public", PARTS_URL: "https://store.test/parts/" }});
const S = await import("./api/_sets.js");
const F = await import("./api/_figs.js");
F.useFigs({json.dumps(FIGS)}, S.useCatalog({json.dumps(SETS)}));
const webp = Buffer.concat([Buffer.from("RIFF"), Buffer.alloc(4), Buffer.from("WEBPVP8 "), Buffer.alloc(20)]);
const asked = [];
globalThis.fetch = async (url) => {{
  asked.push(String(url));
  return /\\/figs-cut2\\/(card|page)\\/fig-000144\\.webp$/.test(String(url)) ? new Response(webp) : new Response("", {{ status: 404 }});
}};
const {{ default: handler }} = await import("./api/share.js");
async function call(query) {{
  const said = {{}};
  let status = 200;
  const response = {{ setHeader(k, v) {{ said[k.toLowerCase()] = v; return this; }}, status(s) {{ status = s; return this; }},
    json() {{ return this; }}, end() {{ return this; }}, send() {{ return this; }} }};
  await handler({{ method: "GET", query, headers: {{ host: "brickworks.test", "x-forwarded-proto": "https" }} }}, response);
  return [status, said["cache-control"] || ""];
}}
console.log(JSON.stringify({{ card: await call({{ op: "fig_photo", fig: "fig-000144", as: "card" }}),
  page: await call({{ op: "fig_photo", fig: "fig-000144", as: "page" }}),
  nosuch: await call({{ op: "fig_photo", fig: "fig-999999", as: "card" }}),
  html: await call({{ op: "catalog_fig", fig: "fig-000144" }}),
  asked: asked.filter((one) => one.includes("/figs")) }}));""")
    year = "public, max-age=604800, s-maxage=31536000, immutable"
    assert got["card"] == [200, year] and got["page"] == [200, year]
    assert got["nosuch"] == [404, "no-store"]
    assert got["html"] == [200, "public, max-age=300, s-maxage=604800, stale-while-revalidate=2592000"]
    # Read from our storage's cut pictures by number, and a number not in the catalogue never reaches it.
    assert got["asked"] == ["https://store.test/parts/figs-cut2/card/fig-000144.webp",
                            "https://store.test/parts/figs-cut2/page/fig-000144.webp"]
