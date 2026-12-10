"""Every page of the site has the one header and footer (web/_shell.html).

The copies in each page drifted apart (eight footers and a seven-link nav,
2026-10-20); tools/site_shell.py writes them, and this fails when a page
was edited by hand instead.
"""

from __future__ import annotations

import datetime
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def test_every_page_has_the_one_header_and_footer() -> None:
    said = subprocess.run([sys.executable, str(ROOT / "tools/site_shell.py"), "--check"],
                          capture_output=True, text=True)
    assert said.returncode == 0, said.stdout + said.stderr


def test_the_footer_says_brickworks_years_from_the_build_date() -> None:
    # The owner, 2026-12-10: "why dont we have a copyright for brickworks or
    # something very subtle down there at the bottom" (sitefoot). Its years
    # are the build's, never typed: the site began in 2026 (web/index.html's
    # first commit, 2026-09-19), so a range only from 2027.
    sys.path.insert(0, str(ROOT / "tools"))
    import site_shell

    assert site_shell.years(datetime.date(2026, 12, 10)) == "2026"
    assert site_shell.years(datetime.date(2027, 1, 1)) == "2026–2027"
    shell = (ROOT / "web/_shell.html").read_text(encoding="utf-8")
    assert '<span class="foot-years"></span>' in shell, "the shell types a year"
    footer = site_shell.shell()[2]
    bar = re.search(r'<div class="foot-bar">.*?<p class="foot-copy" translate="no">(.*?)</p>', footer, re.S)
    assert bar and bar.group(1) == f'©&nbsp;<span class="foot-years">{site_shell.years()}</span> Brickworks', bar
    # Every page says it, dated as it is served (tools/site.py), and a page
    # written last year still passes --check.
    page = (ROOT / "web/faq.html").read_text(encoding="utf-8")
    assert site_shell.YEARS.search(page), "web/faq.html has no years"
    old = site_shell.dated(page, "2025")
    assert site_shell.dated(old, "2031") == site_shell.dated(page, "2031") != old
    assert site_shell.dated(old).count(site_shell.years()) >= 1


def test_the_site_is_served_in_the_build_years(tmp_path, monkeypatch) -> None:
    # tools/site.py, as deploy.sh runs it, writes every page it serves in
    # the build's years, a language's copy and the changelog too, whatever
    # year the page was written in; a page with no footer goes as it is.
    sys.path.insert(0, str(ROOT / "tools"))
    import importlib.util
    import site_shell

    spec = importlib.util.spec_from_file_location("site_tool", ROOT / "tools" / "site.py")
    site = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(site)
    web = tmp_path / "web"
    (web / "de").mkdir(parents=True)
    foot = '<footer class="site-foot"><p class="foot-copy" translate="no">©&nbsp;<span class="foot-years">2026</span> Brickworks</p></footer>'
    (web / "faq.html").write_text(f"<p>FAQ</p>\r\n{foot}", encoding="utf-8")
    (web / "de" / "faq.html").write_text(f"<p>Fragen</p>{foot}", encoding="utf-8")
    (web / "app.html").write_text("<p>no footer</p>\r\n", encoding="utf-8")
    (web / "changelog.html").write_text(f"{site.MARK}{foot}", encoding="utf-8")
    monkeypatch.setattr(site, "WEB", web)
    monkeypatch.setattr(site, "whats_new", lambda: "{}")
    monkeypatch.setattr(site, "changelog_page", lambda code="en": (web / "changelog.html").read_text(encoding="utf-8"))
    monkeypatch.setattr(site.docs_site, "build", lambda out: 0)
    monkeypatch.setattr(site, "hashed_names", lambda out: 0)
    monkeypatch.setattr(site_shell, "years", lambda today=None: "2026–2031")
    out = tmp_path / "out"
    site.build(out)
    for name in ("faq.html", "de/faq.html", "changelog.html"):
        assert '<span class="foot-years">2026–2031</span>' in (out / name).read_text(encoding="utf-8"), name
    assert (out / "faq.html").read_bytes().startswith(b"<p>FAQ</p>\r\n"), "the page's own bytes changed"
    assert (out / "app.html").read_bytes() == (web / "app.html").read_bytes()


def test_the_header_has_four_links_and_two_buttons_at_most() -> None:
    # The owner capped the bar at four links (2026-10-20: "the main nav has
    # too many links"); asked for pricing in the site (2026-10-29), it is
    # Gallery, Docs and Plans (Pricing until 2026-11-03), then Open the app
    # and your account, and Download went to the footer and Menu (site356).
    # The Library left it when it became the gallery's Sets tab (browse,
    # 2026-11-02: "one is just a tab in another").
    shell = (ROOT / "web/_shell.html").read_text(encoding="utf-8")
    nav = re.search(r'<nav class="nav" aria-label="Main">(.*?)</nav>', shell, re.S)
    assert nav is not None
    links = re.findall(r"<a [^>]*>", nav.group(1))
    buttons = [one for one in links if 'class="cta' in one or "data-account" in one]
    assert len(links) - len(buttons) <= 4 and len(buttons) <= 2, links
    assert not [one for one in links if 'href="/library"' in one], links


def test_the_account_is_last_after_open_the_app() -> None:
    # The owner, 2026-10-23: "the user account circle obviously is the item
    # that goes to the far right with the 'Open the app' button to the left
    # of it". web/follow.js puts the avatar where Sign in is.
    shell = (ROOT / "web/_shell.html").read_text(encoding="utf-8")
    nav = re.search(r'<nav class="nav" aria-label="Main">(.*?)</nav>', shell, re.S)
    assert nav is not None
    links = re.findall(r"<a [^>]*>[^<]*</a>", nav.group(1))
    assert len(links) >= 2 and 'class="cta"' in links[-2] and "data-account" in links[-1], links


def test_each_page_marks_only_itself() -> None:
    for name, own in {"gallery.html": "/gallery", "download.html": "/download", "profile.html": "/profile",
                      "plans.html": "/plans",
                      # The gallery's tabs at their own addresses (tools/browse_pages.py).
                      "library.html": "/gallery", "builds.html": "/gallery", "gallery-lists.html": "/gallery"}.items():
        header = re.search(r'<header class="site-head">.*?</header>',
                           (ROOT / "web" / name).read_text(encoding="utf-8"), re.S).group(0)
        current = re.findall(r'<a [^>]*href="([^"]+)"[^>]*aria-current="page"', header)
        # The account's Sign in is /profile?sign-in: the page asked to sign in.
        assert current and {one.removesuffix("?sign-in") for one in current} == {own}, (name, current)
