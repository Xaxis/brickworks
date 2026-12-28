"""The console's Launch board (launchboard, 2026-12-23; /admin#launch, docs/ADMIN.md).

api/_launch.js's one list worked out from real state: each status from the site's variables by name,
web/releases.json, the live release, launch_counts, the box's facts and the owner's notes, never set by
hand. supabase/launch.sql runs in a Postgres of its own (tests/fixtures/beta/pg.mjs) under the API
(tests/fixtures/launch/api_check.mjs): the board read, a note and a choice kept and audited, everything
closed to anybody but the owner and the service role. tools/launch_facts.py reads the box's facts as the
nightly and a publish leave them, by name and never a value.

The Postgres test needs node's pg and Postgres, found by tools/pgwhere.mjs (skipped only on a box set
NO_POSTGRES=1). The rest runs everywhere.
"""

from __future__ import annotations

import datetime as dt
import functools
import importlib.util
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from pgwhere import postgres_env  # noqa: E402

SQL = (ROOT / "supabase/launch.sql").read_text()


def _module(name: str):
    spec = importlib.util.spec_from_file_location(name, ROOT / "tools" / f"{name}.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def _board(state: dict) -> dict:
    code = ("import { launchBoard } from './api/_launch.js'; import { readFileSync } from 'node:fs';"
            "process.stdout.write(JSON.stringify(launchBoard(JSON.parse(readFileSync(0, 'utf8')))));")
    done = subprocess.run(["node", "--input-type=module", "-e", code], cwd=ROOT, input=json.dumps(state), capture_output=True,
                          text=True, timeout=60)
    assert done.returncode == 0, done.stderr[-2000:]
    return json.loads(done.stdout)


def _items(state: dict) -> dict:
    return {one["id"]: one for one in _board(state)["items"]}


RELEASES = json.loads((ROOT / "web/releases.json").read_text())


def _releases(systems: list[str]) -> dict:
    newest = RELEASES["releases"][0]
    files = [{"os": os_, "kind": "x", "name": os_, "url": "u"} for os_ in systems]
    return {**RELEASES, "offered": systems, "releases": [{**newest, "files": files}, *RELEASES["releases"][1:]]}


NOW = "2026-12-23T22:00:00Z"
ENV_NONE = {"names": {}, "how": "a test's variables", "at": None}
ENV_KEYS = {"names": {"GOOGLE_CLIENT_ID": True, "GOOGLE_CLIENT_SECRET": True}, "how": "a test's variables", "at": None}


# --- The SQL's shape ----------------------------------------------------------


def test_the_sql_only_adds_and_keeps_it_the_servers() -> None:
    lowered = SQL.lower()
    outside = re.sub(r"\$\$.*?\$\$", "", re.sub(r"--[^\n]*", "", lowered), flags=re.S)
    for word in ("drop ", "truncate", "alter column", "add column", "delete ", "update ", "rename"):
        assert word not in outside, word
    assert set(re.findall(r"create table if not exists public\.([a-z_]+)", lowered)) == {"launch_facts", "launch_notes"}
    assert re.findall(r"alter table (\S+)", outside) == ["public.launch_facts", "public.launch_notes"]
    for table in ("launch_facts", "launch_notes"):
        assert f"alter table public.{table} enable row level security" in lowered
        assert f"revoke all on public.{table} from public, anon, authenticated, service_role" in lowered
    made = re.findall(r"create or replace function public\.([a-z_]+)\(", SQL)
    assert made == ["launch_fact_put", "launch_note_add", "launch_read", "launch_counts"]
    for name in made:
        assert re.search(rf"revoke all on function public\.{name}\([^)]*\) from public, anon, authenticated;", SQL), name
        assert re.search(rf"grant execute on function public\.{name}\([^)]*\) to service_role;", SQL), name
    assert len(re.findall(r"^security definer$", SQL, re.M)) == len(made)
    assert len(re.findall(r"^set search_path = ''$", SQL, re.M)) == len(made)
    # The notes are kept, never changed or deleted; a fact is replaced in place, by its key.
    code = re.sub(r"--[^\n]*", "", lowered)
    assert "delete from" not in code
    assert re.findall(r"\bupdate\b[^\n]*", code) == ["update set value = excluded.value, at = excluded.at"]
    assert "on conflict (key) do update" in code


# --- The board, worked out from what is given ------------------------------------


def test_every_item_has_its_words_once_and_its_area() -> None:
    code = ("import { ITEMS, AREAS, SIGNING_NAMES, ENV_NAMES } from './api/_launch.js';"
            "console.log(JSON.stringify({ items: ITEMS.map((i) => [i.id, i.area, i.title, i.why, (i.choices || []).map((c) => c.id)]),"
            " areas: AREAS.map((a) => a.id), signing: SIGNING_NAMES, env: ENV_NAMES }));")
    done = subprocess.run(["node", "--input-type=module", "-e", code], cwd=ROOT, capture_output=True, text=True, timeout=60)
    got = json.loads(done.stdout)
    ids = [one[0] for one in got["items"]]
    assert len(ids) == len(set(ids)) and "general" not in ids
    for item_id, area, title, why, choices in got["items"]:
        assert re.fullmatch(r"[a-z][a-z0-9_]{0,47}", item_id) and area in got["areas"] and title and why, item_id
        assert "done" not in choices and all(re.fullmatch(r"[a-z][a-z0-9_]{0,47}", c) for c in choices), item_id
    # The box's script looks for the very names the board reads.
    assert _module("launch_facts").SIGNING_NAMES == got["signing"]
    # The Google and GitHub items read their two keys each.
    assert {"GOOGLE_CLIENT_ID", "GOOGLE_CLIENT_SECRET", "GITHUB_CLIENT_ID", "GITHUB_CLIENT_SECRET"} <= set(got["env"])


def test_oauth_keys_by_name_decide_sign_in() -> None:
    none = _items({"now": NOW, "env": ENV_NONE})
    assert none["google_sign_in"]["state"] == "you" and none["github_sign_in"]["state"] == "you"
    values = {one["name"]: one["value"] for one in none["google_sign_in"]["values"]}
    assert values["Authorized redirect URI"] == "https://brickworks.diy/auth/callback/google"
    assert any(step.get("href") == "#switches" for step in none["google_sign_in"]["steps"])
    keys = _items({"now": NOW, "env": ENV_KEYS})
    assert keys["google_sign_in"]["state"] == "done" and keys["github_sign_in"]["state"] == "you"
    # Not read: not known, never a guess.
    assert _items({"now": NOW, "env": None})["google_sign_in"]["state"] == "unknown"
    # The owner said done, and the keys are not here: the lead's turn.
    told = _items({"now": NOW, "env": ENV_NONE, "notes": [{"item": "github_sign_in", "choice": "done", "at": NOW}]})
    assert told["github_sign_in"]["state"] == "lead"


def test_releases_json_decides_the_downloads() -> None:
    linux = _items({"now": NOW, "releases": _releases(["linux"])})
    assert linux["download_all"]["state"] == "todo" and "1 of 3 offered (Linux)" in linux["download_all"]["next"]
    assert linux["mac_build"]["state"] == "todo" and linux["win_build"]["state"] == "todo"
    every = _items({"now": NOW, "releases": _releases(["linux", "macos", "windows"])})
    assert {every[i]["state"] for i in ("download_all", "mac_build", "win_build", "linux")} == {"done"}
    assert _items({"now": NOW, "releases": None})["download_all"]["state"] == "unknown"
    # A Linux release three weeks old is the lead's to renew.
    old = _items({"now": "2027-01-30T00:00:00Z", "releases": _releases(["linux"])})
    assert old["linux"]["state"] == "lead"


def test_signing_keys_and_the_owners_choices() -> None:
    apple = ["APPLE_SIGN_P12", "APPLE_SIGN_P12_PASSWORD", "APPLE_NOTARY_KEY", "APPLE_NOTARY_KEY_ID", "APPLE_NOTARY_ISSUER"]
    facts = lambda present: {"signing.keys": {"value": {"present": present}, "at": NOW}}  # noqa: E731
    assert _items({"now": NOW, "facts": facts([])})["mac_signing"]["state"] == "you"
    assert _items({"now": NOW, "facts": facts(apple[:4])})["mac_signing"]["state"] == "you"
    signed = _items({"now": NOW, "facts": facts(apple), "releases": _releases(["linux"])})
    assert signed["mac_signing"]["state"] == "done" and signed["mac_build"]["state"] == "lead"
    assert _items({"now": NOW, "facts": facts(["WINDOWS_SIGN_COMMAND"])})["win_signing"]["state"] == "done"
    unsigned = _items({"now": NOW, "facts": facts([]), "releases": _releases(["linux"]),
                       "notes": [{"item": "mac_signing", "choice": "unsigned", "at": NOW}]})
    assert unsigned["mac_signing"]["state"] == "parked" and unsigned["mac_build"]["state"] == "lead"
    # The newest choice wins (notes come newest first).
    pro = _items({"now": NOW, "billing": "off", "notes": [{"item": "pro", "choice": "parked", "at": NOW},
                                                          {"item": "pro", "choice": "sell", "at": "2026-12-23T21:00:00Z"}]})
    assert pro["pro"]["state"] == "parked" and pro["commercial_review"]["state"] == "parked"
    sell = _items({"now": NOW, "billing": "off", "notes": [{"item": "pro", "choice": "sell", "at": NOW}]})
    assert sell["pro"]["state"] == "lead" and sell["commercial_review"]["state"] == "you"


def test_counts_and_box_facts() -> None:
    counts = {"test_challenges": 640, "test_models": 450, "test_models_listed": 30, "talk_leftovers": 35, "crashes_week": 2,
              "crash_newest": "2026-12-22T10:00:00Z", "signups_14d": 1, "at": NOW}
    got = _items({"now": NOW, "counts": counts})
    assert got["test_data"]["state"] == "you" and "640 test challenges" in got["test_data"]["next"]
    assert "35 Talk check profiles" in got["test_data"]["next"]
    assert got["crash_reports"]["state"] == "done" and "1 sign-up in 14 days" in _items({"now": NOW, "counts": counts, "env": ENV_NONE})["google_sign_in"]["next"]
    clean = _items({"now": NOW, "counts": {**counts, "test_challenges": 0, "test_models": 0, "talk_leftovers": 0}})
    assert clean["test_data"]["state"] == "done"
    weekly = lambda line, ran: _items({"now": NOW, "facts": {"desktop.nightly": {"value": {"line": line, "ran_at": ran}, "at": ran}}})["desktop_weekly"]  # noqa: E731
    assert weekly("2026-12-23T19:29:23Z desktop nightly 0.0.1223 of a a: READY desk-0.0.1223 in 85 min", "2026-12-23T19:29:23Z")["state"] == "done"
    assert weekly("2026-12-23T19:29:23Z desktop nightly 0.0.1223 of a a: NOT READY desk-0.0.1223 after 9 min: build failed", "2026-12-23T19:29:23Z")["state"] == "lead"
    assert weekly("2026-12-06T03:30:00Z desktop nightly 0.0.1206 of a a: READY desk-0.0.1206", "2026-12-06T03:30:00Z")["state"] == "lead"


def test_a_red_of_the_night_stands_out_apart_from_what_it_left_unrun() -> None:
    """12-23's night: 10 probes and 7 checks ran and failed, 423 probes and 115 checks never begun.
    Its old summary said "failed:" before all 433 probes; the board names the 17 reds alone."""
    def item(value: dict | None, at: str = "2026-12-23T07:00:00Z") -> dict:
        facts = {"checks.nightly": {"value": value, "at": at}} if value is not None else {}
        return _items({"now": NOW, "facts": facts})["nightly_reds"]
    night = {"line": "nightly nightly-20261223: ...", "ran_at": "2026-12-23T07:00:00Z",
             "checks": {"passed": 71, "of": 193, "failed": 7, "not_run": 115},
             "probes": {"passed": 68, "of": 501, "failed": 10, "not_run": 423},
             "failed_checks": ["placing", "askhelp", "app_menu", "follows", "invite", "bin", "firstminute"],
             "failed_probes": ["bigmodel", "controls", "detail", "edit", "empty_open", "features", "fetch_retry", "glyph", "mirror", "project"]}
    red = item(night)
    assert red["state"] == "lead" and red["next"].startswith("17 reds last night: bigmodel, controls"), red["next"]
    assert "snap" not in red["next"] and "probes 68 of 501" in red["next"]
    clean = {**night, "checks": {**night["checks"], "failed": 0, "passed": 170, "not_run": 23},
             "probes": {**night["probes"], "failed": 0, "passed": 440, "not_run": 61}, "failed_checks": [], "failed_probes": []}
    assert item(clean)["state"] == "done" and "None red" in item(clean)["next"]
    # None red, but a night that reached under half of them is no proof: 12-26 began 6 of 502 probes.
    thin = {**clean, "probes": {"passed": 6, "of": 502, "failed": 0, "not_run": 496}, "checks": {"passed": 5, "of": 193, "failed": 0, "not_run": 188}}
    assert item(thin)["state"] == "lead" and "reached only" in item(thin)["next"]
    # A summary of the kind before 12-26 has no counts; a night two days gone is the timer's.
    assert item({**night, "checks": None, "probes": None})["state"] == "lead"
    old = item({**clean, "ran_at": "2026-12-20T07:00:00Z"}, at="2026-12-20T07:00:00Z")
    assert old["state"] == "lead" and "No night has run since 2026-12-20" in old["next"]
    assert item(None)["state"] == "unknown"


def test_launch_facts_reads_the_nights_summary(tmp_path: Path) -> None:
    facts = _module("launch_facts")
    assert facts.checks_nightly(tmp_path, tmp_path) is None
    (tmp_path / "nightly-20261223.summary").write_text(
        "nightly nightly-20261223: origin/pre261 at 944127e07, 239 minutes, ended, preview https://x\n"
        "checks: 71 of 193 passed, 7 failed, 115 not run\n"
        "probes: 68 of 501 passed, 10 failed, 423 not run\n"
        "failed: 7 checks, beside others and alone: placing askhelp app_menu follows invite bin firstminute; "
        "10 probes: bigmodel controls detail edit empty_open features fetch_retry glyph mirror project\n"
        "not run: 115 checks: steps drawn; 423 probes: snap stability\n")
    (tmp_path / "nightly.latest").symlink_to("nightly-20261223.summary")
    got = facts.checks_nightly(tmp_path, tmp_path)
    assert got["line"].startswith("nightly nightly-20261223:") and re.fullmatch(r"\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ", got["ran_at"])
    assert got["checks"] == {"passed": 71, "of": 193, "failed": 7, "not_run": 115}
    assert got["probes"] == {"passed": 68, "of": 501, "failed": 10, "not_run": 423}
    assert got["failed_checks"][0] == "placing" and len(got["failed_checks"]) == 7
    assert got["failed_probes"] == ["bigmodel", "controls", "detail", "edit", "empty_open", "features", "fetch_retry", "glyph",
                                    "mirror", "project"]
    assert "snap" not in json.dumps(got)
    # The kind before 12-26: no counts read, and its "failed:" of every probe never begun is not taken for reds.
    (tmp_path / "nightly-20261222.summary").write_text("nightly nightly-20261222: ...\nchecks: 5 of 193 passed; not run yet: art\n"
                                                       "probes: 6 of 502 passed; failed: snap stability\n")
    (tmp_path / "nightly.latest").unlink()
    (tmp_path / "nightly.latest").symlink_to("nightly-20261222.summary")
    old = facts.checks_nightly(tmp_path, tmp_path)
    assert old["checks"] is None and old["probes"] is None and old["failed_probes"] == []


# The two shapes of a night's summary as tools/release/nightly.sh wrote them (bench/results/release-out): one
# that ended (nightly-20261223's words above), and nightly-20261228 under way, its first line and counts as written
# at 07:32Z after 272 minutes.
UNDER_WAY = ("nightly nightly-20261228: origin/pre261 at 7a0b11f12, 272 minutes, under way, preview https://brickworks-3e50qnril-xaxis-projects.vercel.app/app\n"
             "checks: 0 of 194 passed, 0 failed, 194 not run\n"
             "probes: 315 of 510 passed, 11 failed, 184 not run\n"
             "failed: 11 probes: edit mirror detail drag_cost docs_pages keep_text model_kinds catalogue_columns flow_models hungsteps cloud_follow\n"
             "not run: 194 checks: art io steps\n")
ENDED = ("nightly nightly-20261227: origin/pre261 at ff674d522, 239 minutes, ended, preview https://x\n"
         "checks: 170 of 194 passed, 2 failed, 22 not run\n"
         "probes: 470 of 510 passed, 3 failed, 37 not run\n"
         "failed: 2 checks, beside others and alone: builds lists; 3 probes: edit mirror detail\n"
         "not run: 22 checks: art; 37 probes: snap\n")


def test_a_night_under_way_is_never_the_nights_result(tmp_path: Path) -> None:
    import os
    facts = _module("launch_facts")
    under = tmp_path / "nightly-20261228.summary"
    under.write_text(UNDER_WAY)
    written = dt.datetime(2026, 12, 28, 7, 32, 11, tzinfo=dt.timezone.utc).timestamp()
    os.utime(under, (written, written))
    (tmp_path / "nightly.latest").symlink_to(under.name)
    # Under way, with no night ended before it: the result's fields empty, the run said alone.
    first = facts.checks_nightly(tmp_path, tmp_path)
    assert first["checks"] is None and first["line"] is None
    assert first["under_way"] == {"tag": "nightly-20261228", "since": "2026-12-28T03:00:11Z", "line": UNDER_WAY.split("\n")[0]}
    # With the night before ended: its counts and reds are the result.
    done = tmp_path / "nightly-20261227.summary"
    done.write_text(ENDED)
    os.utime(done, (written - 86400, written - 86400))
    got = facts.checks_nightly(tmp_path, tmp_path)
    assert got["line"].startswith("nightly nightly-20261227:") and got["ran_at"] == "2026-12-27T07:32:11Z"
    assert got["checks"] == {"passed": 170, "of": 194, "failed": 2, "not_run": 22}
    assert got["failed_probes"] == ["edit", "mirror", "detail"] and got["under_way"]["since"] == "2026-12-28T03:00:11Z"
    # Once it ends it is the result itself, with nothing under way.
    under.write_text(UNDER_WAY.replace("under way", "ended"))
    assert "under_way" not in facts.checks_nightly(tmp_path, tmp_path)
    # The real summaries: whatever shape the newest has, a night under way never reads as its counts.
    real = ROOT / "bench/results/release-out"
    if (real / "nightly.latest").exists():
        now = facts.checks_nightly(ROOT, real)
        head = now.get("under_way", {}).get("line") or now["line"]
        assert (", under way," in head) == ("under_way" in now)
        assert now["line"] is None or ", under way," not in now["line"]


def test_the_board_says_the_last_night_that_ended_and_the_one_under_way() -> None:
    def item(value: dict, now: str = "2026-12-28T07:35:00Z") -> dict:
        return _items({"now": now, "facts": {"checks.nightly": {"value": value, "at": "2026-12-28T07:32:11Z"}}})["nightly_reds"]
    going = {"tag": "nightly-20261228", "since": "2026-12-28T03:00:11Z", "line": UNDER_WAY.split("\n")[0]}
    ended = {"line": ENDED.split("\n")[0], "ran_at": "2026-12-27T07:32:11Z",
             "checks": {"passed": 170, "of": 194, "failed": 2, "not_run": 22}, "probes": {"passed": 470, "of": 510, "failed": 3, "not_run": 37},
             "failed_checks": ["builds", "lists"], "failed_probes": ["edit", "mirror", "detail"]}
    red = item({**ended, "under_way": going})
    assert red["state"] == "lead"
    assert red["next"] == ("5 reds the last night that ended (2026-12-27 07:32Z): edit, mirror, detail, builds, lists. The lead fixes each. "
                           "Checks 170 of 194 passed, probes 470 of 510. The next is under way since 03:00Z."), red["next"]
    assert "Checks 0 of 194" not in red["next"]
    clean = {**ended, "checks": {**ended["checks"], "failed": 0}, "probes": {**ended["probes"], "failed": 0}, "failed_checks": [], "failed_probes": []}
    assert item({**clean, "under_way": going})["next"].endswith("The next is under way since 03:00Z.")
    assert item({**clean, "under_way": going})["state"] == "done"
    # The first night of all, still running.
    alone = item({"line": None, "ran_at": None, "checks": None, "probes": None, "failed_checks": [], "failed_probes": [], "under_way": going})
    assert alone["state"] == "lead" and alone["next"] == "A night is under way since 03:00Z, and none that ended is read yet."
    # A fact written before launch_facts.py knew a night under way (the database's at 07:28Z on 12-28): its counts
    # are the run's so far, never the night's.
    before = item({"line": UNDER_WAY.split("\n")[0], "ran_at": "2026-12-28T07:32:11Z",
                   "checks": {"passed": 0, "of": 194, "failed": 0, "not_run": 194}, "probes": {"passed": 315, "of": 510, "failed": 11, "not_run": 184},
                   "failed_checks": [], "failed_probes": ["edit", "mirror"]})
    assert before["state"] == "lead" and before["next"] == "A night is under way since 03:00Z, and none that ended is read yet.", before["next"]
    # A night "under way" for over 12 hours has stopped: the lead looks.
    stuck = item({**ended, "under_way": going}, now="2026-12-28T16:00:00Z")
    assert stuck["state"] == "lead" and "has not ended in 12 hours" in stuck["next"]
    # The last finished night of the kind before 12-26 says no counts, and the run under way beside it.
    old = item({**ended, "checks": None, "probes": None, "under_way": going})
    assert old["next"] == "The last night's summary says no counts: the lead reads it (nightly.sh status). The next is under way since 03:00Z."


def test_the_launch_draft_and_the_reading_on_the_board() -> None:
    doc = "https://github.com/Xaxis/brickworks/blob/main/docs/LAUNCH_DAY.md"
    none = _items({"now": NOW})
    assert none["announce"]["state"] == "todo" and none["launch_capacity"]["state"] == "todo"
    assert "none yet" in none["launch_capacity"]["how"] and none["announce"]["links"] == []
    plan = {"launch.plan": {"value": {"where": "LDraw forums first, then Show HN", "at": "5 January", "drafted": "2026-12-24T01:00Z",
                                      "doc": "docs/LAUNCH_DAY.md"}, "at": "2026-12-24T03:00:00Z"}}
    drafted = _items({"now": NOW, "facts": plan})["announce"]
    assert drafted["state"] == "you" and "LDraw forums first, then Show HN" in drafted["next"] and "When: 5 January" in drafted["next"]
    assert [one["href"] for one in drafted["links"]] == [doc] and "2026-12-24 01:00Z" in drafted["how"]
    # A yes after the draft was made stands, though launch_facts.py wrote the fact again later.
    yes = _items({"now": NOW, "facts": plan, "notes": [{"item": "announce", "choice": "approve", "at": "2026-12-24T02:00:00Z"}]})
    assert yes["announce"]["state"] == "lead"
    old_yes = _items({"now": NOW, "facts": plan, "notes": [{"item": "announce", "choice": "approve", "at": "2026-12-23T02:00:00Z"}]})
    assert old_yes["announce"]["state"] == "you"
    # A doc named oddly still links the draft, never somewhere else.
    odd = _items({"now": NOW, "facts": {"launch.plan": {**plan["launch.plan"], "value": {**plan["launch.plan"]["value"], "doc": "../x"}}}})
    assert [one["href"] for one in odd["announce"]["links"]] == [doc]

    reading = {"first": "the surge check", "at": "about 800 visitors in one hour", "open_lead": ["narrow the rule"],
               "open_yours": ["the surge line on launch day"], "read_at": "2026-12-24T01:00Z", "doc": "docs/LAUNCH_DAY.md"}
    held = lambda value, notes=(): _items({"now": NOW, "facts": {"launch.capacity": {"value": value, "at": "2026-12-24T03:00:00Z"}},  # noqa: E731
                                           "notes": list(notes)})["launch_capacity"]
    mine = held(reading)
    assert mine["state"] == "you" and mine["how"] == "the lead's reading of 2026-12-24 01:00Z"
    assert "First to break: the surge check, at about 800 visitors in one hour." in mine["next"] and "Your call: the surge line" in mine["next"]
    assert "The lead's: narrow the rule." in mine["next"] and [one["href"] for one in mine["links"]] == [doc]
    assert [c["id"] for c in mine["choices"]] == ["raise", "keep"]
    chose = held(reading, [{"item": "launch_capacity", "choice": "keep", "at": "2026-12-24T02:00:00Z"}])
    assert chose["state"] == "lead" and "You chose: Keep it at 6 GB an hour." in chose["next"]
    # A choice made before this reading is not its answer.
    assert held(reading, [{"item": "launch_capacity", "choice": "keep", "at": "2026-12-23T02:00:00Z"}])["state"] == "you"
    assert held({**reading, "open_lead": []}, [{"item": "launch_capacity", "choice": "raise", "at": "2026-12-24T02:00:00Z"}])["state"] == "done"
    assert held({**reading, "open_lead": [], "open_yours": []})["state"] == "done"


def _days(*spans: tuple[str, str], ended: str | None = None) -> list[dict]:
    return [{"starts_on": a, "ends_on": b, "ended_at": ended} for a, b in spans]


def test_a_quick_build_and_a_month_set_for_the_week_ahead() -> None:
    """challengecycle: the quick builds ran out on 20 December with nothing said. Each calendar's line is the lead's
    while nothing is open or starts within 7 days, or while what is set runs out within 7 days; done past that."""
    weeks = [("2026-12-28", "2027-01-03"), ("2027-01-04", "2027-01-10"), ("2027-01-11", "2027-01-17"), ("2027-01-18", "2027-01-24"), ("2027-01-25", "2027-01-31"),
        ("2027-02-01", "2027-02-07"), ("2027-02-08", "2027-02-14"), ("2027-02-15", "2027-02-21")]
    months = [("2026-12-01", "2026-12-31"), ("2027-01-01", "2027-01-31"), ("2027-02-01", "2027-02-28")]
    now = "2026-12-26T00:30:00Z"
    none = _items({"now": now, "challenges": {"weeks": _days(("2026-12-14", "2026-12-20")), "months": _days(*months)}})
    assert none["quick_builds_ahead"]["state"] == "lead" and none["quick_builds_ahead"]["area"] == "web"
    assert none["quick_builds_ahead"]["next"].startswith("No quick build is open or set to start in the next 7 days")
    assert "tools/challenges/plan_set.py" in none["quick_builds_ahead"]["next"]
    assert none["challenge_ahead"]["state"] == "done" and none["challenge_ahead"]["next"] == "Monthly challenges are set through 28 February 2027."
    eight = _items({"now": now, "challenges": {"weeks": _days(*weeks), "months": _days(*months)}})
    assert eight["quick_builds_ahead"]["state"] == "done"
    assert eight["quick_builds_ahead"]["next"] == "Quick builds are set through 21 February 2027."
    # Six days before they run out: the lead's again, saying when.
    late = _items({"now": "2027-02-16T09:00:00Z", "challenges": {"weeks": _days(*weeks), "months": _days(*months)}})
    assert late["quick_builds_ahead"]["state"] == "lead"
    assert late["quick_builds_ahead"]["next"].startswith("Quick builds are set only through 21 February 2027:")
    assert late["challenge_ahead"]["state"] == "done"
    # A week the owner ended early counts no more; a month that ends in 4 days with none after is the lead's.
    ended = _items({"now": now, "challenges": {"weeks": _days(("2026-12-28", "2027-01-03"), ended="2026-12-27T10:00:00Z"),
                                               "months": _days(("2026-12-01", "2026-12-29"))}})
    assert ended["quick_builds_ahead"]["state"] == "lead" and ended["challenge_ahead"]["state"] == "lead"
    assert ended["challenge_ahead"]["next"].startswith("Monthly challenges are set only through 29 December 2026:")
    # Not read: not known, never a guess.
    unread = _items({"now": now, "challenges": None})
    assert unread["quick_builds_ahead"]["state"] == "unknown" and unread["challenge_ahead"]["state"] == "unknown"


def test_a_sentence_for_it_moves_is_the_owners_to_accept_and_nothing_changes_without_it() -> None:
    """challengecycle: January's It moves stays as the owner set it. One sentence for a first model is proposed on the
    board, with its exact text and what it changes; the lead adds it only after the owner's yes."""
    done = subprocess.run(["node", "--input-type=module", "-e", "import { PROPOSALS, MONTHS } from './api/_prompt_plan.js';"
                           "process.stdout.write(JSON.stringify({ asked: PROPOSALS[0], month: MONTHS[0] }));"],
                          cwd=ROOT, capture_output=True, text=True, timeout=60)
    assert done.returncode == 0, done.stderr
    plan = json.loads(done.stdout)
    asked, told = plan["asked"], plan["month"]
    month = {"id": 110, "title": "It moves", "brief": told["brief"], "starts_on": "2027-01-01", "ends_on": "2027-01-31", "ended_at": None}
    state = lambda months, notes=None, now="2026-12-26T09:00:00Z": {  # noqa: E731
        "now": now, "challenges": {"weeks": [], "months": months}, "notes": notes or []}
    item = _items(state([month]))["it_moves_first_model"]
    assert item["state"] == "you" and item["area"] == "web" and [c["id"] for c in item["choices"]] == ["add", "keep"]
    assert f"“{asked['sentence']}”" in item["next"] and "Only the brief changes: its title, days, rules and groups stay." in item["next"]
    values = {one["name"]: one["value"] for one in item["values"]}
    assert values["The sentence"] == asked["sentence"] and values["Its brief would read"] == f"{told['brief']} {asked['sentence']}"
    assert values["What it changes"].startswith("Challenge 110's brief gains that sentence at its end.")
    chose = lambda choice: [{"item": "it_moves_first_model", "choice": choice, "at": "2026-12-26T10:00:00Z"}]  # noqa: E731
    yes = _items(state([month], chose("add")))["it_moves_first_model"]
    assert yes["state"] == "lead" and asked["sentence"] in yes["next"] and "and nothing else" in yes["next"]
    assert _items(state([month], chose("keep")))["it_moves_first_model"]["state"] == "parked"
    added = _items(state([{**month, "brief": f"{told['brief']} {asked['sentence']}"}]))["it_moves_first_model"]
    assert added["state"] == "done"
    assert _items(state([month], now="2027-02-02T09:00:00Z"))["it_moves_first_model"]["state"] == "parked"
    assert _items(state([{**month, "title": "Something else"}]))["it_moves_first_model"]["state"] == "parked"
    assert _items({"now": "2026-12-26T09:00:00Z", "challenges": None})["it_moves_first_model"]["state"] == "unknown"


def test_launch_facts_reads_the_draft(tmp_path: Path) -> None:
    facts = _module("launch_facts")
    # The draft in this tree gives both facts, and its summary is at most five lines.
    found = facts.launch_doc()
    plan, reading = found["launch.plan"], found["launch.capacity"]
    assert plan["where"] and plan["at"] and plan["doc"] == "docs/LAUNCH_DAY.md" and re.fullmatch(r"\d{4}-\d\d-\d\dT\d\d:\d\dZ", plan["drafted"])
    assert reading["first"] and reading["at"] and re.fullmatch(r"\d{4}-\d\d-\d\dT\d\d:\d\dZ", reading["read_at"])
    text = (ROOT / "docs/LAUNCH_DAY.md").read_text()
    summary = text.split("\n\n")[1].splitlines()
    assert len(summary) <= 5 and summary[0].startswith("**Where:**"), summary
    # Every post to paste carries the disclaimer docs/TRADEMARKS.md asks for, word for word.
    disclaimer = "LEGO® is a trademark of the LEGO Group of companies which does not sponsor, authorize or endorse this site."
    posts = re.split(r"^### \d\. ", text.split("## What: the posts, ready to paste")[1].split("\n## ")[0], flags=re.M)[1:]
    assert len(posts) == 6 and all(disclaimer in post for post in posts), [post.splitlines()[0] for post in posts if disclaimer not in post]
    # A draft of its own: Open nothing, items of the lead's and yours, and the lines missing.
    draft = tmp_path / "LAUNCH_DAY.md"
    draft.write_text("# Launch day (drafted 2027-01-02T09:30Z)\n\n**Where:** [Show HN](https://x) first.\n**When:** a `Tuesday`.\n\n"
                     "**Verdict** (the lead's reading of 2027-01-02T09:30Z): first to break is nothing we know, at 50,000 visitors in a day. "
                     "Open: nothing.\n")
    got = facts.launch_doc(draft)
    assert got["launch.plan"] == {"where": "Show HN first", "at": "a Tuesday", "drafted": "2027-01-02T09:30Z", "doc": "docs/LAUNCH_DAY.md"}
    assert got["launch.capacity"]["open_lead"] == [] and got["launch.capacity"]["open_yours"] == []
    assert got["launch.capacity"]["at"] == "50,000 visitors in a day" and got["launch.capacity"]["first"] == "nothing we know"
    draft.write_text("**Where:** here\n\n**Verdict** (the lead's reading of 2027-01-02T09:30Z): first to break is the mail, at 10 a second. "
                     "Open: you: a plan for Resend; the lead: a pace.\n")
    got = facts.launch_doc(draft)
    assert "launch.plan" not in got and got["launch.capacity"]["open_yours"] == ["a plan for Resend"]
    assert got["launch.capacity"]["open_lead"] == ["a pace"]
    assert facts.launch_doc(tmp_path / "none.md") == {}


# --- The box's facts -------------------------------------------------------------


def test_launch_facts_reads_names_never_values(tmp_path: Path) -> None:
    facts = _module("launch_facts")
    (tmp_path / ".env").write_text("APPLE_SIGN_P12=/secret/path.p12\nexport APPLE_NOTARY_KEY_ID='KEYID123'\nAZURE_CLIENT_SECRET=\n"
                                   "SUPABASE_SECRET_KEY=nope\n")
    keys = facts.signing_keys(tmp_path)
    assert keys == {"present": ["APPLE_SIGN_P12", "APPLE_NOTARY_KEY_ID"]}
    assert "secret" not in json.dumps(keys) and "KEYID123" not in json.dumps(keys)
    built = tmp_path / "build/desktop-nightly/20261223-1929-abc-0.0.1223"
    built.mkdir(parents=True)
    (built / "build.json").write_text(json.dumps({"version": "0.0.1223", "commit": "abc", "files": [
        {"os": "linux", "kind": "deb"}, {"os": "macos", "kind": "dmg"}, {"os": "windows", "kind": "installer"}]}))
    (built / "summary.txt").write_text("Brickworks 0.0.1223, a nightly build of x = abc, 2026-12-23T19:29:22Z\n"
                                       "signing: macOS: signed with the Developer ID, notarised and stapled (rcodesign); Windows: unsigned: no Azure\n"
                                       "READY desk-0.0.1223 in 85 min: every package built\n")
    newest = facts.builds(tmp_path)
    assert newest["macos"] == {"version": "0.0.1223", "commit": "abc", "kind": "nightly", "at": "2026-12-23T19:29:22Z", "verdict": "READY",
                               "signed": True}
    assert newest["windows"]["signed"] is False and newest["linux"]["signed"] is None
    state = tmp_path / "state"
    state.mkdir()
    (state / "cost_guard.log").write_text("2026-12-23T21:10Z last hour: 1 requests, 0.2 GB; surge rule active=no\n"
                                          "2026-12-23T21:10Z brickworks today (LA 2026-12-23): $0.89; this cycle: $4.80; the team's cycle so far: $44.99\n"
                                          "2026-12-23T21:25Z last hour: 2 requests, 0.3 GB; surge rule active=no\n")
    guard = facts.cost_guard(state)
    assert guard["last_run"] == "2026-12-23T21:25Z" and guard["today_usd"] == 0.89 and guard["cycle_usd"] == 4.8


# --- The API against the SQL --------------------------------------------------------


@functools.cache
def _api() -> dict:
    done = subprocess.run(["node", "tests/fixtures/launch/api_check.mjs"], cwd=ROOT, env=postgres_env(), capture_output=True,
                          text=True, timeout=240)
    assert done.returncode == 0, done.stderr[-3000:]
    got = json.loads(done.stdout.strip().splitlines()[-1])
    assert "error" not in got, got.get("error")
    return got


def test_the_board_and_its_notes_against_the_sql() -> None:
    got = _api()
    # Before the file: the board still draws, says it is not ready, and a note waits for the file.
    assert got["before"]["status"] == 200 and got["before"]["ready"] is False and got["before"]["weekly"] == "unknown"
    assert got["note_before"] == 503
    # Signed out 401, anybody but the owner 404, and nothing kept.
    assert got["gate"] == [401, 404, 401, 404] and got["notes_after_gate"] == 0
    assert got["board"]["google"] == "done" and got["board"]["github"] == "you" and got["board"]["leaks"] == []
    assert got["board"]["leftovers"].startswith("7 test challenges") and got["counts"]["test_challenges"] == 7
    assert got["counts"]["crashes_week"] == 1 and got["counts"]["signups_14d"] == 0
    assert got["refused"] == {"no_item": 422, "proto": 422, "no_words": 400, "blank": 400, "long": 400, "bad_choice": 422,
                              "done_not_owner_step": 422}
    assert got["kept"] == {"status": 200, "item": "general", "audit": "number"}
    assert got["choice"] == got["done"] == got["test_note"] == 200
    assert got["after"] == {"test_data": "lead", "mac_signing": "lead", "general": ["The launch: after New Year."], "mac_notes": 1}
    assert got["tests_view"] == ["a check's own"]
    assert [row["by"] for row in got["rows"]] == ["owner@example.com"] * 4 and [row["test"] for row in got["rows"]] == [False] * 3 + [True]
    assert [(row["target"], row["status"]) for row in got["audit"]][-4:] == [("general", 200), ("test_data", 200), ("mac_signing", 200),
                                                                              ("general", 200)]
    assert got["facts"] == ["desktop.nightly@2026-12-23T19:29:23Z"] and got["weekly"]["state"] == "done"
    assert got["privileges"] == [
        {"role": "anon", "notes": False, "facts": False, "read": False, "add": False},
        {"role": "authenticated", "notes": False, "facts": False, "read": False, "add": False},
        {"role": "service_role", "notes": False, "facts": False, "read": True, "add": True}]
    assert got["rls"] == ["launch_facts:true", "launch_notes:true"]
