"""A remix's thanks line (hostdesk, 2026-12-13; api/_remix.js, supabase/hostdesk.sql remix_thanks).

One line a remix's maker writes to the original's maker, shown under the
remix's credit and in the original's Remixes tree, and told with the remix in
the original's maker's Notifications. tests/fixtures/remix_thanks/check.mjs
makes both pages with the real api/share.js over the design stand-in and
keeps the line against a stub database; nothing leaves the process.
"""

from __future__ import annotations

import json
import subprocess
from functools import lru_cache
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SAID = "Thanks to @robin-castell for the arches: I only added the night."


@lru_cache(maxsize=1)
def ran() -> dict:
    done = subprocess.run(["node", "tests/fixtures/remix_thanks/check.mjs"], cwd=ROOT, check=True, capture_output=True,
                          text=True, timeout=180)
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_the_line_is_one_line_of_at_most_140_characters() -> None:
    words = ran()["words"]
    assert words["plain"] == {"words": "Thanks to @robin for the arches"}
    assert words["lines"] == {"words": "Thanks to you"}
    assert words["none"] == {"words": ""}
    assert words["long"]["error"] == "A thanks line is at most 140 characters."
    assert words["most"] == 140
    assert "error" in words["object"]


def test_the_line_is_text_never_markup() -> None:
    html = ran()["html"]
    assert "<b>" not in html and "&lt;b&gt;Thanks&lt;/b&gt; &amp; more" in html and "Jo &lt;Lindqvist&gt;" in html


def test_the_remix_page_says_it_under_its_credit() -> None:
    remix = ran()["remix"]
    assert remix["status"] == 200
    assert remix["lines"] == [f'<p class="remix-thanks"><span class="said">“{SAID}”</span> <span class="by">— Jo Lindqvist</span></p>']


def test_the_original_page_says_it_in_its_remixes_tree() -> None:
    original = ran()["original"]
    assert original["status"] == 200
    assert original["lines"] == [f'<span class="thanks">“{SAID}”</span>']


def test_the_original_maker_is_told_it_with_the_remix() -> None:
    notice = ran()["notice"]
    assert notice[0] == {"who": "Ada", "said": "Thanks to @bo for the hayloft"}
    # A remix with no line is told as before.
    assert notice[1]["who"] == "Cy" and not notice[1]["said"]


def test_kept_one_a_remix_and_nothing_before_the_sql() -> None:
    out = ran()
    assert out["kept"] is True and out["kept_empty"] is False and out["kept_bad_id"] is False
    assert out["asked"][0]["method"] == "POST" and out["asked"][0]["path"] == "/rest/v1/remix_thanks?on_conflict=model"
    assert out["asked"][0]["prefer"].startswith("resolution=merge-duplicates")
    assert out["asked"][0]["body"]["model"] == "Rem1xAbcd1" and out["asked"][0]["body"]["words"] == "Thanks to @bo"
    assert out["of"] == {"Rem1xAbcd1": "kept"}
    # Before supabase/hostdesk.sql: nothing kept, nothing said, nothing thrown.
    assert out["kept_before_sql"] is False and out["of_before_sql"] == {}


def test_a_thanks_line_is_for_a_remix_alone() -> None:
    share = (ROOT / "api/share.js").read_text()
    assert 'if (op === "thanks") return await thanksPut(request, response);' in share
    put = share.split("async function thanksPut", 1)[1].split("\n}\n", 1)[0]
    # Its owner's, a remix, a line: in that order, before anything is kept.
    assert put.index("row.owner !== owner") < put.index("!row.remixed_from") < put.index("thanksWords(") < put.index("keepThanks(")
    assert 'thanks.words && !remixedFrom' in share
