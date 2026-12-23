#!/usr/bin/env python3
"""The gallery's tabs at their own addresses: /library, /builds, /gallery-lists.

    tools/browse_pages.py           write web/library.html, web/minifigures.html, web/builds.html and web/gallery-lists.html
    tools/browse_pages.py --check   say which differ from what this writes, and exit 1 if any do

The gallery is one page to browse (web/gallery.html, web/gallery.js;
browse, 2026-11-02): Top, New, Following, Builds, Lists and Sets are
its tabs, switched in place. Each tab is at the address its own page had,
so every link anyone kept, every sitemap's line and every search engine's
entry still lands on it: /builds and /library. Lists, the public lists,
were Collections at /collections until lists2a (2026-11-23), which named
them as people do: /gallery-lists now, /collections answering with a
permanent redirect there, its query kept (api/people.js op=moved, the
route in tools/deploy.sh), since /lists is your own (web/lists.html). A static site
serves a file at each, so each is a copy of web/gallery.html, written here:
the same page, with its own head (its title, its description, its canonical
link and its languages' alternates, its share card's words), the tab it
opens on marked, on <html data-tab> from the first frame, and the search's
words for that tab. Then tools/site_lang.py writes each in German, French
and Spanish (PAGES), as it does the gallery.

tests/test_browse_pages.py runs the check. Change web/gallery.html and run
this, then tools/site_lang.py; never a copy.
"""

from __future__ import annotations

import re
import sys
from collections.abc import Callable
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import site_shell  # noqa: E402  the header, marked for each copy's own page

ROOT = Path(__file__).resolve().parent.parent
WEB = ROOT / "web"
SITE = "https://brickworks.diy"
GALLERY = WEB / "gallery.html"
# Where the sets' every theme goes in /library (api/_sets.js THEMES_MARK).
THEMES_MARK = "<!--set-themes-->"

# Each copy: its file, its address, its tab (gallery.html's data-tab), its
# head's words, and its search's (each list's own in web/*.js says the same
# once the page has switched to it).
COPIES = {
    "library.html": {
        "path": "/library", "tab": "sets",
        "title": "Sets · Every LEGO® set and its parts, in Brickworks",
        "description": "Every LEGO® set there is, each with its whole parts list drawn by Brickworks: see what you own of it, "
                       "open its parts in Brickworks, and build the ones LDraw's Official Model Repository has in 3D.",
        "card": "Every LEGO® set, in Brickworks",
        "card_said": "Every LEGO® set there is, with its parts list: the ones LDraw has modelled in 3D to turn and build in Brickworks.",
        "h1": "Sets",
        "lede": "Every LEGO® set there is, with its parts list and its building instructions: keep the ones you have and want.",
        "label": "Search every set", "placeholder": "Search sets by name, number, theme or year",
    },
    "minifigures.html": {
        "path": "/minifigures", "tab": "figs",
        "title": "Minifigures · Every LEGO® minifigure, in Brickworks",
        "description": "Every LEGO® minifigure there is, searchable by name, theme and year, with the sets each comes in: "
                       "tap I have it and I want it to keep your collection.",
        "card": "Every LEGO® minifigure, in Brickworks",
        "card_said": "Every LEGO® minifigure there is, with the sets it comes in: keep the ones you have and want.",
        "h1": "Minifigures",
        "lede": "Every LEGO® minifigure there is, with the sets it comes in: keep the ones you have and want.",
        "label": "Search every minifigure", "placeholder": "Search minifigures by name, number, theme or year",
    },
    "builds.html": {
        "path": "/builds", "tab": "builds",
        "title": "Builds · Real models built from the Brickworks gallery",
        "description": "Photos of real builds: models from the Brickworks gallery that people built in bricks, each linked to "
                       "the model it was built from and to its builder.",
        "card": "Builds in the Brickworks gallery",
        "card_said": "Photos of real builds of models from the Brickworks gallery, each linked to its model and its builder.",
        "h1": "Builds",
        "lede": "Photos of real builds of models from the Brickworks gallery, each linked to its model and its builder.",
        "label": "Search the builds", "placeholder": "Search builds by the model built",
    },
    "gallery-lists.html": {
        "path": "/gallery-lists", "tab": "collections",
        "title": "Lists — the Brickworks gallery",
        "description": "Lists of sets and models made by the people who build them: what to build next, a theme, a shelf. "
                       "Follow one to see what is put in it.",
        "card": "Lists in the Brickworks gallery",
        "card_said": "Lists of sets and models made by the people who build them: follow one to see what is put in it.",
        "h1": "Lists",
        "lede": "Lists of sets and models made by the people who build them: follow one to see what is put in it.",
        "label": "Search the lists", "placeholder": "Search lists by name or builder",
    },
}


def attribute(value: str) -> str:
    return value.replace("&", "&amp;").replace('"', "&quot;").replace("<", "&lt;")


def replaced(text: str, pattern: str, new: str | Callable[[re.Match[str]], str], what: str, count: int = 1) -> str:
    """[text] with [pattern] put as [new] (words, or what a match is to be
    made: a function of it): exactly [count] times, or this stops."""
    out, n = re.subn(pattern, new if callable(new) else lambda _: str(new), text, flags=re.S)
    if n != count:
        raise SystemExit(f"browse_pages: web/gallery.html's {what} was found {n} times, not {count}")
    return out


def copy(name: str, gallery: str) -> str:
    """web/[name] as it is written from [gallery]."""
    one = COPIES[name]
    at = f"{SITE}{one['path']}"
    out = replaced(gallery, r"<!--.*?-->(?=<html)", f"<!--\n  {one['path']}: the gallery (web/gallery.html) on its {one['tab'].capitalize()} "
                   f"tab, written by tools/browse_pages.py\n  from it: change that and run it, never this.\n-->", "opening comment")
    out = replaced(out, r'--><html lang="en">', f'--><html lang="en" data-tab="{one["tab"]}">', "<html>")
    out = replaced(out, r"<title>[^<]*</title>", f"<title>{one['title']}</title>", "<title>")
    out = replaced(out, r'<meta name="description" content="[^"]*">', f'<meta name="description" content="{attribute(one["description"])}">',
                   "description")
    out = replaced(out, r'<link rel="canonical" href="[^"]*">', f'<link rel="canonical" href="{at}">', "canonical link")
    for code in ("en", "de", "fr", "es", "x-default"):
        where = f"{SITE}{'' if code in ('en', 'x-default') else '/' + code}{one['path']}"
        out = replaced(out, rf'<link rel="alternate" hreflang="{code}" href="[^"]*">',
                       f'<link rel="alternate" hreflang="{code}" href="{where}">', f"{code} alternate")
    for prop, said in (("og:title", one["card"]), ("og:description", one["card_said"])):
        out = replaced(out, rf'<meta property="{prop}" content="[^"]*">', f'<meta property="{prop}" content="{attribute(said)}">', prop)
    out = replaced(out, r'<meta property="og:url" content="[^"]*">', f'<meta property="og:url" content="{at}">', "og:url")
    for prop, said in (("twitter:title", one["card"]), ("twitter:description", one["card_said"])):
        out = replaced(out, rf'<meta name="{prop}" content="[^"]*">', f'<meta name="{prop}" content="{attribute(said)}">', prop)
    out = replaced(out, r'(<form class="finder" id="finder" role="search" action=")/gallery(")',
                   lambda found: f"{found.group(1)}{one['path']}{found.group(2)}", "search form")
    # Its own title and line (sitefixB; sitewalk #5: Sets, Minifigures and
    # Lists wore the Gallery's), as its list's heading() says them once the
    # page has switched to it (web/gallery.js).
    out = replaced(out, r'<h1 id="gallery-h">[^<]*</h1>', f'<h1 id="gallery-h">{one["h1"]}</h1>', "h1")
    out = replaced(out, r'<p class="lede" id="gallery-lede">[^<]*</p>', f'<p class="lede" id="gallery-lede">{one["lede"]}</p>',
                   "the title's line")
    out = replaced(out, r'<span class="visually-hidden" id="q-said">[^<]*</span>',
                   f'<span class="visually-hidden" id="q-said">{one["label"]}</span>', "search's name")
    out = replaced(out, r'placeholder="Search models, builders, tags"', f'placeholder="{attribute(one["placeholder"])}"', "search's placeholder")
    # The gallery's one inline script (the head's mark of an address that
    # asks anything, which keeps its served pick out of the first frame,
    # seo2) is the front's alone: no copy is served with a pick, and a theme's
    # own page, drawn from /library by the share function under a policy
    # with no inline script, would refuse it.
    out = replaced(out, r'<script>[^<]*classList\.add\("asked"\)</script>\n', "",
                   "the pick's inline script")
    # The tab it opens on marked, Top no longer; and on the row, where Builds
    # and Lists wait hidden till they hold somebody's work (gallery.js
    # showShelves): the tab shown is always there.
    # (Each tab's name for a press, data-press, rides along: web/tally.js.)
    out = replaced(out, r'(<a href="/gallery" data-tab="top"(?: data-press="[a-z_]+")?) aria-current="page"',
                   lambda found: found.group(1), "Top's mark")
    out = replaced(out, rf'(<a href="[^"]*" data-tab="{one["tab"]}"(?: data-press="[a-z_]+")?)(?: hidden)?',
                   lambda found: f'{found.group(1)} aria-current="page"', f"{one['tab']} tab")
    # The sets' every theme, each a link a crawler reads before scripts run
    # (seo2): filled in where this mark is, from the catalogue the deploy
    # ships, by tools/web/library_themes.mjs, and by api/share.js on a
    # theme's own page. A checkout's page leaves it empty.
    if one["tab"] == "sets":
        out = replaced(out, r'(\t<section class="wrap wide yours" aria-labelledby="sources-h")',
                       lambda found: f"\t{THEMES_MARK}\n{found.group(1)}", "sets' sources")
    # The header's own link marked as the shell marks this page: each tab's
    # copy is the Gallery (tools/site_shell.py OWN).
    return site_shell.HEADER.sub(lambda _: site_shell.marked(site_shell.shell()[1], name), out, count=1)


def written() -> dict[Path, str]:
    gallery = GALLERY.read_text(encoding="utf-8")
    return {WEB / name: copy(name, gallery) for name in COPIES}


def main(argv: list[str]) -> int:
    check = "--check" in argv
    stale = []
    for path, text in written().items():
        if path.exists() and path.read_text(encoding="utf-8") == text:
            continue
        if check:
            stale.append(path.relative_to(ROOT))
            continue
        path.write_text(text, encoding="utf-8")
        print(f"browse_pages: wrote {path.relative_to(ROOT)}")
    for path in stale:
        print(f"browse_pages: {path} is not what tools/browse_pages.py writes from web/gallery.html: run it")
    return 1 if stale else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
