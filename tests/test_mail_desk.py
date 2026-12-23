"""One template for every mail, and the owner's mail desk (mailer1, 2026-12-09; docs/ANNOUNCE.md § One template, § The desk).

tests/fixtures/mail_desk/check.mjs draws every block of api/_mail_template.js
and every kind of mail the site sends in it (the sign-in code, the beta's, a
feedback answer, news plain and designed, the comment and report digests,
the owner's notifications), then drives the desk's ops through api/admin.js
and api/people.js against supabase/mail_desk.sql in announce's world (a
Postgres of its own, as test_announce.py's; the template's checks alone run
without one): the gate, people found to pick, a design kept with its model
read from the gallery, the email drawn as it is sent and never audited, a
design refused in words, Send me a test to the test inbox only, a picture
kept by its hash and served from the site, what became of each mail from the
webhook's rows, and the audience's widened check.

The desk's checks need node's pg and Postgres, found by tools/pgwhere.mjs;
without them they fail (skip only on a box set NO_POSTGRES=1).
"""

from __future__ import annotations

import functools
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from pgwhere import postgres_env  # noqa: E402

SQL = (ROOT / "supabase/mail_desk.sql").read_text()
SENDERS = ["api/otp.js", "api/_beta.js", "api/_announce.js", "api/_comments.js", "api/_trust.js", "api/_notify.js", "api/_oc.js",
           "api/_canary.js"]


@functools.cache
def _checks(db: bool) -> list[dict]:
    """check.mjs's checks: the template's alone (--no-db), or with the desk's against the SQL in Postgres."""
    if shutil.which("node") is None:
        pytest.skip("no node")
    done = subprocess.run(["node", "tests/fixtures/mail_desk/check.mjs", *([] if db else ["--no-db"])], cwd=ROOT,
                          capture_output=True, text=True, timeout=300, env=postgres_env() if db else None)
    assert done.returncode == 0, done.stderr[-3000:]
    return json.loads(done.stdout.strip().splitlines()[-1])["checks"]


PARTS = ["template", "every mail in the template", "the sign-in code", "news", "feedback"]
DESK = ["gate", "people", "keep", "read", "preview", "the press covers the design", "view", "test", "model", "picture", "stats", "sql"]


@pytest.mark.parametrize("part", PARTS + DESK)
def test_each_part_does_what_it_says(part: str) -> None:
    found = [one for one in _checks(part in DESK) if one["name"].startswith(part)]
    assert found, f"no check named {part}"
    bad = [one for one in found if not one["ok"]]
    assert not bad, json.dumps(bad, ensure_ascii=False)[:3000]


def test_every_check_ran_and_passed() -> None:
    checks = _checks(True)
    assert all(one["ok"] for one in checks), [one for one in checks if not one["ok"]]
    assert len(checks) >= 48
    assert not any(one["name"] == "the check ran to its end" for one in checks)


def test_every_mail_the_site_sends_is_drawn_by_the_template() -> None:
    # Each sender draws its HTML through the one template, and none keeps
    # a hand-made page of its own.
    for path in SENDERS:
        text = (ROOT / path).read_text()
        assert "mailOf(" in text or "framedMail(" in text, path
        assert not re.search(r"html: `<!doctype html>|const html = `<!doctype html>|<div style=\"font:", text), path
    assert "export function framedMail" in (ROOT / "api/_beta.js").read_text()
    assert "mailOf(" in (ROOT / "api/_beta.js").read_text()


def test_the_sql_only_adds_and_widens() -> None:
    body = "\n".join(line for line in SQL.splitlines() if not line.lstrip().startswith("--")).lower()
    # Nothing dropped but the audience's check, put back wider in the same statement.
    assert body.count("drop ") == 1 and "drop constraint if exists announcements_audience," in body
    assert "add column if not exists mail jsonb" in body
    assert not re.search(r"\b(delete from|truncate|drop table|drop function|alter column)\b", body)
    # The six kinds held as they were, and picked bounded.
    assert "'everyone', 'plan', 'beta', 'since', 'published', 'person'" in body and "between 1 and 500" in body
    # Every function granted to the server alone.
    for name in ("announce_keep_mail", "mail_desk_people", "mail_desk_picked", "announce_mail_stats", "announce_audience"):
        assert f"grant execute on function public.{name}(" in body and f"revoke all on function public.{name}(" in body, name
