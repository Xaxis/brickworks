#!/usr/bin/env python3
"""The Launch board in the terminal, for the lead: the owner's new notes first,
then what waits on the owner and what is the lead's (the console's /admin#launch,
drawn from the same list, api/_launch.js).

    python3 tools/launch_status.py                 notes since the last run here, then the board's open items
    python3 tools/launch_status.py --since=2h      notes of the last 2 hours (30m, 2h, 3d, or a time: 2026-12-23T21:00Z)
    python3 tools/launch_status.py --all           every item, area by area
    python3 tools/launch_status.py --json          the board as JSON
    python3 tools/launch_status.py --tests         the checks' own notes (a console asked with ?tests=1)
    python3 tools/launch_status.py --facts-now     the box's facts as this tree's tools/launch_facts.py reads them now,
                                                   over those last written (nothing written)

Cheap enough for every turn: six reads of the database (launch_read, launch_counts, site_releases_list,
site_env_list, prompt_list, challenge_list; supabase/launch.sql, console2.sql, console3.sql, challenge_prompts.sql,
challenges.sql), git for origin/main's web/releases.json
and its files, and one node run of api/_launch.js. Reads as the service role (SUPABASE_URL and
SUPABASE_SECRET_KEY from the environment, else the main checkout's .env); writes nothing to the database.

What differs from the console: the site's variables are Vercel's list as the release train last wrote it
down (tools/release/env_names.sh), not a deployment's own; releases.json and the site's files are
origin/main's, which the next train makes live.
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

HERE = Path(__file__).resolve().parent
LAST = Path.home() / ".cache/brickworks/launch_status.last"


def repo_root() -> Path:
    common = subprocess.run(["git", "rev-parse", "--path-format=absolute", "--git-common-dir"], cwd=HERE,
                            capture_output=True, text=True, check=False).stdout.strip()
    return Path(common).parent if common else HERE.parent


def env_file(path: Path) -> dict[str, str]:
    out: dict[str, str] = {}
    if path.is_file():
        for line in path.read_text(errors="replace").splitlines():
            m = re.match(r"^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)=(.*)$", line)
            if m:
                value = m.group(2).strip()
                if len(value) >= 2 and value[0] == value[-1] and value[0] in "'\"":
                    value = value[1:-1]
                out[m.group(1)] = value
    return out


def rpc(base: str, secret: str, name: str, body: dict):
    """A function's answer, or None when it is not there (404) or cannot be reached."""
    request = urllib.request.Request(f"{base}/rest/v1/rpc/{name}", data=json.dumps(body).encode(), method="POST",
                                     headers={"apikey": secret, "authorization": f"Bearer {secret}", "content-type": "application/json"})
    for _ in range(2):
        try:
            with urllib.request.urlopen(request, timeout=20) as reply:
                text = reply.read().decode()
                return json.loads(text) if text else None
        except urllib.error.HTTPError as trouble:
            if trouble.code == 404:
                return None
            print(f"launch_status: {name}: {trouble.code}", file=sys.stderr)
            return None
        except (urllib.error.URLError, OSError):
            continue
    print(f"launch_status: {name}: not reached", file=sys.stderr)
    return None


def git(repo: Path, *args: str) -> subprocess.CompletedProcess:
    return subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True, check=False)


def since_of(given: str | None, now: dt.datetime) -> dt.datetime:
    if given:
        m = re.fullmatch(r"(\d+)([mhd])", given)
        if m:
            unit = {"m": "minutes", "h": "hours", "d": "days"}[m.group(2)]
            return now - dt.timedelta(**{unit: int(m.group(1))})
        return dt.datetime.fromisoformat(given.replace("Z", "+00:00")).astimezone(dt.timezone.utc)
    try:
        return dt.datetime.fromisoformat(LAST.read_text().strip()).astimezone(dt.timezone.utc)
    except (OSError, ValueError):
        return now - dt.timedelta(days=1)


def state_of(repo: Path, base: str, secret: str, tests: bool) -> dict:
    read = rpc(base, secret, "launch_read", {"p_since": None, "p_tests": tests})
    counts = rpc(base, secret, "launch_counts", {})
    releases = rpc(base, secret, "site_releases_list", {"p_limit": 1})
    env = rpc(base, secret, "site_env_list", {})
    # The live quick builds and monthly challenges, for the two "set for the week ahead" lines (never the checks').
    weeks = rpc(base, secret, "prompt_list", {"tests": False})
    months = rpc(base, secret, "challenge_list", {"tests": False})
    challenges = None
    if isinstance(weeks, list) and isinstance(months, list):
        keep = lambda rows: [{"id": r.get("id"), "title": r.get("title"), "brief": r.get("brief"), "starts_on": r.get("starts_on"),  # noqa: E731
                              "ends_on": r.get("ends_on"), "ended_at": r.get("ended_at")}
                             for r in rows if isinstance(r, dict) and not r.get("test")]
        challenges = {"weeks": keep(weeks), "months": keep(months)}
    live = None
    if isinstance(releases, list) and releases:
        one = releases[0]
        live = {"tag": one.get("tag"), "sha": one.get("sha"), "title": one.get("title"), "live_at": one.get("live_at")}
    names = None
    billing = None
    if env and env.get("noted_at"):
        production = {v["name"] for v in env.get("vars", []) if "production" in (v.get("environments") or [])}
        names = {"names": {name: name in production for name in ENV_NAMES}, "at": env["noted_at"],
                 "how": "Vercel's production variables, by name, as the train last wrote them down"}
        # Plans' mode is a value, not a name: off for certain only when the variable is not there.
        billing = None if "BRICKWORKS_BILLING" in production else "off"
    shown = git(repo, "show", "origin/main:web/releases.json")
    try:
        releases_json = json.loads(shown.stdout) if shown.returncode == 0 else None
    except ValueError:
        releases_json = None
    has = lambda path: git(repo, "cat-file", "-e", f"origin/main:{path}").returncode == 0  # noqa: E731
    licence = git(repo, "show", "origin/main:LICENSE")
    first = next((line.strip() for line in licence.stdout.splitlines() if line.strip()), None) if licence.returncode == 0 else None
    return {
        "now": dt.datetime.now(dt.timezone.utc).isoformat().replace("+00:00", "Z"),
        "env": names, "billing": billing, "releases": releases_json, "live": live, "counts": counts,
        "facts": read.get("facts") if isinstance(read, dict) else None,
        "notes": read.get("notes") if isinstance(read, dict) else None,
        "site": {"terms": has("web/terms.html"), "privacy": has("web/privacy.html"), "license": first},
        "challenges": challenges,
    }


# What api/_launch.js reads of the site's variables (its ENV_NAMES); read from it, so the one list stays one.
ENV_NAMES: list[str] = []


def board_of(state: dict) -> dict:
    code = ("import { launchBoard } from " + json.dumps((HERE.parent / "api/_launch.js").as_uri()) + ";"
            "import { readFileSync } from 'node:fs';"
            "process.stdout.write(JSON.stringify(launchBoard(JSON.parse(readFileSync(0, 'utf8')))));")
    done = subprocess.run(["node", "--input-type=module", "-e", code], input=json.dumps(state), capture_output=True,
                          text=True, timeout=60, check=False)
    if done.returncode != 0:
        raise SystemExit(f"launch_status: api/_launch.js: {done.stderr.strip()[-400:]}")
    return json.loads(done.stdout)


def env_names_of() -> list[str]:
    code = ("import { ENV_NAMES } from " + json.dumps((HERE.parent / "api/_launch.js").as_uri()) + ";"
            "process.stdout.write(JSON.stringify(ENV_NAMES));")
    done = subprocess.run(["node", "--input-type=module", "-e", code], capture_output=True, text=True, timeout=60, check=False)
    return json.loads(done.stdout) if done.returncode == 0 else []


def clock(iso: str | None) -> str:
    if not iso:
        return ""
    if re.fullmatch(r"\d{4}-\d{2}-\d{2}", str(iso)):
        return str(iso)[5:]
    at = dt.datetime.fromisoformat(str(iso).replace("Z", "+00:00")).astimezone(dt.timezone.utc)
    return at.strftime("%m-%d %H:%MZ")


TAG = {"done": "done", "lead": "LEAD", "you": "OWNER", "todo": "todo", "parked": "parked", "unknown": "??"}


def note_line(note: dict, items: dict) -> str:
    title = "Note to the lead" if note["item"] == "general" else items.get(note["item"], {}).get("title", note["item"])
    what = []
    if note.get("choice") == "done":
        what.append("I've done my part.")
    elif note.get("choice"):
        said = next((c["said"] for c in items.get(note["item"], {}).get("choices", []) if c["id"] == note["choice"]), note["choice"])
        what.append(f"Chose: {said}.")
    if note.get("note"):
        what.append(json.dumps(note["note"], ensure_ascii=False))
    return f"  {clock(note['at'])}  [{note['item']}] {title}: {' '.join(what)}"


def main(argv: list[str]) -> int:
    global ENV_NAMES
    now = dt.datetime.now(dt.timezone.utc)
    repo = repo_root()
    held = env_file(repo / ".env")
    base = (os.environ.get("SUPABASE_URL") or held.get("SUPABASE_URL", "")).rstrip("/")
    secret = os.environ.get("SUPABASE_SECRET_KEY") or held.get("SUPABASE_SECRET_KEY", "")
    if not base or not secret:
        print("launch_status: no SUPABASE_URL or SUPABASE_SECRET_KEY", file=sys.stderr)
        return 2
    given = next((a.split("=", 1)[1] for a in argv if a.startswith("--since=")), None)
    since = since_of(given, now)
    ENV_NAMES = env_names_of()
    state = state_of(repo, base, secret, "--tests" in argv)
    if "--facts-now" in argv:
        sys.path.insert(0, str(HERE))
        import launch_facts  # noqa: PLC0415  only for this flag
        at = now.strftime("%Y-%m-%dT%H:%M:%SZ")
        state["facts"] = {**(state["facts"] or {}), **{key: {"value": value, "at": at} for key, value in launch_facts.facts(repo).items()}}
    board = board_of(state)
    if "--json" in argv:
        print(json.dumps(board, indent=1))
        return 0
    items = {one["id"]: one for one in board["items"]}
    live = board.get("live")
    print(f"Launch: {board['done']} of {board['total']} done; {board['you']} waiting on the owner, {board['lead']} with the lead"
          + (f", {board['parked']} parked" if board["parked"] else "") + (f", {board['todo']} not started" if board["todo"] else "")
          + (f", {board['unknown']} not known" if board["unknown"] else "")
          + (f".  Live: {live['tag']} ({live['sha']}) {clock(live['live_at'])}" if live else ""))
    if state["notes"] is None:
        print("  (supabase/launch.sql is not applied: no notes or box facts yet)")
    fresh = [n for n in (state["notes"] or []) if dt.datetime.fromisoformat(n["at"].replace("Z", "+00:00")) > since]
    print(f"\nNew notes since {since.strftime('%Y-%m-%d %H:%MZ')}: {len(fresh) or 'none'}")
    for note in fresh:
        print(note_line(note, items))
    wanted = ("you", "lead", "unknown") if "--all" not in argv else None
    for area in board["areas"]:
        shown = [one for one in area["items"] if wanted is None or one["state"] in wanted]
        if not shown:
            continue
        print(f"\n{area['title']}")
        for one in shown:
            print(f"  {TAG.get(one['state'], one['state']):>6}  {one['title']}")
            print(f"          {one['next']}")
            print(f"          ({one['how']}{', ' + clock(one['at']) if one.get('at') else ''})")
    if "--all" not in argv:
        print(f"\n(--all for the {board['done'] + board['parked'] + board['todo']} done, parked and not started)")
    if not given and "--tests" not in argv:
        try:
            LAST.parent.mkdir(parents=True, exist_ok=True)
            LAST.write_text(now.isoformat())
        except OSError:
            pass
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
