"""Search Console's and Bing's proof that brickworks.diy is the owner's (searchreach, 2026-12-28).

The home page's head carries <meta name="google-site-verification"> and <meta name="msvalidate.01"> exactly
when Vercel's production variables hold GOOGLE_SITE_VERIFICATION and BING_SITE_VERIFICATION, with exactly
those values, and neither (never an empty tag) when they do not. tools/site.py writes them from its
environment; tools/deploy.sh fills that from Vercel (tools/release/site_verification.py), by name, and a
Sensitive one, which Vercel never gives back, is said and left out.
"""

from __future__ import annotations

import importlib.util
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GOOGLE = "aBcD-eFgH_1234567890aBcDeFgHiJkLmNoPqRsTuVw"
BING = "0123456789ABCDEF0123456789ABCDEF"


def _load(name: str, path: Path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


site = _load("brickworks_site_test", ROOT / "tools/site.py")
reader = _load("site_verification_test", ROOT / "tools/release/site_verification.py")
HOME = (ROOT / "web/index.html").read_text(encoding="utf-8")


def head(page: str) -> str:
    return page[:page.index("</head>")]


def test_the_home_carries_neither_tag_without_the_names() -> None:
    assert site.with_verification(HOME, {}) == HOME
    for blank in ("", "   ", "\n"):
        got = site.with_verification(HOME, {"GOOGLE_SITE_VERIFICATION": blank, "BING_SITE_VERIFICATION": blank})
        assert got == HOME
    assert "google-site-verification" not in HOME and "msvalidate.01" not in HOME


def test_the_home_carries_each_tag_with_exactly_its_value() -> None:
    both = site.with_verification(HOME, {"GOOGLE_SITE_VERIFICATION": GOOGLE, "BING_SITE_VERIFICATION": BING})
    assert f'<meta name="google-site-verification" content="{GOOGLE}">' in head(both)
    assert f'<meta name="msvalidate.01" content="{BING}">' in head(both)
    assert both.count("google-site-verification") == 1 and both.count("msvalidate.01") == 1
    # Nothing else of the page moved.
    assert both.replace(f'<meta name="google-site-verification" content="{GOOGLE}">\n', "").replace(
        f'<meta name="msvalidate.01" content="{BING}">\n', "") == HOME
    google = site.with_verification(HOME, {"GOOGLE_SITE_VERIFICATION": GOOGLE})
    assert "google-site-verification" in google and "msvalidate.01" not in google
    # Again over a page that has them gives the same page, once each; a value gone takes its tag.
    assert site.with_verification(both, {"GOOGLE_SITE_VERIFICATION": GOOGLE, "BING_SITE_VERIFICATION": BING}) == both
    assert site.with_verification(both, {}) == HOME


def test_a_pasted_tag_is_read_for_its_value_and_nothing_else_reaches_the_page() -> None:
    pasted = f'<meta name="google-site-verification" content="{GOOGLE}" />'
    assert site.verification_token(pasted) == GOOGLE
    assert site.verification_token(f"  {BING}\n") == BING
    for bad in ('"><script>alert(1)</script>', "short", "x" * 200, 'content=""', "has space in it", None):
        assert site.verification_token(bad) is None, bad
        page = site.with_verification(HOME, {"GOOGLE_SITE_VERIFICATION": bad or ""})
        assert page == HOME, bad


def test_the_deploy_reads_the_values_from_vercels_production_variables_by_name() -> None:
    asked: list[str] = []

    def read_one(ident):
        asked.append(ident)
        return {"g1": {"value": GOOGLE, "decrypted": True}, "b1": {"value": BING, "decrypted": True}}.get(ident)

    envs = [
        {"id": "g1", "key": "GOOGLE_SITE_VERIFICATION", "type": "encrypted", "target": ["production", "preview"], "value": "opaque"},
        {"id": "b1", "key": "BING_SITE_VERIFICATION", "type": "plain", "target": ["production"], "value": BING},
        {"id": "s1", "key": "CRON_SECRET", "type": "sensitive", "target": ["production"], "value": ""},
    ]
    found, said = reader.production_values(envs, read_one)
    assert found == {"GOOGLE_SITE_VERIFICATION": GOOGLE, "BING_SITE_VERIFICATION": BING}
    # Only the encrypted one is asked back, and nothing but the two names.
    assert asked == ["g1"]
    # Preview only, or Sensitive: none, and said.
    found, said = reader.production_values([
        {"id": "g2", "key": "GOOGLE_SITE_VERIFICATION", "type": "encrypted", "target": ["preview"]},
        {"id": "b2", "key": "BING_SITE_VERIFICATION", "type": "sensitive", "target": ["production"]}], read_one)
    assert found == {}
    assert any("GOOGLE_SITE_VERIFICATION: not in Vercel's production variables" in line for line in said)
    assert any("BING_SITE_VERIFICATION: marked Sensitive" in line and "Sensitive off" in line for line in said)
    # A value that is not a token is said and left out.
    found, said = reader.production_values([{"id": "b3", "key": "BING_SITE_VERIFICATION", "type": "plain", "target": ["production"],
                                             "value": "<b>no</b>"}], read_one)
    assert found == {} and any("not a verification token" in line for line in said)


def test_the_deploy_asks_vercel_before_it_builds_the_site_and_never_for_a_units_preview() -> None:
    deploy = (ROOT / "tools/deploy.sh").read_text()
    asked = deploy.index("python3 tools/release/site_verification.py")
    built = deploy.index("python3 tools/site.py .vercel/output/static")
    assert asked < built
    block = deploy[deploy.rindex("unset GOOGLE_SITE_VERIFICATION BING_SITE_VERIFICATION", 0, asked):built]
    assert 'if [ "$unit" = 0 ]; then' in block
