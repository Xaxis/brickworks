"""One way of counting what a set's box holds (canbuild, 2026-12-10).

Rebrickable lists a set's parts by their mould (3001a, 3010a, 3008b), where
LDraw, and so the catalogue, names only the part (3001). The app counts such
a moulding in what a person has as the part it stands in for
(Collection.pool keeps it, Collection.allocate lets it stand in), so the
site does too, in one place (api/_owned.js heldLots and setHolds), and every
place that counts a set's inventory as what somebody has goes through it:

  a person's pool             api/_owned.js poolOf
  the alternate builds' index api/_alts.js indexFrom
  a challenge's set, kept     api/admin.js setChallenge
  a challenge's set, counted  api/_challenges.js setLotsOf

Each test here fails if any of them counts a set with 3001a in it otherwise
than the same set with 3001. What a model or a set needs is spelled without
it (keyed), as the app's Collection.needs_of_ldraw and OwnCounts.set_needs
count no moulding they do not name: held to the app on real sets and models
by src/dev/canbuild_probe.gd.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path
from typing import Any

import pytest

ROOT = Path(__file__).resolve().parent.parent
needs_node = pytest.mark.skipif(shutil.which("node") is None, reason="no node here")

# The catalogue names 3001, 3010 and 3008; Rebrickable's moulds of them are
# not in it, and neither is 3149ac01, an assembly nobody's model is made of.
FACTS = {"known": ["3001", "3010", "3008", "3003"], "moved": {}, "plain": {}}
# The same box twice: once as Rebrickable lists it, by mould, once by part.
MOULDS = {"n": "By mould", "p": [["3001a", 4, 2], ["3001", 4, 1], ["3010a", 1, 3], ["3003", 4, 5], ["3149ac01", 7, 1]],
          "s": [["3008b", 1, 2]]}
PARTS = {"n": "By part", "p": [["3001", 4, 3], ["3010", 1, 3], ["3003", 4, 5]], "s": [["3008", 1, 2]]}


def node(script: str) -> Any:
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=120)
    assert done.returncode == 0, done.stderr
    return json.loads(done.stdout.strip().splitlines()[-1])


def run(body: str) -> Any:
    """[body] with api/_owned.js as `o`, api/_alts.js as `a`, the facts in use
    as `facts`, and the two boxes as `moulds` and `parts`."""
    return node(
        "const o = await import('./api/_owned.js');"
        "const a = await import('./api/_alts.js');"
        f"const facts = o.useFacts({json.dumps(FACTS)});"
        f"const moulds = {json.dumps(MOULDS)}; const parts = {json.dumps(PARTS)};"
        "const sorted = (lots) => lots.map((l) => `${l.part}/${l.colour}x${l.qty}`).sort();"
        f"console.log(JSON.stringify(await (async () => {{ {body} }})()));")


@needs_node
def test_a_box_holds_its_moulds_as_their_parts() -> None:
    said = run("return { m: sorted(o.setHolds(moulds)), p: sorted(o.setHolds(parts)),"
               " ms: sorted(o.setHolds(moulds, { spares: true })), ps: sorted(o.setHolds(parts, { spares: true })) };")
    assert said["m"] == said["p"] == ["3001/4x3", "3003/4x5", "3010/1x3"]
    assert said["ms"] == said["ps"] == ["3001/4x3", "3003/4x5", "3008/1x2", "3010/1x3"]


@needs_node
def test_a_persons_pool_counts_the_box_the_same_way() -> None:
    # One copy of each, its spares kept; and two copies with a 3001 marked missing.
    said = run(
        "const shard = (record) => async () => ({ sets: { 'x-1': record } });"
        "const pool = async (record, entry) => sorted((await o.poolOf({ sets: [entry], parts: [] }, shard(record))).lots);"
        "const one = { set: 'x-1', qty: 1, spares: true };"
        "const two = { set: 'x-1', qty: 2, missing: [{ part: '3001', colour: 4, qty: 1 }] };"
        "return { m1: await pool(moulds, one), p1: await pool(parts, one), m2: await pool(moulds, two), p2: await pool(parts, two),"
        " loose: sorted((await o.poolOf({ sets: [], parts: [{ part: '3001a', colour: 4, qty: 2 }] }, shard(parts))).lots) };")
    assert said["m1"] == said["p1"] == ["3001/4x3", "3003/4x5", "3008/1x2", "3010/1x3"]
    assert said["m2"] == said["p2"] == ["3001/4x5", "3003/4x10", "3010/1x6"]
    # A loose 3001a somebody typed in is theirs as a 3001 too.
    assert said["loose"] == ["3001/4x2"]


@needs_node
def test_a_part_the_catalogue_names_only_by_its_mould_is_kept() -> None:
    # The catalogue has 4697b and no 4697: spelled once it is 4697, and a
    # pool that spelled it twice lost it (5891-1's one 4697b, canbuild).
    said = node(
        "const o = await import('./api/_owned.js');"
        "o.useFacts({ known: ['4697b', '3001'], moved: {}, plain: {} });"
        "const box = { p: [['4697b', 71, 1], ['3001', 4, 2]] };"
        "const pool = (await o.poolOf({ sets: [{ set: 'x-1' }], parts: [{ part: '4697b', colour: 71, qty: 2 }] },"
        "  async () => ({ sets: { 'x-1': box } }))).lots.map((l) => `${l.part}/${l.colour}x${l.qty}`).sort();"
        "console.log(JSON.stringify({ pool, box: o.setHolds(box).map((l) => `${l.part}/${l.colour}x${l.qty}`).sort() }));")
    assert said["box"] == ["3001/4x2", "4697/71x1"]
    assert said["pool"] == ["3001/4x2", "4697/71x3"]


@needs_node
def test_the_alternate_builds_index_counts_the_box_the_same_way() -> None:
    said = run(
        "const index = a.indexFrom([{ sets: { 'm-1': moulds, 'p-1': parts } }], facts);"
        "const at = (set) => index.sets.indexOf(set);"
        "const qty = (key, set) => { const k = index.keys.get(key); if (!k) return 0;"
        "  const n = [...k.at].indexOf(at(set)); return n < 0 ? 0 : k.qty[n]; };"
        "return { pieces: [index.pieces[at('m-1')], index.pieces[at('p-1')]],"
        " bricks: [qty('3001/4', 'm-1'), qty('3001/4', 'p-1')], long: [qty('3010/1', 'm-1'), qty('3010/1', 'p-1')] };")
    assert said["pieces"] == [11, 11]
    assert said["bricks"] == [3, 3]
    assert said["long"] == [3, 3]


@needs_node
def test_what_a_set_needs_is_spelled_without_it() -> None:
    # The app's OwnCounts.set_needs counts no moulding the catalogue does not
    # name: a set's page and What can I build? say the same pieces.
    said = run("return sorted(o.keyed(moulds.p, facts));")
    assert said == ["3001/4x1", "3003/4x5"]


def test_every_place_counts_a_set_through_setHolds() -> None:
    """A challenge's set (kept by /admin, counted again by the challenge's
    rules before it was kept) and the alternate builds' index read a set's
    record only through setHolds: a fifth way of counting one would fail
    here before it shipped."""
    for name in ("api/admin.js", "api/_challenges.js", "api/_alts.js"):
        text = (ROOT / name).read_text(encoding="utf-8")
        assert "setHolds(" in text, f"{name} counts a set without setHolds"
        assert not re.search(r"\bkeyed\([^)]*record", text), f"{name} spells a set's record with keyed"
        assert not re.search(r"\.\.\.\(record\.[ps]\b", text), f"{name} reads a set's rows itself"
    owned = (ROOT / "api/_owned.js").read_text(encoding="utf-8")
    pool = owned[owned.index("export async function poolOf"):owned.index("export const heldLots")]
    assert "setHolds(record)" in pool and "record.p" not in pool, "poolOf counts a set's parts without setHolds"
    for path in sorted((ROOT / "api").glob("*.js")):
        text = path.read_text(encoding="utf-8")
        assert not re.search(r"\bkeyed\(\s*\[?\s*(\.\.\.)?\(?\s*record\.[ps]\b", text), \
            f"{path.name} counts a set's inventory with keyed: use setHolds (api/_owned.js)"
