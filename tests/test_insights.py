"""How the site and the studio are used, counted (insights, 2026-11-18; docs/ANALYTICS.md, /admin › Analytics).

tests/fixtures/insights/db_check.mjs applies supabase/analytics.sql twice in
a Postgres of its own (pg.mjs) and asks it: who may reach the rows, what a
beacon keeps and lets go, the caps, the read from the raw rows, the cron's
rollup held against those rows kind by kind, the read again from the rollup,
deleted accounts' rows, and forgetting after 30 days. api_check.mjs drives
the real handlers (api/plans.js's tally and cron, api/admin.js's read,
api/mcp.js's count of a tool call) with that Postgres answering their rpc
calls. names_check.mjs runs web/tally.js's names in node. attacks_check.mjs
is the review's attacks on the fixed tree (infix, 2026-11-18; inreview's
db_attacks.mjs and its own three), each beside the honest path. Each needs
node's pg and Postgres, found by tools/pgwhere.mjs; without them it fails
(skips only on a box set NO_POSTGRES=1). Both SQL files are applied,
analytics2.sql over analytics.sql, as the live project has them.
"""

from __future__ import annotations

import functools
import json
import re
import subprocess
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from pgwhere import postgres_env  # noqa: E402

SQL = (ROOT / "supabase/analytics.sql").read_text()
TALLY = (ROOT / "web/tally.js").read_text()
COUNTING = (ROOT / "web/counting.js").read_text()


def _run(script: str, env: dict | None, timeout: int = 240) -> dict:
    done = subprocess.run(["node", script], cwd=ROOT, capture_output=True, text=True, timeout=timeout, env=env,
                          stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stderr[-3000:]
    got = json.loads(done.stdout.strip().splitlines()[-1])
    assert "error" not in got, got.get("error")
    return got


@functools.cache
def _db() -> dict:
    return _run("tests/fixtures/insights/db_check.mjs", postgres_env())


@functools.cache
def _attacks() -> dict:
    return _run("tests/fixtures/insights/attacks_check.mjs", postgres_env(), timeout=400)


@functools.cache
def _api() -> dict:
    return _run("tests/fixtures/insights/api_check.mjs", postgres_env())


@functools.cache
def _names() -> dict:
    return _run("tests/fixtures/insights/names_check.mjs", None, timeout=60)


# --- The SQL ------------------------------------------------------------------


def test_the_sql_only_adds() -> None:
    # Additive: applied again, nothing changes; nothing dropped or altered
    # but its own.
    assert _db()["again"] == "ok"
    for line in SQL.splitlines():
        if re.match(r"\s*(drop|alter|truncate|delete)\b", line, re.I):
            assert re.search(r"insights_", line), line


def test_nobody_but_the_servers_functions_reach_a_row() -> None:
    roles = _db()["roles"]
    assert roles["anon_reads"].startswith("permission denied")
    assert roles["signed_in_reads"].startswith("permission denied")
    # Not even the server's key reads a table: only the functions.
    assert roles["server_reads_table"].startswith("permission denied")
    assert roles["anon_takes"].startswith("permission denied")
    assert roles["server_takes"] == roles["server_reads"] == "ok"


def test_a_beacon_keeps_only_what_may_be_kept() -> None:
    got = _db()
    assert got["take_a"] == 6 and got["take_b"] == 16 and got["take_b2"] == 1
    # One visit over two beacons: its first page kept, its seconds added up,
    # its last act the latest.
    assert got["visit_b"]["landing"] == "/app" and got["visit_b"]["beacons"] == 2 and got["visit_b"]["seconds"] == 360
    assert got["visit_b"]["last_act"] == "press:render_go" and got["visit_b"]["studio"] is True
    # A name with an address in it, words typed, another surface, an unknown
    # kind, a row that is not one: let go. A count past 10,000 is 10,000; a
    # time below 0 is none; seconds past an hour are an hour.
    assert got["take_bad"] == 2
    assert got["bad_events"] == [{"name": "/x", "n": 10000, "ms": None}, {"name": "/y", "n": 1, "ms": None}]
    assert got["bad_visit"] == {"landing": None, "source": None, "channel": "direct", "device": "desktop", "lang": "en",
                                "account": None, "seconds": 3600}
    assert got["bad_id"] == 0
    # A studio neither yes nor no is no; an about that is a list is nothing.
    assert got["take_odd"] == [0, 1]
    assert got["odd_visits"] == [{"visit": "fffffffffffffff7", "studio": False, "landing": "/app"},
                                 {"visit": "ggggggggggggggg8", "studio": False, "landing": None}]


def test_the_caps_hold() -> None:
    got = _db()
    assert got["take_many"] == 80
    # Past the day's rows, no new visit; a tool call has a budget of its own.
    assert got["flood"] == 0 and got["flood_visit"] == 0 and got["flood_call"] is True


def test_no_row_holds_an_address_words_or_an_id() -> None:
    assert _db()["leaks"] == []
    assert _api()["leaks"] == []
    assert _api()["answers_leak"] == []


def test_the_read_writes_nothing_and_the_rollup_reads_the_same() -> None:
    got = _db()
    assert got["read_wrote"] == {"rollups": 0, "days": 0}
    assert got["read_same_before_and_after"] is True
    # analytics2.sql applied again deletes nothing and marks nothing a test's.
    assert got["again_keeps"]["before"] == got["again_keeps"]["after"] and got["again_keeps"]["before"]["days"] > 0
    assert got["unrolled"] == [got["rolled_days"][0]["day"]] and got["unrolled_after"] == 0


def test_the_rollup_is_right_against_the_rows_it_was_made_from() -> None:
    held = _db()["held"]
    assert len(held) >= 8, held
    for row in held:
        assert row["rolled"] == row["held"], row
        assert row["rolled_visits"] == row["held_visits"], row
        assert row["rolled_ok"] == row["held_ok"] and row["rolled_failed"] == row["held_failed"], row
        if row["held_p50"] is not None:
            assert abs(row["rolled_p50"] - row["held_p50"]) < 0.01, row


def test_the_rollup_keeps_reach_sources_and_plans() -> None:
    got = _db()
    assert {one["name"]: one["visits"] for one in got["reach"]} == {"part": 1, "save": 1, "signed_in": 1, "studio": 1, "visit": 4}
    assert {(one["name"], one["channel"], one["device"]): one["visits"] for one in got["visit_rows"]} == {
        ("google.com", "search", "desktop"): 1, ("(none)", "direct", "desktop"): 2, ("reddit.com", "social", "phone"): 1}
    # An account's plan as the server said it; signed out is none.
    assert got["plan_rows"] == [{"plan": "free", "signed_in": True}, {"plan": "none", "signed_in": False},
                                {"plan": "tester", "signed_in": True}]
    assert got["firsts"] == [{"account": "a1" * 12, "part": True, "save": True, "channel": "search", "source": "google.com"}]


def test_the_read_answers_every_section() -> None:
    live = _db()["live"]
    assert live["day"]["visits"] == 4 and live["day"]["calls"] == 2 and live["day"]["published"] == 1
    assert live["funnel"]["signups"] == 2 and live["funnel"]["first_part"] == 1 and live["funnel"]["published"] == 1
    assert live["campaigns"][0]["campaign"] == "bw-abcdefghij"
    assert [one["channel"] for one in live["channels"]] == ["direct", "search", "social"]
    calls = {one["name"]: one for one in live["used"] if one["kind"] == "call"}
    assert calls["place_part"]["failed"] == 1 and calls["look_at_model"]["ok"] == 1
    assert live["retention"] and live["speed"]
    assert _db()["phone"]["visits"] == 1
    # The checks' own are read apart from everyone's.
    assert _db()["tests_read"]["visits"] == 2


def test_where_visits_stopped_is_each_visits_last_act() -> None:
    leave = _db()["leave"]
    assert [(one["surface"], one["name"], one["visits"]) for one in leave] == [("studio", "press:render_go", 1)]


def test_a_deleted_accounts_rows_go_and_a_short_listing_deletes_nothing() -> None:
    got = _db()
    assert got["daily"]["accounts_gone"] == 1 and got["daily"]["listing_failed"] is False
    assert got["h2_left"] == {"days": 0, "firsts": 0, "visits": 0, "events": 0}
    # An empty listing (a failed read) is not every account deleted, nor one
    # much shorter than the last that went through.
    assert got["daily_empty"]["listing_failed"] is True and got["daily_empty"]["accounts_gone"] == 0
    assert got["daily_short"]["listing_failed"] is True and got["daily_short"]["accounts_gone"] == 0
    assert got["h1_kept"] == 1


def test_raw_rows_go_after_30_days_and_the_rollup_stays() -> None:
    got = _db()
    assert got["forgot"]["events"] > 0 and got["forgot"]["visits"] > 0
    assert got["after"]["events"] == 0 and got["after"]["visits"] == 0 and got["after"]["days"] > 0


# --- The beacon's route ---------------------------------------------------------


def test_a_browser_that_says_no_sends_nothing_that_is_kept() -> None:
    got = _api()
    for key in ("dnt", "gpc", "eu_no_yes", "eu_false", "eu_string", "not_json", "too_big", "bad_visit"):
        assert got[key]["status"] == 204 and got[key]["kept"] == 0, (key, got[key])
    for key in ("plain", "as_text", "dnt_zero", "eu_yes", "us"):
        assert got[key]["status"] == 204 and got[key]["kept"] == 1, (key, got[key])
    assert got["get"] == 405


def test_only_production_rows_are_peoples() -> None:
    got = _api()
    assert got["preview_test"] is True
    # A boolean sent as false, or as words, is as absent. Every deployment is
    # a production one, so a preview's host is a check's, and so is a test
    # account's beacon on the live site (inreview H1).
    assert got["production"] == {"plain": False, "check": True, "check_false": False, "check_string": False,
                                 "preview_host": True, "www": False, "test_account": True, "person": False}


def test_an_account_is_kept_only_as_its_hash() -> None:
    got = _api()["account"]
    assert got["kept"] == got["hash"] and got["length"] == 24
    # Only its own sign-in says whose a visit is: never a beacon's word, nor
    # a token that does not check out (inreview H3, M1).
    assert got["bad_who"] is None and got["said_who"] is None and got["forged_bearer"] is None
    assert got["header_bearer"] is True


def test_a_studio_visit_lands_whole() -> None:
    rows = {(one["kind"], one["name"]): one for one in _api()["studio_rows"]}
    assert rows[("tool", "paint")]["n"] == 3 and rows[("tool", "paint")]["ms"] == 4200
    assert rows[("run", "simulate")]["ok"] is True and rows[("part", "placed")]["n"] == 4
    assert rows[("milestone", "first_save")]["ms"] == 42000 and rows[("load", "studio_ui")]["ms"] == 6100


# --- The owner's read and the cron ----------------------------------------------


def test_the_read_is_the_owners_alone() -> None:
    got = _api()
    # Signed out 401, as every console op; anybody else 404, as a route that
    # is not there.
    assert got["read_signed_out"] == 401 and got["read_stranger"] == 404
    read = got["read"]
    assert read["status"] == 200 and read["ready"] is True and read["tests"] is True and read["hashed"] is True
    # Everyone but the owner unless asked.
    assert read["filters"] == {"plan": "!owner"}
    assert read["today"]["visits"] == 14 and read["today"]["signups"] == 1 and read["today"]["builders"] == 1
    # An account seen on several visits is one visitor.
    assert read["today"]["visitors"] == 12
    assert read["funnel"]["first_part"] == read["funnel"]["first_save"] == 1
    assert read["tools"][0]["name"] == "paint" and read["runs"][0]["ok"] == 1
    # Controls the studio has: a made-up one never lands.
    assert read["seen"] == ["parts_find", "render_close"]
    assert got["read_accounts_sent"] == [{"plan": "free", "hashed": True}]


def test_the_reads_filters_and_range() -> None:
    got = _api()
    assert got["read_phone"] == {"status": 200, "filters": {"device": "phone", "signed": True}, "visits": 0}
    assert got["read_backwards"]["status"] == 400 and got["read_too_long"] == 400


def test_the_cron_is_vercels_and_rolls_a_day_once() -> None:
    got = _api()
    assert got["cron_anyone"] == 401
    assert got["cron"] == {"status": 200, "rolled": 1, "gone": 0}
    assert got["cron_plans_sent"] == ["free", "free", "owner"] and got["cron_listed"] == 3
    assert got["cron_again"] == {"status": 200, "rolled": 0}
    assert got["logged"] == []


def test_a_tool_call_is_counted_however_it_ended() -> None:
    got = _api()["mcp"]
    assert got["stopped"] is True and got["tabs"] is True and got["listed"] is True
    # The call the relay stopped on: failed. The relay's own tool: timed, and
    # whether it went from what it answered (inreview L6). Neither keeps an
    # account: a person's choice not to be counted lives in their browser,
    # which a tool call does not come from (inreview M4). The list: not a call.
    assert got["counted"] == [{"tool": "look_at_model", "ok": False, "timed": False, "mine": False, "none": True},
                              {"tool": "tabs", "ok": True, "timed": True, "mine": False, "none": True}]


# --- The page's names -----------------------------------------------------------


def test_names_are_only_what_code_names() -> None:
    names = _names()["names"]
    assert names["Paint"] == "paint" and names["accents"] == "unicode_tool" and names["fullwidth"] == "paint"
    assert names["zero_width"] == "paint" and names["spaces"] == "render_go" and names["digits"] == "step_#_of_#"
    # An address is never kept, even mangled.
    assert names["at"] == "" and names["markup"] == "bx/b" and len(names["long"]) == 60
    assert names["empty"] == names["null"] == ""
    assert _names()["names_digits"] == "res://src/ui/main.gd:1234"


def test_a_page_is_its_template_never_its_id() -> None:
    pages = _names()["pages"]
    assert pages["model"] == {"name": "/m/:id", "lang": "en"}
    assert pages["version_de"] == {"name": "/m/:id/v/:n", "lang": "de"}
    assert pages["profile"]["name"] == "/u/:handle" and pages["challenge"]["name"] == "/c/:id"
    assert pages["set"]["name"] == "/library/set/:n" and pages["app"]["name"] == pages["build"]["name"] == "/app"
    # Talk's pages, the server's (api/_talk.js): a thread never by its number.
    assert pages["talk"] == {"name": "/talk", "lang": "en"} and pages["talk_board_de"] == {"name": "/talk/b/:board", "lang": "de"}
    assert pages["talk_thread"]["name"] == pages["talk_bare"]["name"] == "/talk/t/:n"
    assert pages["talk_new"] == {"name": "/talk/new", "lang": "fr"}
    assert pages["unknown"]["name"] == "/other" and pages["canonical_odd"]["name"] == "/other"
    assert pages["canonical"]["name"] == "/gallery" and pages["canonical_fr"] == {"name": "/gallery", "lang": "fr"}
    assert pages["said_es"]["lang"] == "es"


def test_a_visits_source_is_names_only() -> None:
    sources = _names()["sources"]
    assert sources["desk"] == {"channel": "social", "source": "reddit", "medium": "social", "campaign": "bw-abcdefghij"}
    # The desk's campaigns join its posts by their ids, digits and all.
    assert sources["desk_digits"]["campaign"] == "bw-k3j2h1g0f9"
    assert sources["google"]["channel"] == "search" and sources["google"]["source"] == "google.com"
    assert sources["chatgpt"]["channel"] == "ai" and sources["paid"]["channel"] == "paid"
    assert sources["mail"]["channel"] == "email" and sources["own"]["channel"] == "direct"
    assert sources["blog"] == {"channel": "referral", "source": "someones-blog.example", "medium": None, "campaign": None}
    assert sources["digit_host"]["source"] == "9to5mac.com"
    assert sources["email_source"]["source"] is None
    assert sources["bad"]["channel"] == "direct"
    assert "ada" not in json.dumps(sources) and "lovelace" not in json.dumps(sources)


def test_a_device_is_its_kind() -> None:
    devices = _names()["devices"]
    assert devices["iphone"] == {"device": "phone", "browser": "safari", "os": "ios"}
    assert devices["ipad"] == {"device": "tablet", "browser": "safari", "os": "ios"}
    assert devices["mac"]["device"] == "desktop" and devices["android"]["device"] == "phone"
    assert devices["android_tablet"]["device"] == "tablet" and devices["edge"]["browser"] == "edge"
    assert devices["firefox_linux"] == {"device": "desktop", "browser": "firefox", "os": "linux"}


def test_said_no_nothing_starts() -> None:
    assert _names()["sent_when_no"] == 0 and _names()["started_when_no"] is False


# --- What the page reads ---------------------------------------------------------


def test_the_collector_never_reads_what_people_type_or_see() -> None:
    # No field's value (a layout shift's entry.value is a number), no page
    # text, no file or model name.
    assert not re.search(r"(?<!entry)\.value\b", TALLY)
    for said in ("textContent", "innerText", "innerHTML", "selection", "clipboard", "files["):
        assert said not in TALLY, said
    # It asks counting.js before anything.
    assert "if (!counting()) return" in TALLY or "counting()" in TALLY
    assert "navigator.globalPrivacyControl === true" in COUNTING and '"brickworks.counting"' in COUNTING


def test_the_beacon_loads_after_the_first_screen() -> None:
    theme = (ROOT / "web/theme.js").read_text()
    shell = (ROOT / "src/boot/shell.html").read_text()
    assert 'import("/tally.js")' in theme and "requestIdleCallback" in theme
    assert 'import("/tally.js")' in shell
    # Nothing on a page loads it but those two.
    for page in (ROOT / "web").glob("*.html"):
        assert not re.search(r"<script[^>]*tally\.js|import\([\"']/tally\.js", page.read_text()), page.name


def test_no_turn_of_the_counter_takes_a_frame() -> None:
    # Each of its timers and handlers alone, on a studio of 3,000 controls
    # (more than any real one), ten minutes of it: never 16 ms of a frame.
    got = _run("tests/fixtures/insights/frame_check.mjs", None, timeout=60)
    assert got["controls"] == 3000 and got["beacons"] >= 40
    assert set(got["slowest"]) >= {"each_second", "a_press", "a_command", "a_beacon", "a_frame", "leaving"}, got["slowest"]
    assert all(ms < 16 for ms in got["slowest"].values()), got["slowest"]
    # A beacon stays small: 80 rows and 400 names at most.
    assert got["largest_beacon"] < 16000


# --- The review's attacks (infix, inreview-2026-11-18) ----------------------------


def test_previews_and_test_accounts_never_write_peoples_rows() -> None:
    got = _attacks()["A_preview_mcp_real"]
    # A tester's calls anywhere, and a person's on a preview, are tests; a
    # made-up tool name is no row at all; none keeps an account.
    assert [(one["test"], one["account_kept"]) for one in got["rows"]] == [(True, False), (True, False), (False, False)]
    assert got["owners_real_view_today_calls"] == 1


def test_one_beacon_counts_at_most_a_kinds_most() -> None:
    assert _attacks()["B_one_beacon_inflates"]["likes_counted"] == 20


def test_a_visit_is_an_account_only_by_its_own_sign_in() -> None:
    assert _attacks()["C_who_unverified"] == {"kept_as_victims_hash": False, "forged_bearer_kept_as_victim": False,
                                              "own_sign_in_kept_as_victim": True}


def test_made_up_names_never_land_and_seen_counts_against_the_cap() -> None:
    got = _attacks()
    assert got["D_seen_uncapped"]["seen_rows_added"] == 0 and got["D_seen_uncapped"]["real_names_added_at_cap"] == 0
    assert got["F_used_unbounded"]["read_used_entries"] <= 5


def test_a_flooded_day_is_sampled_said_and_calls_go_on() -> None:
    got = _attacks()["E_flood_blinds_day"]
    assert got["mcp_call_kept"] is True and got["turned_away"] >= 1
    soft = got["past_soft"]
    assert soft["weight"] == 8 and 0 < soft["kept"] < soft["new_visits"]
    assert soft["today_said"]["sampled"] == soft["new_visits"] - soft["kept"]
    assert soft["today_visits_said"] >= soft["kept"] * 8
    # One address cannot fill the day; another is not held back by it.
    assert _attacks()["M3_bucket"] == {"sent": 120, "kept": 40, "another_address_kept": 1}


def test_the_owners_read_is_bounded_whatever_was_sent() -> None:
    most = _attacks()["F_used_unbounded"]["most"]
    assert most["status"] == 200 and most["days"] == 401
    assert most["read_bytes"] < 150000, most["bytes_by_list"]
    assert most["seen"] <= 100 and most["speed"] <= 100 and most["sources"] <= 50 and most["campaigns"] <= 50


def test_a_deleted_accounts_rows_go_whatever_hashes_were_forged() -> None:
    got = _attacks()["G_deletion_blocked"]
    assert got["first_cron_gone"] == 8 and got["deleted_accounts_rows_left"] == 0 and got["rows_left_next_day"] == 0
    assert got["erase_at_once"]["rows_before"] > 0 and got["erase_at_once"]["rows_after"] == 0
    assert got["short_listing"]["listing_failed"] is True and got["short_listing"]["gone"] == 0
    # Deleting an account forgets it there and then (api/_erase.js).
    assert "forgetAccount(account)" in (ROOT / "api/_erase.js").read_text()


def test_one_person_on_two_devices_is_one_visitor() -> None:
    assert _attacks()["P_people_twice"] == {"visits": 2, "visitors": 1, "gallery_people": 1, "phone_visitors": 1}


def test_only_a_beacons_known_fields_go_on() -> None:
    got = _attacks()["L1_body"]
    assert got["kept"] == 1 and got["rpc_body_bytes"] < 1000 and got["rpc_calls"] == 1


def test_the_closed_names_are_what_the_code_names() -> None:
    done = subprocess.run(["python3", "tools/insights_names.py", "--check"], cwd=ROOT, capture_output=True, text=True,
                          timeout=60, stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stdout + done.stderr
    names = json.loads(re.search(r"export const NAMES = (\{.*\});", (ROOT / "api/_insights_names.js").read_text()).group(1))
    assert "/gallery" in names["exact"]["site"]["view"] and "people.like" in names["exact"]["site"]["act"]
    assert "look_at_model" in names["mcp"] and "tabs" in names["mcp"]


def test_a_persons_save_in_the_studio_is_counted() -> None:
    # 0 save rows and 0 first_save from 11-18 to 12-09, the checks' saves too
    # (growth1's FUNNEL.md): the tally waited for a write told as
    # "user://models/...", and the studio tells the page the browser's path.
    # Now the studio says the save itself, at the one place it is made.
    store = (ROOT / "src/parts/model_store.gd").read_text()
    found = re.search(r'^const SAVED_JS := "((?:[^"\\]|\\.)*)"$', store, re.M)
    assert found, "the studio tells the page nothing at a save (ModelStore.SAVED_JS)"
    said = json.loads(f'"{found.group(1)}"')
    # Every save the person makes is said: the signal emitted in one place,
    # beside the page's telling.
    assert len(re.findall(r"\bsaved\.emit\(", store)) == 1
    assert re.search(r"func _say_saved\(name: String[^)]*\) -> void:\n(\t.*\n)*?\tsaved\.emit\(name\)", store)
    assert "JavaScriptBridge.eval(SAVED_JS, true)" in store
    done = subprocess.run(["node", "tests/fixtures/insights/save_check.mjs", said], cwd=ROOT, capture_output=True,
                          text=True, timeout=60, stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stderr[-3000:]
    got = json.loads(done.stdout.strip().splitlines()[-1])
    assert got["studio"], got
    # Two saves counted as two, the first once a visit; the account's own
    # download of a model, a write under models/, is no save.
    assert got["saves"] == [["model", 2]], got
    assert got["first_saves"] == 1, got


def test_a_tab_that_keeps_nothing_is_one_visit_a_page() -> None:
    # One iPad's two studio sessions were 64 visits of 15 s on 12-10 (funnel's
    # FUNNEL.md): its storage threw, so each beacon made a new visit. Three
    # beacons of one page are one visit, whether the storage keeps or throws.
    for how in ("keeps", "throws"):
        done = subprocess.run(["node", "tests/fixtures/insights/visit_check.mjs", how], cwd=ROOT, capture_output=True,
                              text=True, timeout=60, stdin=subprocess.DEVNULL)
        assert done.returncode == 0, done.stderr[-3000:]
        got = json.loads(done.stdout.strip().splitlines()[-1])
        assert got["beacons"] == 3, got
        assert got["visits"] == 1 and got["firsts"] == 1, got


def test_every_name_the_studio_tells_the_page_is_kept() -> None:
    # The names a real studio told the page in tools/web/insights_flow.mjs
    # and the server once dropped: keys with spaces, keys picked from a list
    # or held in a variable, main's own, a merged helper's, and the bin's
    # Techniques tiles. A made-up name is still dropped.
    told = ["all_colours", "all_parts", "colour_find", "first_fold", "first_part", "make_part", "new", "new_parts",
            "open", "save", "part_search", "photo_search", "parts_list", "only_made_in_it", "tool_select",
            "offer_close", "offer_show", "palettes", "parts_rail", "properties_rail", "technique_staggered_wall",
            "tile_picture_#", "motion_pick_#",  # the page sends a number as #
            # A first visit's Welcome: which door it took (funnel, 12-10: named
            # only where they were made, all three were dropped).
            "welcome_guide", "welcome_blank", "welcome_open", "welcome_close",
            # The studio's frame (stalenames, 12-18: none kept for 120 releases):
            # controls named by their node's name (doc_tabs), a family made in
            # two files (panel_tab_), a "%s" format with the rails' tabs Main
            # hands them, a swatch's "Colour%d" name, a part's id, a number a
            # helper keys by, a dictionary filled outside the body, a helper
            # handed it, a prefix another file lends, a shops menu's rows.
            "doc_close", "doc_tab", "doc_tab_#", "doc_close_#", "panel_tab_steps", "panel_tab_inspector",
            "rail_right_inspector", "rail_right_unfold", "rail_left_parts", "rail_left_hidden_colours",
            "parts_hand_colour#", "parts_tile_#", "parts_tile_#b", "parts_tile_#bpr#", "parts_tile_u#",
            "parts_tile_#-#b", "start_found_#", "steps_slider", "library_tab_sets", "view_together",
            "build_comments", "build_pin_#", "parts_csv", "collection_export_csv", "notice_act_feed",
            # The strip's notes in the bell, "strip:" + the node's name (main.gd
            # _notes_to_bell): the full account's offer and the storage's
            # download, and their second choices (bell_acts), the funnel's.
            "notice_act_strip_full_offer", "notice_act_strip_storage_offer", "notice_act_strip_full_offer_#",
            "notice_act_strip_storage_offer_#"]
    made_up = ["made_up_control", "parts_tile_hello", "rail_left_made_up", "doc_tab_x", "panel_tab_made_up",
               "notice_act_strip_made_up"]
    # The server's own test (api/_analytics.js nameKnown), families and all.
    script = ("const m = await import(process.argv[1] + '/api/_analytics.js'); const sets = await m.namesKnown();"
              "console.log(JSON.stringify(process.argv.slice(2).filter((n) => !m.nameKnown(sets, 'studio', 'press', n))))")
    done = subprocess.run(["node", "--input-type=module", "-e", script, str(ROOT), *told, *made_up],
                          capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stderr
    assert json.loads(done.stdout) == made_up


def test_a_sign_in_and_a_sign_up_in_the_studio_are_counted_and_kept() -> None:
    # 37 accounts made in 28 days, most at the studio's door, against 5 visits
    # counted as signing in (funnel, 12-10): the studio's sign-in runs in
    # Godot and told the page nothing, and every act the studio's page counted
    # (a publish from Share, a code asked) was dropped as unknown on the
    # studio's surface. Now the studio says both, as the site's pages do.
    account = (ROOT / "src/account/account.gd").read_text()
    consts = dict(re.findall(r'^const (SIGNED_(?:IN|UP)_EVENT) := "([^"]+)"$', account, re.M))
    assert consts == {"SIGNED_IN_EVENT": "brickworks:signed-in", "SIGNED_UP_EVENT": "brickworks:signed-up"}, consts
    told = re.search(r'JavaScriptBridge\.eval\("((?:[^"\\]|\\.)*)" % JSON\.stringify\(event\), true\)', account)
    assert told, "tell_page no longer evaluates the event on the page"
    template = json.loads(f'"{told.group(1)}"')
    # Told where a session is handed out (a code, orangecheck, Google or
    # GitHub all end in _signed_in_with), and where the age answer lets a new
    # account in.
    assert re.search(r"func _signed_in_with\(body: Dictionary\) -> void:\n(\t.*\n)*?\ttell_page\(SIGNED_IN_EVENT\)", account)
    assert re.search(r"func answer_age\([^)]*\) -> String:\n(\t.*\n)*?\t\t\ttell_page\(SIGNED_UP_EVENT\)", account)
    said = [template.replace("%s", json.dumps(consts[name])) for name in ("SIGNED_IN_EVENT", "SIGNED_UP_EVENT")]
    done = subprocess.run(["node", "tests/fixtures/insights/signin_check.mjs", *said], cwd=ROOT, capture_output=True,
                          text=True, timeout=60, stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stderr[-3000:]
    got = json.loads(done.stdout.strip().splitlines()[-1])
    assert got["studio"] and got["acts"] == ["account.signed_in", "account.signed_up"], got
    # And kept by the server on the studio's surface, as the site's are, with
    # a publish from the studio's Share; a made-up act is still dropped.
    script = ("const m = await import(process.argv[1] + '/api/_analytics.js'); const sets = await m.namesKnown();"
              "console.log(JSON.stringify(process.argv.slice(2).filter((n) => !m.nameKnown(sets, 'studio', 'act', n))))")
    done = subprocess.run(["node", "--input-type=module", "-e", script, str(ROOT), "account.signed_in", "account.signed_up",
                           "share.post", "otp.post", "studio.guest_kept", "made.up"],
                          capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stderr
    assert json.loads(done.stdout) == ["made.up"]
    # The site's page says a sign-up too, once the age question lets it in.
    assert re.search(r'kept\.over_13 === true\) \{\n(.*\n){0,3}\s*dispatchEvent\(new Event\("brickworks:signed-up"\)\)',
                     (ROOT / "web/account.js").read_text())


def test_a_links_copy_is_counted_step_by_step_from_the_page_to_its_share() -> None:
    # loop2: nothing told a link's recipient from anybody else in the studio, so the funnel could not read
    # link -> copy -> changed -> kept -> shared. The studio pushes each step's name to window.brickworksActs
    # (an event dispatched before the counter loaded was heard by nobody, and the copy is made in the studio's
    # first seconds); Make your own version pressed before the page's counter loaded is carried to the studio's.
    account = (ROOT / "src/account/account.gd").read_text()
    told = re.search(r'static func tell_act\(act: String\) -> void:\n(?:\t.*\n)*?\t\tJavaScriptBridge\.eval\("((?:[^"\\]|\\.)*)" '
                     r'% JSON\.stringify\(act\), true\)', account)
    assert told, "tell_act no longer pushes the act on the page"
    template = json.loads(f'"{told.group(1)}"')
    main = (ROOT / "src/main.gd").read_text()
    names = dict(re.findall(r'^const (COPY_(?:OPENED|CHANGED|KEPT)) := "([^"]+)"$', main, re.M))
    names.update(re.findall(r'^const (COPY_SHARED) := "([^"]+)"$', (ROOT / "src/ui/share_panel.gd").read_text(), re.M))
    assert names == {"COPY_OPENED": "studio.copy_opened", "COPY_CHANGED": "studio.copy_changed",
                     "COPY_KEPT": "studio.copy_kept", "COPY_SHARED": "studio.copy_shared"}, names
    # Told where each happens: the copy made or opened again, its first change, a save after it, a publish.
    assert re.search(r"func _copy_is_theirs\(kept: String\) -> void:\n(\t.*\n)*?\tAccount\.tell_act\(COPY_OPENED\)", main)
    assert re.search(r"if not _copy_changed and _on_copy\(\):\n\t\t_copy_changed = true\n\t\tAccount\.tell_act\(COPY_CHANGED\)", main)
    assert re.search(r"if _copy_changed and _on_copy\(\):\n\t\t\tAccount\.tell_act\(COPY_KEPT\)", main)
    said = [template.replace("%s", json.dumps(names[name])) for name in ("COPY_OPENED", "COPY_CHANGED", "COPY_KEPT", "COPY_SHARED")]
    done = subprocess.run(["node", "tests/fixtures/insights/copy_acts_check.mjs", *said], cwd=ROOT, capture_output=True,
                          text=True, timeout=60, stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stderr[-3000:]
    got = json.loads(done.stdout.strip().splitlines()[-1])
    # Each once, the keep said twice counted once, a made-up name never; the carried press as the site's.
    assert got["acts"] == ["site:model.make_own:1", "studio:studio.copy_changed:1", "studio:studio.copy_kept:1",
                           "studio:studio.copy_opened:1", "studio:studio.copy_shared:1"], got
    assert got["carried"] is None, got
    # And kept by the server: the studio's on its surface, the press on the site's; a made-up act dropped.
    script = ("const m = await import(process.argv[1] + '/api/_analytics.js'); const sets = await m.namesKnown();"
              "const [surface, ...rest] = process.argv.slice(2);"
              "console.log(JSON.stringify(rest.filter((n) => !m.nameKnown(sets, surface, 'act', n))))")
    for surface, asked, dropped in (("studio", [*names.values(), "studio.made_up"], ["studio.made_up"]),
                                    ("site", ["model.make_own", "studio.made_up"], ["studio.made_up"])):
        done = subprocess.run(["node", "--input-type=module", "-e", script, str(ROOT), surface, *asked],
                              capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
        assert done.returncode == 0, done.stderr
        assert json.loads(done.stdout) == dropped, (surface, done.stdout)
    # The page says the press itself, or carries it when its counter has not loaded.
    page = (ROOT / "web/model-page.js").read_text()
    assert 'push("model.make_own")' in page and 'sessionStorage.setItem("brickworks.acts.carried", "model.make_own")' in page


def test_a_tool_pages_acts_are_counted_from_the_page_to_the_booklets_pdf() -> None:
    # makerpages: ChatGPT sent phones to /instructions-maker and nothing said whether anybody did anything there (no
    # file chosen, no booklet made, no PDF saved). Each tool page says its acts: its example asked for and a file
    # chosen (carried to the studio as the page goes on), and on /instructions-maker the example's PDF saved and the
    # studio gone to with no file; the studio says a booklet made and its PDF saved.
    tally = (ROOT / "web/tally.js").read_text()
    page_acts = set(re.findall(r'"([a-z]+\.[a-z_]+)"', re.search(r"const PAGE_ACTS = \[([^\]]+)\]", tally).group(1)))
    opener = (ROOT / "web/open-file.js").read_text()
    stems = set(re.findall(r'\b[a-z]+: "([a-z_]+)"', re.search(r"const PAGE_OF = \{([^}]+)\}", opener).group(1))) | {"open"}
    said = {f"maker.{stem}_{act}" for stem in stems for act in ("example", "file")}
    said |= {f"maker.{act}" for act in re.findall(r'saidAct\("([a-z_]+)"', (ROOT / "web/maker-example.js").read_text())}
    assert said == {name for name in page_acts if name.startswith("maker.")}, sorted(said ^ page_acts)
    assert "saidAct(`${PAGE_OF[tool] || \"open\"}_${act}`, true);\n    location.assign(" in opener
    # Each example a page hands to the studio is there to fetch.
    for page in sorted((ROOT / "web").glob("*.html")):
        for found in re.findall(r'data-open-example="/(example/[^"]+)"', page.read_text()):
            assert (ROOT / "web" / found).is_file(), (page.name, found)
    # The studio tells a booklet made and its PDF saved where each happens.
    main = (ROOT / "src/main.gd").read_text()
    names = dict(re.findall(r'^const (BOOKLET_(?:MADE|PDF)) := "([^"]+)"$', main, re.M))
    assert names == {"BOOKLET_MADE": "studio.booklet_made", "BOOKLET_PDF": "studio.booklet_pdf"}, names
    assert "\tjob.end()\n\tAccount.tell_act(BOOKLET_MADE)\n\t_bar.say(note)\n\treturn note\n" in main
    assert "\tif ok and pdf:\n\t\tAccount.tell_act(BOOKLET_PDF)\n" in main
    push = lambda name: f"(window.brickworksActs = window.brickworksActs || []).push({json.dumps(name)})"  # noqa: E731
    runs = [
        # The page: the example shown before its counter loaded, its PDF after; a made-up name never.
        ({"href": "https://brickworks.diy/instructions-maker", "early": [push("maker.instructions_example")],
          "later": [push("maker.instructions_pdf"), push("maker.made_up")]},
         ["site:maker.instructions_example:1", "site:maker.instructions_pdf:1"]),
        # The studio a chosen file went on to: the choice carried and counted as the site's, the booklet made
        # (said twice, counted once a visit) and its PDF saved the studio's.
        ({"href": "https://brickworks.diy/app?handed=abcdefgh12&for=steps", "carried": "maker.instructions_file",
          "later": [push("studio.booklet_made"), push("studio.booklet_made"), push("studio.booklet_pdf")]},
         ["site:maker.instructions_file:1", "studio:studio.booklet_made:1", "studio:studio.booklet_pdf:1"]),
    ]
    for given, wanted in runs:
        done = subprocess.run(["node", "tests/fixtures/insights/maker_acts_check.mjs", json.dumps(given)], cwd=ROOT,
                              capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
        assert done.returncode == 0, done.stderr[-3000:]
        got = json.loads(done.stdout.strip().splitlines()[-1])
        assert got["acts"] == wanted and got["carried"] is None, (given["href"], got)
    # And kept by the server: the pages' on the site's surface, the booklet's on the studio's.
    script = ("const m = await import(process.argv[1] + '/api/_analytics.js'); const sets = await m.namesKnown();"
              "const [surface, ...rest] = process.argv.slice(2);"
              "console.log(JSON.stringify(rest.filter((n) => !m.nameKnown(sets, surface, 'act', n))))")
    for surface, asked in (("site", [*sorted(said), "maker.made_up"]), ("studio", [*names.values(), "studio.made_up"])):
        done = subprocess.run(["node", "--input-type=module", "-e", script, str(ROOT), surface, *asked],
                              capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
        assert done.returncode == 0, done.stderr
        assert json.loads(done.stdout) == [asked[-1]], (surface, done.stdout)


def test_a_field_sent_false_or_null_is_taken_as_absent() -> None:
    # self_attack: a false bearer is no account, a false seen no names, a
    # false seconds 0; the beacon is still kept as the plain one is.
    got = _api()["false_fields"]
    assert got["status"] == [204, 204]
    assert got["rows"] == [{"account": None, "seconds": 0, "test": True}] * 2


def test_a_studio_session_lost_without_a_word_is_kept_as_its_own_stage() -> None:
    # lostpage: the three rows web/tally.js sends for each session the studio's shell found lost (in use, held
    # with its thread held: lostuse, or put away; which engine), kept with their time (how long it ran / its
    # Wasm MB / how long before the next start it went, as _back in its own tab or _gap in another) and ok (it
    # had come up), and nothing like them the code does not make.
    got = _run("tests/fixtures/insights/lost_check.mjs", None, timeout=60)
    names = [f"studio_lost_{how}_{engine}{also}" for how in ("inuse", "held", "away") for engine in ("threads", "nothreads")
             for also in ("", "_mb", "_gap", "_back")]
    assert [row[2] for row in got["kept"]] == names
    assert all(row[4] == (1432 if row[2].endswith("_mb") else 4200 if row[2].endswith(("_gap", "_back")) else 251234.5)
               for row in got["kept"])
    assert [row[5] for row in got["kept"]] == [True] * 16 + [False] * 8
    assert got["refused"] == []
    assert [row[4] for row in got["day"]] == [86400000, None, None]
    # The shell names them as the counter and the server do.
    shell = (ROOT / "src/boot/shell.html").read_text()
    assert 'const how = !one.shown ? "away" : held.has(one.id) ? "held" : "inuse";' in shell
    assert 'name: "studio_lost_" + how + "_" + one.engine' in shell
    assert "const LOST = /^studio_lost_(inuse|held|away)_(threads|nothreads)$/;" in TALLY
    assert '`${session.name}_mb`' in TALLY and '`${session.name}${session.back === true ? "_back" : "_gap"}`' in TALLY
    assert "back: Boolean(before) && had.id === before" in shell


def test_a_studio_start_is_counted_again_by_how_it_went() -> None:
    # edgestart (2026-12-31): Edge's start read 3x Chrome's, and nothing in the field data could say that one
    # slow browser's starts were set against Macs started again from the cache. The shell's startHow (run
    # here as written, over a page's Resource Timing entries and the engine's GL context) says whether the
    # engine's wasm and pack came from the cache, which engine, and whether a GPU or the processor draws;
    # web/tally.js sends studio_ui again under that name, with studio_ui's time, and the server keeps it.
    def run(case: dict) -> dict:
        done = subprocess.run(["node", "tests/fixtures/insights/start_how_check.mjs", json.dumps(case)], cwd=ROOT,
                              capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
        assert done.returncode == 0, done.stderr[-3000:]
        return json.loads(done.stdout.strip().splitlines()[-1])

    swiftshader = "ANGLE (Google, Vulkan 1.3.0 (SwiftShader Device (Subzero) (0x0000C0DE)), SwiftShader driver)"
    warp = "ANGLE (Microsoft, Microsoft Basic Render Driver (0x0000008C) Direct3D11 vs_5_0 ps_5_0, D3D11)"
    nvidia = "ANGLE (NVIDIA, NVIDIA GeForce RTX 3060 (0x00002503) Direct3D11 vs_5_0 ps_5_0, D3D11)"
    cases = [
        # Both over the wire, a GPU: a first visit.
        ({"entries": {"wasm": [8000300, 8000000], "pck": [9000300, 9000000]}, "renderer": nvidia},
         "studio_ui_cold_threads_gpu"),
        # Both from the cache (nothing over the wire), SwiftShader, no threads.
        ({"entries": {"wasm": [0, 8000000], "pck": [0, 9000000]}, "renderer": swiftshader, "threads": False},
         "studio_ui_warm_nothreads_soft"),
        # The wasm revalidated (only headers came), the pack over the wire, Windows' software renderer.
        ({"entries": {"wasm": [310, 8000000], "pck": [9000300, 9000000]}, "renderer": warp}, "studio_ui_part_threads_soft"),
        # No entries (a full Resource Timing buffer) and no WebGL2 context: cold, and nothing says software.
        ({"entries": {}, "renderer": None}, "studio_ui_cold_threads_gpu"),
        # No debug extension, and RENDERER masked: nothing says software.
        ({"entries": {"wasm": [0, 1], "pck": [0, 1]}, "renderer": swiftshader, "debugInfo": False}, "studio_ui_warm_threads_gpu"),
        # Firefox: RENDERER names it, and the extension it calls deprecated is never asked for.
        ({"entries": {"wasm": [0, 1], "pck": [0, 1]}, "renderer": nvidia, "plain": "llvmpipe, or similar"},
         "studio_ui_warm_threads_soft"),
    ]
    for case, name in cases:
        got = run(case)
        assert [row[2] for row in got["rows"]] == ["studio_ui", name], (case, got)
        assert got["kept"] == got["rows"], got
        assert all(row[4] == 4493.4 for row in got["rows"]), got
        assert got["refused"] == [], got
        assert ("WEBGL_debug_renderer_info" in got["asked"]) == ("plain" not in case and case["renderer"] is not None), got
    # A page's own words, as anybody can send them: no row the code does not make.
    for start in ({"files": "hot", "engine": "threads", "drawn": "gpu"}, {"files": "warm", "engine": "threads"}, "warm"):
        got = run({"entries": {}, "renderer": None, "start": start})
        assert [row[2] for row in got["rows"]] == ["studio_ui"], (start, got)


def test_the_first_builds_guide_is_counted_step_by_step() -> None:
    # guidecount (docs/APP_UX16.md unit 2): 25 visits began the guide in 14 days and 8 finished; where the other 17
    # stopped, how long it took and whether the Welcome was even shown were counted nowhere. The guide tells begun
    # (by its way in), each part in, done and skipped, each a row of its own with its n and ms; the Welcome is a
    # panel; /village is a view, its three buttons presses.
    guide = (ROOT / "src/ui/first_build.gd").read_text()
    said = dict(re.findall(r'^const (BEGUN|STEP|DONE|SKIPPED) := "([^"]+)"$', guide, re.M))
    listed = re.findall(r'"(studio\.guide_[a-z]+)"', re.search(r"const GUIDE_ACTS = \[([^\]]+)\]", TALLY).group(1))
    assert sorted(said.values()) == sorted(listed) == sorted(
        ["studio.guide_begun", "studio.guide_step", "studio.guide_done", "studio.guide_skipped"]), (said, listed)
    assert 'JSON.stringify({"name": act, "n": n, "ms": ms})' in guide
    # Its ways in, as begun's n: the Welcome's door, /app?tour, Help › Take the tour.
    main = (ROOT / "src/main.gd").read_text()
    assert '"guide": (func() -> void: guide.begin(FirstBuild.BY_WELCOME))' in main
    assert '_shell.first_build.call_deferred("begin", FirstBuild.BY_LINK)' in main
    assert "func start() -> void:\n\tbegin(BY_HELP)\n" in guide
    walked = [["studio.guide_begun", 1, 0]] + [["studio.guide_step", n, n * 4100] for n in range(1, 9)] \
        + [["studio.guide_done", 1, 41000]]
    skipped = [["studio.guide_begun", 3, 0]] + [["studio.guide_step", n, n * 3000] for n in range(1, 5)] \
        + [["studio.guide_skipped", 5, 15500]]
    for early, later in ((walked[:1], walked[1:]), ([], skipped + [["studio.guide_made_up", 2, 1], ["studio.guide_step", 0, -5]])):
        done = subprocess.run(["node", "tests/fixtures/insights/guide_acts_check.mjs", json.dumps({"early": early, "later": later})],
                              cwd=ROOT, capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
        assert done.returncode == 0, done.stderr[-3000:]
        got = json.loads(done.stdout.strip().splitlines()[-1])
        wanted = [["studio", "act", name, n, ms, True] for name, n, ms in early + later if name != "studio.guide_made_up"]
        if not early:
            # A step said as 0, and a time below 0: its n taken as 1, no time.
            wanted[-1] = ["studio", "act", "studio.guide_step", 1, None, True]
        assert got["rows"] == wanted, got["rows"]
        # Kept whole in one beacon though steps one to eight sum 36 over act's 20: n says which, not how many.
        assert got["kept"] == wanted and got["beacons"] == 1, got["kept"]
    # The cap still holds for an act whose n is how many.
    capped = _run_node_events([["studio", "act", "studio.guide_step", 9999, 5, True],
                               ["studio", "act", "studio.copy_opened", 50, None, True]])
    assert capped == [["studio", "act", "studio.guide_step", 64, 5, True], ["studio", "act", "studio.copy_opened", 19, None, True]]
    # The Welcome shown is the panel first_welcome, as main tells the page.
    assert "first_welcome: (s) => s.first_welcome === true," in TALLY
    assert '"first_welcome": _welcome_shown != null and bool(_welcome_shown.call("is_open")),' in main
    names = json.loads(re.search(r"export const NAMES = (\{.*\});", (ROOT / "api/_insights_names.js").read_text()).group(1))
    assert "first_welcome" in names["exact"]["studio"]["panel"]
    assert {"studio.guide_begun", "studio.guide_step", "studio.guide_done", "studio.guide_skipped"} <= set(names["exact"]["studio"]["act"])
    # /village a view the counter keeps, its three buttons presses.
    assert "/village" in names["exact"]["site"]["view"]
    village = (ROOT / "api/_village.js").read_text()
    for press, element in (("village_build", 'class="cta start"'), ("village_find", 'id="village-mine"'),
                           ("village_share", 'id="village-share"')):
        assert re.search(rf'{element}[^>]*data-press="{press}"', village), press
        assert press in names["exact"]["site"]["press"], press


def _run_node_events(rows: list) -> list:
    script = ("const m = await import(process.argv[1] + '/api/_analytics.js'); const sets = await m.namesKnown();"
              "console.log(JSON.stringify(m.eventsOf(JSON.parse(process.argv[2]), sets)))")
    done = subprocess.run(["node", "--input-type=module", "-e", script, str(ROOT), json.dumps(rows)],
                          capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stderr
    return json.loads(done.stdout)
