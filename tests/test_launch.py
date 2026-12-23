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
