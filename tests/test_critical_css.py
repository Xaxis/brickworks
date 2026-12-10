"""The first screen drawn by the page's own CSS (seo2, 2026-12-10;
api/_critical.js, tools/web/critical_css.mjs).

- A rule is kept when one of its selectors asks only for names the page or
  its scripts have; states and :not()'s insides are never asked for; print
  and @page wait for the sheet; @keyframes and @font-face are kept.
- The kept rules go in one <style data-critical> where the first sheet was
  named; each sheet is named media="print" data-later in its own place, with
  a <noscript> naming them plainly; web/theme.js, before them in every page,
  turns each to "all" as it loads.
- The home and the gallery, in every language, are written so at deploy; a
  model's and a set's page are made so by the share function.

The unit's shots.mjs proves in a browser that nothing differs once loaded
and that the inline CSS alone draws the first screen."""

from __future__ import annotations

import importlib.util
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
_spec = importlib.util.spec_from_file_location("site_tool", ROOT / "tools" / "site.py")
site_tool = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(site_tool)


def node(script: str) -> str:
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=120, stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stdout + done.stderr
    return done.stdout


SHEET = """
:root { --bg: #000; }
/* a comment { with braces } */
.card { color: red; }
.card .frame > img { width: 100%; }
.absent { color: blue; }
.card:hover, .nowhere { color: green; }
.card:not(.never) { margin: 0; }
[data-tab="sets"] .card { padding: 1px; }
[data-missing] .card { padding: 2px; }
a[href^="https://x.y/{"] { color: pink; }
@media (width >= 600px) { .card { gap: 1px; } .absent { gap: 2px; } }
@media (width >= 900px) { .absent { gap: 3px; } }
@media print { .card { display: none; } }
@page { margin: 1cm; }
@keyframes spin { from { rotate: 0deg; } to { rotate: 360deg; } }
.drawn-later { color: teal; }
.content::before { content: "}"; }
"""

PAGE = """<!doctype html><html><head>
<script src="/theme.js"></script>
<link rel="stylesheet" href="/site.0123456789.css">
<link rel="stylesheet" href="/other.css">
<style>.own { color: black; }</style>
<script src="/page.js" type="module"></script>
</head><body data-tab="sets"><article class="card content"><div class="frame"><img src="/x.webp"></div></article>
<a href="https://x.y/{">x</a></body></html>"""


def kept(sheet: str, page: str, scripts: dict[str, str] | None = None) -> str:
    return node(
        "const c = await import('./api/_critical.js');"
        f"const sheet = {json.dumps(sheet)}; const page = {json.dumps(page)}; const scripts = {json.dumps(scripts or {})};"
        "const made = c.firstScreen(page, { sheet: (href) => href.startsWith('/site') ? sheet : null,"
        " words: (src) => (src in scripts ? c.scriptWords(scripts[src]) : null) });"
        "process.stdout.write(made);")


def test_a_rule_is_kept_when_the_page_has_every_name_it_asks_for() -> None:
    if shutil.which("node") is None:
        return
    made = kept(SHEET, PAGE)
    css = re.search(r"<style data-critical>([\s\S]*?)</style>", made).group(1)
    for rule in [":root{--bg: #000;}", ".card{color: red;}", ".card .frame > img{width: 100%;}",
                 ".card:hover, .nowhere{color: green;}", ".card:not(.never){margin: 0;}",
                 '[data-tab="sets"] .card{padding: 1px;}', '.content::before{content: "}";}',
                 "@media (width >= 600px){.card{gap: 1px;}}", "@keyframes spin{", 'a[href^="https://x.y/{"]{color: pink;}']:
        assert rule in css, rule
    for gone in [".absent", "[data-missing]", "@media print", "@page", "(width >= 900px)", ".drawn-later", "comment"]:
        assert gone not in css, gone
    # In the sheet's own order, so the cascade is the sheet's.
    assert css.index(":root") < css.index(".card{color") < css.index("@media (width >= 600px)") < css.index("@keyframes")


def test_what_the_page_s_scripts_draw_is_in_its_first_css_and_their_own_names_are_not() -> None:
    if shutil.which("node") is None:
        return
    script = ("// .absent is only said in a comment\nconst drawnLater = 1;\n"
              "export const card = () => `<p class=\"drawn-later\">${drawnLater}</p>`;\n"
              "export const go = (way) => `icon-btn go-${way}`;\n"
              "export const state = (name) => `${name}-open`;")
    sheet = SHEET + ".go-back { left: 0; }\n.go { right: 0; }\n.menu-open { top: 0; }\n.gone { top: 1px; }\n"
    css = re.search(r"<style data-critical>([\s\S]*?)</style>", kept(sheet, PAGE, {"/page.js": script})).group(1)
    assert ".drawn-later{color: teal;}" in css
    assert ".absent" not in css
    # A name a template makes ("go-${way}", "${name}-open") is had; one it cannot make is not.
    assert ".go-back{left: 0;}" in css and ".menu-open{top: 0;}" in css
    assert ".go{" not in css and ".gone" not in css


def test_the_sheets_are_named_so_that_none_is_waited_for_in_their_own_place() -> None:
    if shutil.which("node") is None:
        return
    made = kept(SHEET, PAGE)
    head = made[: made.index("</head>")]
    # The inline rules where the first sheet was, the sheet itself right after it.
    assert re.search(r'<script src="/theme.js"></script>\n<style data-critical>[\s\S]*?</style>\n'
                     r'<link rel="stylesheet" href="/site.0123456789.css" media="print" data-later>\n'
                     r'<noscript><link rel="stylesheet" href="/site.0123456789.css"></noscript>\n'
                     r'<link rel="stylesheet" href="/other.css">\n<style>.own', head), head
    # A sheet it does not know is left as it was named; a page drawn so is left as it is.
    assert '<link rel="stylesheet" href="/other.css">' in head
    again = node("const c = await import('./api/_critical.js');"
                 f"process.stdout.write(c.firstScreen({json.dumps(made)}, {{ sheet: () => 'x{{}}', words: () => null }}));")
    assert again == made
    # No sheet named: the page as it is.
    plain = "<html><head><title>t</title></head><body></body></html>"
    assert node("const c = await import('./api/_critical.js');"
                f"process.stdout.write(c.firstScreen({json.dumps(plain)}, {{ sheet: () => 'x{{}}', words: () => null }}));") == plain


def test_theme_js_applies_each_sheet_as_it_loads_before_anything_else() -> None:
    theme = (ROOT / "web/theme.js").read_text(encoding="utf-8")
    first = theme.index('addEventListener("load"')
    assert first < theme.index("(() => {"), "the listener must run before anything that could stop the script"
    # On the window's load, not each sheet's: a sheet's restyle as it came
    # held up the first screen's picture (Lighthouse: home's LCP 0.6 s later).
    assert theme[first - 1] == "\n", "the window's load, not the document's"
    assert 'querySelectorAll("link[data-later]")' in theme[first:first + 200] and 's.media = "all"' in theme[first:first + 200]


def test_the_gallery_is_written_so_in_every_language_and_the_home_is_not() -> None:
    if shutil.which("node") is None:
        return
    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp)
        for item in (ROOT / "web").iterdir():
            if item.is_file() and item.suffix in (".css", ".js") and not item.name.startswith("_"):
                shutil.copyfile(item, out / item.name)
        for lang in ("", "de", "fr", "es"):
            (out / lang).mkdir(exist_ok=True)
            for page in ("index.html", "gallery.html"):
                shutil.copyfile(ROOT / "web" / lang / page, out / lang / page)
        site_tool.hashed_names(out)
        done = subprocess.run(["node", "tools/web/critical_css.mjs", str(out)], cwd=ROOT, capture_output=True, text=True,
                              timeout=120, stdin=subprocess.DEVNULL)
        assert done.returncode == 0, done.stdout + done.stderr
        names = site_tool.style_names()
        for lang in ("", "de", "fr", "es"):
            # The home waits for its sheets as before: inline, its poster came later on a phone.
            assert "data-critical" not in (out / lang / "index.html").read_text(encoding="utf-8"), lang
            for page in ("gallery.html",):
                html = (out / lang / page).read_text(encoding="utf-8")
                head = html[: html.index("</head>")]
                assert head.count("<style data-critical>") == 1, (lang, page)
                assert f'<link rel="stylesheet" href="{names["site"]}" media="print" data-later>' in head, (lang, page)
                # Nothing left that a browser waits for, but the plain names for one without scripts.
                assert not re.search(r'<link rel="stylesheet" href="[^"]+">', re.sub(r"<noscript>[\s\S]*?</noscript>", "", head))
                assert head.index('<script src="/theme.js">') < head.index("data-later"), (lang, page)
                css = re.search(r"<style data-critical>([\s\S]*?)</style>", head).group(1)
                # The header, the footer and the cards are drawn from the first frame.
                for rule in (".site-head", ".site-foot", ".model"):
                    assert rule in css, (lang, page, rule)
                assert len(css) < len((ROOT / "web/site.css").read_text(encoding="utf-8")) / 2


def test_a_model_s_and_a_set_s_page_are_made_so_by_the_share_function() -> None:
    if shutil.which("node") is None:
        return
    share = (ROOT / "api/share.js").read_text(encoding="utf-8")
    assert "const drawn = firstScreenHere(speak(() => sharePage(" in share
    assert "return html(response, 200, firstScreenHere(speak(() => sharePage(origin, id, setModel(" in share
    assert "return html(response, 200, firstScreenHere(inLanguage(lang, words, () => catalogPage(" in share
    # As the function makes them in a checkout: the sheets and scripts read from web/.
    page = ('<html><head><script src="/theme.js"></script>\n<link rel="stylesheet" href="/site.css">\n'
            '<link rel="stylesheet" href="/directory.css">\n<link rel="stylesheet" href="/view3d.css">\n'
            '<script src="/model-page.js" type="module"></script></head>'
            '<body><article class="wrap wide model-page"><div class="top"></div></article></body></html>')
    made = node("const c = await import('./api/_critical.js');"
                f"process.stdout.write(c.firstScreenHere({json.dumps(page)}));")
    assert made.count("<style data-critical>") == 1
    for sheet in ("/site.css", "/directory.css", "/view3d.css"):
        assert f'<link rel="stylesheet" href="{sheet}" media="print" data-later>' in made
    css = re.search(r"<style data-critical>([\s\S]*?)</style>", made).group(1)
    assert ".model-page" in css
    # The table a deployment carries says the same words as the scripts themselves.
    table = json.loads(node("const c = await import('./api/_critical.js');"
                            "const fs = await import('node:fs');"
                            "const read = (src) => fs.existsSync('web' + src) ? fs.readFileSync('web' + src, 'utf8') : null;"
                            "process.stdout.write(JSON.stringify(c.scriptTableOf(c.PAGE_SCRIPTS, read)));"))
    assert set(table) >= set(json.loads(node("const c = await import('./api/_critical.js');"
                                             "process.stdout.write(JSON.stringify(c.PAGE_SCRIPTS));")))
    assert "/card.js" in table and "model" in table["/card.js"]["words"]


def test_the_share_function_is_packaged_with_its_sheets_and_its_scripts_words() -> None:
    packer = (ROOT / "tools/package_api.sh").read_text(encoding="utf-8")
    assert 'cp "web/$sheet.css" "$fn/_css_$sheet.css"' in packer
    assert 'critical_css.mjs --script-words "$fn/_script_words.json"' in packer
    deploy = (ROOT / "tools/deploy.sh").read_text(encoding="utf-8")
    # The last step that writes a page: after the home's first posts.
    assert deploy.index("tools/web/home_shelf.mjs .vercel/output/static") < deploy.index("tools/web/critical_css.mjs .vercel/output/static")


def test_an_attribute_a_script_sets_by_its_dataset_name_is_had() -> None:
    """web/theme.js holds the beta bar's room with root.dataset.betabar before anything is drawn: its rule must be
    in the first CSS, or the first screen moves down 32 px when the sheet comes and up again when no bar is shown."""
    if shutil.which("node") is None:
        return
    script = 'document.documentElement.dataset.betabar = "held";\nel.dataset.listOpen = "";\n'
    sheet = (SHEET + ":root[data-betabar] body { padding-top: 32px; }\n:root[data-list-open] body { top: 0; }\n"
             ":root[data-never-set] body { top: 1px; }\n")
    css = re.search(r"<style data-critical>([\s\S]*?)</style>", kept(sheet, PAGE, {"/page.js": script})).group(1)
    assert ":root[data-betabar] body{padding-top: 32px;}" in css
    assert ":root[data-list-open] body{top: 0;}" in css
    assert "data-never-set" not in css


def test_the_first_screen_s_picture_is_asked_for_before_the_inline_css() -> None:
    """15-21 KB of inline CSS put the LCP <img> a round trip later on slow 4G (the set page's LCP 0.6 s later):
    the page's first fetchpriority="high" picture is preloaded ahead of it, a <picture>'s sources each where
    their media holds and its <img> where none does; a page with none asks nothing more."""
    if shutil.which("node") is None:
        return
    def first(page: str) -> str:
        return node("const c = await import('./api/_critical.js');"
                    f"process.stdout.write(c.firstPicture({json.dumps(page)}));")
    plain = first('<html><head></head><body><img src="/a.webp" alt="" width="1" height="1">'
                  '<img src="/b.webp" srcset="/b.webp 600w, /c.webp 1200w" sizes="100vw" fetchpriority="high"></body></html>')
    assert plain == ('<link rel="preload" as="image" href="/b.webp" imagesrcset="/b.webp 600w, /c.webp 1200w" '
                     'imagesizes="100vw" fetchpriority="high">\n')
    framed = first('<body><picture><source media="(width < 600px)" srcset="/p.webp 360w" sizes="180px">'
                   '<img src="/d.webp" fetchpriority="high"></picture></body>')
    assert 'href="/p.webp" imagesrcset="/p.webp 360w" imagesizes="180px" media="(width < 600px)"' in framed
    assert 'href="/d.webp" media="not all and (width < 600px)"' in framed
    assert first('<body><img src="/a.webp"><img src="https://x.y/b.webp" fetchpriority="high"></body>') == ""
    made = kept(SHEET, '<html><head><link rel="stylesheet" href="/site.css"></head><body>'
                       '<img src="/b.webp" fetchpriority="high" class="card"></body></html>', {})
    assert made.index('rel="preload" as="image" href="/b.webp"') < made.index("<style data-critical>")
