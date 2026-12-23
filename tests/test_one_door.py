"""The studio has one name on the site, in every language (onecta, 2026-12-06).

uxplan13 found three names for one door: "Open the app" in the header,
"Start building, free" on the home and "Open in the studio" on a card, with
"Open in Brickworks" and "Open Brickworks" on other pages. A visitor had to
guess which one mattered. The way in is "Open the studio" (and "Open in the
studio" for a model), on every page the site serves and in the words the
German, French and Spanish copies are made from (web/_lang/<code>.json).
tools/web/primary_flow.mjs reads the same in the browser, with the one
yellow button a screen.
"""

from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WEB = ROOT / "web"

# The other names the door had, as a visitor would read them.
RETIRED = re.compile(r"\b(Open the app|Start building|Open in Brickworks|Open Brickworks)\b")
DOOR = {"de": "Studio öffnen", "fr": "Ouvrir le studio", "es": "Abrir el estudio"}


def visible_text(html: str) -> str:
    """What a page shows: no comments, styles or scripts."""
    html = re.sub(r"<!--.*?-->", "", html, flags=re.S)
    html = re.sub(r"<(style|script)\b.*?</\1>", "", html, flags=re.S | re.I)
    return html


def test_no_page_names_the_studio_another_way() -> None:
    found = []
    for page in sorted(WEB.glob("*.html")):
        for line in visible_text(page.read_text(encoding="utf-8")).splitlines():
            if RETIRED.search(line):
                found.append(f"{page.name}: {line.strip()[:120]}")
    assert not found, found


def test_no_script_says_another_name() -> None:
    # Words a script puts on a page go through say() or sit in its markup.
    said = re.compile(r"""say\(\s*["']([^"']+)["']|>([^<>{}`$]+)<""")
    found = []
    for script in sorted([*WEB.glob("*.js"), *(ROOT / "api").glob("*.js")]):
        text = script.read_text(encoding="utf-8")
        code = "\n".join(line for line in text.splitlines() if not line.lstrip().startswith(("//", "*", "/*")))
        for match in said.finditer(code):
            words = match.group(1) or match.group(2) or ""
            if RETIRED.search(words):
                found.append(f"{script.relative_to(ROOT)}: {words.strip()[:120]}")
    assert not found, found


# uxaudit6 (item 10): two more acts had three names each. Turning a model in
# 3D on its page is "View in 3D" ("See it in 3D" on a question asked in
# Talk), and opening a model in the studio is "Open in the studio" ("Open it
# in the viewer", "Open in the app" on the 3D view, "Open it in Brickworks").
RETIRED_ACTS = re.compile(r"\b(See it in 3D|See step \{step\} in 3D|Open it in the viewer|Open step \{step\} in the viewer"
                          r"|in the viewer|Open in the app|Open it in Brickworks)\b")


def test_one_name_for_view_in_3d_and_open_in_the_studio() -> None:
    said = re.compile(r"""say\(\s*["']([^"']+)["']""")
    found = []
    for page in sorted(WEB.glob("*.html")):
        for line in visible_text(page.read_text(encoding="utf-8")).splitlines():
            if RETIRED_ACTS.search(re.sub(r"<[^>]+>", " ", line)):
                found.append(f"{page.name}: {line.strip()[:120]}")
    for script in sorted([*WEB.glob("*.js"), *(ROOT / "api").glob("*.js"), *(ROOT / "tools/viewer").glob("*.js")]):
        for match in said.finditer(script.read_text(encoding="utf-8")):
            if RETIRED_ACTS.search(match.group(1)):
                found.append(f"{script.relative_to(ROOT)}: {match.group(1)[:120]}")
    for code in DOOR:
        table = json.loads((WEB / "_lang" / f"{code}.json").read_text(encoding="utf-8"))
        found += [f"{code}: {key}" for part in ("pages", "scripts") for key in table.get(part, {}) if RETIRED_ACTS.search(key)]
    assert not found, found


def test_the_header_door_is_open_the_studio() -> None:
    shell = (WEB / "_shell.html").read_text(encoding="utf-8")
    nav = re.search(r'<nav class="nav" aria-label="Main">(.*?)</nav>', shell, re.S)
    assert nav is not None
    assert '<a class="cta" href="/app" data-press="top_studio">Open the studio</a>' in nav.group(1), nav.group(1)


def test_each_language_has_the_one_name_and_none_of_the_others() -> None:
    for code, door in DOOR.items():
        table = json.loads((WEB / "_lang" / f"{code}.json").read_text(encoding="utf-8"))
        for part in ("pages", "scripts"):
            words = table.get(part, {})
            assert words.get("Open the studio") == door, (code, part, words.get("Open the studio"))
            stale = [key for key in words if RETIRED.fullmatch(re.sub(r"\s*<span.*$", "", key).strip(" ,") or "")
                     or re.sub(r"\s*<span.*$", "", key) in ("Start building, free",)]
            assert not stale, (code, part, stale)
