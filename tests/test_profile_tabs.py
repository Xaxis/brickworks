"""The tabs on somebody's page, /u/<handle> (pagefinish, 2026-12-28).

A tab known to hold nothing is not offered on somebody else's page: an empty
Builds or Lists was a dead end for a visitor and one more address with
nothing on it for a crawler. With nothing in any tab, Models alone, which
says what will show there. Your own page (/profile, web/profile.html) keeps
its empty tabs, each saying what to do.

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


def panel(html: str) -> str:
    found = re.search(r'<div class="tab-panel" data-panel="([a-z]+)">', html)
    return found.group(1) if found else ""


def test_somebody_with_nothing_yet_has_models_alone() -> None:
    out = drawn("/u/new-here", "/u/new-here?tab=lists", "/u/new-here?tab=builds", "/de/u/new-here")
    if out is None:
        return
    for path, one in out.items():
        assert one["status"] == 200, path
        assert tabs(one["html"]) == ["models*"], (path, tabs(one["html"]))
        assert panel(one["html"]) == "models", path
    # The one tab says what will show there.
    assert "Nothing in the gallery yet." in out["/u/new-here"]["html"]


def test_an_empty_tab_is_not_offered_beside_full_ones() -> None:
    out = drawn("/u/brickworks?tests=1", "/u/design-tester")
    if out is None:
        return
    # The house account has models, no builds and no lists.
    assert tabs(out["/u/brickworks?tests=1"]["html"]) == ["models*"]
    # Somebody with something in each offers each, every one with its count.
    full = out["/u/design-tester"]["html"]
    assert tabs(full) == ["models*", "builds", "lists", "likes"], tabs(full)
    for name in ["builds", "lists", "likes"]:
        assert re.search(f'data-tab="{name}">[^<]+ <span class="n">[0-9]', full), name
