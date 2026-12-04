"""The interface's languages, locale/<code>.po (src/ui/language.gd).

Each language is read by the app as Godot reads a .po: an entry's msgid is the
English the app draws, its msgstr how it reads in that language, and an msgid
with %s or %d in it a pattern whose places the msgstr fills in turn ("%2$s"
naming one). So every msgstr says something, keeps its msgid's places, no
language lacks an entry another has, and LEGO® is written in each as the Fair
Play policy asks of the English (docs/TRADEMARKS.md): an adjective that keeps
its ®, and no ® in the company's own name, which each language words its own
way (die LEGO Gruppe, le Groupe LEGO, el Grupo LEGO).

What the running app draws through them, and that nothing it shows is left
out, is languages_probe's.
"""
from __future__ import annotations

import re
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
LANGUAGES = ["de", "fr", "es"]
PLACES = re.compile(r"%(?:(\d+)\$)?[sd]")
# The company's name in each, which carries no ®.
GROUP = {"de": "LEGO Gruppe", "fr": "Groupe LEGO", "es": "Grupo LEGO"}


def entries(code: str) -> list[tuple[str, str]]:
    """[msgid, msgstr] for each entry of locale/<code>.po, the header left out.

    An entry with a context (msgctxt, a word's second sense: "White" as a
    render's backdrop) has it before its msgid, as gettext keys it:
    "backdrop\x04White". An entry with a form for each count (msgid_plural,
    msgstr[n]) is two: its English for one with its first form, its English
    for any other count with its second.
    """
    out: list[tuple[str, str]] = []
    field = ""
    got: dict[str, str] = {}

    def unquote(text: str) -> str:
        return (text[1:-1].replace('\\"', '"').replace("\\n", "\n").replace("\\t", "\t")
                .replace("\\\\", "\\"))

    def done() -> None:
        if "msgid_plural" in got and got.get("msgid"):
            out.append((got["msgid"], got.get("msgstr[0]", "")))
            out.append((got["msgid_plural"], got.get("msgstr[1]", "")))
        elif "msgstr" in got and got.get("msgid"):
            context = got.get("msgctxt")
            out.append((f"{context}\x04{got['msgid']}" if context else got["msgid"], got["msgstr"]))

    for line in (ROOT / "locale" / f"{code}.po").read_text(encoding="utf-8").splitlines() + [""]:
        line = line.strip()
        if line.startswith("msgctxt "):
            done()
            got = {"msgctxt": unquote(line[8:])}
            field = "msgctxt"
        elif line.startswith("msgid "):
            if "msgstr" in got or "msgstr[0]" in got:
                done()
                got = {}
            got["msgid"] = unquote(line[6:])
            field = "msgid"
        elif line.startswith("msgid_plural "):
            got["msgid_plural"] = unquote(line[13:])
            field = "msgid_plural"
        elif re.match(r"msgstr\[\d\] ", line):
            field = line[:line.index(" ")]
            got[field] = unquote(line[len(field) + 1:])
        elif line.startswith("msgstr "):
            got["msgstr"] = unquote(line[7:])
            field = "msgstr"
        elif line.startswith('"') and field:
            got[field] += unquote(line)
        elif not line or line.startswith("#"):
            field = "" if not line else field
    done()
    return out


@pytest.mark.parametrize("code", LANGUAGES)
def test_every_entry_is_translated_once(code: str) -> None:
    found = entries(code)
    assert len(found) > 500, f"{code}: {len(found)} entries"
    empty = [english for english, said in found if not said.strip()]
    assert not empty, f"{code}: no translation for {empty[:5]}"
    ids = [english for english, _ in found]
    twice = sorted({english for english in ids if ids.count(english) > 1})
    assert not twice, f"{code}: twice: {twice[:5]}"


def test_no_language_lacks_what_another_has() -> None:
    ids = {code: {english for english, _ in entries(code)} for code in LANGUAGES}
    for code in LANGUAGES:
        for other in LANGUAGES:
            lacking = sorted(ids[other] - ids[code])
            assert not lacking, f"{code} lacks {other}'s {lacking[:5]}"


@pytest.mark.parametrize("code", LANGUAGES)
def test_a_pattern_keeps_its_places(code: str) -> None:
    for english, said in entries(code):
        wanted = PLACES.findall(english)
        given = PLACES.findall(said)
        assert len(given) == len(wanted), f"{code}: {english!r} -> {said!r}"
        named = [int(n) for n in given if n]
        assert all(1 <= n <= len(wanted) for n in named), f"{code}: {said!r}"
        # Each place taken as a number where the English takes a number.
        if not named:
            kinds = [m.group().endswith("d") for m in PLACES.finditer(english)]
            took = [m.group().endswith("d") for m in PLACES.finditer(said)]
            assert kinds == took, f"{code}: {english!r} -> {said!r}"


RULES = {"de": "nplurals=2; plural=(n != 1);", "fr": "nplurals=2; plural=(n > 1);",
         "es": "nplurals=2; plural=(n != 1);"}


@pytest.mark.parametrize("code", LANGUAGES)
def test_counts_take_the_languages_own_rule(code: str) -> None:
    """A count's form is chosen by the language's rule, as CLDR has it: French
    says one for 0 as well as 1 ("0 pièce"); German and Spanish for 1 only.
    Each counted entry has a form for each, and no entry of its own says a
    form of it again (it would be found first, for every count)."""
    text = (ROOT / "locale" / f"{code}.po").read_text(encoding="utf-8")
    assert f'"Plural-Forms: {RULES[code]}\\n"' in text, f"{code}: no Plural-Forms {RULES[code]}"
    plural = re.findall(r'^msgid "(.*)"\nmsgid_plural "(.*)"\nmsgstr\[0\] "(.*)"\nmsgstr\[1\] "(.*)"$', text, re.M)
    assert len(plural) > 100, f"{code}: {len(plural)} counted entries"
    for one, many, first, second in plural:
        assert first and second, f"{code}: {one!r} lacks a form"
        assert one != many, f"{code}: {one!r} says one and many alike"
    plain = set(re.findall(r'^msgid "(.*)"\nmsgstr ', text, re.M))
    again = sorted({one for one, *_ in plural} & plain | {many for _, many, *_ in plural} & plain)
    assert not again, f"{code}: said again outside its counted entry: {again[:5]}"


def test_no_line_counts_with_an_english_s() -> None:
    """tools/plural_check.py refuses "%d set%s"-style counts and passes the
    tree as it is."""
    import subprocess
    import sys
    done = subprocess.run([sys.executable, str(ROOT / "tools" / "plural_check.py")],
                          capture_output=True, text=True, check=False)
    assert done.returncode == 0, done.stdout[-2000:]


def test_the_plural_check_refuses_a_suffix(tmp_path: Path) -> None:
    import importlib.util
    spec = importlib.util.spec_from_file_location("plural_check", ROOT / "tools" / "plural_check.py")
    check = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(check)
    (tmp_path / "src" / "ui").mkdir(parents=True)
    (tmp_path / "src" / "ui" / "counted.gd").write_text((ROOT / "src/ui/counted.gd").read_text())
    (tmp_path / "src" / "ui" / "new_panel.gd").write_text(
        'func said(n: int) -> String:\n'
        '\treturn "%d set%s" % [n, "" if n == 1 else "s"]\n'
        'func also(n: int) -> String:\n'
        '\treturn Language.count(n, "%d set", "%d sets") % n + Counted.of(n, "widget")\n'
        'func fine(n: int) -> String:\n'
        '\treturn Counted.of(n, "set") + Counted.of(n, "widget", "widgets")\n')
    refused = check.check(tmp_path)
    assert any("new_panel.gd:2:" in line and 'English "s"' in line for line in refused), refused
    assert any("new_panel.gd:4:" in line and '"widget"' in line for line in refused), refused
    assert not any("new_panel.gd:6:" in line for line in refused), refused
    assert len(refused) == 2, refused


@pytest.mark.parametrize("code", LANGUAGES)
def test_lego_is_an_adjective_with_its_mark(code: str) -> None:
    for english, said in entries(code):
        if "LEGO®" in english:
            assert "LEGO®" in said, f"{code}: {said!r} lost the ® of {english!r}"
        if "the LEGO Group" in english:
            assert GROUP[code] in said, f"{code}: {said!r} does not name {GROUP[code]}"
        bare = said.replace(GROUP[code], "")
        assert not re.search(r"\bLEGO\b(?!®)", bare), f"{code}: LEGO without ® in {said!r}"
        assert not re.search(r"LEGO® (?:Gruppe|Group)|(?:Groupe|Grupo) LEGO®", said), \
            f"{code}: a ® in the company's name in {said!r}"
        assert not re.search(r"\bLegos?\b|\bLEGOs\b", said), f"{code}: {said!r}"
