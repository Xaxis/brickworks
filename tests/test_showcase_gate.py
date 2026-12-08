"""The showcase gate (docs/showcase/BAR.md, tools/web/showcase_gate.mjs): a
model the house shares goes out only with a PASS line in
docs/showcase/GATE.txt for its file's sha256.

- the module: a PASS line lets its file through; a FAIL line, no line, or
  the same file with one byte changed is refused, and the refusal says why;
- tools/web/owner_publish.mjs and tools/web/gallery_seed.mjs refuse a DIR
  with any ungated body with exit 3 and a REFUSED line, before anything
  else: no keys in the environment and a dead URL, so a run that got past
  the gate would fail otherwise (exit 2 at the keys, or a network error),
  never 3;
- a gated body passes the gate and goes on to the next check (the keys);
- the real GATE.txt is well formed: every verdict line a 64-hex hash, and
  each of the audit's links named once.
"""

from __future__ import annotations

import hashlib
import json
import os
import re
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
GOOD = "0 FILE good.ldr\n0 Name: good.ldr\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n"
BAD = "0 FILE bad.ldr\n0 Name: bad.ldr\n1 1 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n"
OTHER = "0 FILE other.ldr\n1 2 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat\n"

pytestmark = pytest.mark.skipif(shutil.which("node") is None, reason="needs node")


def sha(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


## Judged well, but its roof's halves stand apart: the physical check failed it.
LOOKS = "0 FILE looks.ldr\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3039.dat\n"
## Judged well and never checked.
UNCHECKED = "0 FILE unchecked.ldr\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3040.dat\n"
TESTED = {"tests": {name: {"ok": True, "why": ""} for name in ("whole", "stands", "parts", "steps")}}


@pytest.fixture()
def gate(tmp_path: Path) -> Path:
    path = tmp_path / "GATE.txt"
    path.write_text(f"# a comment\nPASS {sha(GOOD)} good \"Good\": share 0.6 vs bar 0.4\n"
                    f"FAIL {sha(BAD)} bad \"Bad\": share 0.0 vs bar 0.4; boxy\n"
                    f"PASS {sha(LOOKS)} looks \"Looks\": share 0.6 vs bar 0.4\n"
                    f"PASS {sha(UNCHECKED)} unchecked \"Unchecked\": share 0.6 vs bar 0.4\n"
                    f"AUDIT PASS {sha(GOOD)} good: 0 faults, stands\n"
                    f"AUDIT PASS {sha(LOOKS)} looks: 0 faults, stands\n"
                    f"AUDIT FAIL {sha(LOOKS)} looks: ridge gap 1\n", encoding="utf-8")
    return path


def env_without_keys(gate: Path) -> dict:
    env = {k: v for k, v in os.environ.items() if not k.startswith(("SUPABASE", "GALLERY", "BW_BYPASS"))}
    env["SHOWCASE_GATE"] = str(gate)
    return env


def refusal(text: str, gate: Path) -> str | None:
    script = ("import { refusedByGate } from './tools/web/showcase_gate.mjs';"
              f"console.log(JSON.stringify(refusedByGate({json.dumps(text)})));")
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, env=env_without_keys(gate),
                          capture_output=True, text=True, timeout=60, check=True)
    return json.loads(done.stdout)


def bodies(tmp_path: Path, *models: str, tested: dict | None = TESTED) -> Path:
    folder = tmp_path / "bodies"
    folder.mkdir()
    for n, model in enumerate(models, 1):
        body = {"name": f"Build {n}", "author": "Tester", "model": model}
        if tested is not None:
            body["tested"] = tested
        (folder / f"{n}.json").write_text(json.dumps(body))
    return folder


def test_pass_line_lets_its_file_through(gate: Path) -> None:
    assert refusal(GOOD, gate) is None


def test_fail_line_refuses_and_says_it_failed(gate: Path) -> None:
    said = refusal(BAD, gate)
    assert said and "it failed" in said and "boxy" in said


def test_no_line_refuses(gate: Path) -> None:
    said = refusal(OTHER, gate)
    assert said and "no PASS line" in said and sha(OTHER)[:12] in said


def test_one_byte_changed_is_another_file(gate: Path) -> None:
    said = refusal(GOOD.replace("3001", "3002"), gate)
    assert said and "no PASS line" in said


def test_a_judged_file_the_physical_check_never_saw_is_refused(gate: Path) -> None:
    said = refusal(UNCHECKED, gate)
    assert said and "no AUDIT PASS line" in said and sha(UNCHECKED)[:12] in said


def test_the_newest_audit_line_counts_so_a_fail_takes_back_a_pass(gate: Path) -> None:
    said = refusal(LOOKS, gate)
    assert said and "roof_audit failed it" in said and "ridge gap 1" in said


def test_owner_publish_refuses_a_body_whose_tested_did_not_pass_all_four(gate: Path, tmp_path: Path) -> None:
    failed = {"tests": dict(TESTED["tests"], stands={"ok": False, "why": "a log hangs from a round brick"})}
    folder = bodies(tmp_path, GOOD, tested=failed)
    done = subprocess.run(["node", "tools/web/owner_publish.mjs", "--handle=nobody", f"--dir={folder}"], cwd=ROOT,
                          env=env_without_keys(gate), capture_output=True, text=True, timeout=60)
    assert done.returncode == 3, done.stdout + done.stderr
    assert "REFUSED  1.json Build 1: refused: Tested did not pass stands" in done.stdout


def test_owner_publish_refuses_a_body_with_no_tested(gate: Path, tmp_path: Path) -> None:
    folder = bodies(tmp_path, GOOD, tested=None)
    done = subprocess.run(["node", "tools/web/owner_publish.mjs", "--handle=nobody", f"--dir={folder}"], cwd=ROOT,
                          env=env_without_keys(gate), capture_output=True, text=True, timeout=60)
    assert done.returncode == 3 and "carries no Tested finding" in done.stdout, done.stdout + done.stderr


def test_owner_publish_refuses_an_ungated_body_before_anything(gate: Path, tmp_path: Path) -> None:
    folder = bodies(tmp_path, GOOD, OTHER)
    done = subprocess.run(["node", "tools/web/owner_publish.mjs", "--handle=nobody", f"--dir={folder}"], cwd=ROOT,
                          env=env_without_keys(gate), capture_output=True, text=True, timeout=60)
    assert done.returncode == 3, done.stdout + done.stderr
    assert re.search(r"REFUSED\s+2\.json Build 2: refused by the showcase gate", done.stdout)
    assert "Build 1" not in done.stdout
    assert "nothing published" in done.stdout


def test_owner_publish_lets_a_gated_dir_on_to_its_next_check(gate: Path, tmp_path: Path) -> None:
    folder = bodies(tmp_path, GOOD)
    done = subprocess.run(["node", "tools/web/owner_publish.mjs", "--handle=nobody", f"--dir={folder}"], cwd=ROOT,
                          env=env_without_keys(gate), capture_output=True, text=True, timeout=60)
    assert done.returncode == 2, done.stdout + done.stderr
    assert "REFUSED" not in done.stdout
    assert "needs SUPABASE_URL" in done.stderr


def test_owner_publish_only_asks_of_the_bodies_it_would_publish(gate: Path, tmp_path: Path) -> None:
    folder = bodies(tmp_path, GOOD, OTHER)
    done = subprocess.run(["node", "tools/web/owner_publish.mjs", "--handle=nobody", f"--dir={folder}", "--only=1-1"],
                          cwd=ROOT, env=env_without_keys(gate), capture_output=True, text=True, timeout=60)
    assert done.returncode == 2 and "REFUSED" not in done.stdout, done.stdout + done.stderr


def test_gallery_seed_refuses_an_ungated_body_before_anything(gate: Path, tmp_path: Path) -> None:
    folder = bodies(tmp_path, BAD, GOOD)
    done = subprocess.run(["node", "tools/web/gallery_seed.mjs", "--url=http://127.0.0.1:9", f"--dir={folder}"],
                          cwd=ROOT, env=env_without_keys(gate), capture_output=True, text=True, timeout=60)
    assert done.returncode == 3, done.stdout + done.stderr
    assert "REFUSED  Build 1: refused by the showcase gate: it failed" in done.stdout
    assert "Build 2" not in done.stdout


def test_gallery_seed_cards_are_not_gated(gate: Path, tmp_path: Path) -> None:
    # --cards puts a card on a model already shared: nothing is published, so
    # the gate is not asked, and the run goes on (to the session, which fails
    # here without keys: anything but the gate's 3).
    folder = bodies(tmp_path, OTHER)
    done = subprocess.run(["node", "tools/web/gallery_seed.mjs", "--url=http://127.0.0.1:9", f"--dir={folder}",
                           "--cards"], cwd=ROOT, env=env_without_keys(gate), capture_output=True, text=True,
                          timeout=60)
    assert done.returncode not in (0, 3) and "REFUSED" not in done.stdout, done.stdout + done.stderr


def test_the_real_gate_file_is_well_formed() -> None:
    text = (ROOT / "docs" / "showcase" / "GATE.txt").read_text(encoding="utf-8")
    lines = [line for line in text.splitlines() if line.strip() and not line.startswith("#")]
    own = [line for line in lines if line.startswith("OWN ")]
    audits = [line for line in lines if line.startswith("AUDIT ")]
    verdicts = [line for line in lines if not line.startswith(("OWN ", "AUDIT "))]
    # The physical check's lines (src/dev/roof_audit.gd --gate): a verdict and a file's 64-hex hash.
    for line in audits:
        assert re.match(r"^AUDIT (PASS|FAIL) [0-9a-f]{64} \S+: \S", line), line
    assert verdicts
    ids = []
    for line in verdicts:
        found = re.match(r"^(PASS(?: FEATURED)?|FAIL) ([0-9a-f]{64}) (\S+) \"[^\"]+\" \((\w+)\): ", line)
        assert found, line
        ids.append(found.group(3))
    # The owner's own builds (api/_showcase.js OWN): a link and its account, never one judged too.
    for line in own:
        found = re.match(r"^OWN ([A-Za-z0-9]{10}) \((\w+)\): \S", line)
        assert found, line
        ids.append(found.group(1))
    assert len(ids) == len(set(ids))
    # The audit's links (bench/results/showcase-2026-11-30): the six of brickmanbill's, all failed.
    for bill in ("Xv9SnCbkjt", "bTErgeZwMW", "FfADi3QKeh", "wSoUzq5qXL", "2FoAtFa6Tn", "3ysntVGEwJ"):
        assert any(line.startswith("FAIL") and f" {bill} " in line for line in verdicts), bill
