#!/usr/bin/env python3
"""The pictures of the example models, made once and shipped with the app.

    heavy python3 tools/model_pictures.py           every example's picture
    heavy python3 tools/model_pictures.py car tree  just these
    python3 tools/model_pictures.py --check         what is missing or left over

File › Open's cards (src/ui/open_dialog.gd) show each example with its
picture. Drawn in the app on the person's own machine, a ten-thousand-brick
tower took long enough that the dialog stood with blank cards (the lead,
uxfixB 12-08: "a blank card reads as broken"), and on the web each one
waited for its parts to come first. So each example under models/ has its
picture at assets/ui/models/<name>.png, drawn here by the app's own drawer
(`godot --headless --thumbnail`, ModelThumbnail: the corner view on a clear
ground), SIZE pixels square, and imported lossy (a WebP in the pack, a few
kilobytes each). A new example without its picture fails --check, which the
suite runs (tests/test_model_pictures.py).
"""
from __future__ import annotations

import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MODELS = ROOT / "models"
PICTURES = ROOT / "assets" / "ui" / "models"
SIZE = 256
# Not an example: the designer's own scratch model (export_presets leaves it out).
NOT_EXAMPLES = {"design"}
# Imported lossy: a picture on a card, never drawn bigger than it is.
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=1
compress/high_quality=false
compress/lossy_quality=0.8
mipmaps/generate=false
process/fix_alpha_border=true
process/premult_alpha=false
detect_3d/compress_to=0
"""


sys.path.insert(0, str(Path(__file__).resolve().parent))
import probe_watch  # noqa: E402

def examples() -> list[str]:
    return sorted(p.stem for p in MODELS.glob("*.ldr") if p.stem not in NOT_EXAMPLES)


def problems() -> list[str]:
    said = []
    wanted = set(examples())
    for name in sorted(wanted):
        if not (PICTURES / f"{name}.png").is_file():
            said.append(f"models/{name}.ldr has no picture: run heavy python3 tools/model_pictures.py {name}")
    for picture in sorted(PICTURES.glob("*.png")) if PICTURES.is_dir() else []:
        if picture.stem not in wanted:
            said.append(f"{picture.relative_to(ROOT)} is no example's picture: delete it")
    return said


def make(names: list[str]) -> int:
    godot = shutil.which("godot")
    if not godot:
        print("model_pictures: no godot on PATH", file=sys.stderr)
        return 2
    PICTURES.mkdir(parents=True, exist_ok=True)
    failed = 0
    for name in names:
        out = PICTURES / f"{name}.png"
        # Under the probes' watchdog (tools/probe_watch.py), as every tool that runs godot is: a run that
        # spins or falls silent is ended, not left holding the box.
        done = subprocess.run([*probe_watch.command(f"model_pictures {name}"), godot, "--headless", "--path", str(ROOT), "--thumbnail",
                               f"models/{name}.ldr", str(out), str(SIZE)],
                              cwd=ROOT, capture_output=True, text=True, timeout=600)
        line = [l for l in (done.stdout + done.stderr).splitlines() if l.startswith("thumbnail")]
        print(line[-1] if line else f"{name}: exit {done.returncode}")
        if done.returncode != 0 or not out.is_file():
            failed += 1
            continue
        imported = out.with_suffix(".png.import")
        if not imported.is_file():
            imported.write_text(IMPORT)
    return 1 if failed else 0


def main(argv: list[str]) -> int:
    if "--check" in argv:
        said = problems()
        for line in said:
            print(f"model_pictures: {line}")
        if not said:
            print(f"model_pictures: every example has its picture ({len(examples())})")
        return 1 if said else 0
    names = [a for a in argv if not a.startswith("-")] or examples()
    unknown = [n for n in names if n not in examples()]
    if unknown:
        print(f"model_pictures: no example called {', '.join(unknown)}", file=sys.stderr)
        return 2
    return make(names)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
