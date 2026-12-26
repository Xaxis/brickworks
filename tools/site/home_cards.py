#!/usr/bin/env python3
"""The home's five picture cards (web/index.html .home-cards): what else
Brickworks does, each cut from a docs picture of it.

    tools/site/home_cards.py           cut them into web/img/home/ and say each in web/img/manifest.json
    tools/site/home_cards.py --check   say whether each is the cut of its docs picture as it is now

The owner, 2026-12-19 (#424): "Brickworks is more than a gallery, and the
homepage should show that ... less text, more show". So under the hero's
loop, a picture and a few words each: renders like a photo, instructions
like the box's, every real set in 3D, what you can build from what you
have, and building together live. Each picture is a docs picture of the
app (docs-site/img, made by tools/docs_shots.py, retaken with the app's
look), cut to the card's 16:10 at CARDS' box, so a retake that changes one
changes the card with it (tools/site_shots.sh runs this after the docs'
pictures). Where the docs have a light take, the card has one: the page
shows it on a light page. Our own pictures only: no set photo from another
site (memory, the site's own pictures).
"""

from __future__ import annotations

import io
import json
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
DOCS = ROOT / "docs-site" / "img"
WEB = ROOT / "web" / "img"
OUT = WEB / "home"
MANIFEST = WEB / "manifest.json"
# The card's two widths (16:10): a phone's swipe row and a laptop's row of five, at 1x and 2x.
WIDTHS = (240, 480)
QUALITY = 80

# slug: (the docs picture, its box (left, top, right, bottom) in its own pixels, 16:10, what it shows)
CARDS = {
    "render": ("render-hero", (128, 52, 688, 402), "a photo-real render of a small red car on white"),
    "booklet": ("../../web/img/booklet-1200", (0, 0, 1200, 750),
                "a page of a printed booklet: steps 5 to 8 of a red car, each with its parts in a box"),
    "sets": ("set-3d", (24, 0, 664, 400), "LEGO® set 10297 Boutique Hotel open whole in 3D on its set page"),
    # The gallery as What can I build? sorts it (/gallery?sort=owned), two models whole with what the person has of
    # them. It was the top of a phone's parts list (parts-missing-phone at 0,0,374,234): words and buttons, no model,
    # cut through a row (owner, 2026-12-25: "completely broken").
    "collection": ("gallery-owned", (10, 0, 610, 375),
                   "two gallery cards as What can I build? shows them: the corner shop, You have every part, "
                   "and the fire station"),
    "together": ("live-watch", (0, 95, 800, 595),
                 "a model built live, Building now over it, with the builders' chat beside it"),
}


def source(name: str, light: bool) -> Path | None:
    path = DOCS / f"{name}{'-light' if light else ''}.webp"
    return path.resolve() if path.exists() else None


def cuts() -> dict[Path, bytes]:
    """Every card file as it should be: its path and its bytes."""
    made = {}
    for slug, (name, box, _) in CARDS.items():
        for light in (False, True):
            path = source(name, light)
            if path is None:
                continue
            whole = Image.open(path).convert("RGB")
            cut = whole.crop(box)
            for width in WIDTHS:
                shown = cut.resize((width, width * 10 // 16), Image.LANCZOS)
                buf = io.BytesIO()
                shown.save(buf, "WEBP", quality=QUALITY, method=6)
                made[OUT / f"{slug}{'-light' if light else ''}-{width}.webp"] = buf.getvalue()
    return made


def entries() -> list[dict]:
    """The manifest's word for each card."""
    out = []
    for slug, (name, box, subject) in CARDS.items():
        files = {str(w): f"home/{slug}-{w}.webp" for w in WIDTHS}
        if source(name, True):
            files.update({f"{w}-light": f"home/{slug}-light-{w}.webp" for w in WIDTHS})
        out.append({"slug": f"home-{slug}", "files": files, "width": WIDTHS[-1], "height": WIDTHS[-1] * 10 // 16,
                    "source": f"tools/site/home_cards.py: docs-site/img/{name}.webp (and its light take where it has one), "
                              f"cut at {list(box)} to 16:10", "subject": subject, "alt": "",
                    "caption": "the home's picture cards"})
    return out


def main(argv: list[str]) -> int:
    made = cuts()
    if "--check" in argv:
        stale = [p for p, data in made.items() if not p.exists() or p.read_bytes() != data]
        listed = json.loads(MANIFEST.read_text(encoding="utf-8"))
        missing = [e["slug"] for e in entries() if e not in listed]
        for p in stale:
            print(f"home_cards: {p.relative_to(ROOT)} is not its docs picture's cut: run tools/site/home_cards.py")
        for slug in missing:
            print(f"home_cards: web/img/manifest.json does not say {slug} as it is")
        print("home_cards: " + ("ok" if not stale and not missing else f"{len(stale) + len(missing)} wrong"))
        return 1 if stale or missing else 0
    OUT.mkdir(parents=True, exist_ok=True)
    for path, data in made.items():
        path.write_bytes(data)
        print(f"home_cards: {path.relative_to(ROOT)} {len(data) // 1024} KB")
    listed = [e for e in json.loads(MANIFEST.read_text(encoding="utf-8")) if not str(e.get("slug", "")).startswith("home-")]
    MANIFEST.write_text(json.dumps(listed + entries(), indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
