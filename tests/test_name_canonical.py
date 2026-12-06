"""data/name_canonical.txt is Unicode's canonical form, as NameKey reads it.

NameKey (src/parts/name_key.gd) gives two model names one key when they are
one file's name on some disk: "Café" with "é" and with "e" + U+0301 are one
file on macOS, and were two models in File › Open that read the same, or on
macOS one written over the other (renamerev2 F2). Godot has no Unicode
normalisation, so NameKey decomposes by this table, written from Python's
unicodedata by tools/name_canonical.py. Here the table is read as NameKey reads
it, and every code point decomposed and put in order its way must come out as
unicodedata's NFD: a table cut short or out of date gives two keys to one name.
"""

from __future__ import annotations

import importlib.util
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TABLE = ROOT / "data" / "name_canonical.txt"


def _tool():
    spec = importlib.util.spec_from_file_location("name_canonical", ROOT / "tools" / "name_canonical.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def _read() -> tuple[dict[int, list[int]], dict[int, int]]:
    parts: dict[int, list[int]] = {}
    classes: dict[int, int] = {}
    for line in TABLE.read_text(encoding="utf-8").split("\n"):
        words = line.split()
        if len(words) >= 3 and words[0] == "d":
            parts[int(words[1], 16)] = [int(word, 16) for word in words[2:]]
        elif len(words) == 4 and words[0] == "c":
            for code in range(int(words[1], 16), int(words[2], 16) + 1):
                classes[code] = int(words[3])
    return parts, classes


def _canonical(text: str, parts: dict[int, list[int]], classes: dict[int, int]) -> str:
    """NameKey.canonical, line for line."""
    codes: list[int] = []
    for character in text:
        code = ord(character)
        if 0xAC00 <= code <= 0xD7A3:
            index = code - 0xAC00
            codes.append(0x1100 + index // 588)
            codes.append(0x1161 + (index % 588) // 28)
            if index % 28:
                codes.append(0x11A7 + index % 28)
        else:
            codes.extend(parts.get(code, [code]))
    at = 0
    while at < len(codes):
        if codes[at] not in classes:
            at += 1
            continue
        end = at
        while end < len(codes) and codes[end] in classes:
            end += 1
        codes[at:end] = sorted(codes[at:end], key=lambda code: classes[code])
        at = end
    return "".join(chr(code) for code in codes)


def test_table_is_current() -> None:
    assert TABLE.read_text(encoding="utf-8") == _tool().table(), \
        "data/name_canonical.txt is stale: run python3 tools/name_canonical.py"


def test_every_code_point_decomposes_as_nfd() -> None:
    parts, classes = _read()
    wrong = []
    for code in range(0x110000):
        if 0xD800 <= code <= 0xDFFF:
            continue
        character = chr(code)
        if _canonical(character, parts, classes) != unicodedata.normalize("NFD", character):
            wrong.append("U+%04X" % code)
    assert not wrong, "decomposed otherwise than NFD: " + " ".join(wrong[:40])


def test_marks_put_in_canonical_order() -> None:
    parts, classes = _read()
    for text in ["ạ́", "ạ́", "ṩ", "ṩ", "Ǻ", "Ǻ",
                 "q̣̇́", "が", "가", "Ω", "Ω"]:
        assert _canonical(text, parts, classes) == unicodedata.normalize("NFD", text), text


def test_one_key_for_one_name_two_for_two() -> None:
    parts, classes = _read()

    def key(text: str) -> str:
        return _canonical(_canonical(text, parts, classes).upper().lower(), parts, classes)

    assert key("RR Café") == key("RR Café") == key("rr CAFÉ")
    assert key("가") == key("가")
    assert key("がっこう") != key("かっこう")
    assert key("हिंदी") != key("हिदी")
    assert key("Café") != key("Cafe")
