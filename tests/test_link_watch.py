"""Email me when someone opens it or makes their own version (growthA, uxaudit14's first fault).

api/_link_watch.js, driven in node by tests/fixtures/link_watch/check.mjs over the relay's held tables
(link_watch and link_mail, as supabase/link_watch.sql makes them), with the project, the auth admin API and
Resend stood in. These hold:

1. the unsubscribe token is the link's and the account's alone;
2. who can ever receive it: the account that asked, while it owns the link; never the links' account; a
   check's address (@resend.dev) through Resend's test inbox; one that takes no mail recorded dry;
3. only the link's owner may ask (403 for anyone else), and what came before the ask is not news;
4. the sharer's own look is never mailed to them; the first open mails at once; what comes in the same day
   waits; the hourly knock sends one summary a day later, then nothing; two opens at once mail once;
5. the mail carries a one-click unsubscribe (List-Unsubscribe and its POST) and one in its words; GET and
   POST turn it off, HEAD and a token cut short do not; after it nothing is mailed;
6. its words.
"""

from __future__ import annotations

import json
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
pytestmark = pytest.mark.skipif(shutil.which("node") is None, reason="node is not installed")

_RUN: dict = {}


def run() -> dict:
    if not _RUN:
        done = subprocess.run(["node", "tests/fixtures/link_watch/check.mjs"], cwd=ROOT, capture_output=True, text=True,
                              timeout=120)
        assert done.returncode == 0, done.stderr[-2000:]
        _RUN.update(json.loads(done.stdout.strip().splitlines()[-1]))
    return _RUN


def test_the_token_is_the_links_and_the_accounts_alone():
    token = run()["token"]
    assert token == {"round": True, "otherLink": False, "otherAccount": False, "cut": False, "none": False}


def test_who_can_receive_it():
    who = run()["who"]
    assert who["ada"] == "send"            # the owner who asked, at a check's address: Resend's test inbox
    assert who["realPerson"] == "send"     # the owner who asked, at their own address
    assert who["off"] == "off"
    assert who["notOwner"] == "not_owner"  # a watch whose account no longer owns the link
    assert who["links"] == "links_account"
    assert who["oc"] == "dry"              # an address that takes no mail: recorded, never sent
    assert who["barred"] == who["unpublished"] == "gone"
    assert who["offHere"] == "off_here"    # LINK_MAIL=off


def test_only_the_owner_asks_and_what_came_before_is_not_news():
    out = run()
    assert out["asked"]["code"] == 200 and out["asked"]["body"]["watching"] is True
    row = out["asked"]["row"]
    assert row["views_mailed"] == 3 and row["remixes_mailed"] == 0 and len(row["asker"]) == 64
    assert out["notYours"].startswith("403 Only the link's owner")


def test_one_mail_a_day_then_one_summary():
    out = run()
    assert out["own"]["state"] == "own"
    assert out["first"] == {"state": "sent", "kind": "opened", "subject": "Someone opened “My first house”"}
    assert out["second"]["state"] == "waiting" and out["remix"]["state"] == "waiting"
    assert out["mailsAfterDay1"] == 1 and out["waitingAfterDay1"] is True
    assert out["knockEarly"]["links"] == []
    assert out["knockLate"]["links"] == [{"id": "AdaHouse01", "state": "sent"}]
    assert out["knockAgain"]["links"] == []
    assert [one["kind"] for one in out["recorded"]] == ["opened", "summary"]
    assert out["recorded"][1]["subject"] == "“My first house”: 1 more open, 1 own version"
    assert out["together"] == ["sent", "waiting"]


def test_the_unsubscribe_works_and_nothing_goes_after():
    out = run()
    for mail in out["mails"]:
        assert mail["to"] == ["delivered+ada@resend.dev"]
        assert mail["unsubscribe"].startswith("<https://brickworks.test/api/share?op=watch_off&id=AdaHouse01&a=")
        assert mail["post"] == "List-Unsubscribe=One-Click"
        assert mail["hasUnsubscribeInText"] and mail["tag"] == "link"
        assert mail["from"] == "Brickworks <noreply@brickworks.diy>"
    assert out["off"] == {"code": 200, "says": True, "row": True}
    assert out["afterOff"]["state"] == "none" and out["mailsAfterOff"] == 0
    assert out["headKeeps"] is True
    assert out["badToken"] == {"code": 400, "keeps": True}
    assert out["oneClick"]["code"] == 200 and out["oneClick"]["off"] is True


def test_its_words():
    words = run()["words"]
    assert words["opened"] == "Someone opened “My first house”"
    assert words["remixed"] == "Someone made their own version of “My first house”"
    assert words["summary"] == "“My first house”: 2 more opens, 1 own version"
    assert words["summaryText"] == ("Since our last email, “My first house” was opened 2 times, "
                                    "and someone made their own version of it.")
    assert words["onlyVersions"] == "Since our last email, 2 people made their own versions of “Shed”."
    assert words["kinds"] == ["opened", "remixed", "summary"]


# 7. A mail that does not go (polishC): growthA's 1440 run recorded its one mail "failed", logged only
# "fetch failed", and nothing tried it again. tests/fixtures/link_watch/failed.mjs, with Resend's answers as it
# gives them (node's own "fetch failed" with its cause, a 429, a 422) and @resend.dev addresses only.

_FAILED: dict = {}


def failed() -> dict:
    if not _FAILED:
        done = subprocess.run(["node", "tests/fixtures/link_watch/failed.mjs"], cwd=ROOT, capture_output=True,
                              text=True, timeout=120)
        assert done.returncode == 0, done.stderr[-2000:]
        _FAILED.update(json.loads(done.stdout.strip().splitlines()[-1]))
    return _FAILED


def test_a_failed_mail_says_why():
    out = failed()
    assert out["a"]["first"]["why"] == "unreached: fetch failed (EAI_AGAIN getaddrinfo EAI_AGAIN api.resend.com)"
    assert out["b"]["first"]["why"] == ("Resend 429 rate_limit_exceeded: Too many requests. You can only make 2 "
                                         "requests per second.")
    assert out["a"]["mails"][0] == {"kind": "opened", "state": "failed", "why": out["a"]["first"]["why"]}
    assert out["why"]["timeout"] == "unanswered: no answer from Resend in 10 s"
    assert out["why"]["bare"] == "Resend 500"


def test_the_next_open_sends_it_and_nothing_goes_twice():
    a = failed()["a"]
    # The failed send gave back its day and its counts: nothing was told.
    assert a["first"]["next"] == "again"
    assert a["watchAfter"] == {"mailed_at": None, "waiting": True, "views_mailed": 3}
    # The next open sends both opens, as the first mail (no "more", no "since our last email").
    assert a["second"] == {"state": "sent", "kind": "summary", "subject": "“Tower”: 2 opens"}
    # Sent: the day is taken, the next open waits, the knock within the day sends nothing.
    assert a["third"]["state"] == "waiting" and a["knock"]["links"] == []
    assert [m["state"] for m in a["mails"]] == ["failed", "sent"] and a["tried"] == 2


def test_the_knock_sends_it_when_nobody_opens_again():
    b = failed()["b"]
    assert b["first"]["state"] == "failed" and b["first"]["next"] == "again"
    assert b["knock"]["links"] == [{"id": "Knocked001", "state": "sent"}]
    assert b["knockAgain"]["links"] == []
    assert b["subjects"] == ["Someone opened “Bridge”"]


def test_three_tries_then_the_days_summary():
    c = failed()["c"]
    assert [t["state"] for t in c["tries"]] == ["failed", "failed", "failed", "waiting"]
    assert [t.get("next") for t in c["tries"][:3]] == ["again", "again", "summary"]
    assert c["attemptsDay1"] == 3 and c["knockSameDay"]["links"] == []
    # The news kept for the summary: the opens still untold.
    assert c["watchAfter"] == {"waiting": True, "views_mailed": 0}
    assert {"id": "Refused001", "state": "sent"} in c["knockNextDay"]["links"]
    assert c["subjects"] == ["“Mill”: 4 opens"]
    assert [m["state"] for m in c["mails"]] == ["failed", "failed", "failed", "sent"]
