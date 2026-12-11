#!/usr/bin/env python3
"""The site's still pictures of the app, taken again from the real app as
tools/site/shots.jsonl sets each one up: one line a picture.

    tools/site/site_shots.py                  every picture, from a locked snapshot of HEAD
    tools/site/site_shots.py --only=ID,ID     just these
    tools/site/site_shots.py --snapshot=DIR   the app of that worktree, kept
    tools/site/site_shots.py --frames=DIR     encode a run's pictures already in DIR/raw
    tools/site/site_shots.py --out=DIR        the run's folder (raw pictures, before/after sheet)
    tools/site/site_shots.py --check          what is wrong, made nothing (docs_site --check says it too)
    tools/site/site_shots.py --stamp          record that every app picture was taken at the
                                              studio's layout as it is now (tools/site_shots.sh,
                                              after a whole run)

The owner, 2026-12-07: "comprehensively update the homepage and the rest of
the site anywhere screenshots and videos might be found". The home's and the
compare page's pictures had been taken by hand in October, each by a tool of
its own, and showed a studio long gone. So each is a line of shots.jsonl: its
id, the files it is served as ("out" with {w} for each of "sizes", WxH; a
size of another shape is cut from the middle, as CSS's cover does), and how
the app is set up for it, in the words of src/dev/docs_shots_probe.gd (which
takes it): a model, a menu command, keys, clicks, the window's size and its
"ratio" (2: a screen of two pixels a point). A new picture is a new line.

The pictures are taken on the GPU, a window each, as the docs' are, then
read here: a picture whose pixels are the ones tools/site/shots.lock says it
was made from (or differ from them by no more than a flicker, as
tools/docs_shots.py judges) is left as it is, so the same app makes the same
bytes; a changed one is written in every size, and its old and new files are
put side by side in the run's folder (sheet.png) to be looked at before they
are committed.

The home's loop and the compare page's clips are tools/site/hero_capture.py's
(its plans), the docs' pictures tools/docs_shots.py's; tools/site_shots.sh
runs all of them. --check fails when the studio's layout
(docs/STUDIO_LAYOUT.md, the drawn target every UI unit works to) is not the
one the pictures were last taken at (tools/site/shots.stamp): a frame that
changed and pictures that did not is how they went stale unseen.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import docs_shots  # noqa: E402

SCENES = ROOT / "tools/site/shots.jsonl"
LOCK = ROOT / "tools/site/shots.lock"
STAMP = ROOT / "tools/site/shots.stamp"
# The studio's layout, as drawn: a change to it is a change to every picture.
LAYOUT = "docs/STUDIO_LAYOUT.md"
# The clips' plans, each a page's videos (hero_capture.py).
PLANS = [ROOT / "tools/site/hero_capture.json", ROOT / "tools/site/compare_capture.json"]
QUALITY = 82
# What the probe is told of a scene; the rest is this file's.
OURS = {"out", "sizes", "shown", "about"}


def scenes() -> list[dict]:
    found = []
    for n, line in enumerate(SCENES.read_text(encoding="utf-8").splitlines(), 1):
        if line.strip() and not line.lstrip().startswith("#"):
            try:
                scene = json.loads(line)
            except json.JSONDecodeError as e:
                raise SystemExit(f"site_shots: {SCENES.name}:{n} is not one JSON object: {e}")
            scene["_line"] = n
            found.append(scene)
    return found


def size_of(words: str) -> tuple[int, int]:
    w, h = words.lower().split("x")
    return int(w), int(h)


def files(scene: dict) -> list[tuple[Path, tuple[int, int]]]:
    return [(ROOT / scene["out"].format(w=size_of(s)[0]), size_of(s)) for s in scene["sizes"]]


def clip_files() -> list[Path]:
    """Every file the clips' plans make: each cut's two codecs and its posters."""
    out = []
    for plan_path in PLANS:
        if not plan_path.exists():
            continue
        plan = json.loads(plan_path.read_text(encoding="utf-8"))
        home = plan_path.name == "hero_capture.json"
        into = ROOT / ("web/img/hero" if home else plan.get("into", "web/img"))
        named = plan.get("files", "studio-{cut}")
        # The home's loop once in each of the studio's languages too, for its
        # copies (hero_capture.py --lang, uxaudit9 #9).
        folders = [into] + ([into / p.stem for p in sorted((ROOT / "locale").glob("*.po"))] if home else [])
        for folder in folders:
            for cut, spec in plan["cuts"].items():
                stem = named.format(cut=cut)
                w = spec.get("out", [1440, 900])[0]
                out += [folder / f"{stem}.av1.mp4", folder / f"{stem}.h264.mp4", folder / f"{stem}-{w}.webp",
                        folder / f"{stem}-{w // 2}.webp"]
    return out


def lock() -> dict:
    made = {}
    for line in LOCK.read_text(encoding="utf-8").splitlines() if LOCK.exists() else []:
        if line.strip() and not line.startswith("#"):
            name, sha, w, h = line.split()
            made[name] = {"sha256": sha, "width": int(w), "height": int(h)}
    return made


def write_lock(made: dict) -> None:
    LOCK.write_text("# What each of the site's pictures (tools/site/shots.jsonl) was made from: id, sha256 of\n"
                    "# the window's pixels as cut, width, height. tools/site/site_shots.py writes this.\n"
                    + "".join(f"{k} {v['sha256']} {v['width']} {v['height']}\n" for k, v in sorted(made.items())),
                    encoding="utf-8")


def docs_chunks(most: int = 4) -> list[list[str]]:
    """The docs' pictures of the app, a page's at a time, at most [most] a
    run: each run of tools/docs_shots.py holds the GPU for its windows only."""
    pages: dict[str, list[str]] = {}
    for shot in docs_shots.shots():
        if shot.get("source") == "app":
            pages.setdefault(shot["page"], []).append(shot["id"])
    return [ids[n:n + most] for ids in pages.values() for n in range(0, len(ids), most)]


def layout_now() -> str:
    path = ROOT / LAYOUT
    return hashlib.sha256(path.read_bytes()).hexdigest()[:16] if path.exists() else "none"


# -- taking them ---------------------------------------------------------------------


def take(wanted: list[dict], raw: Path, given: Path | None) -> int:
    manifest = raw / "manifest.json"
    manifest.write_text(json.dumps({"shots": [
        {"source": "app", **{k: v for k, v in s.items() if k not in OURS and not k.startswith("_")}}
        for s in wanted]}, indent=1), encoding="utf-8")
    where, name = (given, "") if given else docs_shots.snapshot()
    try:
        cmd = ["bash", "tools/probe.sh", "docs_shots_probe", "--", f"--out={raw}", f"--manifest={manifest}"]
        return docs_shots.run(cmd, cwd=where)
    finally:
        if not given:
            docs_shots.retire(where, name)


def cover(picture, size: tuple[int, int]):
    """[picture] made [size], cut from its middle where its shape differs."""
    from PIL import Image
    w, h = size
    scale = max(w / picture.width, h / picture.height)
    big = picture.resize((max(w, round(picture.width * scale)), max(h, round(picture.height * scale))), Image.LANCZOS)
    x, y = (big.width - w) // 2, (big.height - h) // 2
    return big.crop((x, y, x + w, y + h))


def save(picture, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    kind = path.suffix.lower()
    if kind == ".webp":
        picture.save(path, "WEBP", quality=QUALITY, method=6)
    elif kind == ".avif":
        picture.save(path, "AVIF", quality=60)
    elif kind == ".png":
        picture.save(path, "PNG", optimize=True)
    else:
        raise SystemExit(f"site_shots: no way to write {path.name}")


def encode(wanted: list[dict], raw: Path, run_dir: Path) -> list[dict]:
    made = lock()
    told = []
    pairs = []
    for scene in wanted:
        sid = scene["id"]
        png = raw / f"{sid}.png"
        if not png.exists():
            said = raw / f"{sid}.json"
            why = json.loads(said.read_text()).get("why", "not taken") if said.exists() else "not taken"
            told.append({"id": sid, "what": "failed", "why": why})
            continue
        picture = docs_shots.pixels(png)
        sha = hashlib.sha256(f"{picture.width}x{picture.height}\n".encode() + picture.tobytes()).hexdigest()
        docs_shots.keep(picture, sha)
        record = made.get(sid, {})
        present = all(path.exists() for path, _ in files(scene))
        if present and (record.get("sha256") == sha or docs_shots.flickers(record.get("sha256", ""), picture)
                        is not None):
            told.append({"id": sid, "what": "same"})
            continue
        for path, size in files(scene):
            old = docs_shots.pixels(path) if path.exists() else None
            new = cover(picture, size)
            save(new, path)
            pairs.append((path, old, new))
        made[sid] = {"sha256": sha, "width": picture.width, "height": picture.height}
        told.append({"id": sid, "what": "changed" if record else "new",
                     "bytes": sum(p.stat().st_size for p, _ in files(scene))})
    write_lock(made)
    if pairs:
        sheet(pairs, run_dir / "sheet.png")
    return told


def sheet(pairs: list, out: Path) -> None:
    """Each changed file, its old picture beside its new, 480 wide each."""
    from PIL import Image, ImageDraw
    rows = []
    for path, old, new in pairs:
        cells = []
        for im in (old, new):
            if im is None:
                cells.append(Image.new("RGB", (480, 300), (40, 40, 40)))
            else:
                im = im.copy()
                im.thumbnail((480, 600))
                cells.append(im)
        h = max(c.height for c in cells) + 22
        row = Image.new("RGB", (980, h), (24, 24, 28))
        ImageDraw.Draw(row).text((6, 4), f"{path.relative_to(ROOT)}: before | after", fill=(230, 230, 230))
        row.paste(cells[0], (6, 20))
        row.paste(cells[1], (494, 20))
        rows.append(row)
    whole = Image.new("RGB", (980, sum(r.height for r in rows)), (24, 24, 28))
    y = 0
    for r in rows:
        whole.paste(r, (0, y))
        y += r.height
    out.parent.mkdir(parents=True, exist_ok=True)
    whole.save(out)
    print(f"site_shots: look at {out} before committing")


# -- checking ------------------------------------------------------------------------


def problems() -> list[str]:
    found = []
    seen = set()
    made = lock()
    for scene in scenes():
        where = f"tools/site/shots.jsonl:{scene['_line']}"
        sid = scene.get("id", "")
        if not docs_shots.ID.match(sid) or sid in seen:
            found.append(f"{where}: its id {sid!r} is not a new lower-case-and-dashes name")
        seen.add(sid)
        for key in ("out", "sizes", "setup", "shown"):
            if key not in scene:
                found.append(f"{where}: no {key}")
        if "out" not in scene or "sizes" not in scene:
            continue
        for path, size in files(scene):
            if not path.exists():
                found.append(f"{path.relative_to(ROOT)} is missing: tools/site/site_shots.py --only={sid}")
        if sid not in made:
            found.append(f"{sid} was never made: tools/site/site_shots.py --only={sid}")
        for page in scene.get("shown", []):
            text = (ROOT / page).read_text(encoding="utf-8") if (ROOT / page).exists() else ""
            if not any(path.name in text for path, _ in files(scene)):
                found.append(f"{page} shows none of {sid}'s files, as shots.jsonl says it does")
    for path in clip_files():
        if not path.exists():
            found.append(f"{path.relative_to(ROOT)} is missing: tools/site_shots.sh")
    stamp = STAMP.read_text(encoding="utf-8").split() if STAMP.exists() else []
    if not stamp or stamp[0] != layout_now():
        found.append(f"{LAYOUT} changed after the site's and the docs' pictures of the app were taken "
                     f"(tools/site/shots.stamp): run tools/site_shots.sh and commit what it makes")
    return found


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=(__doc__ or "").split("\n\n")[0])
    parser.add_argument("--only", default="")
    parser.add_argument("--snapshot", default="")
    parser.add_argument("--frames", default="")
    parser.add_argument("--out", default="")
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--stamp", action="store_true")
    parser.add_argument("--ids", action="store_true")
    parser.add_argument("--docs-chunks", action="store_true")
    parser.add_argument("--make-snapshot", action="store_true")
    parser.add_argument("--retire", default="")
    a = parser.parse_args(argv)
    # What tools/site_shots.sh asks for, one GPU window run at a time (the
    # box's one GPU is shared: a call holds it only for its own windows).
    if a.ids:
        print("\n".join(s["id"] for s in scenes()))
        return 0
    if a.docs_chunks:
        for chunk in docs_chunks():
            print(",".join(chunk))
        return 0
    if a.make_snapshot:
        where, _ = docs_shots.snapshot()
        print(where)
        return 0
    if a.retire:
        docs_shots.retire(Path(a.retire), Path(a.retire).name)
        return 0
    if a.check:
        found = problems()
        for line in found:
            print(f"site_shots: {line}")
        print(f"site_shots: {len(scenes())} picture(s) in tools/site/shots.jsonl, "
              + (f"{len(found)} problem(s)" if found else "each made, shown and of the studio as it is"))
        return 1 if found else 0
    if a.stamp:
        STAMP.write_text(f"{layout_now()}\n", encoding="utf-8")
        print(f"site_shots: the pictures are of {LAYOUT} {layout_now()}")
        return 0
    only = [s for s in a.only.split(",") if s]
    wanted = [s for s in scenes() if not only or s["id"] in only]
    unknown = sorted(set(only) - {s["id"] for s in wanted})
    if unknown:
        raise SystemExit(f"site_shots: no picture {', '.join(unknown)} in tools/site/shots.jsonl")
    run_dir = Path(a.frames or a.out).resolve() if (a.frames or a.out) else Path(tempfile.mkdtemp(prefix="site_shots."))
    raw = run_dir / "raw"
    raw.mkdir(parents=True, exist_ok=True)
    bad = 0
    if not a.frames:
        bad = take(wanted, raw, Path(a.snapshot).resolve() if a.snapshot else None)
    told = encode(wanted, raw, run_dir)
    for t in told:
        if t["what"] != "same":
            print(f"  {t['what']:8} {t['id']}" + (f": {t['why']}" if "why" in t else f", {t['bytes'] // 1000} KB"))
    counts = {k: sum(1 for t in told if t["what"] == k) for k in ("same", "changed", "new", "failed")}
    print(f"site_shots: {len(told)} picture(s): {counts['same']} the same, {counts['changed']} changed, "
          f"{counts['new']} new, {counts['failed']} failed; the run is in {run_dir}")
    return 1 if bad or counts["failed"] else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
