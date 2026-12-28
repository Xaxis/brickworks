#!/usr/bin/env python3
"""What the box knows that Vercel cannot see, written to launch_facts for the
console's Launch board (/admin#launch, api/_launch.js; supabase/launch.sql).

    python3 tools/launch_facts.py            write them, and say each in a line
    python3 tools/launch_facts.py --dry      say them, write nothing
    python3 tools/launch_facts.py --quiet    write them, say only a failure
    ... --repo=DIR                           the main checkout (default: this tree's)
    ... --doc=FILE                           the launch draft (default: this tree's docs/LAUNCH_DAY.md)

The facts, one row a key:
  signing.keys     which signing names the box's .env holds (never a value,
                   never a length): the five APPLE_*, the six AZURE_* and
                   WINDOWS_SIGN_COMMAND (docs/SIGNING.md)
  desktop.nightly  the weekly desktop build's status line
                   (build/desktop-nightly/status, tools/release/desktop.sh)
  desktop.builds   the newest build of each system the box made, a nightly's
                   or a release's: its version, commit, verdict and whether it
                   is signed (its summary.txt and build.json)
  checks.nightly   the night's run of every check and probe on pre261: its
                   counts and what ran and failed, apart from what it left
                   unrun ($RELEASE_OUT/nightly.latest, tools/release/nightly.sh)
  cost.guard       the Vercel cost guard's last run and its last day's cost
                   (~/.local/state/brickworks/cost_guard.log), and today's
                   alerts (cost_guard.alert)
  launch.plan      the lead's launch draft (docs/LAUNCH_DAY.md, this tree's):
                   its summary's Where and When lines and when it was drafted
  launch.capacity  the same doc's verdict line: what breaks first on a launch
                   day, at what number, and what is open (the lead's, yours)

desktop.sh's nightly, nightly.sh's run and release.py publish run it at their
end; the lead runs it by hand. Writes through launch_fact_put as the service role (SUPABASE_URL
and SUPABASE_SECRET_KEY from the environment, else the repo's .env): only
those keys, nothing else in the database.
"""

from __future__ import annotations

import datetime as dt
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.request
from pathlib import Path

# The signing names the board reads (api/_launch.js SIGNING_NAMES; tests/test_launch.py keeps them equal).
SIGNING_NAMES = ["APPLE_SIGN_P12", "APPLE_SIGN_P12_PASSWORD", "APPLE_NOTARY_KEY", "APPLE_NOTARY_KEY_ID", "APPLE_NOTARY_ISSUER",
                 "AZURE_TENANT_ID", "AZURE_CLIENT_ID", "AZURE_CLIENT_SECRET", "AZURE_SIGNING_ENDPOINT", "AZURE_SIGNING_ACCOUNT",
                 "AZURE_SIGNING_PROFILE", "WINDOWS_SIGN_COMMAND"]
STATE = Path.home() / ".local/state/brickworks"
SYSTEMS = ("linux", "macos", "windows")


def repo_root(given: str | None) -> Path:
    if given:
        return Path(given).resolve()
    common = subprocess.run(["git", "rev-parse", "--path-format=absolute", "--git-common-dir"], cwd=Path(__file__).resolve().parent,
                            capture_output=True, text=True, check=False).stdout.strip()
    return Path(common).parent if common else Path(__file__).resolve().parent.parent


def env_names(path: Path) -> dict[str, str]:
    """NAME=VALUE lines of a .env, as a shell sources them (export, quotes); values stay in this process."""
    out: dict[str, str] = {}
    if not path.is_file():
        return out
    for line in path.read_text(errors="replace").splitlines():
        m = re.match(r"^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)=(.*)$", line)
        if m:
            value = m.group(2).strip()
            if len(value) >= 2 and value[0] == value[-1] and value[0] in "'\"":
                value = value[1:-1]
            out[m.group(1)] = value
    return out


def signing_keys(repo: Path) -> dict:
    held = env_names(repo / ".env")
    return {"present": [name for name in SIGNING_NAMES if held.get(name, "").strip()]}


def nightly(repo: Path) -> dict | None:
    status = repo / "build/desktop-nightly/status"
    if not status.is_file():
        return None
    line = status.read_text(errors="replace").strip().splitlines()[-1:] or [""]
    line = line[0][:600]
    ran = re.match(r"^(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z)", line)
    return {"line": line, "ran_at": ran.group(1) if ran else None}


def one_build(folder: Path) -> dict | None:
    """A build's folder (a nightly's kept one, or a release's dist/X): what it holds of each system."""
    try:
        built = json.loads((folder / "build.json").read_text())
    except (OSError, ValueError):
        return None
    summary = (folder / "summary.txt").read_text(errors="replace") if (folder / "summary.txt").is_file() else ""
    lines = summary.strip().splitlines()
    last = lines[-1] if lines else ""
    verdict = "READY" if last.startswith("READY") else "NOT READY" if last.startswith("NOT READY") else None
    signing = next((line for line in lines if line.startswith("signing:")), "")
    first = re.search(r", (\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z)$", lines[0]) if lines else None
    at = first.group(1) if first else dt.datetime.fromtimestamp(folder.stat().st_mtime, dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    kind = "nightly" if "desktop-nightly" in str(folder) else "release"
    out = {}
    for system in SYSTEMS:
        if not any((f.get("os") == system or (system == "macos" and f.get("os") == "mac")) for f in built.get("files", [])):
            continue
        said = {"macos": "macOS", "windows": "Windows"}.get(system)
        signed = bool(said and re.search(rf"{said}: signed", signing))
        out[system] = {"version": built.get("version"), "commit": built.get("commit"), "kind": kind, "at": at,
                       "verdict": verdict, "signed": signed if said else None}
    return out


def builds(repo: Path) -> dict:
    folders = [p for p in (repo / "build/desktop-nightly").glob("2*/") if p.is_dir()]
    folders += [p for p in (repo / ".claude/worktrees").glob("desk-*/dist/*/") if p.is_dir()]
    newest: dict[str, dict] = {}
    for folder in folders:
        for system, one in (one_build(folder) or {}).items():
            if system not in newest or one["at"] > newest[system]["at"]:
                newest[system] = one
    return newest


def cost_guard(state: Path = STATE) -> dict | None:
    log = state / "cost_guard.log"
    if not log.is_file():
        return None
    lines = log.read_text(errors="replace").splitlines()[-400:]
    out: dict = {"last_run": None, "today_usd": None, "cycle_usd": None, "day": None, "day_at": None, "alerts_today": 0}
    for line in lines:
        at = re.match(r"^(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}Z) ", line)
        if not at:
            continue
        if " last hour: " in line:
            out["last_run"] = at.group(1)
        cost = re.search(r"brickworks today \(LA (\d{4}-\d{2}-\d{2})\): \$([0-9.]+); this cycle: \$([0-9.]+)", line)
        if cost:
            out.update(day=cost.group(1), today_usd=float(cost.group(2)), cycle_usd=float(cost.group(3)), day_at=at.group(1))
    alert = state / "cost_guard.alert"
    if alert.is_file():
        today = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%d")
        out["alerts_today"] = sum(1 for line in alert.read_text(errors="replace").splitlines() if line.startswith(today))
    return out


NIGHT = re.compile(r"^nightly-\d{8}\.summary$")
HEAD = re.compile(r"^nightly (\S+): .*?, (\d+) minutes, (under way|ended)\b")


def checks_nightly(repo: Path, out: Path | None = None) -> dict | None:
    """The night's run of every check and probe (tools/release/nightly.sh): its summary's first line,
    each kind's counts, and the names that ran and failed, apart from those the night's time left
    unrun; and when it was written. None when there is no summary; counts None for one of the kind
    before 12-26, whose probes' "failed:" held every probe never begun (livereds). Its folder is
    `out`, else RELEASE_OUT, else the repo's bench/results/release-out.

    A night still running is not the night's result (searchreach: nightly-20261228's summary said
    "under way" at 0 of 194 checks, and the board said "Checks 0 of 194 passed"): the result is the
    last night that ended, and the one running is under_way {tag, since, line}, since when it began
    (its summary's time less the minutes it says). With no night ended yet, the result's fields are
    empty and under_way is said alone."""
    out = out or Path(os.environ.get("RELEASE_OUT") or repo / "bench/results/release-out")
    try:
        latest = (out / "nightly.latest").resolve(strict=True)
    except OSError:
        return None
    newest = night_summary(latest)
    if newest is None or newest.pop("state") != "under way":
        return newest
    ended = None
    for path in sorted((p for p in out.glob("nightly-*.summary") if NIGHT.match(p.name)), reverse=True):
        if path.resolve() == latest or path.name > latest.name:
            continue
        one = night_summary(path)
        if one is not None and one.pop("state") == "ended":
            ended = one
            break
    found = ended or {"line": None, "ran_at": None, "checks": None, "probes": None, "failed_checks": [], "failed_probes": []}
    head = HEAD.match(newest["line"] or "")
    began = dt.datetime.strptime(newest["ran_at"], "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=dt.timezone.utc) \
        - dt.timedelta(minutes=int(head.group(2)) if head else 0)
    found["under_way"] = {"tag": head.group(1) if head else latest.stem, "since": began.strftime("%Y-%m-%dT%H:%M:%SZ"),
                          "line": newest["line"]}
    return found


def night_summary(summary: Path) -> dict | None:
    """One night's summary file read: checks_nightly's fields and its state ("under way", "ended", or None
    for a first line that says neither)."""
    try:
        text = summary.read_text(errors="replace")
        at = dt.datetime.fromtimestamp(summary.stat().st_mtime, dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    except OSError:
        return None
    head = HEAD.match(text.split("\n", 1)[0])
    found: dict = {"line": text.split("\n", 1)[0][:300], "ran_at": at, "checks": None, "probes": None,
                   "failed_checks": [], "failed_probes": [], "state": head.group(3) if head else None}
    for kind in ("checks", "probes"):
        counts = re.search(rf"^{kind}: (\d+) of (\d+) passed, (\d+) failed, (\d+) not run$", text, re.M)
        if counts:
            found[kind] = dict(zip(("passed", "of", "failed", "not_run"), map(int, counts.groups())))
    failed = re.search(r"^failed: (.*)$", text, re.M)
    if failed:
        for kind, pattern in (("checks", r"\d+ checks, beside others and alone: ([^;]+)"), ("probes", r"\d+ probes: ([^;]+)")):
            names = re.search(pattern, failed.group(1))
            if names:
                found[f"failed_{kind}"] = names.group(1).split()[:40]
    return found


# The launch draft, read from the tree this script is in: the doc and its reader travel together.
LAUNCH_DOC = Path(__file__).resolve().parent.parent / "docs/LAUNCH_DAY.md"
STAMP = r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}Z"
VERDICT = re.compile(rf"^\*\*Verdict\*\* \(the lead's reading of ({STAMP})\): first to break is (.+?), at (.+?)\. Open: (.+?)\.?$", re.M)


def plain(text: str) -> str:
    """A markdown line as words: links as their text, no emphasis, no code marks, no trailing dot."""
    text = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", text)
    text = re.sub(r"[*`]", "", text)
    return re.sub(r"\s+", " ", text).strip().rstrip(".")


def launch_doc(path: Path = LAUNCH_DOC) -> dict:
    """The draft's two facts, {launch.plan, launch.capacity}, each only when its lines are there.

    launch.plan:     {where, at, drafted, doc} from the summary's "**Where:**" and "**When:**" lines and
                     the title's "(drafted 2026-12-24T01:00Z)"
    launch.capacity: {first, at, open_lead, open_yours, read_at, doc} from the one line
                     "**Verdict** (the lead's reading of STAMP): first to break is X, at N. Open: ...",
                     where Open is "nothing" or items "the lead: ..." and "you: ..." split by "; "."""
    try:
        text = path.read_text()
    except OSError:
        return {}
    doc = "docs/LAUNCH_DAY.md"
    out = {}
    where = re.search(r"^\*\*Where:\*\* (.+)$", text, re.M)
    at = re.search(r"^\*\*When:\*\* (.+)$", text, re.M)
    drafted = re.search(rf"^# .*\(drafted ({STAMP})\)\s*$", text, re.M)
    if where and at:
        out["launch.plan"] = {"where": plain(where.group(1))[:400], "at": plain(at.group(1))[:400],
                              "drafted": drafted.group(1) if drafted else None, "doc": doc}
    verdict = VERDICT.search(text)
    if verdict:
        read_at, first, number, opened = verdict.groups()
        items = [] if plain(opened).lower() == "nothing" else [plain(one) for one in plain(opened).split("; ") if plain(one)]
        lead = [one.split(":", 1)[1].strip() for one in items if one.lower().startswith("the lead:")]
        yours = [one.split(":", 1)[1].strip() for one in items if one.lower().startswith("you:")]
        out["launch.capacity"] = {"first": plain(first)[:300], "at": plain(number)[:200], "open_lead": lead, "open_yours": yours,
                                  "read_at": read_at, "doc": doc}
    return out


def facts(repo: Path, doc: Path = LAUNCH_DOC) -> dict:
    found = {"signing.keys": signing_keys(repo), "desktop.builds": builds(repo)}
    for key, value in (("desktop.nightly", nightly(repo)), ("cost.guard", cost_guard()), ("checks.nightly", checks_nightly(repo))):
        if value is not None:
            found[key] = value
    found.update(launch_doc(doc))
    return found


def put(base: str, secret: str, name: str, value) -> None:
    body = json.dumps({"p_key": name, "p_value": value}).encode()
    request = urllib.request.Request(f"{base}/rest/v1/rpc/launch_fact_put", data=body, method="POST", headers={
        "apikey": secret, "authorization": f"Bearer {secret}", "content-type": "application/json"})
    with urllib.request.urlopen(request, timeout=20) as reply:
        reply.read()


def main(argv: list[str]) -> int:
    dry = "--dry" in argv
    quiet = "--quiet" in argv
    repo = repo_root(next((a.split("=", 1)[1] for a in argv if a.startswith("--repo=")), None))
    doc = next((Path(a.split("=", 1)[1]) for a in argv if a.startswith("--doc=")), LAUNCH_DOC)
    found = facts(repo, doc)
    if dry or not quiet:
        for name, value in found.items():
            print(f"{name}: {json.dumps(value, sort_keys=True)}")
    if dry:
        return 0
    held = env_names(repo / ".env")
    base = (os.environ.get("SUPABASE_URL") or held.get("SUPABASE_URL", "")).rstrip("/")
    secret = os.environ.get("SUPABASE_SECRET_KEY") or held.get("SUPABASE_SECRET_KEY", "")
    if not base or not secret:
        print("launch_facts: no SUPABASE_URL or SUPABASE_SECRET_KEY", file=sys.stderr)
        return 1
    failed = 0
    for name, value in found.items():
        try:
            put(base, secret, name, value)
        except (urllib.error.URLError, OSError) as trouble:
            failed += 1
            said = f"{trouble.code}" if isinstance(trouble, urllib.error.HTTPError) else type(trouble).__name__
            print(f"launch_facts: {name} not written ({said}){' : is supabase/launch.sql applied?' if said == '404' else ''}",
                  file=sys.stderr)
    if not quiet:
        print(f"launch_facts: {len(found) - failed} of {len(found)} written")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
