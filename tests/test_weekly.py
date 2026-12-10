"""This week (weekly, 2026-12-09; growth1's PLAN § 5, docs/ADMIN.md § The mail desk).

tests/fixtures/weekly/check.mjs drafts the week from a made-up one (pure:
its subject, each new build a model block, the challenge's entries and days
left, Talk's busiest threads, nothing of any one reader, a quiet week
drafting nothing), then, against supabase/mail_desk.sql and weekly.sql in
announce's world (a Postgres of its own, as test_mail_desk.py's): the news
audience refused in words before weekly.sql; one who ticked the box at
sign-up in it and one who did not out; the cron's Monday draft from the
week's sources (only builds listed that week with a picture), once a week,
sending nothing; a part the database cannot answer left out and named; the
draft in the owner's desk and its email as sent; and the owner's press
reaching only those who asked for news.
"""

from __future__ import annotations

import functools
import glob
import json
import os
import re
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
SQL = (ROOT / "supabase/weekly.sql").read_text()


def _pg() -> dict | None:
    pg_module = os.environ.get("PG_MODULE") or "/tmp/pg/node_modules/pg/lib/index.js"
    pg_bin = os.environ.get("PG_BIN") or next(iter(sorted(glob.glob(os.path.expanduser(
        "~/Projects/admission.sh/node_modules/.pnpm/@embedded-postgres+linux-x64@*/node_modules/"
        "@embedded-postgres/linux-x64/native/bin")))), "")
    if not Path(pg_module).exists() or not (Path(pg_bin) / "postgres").exists():
        return None
    return {**os.environ, "PG_MODULE": pg_module, "PG_BIN": pg_bin}


@functools.cache
def _checks() -> tuple[list[dict], bool]:
    if shutil.which("node") is None:
        pytest.skip("no node")
    env = _pg()
    done = subprocess.run(["node", "tests/fixtures/weekly/check.mjs", *([] if env else ["--no-db"])], cwd=ROOT,
                          capture_output=True, text=True, timeout=300, env=env or dict(os.environ))
    assert done.returncode == 0, done.stderr[-3000:]
    return json.loads(done.stdout.strip().splitlines()[-1])["checks"], env is not None


PURE = ["pure", "draft"]
DB = ["sql", "audience", "cron", "desk", "press"]


@pytest.mark.parametrize("part", PURE + DB)
def test_each_part_does_what_it_says(part: str) -> None:
    checks, db = _checks()
    if part in DB and not db:
        pytest.skip("no Postgres here")
    found = [one for one in checks if one["name"].startswith(part)]
    assert found, f"no check named {part}"
    bad = [one for one in found if not one["ok"]]
    assert not bad, json.dumps(bad, ensure_ascii=False)[:3000]


def test_every_check_ran_and_passed() -> None:
    checks, db = _checks()
    assert all(one["ok"] for one in checks), [one for one in checks if not one["ok"]]
    assert len(checks) >= (27 if db else 11)
    assert not any(one["name"] == "the check ran to its end" for one in checks)


def test_the_sql_only_adds_and_widens() -> None:
    body = "\n".join(line for line in SQL.splitlines() if not line.lstrip().startswith("--")).lower()
    # Nothing dropped but the audience's check, put back wider in the same statement.
    assert body.count("drop ") == 1 and "drop constraint if exists announcements_audience," in body
    assert not re.search(r"\b(delete from|truncate|drop table|drop function|alter column)\b", body)
    # Every kind held as it was, picked still bounded, and news beside them.
    assert "'everyone', 'plan', 'beta', 'since', 'published', 'person', 'news'" in body and "between 1 and 500" in body
    assert "when 'news' then exists (select 1 from public.news_mail n where n.account = u.id and n.news)" in body
    assert "grant execute on function public.announce_audience(" in body and "revoke all on function public.announce_audience(" in body
    # Re-applying mail_desk.sql over it is refused (tools/apply_sql.mjs LATER).
    assert "mail_desk.sql\tannounce_audience\tweekly.sql\t" in (ROOT / "supabase/later.tsv").read_text()


def _live_env() -> dict | None:
    """This checkout's .env (the project's keys) over the environment, or None without them."""
    path = ROOT / ".env"
    if not path.exists():
        return None
    env = dict(os.environ)
    for line in path.read_text().splitlines():
        if "=" in line and not line.lstrip().startswith("#"):
            name, value = line.split("=", 1)
            env[name.strip()] = value.strip().strip('"').strip("'")
    need = ("SUPABASE_URL", "SUPABASE_SECRET_KEY", "SUPABASE_PROJECT_REF", "SUPABASE_DB_PASSWORD")
    if not all(env.get(one) for one in need) or not Path(env.get("PG_MODULE") or "/tmp/pg/node_modules/pg/lib/index.js").exists():
        return None
    return env


def test_the_production_week_holds_no_test_content() -> None:
    # The live database, in the live pool (tests false), as the Monday cron
    # asks it: no build, Talk thread or challenge made by an account at
    # resend.dev or marked a test one (tools/weekly_live_check.mjs, read
    # only). The checks' own pool, asked the same way, has such content and
    # fails it: the check can fail.
    if shutil.which("node") is None:
        pytest.skip("no node")
    env = _live_env()
    if env is None:
        pytest.skip("no project keys or pg module here")
    live = subprocess.run(["node", "tools/weekly_live_check.mjs"], cwd=ROOT, capture_output=True, text=True, timeout=120, env=env)
    if live.returncode == 2:
        pytest.skip(f"the live database could not be asked: {live.stderr[-300:]}")
    said = json.loads(live.stdout.strip().splitlines()[-1])
    assert live.returncode == 0 and said["test_content"] == [], said
    assert said["builds"] == said["builds_read"] and said["threads"] == said["threads_read"], said
    pool = subprocess.run(["node", "tools/weekly_live_check.mjs", "--pool=tests"], cwd=ROOT, capture_output=True, text=True,
                          timeout=120, env=env)
    if pool.returncode != 2:
        tested = json.loads(pool.stdout.strip().splitlines()[-1])
        if tested["builds"] or tested["threads"]:
            assert pool.returncode == 1 and tested["test_content"], tested


def test_the_stand_in_it_leaves_out_is_the_share_card() -> None:
    # A model the checks published has web/share.png as its picture; the
    # letter never shows it (api/_weekly.js STAND_IN, by its bytes' SHA-256).
    import hashlib
    said = re.search(r'export const STAND_IN = "([0-9a-f]{64})"', (ROOT / "api/_weekly.js").read_text())
    assert said and said.group(1) == hashlib.sha256((ROOT / "web/share.png").read_bytes()).hexdigest()


def test_the_cron_is_weekly_and_the_sites_own() -> None:
    deploy = (ROOT / "tools/deploy.sh").read_text()
    assert '{ "path": "/api/plans/weekly-draft", "schedule": "7 6 * * 1" }' in deploy
    assert '"/api/plans/weekly-draft", "dest": "/api/plans?op=weekly_draft"' in deploy
    site = (ROOT / "api/_console_site.js").read_text()
    data = (ROOT / "api/_console_data.js").read_text()
    assert 'path: "/api/plans/weekly-draft", when: "06:07 Mondays"' in site and "weekly_draft: {" in data


def test_the_box_at_sign_up_is_unticked_and_kept_only_once_let_in() -> None:
    site = (ROOT / "web/sign-in.js").read_text()
    assert 'newsBox.checked = false;' in site and 'newsBox.id = "age-news";' in site
    assert re.search(r"over_13 === true && newsBox\.checked && !news\.hidden\) \{\s+await call\(\"/api/people\?op=news\"", site)
    gate = (ROOT / "src/ui/sign_in_gate.gd").read_text()
    assert "_news.button_pressed = false" in gate
    assert "account.over_13 == true and _news.button_pressed and _news.visible" in gate
    assert "func choose_news(on: bool) -> String:" in (ROOT / "src/account/account.gd").read_text()
    for code in ("de", "fr", "es"):
        po = (ROOT / f"locale/{code}.po").read_text()
        assert 'msgid "Tell me about challenges and new builds, once a week"' in po, code
