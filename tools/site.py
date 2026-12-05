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
import re
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import docs_site  # noqa: E402  the documentation, /docs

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
            where = html.escape(say("In the app at {app} now; the desktop app is coming soon.")).replace(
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
MODULE_SCRIPT = re.compile(r'<script src="(/[\w./-]+\.js)"[^>]*type="module"|<script type="module"[^>]*src="(/[\w./-]+\.js)"')


def module_graph() -> dict[str, list[str]]:
    """{"/model-page.js": ["/account.js", "/card.js", ...], ...}: each
    script of web/ by its address, and every module it imports statically,
    all the way down (pagecache, 2026-12-05). A page names these as
    modulepreload, so its browser asks for the whole chain at once rather
    than one import's round trip after another: on a phone's slow 4G,
    follow.js -> account.js -> code-boxes.js was three in a row."""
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


def preload_links(text: str, graph: dict[str, list[str]]) -> str:
    """[text], a page, with a modulepreload for every module its module
    scripts import, all the way down, that it does not name itself: put
    before its </head>, so they are asked with the page's first requests."""
    entries = [a or b for a, b in MODULE_SCRIPT.findall(text)]
    wanted: list[str] = []
    for entry in entries:
        for one in graph.get(entry, []):
            if one not in entries and one not in wanted and f'href="{one}"' not in text:
                wanted.append(one)
    if not wanted or "</head>" not in text:
        return text
    links = "".join(f'<link rel="modulepreload" href="{one}">\n' for one in wanted)
    return text.replace("</head>", links + "</head>", 1)


def preloaded(out: Path) -> int:
    """Every page in [out] given its module chain's modulepreloads: how many
    were changed."""
    graph = module_graph()
    changed = 0
    for page in sorted(out.rglob("*.html")):
        text = page.read_text(encoding="utf-8")
        made = preload_links(text, graph)
        if made != text:
            page.write_text(made, encoding="utf-8")
            changed += 1
    return changed


def build(out: Path) -> int:
    out.mkdir(parents=True, exist_ok=True)
    (out / "changelog.json").write_text(whats_new(), encoding="utf-8")
    count = 1
    for item in sorted(WEB.rglob("*")):
        rel = item.relative_to(WEB)
        if any(part.startswith(("_", ".")) for part in rel.parts) or not item.is_file():
            continue
        if rel.as_posix() == "img/manifest.json":
            continue
        target = out / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        if rel.name == "changelog.html":
            target.write_text(changelog_page(rel.parent.as_posix() if rel.parent.parts else "en"), encoding="utf-8")
        else:
            shutil.copyfile(item, target)
        count += 1
    count += docs_site.build(out)
    hashed_names(out)
    preloaded(out)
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
