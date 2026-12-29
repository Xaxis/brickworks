"""The tabs on somebody's page, /u/<handle> (pagefinish, 2026-12-28).

A tab known to hold nothing is not offered on somebody else's page: an empty
Builds or Lists was a dead end for a visitor and one more address with
nothing on it for a crawler. One section left (nothing in any tab: Models,
which says what will show there; the house account: its models) is that
section's heading and count, not a row of one tab that does nothing when
pressed. Two or more: the tabs. Your own page (/profile, web/profile.html)
keeps its empty tabs, each saying what to do.

Drawn by api/people.js through the design stand-in's people
(tools/web/design_stand_in.mjs): new-here has nothing yet, the house account
models alone, design-tester models, builds, lists and likes.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TAB = re.compile(r'<a href="([^"]*)" data-tab="([a-z]+)"( aria-current="page")?>')
HEAD = re.compile(r'<h2 class="work-head" data-tab="([a-z]+)">([^<]+)(?: <span class="n">([0-9][0-9,.]*)</span>)?</h2>')


def drawn(*paths: str) -> dict | None:
    if shutil.which("node") is None:
        return None
    script = (
        "const s = await import('./tools/web/design_stand_in.mjs');"
        "const out = {};"
        f"for (const path of {json.dumps(list(paths))}) {{ const r = await s.serverPage('api', path);"
        "  out[path] = { status: r.status, html: r.html }; }"
        "console.log(JSON.stringify(out));"
    )
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=120, check=True)
    return json.loads(done.stdout.strip().splitlines()[-1])


def tabs(html: str) -> list[str]:
    return [m.group(2) + ("*" if m.group(3) else "") for m in TAB.finditer(html)]


def head(html: str) -> tuple[str, str, str] | None:
    found = HEAD.search(html)
    return (found.group(1), found.group(2), found.group(3) or "") if found else None


def panel(html: str) -> str:
    found = re.search(r'<div class="tab-panel" data-panel="([a-z]+)">', html)
    return found.group(1) if found else ""


def test_somebody_with_nothing_yet_has_models_alone() -> None:
    out = drawn("/u/new-here", "/u/new-here?tab=lists", "/u/new-here?tab=builds", "/de/u/new-here")
    if out is None:
        return
    for path, one in out.items():
        assert one["status"] == 200, path
        # No row of tabs: Models as the section's heading, no count of none.
        assert tabs(one["html"]) == [] and 'class="tabs obj-tabs"' not in one["html"], (path, tabs(one["html"]))
        assert head(one["html"]) is not None and head(one["html"])[0] == "models" and not head(one["html"])[2], path
        assert panel(one["html"]) == "models", path
    assert head(out["/u/new-here"]["html"])[1] == "Models"
    assert head(out["/de/u/new-here"]["html"])[1] == "Modelle"
    # The one section says what will show there.
    assert "Nothing in the gallery yet." in out["/u/new-here"]["html"]


def test_an_empty_tab_is_not_offered_beside_full_ones() -> None:
    out = drawn("/u/brickworks?tests=1", "/u/design-tester")
    if out is None:
        return
    # The house account has models, no builds and no lists: Models and its
    # count as the heading.
    house = out["/u/brickworks?tests=1"]["html"]
    assert tabs(house) == [] and head(house) is not None and head(house)[:2] == ("models", "Models") and head(house)[2]
    # Somebody with something in each offers each, every one with its count,
    # and no heading of one section.
    full = out["/u/design-tester"]["html"]
    assert tabs(full) == ["models*", "builds", "lists", "likes"], tabs(full)
    assert head(full) is None
    for name in ["builds", "lists", "likes"]:
        assert re.search(f'data-tab="{name}">[^<]+ <span class="n">[0-9]', full), name
