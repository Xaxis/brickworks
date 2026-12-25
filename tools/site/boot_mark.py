#!/usr/bin/env python3
"""The web app's loading wall: our mark built in real parts, as Best draws it.

    python3 tools/site/boot_mark.py --frames=DIR [--out=web/img/boot] [--shell=src/boot/shell.html]

DIR is what src/dev/boot_mark_probe.gd wrote (one render on the GPU):

    ~/.claude/claude-core/bin/gpu xvfb-run -a godot --path . --resolution 1280x800 \\
        --script src/dev/boot_mark_probe.gd -- --pictures=DIR

its frames, path traced on nothing, and frames.json. From them this makes
(bootbricks, 2026-11-29; src/boot/shell.html's head says how the page uses them):

  mark-dark.av1.mp4, mark-dark.h264.mp4    the frames on black, which the page
                                           screens over its dark ground
  mark-light.av1.mp4, mark-light.h264.mp4  on white, multiplied over its light one
  mark.webp                                the mark whole, on nothing, for somebody
                                           who asked for less motion or to save
                                           data, and where a video will not play

A browser fetches one video (its theme's, in the first codec it plays) and
never the still unless it needs it. An MP4 has no alpha, so the ground is
put in: black screened over the page's near-black, and white multiplied
over its near-white, leave the page's own ground, its glow included, and
the plastic as Best drew it (the light theme keeps the contact shadow).

The video opens on one frame of nothing (BLANK), where the page waits until
the download has begun: the first part comes down from above, and the first
render frame has it in the air. Each step's last frame is held HOLD frames
more, so the page can pause the build between steps, as the download
allows, without a part in the air.
Every frame is cut to the box every frame's mark fits, with FEATHER pixels
more round it, and its alpha is taken to nothing over those pixels: Best's
contact shadow reaches past any box at an alpha of a few in 255, and cut
there it left the video's rectangle a shade darker than the light page
(two or three levels, seen on the 390 light picture).

The frame before each step's first (BLANK before the first, the step
before laid before the others) is then held REST_S seconds rather than a
frame, its timestamps moved and nothing encoded again (rest_videos; ffmpeg's
setts): a rest in the file itself. A step played to its end waits there on
its own, the page's thread held or not, and goes on only once the page
seeks past the rest, as the start allows (loadcount, 2026-12-25: without
them the video played on through the engine's start to the mark whole and
turning, past what the start had reached). The turn has none.

    python3 tools/site/boot_mark.py --rest-only [--out=web/img/boot]

gives videos made before that their rests (a video that has them already is
left as it is).

The frames' timeline is written into the shell's MARK line (between its
"boot_mark.py" markers), so the page knows where each step ends and how
many parts are down then, and how long each rest is. Exits 1 on anything
missing.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageChops

HOLD = 4
BLANK = -1
# How long the frame before each step is held, in seconds: longer than any
# stretch the start holds the page's thread (a slow phone's compile is
# about 30 s).
REST_S = 300
FEATHER = 16
ROOT = Path(__file__).resolve().parents[2]


def box_of(frames: list[Path]) -> tuple[int, int, int, int]:
    """The box (x0, y0, x1, y1) every frame's visible pixels fit, even-sided."""
    x0 = y0 = 10 ** 9
    x1 = y1 = -1
    size = None
    for path in frames:
        with Image.open(path) as image:
            size = image.size
            alpha = image.getchannel("A").point(lambda a: 255 if a > 6 else 0)
            got = alpha.getbbox()
        if got:
            x0, y0 = min(x0, got[0]), min(y0, got[1])
            x1, y1 = max(x1, got[2]), max(y1, got[3])
    if size is None or x1 < 0:
        raise SystemExit("boot_mark: no frame has anything in it")
    pad = 6 + FEATHER
    x0, y0 = max(0, x0 - pad), max(0, y0 - pad)
    x1, y1 = min(size[0], x1 + pad), min(size[1], y1 + pad)
    if (x1 - x0) % 2:
        x1 = x1 - 1 if x1 == size[0] else x1 + 1
    if (y1 - y0) % 2:
        y1 = y1 - 1 if y1 == size[1] else y1 + 1
    return x0, y0, x1, y1


def feather_mask(size: tuple[int, int]) -> Image.Image:
    """An L mask of SIZE: 255 inside, falling to 0 over FEATHER pixels to each edge."""
    w, h = size

    def ramp(n: int) -> list[int]:
        return [round(255 * min(1.0, min(i, n - 1 - i) / FEATHER)) for i in range(n)]

    across = Image.new("L", (w, 1))
    across.putdata(ramp(w))
    down = Image.new("L", (1, h))
    down.putdata(ramp(h))
    return ImageChops.darker(across.resize((w, h), Image.NEAREST), down.resize((w, h), Image.NEAREST))


def feathered(image: Image.Image, mask: Image.Image) -> Image.Image:
    """IMAGE (RGBA) with its alpha taken to nothing at its edges by MASK."""
    image = image.convert("RGBA")
    image.putalpha(ImageChops.multiply(image.getchannel("A"), mask))
    return image


def timeline(said: dict) -> tuple[list[int], dict]:
    """The render's frame for each frame of the video (BLANK for nothing), and
    the page's MARK."""
    steps = [int(s) for s in said["steps"]]
    down = [int(d) for d in said["down"]]
    order: list[int] = [BLANK]
    starts, ends, counts = [], [], []
    begin = 0
    for end in steps:
        starts.append(len(order))
        order.extend(range(begin, end))
        last = end - 1
        ends.append(len(order))
        counts.append(down[last] if last < len(down) else int(said["parts"]))
        order.extend([last] * HOLD)
        begin = end
    turn_from = len(order)
    order.extend(range(int(said["turn_from"]), int(said["turn_from"]) + int(said["turn"])))
    mark = {"fps": int(said["fps"]), "starts": starts, "ends": ends, "down": counts,
            "turn": [turn_from, len(order)], "parts": int(said["parts"])}
    return order, mark


def encode(seq: Path, fps: int, ground: str, size: tuple[int, int], out: Path, codec: str, key: int) -> None:
    """One video of the frames on GROUND, with a key frame at KEY (the turn's
    first), so the page's seek there (the app up, the turn again) decodes
    from it rather than from the first frame."""
    w, h = size
    graph = f"color=c={ground}:s={w}x{h}:r={fps}[g];[g][0:v]overlay=shortest=1:format=auto,format=yuv420p"
    common = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-framerate", str(fps),
              "-i", str(seq / "%05d.png"), "-filter_complex", graph, "-an"]
    if codec == "av1":
        # SVT-AV1 takes no forced key frame (ffmpeg 6.1): its interval is the turn's start.
        args = ["-c:v", "libsvtav1", "-preset", "4", "-crf", "40", "-g", str(key),
                "-svtav1-params", "tune=0"]
    else:
        args = ["-c:v", "libx264", "-preset", "veryslow", "-crf", "27", "-profile:v", "main",
                "-tune", "animation", "-g", "9999", "-force_key_frames", f"expr:eq(n,{key})"]
    subprocess.run(common + args + ["-movflags", "+faststart", str(out)], check=True,
                   stdin=subprocess.DEVNULL, env={**os.environ, "SVT_LOG": "1"})


def rest_expression(starts: list[int], per_frame: int, extra: int, stamp: str) -> str:
    """A setts expression moving [stamp] (PTS or DTS) on by [extra] ticks for
    each step whose first frame is at or before the frame it stamps."""
    frame = f"round({stamp}/{per_frame})"
    rests = "+".join(f"gte({frame}\\,{start})" for start in starts)
    return f"{stamp}+{extra}*({rests})"


def stream_time_base(video: Path) -> tuple[int, int]:
    said = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=time_base",
                           "-of", "csv=p=0", str(video)], capture_output=True, text=True, check=True,
                          stdin=subprocess.DEVNULL).stdout.strip()
    num, den = said.split("/")
    return int(num), int(den)


def duration_of(video: Path) -> float:
    said = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(video)],
                          capture_output=True, text=True, check=True, stdin=subprocess.DEVNULL).stdout.strip()
    return float(said)


def rest_videos(video: Path, mark: dict, rest: float = REST_S) -> bool:
    """VIDEO given a rest of REST seconds on the frame before each step's
    first, in place, its frames as they were. False when it has them already."""
    fps = int(mark["fps"])
    frames = int(mark["turn"][1])
    if duration_of(video) > frames / fps + rest / 2:
        return False
    num, den = stream_time_base(video)
    per_frame = round(den / (num * fps))
    extra = round((rest * fps - 1) * per_frame)
    starts = [int(s) for s in mark["starts"]]
    bsf = (f"setts=pts={rest_expression(starts, per_frame, extra, 'PTS')}"
           f":dts={rest_expression(starts, per_frame, extra, 'DTS')}")
    moved = video.with_suffix(".rested.mp4")
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(video), "-c", "copy",
                    "-bsf:v", bsf, "-movflags", "+faststart", str(moved)], check=True, stdin=subprocess.DEVNULL)
    moved.replace(video)
    return True


def read_mark(shell: Path) -> dict:
    found = re.findall(r"^\tconst MARK = (.*); // boot_mark\.py$", shell.read_text(), re.M)
    if len(found) != 1:
        raise SystemExit(f"boot_mark: {shell} has no one MARK line to read")
    return json.loads(found[0])


def keys_of(video: Path) -> list[int]:
    """The frames of VIDEO that are key frames."""
    said = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v", "-show_entries", "frame=key_frame",
                           "-of", "csv=p=0", str(video)], capture_output=True, text=True, check=True,
                          stdin=subprocess.DEVNULL).stdout.split()
    return [n for n, flag in enumerate(said) if flag.startswith("1")]


def write_mark(shell: Path, mark: dict) -> None:
    text = shell.read_text()
    line = "\tconst MARK = " + json.dumps(mark, separators=(",", ":")) + "; // boot_mark.py"
    new, count = re.subn(r"^\tconst MARK = .*; // boot_mark\.py$", lambda _m: line, text, flags=re.M)
    if count != 1:
        raise SystemExit(f"boot_mark: {shell} has no one MARK line to write")
    shell.write_text(new)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--frames")
    parser.add_argument("--out", default=str(ROOT / "web/img/boot"))
    parser.add_argument("--shell", default=str(ROOT / "src/boot/shell.html"))
    parser.add_argument("--rest-only", action="store_true", help="give the videos in --out their rests, nothing else")
    args = parser.parse_args()
    if args.rest_only:
        mark = read_mark(Path(args.shell))
        for theme in ("dark", "light"):
            for codec in ("av1", "h264"):
                video = Path(args.out) / f"mark-{theme}.{codec}.mp4"
                done = rest_videos(video, mark)
                print(f"boot_mark: {video} {'given its rests' if done else 'has its rests already'}")
        mark["rest"] = REST_S
        write_mark(Path(args.shell), mark)
        return 0
    if not args.frames:
        parser.error("--frames is needed (or --rest-only)")
    frames_dir = Path(args.frames)
    said = json.loads((frames_dir / "frames.json").read_text())
    total = int(said["turn_from"]) + int(said["turn"])
    frames = [frames_dir / f"{n:04d}.png" for n in range(total)]
    missing = [f.name for f in frames if not f.exists()]
    if missing:
        print(f"boot_mark: {len(missing)} frames missing, the first {missing[:3]}", file=sys.stderr)
        return 1
    order, mark = timeline(said)
    x0, y0, x1, y1 = box_of(frames)
    size = (x1 - x0, y1 - y0)
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    mask = feather_mask(size)
    with tempfile.TemporaryDirectory() as tmp:
        seq = Path(tmp)
        cut: dict[int, Path] = {}
        for k, n in enumerate(order):
            if n not in cut:
                cut[n] = seq / f"cut{n:04d}.png"
                if n == BLANK:
                    Image.new("RGBA", size, (0, 0, 0, 0)).save(cut[n])
                else:
                    with Image.open(frames[n]) as image:
                        feathered(image.crop((x0, y0, x1, y1)), mask).save(cut[n])
            (seq / f"{k:05d}.png").symlink_to(cut[n])
        for ground, theme in (("black", "dark"), ("white", "light")):
            for codec in ("av1", "h264"):
                video = out / f"mark-{theme}.{codec}.mp4"
                encode(seq, mark["fps"], ground, size, video, codec, mark["turn"][0])
                rest_videos(video, mark)
                keys = keys_of(video)
                if mark["turn"][0] not in keys:
                    print(f"boot_mark: {video.name} has no key frame at the turn's start ({mark['turn'][0]}): "
                          f"its key frames are {keys}", file=sys.stderr)
        with Image.open(frames[int(said["turn_from"])]) as whole:
            feathered(whole.crop((x0, y0, x1, y1)), mask).save(out / "mark.webp", "WEBP", quality=82, method=6,
                                                               alpha_quality=90)
    mark["size"] = list(size)
    mark["rest"] = REST_S
    write_mark(Path(args.shell), mark)
    for name in sorted(p.name for p in out.iterdir()):
        print(f"boot_mark: {out / name} {round((out / name).stat().st_size / 1024)} KB")
    print(f"boot_mark: {len(order)} frames of {size[0]}x{size[1]} at {mark['fps']} a second, "
          f"{len(mark['ends'])} steps, the turn from {mark['turn'][0]}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
