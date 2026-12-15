#!/usr/bin/env python3
"""Which systems the desktop app is offered for, and every page's words for it.

    tools/offered.py                  say the state every page is built for
    tools/offered.py --state=linux    a page from stdin, as built for that state

One source: web/releases.json's "offered", which tools/release.py publish
writes (the systems of the release it publishes; a list from before 0.20.0
has none). The download page reads it in the browser (web/download.js).
Every other page that speaks of the desktop app keeps a span of words for
each state it may be in, and tools/site.py keeps the one for the state the
list says and drops the rest:

    <span data-desktop="none">A desktop app is coming soon.</span><span
      data-desktop="linux" hidden>The desktop app is out for Linux...</span>

and the docs the same in their Markdown (tools/docs_site.py read_page):

    {{desktop none: A desktop app is coming soon. ;; linux: The desktop app is out for Linux...}}

A state is "none" or the systems offered, joined by commas ("linux"). A page
with words for some states and none for the state the list says stops the
build: when macOS and Windows are offered, every such page needs words for
it before the site can go out. So the one commit of web/releases.json moves
every page together, and tests/test_desktop_claims.py fails a page that
says the desktop app is coming soon for a system the list offers, or that
it is out for one it does not (the owner, 2026-12-13: Linux now, macOS and
Windows once signed).
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RELEASES = ROOT / "web" / "releases.json"
SYSTEMS = ("linux", "macos", "windows")

OPEN = re.compile(r'<span\b([^>]*?)\s+data-desktop="([^"]+)"([^>]*)>')
TAG = re.compile(r"<span\b[^>]*>|</span>")
MACRO = re.compile(r"\{\{desktop (.+?)\}\}", re.S)


class Missing(ValueError):
    """A page has words for some states and none for this one."""


def offered(releases: Path = RELEASES) -> list[str]:
    """The systems the list offers, in SYSTEMS' order; none when it says none."""
    try:
        data = json.loads(releases.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return []
    named = data.get("offered") or []
    return [system for system in SYSTEMS if system in named]


def state(systems: list[str] | None = None) -> str:
    """"none", or the systems offered joined by commas."""
    systems = offered() if systems is None else systems
    return ",".join(s for s in SYSTEMS if s in systems) or "none"


def _closing(html: str, at: int) -> int:
    """Just after the </span> that closes the span opened before [at]."""
    depth = 1
    for tag in TAG.finditer(html, at):
        depth += -1 if tag.group(0) == "</span>" else 1
        if depth == 0:
            return tag.end()
    raise ValueError("a data-desktop span is never closed")


def html_for(html: str, now: str, where: str = "a page") -> str:
    """[html] with each data-desktop span for state [now] kept, shown and
    plain, and every other dropped whole. Raises Missing when the page has
    such spans and none for [now]."""
    kept: list[str] = []
    keys: set[str] = set()
    at = 0
    while (found := OPEN.search(html, at)) is not None:
        end = _closing(html, found.end())
        keys.add(found.group(2))
        kept.append(html[at:found.start()])
        if found.group(2) == now:
            attrs = re.sub(r"\s+hidden(?=\s|$)", "", found.group(1) + found.group(3)).rstrip()
            kept.append("<span%s>%s" % (attrs, html[found.end():end]))
        at = end
    kept.append(html[at:])
    if keys and now not in keys:
        raise Missing("%s has words for %s and none for %s: give it a data-desktop=\"%s\" span"
                      % (where, ", ".join(sorted(keys)), now, now))
    return "".join(kept)


def markdown_for(text: str, now: str, where: str = "a page") -> str:
    """[text] with each {{desktop KEY: words ;; KEY: words}} said as state [now]'s words."""
    def one(found: re.Match) -> str:
        words = {}
        for part in found.group(1).split(" ;; "):
            key, _, said = part.partition(": ")
            words[key.strip()] = said
        if now not in words:
            raise Missing("%s has words for %s and none for %s: add \"%s: ...\" to its {{desktop}}"
                          % (where, ", ".join(sorted(words)), now, now))
        return words[now]
    return MACRO.sub(one, text)


if __name__ == "__main__":
    # tools/offered.py --state=STATE < page.html: the page as built for
    # STATE, for a check that serves web/ as it is (tools/web/download_check.mjs).
    given = [arg.split("=", 1)[1] for arg in sys.argv[1:] if arg.startswith("--state=")]
    if given:
        sys.stdout.write(html_for(sys.stdin.read(), given[0], "the page given"))
        sys.exit(0)
    print("offered: %s (web/releases.json)" % state())
    sys.exit(0)
