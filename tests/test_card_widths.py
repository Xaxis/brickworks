"""A card's picture at the width it is drawn (seo2, 2026-12-10): a model's
small picture is 480 px wide, and a grid of four at 1280 px draws it 290,
so the gallery carried 260 KB and a profile 185 KB of picture nobody saw.

- a card in a grid the page names (web/card.js FEED_SIZES, GRID_SIZES) offers
  its thumb at 240 and 320 px as well as whole, with sizes that begin "auto"
  for a lazy card and not for an eager one; a card drawn anywhere else, and
  a set's or a picture with no version, keeps the one picture;
- a profile's grid draws its cards so, its pinned row does not;
- /m/X.webp?v=V&w=W makes the copy from the thumb as this deployment serves
  it (never the bucket), W wide, kept a day and filed with its page; a width
  not in the list, or no v, is refused; a thumb it cannot read, or a host
  that is none of ours, sends the browser to the whole thumb.

Driven through the real handlers in the design stand-in's world, with no
network: the deployment's own answer for the thumb is made here."""

from __future__ import annotations

import json
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
needs_node = pytest.mark.skipif(shutil.which("node") is None, reason="node is not installed")


def node(script: str, env: dict | None = None) -> dict:
    import os

    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=180, check=True, env={**os.environ, **(env or {})})
    return json.loads(done.stdout.strip().splitlines()[-1])


@needs_node
def test_a_grid_card_offers_its_thumb_at_the_widths_it_is_drawn_and_nothing_else_does() -> None:
    got = node(
        "const c = await import('./web/card.js');"
        "const model = { id: 'DesignAbc1', name: 'Tower', thumb: '/m/DesignAbc1.webp?v=abc12', parts: 3 };"
        "const img = (html) => (html.match(/<img [^>]*>/) || [''])[0];"
        "console.log(JSON.stringify({"
        "  widths: c.THUMB_WIDTHS,"
        "  lazy: img(c.cardHtml(model, { sizes: c.FEED_SIZES })),"
        "  eager: img(c.cardHtml(model, { sizes: c.GRID_SIZES, eager: true })),"
        "  none: img(c.cardHtml(model, { eager: true })),"
        "  unversioned: img(c.cardHtml({ ...model, thumb: '/m/DesignAbc1.webp' }, { sizes: c.FEED_SIZES })),"
        "  set: img(c.cardHtml({ id: 'omr-1773-1', name: 'Set', parts: 9, library: { set: '1773-1' } }, { sizes: c.FEED_SIZES })),"
        "  feed: c.FEED_SIZES, grid: c.GRID_SIZES }));")
    assert got["widths"] == [240, 320]
    src = "/m/DesignAbc1.webp?v=abc12"
    srcset = f'srcset="{src}&amp;w=240 240w, {src}&amp;w=320 320w, {src} 480w"'
    assert f'src="{src}"' in got["lazy"] and srcset in got["lazy"]
    assert f'sizes="auto, {got["feed"]}"' in got["lazy"] and 'loading="lazy"' in got["lazy"]
    # Chrome reads an eager card's "auto" as the whole window: its sizes are the grid's alone.
    assert srcset in got["eager"] and f'sizes="{got["grid"]}"' in got["eager"] and 'loading="eager"' in got["eager"]
    for one in ("none", "unversioned", "set"):
        assert "srcset" not in got[one] and "sizes" not in got[one], one


@needs_node
def test_a_profile_grid_draws_its_cards_at_their_width_and_its_pinned_row_whole() -> None:
    got = node(
        "const s = await import('./tools/web/design_stand_in.mjs');"
        "const r = await s.serverPage('api', '/u/' + s.HANDLE);"
        "const grid = (r.html.split('id=\"models\"')[1] || '').split('</div>')[0];"
        "const pins = (r.html.split('id=\"pins\"')[0].split('aria-labelledby=\"pinned-h\"')[1] || '');"
        "const imgs = (html) => [...html.matchAll(/<img [^>]*>/g)].map((m) => m[0]).filter((t) => /\\/m\\/[A-Za-z0-9]{10}\\.webp\\?v=/.test(t));"
        "const card = await import('./web/card.js');"
        "console.log(JSON.stringify({ status: r.status, grid: imgs(grid), pinned: imgs(r.html.split('class=\"models scroller\"')[1]?.split('</div></section>')[0] || ''),"
        "  sizes: card.GRID_SIZES }));")
    assert got["status"] == 200
    assert got["grid"], "the profile's grid has cards with thumbs"
    for tag in got["grid"]:
        assert "srcset=" in tag and "&amp;w=240 240w" in tag and got["sizes"] in tag, tag
    for tag in got["pinned"]:
        assert "srcset" not in tag, tag


# The deployment's own answer for a thumb, made here: a 480 x 360 WebP from
# the cut-out's encoder (a PNG that size, made whole, which it never widens).
THUMB_SCRIPT = """
import zlib from 'node:zlib';
const { cutoutWebp } = await import('./api/_cutout.js');
const { decodePicture } = await import('./api/_photo.js');
function png(w, h) {
  const raw = Buffer.alloc((w * 4 + 1) * h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const o = y * (w * 4 + 1) + 1 + x * 4; raw[o] = x % 256; raw[o + 1] = y % 256; raw[o + 2] = 90; raw[o + 3] = 255; }
  const table = []; for (let n = 0; n < 256; n++) { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; table[n] = c >>> 0; }
  const crc = (buf) => { let r = 0xffffffff; for (const b of buf) r = table[(r ^ b) & 255] ^ (r >>> 8); return (r ^ 0xffffffff) >>> 0; };
  const chunk = (type, data) => { const l = Buffer.alloc(4); l.writeUInt32BE(data.length); const td = Buffer.concat([Buffer.from(type), data]);
    const c = Buffer.alloc(4); c.writeUInt32BE(crc(td)); return Buffer.concat([l, td, c]); };
  const head = Buffer.alloc(13); head.writeUInt32BE(w, 0); head.writeUInt32BE(h, 4); head[8] = 8; head[9] = 6;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', head), chunk('IDAT', zlib.deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
}
const thumb = await cutoutWebp(png(480, 360), 600);
const s = await import('./tools/web/design_stand_in.mjs');
await s.serverPage('api', '/m/' + s.MODEL_ID);
const asked = [];
const real = globalThis.fetch;
globalThis.fetch = async (input, init) => {
  const url = String(input.url || input);
  asked.push(url);
  if (url.startsWith(s.ORIGIN + '/m/')) return BROKEN ? new Response('no', { status: 503 })
    : new Response(thumb, { status: 200, headers: { 'content-type': 'image/webp' } });
  return real(input, init);
};
const out = {};
for (const [name, path] of Object.entries(ASKS)) {
  asked.length = 0;
  const r = await s.serverPage('api', path);
  // The stand-in's own thumb is a 1 x 1 stub, too small for the decoder's checks.
  const size = r.bytes ? await decodePicture(r.bytes, 'image/webp').then((d) => [d.width, d.height], () => 'stub') : null;
  out[name] = { status: r.status, headers: r.headers, size, asked: [...asked] };
}
console.log(JSON.stringify(out));
"""


def thumbs(asks: dict, broken: bool = False, origin: str = "http://127.0.0.1:15914") -> dict:
    script = THUMB_SCRIPT.replace("BROKEN", "true" if broken else "false").replace("ASKS", json.dumps(asks))
    return node(script, env={"STAND_IN_ORIGIN": origin})


@needs_node
def test_a_copy_is_made_from_the_sites_own_thumb_never_the_bucket_and_kept_a_day() -> None:
    got = thumbs({"w240": "/m/DesignAbc1.webp?v=abc12&w=240", "w320": "/m/DesignAbc1.webp?v=abc12&w=320",
                  "w300": "/m/DesignAbc1.webp?v=abc12&w=300", "nov": "/m/DesignAbc1.webp?w=240",
                  "whole": "/m/DesignAbc1.webp?v=abc12"})
    for name, size in (("w240", [240, 180]), ("w320", [320, 240])):
        one = got[name]
        assert one["status"] == 200 and one["headers"]["content-type"] == "image/webp", one
        assert one["size"] == size
        assert "s-maxage=86400" in one["headers"]["cache-control"]
        assert "m-DesignAbc1" in str(one["headers"].get("vercel-cache-tag", "")), one["headers"]
        # Read from the deployment's own address for the thumb, never from storage.
        assert "http://127.0.0.1:15914/m/DesignAbc1.webp?v=abc12" in one["asked"], one["asked"]
        assert not [url for url in one["asked"] if "/storage/v1/object/" in url], one["asked"]
    for name in ("w300", "nov"):
        assert got[name]["status"] == 400 and got[name]["headers"]["cache-control"] == "no-store", got[name]
        assert not [url for url in got[name]["asked"] if "/m/" in url or "/storage/" in url]
    # The whole thumb is as it was: from the bucket, kept briefly.
    whole = got["whole"]
    assert whole["status"] == 200 and whole["size"] == "stub" and "s-maxage=600" in whole["headers"]["cache-control"]
    assert [url for url in whole["asked"] if "/storage/v1/object/" in url], whole["asked"]


@needs_node
def test_a_copy_it_cannot_make_sends_the_browser_to_the_whole_thumb() -> None:
    broken = thumbs({"w240": "/m/DesignAbc1.webp?v=abc12&w=240"}, broken=True)["w240"]
    assert broken["status"] == 302 and broken["headers"]["location"] == "/m/DesignAbc1.webp?v=abc12"
    assert broken["headers"]["cache-control"] == "no-store"
    # A host that is none of ours reads nothing at all.
    elsewhere = thumbs({"w240": "/m/DesignAbc1.webp?v=abc12&w=240"}, origin="http://design.test")["w240"]
    assert elsewhere["status"] == 302 and not [url for url in elsewhere["asked"] if "/m/" in url], elsewhere["asked"]
