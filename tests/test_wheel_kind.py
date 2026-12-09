"""WheelKind's reading of a browser's wheel, run in node as the page runs it.

The owner, 12-09: the mouse wheel and the touchpad's zoom "feel like they
stopped working". In Chrome on a Mac a mouse's notch is a whole number of
4.000244140625 pixels, which WheelKind read as a trackpad's two fingers, so
the wheel tipped the model instead of zooming; and every pinch event zoomed
a whole notch, five times as far as the fingers went (zoomfix). Each device
here sends what it sends; the reading and the size are checked.
"""
import json
import re
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
SOURCE = (ROOT / "src/net/wheel_kind.gd").read_text()


def _script() -> str:
    found = re.search(r'const SCRIPT := """(.*?)"""', SOURCE, re.S)
    assert found, "wheel_kind.gd keeps its page script in SCRIPT"
    sticky = re.search(r"const STICKY_MS := (\d+)", SOURCE).group(1)
    return found.group(1).replace("STICKY", sticky)


def _read(events: list) -> list:
    """Each event of [events] read in order, as {trackpad, pinch, size}."""
    program = (
        "var window = { addEventListener: function () {} };\n"
        + _script()
        + "\nvar out = [];\n"
        + "for (const e of " + json.dumps(events) + ") {\n"
        + "  window.__bwWheelRead(Object.assign({ deltaMode: 0, deltaX: 0, deltaY: 0,"
        + " ctrlKey: false, shiftKey: false }, e), e.at);\n"
        + "  out.push({ trackpad: window.__bwWheel.trackpad, pinch: window.__bwWheel.pinch,"
        + " size: window.__bwWheel.size });\n"
        + "}\nconsole.log(JSON.stringify(out));\n"
    )
    done = subprocess.run(["node", "-e", program], capture_output=True, text=True, timeout=60)
    assert done.returncode == 0, done.stderr
    return json.loads(done.stdout)


needs_node = pytest.mark.skipif(shutil.which("node") is None, reason="no node")

# 100 seconds in, ten ms apart unless said: well past any sticky reading.
T0 = 100000


@needs_node
def test_mouse_notches_are_mice():
    # Windows and Linux Chrome, Chrome and Safari on a Mac (slow and spun),
    # Firefox's lines, and a wheel that scrolls finely.
    for device, deltas, mode in [("notch 100", [-100, 100], 0), ("notch 120", [-120], 0),
                                 ("mac slow", [-4.000244140625, 4.000244140625], 0),
                                 ("mac spun", [-40.00244140625, -8.00048828125], 0),
                                 ("lines", [-3, 3], 1), ("fine", [-8, -8, -6], 0)]:
        read = _read([{"deltaY": d, "deltaMode": mode, "at": T0 + 40 * n} for n, d in enumerate(deltas)])
        assert all(r["trackpad"] == 0 and r["pinch"] == 0 for r in read), (device, read)


@needs_node
def test_mouse_sizes_are_notches():
    read = _read([{"deltaY": -100, "at": T0}, {"deltaY": -4.000244140625, "at": T0 + 300},
                  {"deltaY": -12.000732421875, "at": T0 + 600}, {"deltaY": -3, "deltaMode": 1, "at": T0 + 900},
                  {"deltaY": -8, "at": T0 + 1200}])
    assert [round(r["size"], 3) for r in read] == [1.0, 1.0, 3.0, 1.0, 0.08]


@needs_node
def test_two_fingers_are_a_trackpad():
    # A Mac trackpad's swipe: fractions, a little sideways, sixteen ms apart.
    swipe = [{"deltaY": -3.42 * (1 + (n % 3) * 0.13), "deltaX": 0.37, "at": T0 + 16 * n} for n in range(14)]
    assert all(r["trackpad"] == 1 for r in _read(swipe))
    # Whole pixels straight down (Safari, or a Windows touchpad): its glide's
    # ones and twos say so, and the swipe stays a trackpad's as it speeds up.
    glide = [{"deltaY": d, "at": T0 + 16 * n} for n, d in enumerate([-2, -6, -14, -40, -120, -60])]
    assert all(r["trackpad"] == 1 for r in _read(glide))


@needs_node
def test_a_mouse_after_a_swipe_is_a_mouse_again():
    read = _read([{"deltaY": -3.5, "deltaX": 0.5, "at": T0}, {"deltaY": -100, "at": T0 + 1600}])
    assert [r["trackpad"] for r in read] == [1, 0]


@needs_node
def test_a_pinch_is_a_pinch_by_its_pixels():
    read = _read([{"deltaY": -2.37, "ctrlKey": True, "at": T0 + 16 * n} for n in range(3)])
    assert all(r["pinch"] == 1 and r["trackpad"] == 0 for r in read)
    assert read[0]["size"] == pytest.approx(2.37)


def test_zoom_factor_follows_the_fingers():
    # The camera's factor, worked here as WheelKind.zoom_factor works it: a
    # pinch of fourteen 2.37-pixel events zooms 2^(0.02 * 33.18), 1.58 times,
    # not 1.12^14 (4.9 times) as one notch an event did.
    import math
    step = 1.12
    steps = min(2.37 * 0.02 * math.log(2) / math.log(step), 2.0)
    assert (step ** steps) ** 14 == pytest.approx(2 ** (0.02 * 2.37 * 14), rel=1e-6)
    assert "0.02 * log(2.0) / log(step)" in SOURCE
