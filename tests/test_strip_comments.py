"""The site's stylesheets, pages' styles and scripts, and the studio's page, served without their comments
(tools/web/strip_comments.py, speed6, 2026-12-13): every comment gone, every string, template literal and regular
expression as it was, the line a statement ends on kept. tools/site.py writes the site so and tools/export.sh the
studio's page; the checkout keeps the comments."""

import importlib.util
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "web"))
import strip_comments as sc  # noqa: E402

_spec = importlib.util.spec_from_file_location("site_tool", ROOT / "tools" / "site.py")
site_tool = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(site_tool)


def test_a_script_loses_its_comments_and_keeps_its_strings_templates_and_patterns() -> None:
    source = (
        "// a whole line of why\n"
        "const url = \"https://brickworks.diy/app\"; // the studio\n"
        "const pattern = /\\/\\/[a-z/]+/g; /* a pattern of slashes */\n"
        "const half = width / 2 / scale;\n"
        "const page = `<p>${say(\"a // b\")}</p>\n"
        "// this line is the page's, not a comment\n"
        "${items.map((one) => `<i>${one /* inner */}</i>`).join(\"\")}`;\n"
        "function ends() {\n"
        "  return /* the answer\n"
        "  */ 42;\n"
        "}\n"
        "if (ok) /^go$/.test(word);\n"
        "const quoted = '/* not a comment */';\n"
        "/*! a licence stays */\n"
        "//# sourceMappingURL=x.map\n")
    made = sc.strip_js(source)
    assert "a whole line of why" not in made and "the studio" not in made and "a pattern of slashes" not in made
    assert "inner" not in made
    for kept in ('"https://brickworks.diy/app"', "/\\/\\/[a-z/]+/g", "width / 2 / scale", '"a // b"',
                 "// this line is the page's, not a comment", "'/* not a comment */'", "/^go$/.test(word)",
                 "/*! a licence stays */", "//# sourceMappingURL=x.map"):
        assert kept in made, kept
    # A comment holding a line break leaves the break: `return` ends its statement there, as it did.
    assert re.search(r"return\s*\n\s*42;", made), made
    # A line a comment was all of goes; the code's own lines stay where they were.
    assert made.startswith("const url = ")


def test_a_stylesheet_loses_its_comments_and_keeps_its_strings() -> None:
    source = ("/* the why of it */\n.a::before { content: \"/* kept */\"; }\n.b { color: red; /* inline */ }\n"
              ".c/* between */.d { margin: 0; }\n")
    made = sc.strip_css(source)
    assert "the why of it" not in made and "inline" not in made and "between" not in made
    assert '"/* kept */"' in made and ".c.d" in made and made.startswith(".a::before")


def test_a_page_loses_its_styles_and_scripts_comments_only() -> None:
    page = ("<!doctype html><!-- the page's own note --><style>/* why */ p { margin: 0; }</style>\n"
            "<script>// boot\nconst GODOT_CONFIG = {\"url\": \"/b/x//y\"};</script>\n"
            "<script type=\"application/ld+json\">{\"a\": \"// kept\"}</script>\n"
            "<script src=\"/x.js\"></script>")
    made = sc.strip_page(page)
    assert "why" not in made and "boot" not in made
    assert "<!-- the page's own note -->" in made and '{"a": "// kept"}' in made
    assert 'const GODOT_CONFIG = {"url": "/b/x//y"};' in made
    assert sc.strip_page_styles(page).count("// boot") == 1


def test_the_site_is_written_without_them_and_the_checkout_keeps_them() -> None:
    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp)
        site_tool.build(out)
        css = (out / "site.css").read_text(encoding="utf-8")
        assert "/*" in (ROOT / "web/site.css").read_text(encoding="utf-8")
        assert "/*" not in css.replace("/*!", "")
        # Every rule of the checkout's stylesheet is still there.
        assert css.count("{") == sc.strip_css((ROOT / "web/site.css").read_text(encoding="utf-8")).count("{")
        card = (out / "card.js").read_text(encoding="utf-8")
        assert re.search(r"(?m)^\s*//", (ROOT / "web/card.js").read_text(encoding="utf-8"))
        assert not re.search(r"(?m)^\s*//(?![#@])", card)
        home = (out / "index.html").read_text(encoding="utf-8")
        style = re.search(r"<style>(.*?)</style>", home, re.S).group(1)
        assert "/*" not in style
        # The home's markers (tools/web/home_shelf.mjs writes the first posts between them) are kept.
        assert "<!--week--><!--/week-->" in home
        # Nothing vendored is touched.
        viewer = next((ROOT / "web").glob("model-viewer-*/model-viewer.min.js"), None)
        if viewer:
            assert (out / viewer.relative_to(ROOT / "web")).read_bytes() == viewer.read_bytes()


def test_the_export_strips_the_studio_s_page_before_compressing_it() -> None:
    export = (ROOT / "tools/export.sh").read_text(encoding="utf-8")
    stripped = export.index('strip_comments.py --page "$dir/index.html"')
    assert stripped < export.index('compress_web "$dir" & squashing=$!')


def test_every_stripped_file_is_the_same_program_by_esbuild() -> None:
    """esbuild prints each script and stylesheet of web/ the same before and after (the viewer's cached deps)."""
    esbuild = Path.home() / ".cache/brickworks/viewerdeps/node_modules/esbuild/bin/esbuild"
    if not esbuild.exists() or shutil.which("node") is None:
        return
    done = subprocess.run([sys.executable, str(ROOT / "tools/web/strip_comments.py"), "--check", str(ROOT / "web")],
                          capture_output=True, text=True, timeout=1500, stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stdout[-2000:] + done.stderr[-2000:]


def test_every_web_page_the_export_makes_is_stripped_before_its_engine_is_compressed() -> None:
    # The threaded build's page (build_web) and the engine without threads'
    # (build_engine) are held equal beyond their engine's settings by
    # tools/web/place_build.py; rel-m477's deploy was refused when only the
    # first had lost its comments. Each function that exports a web page
    # strips it, before anything of its is compressed.
    export = (ROOT / "tools/export.sh").read_text(encoding="utf-8")
    bodies = re.findall(r"^(\w+)\(\) \{\n(.*?)^\}", export, flags=re.S | re.M)
    pages = {name: body for name, body in bodies if 'export_one "$preset" "$dir/index.html"' in body}
    assert set(pages) >= {"build_web", "build_engine"}, sorted(pages)
    for name, body in pages.items():
        assert 'strip_comments.py --page "$dir/index.html"' in body, f"{name} exports a web page and leaves its comments"
        stripped = body.index('strip_comments.py --page "$dir/index.html"')
        squashed = [body.index(m) for m in ('compress_web "$dir"', 'squash "$f"') if m in body]
        assert squashed and stripped < min(squashed), f"{name} compresses before it strips"
