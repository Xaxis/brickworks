"""Choices shown side by side read as different words in every language (uxaudit9 #3).

The Wall tool's looks are Brick, Timber frame and Stone; in German the panel read "Stein | Fachwerk | Stein"
(locale/de.po gives both Brick and Stone as "Stein"), two buttons a German builder could not tell apart.
Each set of words a control offers together is written in the code as one constant (a Dictionary or Array
whose name ends in WORDS: house_kit.gd's LOOK_WORDS, ROOF_WORDS, RISE_WORDS, theme_choice.gd's WORDS...);
two of its English words that differ must differ in each language's .po too. Word lists that are not one
choice (words a search reads, a sentence's pieces) are named in NOT_CHOICES.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_locale import LANGUAGES, entries  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
HEAD = re.compile(r"^const\s+(\w*WORDS)\s*(?::\s*[\w\[\]]+\s*)?:?=\s*([\[{])", re.M)
# Word lists that are no choice a person picks from: what a search or a name reads.
NOT_CHOICES = {"READ_WORDS", "UNSEEN_WORDS"}


def word_sets() -> list[tuple[str, list[str]]]:
    """[file:NAME, its English words] for each constant set of words in src/."""
    out: list[tuple[str, list[str]]] = []
    for path in sorted((ROOT / "src").rglob("*.gd")):
        if "/dev/" in str(path):
            continue
        text = path.read_text(encoding="utf-8")
        for found in HEAD.finditer(text):
            name, opener = found.group(1), found.group(2)
            if name in NOT_CHOICES:
                continue
            closer = "]" if opener == "[" else "}"
            depth, at = 0, found.end() - 1
            for at in range(found.end() - 1, len(text)):
                depth += text[at] == opener
                depth -= text[at] == closer
                if depth == 0:
                    break
            body = text[found.end() - 1:at + 1]
            if opener == "{":
                words = re.findall(r'"[^"\n]*"\s*:\s*"([^"\n]*)"', body)
            else:
                words = re.findall(r'"([^"\n]*)"', body)
            words = [w for w in words if w and "%" not in w]
            if len(set(words)) >= 2:
                out.append((f"{path.relative_to(ROOT)}:{name}", words))
    return out


def test_the_wall_tools_looks_are_found():
    names = [name for name, _ in word_sets()]
    assert any(name.endswith("house_kit.gd:LOOK_WORDS") for name in names), names


def test_each_set_of_choices_reads_as_different_words_in_each_language():
    clashes: list[str] = []
    for code in LANGUAGES:
        said = dict(entries(code))
        for name, words in word_sets():
            seen: dict[str, str] = {}
            for english in dict.fromkeys(words):
                local = said.get(english, "")
                if not local:
                    continue
                if local.casefold() in seen:
                    clashes.append(f'{code} {name}: "{seen[local.casefold()]}" and "{english}" are both "{local}"')
                else:
                    seen[local.casefold()] = english
    assert not clashes, "\n".join(clashes)
