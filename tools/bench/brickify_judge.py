#!/usr/bin/env python3
"""Brickify judged by the picture (snot21): which of two builds is the better LEGO® version of its model.

Rounds seventeen to twenty held Brickify to two proxies, the share of the show face laid in
another colour and the share of steep sides turned, and on the milk truck, the toy car and
Smithsonian-2 the two could not both hold. Both stand for what a person sees. This asks that
directly: Claude, on the subscription through Claude Code with the Read tool and nothing else
(judge.call), is shown the model's own render (src/dev/judge_views.gd draws it in the build's
frame, by the same camera) beside two builds, front and corner, and asked which is the better
LEGO version of the model: its colours where they are, its shape, its smoothness.

Every verdict is its own sample (photoreal16): the three pictures under fresh random names in a
fresh folder outside any checkout, the builds' order drawn at random, the folder taken away
after. Each model is asked `draws` times. A label's score is the share of verdicts that prefer
it: the mean over models of each model's share, with photoreal's bootstrap 95% interval over
models and verdicts. Run an arm against itself (A/A, two labels on byte-identical pictures)
for the judge's own noise: its interval is the floor a real difference has to clear.

A model both builds lay part for part alike is not a difference, and judging it only draws the
judge's noise: Spot, laid alike and drawn to the same pixels, drew 10, 5, 5, 3 and 6 of 16
over five judgings (snot29), so a round was refused on a model it never touched. Given each
build's lay (--a-laid, --b-laid: brickify_bench.gd's OUT folders), such a model is "same" and
not asked; only the models laid otherwise are judged, and with --aa each of those is also asked
against itself (B against B, the same draws, shuffled in with the rest), its own A/A: the share
the changed models need to reach.

    tools/bench/brickify_judge.py ask --source DIR --a LABEL=DIR --b LABEL=DIR --name NAME
        [--a-laid RUN --b-laid RUN [--aa]] [--draws 8] [--only m1,m2] [--jobs 8] [--model opus]
        [--seed 1] --out DIR
        DIR/judge_NAME.json: every verdict and the scores; a table printed
    tools/bench/brickify_judge.py score FILE ... [--a-laid RUN --b-laid RUN]
        the scores again from judge_NAME.json files, their verdicts together; with the lays,
        the verdicts on models laid alike set aside, as ask would not have asked them

The source DIR holds MODEL_source_front.png and MODEL_source_corner.png, each label's DIR
MODEL_front.png and MODEL_corner.png (judge_views.gd's names). A RUN holds MODEL/MODEL/STUDS/
ARM.json or MODEL/STUDS/ARM.json, each with the build's "placed" parts.
"""

from __future__ import annotations

import argparse
import hashlib
import io
import json
import random
import shutil
import statistics
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from bench import judge  # noqa: E402
from bench.photoreal import _fresh, interval  # noqa: E402

PROMPT_VERSION = 1
VIEWS = ("front", "corner")
# Each picture the judge opens: the two views side by side, as one JPEG at 92.
HALF = 800
# The framings each build is drawn at (framing): a verdict takes two different ones, each the
# picture at SCALE of its square, placed in the slack.
FRAMINGS = 4
SCALE = 0.93
# The fewest verdicts of 16 a judged model may draw (6 of 16) before it is asked again.
FLOOR = 6 / 16

SCHEMA: dict = {
    "type": "object",
    "properties": {
        "looked_at": {"type": "array", "items": {"type": "string"},
                      "description": "the file name of every picture you opened"},
        "better": {"type": "string", "enum": ["A", "B"]},
        "confidence": {"type": "integer", "minimum": 50, "maximum": 100},
        "reason": {"type": "string"},
        "faults_a": {"type": "array", "items": {"type": "string"}},
        "faults_b": {"type": "array", "items": {"type": "string"}},
    },
    "required": ["looked_at", "better", "confidence", "reason", "faults_a", "faults_b"],
}


def prompt(model: Path, a: Path, b: Path) -> str:
    return "\n".join([
        "You are shown three pictures. The first is a 3D model. The other two, A and B, are two "
        "LEGO® versions of that model, each built from real LEGO bricks, plates, slopes and tiles "
        "by a different method. Each picture shows its subject from the front (left half) and "
        "from a corner (right half), by the same camera.",
        "",
        "Open all three pictures with the Read tool before you answer.",
        f"  the model: {model}",
        f"  A: {a}",
        f"  B: {b}",
        "",
        "Which is the better LEGO version of this model? Judge it as a person who wants the model "
        "built in LEGO would: its colours where the model has them (a part in a colour the model "
        "does not have there is a fault, at a glance), its shape (the model's outline and features, "
        "nothing missing, no hole or slot the model lacks), and its smoothness (smooth where the "
        "model is smooth, no needless stair steps or studs on a face the model shows smooth). "
        "The two may differ only in a few places: look closely. The order means nothing. You "
        "must choose one.",
        "",
        "Reply with only the JSON object the schema asks for: better (A or B), confidence (50 a "
        "pure guess, 100 certain), reason (one or two sentences naming what decides it), faults_a "
        "and faults_b (short phrases, each one place where that version is worse than the model), "
        "and looked_at (the file names you opened).",
    ])


def _jpeg(image: Image.Image) -> bytes:
    held = io.BytesIO()
    image.save(held, format="JPEG", quality=92)
    return held.getvalue()


def framing(draw: int, view: int) -> tuple[float, float, float]:
    """A draw's framing of one view: its scale (1 the whole square) and where in the slack it
    sits (0..1 across, 0..1 down). Draw 0, and the model's own picture, in the middle. A
    rasterised build draws the same bytes every time, and two byte-identical builds asked side
    by side are told apart by their places alone (the judge says "a guess" and picks A, both
    orders): no noise to set a floor by. Each verdict is shown its two builds at two different
    draws, so even a build against itself is two pictures. One scale for all: drawn smaller,
    a build was called "shorter and narrower" than the model."""
    if draw == 0:
        return SCALE, 0.5, 0.5
    rng = random.Random(draw * 7919 + view)
    return SCALE, rng.random(), rng.random()


def sheet(paths: list[Path], draw: int = 0) -> bytes:
    """The views side by side, each HALF square, as the judge is shown them, framed by `draw`."""
    out = Image.new("RGB", (HALF * len(paths), HALF), "white")
    for n, path in enumerate(paths):
        image = Image.open(path).convert("RGB").resize((HALF, HALF), Image.LANCZOS)
        scale, across, down = framing(draw, n)
        if scale < 1.0:
            size = round(HALF * scale)
            small = image.resize((size, size), Image.LANCZOS)
            image = Image.new("RGB", (HALF, HALF), image.getpixel((0, 0)))
            image.paste(small, (round((HALF - size) * across), round((HALF - size) * down)))
        out.paste(image, (n * HALF, 0))
    return _jpeg(out)


def _labelled(given: str) -> tuple[str, Path]:
    label, _, where = given.partition("=")
    return label, Path(where)


def models_in(source: Path, dirs: list[Path], only: list[str] | None) -> list[str]:
    found = []
    for path in sorted(source.glob("*_source_front.png")):
        model = path.name[: -len("_source_front.png")]
        if only and model not in only:
            continue
        if all((d / f"{model}_{v}.png").exists() for d in dirs for v in VIEWS) \
                and (source / f"{model}_source_corner.png").exists():
            found.append(model)
    return found


def lay(run: Path, model: str) -> dict[str, list[str]] | None:
    """A model's lay in a brickify_bench.gd OUT folder: each STUDS/ARM.json's parts, sorted, by its
    path under the model's folder (RUN/MODEL/MODEL, or RUN/MODEL); None where it has none."""
    root = run / model / model if (run / model / model).is_dir() else run / model
    found: dict[str, list[str]] = {}
    for path in sorted(root.glob("*/*.json")):
        try:
            data = json.loads(path.read_text())
        except (OSError, ValueError):
            continue
        if isinstance(data, dict) and isinstance(data.get("placed"), list):
            found[path.relative_to(root).as_posix()] = sorted(json.dumps(p) for p in data["placed"])
    return found or None


def laid_alike(a_run: Path, b_run: Path, model: str) -> bool:
    """Whether both runs lay the model part for part the same: the same sizes and arms, each with
    the same parts in the same places, colours and turns. A model either run lacks is not."""
    a = lay(a_run, model)
    return a is not None and a == lay(b_run, model)


def _ask_in(where: Path, model: Path, first: Path, second: Path, judge_model: str) -> dict:
    text = prompt(model, first, second)
    error = ""
    for _attempt in (1, 2):
        try:
            reply, seconds = judge.call(text, where, [where], model=judge_model, schema=SCHEMA)
        except Exception as failed:  # noqa: BLE001
            error = str(failed)
            continue
        if reply.get("is_error"):
            error = str(reply.get("result"))[:200]
            continue
        found = reply.get("structured_output")
        if not isinstance(found, dict):
            try:
                found = judge._object(str(reply.get("result", "")))
            except ValueError as failed:
                error = str(failed)
                continue
        pick = str(found.get("better", "")).strip().upper()[:1]
        if pick not in ("A", "B"):
            error = f"no A or B: {found.get('better')!r}"
            continue
        return {"picked": pick, "confidence": max(50, min(100, int(found.get("confidence", 50)))),
                "reason": " ".join(str(found.get("reason", "")).split()),
                "faults_a": [str(t) for t in found.get("faults_a", [])],
                "faults_b": [str(t) for t in found.get("faults_b", [])],
                "looked_at": found.get("looked_at", []), "seconds": round(seconds, 1),
                "model": ", ".join(sorted((reply.get("modelUsage") or {}).keys())) or judge_model}
    return {"error": error}


def twin_of(label: str) -> str:
    """The second label of a build asked against itself (its A/A)."""
    return f"{label} again"


def ask(source: Path, a: tuple[str, Path], b: tuple[str, Path], name: str, draws: int,
        only: list[str] | None, jobs: int, judge_model: str, seed: int, out: Path,
        a_laid: Path | None = None, b_laid: Path | None = None, aa: bool = False) -> int:
    out.mkdir(parents=True, exist_ok=True)
    masters = out / "masters"
    masters.mkdir(exist_ok=True)
    (masters / ".gdignore").touch()
    models = models_in(source, [a[1], b[1]], only)
    if not models:
        print("no model has every picture")
        return 1
    alike = {m: laid_alike(a_laid, b_laid, m) for m in models} if a_laid and b_laid else {}
    judged = [m for m in models if not alike.get(m)]
    twin = twin_of(b[0])
    pictures: dict = {}
    same: dict = {}
    for model in judged:
        pictures[model] = {"source": sheet([source / f"{model}_source_{v}.png" for v in VIEWS])}
        for label, where in (a, b):
            for draw in range(FRAMINGS):
                pictures[model][(label, draw)] = sheet([where / f"{model}_{v}.png" for v in VIEWS], draw)
        same[model] = pictures[model][(a[0], 0)] == pictures[model][(b[0], 0)]
        for data in pictures[model].values():
            (masters / f"{hashlib.sha256(data).hexdigest()[:12]}.jpg").write_bytes(data)
        if aa:
            for draw in range(FRAMINGS):
                pictures[model][(twin, draw)] = pictures[model][(b[0], draw)]
    pairs = [("arm", a[0], b[0])] + ([("aa", b[0], twin)] if aa else [])
    asks = []
    for model in judged:
        for kind, one, two in pairs:
            # Each model's draws its own, from the seed and its name, so a model is asked
            # alike whichever others are judged with it. Each order half the draws; each
            # verdict's two builds at two different framings (framing).
            rng = random.Random(f"{seed}/{model}/{kind}")
            orders = [True, False] * (draws // 2) + ([rng.random() < 0.5] if draws % 2 else [])
            for one_first in orders:
                asks.append((kind, model, one, two, one_first, *rng.sample(range(FRAMINGS), 2)))
    # All of them shuffled together, the A/A among the rest: the judge as it is that hour.
    random.Random(seed).shuffle(asks)

    def run(item: tuple) -> dict:
        kind, model, label_one, label_two, one_first, draw_one, draw_two = item
        one, two = ((label_one, draw_one), (label_two, draw_two)) if one_first \
            else ((label_two, draw_two), (label_one, draw_one))
        data = pictures[model]
        model_pic, first, second = _fresh([data["source"], data[one], data[two]])
        try:
            answer = _ask_in(model_pic.parent, model_pic, first, second, judge_model)
        finally:
            shutil.rmtree(model_pic.parent, ignore_errors=True)
        verdict = {"kind": kind, "shot": model, "first": one[0], "second": two[0],
                   "framings": [one[1], two[1]], **answer}
        if "error" not in answer:
            verdict["preferred"] = one[0] if answer["picked"] == "A" else two[0]
        return verdict

    with ThreadPoolExecutor(max_workers=jobs) as threads:
        asked = list(threads.map(run, asks))
    verdicts = [v for v in asked if v["kind"] == "arm"]
    aa_verdicts = [v for v in asked if v["kind"] == "aa"]
    record = {"name": name, "prompt": PROMPT_VERSION, "model": judge_model, "draws": draws,
              "a": [a[0], str(a[1])], "b": [b[0], str(b[1])], "source": str(source),
              "laid": [str(a_laid), str(b_laid)] if alike else [],
              "unchanged": sorted(m for m in models if alike.get(m)),
              "pictures": {m: {(k if isinstance(k, str) else f"{k[0]}/{k[1]}"):
                               hashlib.sha256(v).hexdigest()[:12] for k, v in p.items()}
                           for m, p in pictures.items()},
              "same": same, "verdicts": verdicts, "twin": twin if aa else "", "aa_verdicts": aa_verdicts}
    record["scores"] = score(verdicts, a[0], b[0], same)
    record["aa_scores"] = score(aa_verdicts, b[0], twin) if aa else {}
    (out / f"judge_{name}.json").write_text(json.dumps(record, indent=1, ensure_ascii=False))
    errors = sum("error" in v for v in asked)
    print(table(record["scores"], record["aa_scores"], record["unchanged"])
          + (f"\n({errors} without a verdict)" if errors else ""))
    return 0


def score(verdicts: list[dict], a: str, b: str, same: dict | None = None) -> dict:
    """The share of verdicts preferring a over b: each model's, with a 95% interval over its
    verdicts, and the mean over models, with photoreal's interval over models and verdicts. A
    model whose two builds are byte for byte the same picture is counted ("same") and kept."""
    groups: dict[str, dict[str, list[float]]] = {}
    for v in verdicts:
        if "error" in v or v.get("shot") is None:
            continue
        groups.setdefault(v["shot"], {}).setdefault("pair", []).append(1.0 if v["preferred"] == a else 0.0)
    out: dict = {"a": a, "b": b, "models": {}, "all": interval(groups) if groups else {}}
    for model, g in sorted(groups.items()):
        one = interval({model: g})
        out["models"][model] = {**one, "same": bool((same or {}).get(model)),
                                "confidence": round(statistics.fmean(
                                    v["confidence"] for v in verdicts
                                    if v.get("shot") == model and "error" not in v), 1)}
    return out


def table(scores: dict, aa: dict | None = None, unchanged: list[str] | tuple = ()) -> str:
    """The scores as a table: each judged model's share (and its own A/A's where asked), the
    models laid alike and not judged, the share over the judged ones against their A/A, and
    those under FLOOR."""
    def span(row: dict) -> str:
        return f"{row['mean']:.3f} ({row['low']:.3f} .. {row['high']:.3f})" if row else "-"
    own = (aa or {}).get("models", {})
    lines = [f"share preferring {scores['a']} over {scores['b']}",
             f"{'model':16s} {'verdicts':>8s}  share, 95%" + ("                    A/A, 95%" if own else "")]
    for model, row in scores["models"].items():
        lines.append(f"{model:16s} {row['verdicts']:8d}  {span(row)}"
                     + (f"  {span(own.get(model, {}))}" if own else "")
                     + ("  (one picture)" if row.get("same") else "")
                     + ("  UNDER 6 of 16" if row["mean"] < FLOOR - 1e-9 else ""))
    if unchanged:
        lines.append(f"same, not judged ({len(unchanged)}, laid part for part as {scores['b']}): "
                     + ", ".join(unchanged))
    lines.append(f"{'all judged':16s} {scores['all'].get('verdicts', 0):8d}  {span(scores['all'])}"
                 + (f"  A/A {span(aa['all'])}" if aa and aa.get("all") else ""))
    if aa and aa.get("all") and scores.get("all"):
        lines.append(f"at or above its A/A: {'yes' if scores['all']['mean'] >= aa['all']['mean'] else 'no'}")
    return "\n".join(lines)


def score_files(paths: list[Path], a_laid: Path | None = None, b_laid: Path | None = None) -> int:
    records = [json.loads(p.read_text()) for p in paths]
    a, b = records[0]["a"][0], records[0]["b"][0]
    verdicts = [v for r in records for v in r["verdicts"]]
    aa_verdicts = [v for r in records for v in r.get("aa_verdicts", [])]
    unchanged = sorted({m for r in records for m in r.get("unchanged", [])})
    if a_laid and b_laid:
        shots = sorted({v["shot"] for v in verdicts + aa_verdicts})
        unchanged = sorted(set(unchanged) | {m for m in shots if laid_alike(a_laid, b_laid, m)})
        verdicts = [v for v in verdicts if v["shot"] not in unchanged]
        aa_verdicts = [v for v in aa_verdicts if v["shot"] not in unchanged]
    same: dict = {}
    for r in records:
        same.update(r.get("same", {}))
    twin = next((r["twin"] for r in records if r.get("twin")), twin_of(b))
    print(table(score(verdicts, a, b, same), score(aa_verdicts, b, twin) if aa_verdicts else None,
                unchanged))
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    k = sub.add_parser("ask")
    k.add_argument("--source", type=Path, required=True)
    k.add_argument("--a", required=True, help="LABEL=DIR")
    k.add_argument("--b", required=True, help="LABEL=DIR")
    k.add_argument("--name", required=True)
    k.add_argument("--draws", type=int, default=8)
    k.add_argument("--only", default="")
    k.add_argument("--jobs", type=int, default=8)
    k.add_argument("--model", default="opus")
    k.add_argument("--seed", type=int, default=1)
    k.add_argument("--out", type=Path, required=True)
    k.add_argument("--a-laid", type=Path, help="A's brickify_bench.gd OUT folder")
    k.add_argument("--b-laid", type=Path, help="B's brickify_bench.gd OUT folder")
    k.add_argument("--aa", action="store_true", help="each judged model also against itself, B and B")
    s = sub.add_parser("score")
    s.add_argument("files", nargs="+", type=Path)
    s.add_argument("--a-laid", type=Path)
    s.add_argument("--b-laid", type=Path)
    args = parser.parse_args()
    if bool(args.a_laid) != bool(args.b_laid):
        parser.error("--a-laid and --b-laid go together")
    if args.command == "ask":
        if args.aa and not args.a_laid:
            parser.error("--aa judges the models laid otherwise: give --a-laid and --b-laid")
        return ask(args.source, _labelled(args.a), _labelled(args.b), args.name, args.draws,
                   [m for m in args.only.split(",") if m] or None, args.jobs, args.model, args.seed,
                   args.out, args.a_laid, args.b_laid, args.aa)
    return score_files(args.files, args.a_laid, args.b_laid)


if __name__ == "__main__":
    raise SystemExit(main())
