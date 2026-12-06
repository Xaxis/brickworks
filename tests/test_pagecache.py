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
  (web/sign-in.js), and every page names its module chain as modulepreload.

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
        " styles: d.STYLES, preloads: d.withPreloads('<head></head><script src=\"/follow.js\" type=\"module\"></script>') }));"))
    assert "s-maxage=300" in said["kept"] and "stale-while-revalidate=86400" in said["kept"] and "max-age=0" in said["kept"]
    assert re.search(r'<meta name="made" content="\d{13}">\n</head>', said["marked"])
    # A checkout names no deployment's files: the plain names, no preloads.
    assert said["styles"] == {"site": "/site.css", "directory": "/directory.css"}
    assert "modulepreload" not in said["preloads"]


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


def test_a_first_visit_never_loads_the_sign_in_and_names_its_chain() -> None:
    graph = site_tool.module_graph()
    for page in ("index.html", "gallery.html", "docs.html", "profile.html"):
        path = ROOT / "web" / page
        if not path.exists():
            continue
        text = path.read_text(encoding="utf-8")
        entries = [a or b for a, b in site_tool.MODULE_SCRIPT.findall(text)]
        loaded = set(entries) | {one for entry in entries for one in graph.get(entry, [])}
        if page != "profile.html":
            assert "/sign-in.js" not in loaded, page
    for script in ("/follow.js", "/landing.js", "/gallery.js", "/model-page.js", "/talk.js", "/person.js"):
        assert "/sign-in.js" not in graph.get(script, []), script
        assert "/code-boxes.js" not in graph.get(script, []), script
    # The pages about signing in import it themselves.
    assert "/sign-in.js" in graph["/settings.js"] and "/sign-in.js" in graph["/profile.js"]
    page = site_tool.preload_links('<head>\n</head><script src="/follow.js" type="module"></script>', graph)
    linked = re.findall(r'<link rel="modulepreload" href="([^"]+)">', page)
    assert "/account.js" in linked and "/card.js" in linked and "/follow.js" not in linked and "/sign-in.js" not in linked
    assert page.index("modulepreload") < page.index("</head>")
