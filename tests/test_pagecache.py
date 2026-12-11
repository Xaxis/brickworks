"""The site's pages kept, sized and loaded for a phone (pagecache, 2026-12-05;
docs/APP_UX13.md "The units in full", 4).

- A page every visitor sees alike is kept by the CDN minutes and given at
  once while it is asked again (api/_directory.js PAGE_KEPT), marked with
  when it was made (web/fresh.js reads it).
- A model's page picture is a WebP at the screen's size (api/_cutout.js):
  its transparency kept, only the two widths the page names.
- site.css and directory.css are served under names that say their bytes
  (tools/site.py style_names), every page naming them so.
- A first visit's scripts never import the sign-in's dialogs
  (web/sign-in.js); no page names its module chain as modulepreload, which
  measured slower on a phone (2026-12-06).

tools/web/model_page_flow.mjs and the unit's pc_shots.mjs prove the same in
a browser."""

from __future__ import annotations

import importlib.util
import io
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
# tools/site.py by its path: "site" is Python's own module, loaded at start.
_spec = importlib.util.spec_from_file_location("site_tool", ROOT / "tools" / "site.py")
site_tool = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(site_tool)


def node(script: str) -> str:
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=120, stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stdout + done.stderr
    return done.stdout


def test_a_shared_page_is_kept_minutes_and_marked_with_when_it_was_made() -> None:
    if shutil.which("node") is None:
        return
    said = json.loads(node(
        "const d = await import('./api/_directory.js');"
        "console.log(JSON.stringify({ kept: d.PAGE_KEPT, marked: d.madeMarked('<html><head><title>x</title></head></html>'),"
        " styles: d.STYLES }));"))
    assert "s-maxage=300" in said["kept"] and "stale-while-revalidate=86400" in said["kept"] and "max-age=0" in said["kept"]
    assert re.search(r'<meta name="made" content="\d{13}">\n</head>', said["marked"])
    # A checkout names no deployment's files: the plain names.
    assert said["styles"] == {"site": "/site.css", "directory": "/directory.css"}


def test_the_page_picture_is_a_webp_at_the_screen_s_size_with_its_transparency() -> None:
    if shutil.which("node") is None:
        return
    from PIL import Image  # noqa: PLC0415
    with tempfile.TemporaryDirectory() as tmp:
        cut = Image.new("RGBA", (1200, 630), (0, 0, 0, 0))
        for x in range(500, 700):
            for y in range(215, 415):
                cut.putpixel((x, y), (201, 26, 9, 255))
        cut.save(Path(tmp) / "cut.png")
        node(
            "import { readFileSync, writeFileSync } from 'node:fs';"
            "const { cutoutWebp } = await import('./api/_cutout.js');"
            f"const png = readFileSync({json.dumps(str(Path(tmp) / 'cut.png'))});"
            f"writeFileSync({json.dumps(str(Path(tmp) / 'w600.webp'))}, await cutoutWebp(png, 600));"
            f"writeFileSync({json.dumps(str(Path(tmp) / 'w1200.webp'))}, await cutoutWebp(png, 1200));"
            "let refused = false; try { await cutoutWebp(png, 333); } catch { refused = true; }"
            "if (!refused) throw new Error('a width of 333 was made');")
        for name, size in (("w600.webp", (600, 315)), ("w1200.webp", (1200, 630))):
            data = (Path(tmp) / name).read_bytes()
            assert data[:4] == b"RIFF" and data[8:12] == b"WEBP", name
            shown = Image.open(io.BytesIO(data)).convert("RGBA")
            assert shown.size == size, (name, shown.size)
            # Nothing behind the model stays nothing; the model keeps its colour.
            assert shown.getpixel((5, 5))[3] == 0, name
            r, g, b, a = shown.getpixel((size[0] // 2, size[1] // 2))
            assert a == 255 and r > 170 and g < 70 and b < 50, (name, (r, g, b, a))
        assert (Path(tmp) / "w600.webp").stat().st_size < (Path(tmp) / "w1200.webp").stat().st_size


def test_the_stylesheets_are_served_under_names_that_say_their_bytes() -> None:
    names = site_tool.style_names()
    assert set(names) == {"site", "directory"}
    for stem, served in names.items():
        assert re.fullmatch(rf"/{stem}\.[0-9a-f]{{10}}\.css", served), served
    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp)
        for stem in names:
            shutil.copyfile(ROOT / "web" / f"{stem}.css", out / f"{stem}.css")
        (out / "page.html").write_text('<head><link rel="stylesheet" href="/site.css">\n'
                                       '<link rel="stylesheet" href="/directory.css"></head>', encoding="utf-8")
        (out / "sw.js").write_text('const DRAWN_WITH = ["/site.css", "/theme.js"];\n', encoding="utf-8")
        assert site_tool.hashed_names(out) == 2
        page = (out / "page.html").read_text(encoding="utf-8")
        assert f'href="{names["site"]}"' in page and f'href="{names["directory"]}"' in page and "/site.css" not in page
        assert f'"{names["site"]}"' in (out / "sw.js").read_text(encoding="utf-8")
        # The same bytes under both names; the plain one kept for a page from before.
        assert (out / names["site"].lstrip("/")).read_bytes() == (ROOT / "web/site.css").read_bytes()
        assert (out / "site.css").exists()


def test_a_language_s_words_are_one_file_kept_a_year_that_every_page_names_alike() -> None:
    # sitewalk (12-10): every de/fr/es page carried the site's ~290 KB of
    # script words inline, on every page a visitor opened. Now one file a
    # language, /<code>/words.js?v=<its bytes>, which the copies
    # (tools/site_lang.py) and the server's pages (api/_directory.js
    # wordsScript) name the same, so one download serves every page.
    import site_lang
    asked = json.loads(node("const d = await import('./api/_directory.js');"
                            "console.log(JSON.stringify(['de','fr','es','en','xx'].map((c) => d.wordsScript(c))));"))
    for code, tag in zip(("de", "fr", "es"), asked):
        at = site_lang.words_at(code, (ROOT / "web" / code / "words.js").read_text(encoding="utf-8"))
        assert tag == f'<script defer src="{at}"></script>\n', (code, tag)
        assert tag in (ROOT / "web" / code / "gallery.html").read_text(encoding="utf-8")
    assert asked[3:] == ["", ""]
    # Kept a year by the browser only when asked by its bytes.
    deploy = (ROOT / "tools" / "deploy.sh").read_text(encoding="utf-8")
    route = re.search(r'\{ "src": "/\(\$langs\)/words\[\.\]js",\s*"has": \[ \{ "type": "query", "key": "v", '
                      r'"value": "\[0-9a-f\]\{10\}" \} \],\s*"headers": \{ "Cache-Control": "public, max-age=31536000, '
                      r'immutable" \},\s*"continue": true \}', deploy)
    assert route and route.start() < deploy.index('{ "handle": "filesystem" }')
    # And beside the functions that make pages in a language.
    assert 'cp "web/$lang/words.js" "$fn/_words_$lang.js"' in (ROOT / "tools" / "package_api.sh").read_text(encoding="utf-8")


def test_a_first_visit_never_loads_the_sign_in_nor_preloads_a_chain() -> None:
    graph = site_tool.module_graph()
    module_script = re.compile(r'<script src="(/[\w./-]+\.js)"[^>]*type="module"|<script type="module"[^>]*src="(/[\w./-]+\.js)"')
    for page in ("index.html", "gallery.html", "docs.html", "profile.html"):
        path = ROOT / "web" / page
        if not path.exists():
            continue
        text = path.read_text(encoding="utf-8")
        entries = [a or b for a, b in module_script.findall(text)]
        loaded = set(entries) | {one for entry in entries for one in graph.get(entry, [])}
        if page != "profile.html":
            assert "/sign-in.js" not in loaded, page
    for script in ("/follow.js", "/landing.js", "/gallery.js", "/model-page.js", "/talk.js", "/person.js"):
        assert "/sign-in.js" not in graph.get(script, []), script
        assert "/code-boxes.js" not in graph.get(script, []), script
    # The pages about signing in import it themselves.
    assert "/sign-in.js" in graph["/settings.js"] and "/sign-in.js" in graph["/profile.js"]
    # No page names its chain as modulepreload: on a phone's slow 4G the
    # preloads took 150-215 ms of LCP from every page and gave none back
    # (2026-12-06), so neither the site's build nor a function's page does.
    for source in ("tools/site.py", "api/_directory.js", "api/share.js", "api/people.js", "api/_talk.js", "tools/package_api.sh"):
        assert "modulepreload\">" not in (ROOT / source).read_text() and "withPreloads" not in (ROOT / source).read_text(), source


def test_nothing_asked_with_a_session_is_kept_and_takedowns_empty_the_cdn() -> None:
    # A request with a session (an Authorization header) is answered
    # private, no-store whatever it would be kept as; the purge is asked for
    # the tags named, sixteen at a time, through the request's own context,
    # and says "none" where there is no CDN.
    if shutil.which("node") is None:
        return
    said = json.loads(node(
        "const d = await import('./api/_directory.js');"
        "const headers = {}; const response = { setHeader: (k, v) => { headers[k] = v; } };"
        "d.tagged(response, [d.PAGE_TAGS.model('AbCdE12345'), d.PAGE_TAGS.account('u-1'), 'bad tag,', d.PAGE_TAGS.gallery]);"
        "const none = await d.forgetPages(['m-x']);"
        "const asked = [];"
        "globalThis[Symbol.for('@vercel/request-context')] = { get: () => ({ purge: {"
        "  dangerouslyDeleteByTag: async (tags) => { asked.push(tags); } } }) };"
        "const many = Array.from({ length: 20 }, (_, n) => `m-${n}`);"
        "const purged = await d.forgetPages([...many, 'm-0']);"
        "globalThis[Symbol.for('@vercel/request-context')] = { get: () => ({ purge: {"
        "  dangerouslyDeleteByTag: async () => { throw new Error('down'); } } }) };"
        "const failed = await d.forgetPages(['m-1']);"
        "console.log(JSON.stringify({ signedIn: d.keptFor({ headers: { authorization: 'Bearer x' } }, d.PAGE_KEPT),"
        " signedOut: d.keptFor({ headers: {} }, d.PAGE_KEPT), tags: headers['Vercel-Cache-Tag'], none, purged, failed, asked }));"))
    assert said["signedIn"] == "private, no-store"
    assert "s-maxage=300" in said["signedOut"]
    assert said["tags"] == "m-AbCdE12345,a-u-1,gallery"
    assert said["none"] == "none" and said["purged"] == "purged" and said["failed"] == "failed"
    assert [len(one) for one in said["asked"]] == [16, 4] and said["asked"][0][0] == "m-0"


def test_every_takedown_takes_its_pages_out_of_the_cdn() -> None:
    # Each writer that takes a model, a photo, a picture, a post or an
    # account down asks the CDN to forget the pages it was on (forgetPages),
    # with the tags those pages are filed under.
    share = (ROOT / "api/share.js").read_text()
    unpublish = share[share.index("export async function unpublishModel"):]
    unpublish = unpublish[:unpublish.index("\n}\n")]
    assert "await forgetPages([PAGE_TAGS.model(id), ...(row.listed ? [PAGE_TAGS.gallery] : [])]);" in unpublish
    assert "await forgetPages([PAGE_TAGS.model(id), ...(listed || existing?.listed ? [PAGE_TAGS.gallery] : [])]);" in share
    # The page: a model's own tags, kept only when in the gallery and not
    # taken out, and never for a session.
    assert "if (own?.listed !== true || own?.barred === true) return html(response, 200, drawn, { cache: TESTS_CACHE });" in share
    assert "tagged(response, [PAGE_TAGS.model(id), PAGE_TAGS.account(own.owner)]);" in share
    assert "{ cache: keptFor(request, PAGE_KEPT) }" in share
    admin = (ROOT / "api/admin.js").read_text()
    assert admin.count("await forgetPages(") == 3
    assert "await forgetPages([PAGE_TAGS.account(account), PAGE_TAGS.gallery, PAGE_TAGS.talk]);" in admin
    erase = (ROOT / "api/_erase.js").read_text()
    assert "await forgetPages([PAGE_TAGS.account(account), PAGE_TAGS.gallery, PAGE_TAGS.talk]);" in erase
    builds = (ROOT / "api/_builds.js").read_text()
    assert builds.count("await forgetPages([PAGE_TAGS.model(row.model)]);") == 2
    assert "await forgetPages([PAGE_TAGS.account(account)]);" in (ROOT / "api/_avatars.js").read_text()
    talk = (ROOT / "api/_talk.js").read_text()
    assert "await forgetPages([PAGE_TAGS.talk]);" in talk
    assert "tests ? TESTS_CACHE : long ? keptFor(request, PAGE_KEPT) : SHARED_CACHE" in talk
    assert "keptFor(kept.request, PAGE_KEPT)" in (ROOT / "api/people.js").read_text()
    # And the probe that proves it on a deployment is a named preview check.
    assert '[pagecache]="tools/web/pagecache_probe.mjs --url=$P' in (ROOT / "tools/release/preview_checks.sh").read_text()
