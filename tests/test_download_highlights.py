"""The download page's "New in <version>" has the latest release's own lines.

docs/RELEASING.md step 6 says to write a release's few lines in
web/download.html's <ul data-highlights="X.Y.Z">. Without them the page shows
the first sentences of the release's summary instead, and 0.20.1 and 0.20.2
went out without them: the live /download showed 0.20.2's 70-word summary,
183 words for a Linux visitor where the page holds itself to 150 before
anything is opened (tools/web/download_check.mjs; polishC, 2026-12-17). So
the release that web/releases.json names as latest has its lines, at most
four and each short, and each line has its words in German, French and
Spanish (web/_lang, tools/site_lang.py).

The release's notes (its changelog section's opening paragraph) are what an
installed copy's bell shows under "Brickworks X is ready", cut after
UpdateNotice.NOTES_IN_LIST letters, about three lines. 0.20.6's first notes
opened on a sentence of 200: a 0.20.5 person read half of it, ending "can no
longer…", and none of the second (deskwalk026 F3). So the latest release's
first sentence fits whole in that cut."""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WEB = ROOT / "web"
sys.path.insert(0, str(ROOT / "tools"))

import release  # noqa: E402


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


def notes_in_list() -> int:
    """How many letters of the notes the bell shows (src/ui/update_notice.gd)."""
    source = (ROOT / "src" / "ui" / "update_notice.gd").read_text(encoding="utf-8")
    found = re.search(r"^const NOTES_IN_LIST := (\d+)$", source, re.M)
    assert found, "src/ui/update_notice.gd has no NOTES_IN_LIST: the bell's cut of the notes moved"
    return int(found.group(1))


def first_sentence(paragraph: str) -> str:
    """The paragraph's words up to its first full stop, ! or ? that ends a
    sentence: the next sentence's capital follows it, or nothing does ("an
    ampersand, commas, ! and brackets" goes on)."""
    words = " ".join(paragraph.split())
    found = re.match(r"(.+?[.!?])(?=\s+[A-Z“\"']|$)", words)
    return found.group(1) if found else words


def fits_the_bell(paragraph: str) -> bool:
    return len(first_sentence(paragraph)) <= notes_in_list()


def test_the_latest_notes_open_on_a_sentence_the_bell_shows_whole():
    version = latest()
    notes = release.opening(version)
    assert notes, f"CHANGELOG.md's {version} section opens on no paragraph: its update notes would say nothing"
    sentence = first_sentence(notes)
    assert fits_the_bell(notes), (
        f"{version}'s notes open on a sentence of {len(sentence)} letters; the bell shows "
        f"{notes_in_list()} (UpdateNotice.NOTES_IN_LIST), so a person reads it cut: {sentence}")


def test_the_bound_tells_the_notes_apart():
    # 0.20.6's first notes, as a 0.20.5 bell cut them, and the lead's words
    # for it after deskwalk026.
    cut = ("Signed in, each of your models now keeps a record of its own in your account, so a save in "
           "one window or on another computer can no longer turn into a copy of it or bring back a model "
           "you deleted. A model's name may now have an apostrophe.")
    kept = ("Signed in, each model now syncs on its own, so a save on another computer no longer makes a "
            "copy of it. An open tab follows its model when it is renamed or deleted, here or on another "
            "computer, and a name may have an apostrophe, an ampersand, commas, ! and brackets, as in "
            "Wizard's Tower.")
    assert first_sentence(kept).endswith("makes a copy of it.")
    assert not fits_the_bell(cut)
    assert fits_the_bell(kept)
