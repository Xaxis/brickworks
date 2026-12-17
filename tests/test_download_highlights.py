"""The download page's "New in <version>" has the latest release's own lines.

docs/RELEASING.md step 6 says to write a release's few lines in
web/download.html's <ul data-highlights="X.Y.Z">. Without them the page shows
the first sentences of the release's summary instead, and 0.20.1 and 0.20.2
went out without them: the live /download showed 0.20.2's 70-word summary,
183 words for a Linux visitor where the page holds itself to 150 before
anything is opened (tools/web/download_check.mjs; polishC, 2026-12-17). So
the release that web/releases.json names as latest has its lines, at most
four and each short, and each line has its words in German, French and
Spanish (web/_lang, tools/site_lang.py)."""

from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WEB = ROOT / "web"


def lines_for(version: str) -> list[str]:
    page = (WEB / "download.html").read_text(encoding="utf-8")
    found = re.search(r'<ul data-highlights="%s"[^>]*>(.*?)</ul>' % re.escape(version), page, re.S)
    if not found:
        return []
    return [re.sub(r"\s+", " ", li).strip() for li in re.findall(r"<li>(.*?)</li>", found.group(1), re.S)]


def latest() -> str:
    return json.loads((WEB / "releases.json").read_text(encoding="utf-8"))["latest"]


def test_the_latest_release_has_its_lines():
    version = latest()
    lines = lines_for(version)
    assert 1 <= len(lines) <= 4, (
        f'web/download.html has no <ul data-highlights="{version}"> with one to four lines: write them as '
        "docs/RELEASING.md step 6 says, or the page shows the release's whole summary")
    for line in lines:
        assert len(line.split()) <= 16, f"a line of {version}'s is {len(line.split())} words: {line}"


def test_each_line_in_every_language():
    for code in ("de", "fr", "es"):
        words = json.loads((WEB / "_lang" / f"{code}.json").read_text(encoding="utf-8"))["pages"]
        for line in lines_for(latest()):
            assert words.get(line), f"web/_lang/{code}.json has no words for {line!r}"


def test_a_version_with_none_has_none():
    assert lines_for("0.0.0") == []
