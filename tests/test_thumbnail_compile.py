"""A file browser's picture of a model compiles only the reading it needs.

The Linux package's thumbnailer runs the app with --thumbnail: the main loop
(src/boot/brickworks_loop.gd) loads src/render/model_thumbnail.gd in the main
scene's place, and loading a script compiles every class it names, and
theirs, before a line of it runs (GDScriptCache::finish_compiling). So every
script the drawer reaches by name is compiled for each picture, however far
down the chain it is named.

StudioIo names Later for StudioDecor, which the picture never asks for, and
Later named Working for a type: Working names Builder, and Builder the
studio. 0.20.7's thumbnailer compiled 149 scripts for a picture that needs 7;
when EditVerbs came to name Toolbar it was 235, and the .deb's thumbnails
took 1.38 times 0.20.7's (thumbfast, 2026-12-27). This fails when the
drawer reaches the app again, and says by what chain.

The scripts are read as tools/web/start_closure.py reads them for the first
screen: every class name outside comments and strings, preloads, and extends
by path.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "web"))
from start_closure import graph as _graph  # noqa: E402
from start_closure import scripts as _scripts  # noqa: E402
from start_closure import tokens as _tokens  # noqa: E402

LOOP = "res://src/boot/brickworks_loop.gd"
# What the drawer may compile, comments not counted: its own reading (LdrModel,
# StudioIo, Lbm) is about 36,000 tokens, and the studio it reached was 1.15
# million. Room for the reading to grow, none for the app.
MOST_TOKENS = 100_000
# Where the app is: nothing a picture runs is in these.
APP = ("res://src/main.gd", "res://src/ui/", "res://src/assembly/", "res://src/ai/", "res://ui/")


def _drawer() -> str:
    """The script the main loop loads for --thumbnail (BrickworksLoop.THUMBNAIL)."""
    found = re.search(r'^const THUMBNAIL := "(res://[^"]+)"', (ROOT / LOOP.removeprefix("res://")).read_text(), re.M)
    assert found, "%s has no THUMBNAIL constant" % LOOP
    return found.group(1)


def _walk(deps: dict[str, set[str]], seeds: list[str]) -> dict[str, str | None]:
    """Every script [seeds] compile: each by the script that named it first."""
    came_from: dict[str, str | None] = {seed: None for seed in seeds}
    queue = list(seeds)
    while queue:
        at = queue.pop(0)
        for nxt in sorted(deps.get(at, ())):
            if nxt not in came_from:
                came_from[nxt] = at
                queue.append(nxt)
    return came_from


def _chain(came_from: dict[str, str | None], path: str) -> str:
    chain = [path]
    while came_from[chain[-1]] is not None:
        chain.append(came_from[chain[-1]])
    return " <- ".join(p.removeprefix("res://") for p in chain)


def test_the_drawer_is_the_model_thumbnail():
    """The walk starts where the engine does for a picture."""
    assert _drawer() == "res://src/render/model_thumbnail.gd"
    assert (ROOT / "src" / "render" / "model_thumbnail.gd").exists()


def test_a_picture_compiles_nothing_of_the_studio():
    """Neither the main loop nor the drawer reaches the app's own scripts."""
    _, deps = _graph()
    came_from = _walk(deps, [LOOP, _drawer()])
    assert "res://src/parts/ldr_model.gd" in came_from, "the walk did not reach the reading"
    strays = sorted(p for p in came_from if p.startswith(APP))
    # The first few, each with how the picture reaches it: one cut there
    # usually takes the rest.
    assert not strays, "a thumbnail compiles %d of the app's scripts, which it never runs:\n%s" % (
        len(strays), "\n".join(_chain(came_from, p) for p in strays[:6]))


def test_a_picture_compiles_little():
    """What it compiles stays near its reading's size."""
    _, deps = _graph()
    texts = _scripts()
    came_from = _walk(deps, [LOOP, _drawer()])
    sizes = sorted(((_tokens(texts[p]), p) for p in came_from if p in texts), reverse=True)
    total = sum(size for size, _ in sizes)
    assert total <= MOST_TOKENS, "a thumbnail compiles %d tokens in %d scripts (at most %d); the largest:\n%s" % (
        total, len(sizes), MOST_TOKENS, "\n".join("%7d  %s" % (size, _chain(came_from, p))
                                                  for size, p in sizes[:8]))
