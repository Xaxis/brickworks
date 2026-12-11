"""Storage answering 5xx in bursts (uxaudit8 #8, the lead's storage-retry
follow-up of 2026-12-10).

Storage answered 502 in bursts twice that day, in rel-m430's and rel-m434's
preview checks: every /m/<id>.webp, .mpd, cutout and avatar asked then failed,
and a model's page was drawn without its Parts tab, which the CDN then kept
a day over the good page. Held here, by the real handlers (api/share.js)
over the design stand-in's database and storage (tools/web/design_stand_in.mjs),
with storage made to fail: a read that fails once is asked again and the
page or picture is whole (api/_db.js reachStorage); a picture that fails
every time answers 5xx, never a cached "nothing"; every picture and page the
CDN keeps says stale-if-error, so the CDN stands in with its last copy; and a
page whose file could not be read says its parts are coming, is kept by no
cache, and fetches itself again (web/model-page.js fillUnread).

tools/web/homefeed_check.mjs proves the browser's side: every picture failing
once comes on its retry, failing always none is left broken (web/theme.js)."""

from __future__ import annotations

import json
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MODEL = "DesignAbc1"


def asked(paths: list[str], fails: int) -> list[dict] | None:
    """Each of [paths] as the server answers it with storage's model reads
    (shared-models, thumbs) failing [fails] times each: {status, html,
    headers, tries} where tries counts the reads of each storage object."""
    if shutil.which("node") is None:
        return None
    script = (
        "const s = await import('./tools/web/design_stand_in.mjs');"
        "await s.serverPage('api', '/m/" + MODEL + "');"
        "const stand = globalThis.fetch; const tries = {};"
        f"const fails = {json.dumps(fails)};"
        "globalThis.fetch = async (input, init = {}) => {"
        "  const url = typeof input === 'string' || input instanceof URL ? String(input) : input.url;"
        "  const m = /\\/storage\\/v1\\/object\\/(shared-models|shared-thumbs|[a-z-]+)\\/([^?]+)$/.exec(url);"
        "  if (m && String(init.method || 'GET').toUpperCase() === 'GET') {"
        "    tries[m[2]] = (tries[m[2]] || 0) + 1;"
        "    if (tries[m[2]] <= fails) return new Response('{\"error\":\"bad gateway\"}', { status: 502 });"
        "  }"
        "  return stand(input, init);"
        "};"
        "const out = [];"
        f"for (const path of {json.dumps(paths)}) {{ for (const k of Object.keys(tries)) delete tries[k];"
        "  const r = await s.serverPage('api', path);"
        "  out.push({ status: r.status, html: r.html, headers: r.headers, tries: { ...tries } }); }"
        "console.log(JSON.stringify(out));"
    )
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=180, check=True)
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_a_burst_of_one_is_ridden_out() -> None:
    said = asked([f"/m/{MODEL}", f"/m/{MODEL}.webp", f"/m/{MODEL}.mpd"], fails=1)
    if said is None:
        return
    page, thumb, file = said
    assert page["status"] == 200 and 'id="parts"' in page["html"] and "data-parts=" in page["html"], page["status"]
    assert "data-unread" not in page["html"]
    assert page["tries"].get(f"{MODEL}.mpd") == 2, page["tries"]
    assert thumb["status"] == 200 and thumb["tries"].get(f"{MODEL}.webp") == 2, (thumb["status"], thumb["tries"])
    assert file["status"] == 200 and file["tries"].get(f"{MODEL}.mpd") == 2, (file["status"], file["tries"])
    # What the CDN keeps stands in for a burst it is not spared.
    for one in (thumb, file):
        assert "stale-if-error=" in one["headers"].get("cache-control", ""), one["headers"].get("cache-control")


def test_a_picture_storage_keeps_failing_is_a_5xx_never_a_cached_nothing() -> None:
    said = asked([f"/m/{MODEL}.webp", f"/m/{MODEL}.mpd"], fails=99)
    if said is None:
        return
    for one in said:
        # Asked twice (reachStorage), then the handler's 502, which the CDN
        # answers with its last good copy (stale-if-error), and a page's
        # picture its retry and calm face (web/theme.js).
        assert one["status"] >= 500, (one["status"], one["html"][:200])
        assert sum(one["tries"].values()) == 2, one["tries"]
        assert "s-maxage" not in one["headers"].get("cache-control", ""), one["headers"]


def test_a_page_drawn_while_its_file_fails_says_so_and_is_kept_nowhere() -> None:
    said = asked([f"/m/{MODEL}"], fails=99)
    if said is None:
        return
    page = said[0]
    assert page["status"] == 200
    html = page["html"]
    # Its Parts tab is there, with no count, and its panel says the list is
    # coming and asks for the page again (web/model-page.js fillUnread).
    assert 'data-tab="parts"' in html and 'id="parts"' in html and "data-unread" in html
    assert "Counting its parts…" in html
    assert page["headers"].get("cache-control") == "no-store", page["headers"].get("cache-control")
