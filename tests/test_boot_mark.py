"""The web app's loading wall: our mark's shape built in real parts (bootbricks).

src/dev/boot_mark_probe.gd renders the build's steps and its turn on the GPU;
tools/site/boot_mark.py cuts the frames, holds each step's last, encodes them
into web/img/boot/ and writes the shell's MARK line, which bootWall in
src/boot/shell.html plays the video by: each step's first frame, the frame
its last part is home in (the page pauses a frame after it), the parts down
then, and the turn. These hold the timeline to what the page reads, and the
files the page asks for to what is there.
"""

from __future__ import annotations

import importlib.util
import json
import re
from pathlib import Path

import pytest

try:
    from PIL import Image
except ImportError:  # pragma: no cover - the suite's Python has it
    Image = None

ROOT = Path(__file__).resolve().parent.parent
SHELL = ROOT / "src" / "boot" / "shell.html"
BOOT = ROOT / "web" / "img" / "boot"

spec = importlib.util.spec_from_file_location("boot_mark", ROOT / "tools" / "site" / "boot_mark.py")
boot_mark = importlib.util.module_from_spec(spec) if Image is not None else None
if boot_mark is not None:
    spec.loader.exec_module(boot_mark)

needs_pil = pytest.mark.skipif(Image is None, reason="boot_mark.py needs Pillow")


def shell_mark() -> dict:
    found = re.findall(r"^\tconst MARK = (.*); // boot_mark\.py$", SHELL.read_text(), re.M)
    assert len(found) == 1, "the shell has one MARK line boot_mark.py writes"
    return json.loads(found[0])


@needs_pil
def test_each_step_ends_on_a_held_frame_and_the_turn_follows():
    said = {"fps": 24, "parts": 5, "steps": [3, 6], "down": [0, 1, 2, 2, 4, 5], "turn_from": 6, "turn": 4}
    order, mark = boot_mark.timeline(said)
    hold, blank = boot_mark.HOLD, boot_mark.BLANK
    # Nothing, where the page waits for the download to begin; step one's
    # three frames, its last held; step two's, its last held; the turn.
    assert order == [blank, 0, 1, 2] + [2] * hold + [3, 4, 5] + [5] * hold + [6, 7, 8, 9]
    assert mark["starts"] == [1, 4 + hold]
    assert mark["ends"] == [4, 7 + hold]
    assert mark["down"] == [2, 5]
    assert mark["turn"] == [7 + 2 * hold, 11 + 2 * hold]
    # The frame the page pauses on (ends + 1) is a held copy of the step's last.
    for k, end in enumerate(mark["ends"]):
        assert order[end + 1] == said["steps"][k] - 1


@needs_pil
def test_the_mark_line_is_written_once_and_refused_when_missing(tmp_path):
    shell = tmp_path / "shell.html"
    shell.write_text("<script>\n\tconst MARK = {}; // boot_mark.py\n\tconst STEPS = 1;\n</script>\n")
    boot_mark.write_mark(shell, {"fps": 24, "ends": [3]})
    assert shell.read_text().splitlines()[1] == '\tconst MARK = {"fps":24,"ends":[3]}; // boot_mark.py'
    bare = tmp_path / "bare.html"
    bare.write_text("<script>\n\tconst STEPS = 1;\n</script>\n")
    try:
        boot_mark.write_mark(bare, {"fps": 24})
    except SystemExit as refused:
        assert "no one MARK line" in str(refused)
    else:
        raise AssertionError("a shell with no MARK line was written to")
    assert "MARK" not in bare.read_text()


@needs_pil
def test_the_cut_holds_every_frame_and_is_even(tmp_path):
    frames = []
    for k, box in enumerate([(10, 20, 31, 41), (40, 12, 61, 50)]):
        image = Image.new("RGBA", (100, 80), (0, 0, 0, 0))
        image.paste((200, 30, 30, 255), box)
        frames.append(tmp_path / f"{k}.png")
        image.save(frames[-1])
    x0, y0, x1, y1 = boot_mark.box_of(frames)
    assert x0 <= 10 and y0 <= 12 and x1 >= 61 and y1 >= 50
    assert (x1 - x0) % 2 == 0 and (y1 - y0) % 2 == 0
    assert 0 <= x0 and 0 <= y0 and x1 <= 100 and y1 <= 80


@needs_pil
def test_the_edges_fade_to_nothing_and_the_middle_is_kept():
    mask = boot_mark.feather_mask((100, 80))
    assert mask.getpixel((0, 40)) == 0 and mask.getpixel((99, 40)) == 0
    assert mask.getpixel((50, 0)) == 0 and mask.getpixel((50, 79)) == 0
    assert mask.getpixel((50, 40)) == 255
    inner = boot_mark.FEATHER
    assert mask.getpixel((inner, inner)) == 255
    # A shadow at an alpha of a few, as Best's reaches the cut: none at the edge.
    shade = Image.new("RGBA", (100, 80), (0, 0, 0, 5))
    out = boot_mark.feathered(shade, mask)
    assert out.getpixel((0, 0))[3] == 0 and out.getpixel((50, 40))[3] == 5


def test_the_shell_reads_a_whole_build():
    mark = shell_mark()
    steps = len(mark["ends"])
    assert steps >= 2 and len(mark["starts"]) == steps and len(mark["down"]) == steps
    # The page pauses on frame 0 until the download begins: it is nothing.
    assert mark["starts"][0] >= 1
    for k in range(steps):
        assert mark["starts"][k] < mark["ends"][k]
        # Held frames after each step's end: the page pauses one after it.
        following = mark["starts"][k + 1] if k + 1 < steps else mark["turn"][0]
        assert following - mark["ends"][k] >= 2
    assert mark["down"] == sorted(mark["down"]) and mark["down"][-1] == mark["parts"] == 189
    assert mark["turn"][1] > mark["turn"][0] >= mark["ends"][-1]


def test_every_file_the_page_asks_for_is_there():
    text = SHELL.read_text()
    assert '"/img/boot/mark-" + (dark ? "dark" : "light") + "." + codec + ".mp4"' in text
    assert '"/img/boot/mark.webp"' in text
    for name in ["mark-dark.av1.mp4", "mark-dark.h264.mp4", "mark-light.av1.mp4", "mark-light.h264.mp4", "mark.webp"]:
        assert (BOOT / name).is_file(), f"web/img/boot/{name} (tools/site/boot_mark.py)"
    # The first screen's cost: the one video a visitor fetches stays small.
    for name in ["mark-dark.av1.mp4", "mark-light.av1.mp4"]:
        assert (BOOT / name).stat().st_size < 450_000, name


def test_the_expression_moves_each_frame_by_the_rests_before_it():
    if boot_mark is None:
        pytest.skip("boot_mark.py needs Pillow")
    said = boot_mark.rest_expression([1, 17], 512, 1000, "PTS")
    assert said == "PTS+1000*(gte(round(PTS/512)\\,1)+gte(round(PTS/512)\\,17))"


def frame_times(video: Path) -> list[float]:
    import shutil
    import subprocess
    if shutil.which("ffprobe") is None:
        pytest.skip("no ffprobe")
    said = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "frame=pts_time",
                           "-of", "csv=p=0", str(video)], capture_output=True, text=True, check=True).stdout
    return [float(line.strip(",")) for line in said.split()]


@pytest.mark.parametrize("name", ["mark-dark.av1.mp4", "mark-dark.h264.mp4", "mark-light.av1.mp4", "mark-light.h264.mp4"])
def test_each_video_rests_before_each_step_and_nowhere_else(name):
    # The frame before each step's first is held MARK's rest (s), so a step
    # played to its end waits there with nobody on the page's thread
    # (loadcount); every other frame is a frame long, the turn's too.
    mark = shell_mark()
    assert mark["rest"] >= 60
    times = frame_times(BOOT / name)
    assert len(times) == mark["turn"][1]
    frame = 1 / mark["fps"]
    rests = {start - 1 for start in mark["starts"]}
    for n in range(len(times) - 1):
        held = times[n + 1] - times[n]
        assert abs(held - (mark["rest"] if n in rests else frame)) < 0.002, (n, held)
