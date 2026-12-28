#!/usr/bin/env python3
"""Put the website brickworks.diy serves around the app into one directory.

    tools/site.py OUT        the pages, pictures and files of web/, ready to serve

tools/deploy.sh runs it into .vercel/output/static; run it into a scratch
directory to look at the site locally (python3 -m http.server there, and
open /changelog.html: the clean addresses are the host's routes, not files).

Everything in web/ is copied as it is, apart from names starting with "_"
or "." (working parts: the render the share card is composed from) and
img/manifest.json, which says where each picture came from. One page is
written rather than copied: the changelog, filled from CHANGELOG.md and
web/releases.json, so it can never say something the release notes do not;
and each language's copy of it (web/de/changelog.html, tools/site_lang.py),
its heads, links and dates in the language from its words
(web/<code>/words.json), the notes as written, in English (lang="en").
Beside it, changelog.json: the newest releases' heads, for the beta's
page to say what is new this week (web/beta.js) without the whole page.
And the download page, in each language, carries the list as of this build
(tools/offered.py download_page), which it draws itself from before the
first paint (dlflash).
And the documentation at /docs is made from docs-site/ (tools/docs_site.py).

    tools/site.py --changelog=CODE   the changelog page in CODE's language
    tools/site.py --whats-new        changelog.json
    tools/site.py --style-names      the stylesheets' names as served, by their bytes
    tools/site.py --module-graph     each script and the modules it imports, all the way down
"""

from __future__ import annotations

import datetime
import hashlib
import html
import json
import os
import re
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import docs_site  # noqa: E402  the documentation, /docs
import offered  # noqa: E402  every page's words for the systems the desktop app is offered for
import site_shell  # noqa: E402  the footer's years, as of this build

sys.path.insert(0, str(Path(__file__).resolve().parent / "web"))
import strip_comments  # noqa: E402  the stylesheets and scripts as served, their comments left here

ROOT = Path(__file__).resolve().parent.parent
WEB = ROOT / "web"
MARK = "<!--changelog-->"


def inline(text: str) -> str:
    """The Markdown the changelog uses inside a line: code, bold, links."""
    out = html.escape(text, quote=False)
    out = re.sub(r"`([^`]+)`", r"<code>\1</code>", out)
    out = re.sub(r"\*\*([^*]+)\*\*", r"<b>\1</b>", out)
    out = re.sub(r"\[([^\]]+)\]\((https?://[^)\s]+)\)",
                 lambda m: f'<a href="{html.escape(m.group(2))}">{m.group(1)}</a>', out)
    return out


def english(words: str) -> str:
    return words


def day(iso: str, say=english) -> str:
    """"2026-10-11" as "11 October 2026", in [say]'s language ("11. Oktober
    2026"); anything else as it is."""
    try:
        d = datetime.date.fromisoformat(iso)
    except ValueError:
        return html.escape(iso)
    month = (say("January"), say("February"), say("March"), say("April"), say("May"), say("June"), say("July"),
             say("August"), say("September"), say("October"), say("November"), say("December"))[d.month - 1]
    return say("{day} {month} {year}").replace("{day}", str(d.day)).replace("{month}", month).replace("{year}", str(d.year))


def sections(markdown: str) -> list[dict]:
    """Each "## [version] - date" section: its blocks, in order."""
    found: list[dict] = []
    current: dict | None = None
    block: list[str] = []
    kind = ""

    def close() -> None:
        nonlocal block, kind
        if current is not None and block:
            current["blocks"].append((kind, " ".join(s.strip() for s in block)))
        block, kind = [], ""

    for line in markdown.splitlines():
        head = re.match(r"^## \[([^\]]+)\](?:\s*-\s*(\S+))?", line)
        if head:
            close()
            current = {"version": head.group(1), "date": head.group(2) or "", "blocks": []}
            found.append(current)
            continue
        if current is None:
            continue
        if line.startswith("### "):
            close()
            current["blocks"].append(("h3", line[4:].strip()))
        elif line.startswith("- "):
            close()
            kind, block = "li", [line[2:]]
        elif not line.strip():
            close()
        elif line.startswith("  ") and kind == "li":
            block.append(line)
        elif re.match(r"^\[[^\]]+\]:\s", line):
            close()  # a link reference at the foot of the file
        else:
            if kind != "p":
                close()
                kind = "p"
            block.append(line)
    close()
    return found


def render(found: list[dict], releases: dict, say=english, code: str = "en") -> str:
    """The releases as the changelog shows them: each one's head and date in
    [say]'s language, [code]'s, its link into the app in that language; its
    notes as they were written, in English."""
    by_version = {r["version"]: r for r in releases.get("releases", [])}
    app = "/app" if code == "en" else f"/app?lang={code}"
    notes = '<div class="release-notes">' if code == "en" else '<div class="release-notes" lang="en">'
    parts: list[str] = []
    for section in found:
        version = section["version"]
        blocks = section["blocks"]
        if not blocks:
            continue
        unreleased = version.lower() == "unreleased"
        anchor = "web" if unreleased else "v" + version
        release = by_version.get(version, {})
        date = release.get("date") or section["date"]
        parts.append(f'<article class="release" id="{anchor}" aria-labelledby="{anchor}-h">')
        # Its name and date in a head of their own, which stays beside the
        # notes as they scroll on a laptop (web/changelog.html).
        parts.append('<div class="release-head">')
        if unreleased:
            parts.append(f'<h2 id="{anchor}-h">{html.escape(say("On the web now"))}</h2>')
            where = html.escape(say("In the app at {app} now.")).replace(
                "{app}", f'<a href="{app}">brickworks.diy/app</a>')
            parts.append(f'<p class="when">{where}</p>')
        else:
            parts.append(f'<h2 id="{anchor}-h">Brickworks {html.escape(version)}</h2>')
            # Its date, and no link to its files: the desktop app is coming
            # soon (the owner, 2026-11-07), so neither /download nor the
            # release on GitHub is offered (tools/web/coming_soon_check.mjs).
            if date:
                parts.append(f'<p class="when"><time datetime="{html.escape(date)}">{html.escape(day(date, say))}</time></p>')
        parts.append(f'</div>\n{notes}')
        open_list = False
        for kind, text in blocks:
            if kind != "li" and open_list:
                parts.append("</ul>")
                open_list = False
            if kind == "h3":
                parts.append(f"<h3>{inline(text)}</h3>")
            elif kind == "li":
                if not open_list:
                    parts.append("<ul>")
                    open_list = True
                parts.append(f"<li>{inline(text)}</li>")
            else:
                parts.append(f"<p>{inline(text)}</p>")
        if open_list:
            parts.append("</ul>")
        parts.append("</div>\n</article>")
    return "\n".join(parts)


def changelog_page(code: str = "en") -> str:
    """web/changelog.html filled, or [code]'s copy of it in its words."""
    name = "changelog.html" if code == "en" else f"{code}/changelog.html"
    template = (WEB / name).read_text(encoding="utf-8")
    if MARK not in template:
        raise SystemExit(f"site: web/{name} has no {MARK} to fill")
    found = sections((ROOT / "CHANGELOG.md").read_text(encoding="utf-8"))
    releases = json.loads((WEB / "releases.json").read_text(encoding="utf-8"))
    words = {} if code == "en" else json.loads((WEB / code / "words.json").read_text(encoding="utf-8"))
    body = render(found, releases, lambda english: words.get(english, english), code)
    if "<article" not in body:
        raise SystemExit("site: CHANGELOG.md gave the changelog page nothing to say")
    return template.replace(MARK, body)


# How many releases changelog.json names, and how many of each one's heads.
NEWEST = 4
HEADS = 6


def whats_new() -> str:
    """The newest releases as the beta's page shows them (web/beta.js): each
    one's place on /changelog (#web for what is on the web and in no
    desktop release yet), its version, its date, and the heads of its notes
    (each item's words in bold), as written, in English."""
    found = sections((ROOT / "CHANGELOG.md").read_text(encoding="utf-8"))
    releases = json.loads((WEB / "releases.json").read_text(encoding="utf-8"))
    by_version = {r["version"]: r for r in releases.get("releases", [])}
    newest = []
    for section in found:
        version = section["version"]
        heads = [re.sub(r"`([^`]+)`", r"\1", bold.group(1)).strip() for kind, text in section["blocks"]
                 if kind == "li" and (bold := re.match(r"\*\*([^*]+)\*\*", text))]
        if not heads:
            continue
        unreleased = version.lower() == "unreleased"
        newest.append({"anchor": "web" if unreleased else "v" + version, "version": "" if unreleased else version,
                       "date": "" if unreleased else (by_version.get(version, {}).get("date") or section["date"]),
                       "heads": heads[:HEADS], "more": max(0, len(heads) - HEADS)})
        if len(newest) == NEWEST:
            break
    return json.dumps({"releases": newest}, ensure_ascii=False, indent=1) + "\n"


# The stylesheets every page waits on before it paints (pagecache,
# 2026-12-05): served under names that say their bytes, so a browser keeps
# them a year (tools/deploy.sh) and asks again only when they change. As
# /site.css and /directory.css they were asked again on every visit
# (max-age=0), each a round trip before the first paint.
STYLESHEETS = ("site", "directory")


def style_names() -> dict[str, str]:
    """{"site": "/site.<10 hex>.css", ...}: each stylesheet's name as a
    deployment serves it, from its bytes. api/_directory.js STYLES reads
    the same, written beside each function (tools/package_api.sh)."""
    names = {}
    for stem in STYLESHEETS:
        digest = hashlib.sha256((WEB / f"{stem}.css").read_bytes()).hexdigest()[:10]
        names[stem] = f"/{stem}.{digest}.css"
    return names


def hashed_names(out: Path) -> int:
    """Each stylesheet copied under its hashed name in [out], and every page
    there (and the service worker, which keeps what the offline page is
    drawn with) naming it so: how many files were changed. The plain names
    stay, for a page kept from before."""
    names = style_names()
    for stem, served in names.items():
        shutil.copyfile(out / f"{stem}.css", out / served.lstrip("/"))
    changed = 0
    for page in sorted([*out.rglob("*.html"), out / "sw.js"]):
        if not page.is_file():
            continue
        text = page.read_text(encoding="utf-8")
        made = text
        for stem, served in names.items():
            made = made.replace(f'href="/{stem}.css"', f'href="{served}"')
            if page.name == "sw.js":
                made = made.replace(f'"/{stem}.css"', f'"{served}"')
        if made != text:
            page.write_text(made, encoding="utf-8")
            changed += 1
    return changed


# A module's static imports (import ... from "/x.js", export ... from
# "./x.js"); import() is left out: it loads on use.
IMPORTS = re.compile(r"""(?:^|[;\n}])\s*(?:import|export)\s+(?:[^'"()]*?\s+from\s+)?["'](\.?/[\w./-]+\.js)["']""")


def module_graph() -> dict[str, list[str]]:
    """{"/model-page.js": ["/account.js", "/card.js", ...], ...}: each
    script of web/ by its address, and every module it imports statically,
    all the way down (pagecache, 2026-12-05): what a first visit's scripts
    load (tests/test_pagecache.py holds the sign-in's dialogs out of it).
    Named as modulepreload on every page, the chain cost each page 150-215 ms
    of LCP on a phone's slow 4G and won none back (an A/B on one preview,
    2026-12-06: the preloads took the bandwidth the stylesheet and the main
    picture wanted), so no page names it."""
    direct: dict[str, list[str]] = {}
    for script in sorted(WEB.rglob("*.js")):
        rel = script.relative_to(WEB)
        if any(part.startswith(("_", ".")) for part in rel.parts):
            continue
        at = "/" + rel.as_posix()
        base = at.rsplit("/", 1)[0]
        found = []
        for name in IMPORTS.findall(script.read_text(encoding="utf-8", errors="ignore")):
            target = f"{base}/{name[2:]}" if name.startswith("./") else name
            if (WEB / target.lstrip("/")).is_file() and target not in found:
                found.append(target)
        direct[at] = found
    graph = {}
    for at in direct:
        seen: list[str] = []
        todo = list(direct[at])
        while todo:
            one = todo.pop(0)
            if one in seen or one == at:
                continue
            seen.append(one)
            todo.extend(direct.get(one, []))
        graph[at] = seen
    return graph


# Search Console's and Bing Webmaster Tools' proof that the site is the
# owner's (searchreach, 2026-12-28): the home page's head carries each
# engine's tag when its value is set, with exactly that value, and neither
# when it is not (never an empty tag). tools/deploy.sh sets the two from
# Vercel's production variables by those names
# (tools/release/site_verification.py); the Launch board's "Search engines"
# item reads them by name. A value is a token of letters, digits, - and _
# (Google's 43, Bing's 32); the whole tag pasted is read for its content,
# and anything else is said and left out, never put in the page.
VERIFICATION = (("GOOGLE_SITE_VERIFICATION", "google-site-verification"), ("BING_SITE_VERIFICATION", "msvalidate.01"))
TOKEN = re.compile(r"[A-Za-z0-9_-]{8,128}")


def verification_token(raw: str | None) -> str | None:
    """The token in [raw] (a value as set, or the whole tag pasted), or None when it holds none."""
    text = (raw or "").strip()
    pasted = re.search(r'content\s*=\s*["\']([^"\']*)["\']', text)
    if pasted:
        text = pasted.group(1).strip()
    return text if TOKEN.fullmatch(text) else None


def with_verification(page: str, env) -> str:
    """The home page [page] with the engines' tags its environment [env] sets, and no other."""
    page = re.sub(r'[ \t]*<meta name="(?:google-site-verification|msvalidate\.01)" content="[^"]*">\n?', "", page)
    tags = []
    for name, meta in VERIFICATION:
        raw = env.get(name)
        token = verification_token(raw)
        if token:
            tags.append(f'<meta name="{meta}" content="{token}">\n')
        elif raw and raw.strip():
            print(f"site: {name} is not a verification token (letters, digits, - and _); the home page carries no tag for it",
                  file=sys.stderr)
    if not tags:
        return page
    at = page.index("</head>")
    return page[:at] + "".join(tags) + page[at:]


def build(out: Path) -> int:
    out.mkdir(parents=True, exist_ok=True)
    (out / "changelog.json").write_text(whats_new(), encoding="utf-8")
    # Every page's words for the desktop app, for what web/releases.json
    # offers (tools/offered.py): one list moves them all.
    now = offered.state()
    count = 1
    for item in sorted(WEB.rglob("*")):
        rel = item.relative_to(WEB)
        if any(part.startswith(("_", ".")) for part in rel.parts) or not item.is_file():
            continue
        if rel.as_posix() == "img/manifest.json":
            continue
        target = out / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        # A page's "© 2026 Brickworks" says this build's years, however
        # long ago its page was written (tools/site_shell.py dated).
        # Every stylesheet, every page's <style> and every script without
        # its comments (tools/web/strip_comments.py, speed6): half of what
        # a first visit to the home fetched was this code's comments.
        if rel.name == "changelog.html":
            page = changelog_page(rel.parent.as_posix() if rel.parent.parts else "en")
            target.write_text(strip_comments.strip_page_styles(site_shell.dated(page)), encoding="utf-8")
        elif item.suffix == ".html":
            page = item.read_bytes().decode("utf-8")
            if 'class="foot-years"' in page:
                page = site_shell.dated(page)
            # The words for the systems web/releases.json offers (tools/offered.py),
            # then the page's styles and scripts without their comments (speed6).
            if 'class="foot-years"' in page or "data-desktop=" in page:
                page = offered.html_for(page, now, rel.as_posix())
            # And the download page what it draws its first frame from (dlflash).
            page = offered.download_page(page)
            # The home page, the search engines' proof it is the owner's site.
            if rel.as_posix() == "index.html":
                page = with_verification(page, os.environ)
            target.write_bytes(strip_comments.strip_page_styles(page).encode("utf-8"))
        elif strip_comments.strippable(rel.as_posix()):
            target.write_bytes(strip_comments.strip_file(rel.as_posix(), item.read_bytes().decode("utf-8")).encode("utf-8"))
        else:
            shutil.copyfile(item, target)
        count += 1
    count += docs_site.build(out)
    hashed_names(out)
    return count + len(STYLESHEETS)


if __name__ == "__main__":
    if sys.argv[1:] == ["--whats-new"]:
        sys.stdout.write(whats_new())
        sys.exit(0)
    if sys.argv[1:] == ["--style-names"]:
        sys.stdout.write(json.dumps(style_names()) + "\n")
        sys.exit(0)
    if sys.argv[1:] == ["--module-graph"]:
        sys.stdout.write(json.dumps(module_graph()) + "\n")
        sys.exit(0)
    if len(sys.argv) == 2 and sys.argv[1].startswith("--changelog="):
        sys.stdout.write(changelog_page(sys.argv[1].split("=", 1)[1]))
        sys.exit(0)
    if len(sys.argv) != 2 or sys.argv[1].startswith("-"):
        print((__doc__ or "").strip())
        sys.exit(2)
    n = build(Path(sys.argv[1]))
    print(f"site: {n} file(s) in {sys.argv[1]}")
