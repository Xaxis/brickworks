// A set's picture where LDraw has no 3D model of it and Rebrickable no
// picture of it (sets364; since setpics every other set has its own,
// api/_sets.js pictureOf): a flat lay of its most distinctive parts
// (tools/set_catalog.py picks them), each drawn here from the geometry the
// app draws it from, as a model page's Parts list draws a lot
// (web/part-pictures.js): orthographic from the parts bin's corner, lit by
// its key and its fill, colour 16 in the lot's colour, with an outline.
//
// Drawn in plain JavaScript, a triangle at a time into a depth buffer at
// twice the size and halved, then written as a JPEG (api/_jpeg.js): a
// function has no graphics card. Six parts of a few thousand triangles
// take a fraction of a second, once a set: the CDN keeps the picture a
// year (api/share.js set_picture), and the parts it is drawn from change
// only when the catalogue does.

import { encode } from "./_jpeg.js";
import { INHERIT, parseLbm } from "./_lbm.js";

export const WIDTH = 1200;
export const HEIGHT = 630;
const OVER = 2;
/// The ground, top to foot: the renders' own (site.css --render-top and
/// --render-foot), which a model page on a phone carries on above and below
/// a picture shorter than its frame (web/model-page.js fitPicture).
const GROUND_TOP = [237, 239, 244];
const GROUND_FOOT = [204, 211, 221];
const unit = (v) => {
  const n = Math.hypot(...v) || 1;
  return v.map((x) => x / n);
};
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
/// The parts bin's camera and lights (web/part-pictures.js, PartThumbnails._frame).
const EYE = unit([0.72, 0.52, 0.86]);
const RIGHT = unit(cross([-EYE[0], -EYE[1], -EYE[2]], [0, 1, 0]));
const UP = cross(RIGHT, [-EYE[0], -EYE[1], -EYE[2]]);
const towards = (x, y) => {
  const [a, b] = [x * Math.PI / 180, y * Math.PI / 180];
  return unit([Math.sin(b) * Math.cos(a), -Math.sin(a), Math.cos(b) * Math.cos(a)]);
};
const KEY = towards(-42, -38);
const FILL = towards(-14, 132);
/// Glass lit from behind too, as the studio's is (plastic_body.gdshaderinc,
/// glass_backlight: its colour by 0.4): laid on at its alpha with no more
/// than the light in front, trans orange over dark grey came out brown and
/// a glass dome over the ground grey (the lead's look, uifit1229).
const GLASS_BACKLIGHT = 0.4;
/// How far what is behind a glass comes through in the glass's colour, and
/// not as it is: 1 would be the whole colour (the studio's product glass
/// takes a surface's square root of it, plastic_product_glass.gdshader),
/// which a dark glass alone on the ground draws as solid; at 0.6 its facets
/// still read.
const GLASS_TINT = 0.6;

/// "rrggbb" as [r, g, b]; "rrggbbaa", a colour you can see through
/// (api/_parts.js paletteOf), as [r, g, b, a], drawn at its alpha (glaze).
const rgbOf = (hex) => {
  const text = String(hex || "").padEnd(6, "0");
  const rgb = [0, 2, 4].map((at) => Number.parseInt(text.slice(at, at + 2), 16) || 0);
  if (text.length < 8) return rgb;
  const alpha = Number.parseInt(text.slice(6, 8), 16);
  return Number.isFinite(alpha) && alpha < 255 ? [...rgb, alpha] : rgb;
};

/// Where each of [n] parts goes: a row of up to three, two rows past that.
export function cells(n, width = WIDTH, height = HEIGHT) {
  const across = n <= 3 ? Math.max(1, n) : n === 4 ? 2 : 3;
  const rows = Math.ceil(n / across);
  const margin = Math.round(height * 0.06);
  const w = (width - margin * 2) / across;
  const h = (height - margin * 2) / rows;
  const out = [];
  for (let k = 0; k < n; k += 1) {
    const row = Math.floor(k / across);
    const inRow = Math.min(across, n - row * across);
    const left = margin + (width - margin * 2 - inRow * w) / 2;
    out.push({ x: left + (k % across) * w, y: margin + row * h, w, h });
  }
  return out;
}

/// The buffers a picture is drawn into, [OVER] times its size, the ground
/// laid in: colour, depth and which part each sample is of.
function canvas(width, height) {
  const W = width * OVER;
  const H = height * OVER;
  const colour = new Float32Array(W * H * 3);
  const depth = new Float32Array(W * H).fill(-Infinity);
  const owner = new Int32Array(W * H).fill(-1);
  for (let y = 0; y < H; y += 1) {
    // By the picture's own row, so its first is the top's and its last the foot's.
    const ground = GROUND_TOP.map((v, c) => v + ((GROUND_FOOT[c] - v) * Math.floor(y / OVER)) / Math.max(1, height - 1));
    for (let x = 0; x < W; x += 1) colour.set(ground, (y * W + x) * 3);
  }
  // The triangles of parts you can see through, laid over the rest at the
  // end (glaze); none in most pictures, which then draw as they always have.
  return { W, H, width, height, colour, depth, owner, glass: [] };
}

/// One surface's triangles drawn into [into]: its points on the screen
/// ([sx], [sy]) and towards the camera ([sz]), its normals [nor] (turned
/// as the part is), its triangles [idx], in [base], as part [which]. A
/// colour you can see through ([base] with an alpha) is kept for glaze.
function paint(into, sx, sy, sz, nor, idx, base, which) {
  const { W, H, colour, depth, owner } = into;
  const seeThrough = base.length > 3;
  for (let t = 0; t + 2 < idx.length; t += 3) {
    const a = idx[t];
    const b = idx[t + 1];
    const c = idx[t + 2];
    // Lit by the face's own normal, turned to the camera when it faces away.
    let n = [0, 0, 0];
    for (const v of [a, b, c]) for (let k = 0; k < 3; k += 1) n[k] += nor[v * 3 + k];
    n = unit(n);
    if (n[0] * EYE[0] + n[1] * EYE[1] + n[2] * EYE[2] < 0) n = n.map((x) => -x);
    const lit = 0.42 + 0.5 * Math.max(0, n[0] * KEY[0] + n[1] * KEY[1] + n[2] * KEY[2])
      + 0.22 * Math.max(0, n[0] * FILL[0] + n[1] * FILL[1] + n[2] * FILL[2]);
    const shade = [Math.min(255, base[0] * lit), Math.min(255, base[1] * lit), Math.min(255, base[2] * lit)];
    const [ax, ay, bx, by, qx, qy] = [sx[a], sy[a], sx[b], sy[b], sx[c], sy[c]];
    const area = (bx - ax) * (qy - ay) - (by - ay) * (qx - ax);
    if (Math.abs(area) < 1e-9) continue;
    if (seeThrough) {
      // Edge-on it lets less through, as the studio's glass does
      // (plastic_body.gdshaderinc: its alpha and grazing), so its outline reads.
      // Its own light at most white, so glass over nothing ([clear]) never
      // comes out past it when its alpha is taken back out.
      const own = base[3] / 255;
      const grazing = 1 - Math.max(0, n[0] * EYE[0] + n[1] * EYE[1] + n[2] * EYE[2]);
      into.glass.push({ at: [ax, ay, sz[a], bx, by, sz[b], qx, qy, sz[c]], area,
        shade: [0, 1, 2].map((k) => Math.min(255, base[k] * (lit + GLASS_BACKLIGHT))),
        through: [0, 1, 2].map((k) => 1 - GLASS_TINT + (GLASS_TINT * base[k]) / 255),
        alpha: Math.min(1, own + grazing ** 3 * (1 - own) * 0.85), which, far: sz[a] + sz[b] + sz[c] });
      continue;
    }
    const minX = Math.max(0, Math.floor(Math.min(ax, bx, qx)));
    const maxX = Math.min(W - 1, Math.ceil(Math.max(ax, bx, qx)));
    const minY = Math.max(0, Math.floor(Math.min(ay, by, qy)));
    const maxY = Math.min(H - 1, Math.ceil(Math.max(ay, by, qy)));
    for (let y = minY; y <= maxY; y += 1) {
      const py = y + 0.5;
      for (let x = minX; x <= maxX; x += 1) {
        const px = x + 0.5;
        const w0 = ((bx - px) * (qy - py) - (by - py) * (qx - px)) / area;
        const w1 = ((qx - px) * (ay - py) - (qy - py) * (ax - px)) / area;
        const w2 = 1 - w0 - w1;
        if (w0 < 0 || w1 < 0 || w2 < 0) continue;
        const z = w0 * sz[a] + w1 * sz[b] + w2 * sz[c];
        const at = y * W + x;
        if (z <= depth[at]) continue;
        depth[at] = z;
        owner[at] = which;
        colour[at * 3] = shade[0];
        colour[at * 3 + 1] = shade[1];
        colour[at * 3 + 2] = shade[2];
      }
    }
  }
}

/// The parts you can see through laid over [into] at their alpha, as the
/// studio draws a transparent colour (src/render/plastic_trans.gdshader):
/// what stands behind shows through, in the glass's colour (GLASS_TINT),
/// with the glass's own light, lit from behind too (GLASS_BACKLIGHT), laid
/// on it; and a part in front hides them. Of
/// each part only its nearest face is laid on, once (the studio's depth
/// prepass: never its own inside), the farthest part first, so a glass
/// behind another glass shows through it too. Where nothing stands behind
/// ([clear], no ground) the glass alone is kept, as much of the sample as
/// its alpha covers. {cover: each sample's share drawn, front: the nearest
/// glass's part, nearest: its depth}, or {} with no glass (the picture as
/// it was).
function glaze(into, clear) {
  const { W, H, colour, depth, owner, glass } = into;
  if (!glass.length) return {};
  const cover = new Float32Array(W * H);
  for (let at = 0; at < W * H; at += 1) cover[at] = !clear || owner[at] >= 0 ? 1 : 0;
  const front = new Int32Array(W * H).fill(-1);
  const nearest = new Float32Array(W * H).fill(-Infinity);
  // Each part's triangles, the parts by how far their middle is, farthest first.
  const byPart = new Map();
  for (const one of glass) {
    if (!byPart.has(one.which)) byPart.set(one.which, { which: one.which, far: 0, triangles: [] });
    const part = byPart.get(one.which);
    part.far += one.far;
    part.triangles.push(one);
  }
  const parts = [...byPart.values()].sort((p, q) => p.far / p.triangles.length - q.far / q.triangles.length
    || p.which - q.which);
  // One part's nearest face at each sample it covers: depth, colour, what
  // it lets through, alpha.
  const z0 = new Float32Array(W * H).fill(-Infinity);
  const shade0 = new Float32Array(W * H * 3);
  const through0 = new Float32Array(W * H * 3);
  const alpha0 = new Float32Array(W * H);
  for (const { which, triangles } of parts) {
    const touched = [];
    for (const { at: [ax, ay, az, bx, by, bz, qx, qy, qz], area, shade, through, alpha } of triangles) {
      const minX = Math.max(0, Math.floor(Math.min(ax, bx, qx)));
      const maxX = Math.min(W - 1, Math.ceil(Math.max(ax, bx, qx)));
      const minY = Math.max(0, Math.floor(Math.min(ay, by, qy)));
      const maxY = Math.min(H - 1, Math.ceil(Math.max(ay, by, qy)));
      for (let y = minY; y <= maxY; y += 1) {
        const py = y + 0.5;
        for (let x = minX; x <= maxX; x += 1) {
          const px = x + 0.5;
          const w0 = ((bx - px) * (qy - py) - (by - py) * (qx - px)) / area;
          const w1 = ((qx - px) * (ay - py) - (qy - py) * (ax - px)) / area;
          const w2 = 1 - w0 - w1;
          if (w0 < 0 || w1 < 0 || w2 < 0) continue;
          const z = w0 * az + w1 * bz + w2 * qz;
          const at = y * W + x;
          if (z <= depth[at] || z <= z0[at]) continue;
          if (z0[at] === -Infinity) touched.push(at);
          z0[at] = z;
          shade0.set(shade, at * 3);
          through0.set(through, at * 3);
          alpha0[at] = alpha;
        }
      }
    }
    for (const at of touched) {
      const alpha = alpha0[at];
      // Over nothing, the glass is all there is: premultiplied from here.
      if (cover[at] === 0) colour.fill(0, at * 3, at * 3 + 3);
      for (let c = 0; c < 3; c += 1) {
        colour[at * 3 + c] = colour[at * 3 + c] * (1 - alpha) * through0[at * 3 + c] + shade0[at * 3 + c] * alpha;
      }
      cover[at] += alpha * (1 - cover[at]);
      if (z0[at] > nearest[at]) {
        nearest[at] = z0[at];
        front[at] = which;
      }
      z0[at] = -Infinity;
    }
  }
  return { cover, front, nearest };
}

/// [into] made the picture: its lines, as the instructions draw a part's
/// (where a part ends, and where one face steps back [gap] from the one in
/// front of it), and halved [OVER] times to its size: {width, height, data}
/// as RGBA. [clear]: with no ground, only the parts, each pixel as much of
/// a part as it covers ({clear: true} said on it): for a page whose frame
/// is the theme's own ground (the village's, uxaudit14 #10).
function finish(into, gap, { clear = false } = {}) {
  const { W, H, width, height, colour, depth, owner } = into;
  const { cover, front, nearest } = glaze(into, clear);
  const edge = new Uint8Array(W * H);
  for (let y = 1; y < H - 1; y += 1) {
    for (let x = 1; x < W - 1; x += 1) {
      const at = y * W + x;
      if (owner[at] >= 0) {
        for (const near of [at - 1, at + 1, at - W, at + W]) {
          if (owner[near] !== owner[at] || depth[at] - depth[near] > gap) {
            edge[at] = 1;
            break;
          }
        }
      }
      // A part you can see through has its lines too, where it ends and
      // where its nearest face steps back, over whatever shows through it.
      if (edge[at] || !front || front[at] < 0) continue;
      for (const near of [at - 1, at + 1, at - W, at + W]) {
        if (front[near] !== front[at] || nearest[at] - nearest[near] > gap) {
          edge[at] = 1;
          break;
        }
      }
    }
  }
  const data = new Uint8Array(width * height * 4);
  for (let y = 0; y < height; y += 1) {
    for (let x = 0; x < width; x += 1) {
      const sum = [0, 0, 0];
      let covered = 0;
      for (let dy = 0; dy < OVER; dy += 1) {
        for (let dx = 0; dx < OVER; dx += 1) {
          const at = (y * OVER + dy) * W + (x * OVER + dx);
          // How much of the sample is drawn: all of a part, as much of a
          // glass over nothing as its alpha (its colour then premultiplied).
          const share = cover ? cover[at] : owner[at] < 0 ? 0 : 1;
          if (clear && share === 0) continue;
          covered += clear ? share : 1;
          const dark = edge[at] ? 0.45 : 1;
          sum[0] += colour[at * 3] * dark;
          sum[1] += colour[at * 3 + 1] * dark;
          sum[2] += colour[at * 3 + 2] * dark;
        }
      }
      const out = (y * width + x) * 4;
      const n = Math.max(1, covered);
      data[out] = sum[0] / n;
      data[out + 1] = sum[1] / n;
      data[out + 2] = sum[2] / n;
      data[out + 3] = Math.round((255 * covered) / (OVER * OVER));
    }
  }
  return clear ? { width, height, data, clear: true } : { width, height, data };
}

/// The picture of [parts] ([{mesh: ArrayBuffer of its .lbm, hex: its
/// colour}]), [palette] each colour code's hex (api/_parts.js paletteOf):
/// {width, height, data} as RGBA.
export function drawFlatLay(parts, palette = {}, { width = WIDTH, height = HEIGHT } = {}) {
  const into = canvas(width, height);
  const places = cells(parts.length, into.W, into.H);
  parts.forEach((part, which) => {
    let geometry;
    try {
      geometry = parseLbm(part.mesh);
    } catch {
      return;
    }
    // Its outline as the camera sees it, fitted to its cell with room round it.
    let [x0, x1, y0, y1] = [Infinity, -Infinity, Infinity, -Infinity];
    for (const surface of geometry.surfaces) {
      const at = surface.position;
      for (let v = 0; v < at.length; v += 3) {
        const x = at[v] * RIGHT[0] + at[v + 1] * RIGHT[1] + at[v + 2] * RIGHT[2];
        const y = at[v] * UP[0] + at[v + 1] * UP[1] + at[v + 2] * UP[2];
        x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y);
      }
    }
    if (!Number.isFinite(x0)) return;
    const cell = places[which];
    const scale = Math.min(cell.w * 0.84 / Math.max(x1 - x0, 1e-3), cell.h * 0.84 / Math.max(y1 - y0, 1e-3));
    const cx = cell.x + cell.w / 2 - ((x0 + x1) / 2) * scale;
    const cy = cell.y + cell.h / 2 + ((y0 + y1) / 2) * scale;
    const own = rgbOf(part.hex);
    for (const surface of geometry.surfaces) {
      const said = surface.colour === INHERIT ? null : palette[surface.colour];
      const pos = surface.position;
      const sx = new Float32Array(pos.length / 3);
      const sy = new Float32Array(pos.length / 3);
      const sz = new Float32Array(pos.length / 3);
      for (let v = 0, i = 0; v < pos.length; v += 3, i += 1) {
        sx[i] = cx + (pos[v] * RIGHT[0] + pos[v + 1] * RIGHT[1] + pos[v + 2] * RIGHT[2]) * scale;
        sy[i] = cy - (pos[v] * UP[0] + pos[v + 1] * UP[1] + pos[v + 2] * UP[2]) * scale;
        sz[i] = pos[v] * EYE[0] + pos[v + 1] * EYE[1] + pos[v + 2] * EYE[2];
      }
      paint(into, sx, sy, sz, surface.normal, surface.index, said ? rgbOf(said) : own, which);
    }
  });
  return finish(into, 6);
}

/// A whole model's picture, from the parts bin's corner as the flat lay's
/// (a published model the server makes, which no app drew: the house's
/// entries and a prompt's stack, api/_prompts.js): [placed] each part's
/// {mesh: ArrayBuffer of its .lbm, hex, m: its LDraw matrix}
/// (api/_parts.js placedOf), fitted to the picture with room round it.
/// {width, height, data} as RGBA. With [mark] (a box in LDraw's own frame,
/// {x0, x1, y0, y1, z0, z1}), also marked: where that box falls on the
/// picture, {x0, x1, y0, y1} in its pixels (the village rings a house so,
/// api/_village.js). With [fit] ({box, share, around}), framed on that box
/// (LDraw's frame, as [mark]) in place of the whole: the box [share] of the
/// picture's height, and never so near that [around] LDU either side of
/// its middle, along x, leaves the picture (a house with its neighbours).
/// [clear]: with no ground behind it (finish's).
export function drawModel(placed, palette = {}, { width = WIDTH, height = HEIGHT, mark = null, fit = null, clear = false } = {}) {
  const into = canvas(width, height);
  // Each part in the app's frame (+Y up: LDraw's y and z turned over, as
  // the 3D view's placeOf turns them), its geometry read once a mesh.
  const read = new Map();
  const parts = [];
  for (const one of placed) {
    if (!read.has(one.mesh)) {
      let geometry = null;
      try {
        geometry = one.bytes ? parseLbm(one.bytes) : null;
      } catch {
        geometry = null;
      }
      read.set(one.mesh, geometry);
    }
    const geometry = read.get(one.mesh);
    if (!geometry) continue;
    const m = one.m;
    const at = [m[0], -m[1], -m[2]];
    const r = [m[3], -m[4], -m[5], -m[6], m[7], m[8], -m[9], m[10], m[11]];
    parts.push({ geometry, at, r, hex: one.hex });
  }
  const world = (part, p, v) => [
    part.at[0] + part.r[0] * p[v] + part.r[1] * p[v + 1] + part.r[2] * p[v + 2],
    part.at[1] + part.r[3] * p[v] + part.r[4] * p[v + 1] + part.r[5] * p[v + 2],
    part.at[2] + part.r[6] * p[v] + part.r[7] * p[v + 1] + part.r[8] * p[v + 2]];
  let [x0, x1, y0, y1] = [Infinity, -Infinity, Infinity, -Infinity];
  for (const part of parts) {
    for (const surface of part.geometry.surfaces) {
      const pos = surface.position;
      for (let v = 0; v < pos.length; v += 3) {
        const w = world(part, pos, v);
        const x = w[0] * RIGHT[0] + w[1] * RIGHT[1] + w[2] * RIGHT[2];
        const y = w[0] * UP[0] + w[1] * UP[1] + w[2] * UP[2];
        x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y);
      }
    }
  }
  if (!Number.isFinite(x0)) return finish(into, 6, { clear });
  // A box's eight corners as the camera sees them, unscaled, in the app's
  // frame as each part is (LDraw's y and z turned over): x0 y0 z0 first and
  // z, then y, then x, turning fastest.
  const seen = (box) => [box.x0, box.x1].flatMap((lx) => [box.y0, box.y1].flatMap((ly) => [box.z0, box.z1].map((lz) => {
    const w = [lx, -ly, -lz];
    return [w[0] * RIGHT[0] + w[1] * RIGHT[1] + w[2] * RIGHT[2], w[0] * UP[0] + w[1] * UP[1] + w[2] * UP[2]];
  })));
  if (fit) {
    const corners = seen(fit.box);
    [x0, x1] = [Math.min(...corners.map((c) => c[0])), Math.max(...corners.map((c) => c[0]))];
    [y0, y1] = [Math.min(...corners.map((c) => c[1])), Math.max(...corners.map((c) => c[1]))];
  }
  let scale = Math.min(into.W * 0.86 / Math.max(x1 - x0, 1e-3), into.H * (fit?.share || 0.86) / Math.max(y1 - y0, 1e-3));
  if (fit?.around) scale = Math.min(scale, (into.W / 2) * 0.92 / (fit.around * Math.abs(RIGHT[0])));
  const cx = into.W / 2 - ((x0 + x1) / 2) * scale;
  const cy = into.H / 2 + ((y0 + y1) / 2) * scale;
  let marked = null;
  if (mark) {
    // Its eight corners on the picture too (the village marks a waiting plot out by them).
    const corners = seen(mark).map(([x, y]) => [(cx + x * scale) / OVER, (cy - y * scale) / OVER]);
    const [xs, ys] = [corners.map((c) => c[0]), corners.map((c) => c[1])];
    marked = { x0: Math.min(...xs), x1: Math.max(...xs), y0: Math.min(...ys), y1: Math.max(...ys), corners };
  }
  parts.forEach((part, which) => {
    const own = rgbOf(part.hex);
    for (const surface of part.geometry.surfaces) {
      const said = surface.colour === INHERIT ? null : palette[surface.colour];
      const pos = surface.position;
      const nor = surface.normal;
      const count = pos.length / 3;
      const sx = new Float32Array(count);
      const sy = new Float32Array(count);
      const sz = new Float32Array(count);
      const turned = new Float32Array(nor.length);
      for (let v = 0, i = 0; v < pos.length; v += 3, i += 1) {
        const w = world(part, pos, v);
        sx[i] = cx + (w[0] * RIGHT[0] + w[1] * RIGHT[1] + w[2] * RIGHT[2]) * scale;
        sy[i] = cy - (w[0] * UP[0] + w[1] * UP[1] + w[2] * UP[2]) * scale;
        sz[i] = w[0] * EYE[0] + w[1] * EYE[1] + w[2] * EYE[2];
        for (let k = 0; k < 3; k += 1) {
          turned[v + k] = part.r[k * 3] * nor[v] + part.r[k * 3 + 1] * nor[v + 1] + part.r[k * 3 + 2] * nor[v + 2];
        }
      }
      paint(into, sx, sy, sz, turned, surface.index, said ? rgbOf(said) : own, which);
    }
  });
  // A step back of 6 LDU or more is a line, as on a lone part.
  const picture = finish(into, 6, { clear });
  return marked ? { ...picture, marked } : picture;
}

/// [picture] as a PNG's bytes (api/_png.js, shared with a challenge's card).
export { pngOf } from "./_png.js";

/// [picture] ({width, height, data} as RGBA) as a JPEG's bytes.
export function jpegOf(picture, quality = 86) {
  return Buffer.from(encode(picture, quality).data);
}

/// The picture as a JPEG's bytes.
export function flatLayJpeg(parts, palette, options) {
  return jpegOf(drawFlatLay(parts, palette, options));
}
