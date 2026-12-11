"""One destination, one name, on every page the site serves from web/.

sitewalk #5 (2026-12-10): the owner renamed the gallery's way to share a file
made in another program "Upload a model file" (rel-m431: "Share a file from
another program" was "the most confusing" button), yet the gallery's head,
copied into Sets, Minifigures, Lists and Builds, still sent /share-model under
"Share yours" ("Teile deins", "Comparte el tuyo"): two names for one place, on
pages where a LEGO® set fan read it as something else again. Each place a
person can be sent to by a button has one name, said the same on every page.

ONE_NAME holds each such place and its name. Every link to it in web/*.html
says that name as its words, and in each language's copies (web/<code>/,
tools/site_lang.py) the language's words for it; a link's aria-label, where
it has one, holds its words too (a screen reader names it as it is shown).
RETIRED are names a place had, which no page may say again. A new action's
place goes in ONE_NAME when it gets its name.
"""

from __future__ import annotations

import html
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WEB = ROOT / "web"
LANGS = ("de", "fr", "es")

# Each place and its one name (English; each copy says it in its language).
ONE_NAME = {
    "/share-model": "Upload a model file",
}
# Names a place had, in English and as the copies said them, gone from every page.
RETIRED = {
    "/share-model": ["Share yours", "Teile deins", "Partagez le vôtre", "Comparte el tuyo",
                     "Share a file from another program"],
}


def links(page: str) -> list[tuple[str, str, str | None]]:
    """Each <a> of [page] outside comments: its href, its words as shown
    (tags out, spaces made one) and its aria-label (None where it has none)."""
    page = re.sub(r"<!--.*?-->", "", page, flags=re.S)
    out = []
    for found in re.finditer(r"<a\b([^>]*)>(.*?)</a>", page, flags=re.S):
        attrs, inner = found.groups()
        href = re.search(r'\bhref="([^"]*)"', attrs)
        if not href:
            continue
        label = re.search(r'\baria-label="([^"]*)"', attrs)
        words = html.unescape(re.sub(r"\s+", " ", re.sub(r"<[^>]+>", "", inner))).strip()
        out.append((html.unescape(href.group(1)), words, html.unescape(label.group(1)) if label else None))
    return out


def place(href: str, code: str = "") -> str | None:
    """The place of ONE_NAME [href] goes to (its language's prefix, its
    question and its fragment aside), or None."""
    path = re.split(r"[?#]", href, maxsplit=1)[0]
    if code and path.startswith(f"/{code}/"):
        path = path[len(code) + 1:]
    return path if path in ONE_NAME else None


def pages(code: str = "") -> list[Path]:
    return sorted((WEB / code).glob("*.html") if code else WEB.glob("*.html"))


def test_each_place_has_one_name_on_every_english_page() -> None:
    wrong, seen = [], {where: 0 for where in ONE_NAME}
    for path in pages():
        for href, words, label in links(path.read_text(encoding="utf-8")):
            where = place(href)
            if where is None:
                continue
            seen[where] += 1
            if words != ONE_NAME[where] or (label is not None and words.lower() not in label.lower()):
                wrong.append(f"{path.name}: {href} says {words!r}" + (f" (aria-label {label!r})" if label is not None else ""))
    assert not wrong, f"one place, one name ({ONE_NAME}):\n" + "\n".join(wrong)
    # Each place is linked somewhere, or its entry is stale.
    assert all(seen.values()), f"no page links {[where for where, n in seen.items() if not n]}"


def test_each_copy_says_the_name_in_its_language() -> None:
    wrong = []
    for code in LANGS:
        words_of = json.loads((WEB / "_lang" / f"{code}.json").read_text(encoding="utf-8"))["pages"]
        for path in pages(code):
            for href, words, label in links(path.read_text(encoding="utf-8")):
                where = place(href, code)
                if where is None:
                    continue
                said = words_of.get(ONE_NAME[where])
                if words != said or (label is not None and words.lower() not in label.lower()):
                    wrong.append(f"{code}/{path.name}: {href} says {words!r}, not {said!r}")
    assert not wrong, "\n".join(wrong)


def test_no_page_says_a_retired_name() -> None:
    said = []
    for code in ("", *LANGS):
        for path in pages(code):
            text = re.sub(r"<!--.*?-->", "", path.read_text(encoding="utf-8"), flags=re.S)
            for name in (one for names in RETIRED.values() for one in names):
                # As a run of words, or as an attribute's whole value.
                if re.search(rf">\s*{re.escape(html.escape(name, quote=False))}\s*<|=\"{re.escape(name)}\"", text):
                    said.append(f"{code or 'en'}/{path.name}: {name!r}")
    assert not said, "a retired name is back:\n" + "\n".join(said)


def test_the_lint_sees_a_second_name() -> None:
    # What the lint reads, held to a page that breaks the rule, so it can
    # never pass by reading nothing.
    page = ('<a class="cta" href="/share-model">Upload a model file</a>'
            '<a class="cta ghost" href="/share-model?from=gallery" aria-label="Share yours"><span>Share yours</span></a>')
    found = [(place(href), words, label) for href, words, label in links(page)]
    assert found == [("/share-model", "Upload a model file", None), ("/share-model", "Share yours", "Share yours")]
    assert place("/de/share-model", "de") == "/share-model" and place("/gallery") is None
