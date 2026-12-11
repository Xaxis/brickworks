"""brickworks.diy/docs (tools/docs_site.py, from docs-site/) keeps in step with
what it documents: every feature in the feature map is on a page or named
as one a person never meets, every link goes somewhere, and the pages made
from the app's own tables say what those tables say."""

from __future__ import annotations

import importlib.util
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

_spec = importlib.util.spec_from_file_location("docs_site", ROOT / "tools/docs_site.py")
docs_site = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(docs_site)

DUMP = "godot --headless --path . --script src/dev/docs_menus.gd -- --menus-to=docs-site/generated/menus.json"


def test_every_feature_is_documented_and_every_link_resolves() -> None:
    """Like the feature map's own Stop hook: a feature added to
    .claude/skills/verify/features.json with no page fails here."""
    problems = docs_site.check()
    assert not problems, "\n".join(problems)


def _menu_names(items: list) -> list[str]:
    out = []
    for item in items:
        if "submenu" in item:
            out.append(">" + item["submenu"])
            out.extend(_menu_names(item.get("items", [])))
        elif item.get("line"):
            out.append("-")
        else:
            out.append(item["name"])
    return out


def test_the_menus_page_is_the_apps_menus() -> None:
    """docs-site/generated/menus.json is written off the real window; when
    the menus (src/core/commands.gd) or a command's words (src/ui/shell.gd)
    change, it is written again."""
    shell = (ROOT / "src/ui/shell.gd").read_text(encoding="utf-8")
    layout = (ROOT / "src/core/commands.gd").read_text(encoding="utf-8")
    menus = re.search(r"const MENUS: Array = \[(.*?)\n\]\n", layout, re.S).group(1)
    subs_text = re.search(r"const SUBMENUS: Dictionary = \{(.*?)\n\}\n", layout, re.S).group(1)
    subs = {k: re.findall(r'"([>a-z_0-9-]+)"', v)
            for k, v in re.findall(r'"([a-z_]+)": \[(.*?)\]', subs_text, re.S)}

    def expand(names: list[str]) -> list[str]:
        out = []
        for name in names:
            out.append(name)
            if name.startswith(">"):
                out.extend(expand(subs.get(name[1:], [])))
        return out

    wanted = {title: expand(re.findall(r'"([>a-z_0-9-]+)"', items))
              for title, items in re.findall(r'\["(\w+)", \[(.*?)\]\]', menus, re.S)}
    dump = json.loads((ROOT / "docs-site/generated/menus.json").read_text(encoding="utf-8"))
    have = {menu["title"]: _menu_names(menu["items"]) for menu in dump["menus"]}
    assert have == wanted, f"the menus changed: write docs-site/generated/menus.json again with\n  {DUMP}"
    # And the app's own menu, from the mark (Commands.APP_MENU).
    app_menu = re.findall(r'"([a-z_-]+)"', re.search(r"const APP_MENU: Array = \[(.*?)\]\n", layout, re.S).group(1))
    assert _menu_names(dump.get("app_menu", [])) == app_menu, \
        f"the Brickworks menu changed: write docs-site/generated/menus.json again with\n  {DUMP}"
    # The words of every command added by name (most are), as the dump has them.
    words = dict(re.findall(r'_add\("([a-z_0-9]+)", "([^"]+)",', shell))  # a plain literal, not one per platform
    said = {item["name"]: item["words"] for menu in dump["menus"] for item in _flat(menu["items"])}
    differ = [f"{name}: {said[name]!r} in the dump, {words[name]!r} in shell.gd"
              for name in said if name in words and said[name] != words[name]]
    assert not differ, "\n".join(differ) + f"\nwrite the menus again with\n  {DUMP}"


def _flat(items: list) -> list:
    out = []
    for item in items:
        if "submenu" in item:
            out.extend(_flat(item.get("items", [])))
        elif "name" in item:
            out.append(item)
    return out


def test_the_shortcuts_are_every_binding_the_app_lists() -> None:
    text = (ROOT / "src/ui/controls_hint.gd").read_text(encoding="utf-8")
    start = text.index("static func for_touch(")
    end = text.index("\nconst ON_THE_STRIP")
    listed = len(re.findall(r"\b(?:Binding\.new|keyed)\(", text[start:end]))
    start = text.index("static func for_keyboard(")
    end = text.index("\nstatic func _section(")
    listed += len(re.findall(r"\b(?:Binding\.new|keyed)\(", text[start:end]))
    sections = docs_site.keyboard()
    rows = [row for _, section in sections for row in section]
    assert len(rows) == listed, (len(rows), listed)
    names = [name for name, _ in sections]
    assert names[:6] == ["Building", "Tools", "Selecting", "The view", "The timeline", "Panels"], names
    undo = [does for keys, does, _ in rows if keys == ["Ctrl-Z"]]
    assert undo == ["undo"], undo
    # The keys the browser keeps for itself are said to be the desktop's alone.
    desktop = sorted(k for keys, _, only in rows if only for k in keys)
    assert desktop == ["Ctrl-N", "Ctrl-Q"], desktop


def test_the_pages_are_built_whole(tmp_path: Path) -> None:
    count = docs_site.build(tmp_path)
    nav, _ = docs_site.load()  # _nav.json, "@assistants" a page for each row of assets/assistants.json
    assert count == sum(len(group["pages"]) for group in nav)
    pages = [tmp_path / "docs.html", *sorted((tmp_path / "docs").glob("*.html"))]
    assert len(pages) == count
    for page in pages:
        text = page.read_text(encoding="utf-8")
        name = page.stem
        assert text.count("<h1>") == 1, name
        assert '<a class="skip" href="#main">' in text and '<main id="main"' in text, name
        assert '<link rel="canonical" href="https://brickworks.diy/docs' in text, name
        assert '<nav class="docs-side" id="docs-side" aria-label="Documentation">' in text, name
        assert text.count('aria-current="page"') >= 1, name
        assert "<script>" not in text, f"{name}: the site's policy allows no inline script"
    tools = json.loads((ROOT / "tools/mcp_tools.json").read_text(encoding="utf-8"))
    reference = (tmp_path / "docs/mcp-tools.html").read_text(encoding="utf-8")
    missing = [tool["name"] for tool in tools if f'id="{tool["name"]}"' not in reference]
    assert not missing, missing
    index = json.loads((tmp_path / "docs/search.json").read_text(encoding="utf-8"))
    assert any(row["u"] == "/docs/fresh-eyes" for row in index)
    assert any(row["u"].startswith("/docs/build-together") for row in index)


def test_each_page_has_a_copy_whose_frame_is_in_the_language(tmp_path: Path) -> None:
    """sitewalk 12-10 #6: Docs dropped a German, French or Spanish visitor
    into a site wholly English with no word. Each page's copy, /de/docs/<page>,
    has its frame in the language, one line that the pages are English, the
    page's own words as written and marked so, and its links in the copy."""
    docs_site.build(tmp_path)
    english = (tmp_path / "docs/build-together.html").read_text(encoding="utf-8")
    german = (tmp_path / "de/docs/build-together.html").read_text(encoding="utf-8")
    words = json.loads((ROOT / "web/_lang/de.json").read_text(encoding="utf-8"))["pages"]
    assert '<html lang="de">' in german and '<html lang="en">' in english
    # The frame in German: the bar, search, the line under the page.
    for said in ("Browse the docs", "Search the docs", "On this page", "Previous", "Next", "Skip to content"):
        assert f">{words[said]}" in german, said
        assert f">{said}<" not in german and f">{said} ·" not in german, said
    assert f'<p class="docs-lang">{words[docs_site.LANGUAGE_LINE]}</p>' in german
    assert docs_site.LANGUAGE_LINE not in english and 'class="docs-lang"' not in english
    # The page's own words English, as written, and said to be.
    article = re.search(r'<article class="docs-article"( lang="en")?>(.*?)</article>', german, re.S)
    assert article and article.group(1), "the copy's article is not marked English"
    whole = re.search(r'<article class="docs-article">(.*?)</article>', english, re.S).group(1)
    assert re.sub(r'href="[^"]*"', "", article.group(2)) == re.sub(r'href="[^"]*"', "", whole)
    assert "<!--held:" not in german and "⟦" not in german
    # Its links in the copy: the header's and the sidebar's, previous and next.
    assert 'href="/de/gallery"' in german and 'href="/de/docs"' in german and 'href="/de/docs/talk"' in german
    assert 'href="/docs/' not in re.sub(r'href="/docs/img/[^"]+"', "", german)
    # Each names the other, so web/theme.js takes a German visitor to the copy.
    for text in (english, german):
        for code, at in (("en", ""), ("de", "/de"), ("fr", "/fr"), ("es", "/es"), ("x-default", "")):
            assert f'<link rel="alternate" hreflang="{code}" href="https://brickworks.diy{at}/docs/build-together">' in text, code
    assert '<link rel="canonical" href="https://brickworks.diy/de/docs/build-together">' in german
    assert (tmp_path / "fr/docs.html").exists() and (tmp_path / "es/docs/build-together.html").exists()
    # The copies are as many as the pages, in each language.
    assert len(list((tmp_path / "es/docs").glob("*.html"))) == len(list((tmp_path / "docs").glob("*.html")))


def test_a_word_of_the_frame_with_no_entry_is_said() -> None:
    """tools/site_lang.py --check fails on a word of a docs copy's frame
    that a language has no entry for (docs_site.chrome_words)."""
    words = json.loads((ROOT / "web/_lang/fr.json").read_text(encoding="utf-8"))
    keys, missing, broken = docs_site.chrome_words("fr", words)
    assert not missing and not broken, (missing, broken)
    assert {"Browse the docs", docs_site.LANGUAGE_LINE, *docs_site.TITLED} <= set(keys)
    del words["pages"]["Browse the docs"]
    assert "Browse the docs" in docs_site.chrome_words("fr", words)[1]


def test_a_feature_named_twice_or_unknown_is_said() -> None:
    page = docs_site.Page("x", {}, "")
    docs_site.render(page, "## A\n<!-- covers\nui:one\n-->\n## B\n<!-- covers\nui:two\n-->\n")
    assert page.covers == {"ui:one": "a", "ui:two": "b"}
    try:
        docs_site.render(docs_site.Page("y", {}, ""), "<!-- covers\nui:one\nui:one\n-->\n")
    except SystemExit as said:
        assert "twice" in str(said)
    else:
        raise AssertionError("a feature covered twice on one page was let through")


def test_a_section_that_moved_is_sent_on_and_held_to_its_new_heading(monkeypatch) -> None:
    """A "page#anchor" in _moved.json: the old page carries it for web/docs.js,
    and --check fails while the old heading is still there or the new one is
    not, or its page is no page."""
    _, pages = docs_site.load()
    page = next(p for p in pages if p.name == "exports")
    assert 'data-moved="' in docs_site.moved_here(page)
    assert json.loads(docs_site.html.unescape(docs_site.moved_here(page).split('"')[1]))["lights"] == "/docs/render#lights"
    assert docs_site.moved_here(next(p for p in pages if p.name == "render")) == ""
    for planted, said in [({"exports#shop-lists": "render#lights"}, "still a heading there"),
                          ({"exports#gone": "render#nowhere"}, "no heading on render"),
                          ({"nopage#gone": "render"}, "a section of nopage, which is no page")]:
        monkeypatch.setattr(docs_site, "moved", lambda planted=planted: planted)
        problems = docs_site.check()
        assert any(said in problem for problem in problems), (planted, problems)


def test_a_tools_words_changed_by_hand_fail_until_its_doc_is_read_again(monkeypatch) -> None:
    """The tool list's words and each tool's doc cannot part quietly: a
    description changed by hand fails the check, and so does a doc whose
    tool is gone; written again (--write), the doc matches."""
    _, pages = docs_site.load()
    assert not docs_site.tool_problems(pages)
    real = docs_site.app_tools()
    changed = [dict(tool) for tool in real]
    changed[0]["description"] += " And one more sentence."
    monkeypatch.setattr(docs_site, "app_tools", lambda: changed)
    problems = docs_site.tool_problems(pages)
    assert any(f"docs-site/tools/{changed[0]['name']}.md is behind" in p for p in problems), problems
    doc = docs_site.tool_docs()[changed[0]["name"]]
    rewritten = docs_site.with_said(doc, changed[0])
    assert rewritten.count("And one more sentence.") == 1 and doc.notes in rewritten
    monkeypatch.setattr(docs_site, "app_tools", lambda: real[1:])
    problems = docs_site.tool_problems(pages)
    assert any(p.startswith(f"docs-site/tools/{real[0]['name']}.md is the doc of no tool") for p in problems), problems


def test_an_example_a_tool_would_refuse_is_said() -> None:
    schema = {"type": "object", "additionalProperties": False, "required": ["name"],
              "properties": {"name": {"type": "string"}, "view": {"type": "string", "enum": ["front", "top"]},
                             "bricks": {"type": "array", "items": {"type": "integer"}}}}
    assert docs_site.schema_problems({"name": "x", "view": "top", "bricks": [1, 2]}, schema, "t") == []
    said = docs_site.schema_problems({"view": "side", "bricks": [1, "2"], "colour": 4}, schema, "t")
    assert said == ["t lacks name, which it needs", 't.view is "side", not one of [\'front\', \'top\']',
                    't.bricks[1] is "2", not integer', "t has colour, which the tool does not take"], said


def _gd_read(literal: str) -> str:
    """A GDScript triple-quoted string as Godot reads it: a backslash at a
    line's end joins the lines, and a doubled backslash is one."""
    assert literal.startswith('"""') and literal.endswith('"""')
    body = literal[3:-3]
    return re.sub(r"\\(\\|\n)", lambda m: "\\" if m.group(1) == "\\" else "", body)


def test_the_words_a_session_is_told_are_the_pages_exactly() -> None:
    """src/ai/connector_guide.gd holds design-session.md's said blocks to the
    byte: the generator's line breaks are GDScript's to join again."""
    said = docs_site.said_blocks()
    made = docs_site.connector_guide()
    for name, (const, _) in docs_site.SAID_BLOCKS.items():
        literal = re.search(rf'^const {const} := ("""[\s\S]*?""")$', made, re.M).group(1)
        assert _gd_read(literal) == said[name], name
    tricky = 'a "quoted" path C:\\x\\ and ' + "word " * 40
    assert _gd_read(docs_site.gd_string(tricky)) == tricky
    assert "You design LEGO® models with this app's tools" in said["head"]
