"""A page's link card picture is the size its head says (searchreach round 2, 2026-12-28).

A model's picture is what its app sent: 1200 x 630, or 800 x 420 when the 1200 x 630 PNG was over what a publish
takes (src/ui/share_panel.gd _png_under). Every head that named /m/X.png said 1200 x 630, so /m/S2rNeEU8c4 and
its maker's /u/benny told link previews a size their picture was not (seo_audit, on pre261 and the tip alike).
Now each names the model's link card picture, /m/X.png?w=1200 (api/_directory.js linkPicture), which op=image
answers at 1200 x 630 whatever was sent: the PNG as it is when its own header says that size, else drawn to it
once an address (api/_cutout.js linkCardPng), which the CDN keeps. No page reads a picture to learn its size.

And a model whose maker wrote only a few words ("Musik express") is described by them and then by what every
model's description says: its parts, its maker, what its page offers.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
needs_node = pytest.mark.skipif(shutil.which("node") is None, reason="node is not installed")


def node(script: str) -> dict:
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True, timeout=180)
    assert done.returncode == 0, done.stderr[-3000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


def metas(html: str) -> dict:
    return {m.group(1): m.group(2) for m in re.finditer(r'<meta (?:property|name)="([^"]+)" content="([^"]*)">', html)}


@needs_node
def test_every_head_names_a_picture_of_the_size_it_says() -> None:
    said = node("""
const s = await import('./tools/web/design_stand_in.mjs');
const size = (bytes) => bytes && bytes.length >= 24 ? [bytes.readUInt32BE(16), bytes.readUInt32BE(20)] : null;
const out = {};
for (const at of ['/m/DesignAbc1', '/de/m/DesignAbc1', '/m/DesignAbc1/steps', `/u/${s.HANDLE}`, `/c/${s.LIST_ID}`]) {
  out[at] = (await s.serverPage('api', at)).html;
}
// Its stored picture as an app sends one over the cap: 800 x 420 (the stand-in's own is a 1 x 1 pixel).
const { pngOf } = await import('./api/_png.js');
const sent = pngOf({ width: 800, height: 420, data: new Uint8Array(800 * 420 * 4).fill(180) });
const stood = globalThis.fetch;
globalThis.fetch = async (input, init) => (/\\/storage\\/v1\\/object\\/[a-z-]+\\/DesignAbc1\\.png$/.test(String(input.url || input))
  ? new Response(sent, { status: 200, headers: { 'content-type': 'image/png' } }) : stood(input, init));
const card = await s.serverPage('api', '/m/DesignAbc1.png?w=1200');
const plain = await s.serverPage('api', '/m/DesignAbc1.png');
const other = await s.serverPage('api', '/m/DesignAbc1.png?w=600');
console.log(JSON.stringify({ heads: out, card: [card.status, card.headers['Content-Type'] || card.headers['content-type'], size(card.bytes)],
  plain: [plain.status, size(plain.bytes)], other: other.status }));
""")
    for at, html in said["heads"].items():
        tags = metas(html)
        image = tags.get("og:image", "")
        sized = (tags.get("og:image:width"), tags.get("og:image:height"))
        # A head that says 1200 x 630 names a picture that is: a model's link card picture or the site's own.
        if sized != (None, None):
            assert sized == ("1200", "630"), at
            assert re.search(r"/m/[A-Za-z0-9]{10}\.png\?w=1200$|/share\.png$", image), (at, image)
        # A model's picture is never named bare with a size said of it.
        assert not (re.search(r"/m/[A-Za-z0-9]{10}\.png$", image) and sized != (None, None)), (at, image)
        assert tags.get("twitter:image") == image, at
    for at in ("/m/DesignAbc1", "/de/m/DesignAbc1", "/m/DesignAbc1/steps"):
        assert metas(said["heads"][at])["og:image"].endswith("/m/DesignAbc1.png?w=1200"), at
    # The address answers at the size said: the app's 800 x 420, drawn to 1200 x 630.
    assert said["card"] == [200, "image/png", [1200, 630]]
    # The picture itself is as its app sent it, and no other width is drawn.
    assert said["plain"] == [200, [800, 420]]
    assert said["other"] == 400


@needs_node
def test_the_link_card_picture_is_the_png_itself_at_its_size_and_drawn_to_it_else() -> None:
    said = node("""
const { linkCardPng, pngSize, fitted } = await import('./api/_cutout.js');
const { pngOf } = await import('./api/_png.js');
const { decodePicture } = await import('./api/_photo.js');
// A picture as an app draws one: a blue ground, a red brick in its middle.
const draw = (w, h) => {
  const data = new Uint8Array(w * h * 4);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const brick = Math.abs(x - w / 2) < w * 0.2 && Math.abs(y - h / 2) < h * 0.2;
    data.set(brick ? [200, 30, 30, 255] : [40, 90, 200, 255], (y * w + x) * 4);
  }
  return pngOf({ width: w, height: h, data });
};
const full = draw(1200, 630);
const small = draw(800, 420);
const same = await linkCardPng(full, 1200, 630);
const made = await linkCardPng(small, 1200, 630);
const read = await decodePicture(made, 'image/png');
const at = (x, y) => [...read.data.slice((y * read.width + x) * 4, (y * read.width + x) * 4 + 3)];
// A square picture keeps its shape, on white either side.
const square = await decodePicture(await linkCardPng(draw(300, 300), 1200, 630), 'image/png');
const sq = (x, y) => [...square.data.slice((y * square.width + x) * 4, (y * square.width + x) * 4 + 3)];
let refused = '';
try { await linkCardPng(Buffer.from('not a picture at all, nothing like one'), 1200, 630); } catch (trouble) { refused = String(trouble.message || trouble); }
console.log(JSON.stringify({ same: same === full, sizes: [pngSize(full), pngSize(small), pngSize(made), pngSize(Buffer.from('x'))],
  corner: at(5, 5), middle: at(600, 315), edge: at(1195, 625), square: [square.width, square.height, sq(10, 300), sq(600, 315)],
  refused: Boolean(refused) }));
""")
    # At its size: the very bytes, nothing decoded.
    assert said["same"] is True
    assert said["sizes"] == [{"width": 1200, "height": 630}, {"width": 800, "height": 420}, {"width": 1200, "height": 630}, None]
    # The app's 800 x 420 fills it, as it was: blue ground, red brick.
    assert said["corner"] == [40, 90, 200] and said["edge"] == [40, 90, 200] and said["middle"] == [200, 30, 30]
    assert said["square"][:2] == [1200, 630] and said["square"][2] == [255, 255, 255] and said["square"][3] == [200, 30, 30]
    assert said["refused"] is True


@needs_node
def test_a_few_words_of_its_maker_are_followed_by_what_the_page_holds() -> None:
    said = node("""
const s = await import('./tools/web/design_stand_in.mjs');
const out = {};
for (const at of ['/m/DesignGea1', '/m/DesignAbc1', '/de/m/DesignGea1']) out[at] = (await s.serverPage('api', at)).html;
console.log(JSON.stringify(out));
""")
    gearbox = metas(said["/m/DesignGea1"])["description"]
    # Its maker's words first, then what every model's says.
    assert gearbox.startswith("A compact two-speed gearbox you shift by hand, with a clutch gear between. "), gearbox
    assert re.search(r"\d+ parts?, by [^.]+\. Turn it in 3D", gearbox), gearbox
    assert 100 <= len(gearbox) <= 160, len(gearbox)
    assert metas(said["/m/DesignGea1"])["og:description"] == gearbox
    # In German, the same facts in German after the maker's own words.
    german = metas(said["/de/m/DesignGea1"])["description"]
    assert german.startswith("A compact two-speed gearbox") and "Dreh es in 3D" in german, german
    # A maker who said enough is said as they wrote it.
    tower = metas(said["/m/DesignAbc1"])["description"]
    assert tower.startswith("A three-storey watchtower on a riverbank") and "Turn it in 3D" not in tower, tower
