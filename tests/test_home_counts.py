"""The home's line of counts says what the catalogue holds (hero, 2026-12-19).

The signed-out first screen says "29,740 parts · 28,441 sets · 17,405
minifigures" (web/index.html .home-counts; RESEARCH.md section 5 sources
them): LDraw's parts as the docs say the library holds them
(docs-site/ldraw-library.md), and every set and every minifigure the
Rebrickable catalogue the site is built from lists (vendor/rebrickable). A
catalogue brought in with more fails this until the line says the new
numbers, in every language's copy (tools/site_lang.py).
"""

import csv
import gzip
import re
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
LINE = re.compile(r'<p class="home-counts">([0-9,]+) parts · ([0-9,]+) sets · ([0-9,]+) minifigures</p>')


def said() -> tuple[int, int, int]:
    found = LINE.search((ROOT / "web/index.html").read_text(encoding="utf-8"))
    assert found, "web/index.html has no line of counts"
    return tuple(int(n.replace(",", "")) for n in found.groups())


def test_parts_are_the_library_the_docs_name():
    parts = re.search(r"LDraw's release of [A-Z][a-z]+ \d{4}, ([0-9,]+) parts",
                      (ROOT / "docs-site/ldraw-library.md").read_text(encoding="utf-8"))
    assert parts, "docs-site/ldraw-library.md no longer says how many parts the library holds"
    assert said()[0] == int(parts.group(1).replace(",", ""))


@pytest.mark.skipif(not (ROOT / "vendor/rebrickable/sets.csv.gz").exists(), reason="no vendor/rebrickable in this checkout")
@pytest.mark.parametrize("what,at", [("sets", 1), ("minifigs", 2)])
def test_sets_and_minifigures_are_the_catalogue(what, at):
    path = ROOT / "vendor/rebrickable" / f"{what}.csv.gz"
    with gzip.open(path, "rt", encoding="utf-8", newline="") as rows:
        count = sum(1 for _ in csv.reader(rows)) - 1
    assert said()[at] == count, f"the home says {said()[at]:,} {what}, the catalogue has {count:,}"


def test_every_copy_says_the_counts():
    for code in ("de", "fr", "es"):
        page = (ROOT / "web" / code / "index.html").read_text(encoding="utf-8")
        found = re.search(r'<p class="home-counts">([^<]+)</p>', page)
        assert found, f"web/{code}/index.html has no line of counts"
        digits = [re.sub(r"\D", "", n) for n in re.findall(r"\d[\d.,   ]*\d", found.group(1))]
        assert [int(n) for n in digits] == list(said()), f"web/{code}/index.html says {found.group(1)}"
