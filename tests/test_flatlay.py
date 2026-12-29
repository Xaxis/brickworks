"""The pictures the server draws of parts and models (api/_flatlay.js): a colour you can see through.

LDraw's transparent colours (lava, windows, water, glass) are drawn at their alpha, as the studio draws them:
what stands behind shows through, in the glass's colour, the glass lit from behind too, and over nothing (a
picture with no ground) only as much of the pixel is drawn as the glass covers. A picture with no such colour is drawn byte for byte as before (uifit1229): its
RGBA's sha256 is pinned here from the tree before the change. Drawn from the catalogue's own geometry, so
these run where assets/generated is (every release tree and the merge's).
"""
import json
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
ready = pytest.mark.skipif(shutil.which("node") is None or not (ROOT / "assets/generated/parts").is_dir(),
                           reason="needs node and the catalogue's geometry (assets/generated)")

# Two 2x4 bricks: the one at the back in [BACK]'s colour, a second a hundred LDU nearer the camera along its
# line of sight (the parts bin's corner, EYE in api/_flatlay.js, LDraw's y and z turned over) in [FRONT]'s.
SCENE = """
  import { readFileSync } from "node:fs";
  import { drawFlatLay, drawModel } from "./api/_flatlay.js";
  import { paletteOf, partsTable, placedOf } from "./api/_parts.js";
  import { createHash } from "node:crypto";
  const table = partsTable();
  const palette = paletteOf(table);
  const bytesOf = (mesh) => { const b = readFileSync(`assets/generated/parts/${mesh}.lbm`);
    return b.buffer.slice(b.byteOffset, b.byteOffset + b.length); };
  const placed = (text) => placedOf(text, table).map((one) => ({ ...one, bytes: bytesOf(one.mesh) }));
  const scene = (back, front) => `0 FILE scene.ldr\\n1 ${back} 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\\n`
    + (front === null ? "" : `1 ${front} 72 -52 -86 1 0 0 0 1 0 0 0 1 3001.dat\\n`);
  const FRONT_BOX = { x0: 32, x1: 112, y0: -56, y1: -28, z0: -106, z1: -66 };
  const sha = (picture) => createHash("sha256").update(picture.data).digest("hex");
  // The mean RGBA of a 5 x 5 patch at the middle of where the front brick falls.
  const middle = (picture) => {
    const x = Math.round((picture.marked.x0 + picture.marked.x1) / 2);
    const y = Math.round((picture.marked.y0 + picture.marked.y1) / 2);
    const sum = [0, 0, 0, 0];
    for (let dy = -2; dy <= 2; dy += 1) for (let dx = -2; dx <= 2; dx += 1) {
      const at = ((y + dy) * picture.width + (x + dx)) * 4;
      for (let c = 0; c < 4; c += 1) sum[c] += picture.data[at + c];
    }
    return sum.map((v) => Math.round(v / 25));
  };
  const look = (back, front, options = {}) => drawModel(placed(scene(back, front)), palette,
    { width: 320, height: 240, mark: FRONT_BOX, ...options });
"""


def node(script: str) -> dict:
    run = subprocess.run(["node", "--input-type=module", "-e", SCENE + script], cwd=ROOT, capture_output=True,
                         text=True, timeout=120)
    assert run.returncode == 0, run.stderr
    return json.loads(run.stdout.strip().splitlines()[-1])


@ready
def test_a_transparent_part_shows_what_stands_behind_it() -> None:
    out = node("""
      console.log(JSON.stringify({
        // Trans Clear (47) in front of red (4), then of blue (1).
        red: middle(look(4, 47)), blue: middle(look(1, 47)),
        // Opaque white (15) in front: what is behind never shows.
        solidRed: middle(look(4, 15)), solidBlue: middle(look(1, 15)),
        hex: placed(scene(4, 47))[1].hex, ownHex: placed(scene(4, 15))[1].hex }));
    """)
    # The colour of the part itself says how much of it you see through: LDraw's alpha, as the studio has it.
    assert out["hex"] == "fcfcfc80" and out["ownHex"] == "f4f4f4", out
    # Behind the glass the red and the blue each show, a part's colour through it.
    red, blue = out["red"], out["blue"]
    assert red[0] - red[2] > 40 and blue[2] - blue[0] > 40, out
    # Behind an opaque part nothing does.
    assert out["solidRed"] == out["solidBlue"], out


@ready
def test_a_coloured_glass_keeps_its_colour_over_what_is_behind_it() -> None:
    out = node("""
      const chroma = (p) => Math.max(...p.slice(0, 3)) - Math.min(...p.slice(0, 3));
      console.log(JSON.stringify({
        // Trans Orange (57), the volcano's lava, in front of Dark Bluish Grey (72), then of white (15);
        // Trans Dark Blue (33), set 1172-1's dome, in front of white.
        lava: chroma(middle(look(72, 57))), lavaOverWhite: chroma(middle(look(15, 57))),
        dome: chroma(middle(look(15, 33))) }));
    """)
    # As strong a colour as the studio draws the volcano's lava in (chroma 147 there, uifit1229's look): laid on
    # at its alpha alone, with only the light in front, it came out 100, brown over the grey; and over white the
    # dome came out grey (76), the ground coming through it untinted.
    assert out["lava"] >= 130 and out["lavaOverWhite"] >= 130 and out["dome"] >= 120, out


@ready
def test_glass_over_nothing_is_drawn_as_much_as_it_covers() -> None:
    out = node("""
      // The village lays a neighbour over the house with no ground (clear): a glass brick alone.
      const glass = look(4, 47, { clear: true });
      const solid = look(4, 15, { clear: true });
      // Only the front brick, with nothing behind it: drawn where the back one is not.
      const alone = drawModel(placed("0 FILE one.ldr\\n1 47 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\\n"), palette,
        { width: 320, height: 240, clear: true, mark: { x0: -40, x1: 40, y0: -4, y1: 24, z0: -20, z1: 20 } });
      console.log(JSON.stringify({ alone: middle(alone), solid: middle(solid) }));
    """)
    alone = out["alone"]
    # Its alpha is the glass's, LDraw's 128 of 255, a little more on a face seen at a slant (the studio's grazing):
    # only its nearest face is laid on, as the studio's depth prepass does, never the brick's own inside over it.
    assert 128 <= alone[3] <= 170, out
    # Its colour is the glass's own, not darkened by the nothing behind it.
    assert min(alone[:3]) > 150, out
    assert out["solid"][3] == 255, out


@ready
def test_a_sets_flat_lay_draws_its_transparent_parts_so() -> None:
    out = node("""
      const mesh = table.parts["3001"][6];
      const one = (hex) => drawFlatLay([{ mesh: bytesOf(mesh), hex }], palette, { width: 200, height: 120 });
      const at = (p) => { const i = (60 * p.width + 100) * 4; return [...p.data.subarray(i, i + 4)]; };
      console.log(JSON.stringify({ glass: at(one("fcfcfc80")), solid: at(one("fcfcfc")) }));
    """)
    # The ground shows through the glass, so it is not drawn as the solid one.
    assert out["glass"] != out["solid"], out


@ready
def test_a_picture_with_no_transparent_colour_is_drawn_as_it_was() -> None:
    out = node("""
      const opaque = placed(scene(4, 1));
      const flat = drawFlatLay([{ mesh: bytesOf(table.parts["3001"][6]), hex: "c91a09" },
        { mesh: bytesOf(table.parts["3003"][6]), hex: "0055bf" }], palette, { width: 400, height: 210 });
      console.log(JSON.stringify({
        model: sha(drawModel(opaque, palette, { width: 320, height: 240 })),
        clear: sha(drawModel(opaque, palette, { width: 320, height: 240, clear: true })),
        flat: sha(flat) }));
    """)
    # sha256 of each picture's RGBA as drawn before see-through colours were (2d9d235b8).
    assert out == {
        "model": "9f834c19a73d4a5955a191345583f958f005a69a9c271c8721fdcb3ece7c8b36",
        "clear": "f5d72a750a0825def06459f4c3899be65b6ca6bec9f317f50a95d5adf5c15a66",
        "flat": "0c976edbf805663e901eb72257cfb11eb8bb377c9b48cc43d6923d0a1de77a20",
    }, out
