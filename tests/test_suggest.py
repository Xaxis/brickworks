"""The header's search groups what a builder types (headsearch, 2026-12-06).

api/_suggest.js suggestGroups puts what the gallery, the catalogue, Talk and
the docs found into five groups, the best group first. These drive the real
module with the shapes those places answer with: a builder's handle typed is
that builder before their builds; a word as typed beats the engine's reading
of it ("microscale" is Talk's Microscale, not a set read as "micro scale");
two groups that match alike keep models first; no builder is named whose name
does not hold what was typed; and nothing but this site's own addresses goes
out.
"""

from __future__ import annotations

import json
import shutil
import subprocess
from pathlib import Path
from typing import Any

import pytest

ROOT = Path(__file__).resolve().parent.parent

pytestmark = pytest.mark.skipif(shutil.which("node") is None, reason="no node")

PLACES = {
    "models": [
        {"id": "AbCdEfGh01", "name": "Snowgable Ski Chalet", "thumb": "x?v=abc1", "tags": ["chalet", "winter"],
         "by": {"handle": "brickmanbill", "name": "BrickManBill"}},
        {"id": "AbCdEfGh02", "name": "Redspire Gatehouse", "image": True, "tags": ["castle", "medieval"],
         "by": {"handle": "brickmanbill", "name": "BrickManBill"}},
        {"id": "AbCdEfGh03", "name": "6080 King's Castle", "image": True, "tags": ["castle"],
         "by": {"handle": "brickworks", "name": "Brickworks"}},
        {"id": "bad/../id", "name": "Castle of nowhere", "image": True, "by": {"handle": "someone", "name": "Someone"}},
    ],
    "sets": [
        {"id": "set-10188", "name": "Death Star", "library": {"set": "10188-1", "theme": "Star Wars", "year": 2008,
                                                              "parts": 3803, "page": "/library/set/10188-1"}},
        {"id": "set-40126", "name": "Micro Scale Bag End", "library": {"set": "40126-1", "theme": "The Hobbit",
                                                                       "year": 2014, "parts": 100,
                                                                       "page": "/library/set/40126-1"}},
        {"id": "set-6080", "name": "Castle", "library": {"set": "6073-1", "theme": "Castle", "year": 1984, "parts": 767,
                                                         "page": "javascript:alert(1)"}},
    ],
    "threads": [{"id": 1, "title": "Microscale", "replies": 3}, {"id": 17, "title": "Castles", "replies": 0}],
    "docs": [{"p": "Connect Claude", "s": "Connect", "h": "", "u": "/docs/connect-claude"},
             {"p": "Elsewhere", "s": "x", "h": "Castle", "u": "https://example.com/castle"}],
}


def groups(q: str, each: int = 4) -> Any:
    script = f"""
import {{ askedOf, suggestGroups }} from "./api/_suggest.js";
const places = {json.dumps(PLACES)};
console.log(JSON.stringify({{ groups: suggestGroups({json.dumps(q)}, places, {each}), asked: askedOf({json.dumps(q)}) }}));
"""
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=120)
    assert done.returncode == 0, done.stderr[-2000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


def kinds(answer: Any) -> list[str]:
    return [group["kind"] for group in answer["groups"]]


def test_a_handle_typed_is_that_builder_before_their_builds() -> None:
    answer = groups("brickmanbill")
    assert kinds(answer)[:2] == ["builders", "builds"]
    assert answer["groups"][0]["rows"] == [{"href": "/u/brickmanbill", "name": "BrickManBill", "handle": "brickmanbill",
                                            "picture": ""}]


def test_a_word_as_typed_beats_a_word_read_apart() -> None:
    answer = groups("microscale")
    assert kinds(answer)[0] == "talk", answer
    assert answer["groups"][0]["rows"][0]["href"] == "/talk/t/1/microscale"
    assert "sets" in kinds(answer)


def test_models_first_when_groups_match_alike_and_only_this_sites_addresses() -> None:
    answer = groups("castle")
    assert kinds(answer)[0] == "builds", answer
    builds = answer["groups"][0]["rows"]
    assert {row["href"] for row in builds} == {"/m/AbCdEfGh02", "/m/AbCdEfGh03"}
    sets = next(group for group in answer["groups"] if group["kind"] == "sets")["rows"]
    # A page that is not the catalogue's is never linked: the set's own address instead.
    assert sets[0]["href"] == "/library/set-6080"
    assert "docs" not in kinds(answer)


def test_a_set_number_and_a_misspelling_find_the_set() -> None:
    assert groups("10188")["groups"][0]["rows"][0] == {"href": "/library/set/10188-1", "name": "Death Star",
                                                       "number": "10188-1", "picture": "/library/set-10188.webp"}
    assert groups("deathstar")["groups"][0]["rows"][0]["name"] == "Death Star"


def test_no_builder_named_whose_name_does_not_say_it() -> None:
    answer = groups("chalet")
    assert "builders" not in kinds(answer)
    assert answer["groups"][0]["rows"][0]["by"] == "BrickManBill"
    assert answer["groups"][0]["rows"][0]["picture"] == "/m/AbCdEfGh01.webp?v=abc1"


def test_docs_and_limits() -> None:
    assert groups("connect claude")["groups"][0] == {"kind": "docs", "total": 1, "rows": [
        {"href": "/docs/connect-claude", "name": "Connect Claude", "page": ""}]}
    assert groups("c")["groups"] == []
    assert groups("castle", each=1)["groups"][0]["rows"][0]["href"] == "/m/AbCdEfGh02"
    assert groups("castle", each=1)["groups"][0]["total"] == 2
    assert groups("​ca  stle﻿" + "x" * 200)["asked"] == "ca stle" + "x" * 93
