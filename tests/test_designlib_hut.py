"""The alpine hut's techniques (tools/designlib/hut.py; showcase18).

The brief's four problems, each held to its answer in the technique close-up: snow that reads as snow (a white roof
whose eave rolls over in a curved lip, drifts down every rise of the hill, never a stepped slab), a hut that is not
a brick box (log walls whose corners cross, a rubble base whose stones stand proud only where the snow leaves room,
shutters hung on the frame's own pins and folded back, a closed roof), a fir with snow on every tier, and ground
that is a slope (terraces a brick apart, hollow, a trodden path a plate down climbing on log steps). The physical
proof is src/dev/roof_audit.gd --gate (bench/results/showcase18-2026-12-30/FINDINGS.txt).
"""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import detail  # noqa: E402
import hut  # noqa: E402
import lib2  # noqa: E402
import signalbox  # noqa: E402

_CLOSEUP = {}


def _closeup():
    if not _CLOSEUP:
        _CLOSEUP["m"], _CLOSEUP["info"] = hut.closeup()
    return _CLOSEUP["m"], _CLOSEUP["info"]


def _box(p):
    return lib2.box_of(p["part"], p["M"], p["origin"])


def test_the_close_up_is_clean_and_has_no_seam() -> None:
    m, _ = _closeup()
    assert m.problems == [], m.problems[:5]
    assert signalbox.seams(m) == [], signalbox.seams(m)


def test_the_snow_roof_is_closed_and_its_eaves_roll_over_in_a_lip() -> None:
    m, info = _closeup()
    g = info["roof"]["gaps"]
    assert g["closed"], g
    lips = [p for p in m.parts if p["note"] == "snow lip"]
    # every column between the verges of both halves: a curved slope, white
    assert len(lips) == 2 * (10 + 2 * 1 - 2), len(lips)
    assert all(p["part"] == "11477" and p["colour"] == lib2.WHITE for p in lips)
    # no inverted curve under the eave (its hollow foot showed to the front as a row of sockets, v1)
    assert not any(p["part"] == "24201" for p in m.parts)
    # the field white, the board's upper lane white over its dark lower lane (the snow's depth seen from a gable)
    field = [p for p in m.parts if p["note"].startswith("snow ") and p["note"][5:].isdigit()]
    assert field and all(p["colour"] == lib2.WHITE for p in field)
    board = [p for p in m.parts if p["note"] == "bargeboard"]
    assert {p["colour"] for p in board} == {lib2.WHITE, hut.TIMBER}, {p["colour"] for p in board}
    assert info["roof"]["finials"] > 0


def test_the_log_corners_cross_as_a_notched_cabin_does() -> None:
    m, info = _closeup()
    x0, z0, W, D = 6, 4, 10, 10
    # each corner's two end cells: past the front or back wall along x, past the side wall along z
    ends = set(info["ends"])
    corners = [(x0 - 1, z0), (x0 + W, z0), (x0 - 1, z0 + D - 1), (x0 + W, z0 + D - 1),
               (x0, z0 - 1), (x0 + W - 1, z0 - 1), (x0, z0 + D), (x0 + W - 1, z0 + D)]
    assert ends == set(corners), sorted(ends)
    y_logs = 2 + 3 * hut.STONE_COURSES + 2
    for (cx, cz) in corners:
        here = [p for p in m.parts if p["note"].startswith(("log ", "log end"))
                and _box(p)[0][0] <= cx * lib2.STUD < _box(p)[1][0]
                and _box(p)[0][2] <= cz * lib2.STUD < _box(p)[1][2]]
        courses = sorted((round(_box(p)[0][1] / lib2.PLATE) - y_logs) // 3 for p in here)
        # a column of ends, log and round brick by turns, from the course its wall first runs out (the first or
        # the second) to the last but one: nothing past the corner at the first or the last course
        assert courses in ([1, 2, 3, 4], [2, 3, 4]), ((cx, cz), courses)
        kinds = [p["part"] == "3062b" for p in sorted(here, key=lambda p: _box(p)[0][1])]
        assert all(a != b for a, b in zip(kinds, kinds[1:])), ((cx, cz), kinds)
    stubs = [p for p in m.parts if p["note"].startswith("log end")]
    assert stubs and all(p["part"] == "3062b" for p in stubs)


def test_the_shutters_hang_on_the_frames_pins_folded_back() -> None:
    m, info = _closeup()
    w = info["window"]
    P, L = detail.ld(m, w["frame"])
    fb = _box(m.parts[w["frame"]])
    for i, pin_x in zip(w["shutters"], (-40, 40)):
        Q, _ = detail.ld(m, i)
        local = lib2.apply(tuple(zip(*L)), tuple(Q[k] - P[k] for k in range(3)))
        assert [round(v, 3) for v in local] == [pin_x, 0, -12], local
        sb = _box(m.parts[i])
        # folded back: the shutter lies beside the frame, not over the glass
        assert sb[1][0] <= fb[0][0] + 0.01 or sb[0][0] >= fb[1][0] - 0.01, (sb, fb)
    lines = hut.shutter_lines(m, [w])
    assert sum("MOTION_TRACK" in ln for ln in lines) == 2
    assert lines[-1].endswith(f"{hut.SHUTTER_TURN} EASE")


def test_the_stone_shows_its_stones_only_above_the_snow() -> None:
    m, info = _closeup()
    tops = info["ground"]["tops"]
    proud = [p for p in m.parts if p["note"] == "stone proud"]
    assert proud
    for p in proud:
        lo, hi = _box(p)
        cell = (int((lo[0] + hi[0]) / 2 // lib2.STUD), int((lo[2] + hi[2]) / 2 // lib2.STUD))
        assert tops.get(cell, 0) * lib2.PLATE <= lo[1] + 0.01, (p["note"], cell, tops.get(cell), lo)
    assert info["stone"]["hidden"] > 0 and info["stone"]["shown"] > 0


def test_the_hill_is_terraces_softened_by_drifts_with_a_path_on_log_steps() -> None:
    m, info = _closeup()
    g = info["ground"]
    assert g["drifts"] >= 30 and g["steps"] >= 2 and g["footprints"] >= 8, g
    drifts = [p for p in m.parts if p["note"] == "snow drift"]
    assert {p["part"] for p in drifts} >= {"61678", "50950"}
    trodden = [p for p in m.parts if p["note"] in ("trodden snow", "footprint")]
    banks = [p for p in m.parts if p["note"] == "snow"]
    # the path a plate under the bank on the same terrace: its tiles' tops a plate lower
    bank_tops = {round(_box(p)[1][1]) for p in banks}
    assert trodden and all(round(_box(p)[1][1]) + lib2.PLATE in bank_tops for p in trodden)
    steps = [p for p in m.parts if p["note"] == "path step"]
    assert steps and all(p["part"] in ("98283", "15533") for p in steps)
    # hollow: no face brick where nothing shows (an interior cell of a terrace has none under its bed)
    faces = [p for p in m.parts if p["note"] == "hill face"]
    assert len(faces) < 200, len(faces)


def test_the_fir_has_snow_on_every_tier_and_narrows() -> None:
    m, info = _closeup()
    tiers = len(hut.FIR_TIERS)
    for n in range(tiers):
        greens = [p for p in m.parts if p["note"] == f"fir bough {n}"]
        assert len(greens) >= 2, n
        assert all(p["colour"] in (lib2.DARK_GREEN, lib2.GREEN) for p in greens)
        if hut.FIR_TIERS[n][2]:
            assert any(p["note"] == f"snow on bough {n}" and p["colour"] == lib2.WHITE for p in m.parts), n
    low = [p["part"] for p in m.parts if p["note"] == "fir bough 0"]
    high = [p["part"] for p in m.parts if p["note"] == f"fir bough {tiers - 1}"]
    assert set(low) == {"2417"} and set(high) == {"2423"}
    assert info["fir"]["top"] > 40


def _cells(p) -> set:
    lo, hi = _box(p)
    return {(i, k) for i in range(round(lo[0] / lib2.STUD), round(hi[0] / lib2.STUD))
            for k in range(round(lo[2] / lib2.STUD), round(hi[2] / lib2.STUD))}


def _held_by_studs(m, keep) -> set:
    """The parts among keep joined to the base (a part whose foot is at 0) through parts above or under them whose
    feet meet their tops on a shared cell: the plates and bricks of the ground, nothing turned."""
    rec = [(round(_box(p)[0][1]), round(_box(p)[1][1]), _cells(p)) for p in m.parts]
    feet, tops = {}, {}
    for i, (b, t, _) in enumerate(rec):
        feet.setdefault(b, []).append(i)
        tops.setdefault(t, []).append(i)
    seen = {i for i, r in enumerate(rec) if r[0] == 0}
    todo = list(seen)
    while todo:
        i = todo.pop()
        b, t, cells = rec[i]
        for j in feet.get(t, []) + tops.get(b, []):
            if j not in seen and m.parts[j]["note"] in keep and rec[j][2] & cells:
                seen.add(j)
                todo.append(j)
    return seen


def test_every_snow_bed_plate_is_held_through_the_beds_to_the_base() -> None:
    # two random fills of a terrace's patch put their joints on the same lines: a strip beside the hut and a corner
    # by the tree lay on nothing and on each other only (v3's audit, floating 2). Each bed's upper plates now join
    # its lower ones, and a hand is kept only when every plate reaches one resting on the face's bricks
    m, _ = _closeup()
    keep = {"base", "snow bed", "hill face"}
    held = _held_by_studs(m, keep)
    beds = [i for i, p in enumerate(m.parts) if p["note"] == "snow bed"]
    assert len(beds) > 100
    loose = [(m.parts[i]["part"], m.parts[i]["origin"]) for i in beds if i not in held]
    assert loose == [], loose[:6]


def test_a_bed_over_a_hollow_strip_keeps_only_a_hand_that_holds() -> None:
    # a strip two studs deep over nothing but its two ends: a lower plate wholly inside it is held only by an upper
    # plate that reaches across to one resting on an end
    cells = {(i, k) for i in range(8) for k in range(2)}
    support = {(0, 0), (0, 1), (7, 0), (7, 1)}
    for seed in range(12):
        m = lib2.Model("strip")
        hut.bed(m, cells, 0, lib2.WHITE, __import__("random").Random(seed), note="snow bed", support=support)
        assert m.problems == [], (seed, m.problems)
        low = [p for p in m.parts if round(_box(p)[0][1]) == 0]
        up = [p for p in m.parts if round(_box(p)[0][1]) == lib2.PLATE]
        assert low and up
        cells_of = [_cells(p) for p in low]
        joined = {i for i, c in enumerate(cells_of) if c & support}
        grew = True
        while grew:
            grew = False
            for p in up:
                over = {i for i, c in enumerate(cells_of) if c & _cells(p)}
                if over & joined and not over <= joined:
                    joined |= over
                    grew = True
        assert joined == set(range(len(low))), (seed, len(joined), len(low))
