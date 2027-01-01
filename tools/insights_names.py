#!/usr/bin/env python3
"""The names a row of /admin › Analytics may hold, as closed sets the server
keeps (infix, 2026-11-18; docs/ANALYTICS.md, api/_analytics.js).

A beacon is the browser's word, and anybody can send one. Before this, any
name that fit the pattern was a row and a line in the owner's read: 4,000
made-up names made the read 948 KB (inreview H2). Now a name is kept only
when the code that counts it names it:

  site view      the site's own pages (each English page's canonical path),
                 web/tally.js's page templates and the pages the server
                 draws whole (SERVER_PAGES: /village)
  site press     a control a page names (data-press, in the pages and in the
                 scripts and functions that draw them) and a link off the
                 site by where it goes (web/follow.js OUT)
  site act       an API web/tally.js watches (its ACTS) and an op that API's
                 code answers, or the HTTP method it answers without one
  studio tool    the studio's tools (src/ui/edit_verbs.gd MODES)
  studio panel   web/tally.js's PANELS
  studio press   a control the studio names to the page (every
                 controls_by_name in src/, and the view cube's faces: each
                 word its body names, and its file's words where it keys
                 by a variable or a node's name, a format's %d as the #
                 the page tells); a name made from a prefix and a number
                 or a word is a family: the prefix and each word it can
                 take (the words of each file that makes it, "%s" formats'
                 too, and HANDED's where another file gives them: the
                 rails' tabs are Main's), or a part's id
  studio command a command of the studio's palette (src/ui/shell.gd)
  studio run     Simulate, Render (by kind), a booklet, Together
  error          a script of the site's (web/*.js) or the studio's
                 (src/**/*.gd, ui/**/*.gd) and a line

  python3 tools/insights_names.py           writes api/_insights_names.js
  python3 tools/insights_names.py --check   says whether it is up to date, and
                                            whether every name api/_loop.js's
                                            LOOP counts is one kept
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "api" / "_insights_names.js"
NAME = re.compile(r"^[a-z0-9_:/#.-]{1,60}$")


def name_of(text: str, digits: bool = False) -> str:
    """web/tally.js nameOf, for ASCII: lower case, spaces as _, digits as #."""
    plain = re.sub(r"\s+", "_", text.strip().lower())
    if not digits:
        plain = re.sub(r"[0-9]+", "#", plain)
    return re.sub(r"[^a-z0-9_:/#.-]", "", plain)[:60]


def strings(text: str) -> list[str]:
    return re.findall(r'"((?:[^"\\\n]|\\.){1,60})"', text)


def bodies(text: str, func: str) -> list[str]:
    """Each body of [func] in a GDScript file: its indented lines."""
    return [m.group(1) for m in re.finditer(rf"^func {func}\([^\n]*\n((?:[ \t]+[^\n]*\n|[ \t]*\n)*)", text, re.M)]


def tally_js() -> str:
    return (ROOT / "web" / "tally.js").read_text(encoding="utf-8")


# The pages the server draws whole, each by its canonical path: the
# village (api/_village.js villagePage; guidecount: its visits were dropped
# as unknown, so nobody could tell who went to see it).
SERVER_PAGES = {"/village": "api/_village.js"}


def site_views() -> set[str]:
    out = {"/other"}
    for path, drawn_by in SERVER_PAGES.items():
        if f"const path = `{path}" in (ROOT / drawn_by).read_text(encoding="utf-8"):
            out.add(path)
    src = tally_js()
    out.update(re.search(r'TEMPLATE_NAMES = "([^"]+)"', src).group(1).split(" "))
    for page in (ROOT / "web").rglob("*.html"):
        rel = page.relative_to(ROOT / "web").as_posix()
        if re.match(r"^(de|fr|es)/", rel) or rel.startswith(("_", "e/", "b/")):
            continue
        found = re.search(r'<link rel="canonical" href="https?://[^/"]+(/[^"]*)"', page.read_text(encoding="utf-8", errors="replace"))
        if not found:
            continue
        path = re.sub(r"^/(de|fr|es)(?=/|$)", "", found.group(1)).rstrip("/") or "/"
        if re.match(r"^/[a-z0-9_/.-]{0,79}$", path):
            out.add(path)
    return out


PRESS = r"[a-z][a-z0-9_]{1,59}"


def site_presses() -> set[str]:
    """The controls the site's pages name for a press (sitepress, 12-23:
    web/follow.js hears them, web/tally.js counts them): each data-press
    the English pages (their language copies are the same markup) and the
    scripts and functions that draw pages write, as a literal or as the
    literals of its expression (data-press="${set ? "card_set" : ...}"),
    a tab's press: "..." (api/_tabs.js), and the links off the site by
    where they go (web/follow.js OUT)."""
    out: set[str] = set()
    files = [p for p in (ROOT / "web").rglob("*.html") if not re.match(r"^(de|fr|es)/", p.relative_to(ROOT / "web").as_posix())]
    files += sorted((ROOT / "web").glob("*.js")) + sorted((ROOT / "api").glob("*.js"))
    for path in files:
        if path.name == "_insights_names.js":
            continue
        text = path.read_text(encoding="utf-8", errors="replace")
        if "press" not in text:
            continue
        out.update(re.findall(rf'data-press="({PRESS})"', text))
        for said in re.findall(r'data-press="\$\{(.*?)\}"', text):
            out.update(name for name in re.findall(rf'"({PRESS})"', said) if "_" in name)
        out.update(re.findall(rf'\bpress: "({PRESS})"', text))
        # A control a script makes names its press as data-press does
        # (challengedoor: el.dataset.press = "challenge_page_enter", or the
        # literals of its expression).
        for said in re.findall(r'\.dataset\.press = ([^;\n]+)', text):
            out.update(name for name in re.findall(rf'"({PRESS})"', said) if "_" in name)
    found = re.search(r"const OUT = \[(.*?)\];", (ROOT / "web" / "follow.js").read_text(encoding="utf-8"), re.S)
    out.update(re.findall(r'"(out_[a-z]+)"', found.group(1)) if found else [])
    return {n for n in out if NAME.match(n)}


def copy_acts() -> set[str]:
    """The acts the studio says itself (web/tally.js STUDIO_ACTS): a link's
    copy, step by step (loop2), and a guest's one ask to keep their build
    with an account, shown, pressed, put away and a sign-up from it
    (guestask, src/ui/keep_ask.gd), and a booklet made and its PDF saved
    (makerpages, Main.BOOKLET_MADE and BOOKLET_PDF)."""
    found = re.search(r"const STUDIO_ACTS = \[(.+?)\];", tally_js(), re.S)
    return set(re.findall(r'"(studio\.(?:copy|keep_ask|booklet)_[a-z_]+)"', found.group(1))) if found else set()


def guide_acts() -> set[str]:
    """The first build's guide's acts (web/tally.js GUIDE_ACTS, guidecount):
    begun, each step, done and skipped, each a row of its own with its n and
    ms (src/ui/first_build.gd FirstBuild._tell)."""
    found = re.search(r"const GUIDE_ACTS = \[(.+?)\];", tally_js(), re.S)
    return set(re.findall(r'"(studio\.guide_[a-z_]+)"', found.group(1))) if found else set()


def acts() -> set[str]:
    src = tally_js()
    fns = re.findall(r'"([a-z_]+)"', re.search(r"const ACTS = new Set\(\[([^\]]+)\]\)", src).group(1))
    skip = set(re.findall(r'"([a-z_]+)"', re.search(r"const NOT_ACTS = new Set\(\[([^\]]+)\]\)", src).group(1)))
    # Said by the page itself (web/tally.js): a sign-in made there, and a new
    # account's sign-up finished (its age question answered), on the site's
    # pages and in the studio (src/account/account.gd tell_page).
    out = {"account.signed_in", "account.signed_up"}
    # The acts a page says itself (a kit to post a model elsewhere, taken).
    out.update(re.findall(r'"(share\.kit_[a-z]+)"', re.search(r"const KIT_ACTS = \[([^\]]+)\]", src).group(1)))
    # And those a page pushes to window.brickworksActs (invitepage, cheers).
    out.update(re.findall(r'"([a-z]+\.[a-z_]+)"', re.search(r"const PAGE_ACTS = \[([^\]]+)\]", src).group(1)))
    for fn in fns:
        files = [ROOT / "api" / f"{fn}.js"]
        text = "\n".join(f.read_text(encoding="utf-8") for f in files if f.exists())
        ops: set[str] = set()
        ops.update(re.findall(r'\bop\s*===\s*"([a-z_]+)"', text))
        ops.update(re.findall(r'"([a-z_]+)"\s*===\s*op\b', text))
        for listed in re.findall(r"\[((?:\s*\"[a-z_]+\",?)+)\s*\]\.includes\(op\)", text):
            ops.update(re.findall(r'"([a-z_]+)"', listed))
        for listed in re.findall(r"(?:const|let) [A-Z_]+ = (?:new Set\()?\[((?:\s*\"[a-z_]+\",?\s*)+)\]", text):
            ops.update(re.findall(r'"([a-z_]+)"', listed))
        # An op table: { name: () => ..., } as api/admin.js keeps one.
        ops.update(re.findall(r"^\s+([a-z_]+): (?:async )?\([^)]*\) =>", text, re.M))
        ops.update(["post", "put", "patch", "delete"])
        out.update(f"{fn}.{op}" for op in ops if op not in skip and NAME.match(f"{fn}.{op}"))
    return out


def modes() -> set[str]:
    text = (ROOT / "src" / "ui" / "edit_verbs.gd").read_text(encoding="utf-8")
    block = re.search(r"const MODES: Array\[String\] = \[([^\]]+)\]", text).group(1)
    return set(re.findall(r'"([a-z_]+)"', block))


def panels() -> set[str]:
    block = re.search(r"const PANELS = \{(.*?)\n\};", tally_js(), re.S).group(1)
    return set(re.findall(r"(?:^|[\s,])([a-z_]+): ", block))


def commands() -> set[str]:
    out: set[str] = set()
    for path in (ROOT / "src").rglob("*.gd"):
        text = path.read_text(encoding="utf-8")
        if "_add(" not in text and "command(" not in text:
            continue
        out.update(name_of(n) for n in re.findall(r'\b_add\(\s*"([a-z][a-z0-9_]*)"', text))
        # The tables a loop adds: [["name", "Words", ...], ...].
        if path.name == "shell.gd":
            out.update(name_of(n) for n in re.findall(r'\[\s*"([a-z][a-z0-9_]*)",\s*"[A-Z0-9]', text))
            for const in re.findall(r'const COMMAND(?:: String)? = "([a-z_]+)"', text):
                out.add(name_of(const + "1"))
    for path in (ROOT / "src").rglob("*.gd"):
        for const in re.findall(r'const COMMAND(?:: String)? := ?"([a-z_]+)"|const COMMAND = "([a-z_]+)"',
                                path.read_text(encoding="utf-8")):
            word = next(c for c in const if c)
            out.add(name_of(word + "1"))
    out.add("find_part")
    return {n for n in out if n and NAME.match(n)}


def code_name(text: str) -> str:
    """[name_of] of a string the code formats: "doc_tab_%d" is told as
    doc_tab_3, which the page names doc_tab_#."""
    return name_of(re.sub(r"%0?\d*d", "0", text))


def rail_tabs() -> set[str]:
    """The tabs Main hands the folded rails (src/ui/studio/fold_rail.gd
    set_items, named "rail_<side>_<tab>"): each item's id in _show_rails
    (["parts", "brick", tr("Parts")]) and _tool_items ([panel, "simulate",
    "pulse", "Simulate mechanism"])."""
    text = (ROOT / "src" / "main.gd").read_text(encoding="utf-8")
    out: set[str] = set()
    for body in bodies(text, "_show_rails"):
        out.update(re.findall(r'\[\s*"([a-z_]+)",', body))
    for body in bodies(text, "_tool_items"):
        out.update(re.findall(r'\[[^\[\]",]+,\s*"([a-z_]+)",\s*"[a-z_]+",\s*"[A-Z]', body))
    return out


def strip_notes() -> set[str]:
    """The notes of the strip, told in the bell (main.gd _notes_to_bell):
    each a notice "strip:" + its node's name, so its choice is the button
    notice_act_strip:full_offer, a node's ":" a "_" (notice_act_strip_full_offer;
    from its second, bell_acts', _2 on). Each name Main gives a note it puts
    in the strip (_full_offer.name = "full_offer")."""
    text = (ROOT / "src" / "main.gd").read_text(encoding="utf-8")
    out: set[str] = set()
    for held in re.findall(r"_notices\.get_child\(0\)\.add_child\((_[a-z][a-z0-9_]*)\)", text):
        out.update(name_of(n) for n in re.findall(rf'^\s+{held}\.name = "([A-Za-z0-9_]+)"', text, re.M))
    return out


# A family whose words are given by another file than its own (its own rule):
# the rails' tabs are Main's, and so are the strip's notes in the bell.
HANDED = {"rail_": rail_tabs, "notice_act_strip_": strip_notes}


def controls() -> tuple[set[str], dict[str, set[str]], set[str]]:
    """The studio's named controls: exact names, families {prefix: the words
    it can take} (each file's that makes it, and HANDED's), and the families
    that end in a part's id. A family also ends in a number (#), a command or
    a tool."""
    exact: set[str] = set()
    families: dict[str, set[str]] = {}
    parts: set[str] = set()
    for path in sorted((ROOT / "src").rglob("*.gd")):
        text = path.read_text(encoding="utf-8")
        # A notice's act in the bell's list, told as "notice_act_" and its id
        # (src/ui/notices.gd controls_by_name): each id a Notices.post names
        # (firstshare: the first save's Share it, api/_loop.js).
        if path.parent.name != "dev":
            exact.update("notice_act_" + n for n in re.findall(r'Notices\.post\(\s*"([a-z0-9_]+)"', text))
            # Or by its file's const (model_bar's FEED_NOTICE := "feed").
            for const in re.findall(r"Notices\.post\(\s*([A-Z][A-Z0-9_]*)\s*,", text):
                exact.update("notice_act_" + n for n in re.findall(
                    rf'^const {const}(?:: String)? :?= "([a-z0-9_]+)"', text, re.M))
        # Main's _page_controls names some of its own, and a body that
        # merges a helper's names (named.merge(_palette_controls())) has
        # that helper's too.
        found = bodies(text, "controls_by_name") + bodies(text, "face_points") + bodies(text, "_page_controls")
        for body in list(found):
            for helper in re.findall(r"\.merge\(\s*(_?[a-z][a-z0-9_]*)\(\)", body):
                found += bodies(text, helper)
            # Or a helper handed the dictionary to fill (share_view's
            # _party_controls(named)).
            for helper in re.findall(r"^\s*(_[a-z][a-z0-9_]*)\((?:named|out)\)\s*$", body, re.M):
                found += bodies(text, helper)
        if not found:
            continue
        # A body that hands over a dictionary of its file's (return _controls,
        # _named.duplicate(): the steps bar's and the library's) has each key
        # the file writes into it, wherever it does.
        held = {m for body in found for m in re.findall(
            r"(?:return|=|merge\()\s*(_[a-z][a-z0-9_]*)(?:\.duplicate\(\))?\s*\)?\s*$", body, re.M)}
        held = {m for m in held if re.search(rf"^var {m}(?:: Dictionary| := \{{| = \{{)", text, re.M)}
        if held:
            found.append("".join(line + "\n" for line in text.splitlines()
                                 if re.search(rf"\b(?:{'|'.join(held)})\[[^\]\n]+\]\s*=[^=]", line)))
        # The words a family in this file can end in: its own short words,
        # as a name. A file that makes its controls from the command registry
        # (Commands: the toolbar's tool_mode_move) has the registry's too.
        said = text
        if "Commands." in text:
            said += (ROOT / "src" / "core" / "commands.gd").read_text(encoding="utf-8")
        # A word the code formats is told with its number: "Colour%d" is the
        # swatch Colour15, which parts_hand_ + its name makes parts_hand_colour#.
        words = {w for w in (code_name(s) for s in strings(said)) if re.match(r"^[a-z0-9_#]{1,24}$", w)}
        for body in found:
            # A key as the page is told it, words and all ("part search"),
            # which the page's nameOf makes part_search.
            for key in re.findall(r'"([A-Za-z0-9_ ]+)"\s*:', body):
                exact.add(name_of(key))
            for key in re.findall(r'\[\s*"([A-Za-z0-9_ ]+)"\s*\]\s*=', body):
                exact.add(name_of(key))
            # Any other word the body names (a key chosen from a list:
            # name if name in ["new", "open", "save"] else "tool_" + name),
            # and a key made with a number ("tile picture %d" % n).
            for word in strings(body):
                if re.match(r"^(?:[A-Za-z0-9_ ]|%0?\d*d){1,40}$", word):
                    exact.add(code_name(word))
            # A key held in a variable (out[name] = _arrows[name]), or a
            # node's own name (out[String(tab.name)] = tab: doc_tabs names
            # its tabs "doc_tab" and "doc_tab_%d"), is one of its file's own
            # words.
            if re.search(r"\[\s*(?:str\(|String\()?[a-z_][a-z0-9_.]*\)?\s*\]\s*=", body):
                exact.update(words)
            for line in body.splitlines():
                # "prefix_" + a part's id (parts_tile_3069b, told as
                # parts_tile_#b): a family of its own, the id's shape its words.
                # A part's: a cell's info.id or a part_id, not any id (a
                # settings section's).
                part_of = re.findall(r'"([a-z0-9_]*_)"\s*\+\s*[a-z_.]*(?:\binfo\.id|\bpart_id)\b(?!\s*\()', line)
                parts.update(part_of)
                # "prefix_" + word, "prefix %d" % n, "prefix_%s_%s" % [a, b], and a key built in a variable first.
                for prefix in (re.findall(r'"([A-Za-z0-9_ ]*[_ ])"\s*\+', line)
                               + re.findall(r'"([A-Za-z0-9_ ]*[_ ])%d"\s*%', line)):
                    if prefix in part_of:
                        continue
                    # "tile picture " is told as tile_picture_#: its space a _.
                    families.setdefault(name_of(prefix.replace(" ", "_")), set()).update(words)
                for prefix, rest in re.findall(r'"([A-Za-z0-9_ ]*[_ ])%s((?:[^"\\]|\\.)*)"\s*%', line):
                    # The words between and after ("rail_%s_unfold": unfold)
                    # are the family's too.
                    said_after = {code_name(w) for w in re.split(r"%s|_", rest) if w}
                    families.setdefault(name_of(prefix.replace(" ", "_")), set()).update(words | said_after)
                for prefix in re.findall(r'(?:prefix|key)\s*\+\s*"([a-z0-9_]+)"', line):
                    exact.add(name_of(prefix))
        # A prefix kept in a variable or a const: var prefix := "claude_"
        for prefix in re.findall(r'(?:var|const) (?:prefix|PREFIX)[^=\n]*=\s*"([a-z0-9_]*)"', text):
            for body in found:
                for rest in re.findall(r'prefix\s*\+\s*"([a-z0-9_]+)"', body):
                    exact.add(name_of(prefix + rest))
    for prefix, handed in HANDED.items():
        families.setdefault(prefix, set()).update(handed())
    # A menu of shops' rows (src/ui/shop_menu.gd named, merged by the panel
    # that made it): ShopMenu.made([shops], prefix[, row prefix]), each row
    # its row prefix (the prefix and _) and the shop.
    # And a part a file lends its controls' names a prefix by (step_comments'
    # prefix + "_comments", set to "build" by build_mode): each such
    # prefix with each key its own file adds to it.
    for path in sorted((ROOT / "src").rglob("*.gd")):
        if path.parent.name == "dev":
            continue
        text = path.read_text(encoding="utf-8")
        for shops, prefix, row in re.findall(
                r'ShopMenu\.made\(\s*\[([^\]]*)\],\s*"([a-z0-9_]+)"(?:,\s*"([a-z0-9_]*)")?', text):
            exact.update(name_of((row or prefix + "_") + shop) for shop in re.findall(r'"([a-z0-9_]+)"', shops))
        for owner, given in re.findall(r"\b([a-z_]+)\.prefix = \"([a-z0-9_]+)\"", text):
            kind = re.search(rf"^var _?{owner}(?:: | := )([A-Z][A-Za-z0-9]*)", text, re.M)
            lent = next((p for p in (ROOT / "src").rglob("*.gd") if kind and re.search(
                rf"^class_name {kind.group(1)}\b", p.read_text(encoding="utf-8"), re.M)), None)
            if lent is None:
                continue
            for body in bodies(lent.read_text(encoding="utf-8"), "controls_by_name"):
                exact.update(code_name(given + rest)
                             for rest in re.findall(r'\bprefix\s*\+\s*"([a-z0-9_]+(?:%d)?)"', body))
    # The bin's Techniques tiles, "technique " and each technique's name
    # (src/ai/techniques.gd).
    table = (ROOT / "src" / "ai" / "techniques.gd").read_text(encoding="utf-8")
    exact.update(name_of("technique " + n) for n in re.findall(r'"name":\s*"([^"]{1,48})"', table))
    return {n for n in exact if NAME.match(n)}, {p: w for p, w in families.items() if p}, parts


def errors() -> dict[str, list[str]]:
    js = sorted({p.name for p in (ROOT / "web").rglob("*.js")} | {"page", "external"})
    # The design system's components (ui/) are the studio's scripts too.
    gd = sorted(p.relative_to(ROOT).as_posix() for top in ("src", "ui") for p in (ROOT / top).rglob("*.gd"))
    return {"js": [name_of(n, True) for n in js], "gd": [name_of(n, True) for n in gd]}


def mcp_tools() -> list[str]:
    """Every tool the connector serves: the studio's (tools/mcp_tools.json)
    and the relay's own (api/mcp.js RELAY_TOOLS)."""
    names = {one["name"] for one in json.loads((ROOT / "tools" / "mcp_tools.json").read_text(encoding="utf-8"))}
    relay = (ROOT / "api" / "mcp.js").read_text(encoding="utf-8")
    block = re.search(r"const RELAY_TOOLS = \[(.*?)\n\];", relay, re.S)
    names.update(re.findall(r'name: "([a-z_]+)"', block.group(1) if block else ""))
    return sorted(n.lower() for n in names if NAME.match(n.lower()))


def build() -> dict:
    tool_names = modes()
    command_names = commands()
    press, families, parts = controls()
    # Each family's words a list of "words", by its place: the families of
    # one file take the same list.
    lists: dict[tuple[str, ...], int] = {}
    for prefix in sorted(families):
        lists.setdefault(tuple(sorted(families[prefix])), len(lists))
    render_kinds = set()
    for path in (ROOT / "src").rglob("*.gd"):
        render_kinds.update(re.findall(r'_last = \{"kind": "([a-z]+)"', path.read_text(encoding="utf-8")))
    exact = {
        "site": {
            "view": sorted(site_views()),
            "act": sorted(acts()),
            # A press of a control a page names, or a link off the site by
            # where it goes (site_presses).
            "press": sorted(site_presses()),
            "load": ["site_cls", "site_fcp", "site_inp", "site_lcp", "site_ttfb"],
        },
        "studio": {
            "view": ["/app"],
            "tool": sorted(tool_names),
            "panel": sorted(panels()),
            "press": sorted(press),
            "command": sorted(command_names),
            "run": sorted({"simulate", "render", "booklet", "together", "together_joined", "pin_resolved"}
                          | {f"render_{k}" for k in render_kinds}),
            "milestone": ["first_part", "first_save", "studio"],
            # Somebody signed out putting a part down and saving on the device
            # (web/tally.js, trystudio: the studio is anybody's). And the
            # site's acts, which the studio makes through the same API and
            # web/tally.js counts the same way, on the studio's surface: a
            # publish from Share (share.post), a code asked (otp.post), a
            # sign-in and a sign-up made at the studio's door. Every one was
            # dropped as unknown until loop1 (2026-12-11).
            # And the studio keeping a person's unnamed build by a name at a
            # pause (src/ui/keep_by_name.gd, loop1). And a link's copy, step
            # by step, as the studio tells it (web/tally.js STUDIO_ACTS, loop2).
            # And the first build's guide, begun, each step, done and skipped (guidecount).
            "act": sorted(acts() | {"studio.guest_kept", "studio.guest_part", "studio.kept_by_name"} | copy_acts()
                          | guide_acts()),
            "part": ["placed"],
            "save": ["model"],
            # And a start whose file did not come (src/boot/shell.html fetchFailed, web/tally.js), by
            # what did not come and which engine (loadsilent). And a session this browser lost with no
            # end said, told at its next start (shell.html liveWatch, web/tally.js lostSessions): in use,
            # held (on screen, its thread held: lostuse) or put away, which engine, how long it ran, and
            # beside it _mb, its Wasm memory (lostpage), and how long before that start it went: _back
            # where that start is in the lost page's own tab, _gap in another. And studio_ui again, named
            # by how the start went (shell.html startHow, web/tally.js STARTED): the engine's files from
            # the cache, neither or one, which engine, a GPU or the processor drawing (edgestart).
            "load": sorted([f"studio_{m}" for m in ["compiled", "made", "ready", "data", "catalogue", "ui", "ttfb"]]
                           + [f"studio_failed_{what}_{engine}" for what in ["engine", "files", "data", "gone"]
                              for engine in ["threads", "nothreads"]]
                           + [f"studio_lost_{how}_{engine}{also}" for how in ["inuse", "held", "away"]
                              for engine in ["threads", "nothreads"] for also in ["", "_mb", "_gap", "_back"]]
                           + [f"studio_ui_{files}_{engine}_{drawn}" for files in ["cold", "part", "warm"]
                              for engine in ["threads", "nothreads"] for drawn in ["gpu", "soft"]]),
            "frames": ["frame_ms", "frame_p95_ms"],
        },
    }
    return {
        "exact": exact,
        # A press of a family: its prefix, then a number (#), a command, a
        # tool or a word it can take (by its list's place in "words": each
        # word of the files that make it).
        "families": {prefix: lists[tuple(sorted(families[prefix]))] for prefix in sorted(families)},
        "words": [list(words) for words in lists],
        # A press of a family that ends in a part's id (parts_tile_#b): its
        # prefix, then an id's shape (api/_analytics.js PART_ID).
        "parts": sorted(parts),
        "errors": errors(),
        "mcp": mcp_tools(),
    }


def render(data: dict) -> str:
    return ("// Made by tools/insights_names.py from the code that counts each name: never edit by hand.\n"
            "// The names a row of /admin › Analytics may hold (api/_analytics.js, docs/ANALYTICS.md).\n"
            f"export const NAMES = {json.dumps(data, separators=(',', ':'))};\n")


LOOP = ROOT / "api" / "_loop.js"
LOOP_LINE = re.compile(r'^\s*\["(discovered|opened|changed|shared)", "(site|studio)", "([a-z]+)", "([^"]+)"\],?\s*$', re.M)


def loop_unkept(data: dict) -> tuple[int, list[str]]:
    """The loop's lines (api/_loop.js LOOP) and those naming nothing the
    counter keeps: a step counted from a name that never lands reads 0 for
    good, so a unit's typo is refused here, not found in the console."""
    text = LOOP.read_text(encoding="utf-8") if LOOP.exists() else ""
    body = re.search(r"export const LOOP = \[(.*?)\n\];", text, re.S)
    lines = LOOP_LINE.findall(body.group(1)) if body else []
    unkept = [f"{step} {surface} {kind} {name}" for step, surface, kind, name in lines
              if name not in data["exact"].get(surface, {}).get(kind, [])]
    return len(lines), unkept


def main() -> int:
    data = build()
    text = render(data)
    looped, unkept = loop_unkept(data)
    for line in unkept:
        print(f"insights_names: api/_loop.js counts a name the counter never keeps: {line}")
    if not looped:
        print("insights_names: api/_loop.js has no LOOP lines this can read")
    if "--check" in sys.argv:
        if not OUT.exists() or OUT.read_text(encoding="utf-8") != text:
            print("insights_names: api/_insights_names.js is not what the code names: run python3 tools/insights_names.py")
            return 1
        if unkept or not looped:
            return 1
        print(f"insights_names: up to date, and the loop's {looped} names are all kept")
        return 0
    OUT.write_text(text, encoding="utf-8")
    sizes = {k: len(v) for k, v in data["exact"]["studio"].items()} | {f"site_{k}": len(v) for k, v in data["exact"]["site"].items()}
    print(f"insights_names: wrote {OUT.relative_to(ROOT)} ({len(text)} bytes): {sizes}, "
          f"{len(data['families'])} families, {len(data['words'])} word lists, {len(data['parts'])} by part id")
    return 0


if __name__ == "__main__":
    sys.exit(main())
