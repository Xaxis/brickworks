"""Every look the app can draw is warmed before it is needed, or said why not.

In a browser each look links its shader programs in the frame it is first
drawn (perfmap, 2026-12-06: 1.1 s and 5.2 s frames). LookWarm
(src/render/look_warm.gd) draws each look once out of sight after the studio
is up. Its LOOKS name what each look draws with, and NOT_WARMED the rest with
a reason. This holds both to what src/ can make: every shader file, and every
script that makes a material or a shader of its own. A look added anywhere
without a line in either fails here.
"""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WARM = ROOT / "src/render/look_warm.gd"
# What makes a material or a shader in code: each such script draws a look.
MAKERS = re.compile(r"\b(ShaderMaterial|StandardMaterial3D|ORMMaterial3D|Shader|VisualShader)\.new\(\)")


def _const(text: str, name: str) -> str:
    """The text of `const NAME: Dictionary = { ... }`, to its closing brace."""
    start = text.index(f"const {name}: Dictionary = {{")
    depth = 0
    for at in range(text.index("{", start), len(text)):
        depth += {"{": 1, "}": -1}.get(text[at], 0)
        if depth == 0:
            return text[start:at + 1]
    raise AssertionError(f"{name} in look_warm.gd never closes")


def _listed() -> tuple[dict[str, list[str]], dict[str, str]]:
    """LOOKS as {look: [paths]} and NOT_WARMED as {path: reason}."""
    text = WARM.read_text()
    looks: dict[str, list[str]] = {}
    for name, body in re.findall(r'&"(\w+)": \[(.*?)\]', _const(text, "LOOKS"), re.S):
        looks[name] = re.findall(r'"(res://[^"]+)"', body)
    not_warmed = dict(re.findall(r'"(res://[^"]+)": "([^"]*)"', _const(text, "NOT_WARMED")))
    return looks, not_warmed


def _drawable() -> set[str]:
    """Every shader src/ has and every script there that makes a material or
    a shader, as res:// paths; src/dev's probes and LookWarm itself aside."""
    found: set[str] = set()
    for path in (ROOT / "src").rglob("*"):
        rel = path.relative_to(ROOT).as_posix()
        if rel.startswith("src/dev/") or path == WARM:
            continue
        if path.suffix == ".gdshader":
            found.add("res://" + rel)
        elif path.suffix == ".gd" and MAKERS.search(path.read_text(errors="replace")):
            found.add("res://" + rel)
    return found


def missing(drawable: set[str], looks: dict[str, list[str]], not_warmed: dict[str, str]) -> list[str]:
    """What src/ can draw that neither list names."""
    named = {p for paths in looks.values() for p in paths} | set(not_warmed)
    return sorted(drawable - named)


def test_every_look_is_warmed_or_said_why_not() -> None:
    looks, not_warmed = _listed()
    gone = missing(_drawable(), looks, not_warmed)
    assert not gone, (f"{len(gone)} looks src/ can draw are in neither LookWarm.LOOKS nor NOT_WARMED: {gone}. "
                      "Warm each in src/render/look_warm.gd, or say in NOT_WARMED why its first frame is no "
                      "one's wait")


def test_the_lists_name_only_what_is_there_and_each_once() -> None:
    looks, not_warmed = _listed()
    warmed = [p for paths in looks.values() for p in paths]
    assert len(warmed) == len(set(warmed)), "a path is in two looks"
    both = sorted(set(warmed) & set(not_warmed))
    assert not both, f"warmed and not warmed at once: {both}"
    gone = sorted(p for p in set(warmed) | set(not_warmed) if not (ROOT / p[len("res://"):]).exists())
    assert not gone, f"LookWarm names files that are not there: {gone}"
    empty = sorted(p for p, why in not_warmed.items() if len(why.strip()) < 10)
    assert not empty, f"NOT_WARMED without a reason: {empty}"


def test_every_look_has_its_way_of_being_drawn() -> None:
    looks, _ = _listed()
    body = WARM.read_text().split("func _warm(", 1)[1].split("\nfunc ", 1)[0]
    drawn = set(re.findall(r'&"(\w+)"', body))
    assert looks, "LookWarm.LOOKS is empty"
    assert set(looks) <= drawn, f"looks _warm does not draw: {sorted(set(looks) - drawn)}"


def test_a_look_left_out_fails() -> None:
    """The check bites: any one entry taken out of either list is missing."""
    looks, not_warmed = _listed()
    drawable = _drawable()
    assert not missing(drawable, looks, not_warmed)
    for look, paths in looks.items():
        for path in paths:
            if path in drawable:
                fewer = {k: [p for p in v if p != path] for k, v in looks.items()}
                assert missing(drawable, fewer, not_warmed) == [path], f"{look}'s {path} left out was not missed"
    for path in not_warmed:
        if path in drawable:
            fewer = {p: why for p, why in not_warmed.items() if p != path}
            assert missing(drawable, looks, fewer) == [path], f"{path} left out of NOT_WARMED was not missed"
    # A new shader nobody listed.
    assert missing(drawable | {"res://src/render/new_look.gdshader"}, looks, not_warmed) == \
        ["res://src/render/new_look.gdshader"]
