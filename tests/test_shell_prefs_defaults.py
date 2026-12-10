"""Every setting the app reads has a first-visit value.

ShellPrefs.value(name) answers DEFAULTS[name] until the person changes it, and
null for a name DEFAULTS lacks. rel-m432 read "hide_unsold_colours" with no
default, so bool(null) stopped ColourPicker._part_colours for everyone who had
never opened Settings > Shops: a part's own colours went missing from the
picker. This holds every name read through ShellPrefs.value in the app's
scripts (not the probes) to a DEFAULTS entry.
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PREFS = ROOT / "src" / "ui" / "shell_prefs.gd"
READ = re.compile(r'ShellPrefs\.value\("([a-z0-9_]+)"\)')
ENTRY = re.compile(r'^\s*"([a-z0-9_]+)"\s*:', re.M)


def _defaults() -> set[str]:
    text = PREFS.read_text(encoding="utf-8")
    block = re.search(r"const DEFAULTS: Dictionary = \{(.*?)\n\}", text, re.S)
    assert block, "shell_prefs.gd has no DEFAULTS dictionary"
    return set(ENTRY.findall(block.group(1)))


def _read_names() -> dict[str, list[str]]:
    found: dict[str, list[str]] = {}
    for path in sorted((ROOT / "src").rglob("*.gd")):
        if "dev" in path.relative_to(ROOT / "src").parts[:1]:
            continue
        for name in READ.findall(path.read_text(encoding="utf-8")):
            found.setdefault(name, []).append(str(path.relative_to(ROOT)))
    return found


def test_the_app_reads_settings():
    names = _read_names()
    assert "hide_unsold_colours" in names
    assert len(names) > 20


def test_every_setting_read_has_a_default():
    defaults = _defaults()
    missing = {name: files for name, files in _read_names().items() if name not in defaults}
    assert not missing, f"read with no entry in ShellPrefs.DEFAULTS: {missing}"


def test_hide_unsold_colours_starts_off():
    text = PREFS.read_text(encoding="utf-8")
    assert re.search(r'^\s*"hide_unsold_colours"\s*:\s*false,', text, re.M)
