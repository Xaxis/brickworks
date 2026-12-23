"""The app's Content-Security-Policy lets every kept build's page run.

One header serves all of b/ (tools/deploy.sh, the "/(app|b/.*|e/.*)" route),
and it allowed only this build's inline scripts by their hashes. A tab sent
back to the build it was opened with (tools/web/keep_builds.py) ran none of
that page's scripts once the shell's had changed: on 12-23 the kept 09ef66068
and e9549332f started nothing on brickworks.diy, and rel-m528's personstart
part 4 met it on its preview. This runs deploy.sh's own hashing over two
builds' pages and asks for both pages' scripts.
"""
from __future__ import annotations

import base64
import hashlib
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def _hashing() -> str:
    text = (ROOT / "tools/deploy.sh").read_text()
    found = re.search(r'^inline_hashes="\$\(python3 - [^\n]*<<\'PY\'\n(.*?)\nPY\n', text, re.S | re.M)
    assert found, "deploy.sh hashes the app's inline scripts in a python heredoc"
    return found.group(1)


def _hash(body: str) -> str:
    return "'sha256-%s'" % base64.b64encode(hashlib.sha256(body.encode()).digest()).decode()


def test_every_kept_builds_scripts_are_allowed(tmp_path: Path) -> None:
    pages = {
        "c26a7b337": ["window.now = 1;", "start(2);"],
        "314fe2e5b": ["window.now = 1;", "start(1);"],
        "09ef66068": ["start(0);"],
    }
    for sha, bodies in pages.items():
        (tmp_path / sha).mkdir()
        (tmp_path / sha / "index.html").write_text(
            "<html>" + "".join(f"<script>{b}</script>" for b in bodies) + "</html>")
    script = tmp_path / "hashing.py"
    script.write_text(_hashing())
    out = subprocess.run(["python3", str(script), str(tmp_path), "c26a7b337"],
                         capture_output=True, text=True, check=True).stdout.split()
    wanted = {_hash(b) for bodies in pages.values() for b in bodies}
    assert set(out) == wanted, (out, wanted)
    assert len(out) == len(wanted), "each hash once"
    assert out[:2] == [_hash("window.now = 1;"), _hash("start(2);")], "this build's own first"
