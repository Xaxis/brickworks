"""A Build together link's own page, /together/<secret> (invitepage,
2026-12-09; web/together.html, web/together-invite.js, api/together.js
op=invite): how the deployment routes it, and what a link reads as.

The page's behaviour is tools/web/invite_flow.mjs's (signed out at 390 and
1280, Join into the studio's way in, removed, under 13, made up, ended; on a
deployment its headers too) and together_probe.mjs's (op=invite's answers).
Here, what can be read off the files: the routes reach the page at its bare
address with headers that keep the secret in its address to itself, and
the studio reads the link in both its shapes."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEPLOY = (ROOT / "tools/deploy.sh").read_text(encoding="utf-8")


def test_a_route_to_a_page_names_its_bare_address():
    """deploy.sh serves every page of web/ but index, 404 and authorize at
    its bare name only (its overrides), so a route that rewrites to
    "/live.html" found nothing and answered the site's 404: every watch
    page did so on every deployment until invitepage, 12-09."""
    dests = re.findall(r'"dest": "(/[^"?]*\.html)"', DEPLOY)
    assert dests, "no route rewrites to a file: is this still deploy.sh's route list?"
    wrong = [dest for dest in dests if not re.search(r"/(authorize|404|index)\.html$", dest)]
    assert not wrong, f"routes to a page's .html, which is served only at its bare name: {wrong}"


def test_the_link_page_is_reached_in_each_language():
    for src, dest in [(r'"/together/[A-Za-z0-9_-]{32}/?"', '"/together"'),
                      (r'"/($langs)/together/[A-Za-z0-9_-]{32}/?"', '"/\\$1/together"'),
                      (r'"/live/[A-Za-z0-9]{12}/?"', '"/live"'),
                      (r'"/($langs)/live/[A-Za-z0-9]{12}/?"', '"/\\$1/live"')]:
        assert f'"src": {src}, "dest": {dest}' in DEPLOY, f"no route from {src} to {dest}"


def test_the_link_page_is_never_kept_listed_or_sent_on():
    """The session's secret is in the page's address."""
    found = re.search(r'^invite_headers="(.*?)"$', DEPLOY, re.M | re.S)
    assert found, "deploy.sh names no invite_headers"
    said = found.group(1)
    for header in ['\\"Cache-Control\\": \\"no-store\\"', '\\"X-Robots-Tag\\": \\"noindex, nofollow\\"',
                   '\\"Referrer-Policy\\": \\"no-referrer\\"', '\\"Content-Security-Policy\\": \\"$site_csp\\"']:
        assert header in said, f"the link's page is answered without {header}"
    assert DEPLOY.count('"headers": $invite_headers') == 2, "both the page's routes carry its headers"
    page = (ROOT / "web/together.html").read_text(encoding="utf-8")
    assert '<meta name="robots" content="noindex, nofollow">' in page
    assert '<meta name="referrer" content="no-referrer">' in page
    assert "/together/**" in re.search(r'data-exclude="([^"]*)"', page).group(1), \
        "the analytics script would be sent the page's address"


def test_the_studio_reads_both_shapes_of_a_link():
    link = (ROOT / "src/net/together_link.gd").read_text(encoding="utf-8")
    assert '"together="' in link and '"/together/"' in link
    api = (ROOT / "api/together.js").read_text(encoding="utf-8")
    assert "`${originOf(request)}/together/${token}`" in api, "Start a session gives the page's link"
