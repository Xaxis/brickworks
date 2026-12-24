"""live_export.sh's app files: what a web export is made from, so a change to one ships on a new export.

The web lane ships a release on the export brickworks.diy already serves when the release changed no app
file. Every tool tools/export.sh runs to make the web export is such a file: one left out (engine_js_fix.py,
which mends the engine's script, was) would let a change to it alone ship on the export made before it.
"""

from __future__ import annotations

import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
# Watches a step's time and says what hangs; what the export makes is the step's own.
NOT_MADE_FROM = {"tools/probe_watch.py"}


def _app_files(paths: list[str]) -> list[str]:
    script = (ROOT / "tools/release/live_export.sh").read_text()
    body = re.search(r"^app_files\(\) \{\n.*?^\}\n", script, re.S | re.M)
    assert body, "live_export.sh has no app_files()"
    out = subprocess.run(["bash", "-c", body.group(0) + "app_files"], input="\n".join(paths) + "\n",
                         capture_output=True, text=True, check=True)
    return out.stdout.split()


def _run_by_export() -> set[str]:
    """Every tools/ file export.sh runs: python3/bash/node tools/..., comments left out."""
    found = set()
    for line in (ROOT / "tools/export.sh").read_text().splitlines():
        if line.lstrip().startswith("#"):
            continue
        found.update(re.findall(r"\b(?:python3(?: -I)?|bash|node)\s+(tools/[\w./-]+\.(?:py|sh|mjs|js))", line))
    return found - NOT_MADE_FROM


def test_every_tool_the_web_export_runs_is_an_app_file():
    ran = _run_by_export()
    assert {"tools/web/engine_js_fix.py", "tools/web/start_closure.py", "tools/web/engine_template.sh"} <= ran
    assert sorted(set(_app_files(sorted(ran)))) == sorted(ran)


def test_the_engine_template_profile_is_an_app_file_and_site_files_are_not():
    profile = re.search(r"^PROFILE=(\S+)", (ROOT / "tools/web/engine_template.sh").read_text(), re.M).group(1)
    assert (ROOT / profile).is_file()
    said = _app_files([profile, "src/main.gd", "web/index.html", "api/admin.js", "tools/launch_status.py",
                       "docs/PHONE.md", "tests/test_launch.py"])
    assert said == [profile, "src/main.gd"]
