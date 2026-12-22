"""A kept page stands while its draw fails (pagecost, 2026-12-22).

The CDN keeps a model's, a person's, a list's, Talk's and a challenge's page,
and the gallery's answers, minutes, and gives a kept copy at once while it asks
again (api/_directory.js PAGE_KEPT, PAGE_SHORT). Before this, none said
stale-if-error: a page asked again after its day of asking again, or one the
CDN had let go, was the error while the database was slow or down, and a
challenge's page whose reads failed answered 200 and was kept over the good one.

Held here by the real handlers over the design stand-in's database
(tools/web/design_stand_in.mjs): each kept page says stale-if-error, longer
than its asking again; with the database failing, each draw answers 5xx, kept
by nobody, asked again in half a minute (unDrawn), so the CDN gives the copy it
kept. A local relay over a failing stand-in database shows the same of the real
pages (bench/results/pagecost-2026-12-22/sweep_*.jsonl)."""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PAGES = ["/m/DesignAbc1", "/u/design-tester", "/c/ListAbcde1", "/talk", "/talk/b/show"]
ASKS = [{"name": "people", "query": {"op": "challenge_page", "id": "3"}}, {"name": "share", "query": {"op": "list"}},
        {"name": "share", "query": {"op": "shelves"}}]


def drawn(down: bool) -> list[dict] | None:
    """Each page and answer as the server gives it: {label, status, headers};
    [down]: every PostgREST request answered 503."""
    if shutil.which("node") is None:
        return None
    script = (
        "const s = await import('./tools/web/design_stand_in.mjs');"
        "await s.serverPage('api', '/m/DesignAbc1');"
        "const stand = globalThis.fetch;"
        f"if ({json.dumps(down)}) globalThis.fetch = async (input, init = {{}}) => {{"
        "  const url = typeof input === 'string' || input instanceof URL ? String(input) : input.url;"
        "  if (/\\/rest\\/v1\\//.test(url)) return new Response('{\"message\":\"down\"}', { status: 503 });"
        "  return stand(input, init);"
        "};"
        "const out = [];"
        f"for (const path of {json.dumps(PAGES)}) {{ const r = await s.serverPage('api', path);"
        "  out.push({ label: path, status: r.status, headers: r.headers }); }"
        f"for (const ask of {json.dumps(ASKS)}) {{ const r = await s.serverAsk('api', ask);"
        "  out.push({ label: JSON.stringify(ask.query), status: r.status, headers: r.headers }); }"
        "console.log(JSON.stringify(out));"
    )
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=180, check=True, stdin=subprocess.DEVNULL)
    return json.loads(done.stdout.strip().splitlines()[-1])


def seconds(cache: str, name: str) -> int:
    found = re.search(rf"\b{name}=(\d+)", cache)
    return int(found.group(1)) if found else 0


def test_every_kept_page_says_its_copy_stands_in_past_its_asking_again() -> None:
    said = drawn(down=False)
    if said is None:
        return
    for one in said:
        cache = one["headers"].get("cache-control", "")
        assert one["status"] == 200, (one["label"], one["status"])
        assert seconds(cache, "s-maxage") > 0, (one["label"], cache)
        assert seconds(cache, "stale-if-error") > seconds(cache, "stale-while-revalidate"), (one["label"], cache)


def test_a_failed_draw_is_an_error_kept_by_nobody() -> None:
    said = drawn(down=True)
    if said is None:
        return
    for one in said:
        cache = one["headers"].get("cache-control", "")
        # Never a 200 or a 404 the CDN would keep over the copy it had: a 5xx,
        # which it answers with that copy (stale-if-error).
        assert one["status"] >= 500, (one["label"], one["status"])
        assert cache == "no-store" and one["headers"].get("retry-after") == "30", (one["label"], one["headers"])


def test_the_page_constants() -> None:
    if shutil.which("node") is None:
        return
    done = subprocess.run(["node", "--input-type=module", "-e",
                           "const d = await import('./api/_directory.js');"
                           "const r = { headers: {}, code: 0, setHeader(n, v) { this.headers[n] = v; return this; },"
                           " status(c) { this.code = c; return this; } };"
                           "d.unDrawn(r); const first = { code: r.code, headers: { ...r.headers } };"
                           "d.unDrawn(r, 502);"
                           "console.log(JSON.stringify({ kept: d.PAGE_KEPT, short: d.PAGE_SHORT, first, second: r.code }));"],
                          cwd=ROOT, capture_output=True, text=True, timeout=60, check=True, stdin=subprocess.DEVNULL)
    said = json.loads(done.stdout)
    # A week past a day of asking again; a day past half a minute.
    assert seconds(said["kept"], "stale-if-error") == 604800 and seconds(said["kept"], "stale-while-revalidate") == 86400
    assert seconds(said["short"], "stale-if-error") == 86400 and seconds(said["short"], "s-maxage") == 30
    assert said["first"] == {"code": 503, "headers": {"Cache-Control": "no-store", "Retry-After": "30"}}
    assert said["second"] == 502
