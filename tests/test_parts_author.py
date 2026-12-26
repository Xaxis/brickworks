"""Whose a file is, as the server reads it (api/_parts.js), is the app's rule.

The author is the main model's head's alone, before its first part or step,
never a sub-model's Author line (LdrModel.parse, the looseask recheck's
NEW 1). roomOf's `foreign` stands a shared model on the ground on its page
(web/glb.js) as ModelStore.lift_for does in the app. A file an older build
wrote whole for someone else's with no Author line (its main headed
"0 !LDRAW_ORG" alone, each sub-model "0 Author: Brickworks") is someone
else's to the app; the server took the first Author line anywhere and said
the app's own.
"""

from __future__ import annotations

import json
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LEGACY = ROOT / "src/dev/fixtures/looseask_legacy.mpd"
OWN = """0 FILE shelf.ldr
0 Shelf
0 Name: shelf.ldr
0 Author: Brickworks

1 16 0 0 0 1 0 0 0 1 0 0 0 1 bay.ldr
0 NOFILE
0 FILE bay.ldr
0 Bay
0 Name: bay.ldr
0 Author: Brickworks

1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
0 NOFILE
"""
LATE = """0 Theirs
0 Name: theirs.ldr

1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
0 Author: Brickworks
"""


def _foreign(texts: dict[str, str]) -> dict:
    script = f"""
import {{ roomOf, useTable }} from "./api/_parts.js";
const texts = {json.dumps(texts)};
const out = {{}};
for (const [name, text] of Object.entries(texts)) {{
  const plan = roomOf(text, "local", name);
  out[name] = plan ? plan.foreign : null;
}}
console.log(JSON.stringify(out));
"""
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=300, check=True)
    return json.loads(done.stdout)


def test_whose_a_file_is_reads_the_main_model_s_head_alone() -> None:
    said = _foreign({"legacy": LEGACY.read_text(), "own": OWN, "late": LATE,
                     "own_crlf": OWN.replace("\n", "\r\n")})
    assert said["own"] is not None, "no parts table in this checkout"
    assert said == {"legacy": True, "own": False, "late": True, "own_crlf": False}, said
