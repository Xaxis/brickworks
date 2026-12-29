#!/usr/bin/env python3
"""Where the hours go between a unit's finished work and brickworks.diy.

    landing_times.py [--from rel-m520] [--to rel-m549] [--weeks 2026-12-15,2026-12-22,2026-12-30]
                     [--transcripts PATH...] [--queue-cache FILE] [--json]

It reads only what the box already keeps, and says for each release from FROM
to TO the units it carried and, for each, the gaps:

    queued -> merged -> staged -> train start -> main -> live

- queued: the lead's merge queue, q/nNNN_name.line (its mtime). The queue
  lived in /tmp until the power cut of 2026-12-28, so before that it is read
  from the session transcripts that wrote those lines (--transcripts, slow:
  it reads every line; --queue-cache keeps what they said), else left blank.
- merged: when origin/pre261 first held the unit's merge (this clone's reflog
  of it: every push to it is made from here).
- staged: when train.sh stage wrote the release's spec (TAG.train/branch), or
  the first line of the attempt before, whichever is earlier; never before the
  unit merged (a branch moved on after staging carries what merged since).
- train start: when the train began its merge (TAG.train/tip is written then).
- main: when origin/main first held the release's tip (its reflog).
- live: when the deploy that made brickworks.diy serve it ended (TAG_prod.log),
  else when the train wrote its result live.

Then the median of each gap over the units of the releases that went live in
each week (--weeks: the edges, UTC dates), and which gap holds most of the
hours. The release spec is looked for in release-out, its archive/ and
~/brickworks-archive/release-out.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import re
import statistics
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GAPS = ("queued", "merged", "staged", "start", "main", "live")
GAP_NAMES = ("queued>merged", "merged>staged", "staged>start", "start>main", "main>live")


def git(repo: Path, *args: str) -> str:
    return subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True).stdout


def common_root(repo: Path) -> Path:
    d = git(repo, "rev-parse", "--path-format=absolute", "--git-common-dir").strip()
    return Path(d).parent if d else repo


def reflog(repo: Path, ref: str) -> list[tuple[int, str]]:
    """[(epoch, sha)], oldest first: when this clone first saw REF at each sha."""
    out = git(repo, "log", "-g", "--date=unix", "--format=%H %gd", ref)
    seen = []
    for line in out.splitlines():
        m = re.match(r"([0-9a-f]{40}) \S+@\{(\d+)\}", line)
        if m:
            seen.append((int(m.group(2)), m.group(1)))
    seen.sort()
    return seen


def first_seen(repo: Path, ref: str, first_parent: bool) -> dict[str, int]:
    """Each commit REF came to hold, and when it first did (its reflog)."""
    when: dict[str, int] = {}
    prev = None
    for t, sha in reflog(repo, ref):
        args = ["rev-list"] + (["--first-parent"] if first_parent else []) + [sha]
        if prev:
            args += ["^" + prev]
        elif first_parent:
            args += ["--max-count=400"]
        else:
            args += ["--max-count=4000"]
        for c in git(repo, *args).split():
            when.setdefault(c, t)
        prev = sha
    return when


def spec_dirs(ro: Path) -> list[Path]:
    return [d for d in (ro, ro / "archive", Path.home() / "brickworks-archive" / "release-out") if d.is_dir()]


def find(dirs: list[Path], name: str) -> Path | None:
    for d in dirs:
        p = d / name
        if p.exists():
            return p
    return None


def mtime(p: Path | None) -> int | None:
    return int(p.stat().st_mtime) if p and p.exists() else None


def first_line_time(p: Path | None) -> int | None:
    """The first "HH:MM:SSZ TAG: ..." line's time, dated by the file's mtime (an
    attempt takes under a day)."""
    if not p or not p.exists():
        return None
    end = p.stat().st_mtime
    for line in p.read_text(errors="replace").splitlines():
        m = re.match(r"(\d\d):(\d\d):(\d\d)Z ", line)
        if not m:
            continue
        day = dt.datetime.fromtimestamp(end, dt.timezone.utc).replace(
            hour=int(m.group(1)), minute=int(m.group(2)), second=int(m.group(3)), microsecond=0)
        if day.timestamp() > end + 60:
            day -= dt.timedelta(days=1)
        return int(day.timestamp())
    return None


def read(p: Path | None) -> str:
    try:
        return p.read_text(errors="replace").strip() if p else ""
    except OSError:
        return ""


# --- the queue ---

LINE_WRITE = re.compile(r">\s*[\"']?[^\s;|&\"']*q/(n\d+_[A-Za-z0-9_-]+)\.line")
LINE_TEXT = re.compile(r"([A-Za-z0-9_-]+)\|([0-9a-f]{7,40})\|[^|]*\|(?:[^|']*/\|)?(Merge[^'\"\n]*)")


def queue_from_dir(q: Path) -> dict[str, dict]:
    items = {}
    for p in sorted(q.glob("n*.line")):
        text = read(p)
        parts = text.split("|")
        title = parts[-1] if parts and parts[-1].startswith("Merge") else ""
        items[p.stem] = {"queued": mtime(p), "sha": parts[1] if len(parts) > 1 else "", "title": title,
                         "from": "q/"}
    return items


def queue_from_transcripts(paths: list[Path]) -> dict[str, dict]:
    """The first write of each q/nNNN_name.line in the sessions' transcripts."""
    items: dict[str, dict] = {}
    files: list[Path] = []
    for p in paths:
        files += sorted(p.rglob("*.jsonl")) if p.is_dir() else [p]
    for f in files:
        with open(f, "rb") as fh:
            for raw in fh:
                if b".line" not in raw or b"tool_use" not in raw:
                    continue
                try:
                    obj = json.loads(raw)
                except ValueError:
                    continue
                msg = obj.get("message") or {}
                content = msg.get("content") if isinstance(msg, dict) else None
                if not isinstance(content, list):
                    continue
                stamp = obj.get("timestamp")
                if not stamp:
                    continue
                t = int(dt.datetime.fromisoformat(stamp.replace("Z", "+00:00")).timestamp())
                for c in content:
                    if not isinstance(c, dict) or c.get("type") != "tool_use":
                        continue
                    inp = c.get("input") or {}
                    cmd = inp.get("command") or ""
                    if not cmd and str(inp.get("file_path", "")).endswith(".line"):
                        cmd = "> " + inp["file_path"] + " " + str(inp.get("content", ""))
                    for m in LINE_WRITE.finditer(cmd):
                        name = m.group(1)
                        if name in items and items[name]["queued"] <= t:
                            continue
                        sha = title = ""
                        lt = LINE_TEXT.search(cmd[:m.start()] + cmd[m.end():]) if "|" in cmd else None
                        if lt:
                            sha, title = lt.group(2), lt.group(3).strip()
                        items[name] = {"queued": t, "sha": sha, "title": title, "from": "transcript"}
    return items


# --- the releases ---

def release(dirs: list[Path], tag: str, main_seen: dict[str, int]) -> dict | None:
    spec = find(dirs, tag + ".train")
    if not spec:
        return None
    tip = read(spec / "tip")
    staged = mtime(spec / "branch")
    prev_first = first_line_time(find(dirs, tag + "_train.prev.out"))
    if prev_first and staged and prev_first < staged:
        staged = prev_first
    lead = find(dirs, tag + "_lead.out")
    live = None
    if lead and "SHIP: deploy: brickworks.diy serves" in read(lead):
        live = mtime(find(dirs, tag + "_prod.log")) or mtime(lead)
    result = read(spec / "result")
    if live is None and result == "live":
        live = mtime(spec / "result")
    out = read(find(dirs, tag + "_train.out")) + "\n" + read(find(dirs, tag + "_train.prev.out"))
    return {
        "tag": tag, "tip": tip, "branch": read(spec / "branch"), "title": read(spec / "title"),
        "lane": read(spec / "lane").split(":")[0], "result": result,
        "staged": staged, "start": mtime(spec / "tip") if tip else None,
        "main": main_seen.get(tip) if tip else None, "live": live,
        "reships": out.count(": reships "), "held": bool(re.search(r": held before ", out)),
        # When it ended, live or not: what a release staged after it waited for.
        "ended": live or (mtime(spec / "result") if result else None),
    }


def units_of(repo: Path, tip: str, prev_tip: str | None, pre_seen: dict[str, int], queue: dict[str, dict]) -> list:
    if not tip:
        return []
    args = ["log", "--first-parent", "--merges", "--format=%H %P%x09%ct%x09%s", tip]
    if prev_tip:
        args.append("^" + prev_tip)
    else:
        args += ["--max-count=20"]
    by_sha = {}
    by_title = {}
    for name, q in queue.items():
        if q.get("sha"):
            by_sha.setdefault(q["sha"][:7], []).append(name)
        if q.get("title"):
            by_title.setdefault(q["title"], []).append(name)
    units = []
    for line in git(repo, *args).splitlines():
        head, ct, subject = line.split("\t", 2)
        shas = head.split()
        merge, parents = shas[0], shas[1:]
        unit = parents[1] if len(parents) > 1 else ""
        title = subject.strip()
        names = by_sha.get(unit[:7]) or by_title.get(title) or []
        # Several queue items for one sha (requeued): the first queued.
        name = min(names, key=lambda n: queue[n]["queued"]) if names else ""
        if not name:
            refs = git(repo, "for-each-ref", "--points-at", unit, "--format=%(refname:short)", "refs/heads").split()
            name = (refs[0] if refs else "") or "?"
        kind = "mainback" if re.match(r"Merge (main|branch 'main'|remote-tracking branch 'origin/main')", title) \
            or "Merge main into" in title or name.startswith(("mainback", "rel-m")) or re.search(r"_mainback", name) \
            else "unit"
        u_done = git(repo, "log", "-1", "--format=%ct", unit).strip() if unit else ""
        units.append({
            "name": name, "kind": kind, "merge": merge[:9], "unit": unit[:9], "title": title,
            "done": int(u_done) if u_done else None,
            "queued": queue[name]["queued"] if name in queue else None,
            "queued_from": queue[name]["from"] if name in queue else "",
            "merged": pre_seen.get(merge),
        })
    units.reverse()
    return units


def fill(rel: dict, u: dict) -> dict:
    """The unit's six moments, each never before the one before it (a branch
    moved on after staging carries a unit staged when it merged)."""
    t = {"queued": u["queued"], "merged": u["merged"], "staged": rel["staged"], "start": rel["start"],
         "main": rel["main"], "live": rel["live"]}
    if t["staged"] is not None and t["merged"] is not None and t["staged"] < t["merged"]:
        t["staged"] = t["merged"]
    if t["start"] is not None and t["staged"] is not None and t["start"] < t["staged"]:
        t["start"] = t["staged"]
    return t


def gaps(t: dict) -> dict:
    g = {}
    for a, b, name in zip(GAPS, GAPS[1:], GAP_NAMES):
        g[name] = (t[b] - t[a]) / 3600 if t[a] is not None and t[b] is not None else None
    first = t["queued"] if t["queued"] is not None else t["merged"]
    g["total"] = (t["live"] - first) / 3600 if first is not None and t["live"] is not None else None
    return g


def hm(t: int | None) -> str:
    return dt.datetime.fromtimestamp(t, dt.timezone.utc).strftime("%m-%d %H:%M") if t else "-"


def h(x: float | None) -> str:
    return "-" if x is None else ("%.1f" % x)


def median(xs: list) -> float | None:
    xs = [x for x in xs if x is not None]
    return statistics.median(xs) if xs else None


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--repo", default=str(ROOT))
    ap.add_argument("--release-out", default=None)
    ap.add_argument("--queue", default=None, help="the merge queue's folder (q/)")
    ap.add_argument("--from", dest="first", default="rel-m520")
    ap.add_argument("--to", dest="last", default="rel-m549")
    ap.add_argument("--weeks", default="2026-12-15,2026-12-22,2026-12-30")
    ap.add_argument("--transcripts", nargs="*", default=[])
    ap.add_argument("--queue-cache", default=None)
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--table-from", default=None, help="print units only from this tag (medians use all)")
    a = ap.parse_args(argv)
    repo = common_root(Path(a.repo))
    ro = Path(a.release_out or os.environ.get("RELEASE_OUT") or repo / "bench/results/release-out")
    qdir = Path(a.queue or repo / "bench/results/lead-2026-11-05/q")
    queue: dict[str, dict] = {}
    if a.queue_cache and Path(a.queue_cache).exists() and not a.transcripts:
        queue.update(json.loads(Path(a.queue_cache).read_text()))
    if a.transcripts:
        queue.update(queue_from_transcripts([Path(p) for p in a.transcripts]))
        if a.queue_cache:
            Path(a.queue_cache).write_text(json.dumps(queue, indent=0, sort_keys=True))
    if qdir.is_dir():
        for name, item in queue_from_dir(qdir).items():
            # The file's own time where it was rewritten after: the first write is the queueing.
            if name in queue and queue[name]["queued"] and item["queued"] and queue[name]["queued"] < item["queued"]:
                item["queued"] = queue[name]["queued"]
            queue[name] = item
    pre_seen = first_seen(repo, "refs/remotes/origin/pre261", True)
    main_seen = first_seen(repo, "refs/remotes/origin/main", False)
    dirs = spec_dirs(ro)
    m1 = re.match(r"(.*?)(\d+)$", a.first)
    m2 = re.match(r"(.*?)(\d+)$", a.last)
    if not m1 or not m2:
        print("landing_times: --from and --to are tags like rel-m520", file=sys.stderr)
        return 2
    prefix = m1.group(1)
    rels = []
    prev_tip = None
    prev = release(dirs, "%s%d" % (prefix, int(m1.group(2)) - 1), main_seen)
    if prev:
        prev_tip = prev["tip"] or None
    for n in range(int(m1.group(2)), int(m2.group(2)) + 1):
        rel = release(dirs, "%s%d" % (prefix, n), main_seen)
        if not rel:
            continue
        rel["units"] = units_of(repo, rel["tip"], prev_tip, pre_seen, queue) if rel["tip"] else []
        rels.append(rel)
        if rel["tip"] and rel["result"] == "live":
            prev_tip = rel["tip"]
    # A unit's first staging and train start are its first release's, even one
    # that stopped: rel-m536 staged its units at 14:08Z and held 7 hours on
    # probes, and rel-m537 shipped them restaged; those hours are the train's.
    first: dict[str, tuple] = {}
    for rel in rels:
        for u in rel["units"]:
            st, sa = fill(rel, u)["staged"], fill(rel, u)["start"]
            if st is None:
                continue
            was = first.get(u["merge"])
            if not was or st < was[0]:
                first[u["merge"]] = (st, sa)
    for rel in rels:
        for u in rel["units"]:
            u["at"] = fill(rel, u)
            if u["merge"] in first and rel["live"]:
                u["at"]["staged"], u["at"]["start"] = first[u["merge"]]
            u["gaps"] = gaps(u["at"])
    # Idle: a release staged after its first unit had merged and every train before it had ended, live or not,
    # waited that long for a hand to stage it.
    # One staged while a train before it still ran (--after it) is left out.
    for i, rel in enumerate(rels):
        merged = [u["merged"] for u in rel["units"] if u["kind"] == "unit" and u["merged"]]
        rel["idle"] = None
        if not merged or not rel["staged"]:
            continue
        before = [p for p in rels[:i] if p["staged"] and p["staged"] < rel["staged"]]
        if any(not p["ended"] or p["ended"] > rel["staged"] + 60 for p in before) or not before:
            continue
        rel["idle"] = max(0, rel["staged"] - max(min(merged), max(p["ended"] for p in before))) / 3600
    edges = [int(dt.datetime.fromisoformat(d).replace(tzinfo=dt.timezone.utc).timestamp()) for d in a.weeks.split(",")]
    weeks = []
    for lo, hi in zip(edges, edges[1:]):
        us = [u for r in rels if r["live"] and lo <= r["live"] < hi for u in r["units"] if u["kind"] == "unit"]
        rs = [r for r in rels if r["live"] and lo <= r["live"] < hi]
        # A release's train, from its units' first train start to live (a stopped attempt's hours included).
        trains = []
        for r in rs:
            starts = [u["at"]["start"] for u in r["units"] if u["at"]["start"]]
            if starts:
                trains.append((r["live"] - min(starts)) / 3600)
        row = {"from": hm(lo)[:5], "to": hm(hi - 1)[:5], "releases": len(rs), "units": len(us),
               "train_median": median(trains), "train_max": max(trains) if trains else None,
               "reshipped": sum(1 for r in rs if r["reships"]),
               "trains_over_3h": sum(1 for x in trains if x > 3),
               "idle": [r["idle"] for r in rels if r["idle"] is not None and r["staged"] and lo <= r["staged"] < hi],
               "medians": {g: median([u["gaps"][g] for u in us]) for g in (*GAP_NAMES, "total")},
               "sums": {g: sum(u["gaps"][g] or 0 for u in us) for g in (*GAP_NAMES, "total")},
               "queued_known": sum(1 for u in us if u["queued"] is not None)}
        weeks.append(row)
    if a.json:
        print(json.dumps({"releases": rels, "weeks": weeks}, indent=1, default=str))
        return 0
    print("Each unit: its six moments (UTC) and the hours between them; mainback merges are listed, not counted.")
    print("%-9s %-15s %-11s %-11s %-11s %-11s %-11s %-11s | %5s %5s %5s %5s %5s | %5s" % (
        "release", "unit", "queued", "merged", "staged", "start", "main", "live",
        "q>m", "m>s", "s>t", "t>mn", "mn>l", "total"))
    show_from = int(re.sub(r"\D", "", a.table_from)) if a.table_from else None
    for r in rels:
        if show_from and int(re.sub(r"\D", "", r["tag"])) < show_from:
            continue
        print("%s: %s lane, %s%s%s; %s" % (r["tag"], r["lane"] or "?", r["result"] or "not ended",
                                           ", %d reship(s)" % r["reships"] if r["reships"] else "",
                                           ", held" if r["held"] else "", r["title"][:90]))
        for u in r["units"]:
            t, g = u["at"], u["gaps"]
            print("  %-7s %-15s %-11s %-11s %-11s %-11s %-11s %-11s | %5s %5s %5s %5s %5s | %5s%s" % (
                "", (u["name"] if u["kind"] == "unit" else "(" + u["name"] + ")")[:15],
                hm(t["queued"]), hm(t["merged"]), hm(t["staged"]), hm(t["start"]), hm(t["main"]), hm(t["live"]),
                *(h(g[n]) for n in GAP_NAMES), h(g["total"]), "" if u["queued"] is not None else "  (queue time lost)"))
    print()
    print("Medians over the units of the releases live in each week (hours):")
    print("%-13s %4s %5s %6s | %13s %13s %12s %10s %9s | %5s" % (
        "week", "rels", "units", "queued", *GAP_NAMES, "total"))
    for w in weeks:
        print("%-13s %4d %5d %6d | %13s %13s %12s %10s %9s | %5s" % (
            w["from"] + ".." + w["to"], w["releases"], w["units"], w["queued_known"],
            *(h(w["medians"][g]) for g in GAP_NAMES), h(w["medians"]["total"])))
    print()
    print("Trains (each live release, from its units' first train start to live):")
    for w in weeks:
        print("  %s..%s: %d releases, median %s h, longest %s h, %d over 3 h, %d reshipped" % (
            w["from"], w["to"], w["releases"], h(w["train_median"]), h(w["train_max"]), w["trains_over_3h"],
            w["reshipped"]))
    print()
    print("Unstaged: work merged, every train before it ended, and no release staged (each release staged in the week):")
    for w in weeks:
        xs = w["idle"]
        print("  %s..%s: %d releases, median %s h, longest %s h, %s h in all" % (
            w["from"], w["to"], len(xs), h(median(xs)), h(max(xs) if xs else None), h(sum(xs))))
    print()
    print("Unit-hours spent in each gap (sum over units), and its share of the units' known gaps:")
    for w in weeks:
        tot = sum(w["sums"][g] for g in GAP_NAMES) or 1
        parts = ", ".join("%s %.0f h (%d%%)" % (g, w["sums"][g], round(100 * w["sums"][g] / tot)) for g in GAP_NAMES)
        big = max(GAP_NAMES, key=lambda g: w["sums"][g])
        print("  %s..%s: %s; the biggest: %s" % (w["from"], w["to"], parts, big))
    return 0


if __name__ == "__main__":
    sys.exit(main())
