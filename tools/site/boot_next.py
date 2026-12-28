#!/usr/bin/env python3
"""The loading wall's next step, laid again and again while the start holds the page.

    python3 tools/site/boot_next.py [--boot=web/img/boot] [--shell=src/boot/shell.html]

A phone's first start holds the page's thread for 16-55 s at a time (the
engine's start and the scripts' compile, then the studio's window made in
one task). The page can neither write nor steer the mark's video then, so it
rested on a held frame and nothing on the page moved but the breathing words
(phonehold, 2026-12-28). What the compositor still draws without that thread
is a transform or an opacity animation on a layer of its own. So for each
step of the build after the first this writes the parts that step brings, as
the video shows them home, on nothing: the step's held frame against the one
before it, the pixels that changed, their small holes closed (a stud over a
stud of its colour is the same pixel in both). The page lays that picture
over the video, coming down from above and fading, in a loop, while the video
rests on the step before: the next step being laid, never staying, so the
mark never claims a step the start has not reached (bootWall.next in
src/boot/shell.html).

Made from the committed videos (tools/site/boot_mark.py), so they always
agree with them: next-light-K.webp from the light one, drawn over the light
page; next-dark-K.webp from the dark one. One picture a step, fetched only as
the start comes near it. Exits 1 on anything missing.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageChops, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
# A channel's change under this is the codec's, not a part's.
NOISE = 12
# Holes up to this many pixels across are closed: a stud seen through.
CLOSE = 7
QUALITY = 62


def shell_mark(shell: Path) -> dict:
    found = re.findall(r"^\tconst MARK = (.*); // boot_mark\.py$", shell.read_text(), re.M)
    if len(found) != 1:
        raise SystemExit(f"boot_next: {shell} has no one MARK line (tools/site/boot_mark.py writes it)")
    return json.loads(found[0])


def next_parts(before: Image.Image, after: Image.Image) -> Image.Image:
    """AFTER (RGB) where it differs from BEFORE, on nothing (RGBA)."""
    diff = ImageChops.difference(after, before)
    red, green, blue = diff.split()
    most = ImageChops.lighter(ImageChops.lighter(red, green), blue)
    mask = most.point(lambda v: 0 if v < NOISE else min(255, (v - NOISE) * 12))
    mask = mask.filter(ImageFilter.MaxFilter(CLOSE)).filter(ImageFilter.MinFilter(CLOSE))
    mask = mask.filter(ImageFilter.GaussianBlur(0.8))
    out = after.convert("RGBA")
    out.putalpha(mask)
    return out


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--boot", default=str(ROOT / "web/img/boot"))
    parser.add_argument("--shell", default=str(ROOT / "src/boot/shell.html"))
    args = parser.parse_args()
    boot = Path(args.boot)
    mark = shell_mark(Path(args.shell))
    ends = mark["ends"]
    total = 0
    for theme in ("light", "dark"):
        video = boot / f"mark-{theme}.h264.mp4"
        if not video.is_file():
            print(f"boot_next: {video} is missing (tools/site/boot_mark.py)", file=sys.stderr)
            return 1
        with tempfile.TemporaryDirectory() as tmp:
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(video), str(Path(tmp) / "f%04d.png")],
                           check=True, stdin=subprocess.DEVNULL)

            def frame(n: int) -> Image.Image:
                # ffmpeg counts from 1, the page's MARK from 0.
                with Image.open(Path(tmp) / f"f{n + 1:04d}.png") as image:
                    return image.convert("RGB")

            for k in range(1, len(ends)):
                path = boot / f"next-{theme}-{k}.webp"
                next_parts(frame(ends[k - 1]), frame(ends[k])).save(path, "WEBP", quality=QUALITY, alpha_quality=70,
                                                                     method=6)
                total += path.stat().st_size
    print(f"boot_next: {2 * (len(ends) - 1)} pictures in {boot}, {round(total / 1024)} KB in all")
    return 0


if __name__ == "__main__":
    sys.exit(main())
