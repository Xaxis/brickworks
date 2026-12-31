"""figprint: minifigure prints of our own, drawn as LDraw's pattern parts are drawn.

LDraw prints a part with coloured polygons where its plain face would be: 973p2p.dat is s\\973s01.dat (the torso
without its front and back) and then triangles and quads filling the front (z -10) and the back (z 10), each in its
colour, the cloth in 16 (the colour the part is placed in). A face is drawn the same way on the head's cylinder,
facet by facet (3626bp05: s\\3626bs02.dat, the back half cylinder, and the front half in polygons on the 16 facets'
planes), and a leg's print on its front faces (3817cp0b).

A print here is a list of layers, painted in order: (colour, polygon) in the area's picture frame (u to the viewer's
right, v down, LDU). `tiles` cuts them into pieces that do not overlap (scanline trapezoids: between every two
heights where an edge starts, ends or crosses another, each span between two edges takes the colour of the topmost
layer over its middle), and `part_text` maps the pieces onto the part's faces and writes the part file: a part the
model carries inside it (`0 FILE bw-....dat`), which the app builds as any carried part (CustomParts) and LDView,
LDCad and Studio draw as LDraw's own prints.

Each print is a part of our own whose shape is its base part's: `register` gives it the base's catalogue entry, so
lib2 lays, joins and counts it as the base; `carried` writes the files a model's parts need.
"""
import math

import lib2

AUTHOR = 'BrickManBill'
EPS = 1e-6


# -- cutting layers into pieces -----------------------------------------------------------------------------------
def _inside(poly: list, p: tuple) -> bool:
    x, y = p
    n, hit = len(poly), False
    for i in range(n):
        (x0, y0), (x1, y1) = poly[i], poly[(i + 1) % n]
        if (y0 > y) != (y1 > y):
            if x < x0 + (y - y0) * (x1 - x0) / (y1 - y0):
                hit = not hit
    return hit


def _edges(poly: list, k: int) -> list:
    out = []
    for i in range(len(poly)):
        a, b = poly[i], poly[(i + 1) % len(poly)]
        if abs(a[1] - b[1]) > EPS:
            out.append(((k, i), a, b) if a[1] < b[1] else ((k, i), b, a))
    return out


def _x_at(e: tuple, y: float) -> float:
    _, (x0, y0), (x1, y1) = e
    return x0 + (y - y0) * (x1 - x0) / (y1 - y0)


def tiles(layers: list, cuts: tuple = ()) -> list:
    """[(colour, [points])]: the layers [(colour, polygon)] (painted in order, the first the whole area) cut into
    convex pieces that do not overlap, each a quad or a triangle in the picture frame. cuts: u values where every
    piece is split (a head's facet edges, so each piece lies on one facet's plane)."""
    edges = [e for k, (_, poly) in enumerate(layers) for e in _edges(poly, k)]
    lo = min(p[1] for _, poly in layers for p in poly)
    hi = max(p[1] for _, poly in layers for p in poly)
    edges += [(('cut', i), (u, lo - 1.0), (u, hi + 1.0)) for i, u in enumerate(cuts)]
    ys = {p[1] for _, poly in layers for p in poly}
    for i in range(len(edges)):
        _, (ax0, ay0), (ax1, ay1) = edges[i]
        for j in range(i + 1, len(edges)):
            _, (bx0, by0), (bx1, by1) = edges[j]
            y0, y1 = max(ay0, by0), min(ay1, by1)
            if y1 - y0 < EPS:
                continue
            d0 = _x_at(edges[i], y0) - _x_at(edges[j], y0)
            d1 = _x_at(edges[i], y1) - _x_at(edges[j], y1)
            if d0 * d1 < 0:
                ys.add(y0 + (y1 - y0) * d0 / (d0 - d1))
    levels = []
    for y in sorted(y for y in ys if lo - EPS <= y <= hi + EPS):
        if not levels or y - levels[-1] >= 1e-3:          # heights this close are one (a slab between them would
            levels.append(y)                              # be skipped, and break every piece across it)
    out, open_ = [], {}
    for ya, yb in zip(levels, levels[1:]):
        ym = (ya + yb) / 2
        act = sorted((e for e in edges if e[1][1] <= ym <= e[2][1]), key=lambda e: _x_at(e, ym))
        spans = []
        for el, er in zip(act, act[1:]):
            xa0, xb0, xa1, xb1 = _x_at(el, ya), _x_at(er, ya), _x_at(el, yb), _x_at(er, yb)
            if xb0 - xa0 < 1e-4 and xb1 - xa1 < 1e-4:
                continue
            mid = ((_x_at(el, ym) + _x_at(er, ym)) / 2, ym)
            if not _inside(layers[0][1], mid):                  # off the area: a layer may reach past it
                continue
            colour = next((c for c, poly in reversed(layers) if _inside(poly, mid)), None)
            if colour is None:
                continue
            # one span with the one before it where they meet in one colour (an edge hidden under a layer), but
            # never across a cut
            if spans and spans[-1][2] == colour and el[0][0] != 'cut' and \
                    abs(_x_at(spans[-1][1], ya) - xa0) < 1e-4 and abs(_x_at(spans[-1][1], yb) - xa1) < 1e-4:
                spans[-1][1] = er
            else:
                spans.append([el, er, colour])
        now = {}
        for el, er, colour in spans:
            key = (el[0], er[0], colour)
            piece = open_.pop(key, None)
            if piece is not None and abs(piece[3] - ya) < EPS:          # it goes on down: one piece
                piece[3] = yb
            else:
                piece = [colour, (el, er), ya, yb]
                out.append(piece)
            now[key] = piece
        open_ = now
    pieces = []
    for colour, (el, er), ya, yb in out:
        pts = [(_x_at(el, ya), ya), (_x_at(er, ya), ya), (_x_at(er, yb), yb), (_x_at(el, yb), yb)]
        clean = []
        for p in pts:
            if not clean or math.dist(p, clean[-1]) > 1e-4:
                clean.append(p)
        if len(clean) > 1 and math.dist(clean[0], clean[-1]) <= 1e-4:
            clean.pop()
        if len(clean) >= 3:
            pieces.append((colour, clean))
    return pieces


# -- shapes in the picture frame ----------------------------------------------------------------------------------
def rect(u0: float, v0: float, u1: float, v1: float) -> list:
    return [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]


def ellipse(cu: float, cv: float, ru: float, rv: float, n: int = 12, turn: float = 0.0) -> list:
    t = math.radians(turn)
    pts = []
    for k in range(n):
        a = 2 * math.pi * k / n
        du, dv = ru * math.cos(a), rv * math.sin(a)
        pts.append((cu + du * math.cos(t) - dv * math.sin(t), cv + du * math.sin(t) + dv * math.cos(t)))
    return pts


def band(pts: list, w: float) -> list:
    """A strip w wide along the polyline pts (a strap, a braid, a scar), as one polygon."""
    left, right = [], []
    for i, p in enumerate(pts):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
        d = (b[0] - a[0], b[1] - a[1])
        n = math.hypot(*d) or 1.0
        nu, nv = -d[1] / n * w / 2, d[0] / n * w / 2
        left.append((p[0] + nu, p[1] + nv))
        right.append((p[0] - nu, p[1] - nv))
    return left + right[::-1]


def mirror(poly: list) -> list:
    return [(-u, v) for u, v in reversed(poly)]


# -- the parts' faces ---------------------------------------------------------------------------------------------
# The torso's front and back (973.dat's own quads): an octagon, 24 wide at the neck, 38 at the waist, 32 tall
TORSO_FACE = [(-12, 0), (12, 0), (14.345, 2), (19, 29), (19, 32), (-19, 32), (-19, 29), (-14.345, 2)]
TORSO_HEAD = ['1 16 0 0 0 1 0 0 0 1 0 0 0 1 s\\973s01.dat',
              '1 16 0 -4 0 4.243 0 -4.243 0 -8 0 -4.243 0 -4.243 1-4cyli.dat']
# The head (3626b): s\3626bs02.dat, the cylinder r 13 from y 4 to 17 (its back half 2-4cyli, its front half the
# print on the 16-facet cylinder's 8 front facets), and its rounded top and bottom edges
HEAD_R, HEAD_Y = 13.0, (4.0, 17.0)
HEAD_ARC = HEAD_R * math.pi / 2                       # u from the front's middle to the side: 20.42
HEAD_CUTS = tuple(HEAD_R * math.radians(22.5 * k) for k in range(-3, 4))
HEAD_FACE = rect(-HEAD_ARC, HEAD_Y[0], HEAD_ARC, HEAD_Y[1])
HEAD_LINES = ['1 16 0 0 0 1 0 0 0 1 0 0 0 1 s\\3626bs02.dat',
              '1 16 0 4 0 13 0 0 0 13 0 0 0 13 2-4cyli.dat',
              '1 16 0 4 0 0 0 8 0 -6.4 0 8 0 0 t04o6250.dat',
              '1 16 0 4 0 -8 0 0 0 -6.4 0 0 0 8 t04o6250.dat',
              '1 16 0 17 0 0 0 -8 0 6.4 0 8 0 0 t04o6250.dat',
              '1 16 0 17 0 8 0 0 0 6.4 0 0 0 8 t04o6250.dat',
              '1 16 0 4 0 0 0 -8 0 -6.4 0 -8 0 0 t04o6250.dat',
              '1 16 0 4 0 8 0 0 0 -6.4 0 0 0 -8 t04o6250.dat',
              '1 16 0 17 0 0 0 8 0 6.4 0 -8 0 0 t04o6250.dat',
              '1 16 0 17 0 -8 0 0 0 6.4 0 0 0 -8 t04o6250.dat']


def _on_head(u: float, v: float) -> tuple:
    """A point of the face's picture (u the arc from the front's middle, to the viewer's right) on its facet."""
    step = math.radians(22.5)
    th = u / HEAD_R
    k = max(-4, min(3, math.floor(th / step + 1e-9)))
    t = (th - k * step) / step
    a, b = k * step, (k + 1) * step
    # the figure faces -z; the viewer's right is the figure's left, +x
    x = HEAD_R * (math.sin(a) + t * (math.sin(b) - math.sin(a)))
    z = -HEAD_R * (math.cos(a) + t * (math.cos(b) - math.cos(a)))
    return (x, v, z)


def _ccw(pts3: list, out: tuple) -> list:
    """The points wound counter-clockwise seen from outside (BFC CERTIFY CCW), out the face's outward normal."""
    a, b, c = pts3[0], pts3[1], pts3[2]
    u = tuple(b[i] - a[i] for i in range(3))
    w = tuple(c[i] - a[i] for i in range(3))
    n = (u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0])
    # as 973.dat's own front quad: (b - a) x (c - a) points out of a face wound CCW
    return pts3 if sum(n[i] * out[i] for i in range(3)) > 0 else pts3[::-1]


def _num(v: float) -> str:
    s = f'{v:.2f}'.rstrip('0').rstrip('.')
    return '0' if s in ('-0', '') else s


def _lines(pieces: list, to3, out_of) -> list:
    lines = []
    for colour, pts in pieces:
        p3 = [to3(u, v) for u, v in pts]
        cu = sum(u for u, _ in pts) / len(pts)
        p3 = _ccw(p3, out_of(cu))
        lines.append(f'{len(p3)} {colour} ' + ' '.join(_num(c) for p in p3 for c in p))
    return lines


def torso_lines(front: list, back: list) -> list:
    """The torso's print: front and back layers over the face's octagon (the cloth, colour 16, under all)."""
    f = tiles([(16, TORSO_FACE)] + front)
    b = tiles([(16, TORSO_FACE)] + back)
    return (TORSO_HEAD + ['0 // front'] + _lines(f, lambda u, v: (u, v, -10.0), lambda u: (0, 0, -1)) +
            ['0 // back'] + _lines(b, lambda u, v: (-u, v, 10.0), lambda u: (0, 0, 1)))


def head_lines(face: list) -> list:
    """The head's print: face layers over the front half of the cylinder (the skin, 16, under all)."""
    pieces = tiles([(16, HEAD_FACE)] + face, cuts=HEAD_CUTS)

    def out_of(u):
        th = u / HEAD_R
        return (math.sin(th), 0.0, -math.cos(th))
    return HEAD_LINES + ['0 // face'] + _lines(pieces, _on_head, out_of)


# -- the part files -----------------------------------------------------------------------------------------------
PRINTS: dict = {}                     # id -> (base part, title, body lines)


def part_text(pid: str) -> str:
    base, title, body = PRINTS[pid]
    head = [f'0 {title}', f'0 Name: {pid}.dat', f'0 Author: {AUTHOR}', '0 !LDRAW_ORG Unofficial_Part',
            '0 !LICENSE Licensed under CC BY 4.0 : see CAreadme.txt', '', '0 BFC CERTIFY CCW', '',
            f'0 // Printed by Brickworks: from={base}',
            f'0 // Drawn as LDraw\'s pattern parts are, on {base}.dat of the LDraw Parts Library (CC BY 4.0)', '']
    return '\n'.join(head + body) + '\n'


def register(name: str, base: str, title: str, body: list) -> str:
    """A print of our own on base, its id `name - base`: its file's lines, and base's catalogue entry under its id
    (lib2 lays it as base). The id is how LDraw's model repository names a model's own copy of a part ("42125 -
    60483"): the app reads it as base's joints and shape with its own faces (CustomParts.copy_of: its corners all on
    base's surface), so the audit holds it as base; the site lists it as base in its colour and, having no geometry
    of it, draws base in the model page's 3D (api/_parts.js drawnAs)."""
    pid = f'{name} - {base}'
    PRINTS[pid] = (base, title, body)
    cat = lib2.catalogue()
    entry = dict(cat[base])
    entry.update(id=pid, name=title)
    cat[pid] = entry
    return pid


def carried(parts: list) -> list:
    """The `0 FILE` sections a model needs for the prints among parts (part ids), in the order first used."""
    out, seen = [], set()
    for pid in parts:
        if pid in PRINTS and pid not in seen:
            seen.add(pid)
            out += ['', f'0 FILE {pid}.dat'] + part_text(pid).rstrip('\n').split('\n') + ['0 NOFILE']
    return out


def mpd(name: str, lines: list, parts: list) -> str:
    """A model's text: plain where it has no print of ours; else a multi-part document, the model first."""
    more = carried(parts)
    if not more:
        return '\n'.join(lines) + '\n'
    return '\n'.join([f'0 FILE {name}'] + lines + ['0 NOFILE'] + more) + '\n'
