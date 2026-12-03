"""Lists ordered by a time compare times, not text (timesort, 2026-12-03).

Wave 12's suite failed once on the console's test mail: Postgres writes a
timestamptz on a whole second with no fraction ("...:12+00:00") and one later
in that second with one ("...:12.5+00:00"), and the list sorted them with
localeCompare, which ranks that "." below the "+": the later mail came second.
The same text order stood in the console's people, comments, connector,
challenges and plans, Talk, the gallery's next cards and the admin pages. Each
now orders through web/time-order.js (api/_time_order.js on the server). Here
the helper itself, and a sweep that no list goes back to ordering a time as
text. The console's mail list is driven through Postgres in test_console2.py.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent

needs_node = pytest.mark.skipif(shutil.which("node") is None, reason="node is not installed")

HELPER = r"""
import { byTime, compareTimes, instant } from "./web/time-order.js";
const whole = "2026-12-02T10:00:12+00:00";
const half = "2026-12-02T10:00:12.5+00:00";
const ids = (rows) => rows.map((one) => one.id);
const rows = [{ id: 1, at: whole }, { id: 2, at: half }, { id: 3, at: null }, { id: 4, at: "2026-12-02T10:00:11.999999+00:00" }];
console.log(JSON.stringify({
  whole_before_half: compareTimes(whole, half),
  half_after_whole: compareTimes(half, whole),
  micro: compareTimes("2026-12-02T10:00:12.123456+00:00", "2026-12-02T10:00:12.123457+00:00"),
  same_moment_z: compareTimes("2026-12-02T10:00:12.500Z", half),
  same_moment_offset: compareTimes("2026-12-02T11:00:12.5+01:00", half),
  text_form: compareTimes("2026-12-02 10:00:12+00", half),
  day_first: compareTimes("2026-12-02", "2026-12-02T00:00:00.5Z"),
  month_first: compareTimes("2026-12", "2026-12-02"),
  none_first: compareTimes(null, whole),
  none_tie: compareTimes("", undefined),
  junk_first: compareTimes("not a time", whole),
  instant_micro: instant("1970-01-01T00:00:01.000002Z"),
  newest: ids([...rows].sort(byTime("at", { newest: true }))),
  oldest: ids([...rows].sort(byTime("at"))),
  by_function: ids([...rows].sort(byTime((one) => one.at, { newest: true }))),
  tie_named: ids([{ id: 9, at: half }, { id: 5, at: "2026-12-02T10:00:12.500Z" }].sort(byTime("at", { tie: "id" }))),
  tie_kept: ids([{ id: 9, at: half }, { id: 5, at: "2026-12-02T10:00:12.500Z" }].sort(byTime("at"))),
}));
"""


@needs_node
def test_times_compare_as_moments_not_text() -> None:
    done = subprocess.run(["node", "--input-type=module", "-e", HELPER], cwd=ROOT, capture_output=True, text=True,
                          timeout=60, check=False)
    assert done.returncode == 0, done.stderr[-2000:]
    got = json.loads(done.stdout.strip().splitlines()[-1])
    # A whole second is the earlier of the two, whichever side it is on.
    assert got["whole_before_half"] == -1 and got["half_after_whole"] == 1
    # Postgres's six places count: Date.parse alone would call these a tie.
    assert got["micro"] == -1 and got["instant_micro"] == 1_000_002
    # One moment however it is written: node's "Z", Postgres's offset or text form.
    assert got["same_moment_z"] == 0 and got["same_moment_offset"] == 0 and got["text_form"] == -1
    # A day and a month are their first moment.
    assert got["day_first"] == -1 and got["month_first"] == -1
    # No time comes before every time.
    assert got["none_first"] == -1 and got["none_tie"] == 0 and got["junk_first"] == -1
    assert got["newest"] == [2, 1, 4, 3] and got["oldest"] == [3, 4, 1, 2] and got["by_function"] == [2, 1, 4, 3]
    # The same moment: by the key the caller names, else as they came.
    assert got["tie_named"] == [5, 9] and got["tie_kept"] == [9, 5]


# --- No list goes back to ordering a time as text ------------------------------

TIMELY = re.compile(r"(\w*_at|\.at|\w+_on|\bmonth|\bday|last_sign_in|last_call|\bsince|\bseen|\bwhen|\btime|\bdate|\badded)\b")
SOURCES = [*sorted((ROOT / "api").glob("*.js")), *sorted((ROOT / "web").glob("*.js")),
           *sorted((ROOT / "web").glob("*.html")), *sorted((ROOT / "tools/web").glob("*.mjs"))]
SKIP = {"web/time-order.js", "web/viewer3d.js", "api/_viewer_page.js"}


def _receiver(text: str, dot: int) -> str:
    """The expression before text[dot] ("String(b.at)", "a.month"): names, dots and balanced brackets."""
    i = dot - 1
    while i >= 0:
        c = text[i]
        if c in ")]":
            depth = 0
            while i >= 0:
                depth += text[i] in ")]"
                depth -= text[i] in "(["
                if depth == 0:
                    break
                i -= 1
            i -= 1
        elif c.isalnum() or c in "_$.?":
            i -= 1
        else:
            break
    return text[i + 1:dot]


def _argument(text: str, open_at: int) -> str:
    """What the call opened at text[open_at] is given, to its closing bracket."""
    depth = 0
    for i in range(open_at, len(text)):
        depth += text[i] == "("
        depth -= text[i] == ")"
        if depth == 0:
            return text[open_at + 1:i]
    return text[open_at + 1:]


def _text_orders(path: Path) -> list[str]:
    text = path.read_text(errors="replace")
    found = []
    for match in re.finditer(r"\.localeCompare\(", text):
        said = _receiver(text, match.start()) + " " + _argument(text, match.end() - 1)
        if TIMELY.search(said):
            found.append(f"{path.relative_to(ROOT)}:{text.count(chr(10), 0, match.start()) + 1}: {said.strip()[:90]}")
    # A plain sort() of times read off rows: text order again.
    for match in re.finditer(r"=>\s*[\w.?]*?(\w+_at|\.at|\w+_on)\)(\.filter\(Boolean\))?\.sort\(\)", text):
        found.append(f"{path.relative_to(ROOT)}:{text.count(chr(10), 0, match.start()) + 1}: {match.group(0)[:90]}")
    # Two row times compared with < or > as text: columns named *_at (a bare
    # .at is as often a number, Date.now()'s or a place in a list).
    for match in re.finditer(r"\b\w+(?:\??\.\w+)*?_at\s*[<>]=?\s*\w+(?:\??\.\w+)*?_at\b(?!\s*[-+(])", text):
        found.append(f"{path.relative_to(ROOT)}:{text.count(chr(10), 0, match.start()) + 1}: {match.group(0)[:90]}")
    return found


def test_no_list_orders_a_time_as_text() -> None:
    found = [line for path in SOURCES if str(path.relative_to(ROOT)) not in SKIP for line in _text_orders(path)]
    assert not found, ("a time ordered as text (a whole second sorts after a later time in it): order it with "
                       "web/time-order.js's byTime or compareTimes\n" + "\n".join(found))


def test_the_sweep_sees_the_shapes_it_names() -> None:
    planted = ROOT / "tests" / "fixtures" / "time_order_plants.mjs"
    found = _text_orders(planted)
    assert len(found) == 4, found
