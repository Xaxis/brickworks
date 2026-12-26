#!/usr/bin/env python3
"""Set the house's planned quick builds and monthly challenges live, by the same functions /admin calls,
without the owner's browser (challengecycle, 2026-12-25; docs/CHALLENGES.md).

    python3 tools/challenges/plan_set.py --dry-run      every row it would add, exactly; touches nothing
    python3 tools/challenges/plan_set.py                adds those rows, and only those
    ... --json                                          the same as JSON, for a record
    ... --plan=FILE.mjs                                  another plan module (a test's), exporting WEEKS and MONTHS
    ... --today=2026-12-26                               the day a week counts as past from (a test's; else today, UTC)

The plan is api/_prompt_plan.js (WEEKS, MONTHS), read through node, so the words the site's templates are laid
from and the words set here are one. The live rows are read first (prompt_list, challenge_list and
challenge_words: supabase/challenge_prompts.sql, challenges.sql, challenge_words.sql). A week or a month is added
only when nothing is there yet: no prompt with its seed, none sharing a day with it, no month sharing a day with
a month. Anything else is held, and said with what differs. It never changes or deletes a row: the only writes
it makes are prompt_set and challenge_set (each refuses a row sharing a day with another, as /admin's do), and
challenge_words_set on a challenge this run made. A change to a month already set is the owner's to accept: the
plan's PROPOSALS are on the Launch board (api/_launch.js), and the dry run names them.

Reads SUPABASE_URL and SUPABASE_SECRET_KEY from the environment, else the main checkout's .env (as
tools/launch_status.py does). Prints no key and no address of the database.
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
ROOT = HERE.parent.parent
PLAN = ROOT / "api/_prompt_plan.js"
# The only functions this script may write through: each adds a row or, for words, fills the row it just made.
WRITES = frozenset({"prompt_set", "challenge_set", "challenge_words_set"})
READS = frozenset({"prompt_list", "challenge_list", "challenge_words"})
SEED = re.compile(r"^[a-z0-9-]{2,40}$")
DATE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
LANGS = ("de", "fr", "es")


class Refused(Exception):
    """The plan or the database said no; the words say why."""


def repo_root() -> Path:
    common = subprocess.run(["git", "rev-parse", "--path-format=absolute", "--git-common-dir"], cwd=HERE,
                            capture_output=True, text=True, check=False).stdout.strip()
    return Path(common).parent if common else ROOT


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


class Database:
    """The project's functions through PostgREST, as the server calls them, with a record of every call."""

    def __init__(self, base: str, secret: str, *, dry: bool):
        self.base = base.rstrip("/")
        self.secret = secret
        self.dry = dry
        self.calls: list[str] = []

    def rpc(self, name: str, body: dict):
        if name not in READS | WRITES:
            raise Refused(f"{name} is not a function this script calls")
        if name in WRITES and self.dry:
            raise Refused(f"a dry run asked to write ({name})")
        self.calls.append(name)
        request = urllib.request.Request(f"{self.base}/rest/v1/rpc/{name}", data=json.dumps(body).encode(), method="POST",
                                         headers={"apikey": self.secret, "authorization": f"Bearer {self.secret}",
                                                  "content-type": "application/json"})
        try:
            with urllib.request.urlopen(request, timeout=30) as reply:
                text = reply.read().decode()
                return json.loads(text) if text else None
        except urllib.error.HTTPError as trouble:
            said = trouble.read().decode(errors="replace")[:300]
            if trouble.code == 404 and name in READS:
                return None
            # The database's own words, never the request: no key, no address.
            raise Refused(f"{name}: {trouble.code} {said}") from None
        except (urllib.error.URLError, OSError) as trouble:
            raise Refused(f"{name}: the database was not reached ({type(trouble).__name__})") from None


def plan_of(module: Path) -> dict:
    """WEEKS and MONTHS from the plan module, each week with the template the hourly run will lay."""
    code = ("import { WEEKS, MONTHS, PROPOSALS } from " + json.dumps(module.resolve().as_uri()) + ";"
            "import { templateText } from " + json.dumps((ROOT / "api/_prompts.js").as_uri()) + ";"
            "const weeks = WEEKS.map((w) => ({ ...w, template: templateText({ seed: w.seed, title: w.title, brief: w.brief }) }));"
            "process.stdout.write(JSON.stringify({ weeks, months: MONTHS, proposals: PROPOSALS }));")
    done = subprocess.run(["node", "--input-type=module", "-e", code], capture_output=True, text=True, timeout=60, check=False)
    if done.returncode != 0:
        raise Refused(f"the plan could not be read: {done.stderr.strip()[-400:]}")
    return json.loads(done.stdout)


def day(iso: str) -> dt.date:
    return dt.date.fromisoformat(str(iso)[:10])


def said_day(iso: str) -> str:
    d = day(iso)
    return f"{d.day} {d.strftime('%B %Y')}"


def words_trouble(words) -> str | None:
    """Why [words] are not a challenge's words (supabase/challenge_words.sql challenge_words_ok), or None."""
    if words is None:
        return None
    if not isinstance(words, dict) or not words or set(words) - set(LANGS):
        return "words are de, fr and es only"
    for lang, one in words.items():
        if not isinstance(one, dict) or set(one) != {"title", "brief"}:
            return f"{lang}: a title and a brief, nothing else"
        if not isinstance(one["title"], str) or not 1 <= len(one["title"].strip()) <= 80:
            return f"{lang}: a title of 1 to 80 characters"
        if not isinstance(one["brief"], str) or not 1 <= len(one["brief"].strip()) <= 600:
            return f"{lang}: a brief of 1 to 600 characters"
    return None


def checked(plan: dict) -> None:
    """The plan as /admin and the database would take it, refused whole at the first thing they would refuse."""
    seeds = set()
    for week in plan["weeks"]:
        name = week.get("title") or week.get("seed")
        if not SEED.match(str(week.get("seed", ""))) or week["seed"] in seeds:
            raise Refused(f"{name}: a seed of 2 to 40 of a-z, 0-9 and -, each once")
        seeds.add(week["seed"])
        if not 1 <= len(str(week.get("title", "")).strip()) <= 80:
            raise Refused(f"{name}: a title of 1 to 80 characters")
        if not 1 <= len(str(week.get("brief", "")).strip()) <= 600:
            raise Refused(f"{name}: a brief of 1 to 600 characters")
        if not DATE.match(str(week.get("starts_on", ""))) or day(week["starts_on"]).weekday() != 0:
            raise Refused(f"{name}: a week starts on a Monday")
        trouble = words_trouble(week.get("words"))
        if trouble:
            raise Refused(f"{name}: {trouble}")
    starts = sorted(day(w["starts_on"]) for w in plan["weeks"])
    if any(b - a < dt.timedelta(days=7) for a, b in zip(starts, starts[1:])):
        raise Refused("two weeks of the plan share a day")
    for month in plan["months"]:
        name = month.get("title")
        if not 1 <= len(str(month.get("title", "")).strip()) <= 80 or not 1 <= len(str(month.get("brief", "")).strip()) <= 600:
            raise Refused(f"{name}: a title of 1 to 80 characters and a brief of 1 to 600")
        if not DATE.match(str(month.get("starts_on", ""))) or not DATE.match(str(month.get("ends_on", ""))):
            raise Refused(f"{name}: its first and last day")
        span = (day(month["ends_on"]) - day(month["starts_on"])).days
        if not 0 <= span <= 62:
            raise Refused(f"{name}: a challenge runs at most 63 days, and ends after it starts")
        most = month.get("most_parts")
        if most is not None and (not isinstance(most, int) or not 1 <= most <= 200000):
            raise Refused(f"{name}: at most how many parts, a whole number from 1")
        if month.get("set_number"):
            raise Refused(f"{name}: a set's parts are set from /admin, which reads the set's inventory")
        trouble = words_trouble(month.get("words"))
        if trouble:
            raise Refused(f"{name}: {trouble}")


def overlaps(a_start: dt.date, a_end: dt.date, b_start: dt.date, b_end: dt.date) -> bool:
    return a_start <= b_end and b_start <= a_end


def covered_through(spans: list[tuple[dt.date, dt.date]], today: dt.date) -> dt.date | None:
    """The last day of the unbroken run of [spans] (first and last days) that is open today or begins within the
    next 7 days, or None when none is: as the Launch board reads it (api/_launch.js coveredThrough). Pure."""
    at = next((today + dt.timedelta(days=k) for k in range(8)
               if any(first <= today + dt.timedelta(days=k) <= last for first, last in spans)), None)
    if at is None:
        return None
    while True:
        reach = max((last for first, last in spans if first <= at <= last), default=None)
        if reach is None:
            return at - dt.timedelta(days=1)
        at = reach + dt.timedelta(days=1)

def worked_out(plan: dict, prompts: list, months: list, said_words: dict, today: dt.date) -> dict:
    """What a run would do: each week and month added (with the exact rows) or held (with why). Pure."""
    live_prompts = [p for p in prompts if isinstance(p, dict) and not p.get("test")]
    live_months = [m for m in months if isinstance(m, dict) and not m.get("test")]
    weeks = []
    for week in plan["weeks"]:
        first = day(week["starts_on"])
        last = first + dt.timedelta(days=6)
        row = {"title": week["title"], "brief": week["brief"], "starts_on": first.isoformat(), "ends_on": last.isoformat(),
               "template": None, "seed": week["seed"], "test": False}
        template = [line for line in week["template"].splitlines() if line.startswith("1 ")]
        out = {"kind": "week", "seed": week["seed"], "title": week["title"], "days": f"{said_day(row['starts_on'])} to {said_day(row['ends_on'])}",
               "prompt_set": row, "words": week.get("words") or None, "template_parts": len(template),
               "template_plate": template[0].split()[-1] if template else None}
        same = next((p for p in live_prompts if p.get("seed") == week["seed"]), None)
        clash = next((p for p in live_prompts if not p.get("ended_at")
                      and overlaps(day(p["starts_on"]), day(p["ends_on"]), first, last)), None)
        if last < today:
            out.update(action="held", why="its days have passed")
        elif same:
            out.update(action="held", why=f"its seed is quick build {same.get('id')} already ({same.get('title')})")
        elif clash:
            out.update(action="held", why=f"it shares a day with quick build {clash.get('id')} ({clash.get('title')}, "
                                          f"{clash.get('starts_on')} to {clash.get('ends_on')})")
        else:
            out["action"] = "add"
        weeks.append(out)
    out_months = []
    for month in plan["months"]:
        first, last = day(month["starts_on"]), day(month["ends_on"])
        row = {"title": month["title"], "brief": month["brief"], "starts_on": first.isoformat(), "ends_on": last.isoformat(),
               "most_parts": month.get("most_parts"), "set_number": None, "set_name": None, "set_parts": None,
               "tested": bool(month.get("tested")), "test": False}
        out = {"kind": "month", "title": month["title"], "days": f"{said_day(row['starts_on'])} to {said_day(row['ends_on'])}",
               "challenge_set": row, "words": month.get("words") or None,
               "groups": ["Built by hand", "Built with the assistant"]}
        clash = next((m for m in live_months if not m.get("ended_at")
                      and overlaps(day(m["starts_on"]), day(m["ends_on"]), first, last)), None)
        if last < today:
            out.update(action="held", why="its days have passed")
        elif clash:
            rules = clash.get("rules") or {}
            told = {"title": clash.get("title"), "brief": clash.get("brief"), "most_parts": rules.get("most_parts"),
                    "set_number": rules.get("set_number"), "tested": bool(rules.get("tested")),
                    "words": said_words.get(str(clash.get("id"))), "state": clash.get("state"),
                    "announced_at": clash.get("announced_at")}
            wanted = {"title": row["title"], "brief": row["brief"], "most_parts": row["most_parts"], "set_number": None,
                      "tested": row["tested"], "words": out["words"]}
            differs = [key for key in wanted if wanted[key] != told[key]]
            asked = [one for one in plan.get("proposals", []) if (one.get("month") or {}).get("starts_on") == row["starts_on"]
                     and (one.get("month") or {}).get("title") == clash.get("title")]
            out.update(action="held", with_id=clash.get("id"), told=told, differs=differs,
                       why=f"challenge {clash.get('id')} ({clash.get('title')}, {clash.get('starts_on')} to "
                           f"{clash.get('ends_on')}, {clash.get('state')}) has these days",
                       change="nothing to change: kept as it was set" if not differs
                       else "held: this script never changes a row",
                       proposals=[{"id": one["id"], "sentence": one["sentence"], "brief": one["brief"]} for one in asked])
        else:
            out["action"] = "add"
        out_months.append(out)
    # How far ahead the quick builds run unbroken from today, with the adds: what the Launch board reads.
    spans = [(day(p["starts_on"]), day(p["ends_on"])) for p in live_prompts if not p.get("ended_at")]
    spans += [(day(w["prompt_set"]["starts_on"]), day(w["prompt_set"]["ends_on"])) for w in weeks if w["action"] == "add"]
    through = covered_through(spans, today)
    return {"today": today.isoformat(), "weeks": weeks, "months": out_months,
            "quick_builds_through": through.isoformat() if through else None}


def report(work: dict, dry: bool) -> str:
    lines = [f"plan_set: {'DRY RUN: nothing is written' if dry else 'setting'} ({work['today']}, UTC)", ""]
    for one in work["weeks"]:
        head = f"{'ADD ' if one['action'] == 'add' else 'HELD'} week {one['seed']}: {one['title']}, {one['days']}"
        lines.append(head)
        if one["action"] == "add":
            lines.append(f"     prompt_set {json.dumps(one['prompt_set'], ensure_ascii=False)}")
            if one["words"]:
                lines.append(f"     challenge_words_set (on the row it makes) {json.dumps(one['words'], ensure_ascii=False)}")
            lines.append(f"     template, published by the hourly run as its week comes due: {one['template_parts']} parts on "
                         f"{one['template_plate']}")
        else:
            lines.append(f"     why: {one['why']}")
    lines.append("")
    for one in work["months"]:
        lines.append(f"{'ADD ' if one['action'] == 'add' else 'HELD'} month {one['title']}, {one['days']}")
        if one["action"] == "add":
            lines.append(f"     challenge_set {json.dumps(one['challenge_set'], ensure_ascii=False)}")
            if one["words"]:
                lines.append(f"     challenge_words_set (on the row it makes) {json.dumps(one['words'], ensure_ascii=False)}")
        else:
            lines.append(f"     why: {one['why']}")
            if one.get("told"):
                lines.append(f"     as it is: {json.dumps(one['told'], ensure_ascii=False)}")
                lines.append(f"     the plan's: {json.dumps(one['challenge_set'], ensure_ascii=False)}")
                lines.append(f"     the plan's words: {json.dumps(one['words'], ensure_ascii=False)}")
                lines.append(f"     differs in: {', '.join(one['differs']) or 'nothing'}")
                lines.append(f"     change: {one['change']}")
                for asked in one.get("proposals") or []:
                    lines.append(f"     the owner's to accept on the Launch board ({asked['id']}): add \"{asked['sentence']}\"; "
                                 f"its brief would read: {json.dumps(asked['brief'], ensure_ascii=False)}")
        lines.append(f"     groups: {', '.join(one['groups'])}")
    adds = sum(one["action"] == "add" for one in work["weeks"] + work["months"])
    lines += ["", f"{adds} to add, {len(work['weeks']) + len(work['months']) - adds} held. "
              + (f"With them, quick builds are set through {work['quick_builds_through']}." if work["quick_builds_through"]
                 else "No quick build would be set for the next 7 days.")]
    return "\n".join(lines)


def apply(db: Database, work: dict) -> list[dict]:
    """The adds, one at a time, each by the function /admin calls; words only on a row this run made."""
    made: list[dict] = []
    mine: set[int] = set()

    def words_on(challenge_id, words):
        if not words:
            return None
        if challenge_id not in mine:
            raise Refused(f"words asked for challenge {challenge_id}, which this run did not make")
        said = db.rpc("challenge_words_set", {"challenge_id": challenge_id, "words": words})
        return "kept" if isinstance(said, dict) and said.get("set") else f"refused {said}"

    for one in work["weeks"]:
        if one["action"] != "add":
            continue
        said = db.rpc("prompt_set", one["prompt_set"])
        if not isinstance(said, dict) or not said.get("challenge"):
            made.append({"seed": one["seed"], "refused": said})
            continue
        mine.add(int(said["challenge"]))
        made.append({"seed": one["seed"], "challenge": said["challenge"], "starts_on": said.get("starts_on"),
                     "ends_on": said.get("ends_on"), "words": words_on(int(said["challenge"]), one["words"])})
    for one in work["months"]:
        if one["action"] != "add":
            continue
        said = db.rpc("challenge_set", one["challenge_set"])
        if not isinstance(said, dict) or not said.get("challenge"):
            made.append({"month": one["title"], "refused": said})
            continue
        mine.add(int(said["challenge"]))
        made.append({"month": one["title"], "challenge": said["challenge"], "words": words_on(int(said["challenge"]), one["words"])})
    return made


def main(argv: list[str]) -> int:
    dry = "--dry-run" in argv
    unknown = [a for a in argv if a not in ("--dry-run", "--json") and not a.startswith(("--plan=", "--today="))]
    if unknown:
        print(f"plan_set: not an option: {' '.join(unknown)}", file=sys.stderr)
        return 2
    plan_path = Path(next((a.split("=", 1)[1] for a in argv if a.startswith("--plan=")), str(PLAN)))
    today_given = next((a.split("=", 1)[1] for a in argv if a.startswith("--today=")), None)
    held = env_file(repo_root() / ".env")
    base = os.environ.get("SUPABASE_URL") or held.get("SUPABASE_URL", "")
    secret = os.environ.get("SUPABASE_SECRET_KEY") or held.get("SUPABASE_SECRET_KEY", "")
    if not base or not secret:
        print("plan_set: no SUPABASE_URL or SUPABASE_SECRET_KEY", file=sys.stderr)
        return 2
    try:
        plan = plan_of(plan_path)
        checked(plan)
        db = Database(base, secret, dry=dry)
        prompts = db.rpc("prompt_list", {"tests": False})
        months = db.rpc("challenge_list", {"tests": False})
        if prompts is None or months is None:
            raise Refused("challenge_prompts.sql or challenges.sql is not applied there: nothing to set")
        ids = [m.get("id") for m in months if isinstance(m, dict) and m.get("id")]
        said_words = (db.rpc("challenge_words", {"ids": ids}) if ids else {}) or {}
        today = dt.date.fromisoformat(today_given) if today_given else dt.datetime.now(dt.timezone.utc).date()
        work = worked_out(plan, prompts, months, said_words, today)
        made = None if dry else apply(db, work)
    except Refused as trouble:
        print(f"plan_set: refused: {trouble}", file=sys.stderr)
        return 1
    if "--json" in argv:
        print(json.dumps({**work, "dry_run": dry, "calls": db.calls, "made": made}, ensure_ascii=False, indent=1))
    else:
        print(report(work, dry))
        print(f"\nfunctions called: {', '.join(db.calls)}")
        if made is not None:
            print("\nmade:")
            for one in made:
                print(f"  {json.dumps(one, ensure_ascii=False)}")
    if made and any(one.get("refused") for one in made):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
