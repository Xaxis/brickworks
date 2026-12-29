"""The gallery's first card in the page as the deploy writes it (seo2, 2026-12-10).

The gallery's front leads with this week's pick across the grid, and its
picture is the first screen's largest. It was drawn only once the list and
the shelves had been asked, so its LCP waited on both. tools/web/home_shelf.mjs
now draws it into each language's gallery.html from the same answers it
reads for the home (web/card.js pickParts, the drawing web/models.js
drawShelves uses), marked data-served, its picture copied beside the page.
These drive its real galleryPick() and galleryFilled() on the pages as they
are in this checkout, and its whole run on a copy of the site.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent

pytestmark = pytest.mark.skipif(shutil.which("node") is None, reason="no node here")

PICK = {"chosen": False, "week": {"builds": 2, "remixes": 0, "tested": False},
        "model": {"id": "AbCdEfGh12", "name": "Harbour crane", "parts": 412, "kind": "town", "steps": 30,
                  "description": "A crane that turns, on a quay of its own.", "thumb": "/m/AbCdEfGh12.webp?v=mx1",
                  "listed_at": "2026-12-01T10:00:00Z", "by": {"handle": "ann-builds", "name": "Ann"}}}
TOP = {"models": [{**PICK["model"], "likes": 7, "builds": 3}], "kinds": [{"id": "town", "label": "Town and buildings"}]}
CHALLENGE = {"id": 4, "title": "Winter village", "state": "open", "starts_on": "2026-12-01", "ends_on": "2026-12-31"}
LINE = '<p class="note" id="challenge-line" data-list="models">'


def written(given: dict, code: str = "", copied: dict | None = None) -> str:
    """The gallery page in [code]'s language as home_shelf writes it from [given] (its answers by name)."""
    script = f"""
import {{ readFileSync }} from "node:fs";
import {{ galleryFilled, galleryPick }} from "./tools/web/home_shelf.mjs";
const page = readFileSync("web/{code + '/' if code else ''}gallery.html", "utf8");
console.log(JSON.stringify(galleryFilled(page, {json.dumps(code)}, galleryPick({json.dumps(given)}),
  new Map(Object.entries({json.dumps(copied or {})})))));
"""
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True, timeout=120)
    assert done.returncode == 0, done.stderr[-2000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


def served(page: str) -> str:
    """The pick's card as the page is served, or ""."""
    found = re.search(r'<div id="pick-card">(.*?)</div>\s*</section>', page, re.S)
    return found.group(1) if found else ""


@pytest.mark.parametrize("code", ["", "de", "fr", "es"])
def test_the_pick_is_in_the_page_with_its_picture_first(code):
    before = (ROOT / "web" / code / "gallery.html").read_text(encoding="utf-8")
    page = written({"shelves": {"pick": PICK, "challenge": CHALLENGE}, "top": TOP}, code,
                   {"/m/AbCdEfGh12.webp?v=mx1": "/img/home/m-AbCdEfGh12-mx1.webp"})
    card = served(page)
    # The month's challenge in its line over the pick, there from the first
    # frame too: drawn later, it pushed the pick down (CLS 0.023 -> 0.041 at 1280).
    line = re.search(re.escape(LINE) + r"(.*?)</p>", page, re.S)
    # A challenge with no words in the copy's language: English, marked so (sitefixA).
    marked = ' lang="en"' if code else ""
    assert line and f'<a href="{"/" + code if code else ""}/challenge"{marked}>Winter village</a>' in line.group(1)
    assert page.index(LINE) < page.index('id="pick-card"')
    # Shown from the first frame, the card the browser draws, and marked as served.
    assert '<section class="pick" id="pick" aria-labelledby="pick-h" data-list="models">' in page
    assert '<section class="pick" id="pick" aria-labelledby="pick-h" data-list="models" hidden>' in before
    assert card.startswith('<article class="model pick-card" data-served data-id="AbCdEfGh12"')
    assert 'data-chosen="no"' in card and '<div class="models feed" id="feed" data-front="pick">' in page
    # Its picture: the copy beside the page, asked at once and first.
    img = re.search(r"<img [^>]*>", card).group(0)
    assert 'src="/img/home/m-AbCdEfGh12-mx1.webp"' in img and 'data-from="/m/AbCdEfGh12.webp?v=mx1"' in img
    assert 'loading="eager"' in img and 'fetchpriority="high"' in img and 'width="1200" height="630"' in img
    # Why it is picked, its own words, what it is (its kind by the list's name), the ways into the studio.
    assert '<p class="why">' in card and "A crane that turns, on a quay of its own." in card
    # The way into the studio every model's card has (card.js goLink): Build
    # it where it has steps, the pick's one yellow, in the page's language.
    go = re.search(r'<p class="pick-go">(.*?)</p>', card).group(1)
    lang = f"&amp;lang={code}" if code else ""
    assert re.findall(r'data-verb="(\w+)"', go) == ["build"]
    assert f'data-app="/app?view=AbCdEfGh12&amp;build{lang}"' in go and 'class="cta"' in go
    assert "/steps" not in go
    words = json.loads((ROOT / "web" / code / "words.json").read_text(encoding="utf-8")) if code else {}
    assert words.get("Week’s pick", "Week’s pick") in card
    assert words.get("Town and buildings", "Town and buildings") in card
    assert words.get("Build it", "Build it") in card
    open_until = words.get(", open until {day}. Enter a model of yours, or vote.", ", open until {day}. Enter a model of yours, or vote.")
    assert open_until.split("{day}")[0] in line.group(1)
    # Only the pick: the list's skeletons wait for the list, as before.
    assert page.count('class="skeleton-card skeleton"') == before.count('class="skeleton-card skeleton"')


def test_nothing_to_show_leaves_the_page_as_it_was():
    before = (ROOT / "web/gallery.html").read_text(encoding="utf-8")
    for given in ({}, {"shelves": {"pick": None}}, {"shelves": {"pick": {"model": {"id": "not an id"}}}}):
        assert written(given) == before


def test_a_challenge_without_a_pick_is_its_line_alone():
    page = written({"shelves": {"pick": None, "challenge": {**CHALLENGE, "state": "next"}}})
    assert LINE + "The next challenge: " in page and ", opens on 1 December." in page
    assert served(page) == "" and '<div class="models feed" id="feed">' in page


def test_words_typed_to_break_the_page_stay_words():
    hostile = {**PICK, "model": {**PICK["model"], "name": "</section><script>x()</script>", "description": '"><b>bold</b>'}}
    card = served(written({"shelves": {"pick": hostile}}))
    assert "<script>" not in card and "<b>bold</b>" not in card
    assert "&lt;/section&gt;&lt;script&gt;x()&lt;/script&gt;" in card


def test_a_deploy_serves_the_pick_on_the_gallery_alone(tmp_path):
    """The whole run, offline (web/_home.json's answers): every language's
    gallery has the pick; the home has its posts; /library, which opens on
    its Sets tab, is left as it is."""
    for rel in ["index.html", "gallery.html", "library.html", *[f"{code}/{page}" for code in ("de", "fr", "es")
                                                                for page in ("index.html", "gallery.html")]]:
        (tmp_path / rel).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / "web" / rel, tmp_path / rel)
    done = subprocess.run(["node", "tools/web/home_shelf.mjs", str(tmp_path), "--offline"], cwd=ROOT,
                          capture_output=True, text=True, timeout=120)
    assert done.returncode == 0, done.stderr[-2000:]
    kept = json.loads((ROOT / "web/_home.json").read_text(encoding="utf-8"))["answers"]
    pick = (kept.get("/api/share?op=shelves") or {}).get("pick")
    if not pick:
        pytest.skip("web/_home.json keeps no pick")
    assert "the gallery's pick" in done.stdout and "on 4 pages" in done.stdout
    for code in ("", "de", "fr", "es"):
        card = served((tmp_path / code / "gallery.html").read_text(encoding="utf-8"))
        assert f'data-served data-id="{pick["model"]["id"]}"' in card
    assert (tmp_path / "library.html").read_text(encoding="utf-8") == (ROOT / "web/library.html").read_text(encoding="utf-8")


def test_an_address_that_asks_anything_never_shows_the_served_pick() -> None:
    """The pick the gallery is served with is the front's: /gallery?sort=newest and every other address with a
    query is marked html.asked before the first frame by the head's one inline script, and the pick is hidden under
    it; the copies of the page carry no such script; the deploy allows that script by its hash alone."""
    import base64
    import hashlib
    page = (ROOT / "web/gallery.html").read_text(encoding="utf-8")
    script = re.search(r'<script>([^<]*classList\.add\("asked"\))</script>', page).group(1)
    for code in ("", "de", "fr", "es"):
        page = (ROOT / "web" / code / "gallery.html").read_text(encoding="utf-8")
        head = page[: page.index("</head>")]
        assert head.count(f"<script>{script}</script>") == 1, code
        # Before the sheets and the page's own style, so the first frame already has the mark.
        assert head.index(f"<script>{script}</script>") < head.index('<link rel="stylesheet"'), code
        assert "html.asked #pick:has([data-served]) { display: none; }" in head, code
    for name in ("library.html", "builds.html", "gallery-lists.html", "minifigures.html"):
        assert "<script>" not in (ROOT / "web" / name).read_text(encoding="utf-8"), name
    deploy = (ROOT / "tools/deploy.sh").read_text(encoding="utf-8")
    assert "script-src 'self' ${site_hashes};" in deploy
    hashed = subprocess.run(["python3", "-c", deploy.split("site_hashes=\"$(python3 - .vercel/output/static <<'PY'\n")[1].split("\nPY\n")[0],
                             str(ROOT / "web")], capture_output=True, text=True, timeout=60)
    assert hashed.returncode == 0, hashed.stderr
    wanted = "'sha256-%s'" % base64.b64encode(hashlib.sha256(script.encode()).digest()).decode()
    assert hashed.stdout.split() == [wanted], hashed.stdout


def test_only_an_address_that_asks_for_another_view_is_marked() -> None:
    """A shared link's tracking (utm_*, ref, fbclid, gclid) asks for no view: the front, its served pick drawn from
    the first frame, never hidden and then popped in. The keys that mark are the ones web/models.js takes the pick
    away for, the same list."""
    page = (ROOT / "web/gallery.html").read_text(encoding="utf-8")
    script = re.search(r'<script>([^<]*classList\.add\("asked"\))</script>', page).group(1)
    listed = re.search(r"\^\(([a-z|]+)\)\$", script).group(1).split("|")
    models = (ROOT / "web/models.js").read_text(encoding="utf-8")
    takes = re.search(r'\? value !== "top" : key === "page" \? Number\(value\) > 1\s*: \[([^\]]*)\]\.includes\(key\)', models)
    assert takes and listed == re.findall(r'"([a-z]+)"', takes.group(1))
    cases = {"": False, "?utm_source=x&utm_medium=social": False, "?ref=abc": False, "?fbclid=1": False, "?gclid=2": False,
             "?sort=top": False, "?page=1": False, "?sort=newest": True, "?page=2": True, "?q=castle": True,
             "?kind=town": True, "?tag=snow": True, "?following=1": True, "?utm_source=x&sort=newest": True}
    run = f"""
const marked = {{}};
for (const search of {json.dumps(list(cases))}) {{
  const classes = new Set();
  globalThis.location = {{ search }};
  globalThis.document = {{ documentElement: {{ classList: {{ add: (name) => classes.add(name) }} }} }};
  {script};
  marked[search] = classes.has("asked");
}}
process.stdout.write(JSON.stringify(marked));
"""
    done = subprocess.run(["node", "-e", run], capture_output=True, text=True, timeout=60)
    assert done.returncode == 0, done.stderr
    assert json.loads(done.stdout) == cases


# The gallery's Builds and Lists tabs (pagefinish, 2026-12-28): each hidden
# in the page until its shelf holds somebody's work, so every first visit
# asked both (web/gallery.js showShelves) and the one that held something
# came onto the row after the first frame, moving the tabs after it. The
# deploy now serves every copy with those that hold something on the row.

COPIES = ["gallery.html", "builds.html", "gallery-lists.html", "library.html", "minifigures.html"]
TABS_HIDDEN = re.compile(r'<a href="[^"]*" data-tab="(builds|collections)" data-press="[a-z_]+" hidden>')


def _answering(answers: dict):
    import http.server
    import threading

    class Answer(http.server.BaseHTTPRequestHandler):
        def do_GET(self):  # noqa: N802 (the server's name for it)
            body = answers.get(self.path)
            self.send_response(200 if body is not None else 404)
            self.send_header("content-type", "application/json")
            self.end_headers()
            self.wfile.write(json.dumps(body if body is not None else {}).encode())

        def log_message(self, *_):
            pass

    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Answer)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server


def test_a_deploy_serves_the_rooms_that_hold_something_on_every_copys_row(tmp_path):
    for code in ("", "de", "fr", "es"):
        for name in [*COPIES, "index.html"]:
            (tmp_path / code / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / "web" / code / name, tmp_path / code / name)
    # Builds holds a photo; nobody has made a list public.
    server = _answering({"/api/people?op=builds&page=1": {"photos": [{"id": "p1"}, {"id": "p2"}]},
                         "/api/people?op=collections&page=1": {"collections": []}})
    try:
        done = subprocess.run(["node", "tools/web/home_shelf.mjs", str(tmp_path),
                               f"--from=http://127.0.0.1:{server.server_address[1]}"], cwd=ROOT,
                              capture_output=True, text=True, timeout=180)
    finally:
        server.shutdown()
    assert done.returncode == 0, done.stderr[-2000:]
    assert "the gallery's builds on its row on 16 pages (builds: live, collections: live)" in done.stdout, done.stdout
    for code in ("", "de", "fr", "es"):
        for name in COPIES:
            page = (tmp_path / code / name).read_text(encoding="utf-8")
            hidden = TABS_HIDDEN.findall(page)
            # builds.html opens on Builds, gallery-lists.html on Lists: each its own tab on the row already.
            assert hidden == ([] if name == "gallery-lists.html" else ["collections"]), (code, name, hidden)
            assert re.search(r'data-tab="builds" data-press="gallery_tab_builds"(?: aria-current="page")?>', page)


def test_offline_with_no_rooms_kept_the_tabs_stay_as_written(tmp_path):
    shutil.copyfile(ROOT / "web/index.html", tmp_path / "index.html")
    shutil.copyfile(ROOT / "web/library.html", tmp_path / "library.html")
    done = subprocess.run(["node", "tools/web/home_shelf.mjs", str(tmp_path), "--offline"], cwd=ROOT,
                          capture_output=True, text=True, timeout=120)
    assert done.returncode == 0, done.stderr[-2000:]
    kept = json.loads((ROOT / "web/_home.json").read_text(encoding="utf-8"))["answers"]
    if "/api/people?op=builds&page=1" in kept:
        pytest.skip("web/_home.json keeps the rooms")
    assert "NO room of the gallery's shown" in done.stdout
    assert TABS_HIDDEN.findall((tmp_path / "library.html").read_text(encoding="utf-8")) == ["builds", "collections"]
