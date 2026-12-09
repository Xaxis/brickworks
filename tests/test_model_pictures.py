"""Every example model has the picture File › Open's card shows (uxfixB)."""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def test_every_example_has_its_picture() -> None:
    done = subprocess.run([sys.executable, "tools/model_pictures.py", "--check"], cwd=ROOT,
                          capture_output=True, text=True, timeout=60)
    assert done.returncode == 0, done.stdout + done.stderr


def test_the_dialog_looks_for_them_where_they_are_made() -> None:
    dialog = (ROOT / "src/ui/open_dialog.gd").read_text()
    assert 'const PICTURES := "res://assets/ui/models/"' in dialog
