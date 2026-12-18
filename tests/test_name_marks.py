"""The names people give builds go everywhere a model's name goes (keepA, uxaudit15 #8).

Rename refused "Robin's tower" ("A name is letters, numbers, spaces, - and _"), and
a Save dropped the mark from the file's name. ModelStore._safe_name now keeps the
marks in NAME_MARKS ("Robin's tower", "Dad’s house", "Bricks & more", "Tower (big),
v2!"). Each mark must be one every place a name goes takes: a file's name on
Windows, macOS and Linux (no <>:"/\\|?*, no "." a Windows name may end in, no
space), the account's row (api/models.js NAME_BAD, supabase/account_models.sql's
check), and the app's own check of an account's name (CloudModels.fits). The
behaviour (a rename, a model saved by rel-m503's rule opening under its old
file, a tab following) is src/dev/name_marks_probe.gd's.
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STORE = ROOT / "src" / "parts" / "model_store.gd"
NAMES = ["Robin's tower", "Dad’s house", "Bricks & more", "Tower (big), v2!"]
# What one of the three systems refuses in a file's name, or makes another
# name of (Windows takes "x." and "x " for "x").
REFUSED_BY_A_SYSTEM = set('<>:"/\\|?*. ')


def _marks() -> str:
    found = re.search(r'^const NAME_MARKS := "([^"\\]*)"', STORE.read_text(encoding="utf-8"), re.M)
    assert found, "ModelStore.NAME_MARKS is gone, or holds an escape this test does not read"
    return found.group(1)


def test_every_mark_is_one_a_file_name_holds_everywhere():
    marks = _marks()
    assert marks, "no marks"
    bad = sorted(set(marks) & REFUSED_BY_A_SYSTEM)
    assert not bad, f"NAME_MARKS has {bad}, which a system refuses in a file's name"
    for name in NAMES:
        for character in name:
            assert character.isalnum() or character in " -_" or character in marks, \
                f"{name!r}: {character!r} is not kept"


def test_the_account_takes_each_name():
    text = (ROOT / "api" / "models.js").read_text(encoding="utf-8")
    found = re.search(r"const NAME_BAD = /(.+)/;", text)
    assert found, "api/models.js NAME_BAD is gone"
    bad = re.compile(found.group(1))
    for name in NAMES:
        assert not bad.search(name), f"api/models.js refuses {name!r}"
    sql = (ROOT / "supabase" / "account_models.sql").read_text(encoding="utf-8")
    check = re.search(r"name !~ '(\[[^']+\])'", sql)
    assert check, "account_models_name's character class is gone"
    # Postgres's [[:cntrl:]/\\:*?"<>|]: every mark outside it.
    refused = set(check.group(1).replace("[:cntrl:]", "").strip("[]").replace("\\\\", "\\"))
    for mark in _marks():
        assert mark not in refused, f"account_models refuses {mark!r}"


def test_the_apps_own_check_of_an_account_name_takes_them():
    text = (ROOT / "src" / "account" / "cloud_models.gd").read_text(encoding="utf-8")
    found = re.search(r'if character in "((?:[^"\\]|\\.)*)"', text)
    assert found, "CloudModels.fits's refused characters are gone"
    refused = found.group(1).replace('\\"', '"').replace("\\\\", "\\")
    for mark in _marks():
        assert mark not in refused, f"CloudModels.fits refuses {mark!r}"


def test_the_rename_is_said_as_a_sentence_in_every_language():
    dialog = (ROOT / "src" / "ui" / "saved_models_dialog.gd").read_text(encoding="utf-8")
    assert "Renamed “%s” “%s”" not in dialog, "Renamed “X” “Y” has no word between the names"
    assert "Renamed “%s” to “%s”" in dialog
    rule = re.search(r'^const NAME_RULE := "((?:[^"\\]|\\.)*)"', STORE.read_text(encoding="utf-8"), re.M)
    assert rule, "ModelStore.NAME_RULE is gone"
    for lang in ["de", "fr", "es"]:
        po = (ROOT / "locale" / f"{lang}.po").read_text(encoding="utf-8")
        for key in ["Renamed “%s” to “%s”", rule.group(1)]:
            found = re.search(r'^msgid "' + re.escape(key) + r'"\nmsgstr "(.+)"$', po, re.M)
            assert found and found.group(1) and found.group(1) != key, f"{lang}: no words for {key!r}"
