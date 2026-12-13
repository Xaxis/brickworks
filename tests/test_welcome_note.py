"""The welcome note (hostdesk, 2026-12-13; api/_welcome.js, docs/ADMIN.md § The welcome note).

Built off: it is real mail to people, so it goes only once the owner turns it
on in /admin › Switches. tests/fixtures/welcome/check.mjs drives the module
against a stand-in database and a mailer that only counts; nothing leaves the
process.
"""

from __future__ import annotations

import json
import subprocess
from functools import lru_cache
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


@lru_cache(maxsize=1)
def ran() -> dict:
    done = subprocess.run(["node", "tests/fixtures/welcome/check.mjs"], cwd=ROOT, check=True, capture_output=True, text=True,
                          timeout=120)
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_never_set_is_off_and_sends_nothing() -> None:
    out = ran()
    assert out["never_set"] == {"on": False, "sent": 0, "failed": 0, "claimed": 0}
    # One setting read, and nothing else: no account list, no claim, no mail.
    assert out["never_set_asked"] == ["POST rpc/site_setting"]


def test_switched_off_sends_nothing() -> None:
    out = ran()
    assert out["off"] == {"on": False, "sent": 0, "failed": 0, "claimed": 0}
    assert out["off_asked"] == ["POST rpc/site_setting"]
    assert out["sent_while_off"] == 0


def test_on_sends_once_to_the_day_old_account_only() -> None:
    out = ran()
    # Not an account made two hours or nine days ago, not the checks' own, never the owner.
    assert out["on"] == {"on": True, "sent": 1, "failed": 0, "claimed": 1}
    assert out["sent"] == ["ada@example.com"]
    # Claimed before it went: a second run sends nobody a second note.
    assert out["again"]["sent"] == 0 and out["sent_after_again"] == 1


def test_the_note_is_plain_and_says_it_comes_once() -> None:
    mail = ran()["mail"]
    assert mail["subject"] == "Welcome to Brickworks"
    assert mail["text"].startswith("Hi Ada,\n\nI'm Bill. What are you building? Just reply.")
    assert "once" in mail["text"] and "not a newsletter" in mail["text"]
    assert "<" not in mail["text"]
    assert ran()["draft"]["text"].startswith("Hi,\n\nI'm Bill. I made Brickworks.")


def test_it_cannot_be_turned_on_with_nowhere_for_replies_to_go() -> None:
    assert ran()["switch_without_reply_to"].startswith("409 Set BETA_REPLY_TO")


def test_nothing_turns_it_on_but_the_owner() -> None:
    text = (ROOT / "api/_welcome.js").read_text()
    # Only "on" is on; the cron's step is the only sender, and it asks the switch first.
    assert 'value === "on"' in text
    body = text.split("export async function sendWelcomes", 1)[1]
    assert body.index("welcomeOn(request)") < body.index("everyAccount()") < body.index("send(")
