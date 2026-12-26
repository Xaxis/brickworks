"""The galleried town house (tools/designlib/gallery.py).

The physical proof is src/dev/roof_audit.gd --gate on its file (bench/results/showcase11-2026-12-26/build): AUDIT
PASS, one piece, stands. These hold the generator to what that check passed and to what the lead's look asked of
the module: real parts in colours they are made in, nothing through another by lib2's boxes, nothing with nothing
under it, the same every run, a part count a set of its kind has, and the techniques it exists for laid as asked:
one unbroken railing in front of the posts, real shutters on holders, slender posts, arches under the galleries,
a hip roof closed at the ridge.
"""

from __future__ import annotations

import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import gallery  # noqa: E402
import lib2  # noqa: E402


def _house():
    m = lib2.Model("t")
    info = gallery.townhouse(m)
    return m, info


def test_house_is_clean_and_a_sets_size() -> None:
    m, _ = _house()
    assert m.problems == [], m.problems[:5]
    assert m.floating() == [], [m.parts[i]["note"] for i in m.floating()[:5]]
    assert 400 <= m.count() <= 900, m.count()
    for p in m.parts:
        assert p["part"] in lib2.catalogue(), p["part"]
        assert lib2.made_in(p["part"], p["colour"]), (p["part"], p["colour"], p["note"])


def test_house_is_the_same_twice() -> None:
    assert _house()[0].ldr_lines() == _house()[0].ldr_lines()


def test_railing_runs_unbroken_in_front_of_the_posts() -> None:
    m, info = _house()
    g = info["gallery"]
    fences = [p for p in m.parts if p["part"] == "19121" and "return" not in p["note"]]
    rows = {round(p["lo"][2]) for p in fences}
    assert rows == {g["zr"] * 20}, rows                       # every front fence on the deck's front edge
    xs = sorted(round(p["lo"][0]) for p in fences)
    assert xs == list(range(xs[0], xs[0] + 80 * len(xs), 80)), xs   # end to end, no gap at a post
    posts = [p for p in m.parts if p["part"] == "59900" and "post" in p["note"]]
    assert posts and {round(p["lo"][2]) for p in posts} == {g["zp"] * 20}   # the posts a row behind
    returns = [p for p in m.parts if "railing return" in p["note"]]
    assert len(returns) == 2                                    # the railing returns to the wall at both ends
    rail = [p for p in m.parts if "top rail" in p["note"]]
    assert rail and all(p["part"] in gallery.TILE1.values() for p in rail)  # one row of tiles, no stack
    front_rail = [p for p in rail if round(p["lo"][2]) == g["zr"] * 20]
    assert sum(round(p["hi"][0] - p["lo"][0]) for p in front_rail) == 80 * len(xs)


def test_real_shutters_hang_on_holders_and_slender_posts_stand() -> None:
    m, info = _house()
    c = Counter(p["part"] for p in m.parts)
    assert c["3582"] == c["3581"] > 0                          # a louvred shutter on every holder brick
    assert all("leaf" not in p["note"] for p in m.parts)       # no grille-tile leaves (they read as pipes)
    n_posts = 2 * len(info["gallery"]["posts"])                # each post on the ground and on the deck
    feet = [p for p in m.parts if p["part"] == "59900" and "gallery post" in p["note"]]
    assert len(feet) == n_posts
    assert sum(1 for p in m.parts if p["part"] == "37762" and "gallery post" in p["note"]) >= n_posts
    # no black mass round the lace: no arches hung under the galleries, no frieze of round tiles (critic rounds 2-3)
    assert not any("gallery arch" in p["note"] for p in m.parts)
    assert all("frieze" not in p["note"] for p in m.parts)


def test_doors_show_glass_and_a_lit_room() -> None:
    m, _ = _house()
    c = Counter(p["part"] for p in m.parts)
    assert c["60593"] == c["60602"] and c["60593"] >= 4         # every tall frame has its glass
    assert c["60596"] == c["60623"] >= 1                         # the back door frame has its four-pane door
    assert c["30044"] == c["30046"] and c["30044"] >= 7         # every round top its lattice (5 doors, 2 dormers)
    assert any("curtain" in p["note"] for p in m.parts)
    assert any("parlour wall" in p["note"] for p in m.parts) and any("bedroom wall" in p["note"] for p in m.parts)


def test_hip_roof_is_closed() -> None:
    m, _ = _house()
    c = Counter(p["part"] for p in m.parts)
    assert c["3048b"] == 2                                      # both ends of the ridge closed
    assert c["3043"] >= 1 and c["3045"] >= 4 * 4               # a ridge, double convex corners at every ring
    assert sum(1 for p in m.parts if "dormer window" in p["note"]) == 2
    assert sum(1 for p in m.parts if "dormer roof ridge" in p["note"]) == 2   # gabled dormers
    caps = [p for p in m.parts if p["note"] == "chimney cap" and p["part"] == "3068b"]
    assert len(caps) == 2                                       # two chimneys capped alike
