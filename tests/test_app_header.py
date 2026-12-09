"""The app's header is the site's: the same height, ground, mark and controls.

src/ui/app_header.gd draws the header every mode of the app has (appchrome,
2026-11-23: the owner found Build it's view with no Brickworks mark in its
header). It copies web/site.css's numbers, since the app reads nothing under
web/; this fails when one side changes and the other does not.
"""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GD = (ROOT / "src/ui/app_header.gd").read_text()
CSS = (ROOT / "web/site.css").read_text()


def _const(name: str) -> float:
    found = re.search(rf"^const {name} := ([0-9.]+)", GD, re.M)
    assert found, f"app_header.gd has no const {name}"
    return float(found.group(1))


def _css_px(token: str) -> float:
    found = re.search(rf"{re.escape(token)}:\s*([0-9.]+)px", CSS)
    assert found, f"site.css has no {token}"
    return float(found.group(1))


def _css_colour(token: str) -> tuple[float, float, float]:
    found = re.search(rf"{re.escape(token)}:\s*#([0-9a-fA-F]{{6}})", CSS)
    assert found, f"site.css has no {token}"
    hex_ = found.group(1)
    return tuple(int(hex_[n:n + 2], 16) / 255.0 for n in (0, 2, 4))  # type: ignore[return-value]


def test_height_is_the_sites_header() -> None:
    assert _const("TALL") + _const("LINE") == _css_px("--head-h")
    assert re.search(r"\.bar \{[^}]*min-height: 60px", CSS)
    assert _const("TALL") == 60.0


def test_controls_and_mark_are_the_sites() -> None:
    assert _const("TARGET") == _css_px("--control-h")
    chip = re.search(r"\.chip \{[^}]*width: ([0-9]+)px", CSS)
    assert chip and _const("MARK") == float(chip.group(1))


def test_ground_is_the_bars_panel_of_the_moment() -> None:
    """The header stands on the frame's bars' ground, light or dark as every
    zone is (studio3; themefaces drew it from one place): the theme's panel,
    which is the site's --panel, and the line role along its foot. It was the
    site's --bg as a constant the desk's bar and the phone's each painted over."""
    ground = GD[GD.index("static func ground("):]
    ground = ground[:ground.index("\n\n\n")]
    assert 'face.bg_color = BwTokens.colour("panel", BwTheme.dark)' in ground, ground
    assert 'face.border_color = BwTokens.colour("line", BwTheme.dark)' in ground, ground
    assert not re.search(r"^const GROUND", GD, re.M)
    tokens = (ROOT / "ui/theme/bw_tokens.gd").read_text()
    dark_panel = re.search(r'const DARK[^}]*"panel": "#([0-9a-f]{6})"', tokens, re.S)
    assert dark_panel
    hex_ = dark_panel.group(1)
    panel = tuple(int(hex_[n:n + 2], 16) / 255.0 for n in (0, 2, 4))
    site = _css_colour("--panel")
    assert all(abs(a - b) < 0.003 for a, b in zip(panel, site)), (panel, site)


def test_every_mode_keeps_it() -> None:
    """The viewer no longer hides the menu bar, and the full-window modes sit under it."""
    main = (ROOT / "src/main.gd").read_text()
    hidden = re.search(r"for hidden: Control in \[(.*?)\]:", main, re.S)
    assert hidden and "_bar," not in hidden.group(1).replace("_bar_", "")
    assert "_under_header(_build_mode)" in main
    assert "_under_header(editor)" in main
    assert "_bar.set_plain(true)" in main
