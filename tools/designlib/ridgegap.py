"""ridgegap: how closed a pitched roof is, as numbers, from its parts' exact shapes.

Every blind trial of showcase12's gingerbread house said "the roof panels gap visibly at the gable", and the roof
audit (src/dev/roof_audit.gd) passed the same file: the audit asks whether two halves meet at their ridge or a cap
row joins them, not whether a person looking at the roof can see into it. This looks, the way a camera does:

- each part is its exact shape (assets/generated/exact/<mesh>.bwx: BrickNet's convex pieces, the shapes the app's
  build check reads), placed as the file places it;
- the roof is found from its tipped parts (its halves, turned about the ridge's line on their hinges); the attic is
  the room under them: inside the four walls, over the walls' top, under both halves' undersides; the ridge's room
  the space between the halves' top ends where both stop short of the apex (under a ridge beam);
- from the app's Hero, Side, Back, Front and Top cameras and square onto each half, every ray is traced to the
  first part it meets: it is open where it reaches the attic through the roof, or through a gable's plane within
  two plates of the roof (the rake's gap over the gable's top, not a window in its face), or runs on more than
  NOTCH LDU inside the ridge's room (a pocket under a beam's end: the dark notch every trial named);
- a view's open pixels are joined into regions, and a region's size is the widest disc that fits in it (LDU); a
  region is the gable's whose plane its ray came into the house by, else the ridge's. `gable_lo`, `gable_hi` and
  `ridge` are the largest from any camera;
- square on each gable along the ridge (`square`, stricter than any camera): open where a ray passes the gable
  wall's thickness within two plates of the roof, or the verge's end by more than NOTCH inside the roof's thickness;
- `apex_step`: how much more stands out of the roof's outline on one side of the apex than on the other, or how far
  the peak stands off the line where the two faces meet (a closed ridge whose front half runs past the back off 45
  degrees: a second peak). A cap laid on one half and run past the other at the same height reads level here.
- closed: every camera's gap, the apex step and the verges' mismatch at most CLOSED (the 2 LDU lattice).

    python3 tools/designlib/ridgegap.py FILE.ldr [--gables X0,X1] [--json OUT] [--pictures DIR]

`measure(parts)` takes [(part, colour, origin, M)] in lib2's frame (Model.parts as `of_model(m)`, a file as
`read_ldr(path)`). A roof whose ridge runs along z is turned a quarter first.
"""
from __future__ import annotations

import argparse
import json
import math
import struct
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import lib2  # noqa: E402

EXACT = lib2.ROOT / 'assets' / 'generated' / 'exact'
STUD, PLATE = 20.0, 8.0
NOTCH = 6.0            # LDU a ray in the roof's thickness may pass the verge's end before it is a notch
MARGIN = 4.0           # LDU the attic is shrunk from its walls and roof (half a plate), so a grazing ray is no hole
CLOSED = 2.0           # LDU: the widest open region a closed roof may show (the lattice's own 2 LDU)
HINGES = {'3937', '3938', '3830', '3831', '44301', '44302', '60470', '60471'}
VIEWS = {               # the app's cameras (src/render/studio_render.gd VIEWS), the direction toward the camera
    'hero': (-0.52, 0.44, 0.74), 'side': (1.0, 0.18, 0.0), 'back': (0.6, 0.42, -0.72),
    'front': (0.0, 0.18, 1.0), 'top': (-0.22, 1.0, 0.32)}
# the views the headline numbers are read from: the app's cameras and square onto each half
CAMERAS = ['hero', 'side', 'back', 'front', 'top', 'front_n', 'back_n']


# -- shapes --------------------------------------------------------------------------------------------------------

_SHAPES: dict = {}


def _decode(data: bytes) -> list:
    """A .bwx shape's convex pieces as [(vertices, face normals)] in the app's frame (lib2's): tools/build_exact.py
    writes them; read here without numpy."""
    magic, version, n_pieces, n_conn, _ = struct.unpack_from('<IHHHH', data, 0)
    if magic != 0x31585742 or version != 1:
        raise ValueError('not a BWX1 shape')
    scale = struct.unpack_from('<f', data, 12)[0]
    at = 40 + 56 * n_conn
    out = []
    for _ in range(n_pieces):
        nv, nn, ne = struct.unpack_from('<HHH', data, at)
        at += 6
        raw = struct.unpack_from(f'<{3 * (nv + nn + ne)}h', data, at)
        at += 6 * (nv + nn + ne)
        verts = [(raw[3 * i] * scale, raw[3 * i + 1] * scale, raw[3 * i + 2] * scale) for i in range(nv)]
        normals = [(raw[3 * i] / 32767, raw[3 * i + 1] / 32767, raw[3 * i + 2] / 32767) for i in range(nv, nv + nn)]
        out.append((verts, normals))
    return out


def shape(part: str) -> list:
    """The part's convex pieces [(vertices, normals)] in its own frame; its lattice body box when it has no exact
    shape."""
    if part in _SHAPES:
        return _SHAPES[part]
    pieces = []
    p = lib2.catalogue().get(part)
    if p and p.get('mesh') and (EXACT / f"{p['mesh']}.bwx").exists():
        pieces = [(v, n) for (v, n) in _decode((EXACT / f"{p['mesh']}.bwx").read_bytes()) if len(v) >= 4 and n]
    if not pieces:
        x0, y0, z0, x1, y1, z1 = lib2.body(part) if p else (-10, -8, -10, 10, 0, 10)
        pieces = [([(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)],
                   [(1, 0, 0), (0, 1, 0), (0, 0, 1)])]
    _SHAPES[part] = pieces
    return pieces


def _mv(M, v):
    return (M[0][0] * v[0] + M[0][1] * v[1] + M[0][2] * v[2], M[1][0] * v[0] + M[1][1] * v[1] + M[1][2] * v[2],
            M[2][0] * v[0] + M[2][1] * v[1] + M[2][2] * v[2])


def _dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def _unit(v):
    n = math.sqrt(_dot(v, v))
    return (v[0] / n, v[1] / n, v[2] / n)


def pieces_of(parts: list) -> list:
    """Every convex piece in the world: (part index, vertices, [(normal, lo, hi)] slabs), the piece being the
    points within every slab."""
    out = []
    for idx, (part, _colour, o, M) in enumerate(parts):
        for verts, normals in shape(part):
            wv = [tuple(a + b for a, b in zip(_mv(M, v), o)) for v in verts]
            slabs = []
            for n in normals:
                wn = _unit(_mv(M, n))
                ds = [_dot(wn, v) for v in wv]
                slabs.append((wn, min(ds), max(ds)))
            out.append((idx, wv, slabs))
    return out


# -- reading a model -----------------------------------------------------------------------------------------------

def of_model(m) -> list:
    return [(p['part'], p['colour'], p['origin'], p['M']) for p in m.parts]


def read_ldr(path) -> list:
    """A model file's parts, sub-models flattened, in lib2's frame."""
    text = Path(path).read_text(encoding='utf-8', errors='replace')
    files, cur, order = {}, None, []
    for line in text.splitlines():
        bits = line.split()
        if len(bits) >= 3 and bits[0] == '0' and bits[1] == 'FILE':
            cur = ' '.join(bits[2:]).lower()
            files[cur] = []
            order.append(cur)
            continue
        if bits and bits[0] == '1' and len(bits) >= 15:
            files.setdefault(cur, []).append(bits)
    top = order[0] if order else None

    def walk(name, P, R, depth, out):
        for b in files.get(name, []):
            col = int(b[1]) if b[1].isdigit() else 16
            pos = tuple(float(v) for v in b[2:5])
            mat = tuple(float(v) for v in b[5:14])
            ref = ' '.join(b[14:]).lower()
            L = (mat[0:3], mat[3:6], mat[6:9])
            wp = tuple(P[i] + sum(R[i][k] * pos[k] for k in range(3)) for i in range(3))
            WR = lib2.mul(R, L)
            if ref in files and depth < 12:
                walk(ref, wp, WR, depth + 1, out)
            else:
                part = ref[:-4] if ref.endswith('.dat') else ref
                o, M = lib2.from_ldraw(wp, sum((tuple(r) for r in WR), ()))
                out.append((part, col, o, M))
        return out
    I3 = ((1, 0, 0), (0, 1, 0), (0, 0, 1))
    return walk(top, (0.0, 0.0, 0.0), I3, 0, [])


def turned(parts: list) -> list:
    """The parts turned a quarter about the upright (z -> x), so a ridge along z runs along x."""
    R = lib2.rot_y(1)
    return [(p, c, _mv(R, o), lib2.mul(R, M)) for (p, c, o, M) in parts]


# -- the roof ------------------------------------------------------------------------------------------------------

def _up(M):
    return (M[0][1], M[1][1], M[2][1])


def tipped(M) -> str | None:
    """'x' or 'z': the line a part is tipped about (a hinged half), else None."""
    u = _up(M)
    if not 0.05 < abs(u[1]) < 0.995:
        return None
    if abs(u[0]) < 1e-3:
        return 'x'
    if abs(u[2]) < 1e-3:
        return 'z'
    return None


def roof_of(parts: list, pieces: list | None = None, gables: tuple | None = None) -> dict:
    """The roof's frame from its parts (ridge along x): each half's up normal, underside and top face offsets along
    it, its slope direction and top edge, its x extent; the walls' top, the eave walls' outer faces (z) and the gable
    walls' outer faces (x, given or found as the walls' top course's ends)."""
    halves = {1: [], -1: []}
    for i, (part, _c, _o, M) in enumerate(parts):
        # a figure's arm hangs 10 degrees off upright: turned a quarter, it reads as tipped about x (showcase14's
        # coxswain facing the sea moved the measured apex 3.6 LDU); no figure's part is a roof's half
        if tipped(M) == 'x' and not lib2.catalogue().get(part, {}).get('category', '').startswith('Minifig'):
            halves[1 if _up(M)[2] > 0 else -1].append(i)
    if not halves[1] or not halves[-1]:
        raise ValueError('no two halves tipped about one line')
    if pieces is None:
        pieces = pieces_of(parts)
    verts_of: dict = {}
    for (idx, wv, _s) in pieces:
        verts_of.setdefault(idx, []).extend(wv)
    out = {}
    for side, idxs in halves.items():
        ups = [_up(parts[i][3]) for i in idxs]
        n = _unit((0.0, sum(u[1] for u in ups) / len(ups), sum(u[2] for u in ups) / len(ups)))
        t = (0.0, n[2], -n[1]) if n[2] > 0 else (0.0, -n[2], n[1])       # up the slope, toward the ridge
        body = [i for i in idxs if parts[i][0] not in HINGES]
        xs = [v[0] for i in body for v in verts_of[i]]
        under = min(_dot(n, v) for i in body for v in verts_of[i]
                    if lib2.catalogue().get(parts[i][0], {}).get('category') == 'Plate')
        x_lo, x_hi = min(xs), max(xs)
        edge = max(_dot(t, v) for i in body for v in verts_of[i])
        # the courses' face: the highest of the half's parts in from its verges and below its top row, each by its
        # body (studs off: they go into what stands on them)
        tops = []
        for i in body:
            part, _c, o, M = parts[i]
            corners = [tuple(a + b for a, b in zip(_mv(M, (cx, cy, cz)), o))
                       for cx in lib2.body(part)[0::3] for cy in lib2.body(part)[1::3] for cz in lib2.body(part)[2::3]]
            if min(c[0] for c in corners) < x_lo + 25 or max(c[0] for c in corners) > x_hi - 25:
                continue
            if max(_dot(t, c) for c in corners) > edge - 25:
                continue
            tops.append(max(_dot(n, c) for c in corners))
        top = max(tops) if tops else max(_dot(n, v) for i in body for v in verts_of[i])
        eave = min(_dot(t, v) for i in body for v in verts_of[i])
        out['front' if side == 1 else 'back'] = {
            'n': n, 't': t, 'under': under, 'top': top, 'edge': edge, 'eave': eave, 'x': (x_lo, x_hi),
            'pitch': round(math.degrees(math.atan2(abs(n[2]), n[1])), 1), 'parts': idxs}
    bases = [i for i, p in enumerate(parts) if p[0] == '3937']
    if bases:
        los = [lib2.box_of('3937', parts[i][3], parts[i][2]) for i in bases]
        y_wall = min(lo[1] for lo, _hi in los)
        z0, z1 = min(lo[2] for lo, _hi in los), max(hi[2] for _lo, hi in los)
    else:
        allv = [v for h in out.values() for i in h['parts'] for v in verts_of[i]]
        y_wall = min(v[1] for v in allv)
        z0, z1 = min(v[2] for v in allv) + STUD, max(v[2] for v in allv) - STUD
    if gables is None:
        # the gable walls' outer faces: the ends of the walls' top course (face-up parts whose top is the walls')
        ends = []
        for i, (part, _c, o, M) in enumerate(parts):
            if tipped(M) or part in HINGES:
                continue
            lo, hi = lib2.box_of(part, M, o)
            if abs(hi[1] - y_wall) < 1.0 and lo[2] >= z0 - 1 and hi[2] <= z1 + 1:
                ends.append((lo[0], hi[0]))
        gables = (min(a for a, _b in ends), max(b for _a, b in ends)) if ends else (
            max(h['x'][0] for h in out.values()) + STUD, min(h['x'][1] for h in out.values()) - STUD)
    out.update({'y_wall': y_wall, 'z': (z0, z1), 'gables': tuple(gables)})
    f, b = out['front'], out['back']
    # the ridge's cap height: the lower of the two halves' undersides where they end
    out['y_cap'] = min(h['under'] * h['n'][1] + h['edge'] * h['t'][1] for h in (f, b))
    # and the lower of their top corners (the top face at the top edge)
    out['y_top'] = min(h['top'] * h['n'][1] + h['edge'] * h['t'][1] for h in (f, b))
    out['ends'] = (min(f['x'][0], b['x'][0]), max(f['x'][1], b['x'][1]))       # the verges' ends
    # the apex: where the two top faces meet (z, y); its step: how much more stands out of the roof's outline on one
    # side of it than on the other, within a stud and a half of it and in from the verges (a closed ridge whose front
    # runs past the back off 45 degrees shows a second peak from the gable: the lopsided apex; a cap standing
    # proud on both sides alike is a ridge, not a step)
    (fy, fz), (by_, bz) = (f['n'][1], f['n'][2]), (b['n'][1], b['n'][2])
    det = fy * bz - fz * by_
    ay = (f['top'] * bz - fz * b['top']) / det
    az = (fy * b['top'] - f['top'] * by_) / det
    out['apex'] = (az, ay)
    x_lo, x_hi = out['ends']
    proud = {1: 0.0, -1: 0.0}
    peak = []                               # the apex region's corners: the highest of them say where its peak is
    for (part, _c, o, M) in parts:
        bx = lib2.body(part)
        corners = [tuple(a + b for a, b in zip(_mv(M, (cx, cy, cz)), o))
                   for cx in bx[0::3] for cy in bx[1::3] for cz in bx[2::3]]
        xc = sum(c[0] for c in corners) / 8
        if not x_lo + 25 <= xc <= x_hi - 25:
            continue                        # a verge's own trim or board
        for v in corners:
            if abs(v[2] - az) > 1.5 * STUD or v[1] < ay - 3 * STUD:
                continue
            side = 1 if v[2] > az else -1
            h = f if side == 1 else b
            proud[side] = max(proud[side], _dot(h['n'], v) - h['top'])
            peak.append((v[1], v[2]))
    out['apex_proud'] = (round(proud[-1], 1), round(proud[1], 1))
    # the peak's offset: the middle of the highest corners' run, off the line where the two faces meet (a cap laid
    # on one half and run past the other stands its top beside the apex, not over it)
    top_y = max(y for y, _z in peak) if peak else ay
    zs = [z for y, z in peak if y >= top_y - 1.0]
    out['apex_offset'] = round(abs((min(zs) + max(zs)) / 2 - az), 1) if zs else 0.0
    out['apex_step'] = round(max(abs(proud[1] - proud[-1]), out['apex_offset']), 1)
    return out


def attic(roof: dict, m: float = MARGIN) -> list:
    """The room under the roof as half-spaces [(normal, c)]: n.p <= c."""
    x0, x1 = roof['gables']
    z0, z1 = roof['z']
    hs = [((-1, 0, 0), -(x0 + m)), ((1, 0, 0), x1 - m), ((0, 0, -1), -(z0 + m)), ((0, 0, 1), z1 - m),
          ((0, -1, 0), -(roof['y_wall'] + m)), ((0, 1, 0), roof['y_cap'] - m)]
    for h in (roof['front'], roof['back']):
        hs.append((h['n'], h['under'] - m))
    return hs


ROOF_PLANES = (5, 6, 7)    # attic()'s half-spaces that are the roof's (the cap line, the halves' undersides)


def ridge_room(roof: dict, m: float = MARGIN) -> list | None:
    """The room between the halves' top ends where both stop short of the apex (under a ridge beam, 21325's and
    showcase12's): past both top edges, over the cap line, under the lower top corner, from verge to verge (a ray
    that runs on in it past NOTCH LDU sees into a pocket or through it); None where the halves meet or overlap (a
    closed hinged ridge)."""
    x0, x1 = roof['ends']
    f, b = roof['front'], roof['back']
    if roof['y_top'] - roof['y_cap'] < 3 * m:
        return None
    return [((-1, 0, 0), -x0), ((1, 0, 0), x1), ((0, -1, 0), -(roof['y_cap'] + m)),
            ((0, 1, 0), roof['y_top'] - m), (tuple(-c for c in f['t']), -(f['edge'] + m)),
            (tuple(-c for c in b['t']), -(b['edge'] + m))]


def _enter(hs, P, d):
    """Where a ray P + t d enters and leaves a convex region (t), and which half-space it enters through, or
    None."""
    lo, hi, k = -1e18, 1e18, -1
    for q, (n, c) in enumerate(hs):
        a, b = _dot(n, P), _dot(n, d)
        if abs(b) < 1e-12:
            if a > c:
                return None
            continue
        t = (c - a) / b
        if b > 0:
            hi = min(hi, t)
        elif t > lo:
            lo, k = t, q
    return (lo, hi, k) if lo < hi else None


# -- looking -------------------------------------------------------------------------------------------------------

def basis(d):
    """Two image axes square to a view direction d (the ray's direction), the second as near up as it goes."""
    up = (0.0, 1.0, 0.0) if abs(d[1]) < 0.9 else (0.0, 0.0, -1.0)
    e1 = _unit((d[1] * up[2] - d[2] * up[1], d[2] * up[0] - d[0] * up[2], d[0] * up[1] - d[1] * up[0]))
    e2 = (e1[1] * d[2] - e1[2] * d[1], e1[2] * d[0] - e1[0] * d[2], e1[0] * d[1] - e1[1] * d[0])
    return e1, e2


def raster(pieces: list, d, e1, e2, window: tuple, px: float) -> tuple:
    """The first-hit depth (t along d) and part index of every pixel of an orthographic view: d the rays'
    direction, e1/e2 the image axes, window (u0, v0, u1, v1) in LDU, px the pixel's size."""
    u0, v0, u1, v1 = window
    W, H = max(1, int(math.ceil((u1 - u0) / px))), max(1, int(math.ceil((v1 - v0) / px)))
    INF = float('inf')
    depth = [[INF] * W for _ in range(H)]
    who = [[-1] * W for _ in range(H)]
    for (idx, wv, slabs) in pieces:
        us = [_dot(v, e1) for v in wv]
        vs = [_dot(v, e2) for v in wv]
        i0, i1 = max(0, int((min(us) - u0) / px)), min(W - 1, int((max(us) - u0) / px))
        j0, j1 = max(0, int((min(vs) - v0) / px)), min(H - 1, int((max(vs) - v0) / px))
        if i0 > i1 or j0 > j1:
            continue
        S = [(_dot(n, e1), _dot(n, e2), _dot(n, d), lo, hi) for (n, lo, hi) in slabs]
        for j in range(j0, j1 + 1):
            v = v0 + (j + 0.5) * px
            row, wrow = depth[j], who[j]
            pre = [(p, q * v, b, lo, hi) for (p, q, b, lo, hi) in S]
            for i in range(i0, i1 + 1):
                u = u0 + (i + 0.5) * px
                t_in, t_out = -INF, INF
                for (p, qv, b, lo, hi) in pre:
                    a = p * u + qv
                    if -1e-9 < b < 1e-9:
                        if a < lo - 1e-6 or a > hi + 1e-6:
                            break
                        continue
                    ta, tb = (lo - a) / b, (hi - a) / b
                    if ta > tb:
                        ta, tb = tb, ta
                    if ta > t_in:
                        t_in = ta
                    if tb < t_out:
                        t_out = tb
                    if t_in > t_out + 1e-6:
                        break
                else:
                    if t_in < row[i]:
                        row[i] = t_in
                        wrow[i] = idx
    return depth, who, (W, H)


def regions(mask: list, px: float) -> list:
    """The open regions of a mask (rows of bools): [(size LDU, pixel count, (i, j) of the widest point, pixels)],
    largest first.
    A region's size is the widest disc that fits in it: (2r - 1) pixels, r the largest chamfer distance from one of
    its pixels to a closed one."""
    H = len(mask)
    W = len(mask[0]) if H else 0
    BIG = 10 ** 9
    dist = [[(BIG if mask[j][i] else 0) for i in range(W)] for j in range(H)]
    for j in range(H):
        for i in range(W):
            if dist[j][i]:
                best = dist[j][i]
                for (dj, di, w) in ((-1, 0, 10), (0, -1, 10), (-1, -1, 14), (-1, 1, 14)):
                    jj, ii = j + dj, i + di
                    o = dist[jj][ii] + w if (0 <= jj < H and 0 <= ii < W) else w
                    if o < best:
                        best = o
                dist[j][i] = best
    for j in range(H - 1, -1, -1):
        for i in range(W - 1, -1, -1):
            if dist[j][i]:
                best = dist[j][i]
                for (dj, di, w) in ((1, 0, 10), (0, 1, 10), (1, 1, 14), (1, -1, 14)):
                    jj, ii = j + dj, i + di
                    o = dist[jj][ii] + w if (0 <= jj < H and 0 <= ii < W) else w
                    if o < best:
                        best = o
                dist[j][i] = best
    seen = [[False] * W for _ in range(H)]
    out = []
    for j in range(H):
        for i in range(W):
            if mask[j][i] and not seen[j][i]:
                stack, pix, peak, at = [(j, i)], set(), 0, (i, j)
                seen[j][i] = True
                while stack:
                    a, b = stack.pop()
                    pix.add((b, a))
                    if dist[a][b] > peak:
                        peak, at = dist[a][b], (b, a)
                    for (c, e) in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)):
                        if 0 <= c < H and 0 <= e < W and mask[c][e] and not seen[c][e]:
                            seen[c][e] = True
                            stack.append((c, e))
                r = peak / 10.0
                out.append((round(max(1.0, 2 * r - 1) * px, 1), len(pix), at, pix))
    out.sort(key=lambda r: -r[0])
    return out


def _view(pieces, roof, d, window, px, gable_end=None):
    """One view's open mask and its regions. gable_end: the verge's end x when looking in along the ridge."""
    e1, e2 = basis(d)
    depth, who, (W, H) = raster(pieces, d, e1, e2, window, px)
    hs = attic(roof)
    f, b = roof['front'], roof['back']
    x0, x1 = roof['gables']
    z0, z1 = roof['z']
    u0, v0 = window[0], window[1]
    mask = [[False] * W for _ in range(H)]
    near = set()             # open pixels at the roof (a gable view's region counts only if it has one)
    if gable_end is not None:
        # looking in along x: each pixel's place in the gable's plane, what it is (the face under both halves, a
        # half's thickness or the room between them at the ridge) and how far in its ray goes (in from the verge)
        sign = -1.0 if d[0] < 0 else 1.0
        cells = {}
        for j in range(H):
            for i in range(W):
                u, v = u0 + (i + 0.5) * px, v0 + (j + 0.5) * px
                P = (u * e1[0] + v * e2[0], u * e1[1] + v * e2[1], u * e1[2] + v * e2[2])
                kind = _zone(roof, P[2], P[1])
                if kind is None:
                    continue
                t = depth[j][i]
                x_hit = (P[0] + t * d[0]) if t < float('inf') else gable_end + sign * 1e9
                cells[(i, j)] = (kind, sign * (x_hit - gable_end), P[1])
        # the gable's face: where the rays under both halves mostly stop (its main plane, past trim proud of it)
        ins = sorted(r for (k, r, _y) in cells.values() if k[0] == 'face' and r < 4 * STUD)
        face = ins[len(ins) // 2] if ins else abs(gable_end - (x1 if d[0] < 0 else x0))
        for (i, j), (kind, inward, y) in cells.items():
            if kind[0] == 'face':
                # through the gable wall's thickness (a stud) into the roof; a recess in the face (a window's
                # lit wall a row in, a sill set back) stops within it
                if inward > face + STUD + MARGIN:
                    mask[j][i] = True
                    # a window or door in the gable is the face's own opening; a hole under the roof is the
                    # roof's: open within a plate of a half's underside, or over the cap line
                    if kind[1] < PLATE or y > roof['y_cap'] - PLATE:
                        near.add((i, j))
            elif inward > NOTCH:
                # in a half's thickness, or between the halves over both undersides: the verge's own end
                mask[j][i] = True
                near.add((i, j))
        regs = [r for r in regions(mask, px) if r[3] & near]
        mask = [[False] * W for _ in range(H)]
        for r in regs:
            for (i, j) in r[3]:
                mask[j][i] = True
        return mask, regs, depth, who
    room = ridge_room(roof)
    where = {}               # how an open pixel's ray got in: through a gable ('lo', 'hi') or the roof ('roof')
    house = [((-1, 0, 0), -x0), ((1, 0, 0), x1), ((0, -1, 0), -roof['y_wall']), ((0, 1, 0), roof['y_top'] + 3 * STUD),
             ((0, 0, -1), -(z0 - 2 * STUD)), ((0, 0, 1), z1 + 2 * STUD)]
    for j in range(H):
        for i in range(W):
            u, v = u0 + (i + 0.5) * px, v0 + (j + 0.5) * px
            P = (u * e1[0] + v * e2[0], u * e1[1] + v * e2[1], u * e1[2] + v * e2[2])
            t = depth[j][i]
            # open: the ray reaches the room between the halves' top ends before any part, or the attic: through
            # the roof, or through a gable's plane within two plates of the roof (the rake's gap over the gable's
            # top, not a window in its face)
            got = None
            if room is not None:
                sp = _enter(room, P, d)
                if sp is not None and min(t, sp[1]) - sp[0] > NOTCH:
                    got = sp[0]
            if got is None:
                sp = _enter(hs, P, d)
                if sp is not None and t > sp[0] + 0.5:
                    if sp[2] in ROOF_PLANES:
                        got = sp[0]
                    elif sp[2] in (0, 1):
                        q = (P[0] + sp[0] * d[0], P[1] + sp[0] * d[1], P[2] + sp[0] * d[2])
                        if (min(f['under'] - _dot(f['n'], q), b['under'] - _dot(b['n'], q)) < 2 * PLATE or
                                q[1] > roof['y_cap'] - 2 * PLATE):
                            got = sp[0]
            if got is not None:
                mask[j][i] = True
                # which way it came in: through a gable's plane into the house's box, or down through the roof
                sp = _enter(house, P, d)
                where[(i, j)] = ('lo' if sp[2] == 0 else 'hi' if sp[2] == 1 else 'roof') if sp else 'roof'
    regs = regions(mask, px)
    return mask, [r + (where.get(r[2], 'roof'),) for r in regs], depth, who


def _zone(roof: dict, z: float, y: float):
    """What a point of the gable's plane is: ('face', LDU under the nearer half's underside) under both halves and
    inside the eave walls, ('band', 0) in a half's thickness (from its eave edge to its top edge) or in the room
    between the halves' top edges under their top faces, else None (outside the roof, the air under an eave)."""
    f, b = roof['front'], roof['back']
    p = (0.0, y, z)
    if y < roof['y_wall']:
        return None
    nf, nb = _dot(f['n'], p), _dot(b['n'], p)
    if nf > f['top'] or nb > b['top']:
        return None
    df, db = f['under'] - nf, b['under'] - nb
    if df > 0 and db > 0:
        z0, z1 = roof['z']
        return ('face', min(df, db)) if z0 <= z <= z1 else None
    for h, nn in ((f, nf), (b, nb)):
        s = _dot(h['t'], p)
        if h['under'] <= nn and h['eave'] <= s <= h['edge'] + 1:
            return ('band', 0.0)
    # over at least one underside, under both top faces, past both halves' top edges and under their top corners:
    # the ridge's room (over the corners is the ridge's own outline, a cap or a beam, which the halves' planes do
    # not judge: 21325's ridge is flat, 10267's round)
    if _dot(f['t'], p) > f['edge'] - 1 and _dot(b['t'], p) > b['edge'] - 1 and y <= roof['y_top'] + 1:
        return ('band', 0.0)
    return None


def measure(parts: list, gables: tuple | None = None, px: float = 1.0, views=None, pictures: str | None = None,
            name: str = 'roof') -> dict:
    """The largest open gap of a pitched roof at each gable and at its ridge, LDU, from every view; parts as
    [(part, colour, origin, M)] in lib2's frame. Returns {'gable_lo', 'gable_hi', 'ridge', 'closed', 'views': {view:
    {'gap', 'open', 'at'}}, 'roof': {...}}."""
    if not any(tipped(M) == 'x' for (_p, _c, _o, M) in parts) and any(tipped(M) == 'z' for (_p, _c, _o, M) in parts):
        parts = turned(parts)
        turn = True
    else:
        turn = False
    pieces = pieces_of(parts)
    roof = roof_of(parts, pieces, gables)
    f, b = roof['front'], roof['back']
    x_lo = min(f['x'][0], b['x'][0])
    x_hi = max(f['x'][1], b['x'][1])
    z0, z1 = roof['z']
    ys = [roof['y_wall'] - 2 * STUD, max(h['under'] * h['n'][1] + h['edge'] * h['t'][1] for h in (f, b)) + 3 * STUD]
    zs = [z0 - 3 * STUD, z1 + 3 * STUD]
    res = {'views': {}, 'turned': turn}
    # in at each gable along the ridge: the window the roof's outline, the parts within reach of the face
    for key, d, end in (('gable_hi', (-1.0, 0.0, 0.0), x_hi), ('gable_lo', (1.0, 0.0, 0.0), x_lo)):
        e1, e2 = basis(d)
        corners = [(0.0, y, z) for y in ys for z in zs]
        us = [_dot(c, e1) for c in corners]
        vs = [_dot(c, e2) for c in corners]
        face = roof['gables'][1] if d[0] < 0 else roof['gables'][0]
        # the parts within reach of the gable's face, behind the verge's end: something standing past the verge (a
        # tower, a chimney beside the gable) would hide the gable, not close it
        near = [p for p in pieces if (max(v[0] for v in p[1]) >= face - 2 * STUD and min(v[0] for v in p[1]) <= end + 1
                                      if d[0] < 0 else
                                      min(v[0] for v in p[1]) <= face + 2 * STUD and max(v[0] for v in p[1]) >= end - 1)]
        mask, regs, depth, who = _view(near, roof, d, (min(us), min(vs), max(us), max(vs)), px, gable_end=end)
        res['views']['square_' + key[6:]] = _said(regs, parts, who, px)
        if pictures:
            _picture(Path(pictures) / f'{name}_square_{key[6:]}.png', mask, depth, who, parts)
    views = views or CAMERAS
    x0, x1 = roof['gables']
    by = {'gable_lo': 0.0, 'gable_hi': 0.0, 'ridge': 0.0}
    for key in views:
        if key == 'front_n':
            d = tuple(-c for c in f['n'])
        elif key == 'back_n':
            d = tuple(-c for c in b['n'])
        else:
            c = VIEWS[key]
            if turn:
                c = _mv(lib2.rot_y(1), c)
            d = _unit(tuple(-v for v in c))
        e1, e2 = basis(d)
        corners = [(x, y, z) for x in (x_lo - STUD, x_hi + STUD) for y in ys for z in zs]
        us = [_dot(c, e1) for c in corners]
        vs = [_dot(c, e2) for c in corners]
        roofish = [p for p in pieces if max(v[1] for v in p[1]) > roof['y_wall'] - 1]
        mask, regs, depth, who = _view(roofish, roof, d, (min(us), min(vs), max(us), max(vs)), px)
        res['views'][key] = _said(regs, parts, who, px)
        # each region is the gable's whose plane its ray came into the house by, else the ridge's (down the roof)
        for r in regs:
            k = {'lo': 'gable_lo', 'hi': 'gable_hi'}.get(r[4], 'ridge')
            by[k] = max(by[k], r[0])
        if pictures:
            _picture(Path(pictures) / f'{name}_{key}.png', mask, depth, who, parts)
    sq = max(res['views']['square_lo']['gap'], res['views']['square_hi']['gap'])
    vm = max(abs(f['x'][0] - b['x'][0]), abs(f['x'][1] - b['x'][1]))
    res.update({'gable_lo': by['gable_lo'], 'gable_hi': by['gable_hi'], 'ridge': by['ridge'],
                'apex_step': roof['apex_step'],
                # closed: no open gap past the lattice's 2 LDU from any camera, one peak at the apex, the halves'
                # verges level at both gables
                'closed': max(by.values()) <= CLOSED and roof['apex_step'] <= CLOSED and vm <= CLOSED,
                'square': (res['views']['square_lo']['gap'], res['views']['square_hi']['gap']),
                'sealed': max(by.values()) <= CLOSED and sq <= CLOSED,
                'roof': {'pitch': (b['pitch'], f['pitch']), 'gables': roof['gables'], 'z': roof['z'],
                         'y_wall': roof['y_wall'], 'x_front': f['x'], 'x_back': b['x'],
                         'verge_mismatch': (round(abs(f['x'][0] - b['x'][0]), 1),
                                            round(abs(f['x'][1] - b['x'][1]), 1))}})
    return res


def _said(regs, parts, who, px):
    if not regs:
        return {'gap': 0.0, 'open': 0, 'regions': 0}
    size, n, (i, j) = regs[0][:3]
    return {'gap': size, 'open': round(sum(r[1] for r in regs) * px * px), 'regions': len(regs),
            'largest_px': n, 'at_px': (i, j)}


def _picture(path: Path, mask, depth, who, parts):
    """The view as a picture: parts in grey by depth, open pixels red."""
    try:
        from PIL import Image
    except ImportError:
        return
    H, W = len(mask), len(mask[0])
    fin = [t for row in depth for t in row if t < float('inf')]
    lo, hi = (min(fin), max(fin)) if fin else (0, 1)
    im = Image.new('RGB', (W, H))
    px = im.load()
    for j in range(H):
        for i in range(W):
            if mask[j][i]:
                px[i, H - 1 - j] = (230, 30, 30)
            elif depth[j][i] < float('inf'):
                g = int(220 - 170 * (depth[j][i] - lo) / max(1e-6, hi - lo))
                px[i, H - 1 - j] = (g, g, g)
            else:
                px[i, H - 1 - j] = (255, 255, 255)
    path.parent.mkdir(parents=True, exist_ok=True)
    im.save(path)


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description='How closed a pitched roof is: the largest open gap at each gable and '
                                             'the ridge, LDU, from its parts\' exact shapes.')
    ap.add_argument('file')
    ap.add_argument('--gables', help='the gable walls\' outer faces along the ridge, LDU (x0,x1), in the turned '
                                     'frame when the ridge runs along z')
    ap.add_argument('--px', type=float, default=1.0)
    ap.add_argument('--json')
    ap.add_argument('--pictures', help='a folder for each view\'s picture (open pixels red)')
    args = ap.parse_args(argv)
    gables = tuple(float(v) for v in args.gables.split(',')) if args.gables else None
    res = measure(read_ldr(args.file), gables=gables, px=args.px, pictures=args.pictures, name=Path(args.file).stem)
    line = (f"{'CLOSED' if res['closed'] else 'OPEN'} {Path(args.file).name}: gable {res['gable_lo']} / "
            f"{res['gable_hi']} LDU, ridge {res['ridge']} LDU from the cameras; square on the gables "
            f"{res['square'][0]} / {res['square'][1]} LDU; apex step {res['apex_step']} LDU; pitch "
            f"{res['roof']['pitch']}, verge mismatch {res['roof']['verge_mismatch']}")
    print(line)
    for k, v in res['views'].items():
        print(f'  {k}: gap {v["gap"]} LDU, open {v["open"]} LDU2 in {v["regions"]} regions')
    if args.json:
        Path(args.json).write_text(json.dumps(res, indent=1, default=str))
    return 0 if res['closed'] else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
