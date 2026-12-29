"""parse_gate.sh with the real Godot, on projects of a few scripts: the three faults its header
names each fail it, at the file and line, and a clean merge passes.

The gate read each changed script with a Godot of its own (`--check-only --script F`): rel-m410's
506 took 60 minutes of the train (2026-12-09). One Godot reads them all now
(tools/release/parse_all.gd). These prove the one Godot still sees what each start saw: a
duplicate dictionary key (two units' "dome", 2026-10-13), a deleted class still named
(forev2 G3, 12-01), and a removed method still called (callcheck, handkeep2 11-26). heavy is a
stand-in that runs the job; Godot, the import and callcheck are the real ones.
"""

from __future__ import annotations

import importlib.util
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
GODOT = shutil.which("godot")
NO_GODOT = pytest.mark.skipif(GODOT is None, reason="no godot to parse with")

HEAVY = """#!/bin/bash
export BOX_HEAVY_HELD=stand-in
exec "$@"
"""

# As the project's own: an untyped declaration is an error there.
PROJECT = """config_version=5

[application]
config/name="yard"

[debug]
gdscript/warnings/untyped_declaration=2
"""

ASSISTANT = """extends RefCounted

const SHAPES := {
	"cone": 1,
	"dome": 2,
}


func shape(name: String) -> int:
	return SHAPES.get(name, 0)
"""

FOO = """class_name Foo
extends RefCounted


func bar() -> int:
	return 1


func baz() -> int:
	return 2
"""

USER = """extends RefCounted

var f: Foo = Foo.new()


func g() -> int:
	return f.bar()
"""


def _engine_api() -> tuple[str, str]:
    """callcheck's engine classes, read once from the real engine's cache (or one dump)."""
    spec = importlib.util.spec_from_file_location("callcheck_pg", ROOT / "tools/callcheck.py")
    assert spec is not None and spec.loader is not None
    cc = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = cc  # its dataclasses look their module up by name
    spec.loader.exec_module(cc)
    return f"api{cc.API_FORMAT}-{cc._godot_key(GODOT)}.json", json.dumps(cc.load_api())


def _yard(t: Path, files: dict[str, str]) -> tuple[Path, dict]:
    r = t / "repo"
    for f in ("tools/release/parse_gate.sh", "tools/release/parse_all.gd", "tools/fresh_import.sh",
              "tools/callcheck.py"):
        (r / f).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(ROOT / f, r / f)
    (r / "project.godot").write_text(PROJECT)
    (r / ".gitignore").write_text(".godot/\n.scratch-data/\n*.uid\n")
    for f, text in files.items():
        (r / f).parent.mkdir(parents=True, exist_ok=True)
        (r / f).write_text(text)
    _git(r, "init", "-q")
    _git(r, "add", "-A")
    _git(r, "commit", "-qm", "before the merge")
    home = t / "home"
    core = home / ".claude/claude-core/bin"
    core.mkdir(parents=True)
    for name in ("heavy", "gpu"):
        (core / name).write_text(HEAVY)
        (core / name).chmod(0o755)
    cache = home / ".cache/brickworks-callcheck"
    cache.mkdir(parents=True)
    name, api = _engine_api()
    (cache / name).write_text(api)
    env = {**os.environ, "HOME": str(home), "BOX_HEAVY_HELD": "", "TMPDIR": str(t)}
    return r, env


def _git(r: Path, *args: str) -> None:
    subprocess.run(["git", "-C", str(r), "-c", "user.name=t", "-c", "user.email=t@t", *args],
                   check=True, capture_output=True)


def _merge(r: Path, env: dict, changes: dict[str, str | None]) -> subprocess.CompletedProcess:
    """Commits CHANGES (None takes a file out) as the merge, then runs the gate on it."""
    for f, text in changes.items():
        if text is None:
            _git(r, "rm", "-q", f)
        else:
            (r / f).parent.mkdir(parents=True, exist_ok=True)
            (r / f).write_text(text)
            _git(r, "add", f)
    _git(r, "commit", "-qm", "the merge")
    return subprocess.run(["bash", str(r / "tools/release/parse_gate.sh"), str(r), "HEAD^1"], cwd=r, env=env,
                          capture_output=True, text=True, timeout=300, stdin=subprocess.DEVNULL)


@NO_GODOT
def test_a_clean_merge_is_read_by_one_godot_and_passes():
    with tempfile.TemporaryDirectory() as t:
        r, env = _yard(Path(t), {"src/foo.gd": FOO, "src/user.gd": USER, "src/assistant.gd": ASSISTANT})
        out = _merge(r, env, {"src/user.gd": USER + "\n\nfunc h() -> int:\n\treturn f.baz()\n",
                              "src/assistant.gd": ASSISTANT.replace('"cone": 1', '"cone": 3')})
        assert out.returncode == 0, out.stdout + out.stderr
        assert "parse gate: 2 GDScript files parse (one Godot," in out.stdout, out.stdout


@NO_GODOT
def test_a_duplicate_dictionary_key_fails_at_its_file_and_line():
    """Two units each add "dome"; git merges both. A script that uses assistant.gd is read first
    (a_panel.gd sorts before it), and the error is still named where it is, not where it showed."""
    with tempfile.TemporaryDirectory() as t:
        panel = ('extends RefCounted\n\nconst ASSISTANT := preload("res://src/assistant.gd")\n\n\n'
                 'func n() -> int:\n\treturn ASSISTANT.new().shape("dome")\n')
        r, env = _yard(Path(t), {"src/assistant.gd": ASSISTANT, "src/a_panel.gd": panel})
        out = _merge(r, env, {"src/assistant.gd": ASSISTANT.replace('"dome": 2,', '"dome": 2,\n\t"dome": 3,'),
                              "src/a_panel.gd": panel + "\n\nfunc m() -> int:\n\treturn 2\n"})
        assert out.returncode == 3 and "PARSE ERRORS:" in out.stdout, out.stdout + out.stderr
        assert 'src/assistant.gd:6: Parse Error: Key "dome" was already used in this dictionary' in out.stdout, \
            out.stdout


@NO_GODOT
def test_a_deleted_class_still_named_fails_at_the_line_that_names_it():
    """The merge only takes foo.gd out; user.gd, which it never touched, still declares a Foo."""
    with tempfile.TemporaryDirectory() as t:
        user = "extends RefCounted\n\nvar f: Foo = null\n"
        r, env = _yard(Path(t), {"src/foo.gd": FOO, "src/user.gd": user})
        out = _merge(r, env, {"src/foo.gd": None})
        assert out.returncode == 3 and "PARSE ERRORS:" in out.stdout, out.stdout + out.stderr
        assert "src/user.gd:3: Parse Error:" in out.stdout and '"Foo"' in out.stdout, out.stdout


@NO_GODOT
def test_a_removed_method_still_called_fails_at_the_call():
    """Godot's parse passes `f.bar()` on a typed Foo with no bar (as it passed handkeep2's
    `_lift_on_top`): callcheck, which the gate runs first, names it."""
    with tempfile.TemporaryDirectory() as t:
        r, env = _yard(Path(t), {"src/foo.gd": FOO, "src/user.gd": USER})
        out = _merge(r, env, {"src/foo.gd": FOO.replace("func bar() -> int:\n\treturn 1\n\n\n", "")})
        assert out.returncode == 3 and "CALL ERRORS:" in out.stdout, out.stdout + out.stderr
        assert "src/user.gd:7: f.bar()" in out.stdout, out.stdout


@NO_GODOT
def test_a_changed_signature_fails_the_stand_in_that_overrides_it():
    """shared_models.gd's enter() took a challenge argument, and the stand-ins that override it
    (pubbind's class FakeShared extends SharedModels, docs_shots' Answered), in probes the merge
    never touched, stopped loading for two days of releases (12-27..12-29). Every script that
    extends a changed class is read too."""
    with tempfile.TemporaryDirectory() as t:
        probe = "extends RefCounted\n\n\nclass Fake extends Foo:\n\tfunc bar() -> int:\n\t\treturn 7\n"
        r, env = _yard(Path(t), {"src/foo.gd": FOO, "src/dev/probe.gd": probe})
        out = _merge(r, env, {"src/foo.gd": FOO.replace("func bar() -> int:", "func bar(_x: int = 0) -> int:")})
        assert out.returncode == 3 and "PARSE ERRORS:" in out.stdout, out.stdout + out.stderr
        assert "src/dev/probe.gd:5: Parse Error:" in out.stdout, out.stdout


@NO_GODOT
def test_the_reader_in_its_own_list_reads_itself_and_does_not_crash():
    """Loaded again apart from the cache while it runs, Godot 4.7 crashed (SIGSEGV); a merge that
    changes the reader names it among the changed scripts."""
    with tempfile.TemporaryDirectory() as t:
        r, env = _yard(Path(t), {"src/foo.gd": FOO})
        reader = (r / "tools/release/parse_all.gd").read_text()
        out = _merge(r, env, {"tools/release/parse_all.gd": reader + "\n# changed\n", "src/foo.gd": FOO + "\n"})
        assert out.returncode == 0, out.stdout + out.stderr
        assert "parse gate: 2 GDScript files parse (one Godot," in out.stdout, out.stdout
