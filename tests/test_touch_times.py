"""A finger's own time down, as the page tells the app (walk5; w4rev F5).

Main._hear_touch_times gives the browser a script that keeps, for each touch,
how long it was down by the page's clock, and Main.touch_held_ms(index) reads
it at that finger's lift: a loaded page hands the app a press and its lift in
one frame, and only the page's times can say the finger was held. walk4 kept
one value for the whole page, so one finger's hold was read for another.
This runs that script, as main.gd holds it, under node with a stand-in window
and touches: each finger's own time, a finger not yet lifted, Android's
reused identifiers, iOS's large ones as Godot's int32 index, a cancelled
touch, and old times let go of.
"""

from __future__ import annotations

import json
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MAIN = (ROOT / "src/main.gd").read_text()
OPEN = 'JavaScriptBridge.eval("""'

HARNESS = r"""
const handlers = {};
let now = 0;
const window = {
  addEventListener(type, fn, options) { (handlers[type] = handlers[type] || []).push([fn, options]); },
};
const performance = { now: () => now };
const fire = (type, ids, at) => {
  now = at;
  for (const [fn] of handlers[type] || []) fn({ timeStamp: at, changedTouches: ids.map((identifier) => ({ identifier })) });
};
eval(SCRIPT);
const held = (index) => window.brickworksTouchHeldMs(index);
const out = { options: Object.values(handlers).flat().map(([, o]) => o) };
fire("touchstart", [0], 0);
fire("touchstart", [1], 100);
fire("touchend", [1], 150);
fire("touchend", [0], 900);
out.two = [held(0), held(1)];
fire("touchstart", [2], 1000);
out.down = held(2);
fire("touchstart", [0], 1200);
out.reused_down = held(0);
fire("touchend", [0], 1300);
out.reused_up = held(0);
const big = 3000000000;
fire("touchstart", [big], 2000);
fire("touchend", [big], 2600);
out.big = [held(big | 0), held(-1294967296)];
fire("touchstart", [5], 3000);
fire("touchcancel", [5], 3100);
out.cancelled = held(5);
fire("touchstart", [7], 4000);
fire("touchend", [7], 4050);
out.fresh = held(7);
fire("touchstart", [8], 15000);
fire("touchend", [8], 15020);
out.stale = held(7);
out.last = held(8);
console.log(JSON.stringify(out));
"""


def _script() -> str:
    body = MAIN[MAIN.index("func _hear_touch_times()"):]
    start = body.index(OPEN) + len(OPEN)
    return body[start:body.index('""", true)', start)]


def _run(tmp_path: Path) -> dict | None:
    if shutil.which("node") is None:
        return None
    harness = tmp_path / "touch_times.js"
    harness.write_text(HARNESS.replace("eval(SCRIPT)", "eval(" + json.dumps(_script()) + ")"))
    done = subprocess.run(["node", str(harness)], capture_output=True, text=True, timeout=60,
                          stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stderr[-2000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_each_finger_its_own_time(tmp_path):
    out = _run(tmp_path)
    if out is None:
        return
    # Finger 1 tapped 50 ms while finger 0 was held 900: each reads its own.
    assert out["two"] == [900, 50]
    # Not lifted yet: nothing to read.
    assert out["down"] == -1
    assert out["fresh"] == 50


def test_identifiers_as_godot_indexes(tmp_path):
    out = _run(tmp_path)
    if out is None:
        return
    # Android gives 0 again to the next finger: its last time is forgotten as
    # it comes down, and its own is read at its lift.
    assert out["reused_down"] == -1
    assert out["reused_up"] == 100
    # iOS counts on past an int32; Godot's index is the identifier as one.
    assert out["big"] == [600, 600]


def test_cancelled_and_old_times_let_go(tmp_path):
    out = _run(tmp_path)
    if out is None:
        return
    assert out["cancelled"] == -1
    # A lift nobody read is let go of ten seconds on.
    assert out["stale"] == -1
    assert out["last"] == 20


def test_heard_before_the_canvas_and_never_blocking(tmp_path):
    out = _run(tmp_path)
    if out is None:
        return
    assert out["options"] and all(o == {"capture": True, "passive": True} for o in out["options"])


def test_main_reads_the_lifted_fingers_own():
    # Read by the finger's index, in _input before the lift lets go of it.
    assert 'JavaScriptBridge.eval("window.brickworksTouchHeldMs(%d)" % index, true)' in MAIN
    lift = MAIN[MAIN.index("func _input(event: InputEvent)"):]
    lift = lift[:lift.index("\nfunc ")]
    assert lift.index("touch_held_ms(lifted.index) >= HOLD_MS") < lift.index("_touch_index = -1")
    assert "brickworksTouchHeld " not in MAIN and "brickworksTouchHeld;" not in MAIN
