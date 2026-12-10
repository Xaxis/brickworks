"""Joining a Build together session with a name alone (togetherguest): no
account, no emailed code (api/together.js guest_join and GUEST_OPS,
supabase/togetherguest.sql).

tests/fixtures/together/guest_check.mjs runs the real handler against the
held tables the relay keeps (tools/web/held_tables.mjs, together_guest_join
and together_guest_append as the SQL file makes them), the sign-in's keys
stood in for. Each test reads one part of what it found: the attacks the
brief names among them (a forged pass, a guest's chat, a guest past the rate
limit, a removed guest rejoining).
"""

from __future__ import annotations

import functools
import json
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
pytestmark = pytest.mark.skipif(shutil.which("node") is None, reason="needs node")
GUEST_WORDS = "Chat opens once you sign in and answer one question. Building is yours already."


@functools.cache
def _run() -> dict:
    done = subprocess.run(["node", "tests/fixtures/together/guest_check.mjs"], cwd=ROOT, capture_output=True,
                          text=True, timeout=180)
    assert done.returncode == 0, done.stderr[-3000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_a_guest_joins_with_a_name_and_gets_a_pass_of_their_own():
    join = _run()["join"]
    assert join["status"] == 200 and join["pass"] and join["client"].startswith("g") and len(join["client"]) == 16
    # The zero-width space and the spaces around it made one: the name as said.
    assert join["name"] == "Robin Vale"
    assert join["me"]["guest"] is True and join["me"]["owner"] is False and join["me"]["name"] == "Robin Vale"
    # Never the pass itself kept, only its hash.
    assert join["pass_kept"] is False


def test_a_guest_sees_no_chat_and_no_comment_from_the_start():
    join = _run()["join"]
    assert join["chat"] == GUEST_WORDS and join["pin_sent"] is False


def test_a_guests_name_passes_a_profiles_rules_and_more_each_refused_in_words():
    names = _run()["names"]
    assert names["empty"]["status"] == 400
    for what in ("link", "domain", "email"):
        assert names[what]["status"] == 422 and "web address" in names[what]["error"], (what, names[what])
    assert names["rude"]["status"] == 422 and "does not show" in names["rude"]["error"]
    assert names["owned"]["status"] == 422 and "somebody else owns" in names["owned"]["error"]
    for what in ("owner", "builder"):
        assert names[what]["status"] == 422, (what, names[what])
    # Over the length refused, never cut.
    assert names["long"]["status"] == 422 and "40" in names["long"]["error"]
    assert _run()["unseen_kept"] is False


def test_a_guests_part_is_numbered_under_the_owner_and_named_as_the_guests():
    send = _run()["send"]
    assert send["status"] == 200 and send["author"] == "11111111-1111-4111-8111-111111111111"
    assert send["client"] == _run()["join"]["client"]
    # The owner's poll gives the change as the guest's, by the guest's name.
    assert send["who_is_guest"] is True and send["owner_who"] is False and send["name"] == "Robin Vale"


def test_a_guest_never_chats_pins_or_unpins_a_comment():
    out = _run()
    for what in ("chat", "pin", "unpin"):
        assert out[what]["status"] == 403 and out[what]["error"] == GUEST_WORDS, (what, out[what])


def test_what_a_guest_puts_in_the_model_says_nothing_a_comment_could_not():
    words = _run()["model_words"]
    assert words["title_link"]["status"] == 422 and "web address" in words["title_link"]["error"]
    for what in ("title_rude", "group_rude"):
        assert words[what]["status"] == 422 and "does not show" in words[what]["error"], (what, words[what])
    assert words["title_fine"]["status"] == 200


def test_a_guest_is_sent_none_of_the_others_words():
    hear = _run()["hear"]
    assert hear["owner_said"] == 200 and hear["ops"] == 2
    assert hear["words_heard"] is False and hear["chat"] == GUEST_WORDS


def test_a_forged_or_borrowed_pass_is_refused_and_a_pass_does_only_a_guests_ops():
    forged = _run()["forged"]
    for what in ("send", "poll", "other_session"):
        assert forged[what]["status"] == 401, (what, forged[what])
    assert forged["as_bearer"] == 401
    for what in ("start", "end", "remove", "link", "watch_open"):
        assert forged[what]["status"] == 403, (what, forged[what])
    assert forged["others_client"]["status"] == 400
    # An account never sends as if it were a guest.
    assert forged["account_as_guest_client"]["status"] == 400


def test_the_owner_turns_the_link_off_and_on():
    out = _run()
    assert out["link_off"]["status"] == 200
    off = out["off"]
    assert off["guest"]["status"] == 403 and "turned this link off" in off["guest"]["error"]
    assert off["account"]["status"] == 403 and "turned this link off" in off["account"]["error"]
    # Whoever is in builds on; the link's page is told.
    assert off["in_still"]["status"] == 200 and off["invite_says"] is True
    assert out["link_on"]["status"] == 200 and out["on_again"]["status"] == 200


def test_a_removed_guest_stays_out_by_pass_device_and_address_and_their_parts_stay():
    out = _run()
    assert out["remove"]["status"] == 200 and out["remove"]["listed"] is False
    removed = out["removed"]
    for what in ("send", "poll", "join", "same_device", "same_address"):
        assert removed[what]["status"] == 403 and "taken you out" in removed[what]["error"], (what, removed[what])
    # Their changes stay in the session's log: two parts and the model's name.
    assert removed["parts_kept"] == 3


def test_joins_are_limited_per_link_per_address_and_per_session():
    out = _run()
    assert out["per_link"]["statuses"] == [200] * 10 + [429]
    assert "this link" in out["per_link"]["error"]
    assert out["full"]["statuses"] == [200] * 8 + [409]
    assert out["per_address"]["statuses"] == [200] * 20
    assert out["per_address"]["next"]["status"] == 429 and "from here" in out["per_address"]["next"]["error"]
    assert out["per_address"]["elsewhere"]["status"] == 200


def test_a_guests_name_stays_in_the_session_and_nothing_else_is_kept_of_them():
    private = _run()["private"]
    assert private["invite_names_guest"] is False and private["email_to_guest"] is False
    # The name, the hash of the pass, keyed hashes of device and address, and
    # the session's own times and pointer; never the address itself.
    assert private["stored"] == ("address,client,device,guest,joined_at,left_at,name,pointer,pointer_at,"
                                 "removed_at,seen_at,session")
    assert private["address_kept"] is False


def test_a_guest_who_signs_in_mid_session_becomes_a_member_without_joining_again():
    member = _run()["member"]
    # In as the account from then on, shown by its profile's name, and the
    # guest they were gone (left), their part still named as the guest's.
    assert member["status"] == 200 and member["me"] == {"guest": False, "name": "Kit Ray"}
    assert member["guest_left"] is True and member["part_still_guests"] is True
    assert member["joined_again"] == 1


def test_chat_opens_for_the_new_member_once_the_age_question_is_answered():
    member = _run()["member"]
    assert member["chat"].startswith("Brickworks asks everyone one question first")
    assert member["chat_before_age"]["status"] == 422
    # Asked again with no pass once answered: chat on, and a line goes.
    assert member["again"] == {"status": 200, "chat": ""}
    assert member["chat_after_age"]["status"] == 200


def test_becoming_a_member_takes_only_this_sessions_live_guest_pass_and_an_account():
    member = _run()["member"]
    assert member["forged"]["status"] == 401
    assert member["removed_pass"]["status"] == 403 and "taken you out" in member["removed_pass"]["error"]
    assert member["not_in"]["status"] == 403
    assert member["as_guest"]["status"] == 403
    assert member["bad_pass"]["status"] == 400


def test_a_new_member_with_no_profile_is_named_as_a_join_names_an_account():
    member = _run()["member"]
    # The session's own word, never the guest's name (a poll would undo it);
    # the app offers that name to keep as the profile's.
    assert member["unnamed"].startswith("Builder ")
    assert member["not_asked_age"].startswith("Builder ")
    # Kept as "" (the column is not null), never null.
    assert member["stored_names"] == ["", ""]
