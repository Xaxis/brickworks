#!/usr/bin/env python3
"""Would it go on a LEGO® fan site's front page? A build judged blind in a lineup of real ones.

    python3 tools/bench/showcase_gate.py judge --ours PICTURE --refs DIR --key NAME --kind "WORDS" \
        [--trials 6] [--jobs 3] [--out DIR] [--model opus] [--seed N]
    python3 tools/bench/showcase_gate.py summary --out DIR [--key NAME]

The bar is docs/showcase/BAR.md (owner, 2026-11-30: the builds we share must not suck). Billbuilds'
six passed a pairwise judge "12/12" against renders of old sets and still read boxy and amateur
beside a good fan MOC, so the references here are real photographs of good builds of the same
subject and size (top fan MOCs and official sets, kept in DIR/NN.jpg with DIR/CREDITS.txt).

Each trial is one lineup: our picture, every reference, and one reference a second time (its
byte-identical twin), each under a fresh random name, shuffled, alone in a fresh folder outside any
checkout (the photoreal16 pattern: a name kept across trials repeats one draw of the judge). The
judge (Claude Code on the subscription, Read only, bench/judge.call) ranks every picture from the
one it would most put on the front page to the least, and says yes or no for each, judging the
build's design only: some pictures are photographs and some renders.

A picture's share in a trial is the fraction of the other pictures ranked below it. Over the
trials: ours (our mean share), refs (the references' mean share, the twin's second copy left out),
aa (the judge's own spread: the mean |share| gap between the twins), above (the trials that ranked
ours above every official set of the lineup, DIR/CREDITS.txt's "official set" lines), and yes (the
share of trials that said yes to ours). Two tiers (gatefix, 2026-11-30; docs/showcase/BAR.md):

- LISTED: ours >= refs - aa, and above the official sets in a majority of the trials. It may be
  in the gallery, once the lead has looked (GATE.txt's line: PASS).
- FEATURED: LISTED, and the judge's "front page" yes in at least half the trials. Only such a
  build may be the week's pick, today's featured model or the first build of the home's feed
  (GATE.txt's line: PASS FEATURED; api/_showcase.js).

Every verdict is kept in OUT/KEY/trial-N.json and read back on a rerun, so a stopped judging asks
only what is missing; the answer is OUT/KEY/verdict.json (its tier: "FEATURED", "LISTED" or null)
and one line on stdout.
"""

from __future__ import annotations

import argparse
import io
import json
import random
import secrets
import shutil
import statistics
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from bench import judge  # noqa: E402

LONG_SIDE = 1024

SCHEMA: dict = {
    "type": "object",
    "properties": {
        "ranking": {"type": "array", "items": {"type": "string"},
                    "description": "every picture's file name, the one you would most put on the front page first"},
        "verdicts": {"type": "array", "items": {"type": "object", "properties": {
            "file": {"type": "string"},
            "front_page": {"type": "boolean"},
            "score": {"type": "integer", "minimum": 1, "maximum": 10},
            "reason": {"type": "string"}},
            "required": ["file", "front_page", "score", "reason"]}},
        "looked_at": {"type": "array", "items": {"type": "string"}},
    },
    "required": ["ranking", "verdicts", "looked_at"],
}


def jpeg(path: Path) -> bytes:
    """A picture as the judge is shown it: RGB, its long side LONG_SIDE at most, JPEG at 90."""
    with Image.open(path) as image:
        image = image.convert("RGB")
        scale = LONG_SIDE / max(image.size)
        if scale < 1:
            image = image.resize((round(image.width * scale), round(image.height * scale)),
                                 Image.Resampling.LANCZOS)
        held = io.BytesIO()
        image.save(held, format="JPEG", quality=90)
        return held.getvalue()


def _root() -> Path:
    """The system's temporary folder, never a checkout: Claude Code puts a checkout's branch and
    newest commits into the judge's context (photoreal16)."""
    root = Path(tempfile.gettempdir()).resolve()
    if any((folder / ".git").exists() for folder in (root, *root.parents)):
        raise SystemExit(f"the judge's folders would sit in a checkout ({root}): set TMPDIR outside one")
    return root


def prompt(kind: str, names: list[str]) -> str:
    return "\n".join([
        "You are the editor of a LEGO® fan website choosing builds for its front page, the way a "
        "Rebrickable or Flickr staff pick, or a feature on The Brothers Brick, is chosen. Below are "
        f"{len(names)} pictures of LEGO builds of the same kind of subject: {kind}.",
        "",
        "Open every picture with the Read tool before you answer:",
        *[f"  {name}" for name in names],
        "",
        "Judge only the build itself, its design: the silhouette and proportions read from across a "
        "room; shaping (curves, slopes, wedges, angles, studs-not-on-top work where a set designer "
        "would use it, never a staircase of bricks where it should be smooth); colour blocking; "
        "detail at the right scale (texture and greebling that read as material and machinery, "
        "never random clutter or confetti of small bits); a finished, polished, deliberate look; "
        "creativity. Some pictures are photographs and some are computer renders, and the "
        "backgrounds, lighting and framing differ: ignore all of that and judge the build. Two "
        "pictures may show the same build; judge each on its own.",
        "",
        "Rank every picture from the build you would most want on the front page to the least, "
        "and for each say front_page (true if it is good enough to be featured on a LEGO fan "
        "site's front page, false if not), a score from 1 to 10, and one sentence naming what you "
        "see that decides it. Reply with only the JSON object the schema asks for: ranking (every "
        "file name, best first), verdicts (one per picture), looked_at (the file names you opened).",
    ])


def _ask(kind: str, lineup: list[tuple[str, bytes]], model: str) -> dict:
    """One trial: the lineup under fresh names, in its own fresh folder, taken away afterwards."""
    folder = Path(tempfile.mkdtemp(prefix="", dir=_root()))
    try:
        named = []
        for who, data in lineup:
            path = folder / f"{secrets.token_hex(5)}.jpg"
            path.write_bytes(data)
            named.append((who, path))
        text = prompt(kind, [str(path) for _, path in named])
        by_name = {path.name: who for who, path in named}
        error = ""
        for _attempt in (1, 2, 3):
            try:
                reply, seconds = judge.call(text, folder, [folder], model=model, schema=SCHEMA)
            except Exception as failed:  # noqa: BLE001
                error = str(failed)[:300]
                continue
            if reply.get("is_error"):
                error = str(reply.get("result"))[:300]
                continue
            found = reply.get("structured_output")
            if not isinstance(found, dict):
                try:
                    found = judge._object(str(reply.get("result", "")))
                except ValueError as failed:
                    error = str(failed)
                    continue
            ranking = [Path(str(name)).name for name in found.get("ranking", [])]
            if sorted(ranking) != sorted(by_name):
                error = f"the ranking is not every picture once: {ranking}"
                continue
            verdicts = {}
            for one in found.get("verdicts", []):
                name = Path(str(one.get("file", ""))).name
                if name in by_name:
                    verdicts[by_name[name]] = {"front_page": bool(one.get("front_page")),
                                               "score": int(one.get("score", 0)),
                                               "reason": " ".join(str(one.get("reason", "")).split())}
            if set(verdicts) != set(by_name.values()):
                error = "a verdict is missing"
                continue
            order = [by_name[name] for name in ranking]
            last = len(order) - 1
            shares = {who: (last - place) / last for place, who in enumerate(order)}
            return {"order": order, "shares": shares, "verdicts": verdicts, "seconds": round(seconds, 1),
                    "looked_at": len(found.get("looked_at", [])),
                    "model": ", ".join(sorted((reply.get("modelUsage") or {}).keys())) or model}
        return {"error": error}
    finally:
        shutil.rmtree(folder, ignore_errors=True)


def officials(refs: Path) -> list[str]:
    """The references that are official sets, by their lineup names (ref:NN.jpg): CREDITS.txt's lines
    "NN.jpg | official set ..." (a MOC's line says MOC)."""
    credits = refs / "CREDITS.txt"
    if not credits.is_file():
        return []
    found = []
    for row in credits.read_text(encoding="utf-8").splitlines():
        name, _, what = row.partition("|")
        if what.strip().lower().startswith("official set"):
            found.append(f"ref:{name.strip()}")
    return found


def references(refs: Path) -> list[Path]:
    found = sorted(p for p in refs.iterdir() if p.suffix.lower() in (".jpg", ".jpeg", ".png", ".webp"))
    if len(found) < 3:
        raise SystemExit(f"showcase_gate: {refs} holds {len(found)} references; the bar asks 3 to 5")
    return found


def lineup_for(trial: int, seed: int, ours: bytes, refs: list[tuple[str, bytes]]) -> list[tuple[str, bytes]]:
    """Trial N's lineup: ours, every reference, and a twin of one reference, shuffled by seed and N."""
    pick = random.Random(f"{seed}:{trial}")
    twin_of = pick.choice(refs)
    lineup = [("ours", ours), *refs, (f"twin:{twin_of[0]}", twin_of[1])]
    pick.shuffle(lineup)
    return lineup


def score(trials: list[dict], official: list[str] | None = None) -> dict:
    """The gate's numbers over the trials that answered, and the tier they earn ([official]: the
    references that are official sets, by lineup name)."""
    good = [t for t in trials if "shares" in t]
    if not good:
        return {"trials": 0, "passed": False, "tier": None, "why": "no trial answered"}
    ours = [t["shares"]["ours"] for t in good]
    refs, gaps, scores_ours, scores_refs = [], [], [], []
    for t in good:
        shares = t["shares"]
        twin = next(who for who in shares if who.startswith("twin:"))
        first = twin.split(":", 1)[1]
        gaps.append(abs(shares[twin] - shares[first]))
        refs.append(statistics.mean(v for who, v in shares.items() if who.startswith("ref:")))
        scores_ours.append(t["verdicts"]["ours"]["score"])
        scores_refs.append(statistics.mean(v["score"] for who, v in t["verdicts"].items() if who.startswith("ref:")))
    yes = sum(1 for t in good if t["verdicts"]["ours"]["front_page"]) / len(good)
    refs_yes = statistics.mean(
        sum(1 for who, v in t["verdicts"].items() if who.startswith("ref:") and v["front_page"])
        / sum(1 for who in t["verdicts"] if who.startswith("ref:")) for t in good)
    out = {"trials": len(good), "ours": round(statistics.mean(ours), 3), "refs": round(statistics.mean(refs), 3),
           "aa": round(statistics.mean(gaps), 3), "yes": round(yes, 3), "refs_yes": round(refs_yes, 3),
           "score_ours": round(statistics.mean(scores_ours), 2), "score_refs": round(statistics.mean(scores_refs), 2),
           "places": [t["order"].index("ours") + 1 for t in good], "of": len(good[0]["order"])}
    out["bar"] = round(out["refs"] - out["aa"], 3)
    # Above every official set in a trial: ranked before each of them (a twin is a second copy, not counted).
    sets = [who for who in official or [] if all(who in t["order"] for t in good)]
    out["officials"] = len(sets)
    out["above_official"] = sum(1 for t in good if sets
                                and all(t["order"].index("ours") < t["order"].index(who) for who in sets))
    out["share_passed"] = out["ours"] >= out["bar"]
    above = out["above_official"] * 2 > len(good)
    out["passed"] = out["share_passed"] and above
    out["tier"] = ("FEATURED" if out["yes"] >= 0.5 else "LISTED") if out["passed"] else None
    if not out["passed"]:
        out["why"] = "; ".join(why for why, failed in (
            (f"share {out['ours']:.2f} under the bar {out['bar']:.2f}", not out["share_passed"]),
            ("no official set among the references (CREDITS.txt)" if not sets
             else f"above the official sets in {out['above_official']} of {len(good)} trials, not most", not above))
            if failed)
    return out


def judge_one(args: argparse.Namespace) -> int:
    out = Path(args.out) / args.key
    out.mkdir(parents=True, exist_ok=True)
    refs = [(f"ref:{p.name}", jpeg(p)) for p in references(Path(args.refs))]
    ours = jpeg(Path(args.ours))
    (out / "ours.jpg").write_bytes(ours)
    meta = {"key": args.key, "kind": args.kind, "ours": str(Path(args.ours).resolve()),
            "refs": str(Path(args.refs).resolve()), "references": [who for who, _ in refs],
            "official": officials(Path(args.refs)), "seed": args.seed, "model": args.model}
    (out / "meta.json").write_text(json.dumps(meta, indent=1))
    todo = [n for n in range(1, args.trials + 1) if not (out / f"trial-{n}.json").exists()]

    def run(n: int) -> None:
        got = _ask(args.kind, lineup_for(n, args.seed, ours, refs), args.model)
        if "error" in got:
            print(f"  {args.key} trial {n}: {got['error']}", flush=True)
            return
        (out / f"trial-{n}.json").write_text(json.dumps(got, indent=1))
        print(f"  {args.key} trial {n}: ours {got['order'].index('ours') + 1} of {len(got['order'])}, "
              f"front page {'yes' if got['verdicts']['ours']['front_page'] else 'no'}: "
              f"{got['verdicts']['ours']['reason'][:160]}", flush=True)

    with ThreadPoolExecutor(max_workers=max(1, args.jobs)) as pool:
        list(pool.map(run, todo))
    return report(out)


def report(out: Path) -> int:
    trials = [json.loads(p.read_text()) for p in sorted(out.glob("trial-*.json"))]
    meta = json.loads((out / "meta.json").read_text()) if (out / "meta.json").is_file() else {}
    # A judging made before the tiers kept no official list: its references' CREDITS.txt says.
    official = meta.get("official")
    if official is None and meta.get("refs") and Path(meta["refs"]).is_dir():
        official = officials(Path(meta["refs"]))
    got = score(trials, official or [])
    got["key"] = out.name
    (out / "verdict.json").write_text(json.dumps(got, indent=1))
    print(line(got))
    return 0 if got.get("passed") else 1


def line(got: dict) -> str:
    if not got.get("trials"):
        return f"{got.get('key')}: no trials"
    verdict = {"FEATURED": "PASS FEATURED", "LISTED": "PASS"}.get(got.get("tier"), "FAIL")
    return (f"{got['key']}: {verdict} ours {got['ours']:.3f} vs refs {got['refs']:.3f}"
            f" - aa {got['aa']:.3f} = bar {got['bar']:.3f}; above the official sets in {got['above_official']}"
            f" of {got['trials']}; front page yes {got['yes']:.2f} (refs {got['refs_yes']:.2f});"
            f" score {got['score_ours']} vs {got['score_refs']}; places {got['places']} of {got['of']};"
            f" {got['trials']} trials" + (f"; {got['why']}" if got.get("why") else ""))


def summary(args: argparse.Namespace) -> int:
    root = Path(args.out)
    keys = [args.key] if args.key else sorted(p.name for p in root.iterdir() if (p / "meta.json").exists())
    for key in keys:
        report(root / key)
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="what", required=True)
    one = sub.add_parser("judge")
    one.add_argument("--ours", required=True)
    one.add_argument("--refs", required=True)
    one.add_argument("--key", required=True)
    one.add_argument("--kind", required=True)
    one.add_argument("--trials", type=int, default=6)
    one.add_argument("--jobs", type=int, default=3)
    one.add_argument("--out", default="bench/results/showcase-2026-11-30/gate")
    one.add_argument("--model", default="opus")
    one.add_argument("--seed", type=int, default=1130)
    two = sub.add_parser("summary")
    two.add_argument("--out", default="bench/results/showcase-2026-11-30/gate")
    two.add_argument("--key")
    args = parser.parse_args()
    return judge_one(args) if args.what == "judge" else summary(args)


if __name__ == "__main__":
    sys.exit(main())
