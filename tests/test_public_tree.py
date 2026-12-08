"""The repository is public: nothing in it is a run's record or a secret.

bench/results/ is in .gitignore, yet six units' results folders were
force-added past it between 2026-11-25 and 12-06 (signin6, signin7, signin8,
questions, fullwalk, asframe): sign-in runs, probe logs and pictures, in a
public repository. .gitignore cannot stop `git add -f`; this does, at the
merge.

And no tracked file holds a value from the project's .env. Read from the
.env beside the checkout when there is one (every worktree links it), so the
merge, which runs here, checks the real values; a checkout without one
checks the tree's paths only. A failure names the variable and the file,
never the value. Left out: addresses and URLs (public by nature), the
Supabase project ref (in every page's URL) and the publishable key (the web
build ships it to every browser by design).
"""

from __future__ import annotations

import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PUBLIC_BY_DESIGN = re.compile(r"URL|EMAIL|PROJECT_REF|PUBLISHABLE")


def tracked(*patterns: str) -> list[str]:
    out = subprocess.run(["git", "ls-files", "--", *patterns], cwd=ROOT, capture_output=True, text=True,
                         check=True).stdout
    return [line for line in out.splitlines() if line]


def test_no_results_or_notes_are_tracked() -> None:
    assert tracked("README.md"), "no tracked files found: the test would prove nothing"
    assert tracked("bench/results") == [], "results are working records, never published: git rm -r --cached them"
    assert tracked("HANDOFF.md") == []


def test_no_secret_file_is_tracked() -> None:
    names = re.compile(r"(^|/)(\.env(\..*)?|id_rsa|id_ed25519|credentials\.json|.*\.pem|.*\.p12|.*\.key)$")
    wrong = [path for path in tracked("*") if names.search(path)]
    assert wrong == [], wrong


def secrets() -> dict[str, bytes]:
    env = ROOT / ".env"
    if not env.exists():
        return {}
    found: dict[str, bytes] = {}
    for line in env.read_text(errors="replace").splitlines():
        m = re.match(r"\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)=(.*)$", line)
        if not m or PUBLIC_BY_DESIGN.search(m.group(1)):
            continue
        value = m.group(2).strip().strip("'\"")
        if len(value) >= 12:
            found[m.group(1)] = value.encode()
    return found


def holders(values: dict[str, bytes]) -> list[str]:
    """Each tracked file that holds one of [values], by the value's name."""
    found = []
    for path in tracked("*"):
        file = ROOT / path
        if not file.is_file() or file.stat().st_size > 50_000_000:
            continue
        data = file.read_bytes()
        found += [f"{path} holds {name}" for name, value in values.items() if value in data]
    return found


def test_no_tracked_file_holds_an_env_value() -> None:
    assert holders({"a line of this test": b"def holders(values"}) == ["tests/test_public_tree.py holds a line of this test"]
    assert holders(secrets()) == []
