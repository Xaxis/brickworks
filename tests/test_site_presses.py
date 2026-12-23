"""Every control a site page names for a press is one the API keeps.

A press on the site's pages is counted by the name its element carries,
data-press (sitepress, 2026-12-23: web/follow.js hears it, web/tally.js
counts it), and the API keeps only names it knows (api/_analytics.js
nameKnown, from api/_insights_names.js): a name a page carries and the list
lacks is dropped without a word, and its control reads as never pressed.
This reads the names off the pages themselves, as a browser gets them: each
page of web/ in every language, and a set's page as the server draws it, in
English and German, with and without LDraw's model of it.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from collections import Counter
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
PRESS = re.compile(r'data-press="([^"]*)"')
needs_node = pytest.mark.skipif(shutil.which("node") is None, reason="no node here")


def kept() -> set[str]:
    text = (ROOT / "api" / "_insights_names.js").read_text(encoding="utf-8")
    names = json.loads(re.search(r"export const NAMES = (\{.*\});", text).group(1))
    return set(names["exact"]["site"]["press"])


def test_every_page_s_names_are_kept_and_the_same_in_every_language() -> None:
    known = kept()
    pages = sorted(p for p in (ROOT / "web").rglob("*.html") if not p.name.startswith("_"))
    named = 0
    for page in pages:
        found = PRESS.findall(page.read_text(encoding="utf-8", errors="replace"))
        named += len(found)
        unknown = sorted(set(found) - known)
        assert not unknown, f"{page.relative_to(ROOT)} names presses the API drops: {unknown} (run tools/insights_names.py)"
    assert named > 500, "the pages name hardly any presses: the header alone has 16 on each"
    for english in sorted((ROOT / "web").glob("*.html")):
        own = Counter(PRESS.findall(english.read_text(encoding="utf-8")))
        for code in ("de", "fr", "es"):
            copy = ROOT / "web" / code / english.name
            if copy.exists():
                assert Counter(PRESS.findall(copy.read_text(encoding="utf-8"))) == own, f"{code}/{english.name}"


def test_each_name_in_the_code_is_a_literal() -> None:
    """A name made at run time ("set_" + key) would be one the list cannot
    know: each data-press the code writes is a literal, or an expression of
    literals, or a tab's own (api/_tabs.js, its press: "..." each a literal)."""
    for path in sorted((ROOT / "web").glob("*.js")) + sorted((ROOT / "api").glob("*.js")):
        text = path.read_text(encoding="utf-8")
        made = re.findall(r'data-press="\$\{(.*?)\}"', text)
        for said in made:
            ok = said == "escapeHtml(tab.press)" or re.fullmatch(
                r'[a-z.]+ (?:=== "[a-z]+" )?\? "[a-z][a-z0-9_]+" : "[a-z][a-z0-9_]+"', said)
            assert ok, f"{path.relative_to(ROOT)}: data-press=${{{said}}} is made at run time"
        literal = re.findall(r'data-press="([a-z][a-z0-9_]{1,59})"', text)
        assert text.count('data-press="') == len(made) + len(literal), f"{path.relative_to(ROOT)}: a name of another shape"


@needs_node
def test_a_set_s_page_names_every_way_on_from_its_first_screens() -> None:
    catalog = {"format": 1, "themes": {"158": ["Star Wars", None]},
               "sets": [["75276-1", "Stormtrooper Helmet", 2020, 158, 647, 0, 120, 1],
                        ["10179-1", "Millennium Falcon", 2007, 158, 5205, 5, 295, 1]], "inside": {}, "picks": {}}
    models = [{"id": "omr-10179-1", "set": "10179-1", "name": "Millennium Falcon", "author": "Roland Dahl",
               "page": "https://library.ldraw.org/omr/sets/320", "alternate_of": ""}]
    script = f"""
import * as S from "./api/_sets.js";
import {{ cardHtml }} from "./web/card.js";
const catalog = S.useCatalog({json.dumps(catalog)});
const models = S.modelsBySet({json.dumps(models)});
const chrome = {{ head: "", header: "", footer: "" }};
const lots = [{{ count: 4, name: "Plate 1 x 2", colour_name: "Blue" }}];
const page = (n, lang) => S.setPage({{ origin: "https://brickworks.test", entry: S.catalogSet(n), chrome, lots,
  held: models.get(n.toLowerCase()) || null, cardHtml, lang }});
console.log(JSON.stringify({{ modelled: page("10179-1", "en"), plain: page("75276-1", "en"),
  modelled_de: page("10179-1", "de"), plain_de: page("75276-1", "de") }}));"""
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True, timeout=120)
    assert done.returncode == 0, done.stderr[-2000:]
    said = json.loads(done.stdout.strip().splitlines()[-1])
    known = kept()
    for which, html in said.items():
        names = set(PRESS.findall(html))
        assert names <= known, (which, sorted(names - known))
    modelled = set(PRESS.findall(said["modelled"]))
    # View in 3D, Build it, Step by step, I have it, I want it, More and what it holds, the parts' ways to buy.
    for name in ("set_view_3d", "set_build_it", "set_steps", "set_have", "set_want", "set_more", "set_add_list",
                 "set_own_version", "set_open_parts", "set_design", "set_tab_parts", "set_tab_asks",
                 "parts_bricklink_wanted", "parts_brickowl", "parts_more_lists", "parts_xml", "parts_csv"):
        assert name in modelled, name
    # A set LDraw has no model of: its parts in the studio is its way in.
    plain = set(PRESS.findall(said["plain"]))
    assert {"set_open_parts", "set_have", "set_want", "set_design", "parts_csv"} <= plain
    assert "set_build_it" not in plain and "set_view_3d" not in plain
    # Its building instructions are links off the site, counted by where they go (out_lego, out_rebrickable).
    assert 'href="https://www.lego.com/service/building-instructions/75276"' in said["plain"]
    assert 'href="https://rebrickable.com/instructions/75276-1/"' in said["plain"]
    assert {"out_lego", "out_rebrickable", "out_bricklink", "out_other"} <= known
    # The same names in German.
    assert Counter(PRESS.findall(said["modelled"])) == Counter(PRESS.findall(said["modelled_de"]))
    assert Counter(PRESS.findall(said["plain"])) == Counter(PRESS.findall(said["plain_de"]))
