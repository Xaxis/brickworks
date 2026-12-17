"""Every mail through Resend keeps why it failed, and a failed one is never taken as sent (mailcause).

polishC found the link-watch sender logging only "fetch failed" for a mail that never went (node puts the
reason on the error's cause). Nine senders called Resend each their own way. api/_mail.js is now the one
call: one line in the log with the reason, and an answer that is sent (Resend's 2xx) or failed.

tests/fixtures/mail/check.mjs drives it, and the sign-in code's whole path (POST /api/otp), with Resend's
answers in its own error shape: a call that never gets through (node's own refused connection, its cause),
a 429 (the per-second limit and a used-up quota), a 422, a 500, a bare 502 and no answer in time. Only
@resend.dev addresses; nothing is sent.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
pytestmark = pytest.mark.skipif(shutil.which("node") is None, reason="node is not installed")

_RUN: dict = {}

UNREACHED = re.compile(r"^unreached: fetch failed \(ECONNREFUSED connect ECONNREFUSED 127\.0\.0\.1:\d+\)$")
LIMITED = ("Resend 429 rate_limit_exceeded: Too many requests. You can only make 2 requests per second. See rate "
           "limit response headers for more information. Or contact support to increase rate limit.")
REFUSED = ("Resend 422 validation_error: Invalid `to` field. The email address needs to follow the "
           "`email@example.com` or `Name <email@example.com>` format.")
BROKEN = "Resend 500 internal_server_error: An unexpected error occurred."
# What the page and the studio show, each in the person's language (web/_lang, locale/*.po).
NOT_SENT = "We could not send the email just now. Try again in a minute."


def run() -> dict:
    if not _RUN:
        done = subprocess.run(["node", "tests/fixtures/mail/check.mjs"], cwd=ROOT, capture_output=True, text=True,
                              timeout=120, stdin=subprocess.DEVNULL)
        assert done.returncode == 0, done.stderr[-2000:]
        _RUN.update(json.loads(done.stdout.strip().splitlines()[-1]))
    return _RUN


# 1. The helper.

def test_a_call_that_never_got_through_keeps_its_cause_in_one_line():
    one = run()["helper"]["unreached"]
    assert one["state"] == "failed" and one["status"] == 0 and one["id"] is None
    assert UNREACHED.match(one["why"]), one["why"]
    assert one["logged"] == [f"mail check: not sent: {one['why']}"]
    assert one["calls"] == 1


def test_each_refusal_keeps_resends_status_name_and_words():
    helper = run()["helper"]
    for name, status, why in [("limited", 429, LIMITED), ("refused", 422, REFUSED), ("broken", 500, BROKEN),
                              ("bare", 502, "Resend 502")]:
        one = helper[name]
        assert (one["state"], one["status"], one["why"]) == ("failed", status, why), name
        assert one["logged"] == [f"mail check: not sent: {why}"], name
    timeout = helper["timeout"]
    assert timeout["state"] == "failed" and timeout["why"] == "unanswered: no answer from Resend in 10 s"
    assert helper["noKey"]["state"] == "failed" and helper["noKey"]["why"] == "no RESEND_API_KEY here"


def test_sent_is_resends_2xx_and_nothing_else():
    helper = run()["helper"]
    sent = helper["sent"]
    assert (sent["state"], sent["status"], sent["why"], sent["logged"]) == ("sent", 200, "", [])
    assert sent["id"] == "4ef9a417-02e9-4d39-ad75-9611e0fcc33c"
    assert sent["from"] == "Brickworks <noreply@brickworks.diy>"
    assert helper["once"]["once"] == "check-once-1"
    assert all(helper[name]["state"] == "failed" for name in ("unreached", "timeout", "limited", "quota", "refused",
                                                              "broken", "bare"))


def test_only_the_per_second_limit_is_asked_again_and_once():
    helper = run()["helper"]
    # Resend's two a second, met by another sender: asked once more, a moment later, and it goes.
    assert helper["limitedOnce"]["state"] == "sent" and helper["limitedOnce"]["calls"] == 2
    assert helper["limited"]["calls"] == 2
    # A used-up quota, a refusal, a 5xx, no answer: never asked again here (a 5xx or no answer may have gone).
    for name in ("quota", "refused", "broken", "bare", "timeout", "unreached"):
        assert helper[name]["calls"] == 1, name
    # A batch leaves its 429 to api/_announce.js, which takes it again in a later round.
    assert helper["batchLimited"]["calls"] == 1 and helper["batchLimited"]["state"] == "failed"


# 2. The sign-in code.

def test_a_sign_in_code_that_did_not_go_is_said_and_never_called_sent():
    signin = run()["signIn"]
    for name in ("unreached", "limited", "refused", "broken", "timeout"):
        one = signin[name]
        assert one["status"] == 502, name
        assert one["body"] == {"error": NOT_SENT}, name
        assert "ok" not in one["body"] and "digits" not in one["body"], name


def test_a_sign_in_codes_failure_is_one_log_line_with_its_reason():
    signin = run()["signIn"]
    assert len(signin["unreached"]["logged"]) == 1
    assert UNREACHED.match(signin["unreached"]["logged"][0].removeprefix("mail sign-in code: not sent: "))
    assert signin["limited"]["logged"] == [f"mail sign-in code: not sent: {LIMITED}"]
    assert signin["refused"]["logged"] == [f"mail sign-in code: not sent: {REFUSED}"]
    assert signin["broken"]["logged"] == [f"mail sign-in code: not sent: {BROKEN}"]
    assert signin["timeout"]["logged"] == ["mail sign-in code: not sent: unanswered: no answer from Resend in 10 s"]
    assert signin["sent"]["logged"] == []


def test_a_sign_in_code_meeting_the_rate_limit_still_goes():
    signin = run()["signIn"]
    assert signin["limitedOnce"]["status"] == 200 and signin["limitedOnce"]["body"]["ok"] is True
    assert signin["limitedOnce"]["calls"] == 2
    assert signin["sent"]["status"] == 200 and signin["sent"]["body"]["digits"] == 8


# 3. A background mail: the welcome note.

def test_a_welcome_note_that_did_not_go_keeps_why_and_only_a_refused_one_is_tried_again():
    welcome = run()["welcome"]
    assert welcome["done"] == {"on": True, "sent": 0, "failed": 1, "claimed": 1}
    # Claimed again only where it failed and Resend's answer came: one with no answer may have gone.
    assert welcome["asked"][0].endswith("&state=eq.failed&said=not.like.unanswered*")
    assert welcome["kept"] == [{"state": "failed", "said": "Resend 422 validation_error: Invalid `to` field."}]
