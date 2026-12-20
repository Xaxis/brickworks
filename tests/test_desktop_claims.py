"""What every page says of the desktop app follows web/releases.json's
"offered", the one list the download page reads (tools/offered.py).

The owner, 2026-12-13: Linux now, macOS and Windows once signed. The one
commit of web/releases.json that publish writes moves every page: the site
built for each state says the desktop app is coming soon for no system the
list offers, and says it is out for none it does not. A page with words for
some states and none for the list's stops the build."""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

import pytest  # noqa: F401  parametrize

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import offered  # noqa: E402

WEB = ROOT / "web"
DOCS = ROOT / "docs-site"
SYSTEMS = {"linux": r"\blinux\b", "macos": r"\bmac(?:os)?\b", "windows": r"\bwindows\b"}
STATES = {"none": [], "linux": ["linux"]}
# Words a person reads as "not out yet".
SOON = re.compile(r"\b(coming soon|not out yet|soon|until it is out|once the desktop app is out|on its way|when it comes)\b",
                  re.I)
# And as "out, get it"; a part of a clause that says when it comes is not.
OUT = re.compile(r"\b(out for|download for|available for|is out)\b|\b(linux|macos|windows) now\b", re.I)
LATER = re.compile(r"\b(once|follow|until|when|coming)\b", re.I)
ABOUT = re.compile(r"\bdesktop\b|\bdownload\b", re.I)


def english_pages() -> list[Path]:
    return sorted(p for p in WEB.glob("*.html") if not p.name.startswith("_"))


def said_html(page: str) -> str:
    """What a person reads: no comments, scripts or styles; a page's meta
    words, its title and text, and what it tells a search engine (ld+json);
    a | where a tag was, so a pill or a cell is its own clause. download.js
    picks the lede and the update note from the same list when the page
    loads (tools/web/download_check.mjs holds them)."""
    page = re.sub(r"<!--.*?-->", " ", page, flags=re.S)
    page = re.sub(r'<script type="application/ld\+json">(.*?)</script>', r" | \1 | ", page, flags=re.S)
    page = re.sub(r"<(script|style)\b.*?</\1>", " ", page, flags=re.S | re.I)
    page = re.sub(r'<p\b[^>]*\bdata-(?:pitch|fed)="[^"]*"[^>]*>.*?</p>', " ", page, flags=re.S)
    meta = " | ".join(re.findall(r'<meta\b[^>]*\bcontent="([^"]*)"', page))
    return meta + " | " + re.sub(r"<[^>]+>", " | ", page)


def said_script(text: str) -> str:
    """A script's strings: what it may put on a page."""
    text = re.sub(r"/\*.*?\*/", " ", text, flags=re.S)
    text = re.sub(r"(?m)^\s*(?://|#).*$", " ", text)
    return " | ".join(m.group(2) for m in re.finditer(r"([\"'`])((?:\\.|(?!\1).)*)\1", text))


def clauses(text: str) -> list[str]:
    return [c.strip() for c in re.split(r"[.;:!?|()\[\]\n*]", text) if c.strip()]


def systems_of(clause: str) -> set[str]:
    return {name for name, pattern in SYSTEMS.items() if re.search(pattern, clause, re.I)}


def wrong(text: str, now: list[str]) -> list[str]:
    """Each clause that says the desktop app is coming soon for a system
    offered, or out for one that is not. A clause about the desktop app that
    names no system speaks of all three."""
    found = []
    for clause in clauses(text):
        named = systems_of(clause)
        if not named and not ABOUT.search(clause):
            continue
        about = named or set(SYSTEMS)
        if SOON.search(clause) and about & set(now):
            found.append("coming soon for %s: %r" % (", ".join(sorted(about & set(now))), clause))
        for part in clause.split(", "):
            if not OUT.search(part) or LATER.search(part):
                continue
            out = systems_of(part) or (set(SYSTEMS) if re.search(r"\bdesktop app\b", part, re.I) else set())
            if out - set(now):
                found.append("out for %s: %r" % (", ".join(sorted(out - set(now))), clause))
    return found


def built(state: str) -> dict[str, str]:
    """Every English page and doc as the site is built for [state]."""
    pages = {p.name: said_html(offered.html_for(p.read_text(encoding="utf-8"), state, p.name)) for p in english_pages()}
    for path in sorted(DOCS.glob("*.md")):
        pages["docs-site/" + path.name] = offered.markdown_for(path.read_text(encoding="utf-8"), state, path.name)
    for path in sorted(WEB.glob("*.js")):
        if path.name != "download.js":
            pages[path.name] = said_script(path.read_text(encoding="utf-8"))
    return pages


@pytest.mark.parametrize("state", sorted(STATES))
def test_no_page_says_otherwise_than_the_list(state: str) -> None:
    problems = [f"{name}: {claim}" for name, text in built(state).items() for claim in wrong(text, STATES[state])]
    assert problems == [], "\n".join(problems)


def test_the_site_is_built_for_what_releases_json_offers() -> None:
    now = offered.state()
    assert now in STATES, f"web/releases.json offers {now}: give the pages words for it (tools/offered.py)"
    problems = [f"{name}: {claim}" for name, text in built(now).items() for claim in wrong(text, offered.offered())]
    assert problems == [], "\n".join(problems)


def test_the_troubleshooting_page_is_true_once_every_system_is_out() -> None:
    # Its "The download says Coming soon" question has words for the day
    # macOS and Windows publish too (dlpage, 12-19): the docs build, and say
    # nothing coming soon, with no edit then.
    page = (DOCS / "troubleshooting.md").read_text(encoding="utf-8")
    every = ["linux", "macos", "windows"]
    said = offered.markdown_for(page, offered.state(every), "troubleshooting.md")
    assert "{{desktop" not in said and wrong(said, every) == [], wrong(said, every)
    assert "The download offers the studio, not the desktop app" in said


def test_the_check_catches_both_wrongs() -> None:
    # It would still pass with every page silent; so: each wrong it is for.
    assert wrong("A desktop app for Windows, macOS and Linux is coming soon.", ["linux"])
    assert wrong("The desktop app, coming soon, names every control.", ["linux"])
    assert wrong("Linux now", [])
    assert wrong("The desktop app is out for Linux, and macOS and Windows follow once signed.", [])
    assert not wrong("Linux now | macOS and Windows soon", ["linux"])
    assert not wrong("Pro is coming soon, and nothing takes money yet.", ["linux"])
    assert not wrong("A desktop app for Windows, macOS and Linux is coming soon.", [])


def stops(build) -> bool:
    try:
        build()
    except offered.Missing:
        return True
    return False


def test_a_page_with_no_words_for_the_state_stops_the_build() -> None:
    page = '<p><span data-desktop="none">Soon.</span><span data-desktop="linux" hidden>Out for Linux.</span></p>'
    assert offered.html_for(page, "linux") == "<p><span>Out for Linux.</span></p>"
    assert offered.html_for(page, "none") == "<p><span>Soon.</span></p>"
    assert stops(lambda: offered.html_for(page, "linux,macos,windows"))
    doc = "Runs {{desktop none: soon ;; linux: on Linux}} today."
    assert offered.markdown_for(doc, "linux") == "Runs on Linux today."
    assert stops(lambda: offered.markdown_for(doc, "linux,macos"))
    nested = '<p><span data-desktop="linux"><b>A</b> <span class="pill">B</span></span><span data-desktop="none">C</span>.</p>'
    assert offered.html_for(nested, "linux") == '<p><span><b>A</b> <span class="pill">B</span></span>.</p>'


def test_each_language_keeps_every_state_its_english_page_has() -> None:
    # A copy that lost a state's words would say one thing for every state.
    for english in english_pages():
        keys = sorted(re.findall(r'data-desktop="([^"]+)"', english.read_text(encoding="utf-8")))
        for code in ("de", "fr", "es"):
            copy = WEB / code / english.name
            if copy.exists():
                assert sorted(re.findall(r'data-desktop="([^"]+)"', copy.read_text(encoding="utf-8"))) == keys, copy


def test_the_built_site_keeps_one_states_words(tmp_path: Path) -> None:
    # tools/site.py itself, for the list as it is: no page keeps a variant.
    out = tmp_path / "site"
    result = subprocess.run([sys.executable, str(ROOT / "tools/site.py"), str(out)], cwd=ROOT,
                            capture_output=True, text=True, timeout=600)
    assert result.returncode == 0, result.stderr[-2000:]
    for page in list(out.glob("*.html")) + list(out.glob("[a-z][a-z]/*.html")):
        assert "data-desktop=" not in page.read_text(encoding="utf-8"), page
    assert "{{desktop" not in "".join(p.read_text(encoding="utf-8") for p in (out / "docs").rglob("*.html"))
    # And what the build writes itself (the changelogs' "on the web now"
    # line, the docs) says no more than the list does.
    built_pages = sorted(out.glob("*.html")) + sorted((out / "docs").rglob("*.html"))
    problems = [f"{p.relative_to(out)}: {claim}" for p in built_pages
                for claim in wrong(said_html(now_said(p)), offered.offered())]
    assert problems == [], "\n".join(problems)


def now_said(page: Path) -> str:
    """A page as it speaks for today: a changelog's released versions are
    the record of what was true then (0.20.0's notes say the desktop app
    was coming soon, as it was until 0.20.0 went out), never rewritten, so
    only the build's own words on it are held to the list: the site's
    "on the web now" (article #web) and the docs' heading and lede."""
    text = page.read_text(encoding="utf-8")
    if page.name != "changelog.html":
        return text
    text = re.sub(r'<article class="release" id="v\d[^"]*".*?</article>', " ", text, flags=re.S)
    return re.sub(r'<h2 id="v\d[\d-]*">.*?(?=<h2|</article>)', " ", text, flags=re.S)


def test_a_changelog_keeps_its_history_and_is_held_for_today() -> None:
    page = ('<article class="release" id="web"><p>The desktop app is coming soon</p></article>'
            '<article class="release" id="v0.20.0"><p>The desktop app is coming soon</p></article>')
    import tempfile
    with tempfile.TemporaryDirectory() as folder:
        written = Path(folder) / "changelog.html"
        written.write_text(page, encoding="utf-8")
        said = now_said(written)
    assert said.count("coming soon") == 1 and 'id="web"' in said
    docs = '<article class="docs-article"><h1>Changelog</h1><p>Lede</p><h2 id="v0-20-0">0.20.0</h2><p>Was coming soon</p></article>'
    with tempfile.TemporaryDirectory() as folder:
        written = Path(folder) / "changelog.html"
        written.write_text(docs, encoding="utf-8")
        said = now_said(written)
    assert "Was coming soon" not in said and "Lede" in said
