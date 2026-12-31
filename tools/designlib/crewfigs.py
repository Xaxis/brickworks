"""crewfigs: the longship's seventeen, each a Viking of their own (vikingfigs, the owner: "the minifigs dont look like
vikings at all"; "you can make custom minifigs obviously, which you should do!").

Fourteen rowers, the lookout at the prow, the steersman (the chieftain) at the steering oar and the watchman on the
headland. Each is one person: a print of our own on the torso (wool tunics belted and buckled, a brooch or a cloak
pin, fur collars, an apron dress with its two oval brooches and a string of beads) and on the face (stern, weathered,
straining at the oar, one laughing; braided moustaches, scars, a war-paint stripe), with the library's own Viking
parts: the helmet with its nose guard (53450, never horns), the cheek-guard helmet (67037), beards braided and
forked, long hair and braids, the Celtic-hemmed legs with their knee wrappings (3815bp0b, 3816cp0b, 3817cp0b).
The palette is wool and leather, iron in flat silver.

A figure is a dict (`fig`): job, head (helmet or hair: part, colour), beard (part, colour or None), torso (part,
colour), arms, legs (hips, right, left, colour), face (part), cape, collar and, for a rower, alt: the same person
where a moulded beard or a helmet meets the loom (no beard, a printed one; hair in place of the helmet).
"""
import math

import figprint as F

SKIN = 14
# wool and leather
REDDISH_BROWN, DARK_BROWN, DARK_TAN, TAN, DARK_RED = 70, 308, 28, 19, 320
SAND_GREEN, OLIVE, DARK_ORANGE, DBG, NOUGAT = 378, 330, 484, 72, 84
IRON, GOLD, BLACK, WHITE, LBG, SAND_RED, TITANIUM = 315, 297, 0, 15, 71, 335, 316
DARK_BLUE, SAND_BLUE, SILVER = 272, 379, 80


# -- the torsos -----------------------------------------------------------------------------------------------------
def _neck(trim: int, under: int, deep: float = 8.0) -> list:
    """A keyhole neck: the undershirt in the V, a tablet-woven trim round it."""
    return [(trim, [(-7.2, -1), (7.2, -1), (0, deep + 1.6)]), (under, [(-4.8, -1), (4.8, -1), (0, deep - 0.6)])]


def _trim_dots(pts: list, colour: int, n: int, r: float = 0.45) -> list:
    out = []
    for k in range(n):
        t = (k + 0.5) / n
        i = min(int(t * (len(pts) - 1)), len(pts) - 2)
        f = t * (len(pts) - 1) - i
        p = (pts[i][0] + f * (pts[i + 1][0] - pts[i][0]), pts[i][1] + f * (pts[i + 1][1] - pts[i][1]))
        out.append((colour, [(p[0], p[1] - r), (p[0] + r, p[1]), (p[0], p[1] + r), (p[0] - r, p[1])]))
    return out


def _belt(colour: int, buckle: int = IRON, at: float = 0.0, y0: float = 24.6, y1: float = 27.6,
          tongue: bool = True) -> list:
    out = [(colour, F.rect(-21, y0, 21, y1)),
           (buckle, F.rect(at - 2.3, y0 - 0.7, at + 2.3, y1 + 0.7)),
           (colour, F.rect(at - 1.3, y0 + 0.2, at + 1.3, y1 - 0.2)),
           (buckle, F.rect(at - 0.25, y0 + 0.2, at + 0.25, y1 - 0.2))]
    if tongue:
        out.append((colour, [(at + 1.4, y1), (at + 3.0, y1), (at + 3.0, y1 + 3.8), (at + 2.2, y1 + 4.5),
                             (at + 1.4, y1 + 3.8)]))
        out.append((buckle, F.rect(at + 1.6, y1 + 2.6, at + 2.8, y1 + 3.2)))
    return out


def _seax(at: float = 7.0) -> list:
    """The knife across the belly, its scabbard's rivets."""
    s = [(at, 25.6), (at + 9.0, 29.6)]
    return [(DARK_BROWN, F.band(s, 2.4)), (IRON, F.band([(at + 7.6, 29.0), (at + 9.4, 29.8)], 2.4)),
            (TAN, F.band([(at - 1.6, 24.9), (at + 0.4, 25.8)], 1.6))] + \
        _trim_dots([(at + 1.6, 26.3), (at + 7.2, 28.8)], GOLD, 3, 0.35)


def _pouch(at: float, colour: int = DARK_BROWN) -> list:
    return [(colour, [(at - 2.2, 27.2), (at + 2.2, 27.2), (at + 2.4, 30.6), (at, 31.5), (at - 2.4, 30.6)]),
            (DARK_BROWN if colour != DARK_BROWN else BLACK, F.band([(at - 2.2, 28.4), (at + 2.2, 28.4)], 0.4))]


def _ring_brooch(cu: float, cv: float, metal: int = GOLD, inner: int = 16, r: float = 2.4) -> list:
    """A penannular brooch: a ring, its pin across it."""
    return [(metal, F.ellipse(cu, cv, r, r, 10)), (inner, F.ellipse(cu, cv, r * 0.55, r * 0.55, 8)),
            (metal, F.band([(cu - r * 1.25, cv + r * 0.9), (cu + r * 1.25, cv - r * 0.9)], 0.55))]


def _oval_brooch(cu: float, cv: float, metal: int = GOLD) -> list:
    return [(metal, F.ellipse(cu, cv, 2.1, 2.8, 10)), (DARK_BROWN, F.ellipse(cu, cv, 1.1, 1.6, 8)),
            (metal, F.ellipse(cu, cv, 0.5, 0.7, 4))]


def _fur(colour: int, streak: int, low: float = 7.0, back: bool = False) -> list:
    """A fur collar over the shoulders: its lower edge in tufts, darker streaks in it."""
    pts = [(-22, -1), (22, -1)]
    edge = []
    n = 6
    for k in range(n + 1):
        u = 21 - 42 * k / n
        edge.append((u, low + (2.0 if k % 2 else 0.0)))
    out = [(colour, pts + edge)]
    for k in range(5):
        u = -15 + 7.5 * k + (1.0 if k % 2 else 0)
        out.append((streak, F.band([(u, 1.4 + (k % 3)), (u + 1.1, low - 0.4 + (k % 2))], 0.6)))
    if not back:
        out.append((16, [(-5.2, -1), (5.2, -1), (0, 6.0)]))         # the neck's opening, the tunic under it
    return out


def _cloak_front(colour: int, fold: int) -> list:
    """A cloak's edges falling either side of the chest from the shoulders."""
    return [(colour, [(-22, -1), (-10.5, -1), (-12.5, 14), (-14.5, 33), (-22, 33)]),
            (colour, [(22, -1), (10.5, -1), (12.5, 14), (14.5, 33), (22, 33)]),
            (fold, F.band([(-15.5, 8), (-17.5, 31)], 0.6)), (fold, F.band([(15.5, 8), (17.5, 31)], 0.6))]


def _cloak_back(colour: int, fold: int) -> list:
    return [(colour, F.rect(-22, -1, 22, 33))] + \
        [(fold, F.band([(u, 6 + abs(u) * 0.2), (u * 1.25, 31.5)], 0.6)) for u in (-9, -3, 3, 9)]


def _mail(colour: int = DBG, ring: int = LBG, v0: float = 20.0, v1: float = 31.5) -> list:
    """A mail shirt's skirt: rows of rings, drawn as light lines on the dark (straight: a zigzag costs a piece per
    ring in every row)."""
    out = [(colour, F.rect(-21, v0, 21, v1))]
    v = v0 + 1.2
    while v < v1 - 0.4:
        out.append((ring, F.rect(-21, v, 21, v + 0.5)))
        v += 1.6
    return out


def _back_belt(colour: int, y0: float = 24.6, y1: float = 27.6) -> list:
    return [(colour, F.rect(-21, y0, 21, y1))]


def _baldric(colour: int, back: bool = False) -> list:
    """The shield's strap over the right shoulder (seen on the back across it the other way)."""
    a, b = ((-13.5, -1), (14, 33)) if not back else ((13.5, -1), (-14, 33))
    return [(colour, F.band([a, b], 3.2)), (DARK_BROWN, F.band([(a[0] * 0.98, a[1] + 0.9), (b[0] * 0.98, b[1] - 0.9)], 0.4))]


def _hem(colour: int, deco: int) -> list:
    return [(colour, F.rect(-21, 29.6, 21, 33))] + _trim_dots([(-19, 31.3), (19, 31.3)], deco, 11, 0.6)


_LAYERS: dict = {}                   # a torso design's number -> (title, front layers, back layers)


def torso(name: str, title: str, front: list, back: list) -> str:
    _LAYERS[name] = (title, front, back)
    return F.register(f'bw-viking-torso-{name}', '973', f'Minifig Torso, Custom Print Viking {title}',
                      F.torso_lines(front, back))


TORSOS = {
    # a plain wool tunic, the woven trim at the neck, a belt and its seax
    'tunic': lambda: torso('01', 'Tunic with Woven Trim, Belt and Seax',
                           _neck(DARK_RED, TAN) + _trim_dots([(-6.4, 0.2), (0, 9.2), (6.4, 0.2)], GOLD, 7) +
                           _belt(DARK_BROWN) + _seax(),
                           _back_belt(DARK_BROWN)),
    # a tunic and a ring brooch pinning the cloak at the right shoulder; arms free
    'brooch': lambda: torso('02', 'Tunic, Cloak Pin and Belt with Pouch',
                            _neck(DARK_ORANGE, DARK_TAN, 6.5) + _ring_brooch(-10.5, 6.0, IRON) +
                            [(DARK_BROWN, F.band([(-12.5, 3.0), (-7.5, 9.5)], 0.5))] +
                            _belt(REDDISH_BROWN, IRON, -3.0) + _pouch(9.0),
                            _back_belt(REDDISH_BROWN)),
    # a fur collar over a belted tunic
    'fur': lambda: torso('03', 'Fur Collar and Belt',
                         _fur(NOUGAT, DARK_BROWN) + _belt(DARK_BROWN, IRON, 2.0) + _pouch(-10.0, REDDISH_BROWN),
                         _fur(NOUGAT, DARK_BROWN, back=True) + _back_belt(DARK_BROWN)),
    # a quilted leather jerkin laced up the front
    'jerkin': lambda: torso('04', 'Quilted Leather Jerkin',
                            [(16, F.rect(-22, -1, 22, 33))] + _neck(DARK_BROWN, TAN, 5.0) +
                            [(DARK_BROWN, F.band([(u, 6.0), (u * 1.15, 31.5)], 0.45)) for u in (-14, -9.5, 9.5, 14)] +
                            [(DARK_BROWN, F.band([(-21, v), (21, v)], 0.45)) for v in (12.0, 18.5)] +
                            [(TAN, F.band([(-1.6, 6 + 3 * k), (1.6, 7.5 + 3 * k)], 0.5)) for k in range(5)] +
                            [(TAN, F.band([(1.6, 6 + 3 * k), (-1.6, 7.5 + 3 * k)], 0.5)) for k in range(5)] +
                            _belt(BLACK, IRON, -6.0, tongue=False) + _seax(5.0),
                            [(DARK_BROWN, F.band([(u, 2.0), (u * 1.15, 31.5)], 0.45)) for u in (-9.5, -3, 3, 9.5)] +
                            _back_belt(BLACK)),
    # a shield's strap across a tunic: the warrior
    'strap': lambda: torso('05', 'Tunic with Shield Strap and Belt',
                           _neck(SAND_GREEN, TAN, 6.0) + _baldric(DARK_BROWN) + _belt(REDDISH_BROWN, GOLD, -4.0) +
                           _hem(DARK_RED, GOLD),
                           _baldric(DARK_BROWN, back=True) + _back_belt(REDDISH_BROWN) + _hem(DARK_RED, GOLD)),
    # a tunic with a woven band down the front and a mail shirt under the belt
    'mail': lambda: torso('06', 'Tunic over Mail Shirt',
                          _mail() + _neck(DARK_RED, DBG, 6.0) +
                          [(DARK_RED, F.band([(0, 6.0), (0, 20.5)], 2.0))] +
                          _trim_dots([(0, 7.0), (0, 20.0)], GOLD, 6, 0.55) + _belt(DARK_BROWN, IRON, 0.0, 19.0, 21.6),
                          _mail() + _back_belt(DARK_BROWN, 19.0, 21.6)),
    # the chieftain: a fur cloak, two brooches and their chain, a gold-buckled belt over mail
    'chief': lambda: torso('07', 'Chieftain\'s Fur Cloak, Brooches and Mail',
                           _mail(DBG, LBG, 17.0) + _cloak_front(DARK_RED, BLACK) + _fur(DARK_BROWN, BLACK, 6.5) +
                           [(GOLD, F.band([(-9.5, 8.6), (-4, 11.0), (4, 11.0), (9.5, 8.6)], 0.55))] +
                           _ring_brooch(-10.0, 8.0, GOLD, DARK_RED, 2.2) + _ring_brooch(10.0, 8.0, GOLD, DARK_RED, 2.2) +
                           _belt(DARK_BROWN, GOLD, 0.0),
                           _cloak_back(DARK_RED, BLACK) + _fur(DARK_BROWN, BLACK, 6.5, back=True)),
    # a shieldmaiden's apron dress: the two oval brooches, the beads between them
    'apron': lambda: torso('08', 'Shieldmaiden\'s Apron Dress with Oval Brooches',
                           [(DARK_BROWN, [(-15.5, 8.5), (15.5, 8.5), (19.5, 33), (-19.5, 33)]),
                            (DARK_BROWN, F.band([(-9.0, -1), (-8.5, 9)], 2.6)),
                            (DARK_BROWN, F.band([(9.0, -1), (8.5, 9)], 2.6)),
                            (DARK_ORANGE, F.band([(-15.5, 9.2), (15.5, 9.2)], 1.1))] +
                           _trim_dots([(-15, 9.2), (15, 9.2)], GOLD, 9, 0.4) +
                           _oval_brooch(-8.5, 8.0) + _oval_brooch(8.5, 8.0) +
                           [(c, F.ellipse(u, 10.6 + 3.0 * math.cos(u / 8.5 * math.pi / 2), 0.75, 0.75, 6))
                            for u, c in zip((-6, -3.6, -1.2, 1.2, 3.6, 6), (DARK_RED, GOLD, SAND_GREEN, GOLD, DARK_RED,
                                                                            DARK_ORANGE))] +
                           _belt(BLACK, IRON, 5.0, 25.0, 27.4, False),
                           [(DARK_BROWN, [(-15.5, 8.5), (15.5, 8.5), (19.5, 33), (-19.5, 33)]),
                            (DARK_BROWN, F.band([(-9.0, -1), (-8.5, 9)], 2.6)),
                            (DARK_BROWN, F.band([(9.0, -1), (8.5, 9)], 2.6)),
                            (DARK_ORANGE, F.band([(-15.5, 9.2), (15.5, 9.2)], 1.1))] +
                           _back_belt(BLACK, 25.0, 27.4)),
    # a shieldmaiden's leather vest over her tunic, a fur trim, a belt with a horn's strap
    'vest': lambda: torso('09', 'Shieldmaiden\'s Leather Vest with Fur Trim',
                          _neck(DARK_ORANGE, TAN, 7.0) +
                          [(REDDISH_BROWN, [(-22, -1), (-6.5, -1), (-3.0, 12), (-5.0, 33), (-22, 33)]),
                           (REDDISH_BROWN, [(22, -1), (6.5, -1), (3.0, 12), (5.0, 33), (22, 33)]),
                           (TAN, F.band([(-6.8, -1), (-3.2, 12), (-5.2, 33)], 1.5)),
                           (TAN, F.band([(6.8, -1), (3.2, 12), (5.2, 33)], 1.5))] +
                          [(IRON, F.ellipse(-4.2 + 0.4 * k, 15 + 4 * k, 0.6, 0.6, 8)) for k in range(3)] +
                          _belt(DARK_BROWN, IRON, -11.0, 24.6, 27.2, False),
                          [(REDDISH_BROWN, F.rect(-22, -1, 22, 33)), (TAN, F.rect(-22, -1, 22, 2.6))] +
                          _back_belt(DARK_BROWN, 24.6, 27.2)),
    # the watchman's: a hooded cloak's front edges, a ring pin, a belt
    'watch': lambda: torso('10', 'Watchman\'s Cloak, Pin and Belt',
                           _cloak_front(DARK_RED, BLACK) + _neck(DARK_TAN, TAN, 6.0) +
                           _ring_brooch(-9.5, 5.5, IRON, DARK_BROWN, 2.3) + _belt(BLACK, IRON, 0.0),
                           _cloak_back(DARK_RED, BLACK)),
}
_MADE: dict = {}


def torso_of(key: str) -> str:
    if ('torso', key) not in _MADE:                 # by kind: the chief's torso and face share a key
        _MADE[('torso', key)] = TORSOS[key]()
    return _MADE[('torso', key)]


def stickers_of(key: str) -> tuple:
    """A torso design as two stickers of ours for a plain torso, (front, back): the share's Tested mark takes a film
    drawn for the model's own sheet where it refuses a print of ours (figprint.sticker)."""
    if ('sticker', key) not in _MADE:
        num = torso_of(key).split(' - ')[0].rsplit('-', 1)[1]
        title, front, back = _LAYERS[num]
        _MADE[('sticker', key)] = (F.sticker(f'viking-torso-{num}-front', f'Viking {title}, Front', front),
                                   F.sticker(f'viking-torso-{num}-back', f'Viking {title}, Back', back))
    return _MADE[('sticker', key)]


# -- the faces ------------------------------------------------------------------------------------------------------
# The face's picture: u the arc from the middle of the face (the viewer's right +), v down the head (4 to 17). The
# eyes at v 9.6, 4.1 either side; a moulded beard hides v from about 12.5 down, a helmet's rim v under about 7.
def _eyes(glint: bool = True, closed: bool = False, wide: float = 4.1, v: float = 9.6, white: bool = False) -> list:
    out = []
    for s in (-1, 1):
        if closed:                                                  # laughing: shut in creases
            out.append((BLACK, F.band([(s * wide - 1.2, v + 0.3), (s * wide, v - 0.6), (s * wide + 1.2, v + 0.3)],
                                      0.55)))
            continue
        if white:
            out.append((WHITE, F.ellipse(s * wide, v, 1.5, 1.2, 8)))
        out.append((BLACK, F.ellipse(s * wide, v, 0.8, 1.15, 8)))
        if glint:
            out.append((WHITE, F.ellipse(s * wide - 0.25, v - 0.45, 0.3, 0.3, 4)))
    return out


def _brows(colour: int, mood: str = 'stern', v: float = 7.7, w: float = 1.0) -> list:
    out = []
    for s in (-1, 1):
        # each brow one wedge, thick at its inner end: stern (the inner end low, a frown), raised, or level
        a, b = {'stern': ((6.6, v - 0.5), (2.0, v + 0.7)), 'raised': ((6.4, v + 0.1), (2.2, v - 0.6))}.get(
            mood, ((6.4, v + 0.4), (2.2, v + 0.1)))
        pts = [(s * a[0], a[1] - w * 0.35), (s * b[0], b[1] - w * 0.6), (s * b[0], b[1] + w * 0.5),
               (s * a[0], a[1] + w * 0.35)]
        out.append((colour, pts))
    if mood == 'stern':
        out.append((DARK_TAN, F.rect(-0.15, v - 0.2, 0.15, v + 1.3)))
    return out


def _mouth(kind: str) -> list:
    if kind == 'stern':
        return [(BLACK, F.band([(-2.6, 14.1), (0, 13.6), (2.6, 14.1)], 0.6))]
    if kind == 'grit':                                              # straining at the oar: teeth set
        return [(BLACK, F.rect(-3.0, 12.8, 3.0, 14.8)), (WHITE, F.rect(-2.6, 13.15, 2.6, 14.45)),
                (BLACK, F.rect(-2.6, 13.7, 2.6, 13.9))] + \
            [(BLACK, F.rect(u - 0.1, 13.15, u + 0.1, 14.45)) for u in (-1.3, 0, 1.3)]
    if kind == 'laugh':
        half = [(-3.4, 12.7), (3.4, 12.7)] + [(3.4 * math.cos(a), 12.7 + 2.9 * math.sin(a))
                                               for a in (math.pi * k / 10 for k in range(1, 10))]
        return [(BLACK, half), (WHITE, F.rect(-2.9, 12.9, 2.9, 13.7)),
                (DARK_RED, F.ellipse(0, 15.0, 1.9, 0.6, 8))]
    if kind == 'shout':
        return [(BLACK, F.ellipse(0, 14.0, 2.2, 1.9, 10)), (WHITE, F.rect(-1.8, 12.4, 1.8, 13.0)),
                (DARK_RED, F.ellipse(0, 15.2, 1.3, 0.55, 8))]
    if kind == 'lips':
        return [(DARK_RED, [(-2.4, 13.9), (-0.8, 13.3), (0, 13.5), (0.8, 13.3), (2.4, 13.9), (0, 14.7)]),
                (BLACK, F.band([(-2.3, 13.9), (2.3, 13.9)], 0.3))]
    return []


def _moustache(colour: int, braided: bool = True, shade: int | None = None) -> list:
    """A moustache over the mouth, its ends braided and hanging past the chin, tied."""
    top = [(-4.8, 13.2), (-2.6, 11.9), (0, 12.3), (2.6, 11.9), (4.8, 13.2), (2.8, 13.0), (0, 13.2), (-2.8, 13.0)]
    out = [(colour, top)]
    if braided:
        # each braid in plaits, a tie of the shade between them: straight segments, no edge crossing another
        for s in (-1, 1):
            u = s * 4.5
            for k, (v0, v1) in enumerate(((12.8, 14.6), (14.6, 15.0), (15.0, 16.6), (16.6, 17.0))):
                c = colour if k % 2 == 0 else (shade if shade is not None else BLACK)
                out.append((c, [(u - 0.75, v0), (u + 0.75, v0), (u + 0.65, v1), (u - 0.65, v1)]))
    return out


def _beard(colour: int, shade: int) -> list:
    """A printed beard round the jaw (for a face with no moulded one)."""
    jaw = [(-8.0, 11.2), (-6.0, 12.6), (-3.2, 14.9), (3.2, 14.9), (6.0, 12.6), (8.0, 11.2), (9.0, 17.5),
           (-9.0, 17.5)]
    return [(colour, jaw)] + [(shade, F.band([(u, 15.4), (u * 1.08, 17.4)], 0.35)) for u in (-5.5, -2.5, 0, 2.5, 5.5)]


def _scar(u: float = 4.4, colour: int = SAND_RED) -> list:
    a, b = (u - 1.4, 6.4), (u + 1.4, 12.6)
    out = [(colour, F.band([a, b], 0.55))]
    for t in (0.35, 0.65):
        c = (a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1]))
        out.append((colour, F.band([(c[0] - 0.75, c[1] + 0.3), (c[0] + 0.75, c[1] - 0.3)], 0.35)))
    return out


def _paint(colour: int = DBG) -> list:
    """A war-paint stripe across the eyes, ragged at its ends."""
    return [(colour, [(-9.5, 8.3), (-4, 8.0), (0, 8.4), (4, 8.0), (9.5, 8.3), (10.2, 9.6), (9.5, 11.1), (4, 10.9),
                      (0, 11.3), (-4, 10.9), (-9.5, 11.1), (-10.2, 9.6)])]


def _wrinkles() -> list:
    out = []
    for s in (-1, 1):
        for k in (-0.6, 0.6):
            out.append((DARK_TAN, F.band([(s * 5.6, 9.6 + k * 0.6), (s * 6.8, 9.6 + k * 1.5)], 0.3)))
        out.append((DARK_TAN, F.band([(s * 2.0, 11.6), (s * 3.2, 13.4)], 0.3)))
    return out + [(DARK_TAN, F.band([(-3.5, 5.6), (0, 5.3), (3.5, 5.6)], 0.3))]


def _freckles() -> list:
    return [(DARK_ORANGE, F.ellipse(s * u, v, 0.34, 0.34, 4)) for s in (-1, 1)
            for u, v in ((4.6, 11.6), (5.6, 12.1), (3.8, 12.3), (6.2, 11.2))]


def _lashes() -> list:
    return [(BLACK, F.band([(s * 4.6, 8.7), (s * 5.6, 8.2)], 0.35)) for s in (-1, 1)]


def face(name: str, title: str, layers: list) -> str:
    return F.register(f'bw-viking-face-{name}', '3626b', f'Minifig Head, Custom Print Viking {title}',
                      F.head_lines(layers))


# A face under a moulded beard has no mouth or beard of its own (a printed beard under a moulded one doubles it, the
# crew's audit); its twin for the same man where the moulded beard meets the loom has them printed.
_GRIT_LINES = [(DARK_TAN, F.band([(s * 3.8, 12.2), (s * 4.4, 14.6)], 0.3)) for s in (-1, 1)]
FACES = {
    # under moulded beards: brows, eyes, the marks of a life
    'brow': lambda: face('01', 'Stern Brows', _brows(DARK_BROWN) + _eyes()),
    'brow_red': lambda: face('02', 'Stern Red Brows', _brows(DARK_ORANGE) + _eyes()),
    'brow_black': lambda: face('03', 'Stern Black Brows, Paint under the Eyes', _brows(BLACK) + _eyes() +
                               [(DBG, F.band([(s * 5.6, 11.0), (s * 2.6, 11.0)], 0.8)) for s in (-1, 1)]),
    'scar': lambda: face('04', 'Scarred, Stern', _brows(BLACK) + _eyes() + _scar()),
    'weathered': lambda: face('05', 'Weathered', _brows(DARK_BROWN, 'level', w=1.2) + _eyes() + _wrinkles()),
    'weathered_grey': lambda: face('06', 'Weathered, Grey Brows', _brows(LBG, 'level', w=1.2) + _eyes() +
                                   _wrinkles()),
    'brow_red_scar': lambda: face('07', 'Red Brows and a Scar', _brows(DARK_ORANGE) + _eyes() + _scar(-4.4)),
    'chief': lambda: face('08', 'Chieftain, Scarred and Weathered', _brows(DARK_BROWN, w=1.2) + _eyes() + _scar(-4.4) +
                          _wrinkles()),
    'watch': lambda: face('09', 'Watchful, Scarred', _brows(DARK_BROWN, 'level') + _eyes() + _scar(4.6, DARK_TAN) +
                          _wrinkles()),
    # their twins, and the faces of the beardless and the bare-chinned
    'weathered_beard': lambda: face('10', 'Weathered, Beard and Braided Moustache',
                                    _brows(DARK_BROWN, 'level', w=1.2) + _eyes() + _wrinkles() +
                                    _beard(DARK_BROWN, BLACK) + _moustache(DARK_BROWN)),
    'stern_red': lambda: face('11', 'Stern, Red Braided Moustache and Beard', _brows(DARK_ORANGE) + _eyes() +
                              _beard(DARK_ORANGE, REDDISH_BROWN) + _moustache(DARK_ORANGE, shade=REDDISH_BROWN)),
    'scar_beard': lambda: face('12', 'Scarred, Beard and Braided Moustache', _brows(DARK_BROWN) + _eyes() +
                               _scar() + _beard(DARK_BROWN, BLACK) + _moustache(DARK_BROWN)),
    'old_beard': lambda: face('13', 'Weathered, Grey Beard', _brows(LBG, 'level', w=1.2) + _eyes() + _wrinkles() +
                              _beard(LBG, DBG) + _moustache(LBG, False)),
    'stern_black': lambda: face('14', 'Stern, Black Beard and Braided Moustache', _brows(BLACK) + _eyes() +
                                _beard(BLACK, DBG) + _moustache(BLACK, shade=DBG)),
    'paint': lambda: face('15', 'War-Paint Stripe, Teeth Set', _brows(BLACK) + _paint() + _eyes(white=True) +
                          _mouth('grit')),
    'grit': lambda: face('16', 'Straining at the Oar', _brows(REDDISH_BROWN) + _eyes() + _mouth('grit') + _GRIT_LINES),
    'grit_beard': lambda: face('17', 'Straining, Blond Beard', _brows(DARK_TAN) + _eyes() +
                               _beard(TAN, DARK_TAN) + _mouth('grit')),
    'laugh': lambda: face('18', 'Laughing, Red Braided Moustache', _brows(DARK_ORANGE, 'raised') +
                          _eyes(closed=True) + _mouth('laugh') + _moustache(DARK_ORANGE, shade=REDDISH_BROWN)),
    'young': lambda: face('19', 'Young, Determined', _brows(NOUGAT, 'level') + _eyes() + _mouth('stern') +
                          [(DARK_TAN, F.band([(-1.2, 15.6), (1.2, 15.6)], 0.3))]),
    'stern_dark': lambda: face('20', 'Stern, Black Braided Moustache', _brows(BLACK) + _eyes() + _mouth('stern') +
                               _moustache(BLACK, shade=DBG)),
    'maiden_grit': lambda: face('21', 'Shieldmaiden, Freckles and Scar', _brows(DARK_BROWN, 'stern', w=0.7) +
                                _eyes() + _lashes() + _freckles() + _scar(-5.2) + _mouth('grit')),
    'maiden_shout': lambda: face('22', 'Shieldmaiden Calling, War Paint', _brows(DARK_ORANGE, 'raised', w=0.7) +
                                 [(DARK_RED, F.band([(s * 4.1, 10.6), (s * 4.3, 13.0)], 1.0)) for s in (-1, 1)] +
                                 _eyes() + _lashes() + _mouth('shout')),
}


def face_of(key: str) -> str:
    if ('face', key) not in _MADE:
        _MADE[('face', key)] = FACES[key]()
    return _MADE[('face', key)]


# -- the seventeen --------------------------------------------------------------------------------------------------
PLAIN_LEGS = ('3815b', '3816c', '3817c')
CELTIC = ('3815bp0b', '3816cp0b', '3817cp0b')          # silver Celtic hem, knee wrappings
FUR_HEM = ('3815bp0d', '3816cp0d', '3817cp0d')         # a tan tunic's fur hem, knee wrappings


def fig(job, head, beard, torso, colour, face_key, legs=(PLAIN_LEGS, DARK_BROWN), arms=None, raise_=(30, 30),
        cape=None, collar=None, alt=None) -> dict:
    return {'job': job, 'head': head, 'beard': beard, 'torso': (torso, colour), 'arms': arms or colour,
            'legs': legs, 'face': face_key, 'raise': raise_, 'cape': cape, 'collar': collar, 'alt': alt}


# The share's Tested mark refuses a print drawn here: "made here, not a real element" (src/assembly/tested.gd's
# parts test), and owner_publish publishes only a Tested model. So the seventeen wear the library's Viking prints,
# each figure its own torso print in its own colour and its own face (LIBRARY); the drawn prints above stay for the
# day a print of ours can be shipped (a sticker on a plain torso passes the mark, a face cannot be one).
DRAWN = False
# job -> (torso: a library print, or STICKERED: a plain torso with a design of ours as its stickers; face, the face
# where a moulded beard is left off at the loom). Torsos only Viking and early-medieval prints (the lead, lineup2):
# Viking armour and leather, chain and scale mail, studded leather, fur, the fur stole and the fur cloak. Faces
# stern, straining, scarred or war-painted, one laughing; no lipstick, no freckled grins. A face ending '@180' is a
# two-sided head turned round, its other face to the front (as builders show a head's second face).
STICKERED = 'stickers'
LIBRARY = {
    'rower: the old hand': ('973p2p', '3626bp0f', '3626bp4g'),           # Viking armour; angry brows, tense mouth
    'rower: red beard': ('973p4i', '3626bp4c', '3626bp42'),              # studded leather; frown
    'rower: the scarred one': ('973pf2', '3626bpq2', '3626bpq2'),        # chain mail and straps; the scar
    'rower: shieldmaiden': (STICKERED, '3626cpna@180', '3626cpna@180'),  # apron dress; her scowl
    'rower: war paint': (STICKERED, '3626bpac', '3626bpac'),             # quilted jerkin; tribal paint, frown
    'rower: the laughing one': ('973pdg1', '3626bp80', '3626bp80'),      # fur; beard, laughing
    'rower: grey beard': ('973p41', '3626bp0a', '3626bp0a'),             # scale mail; grey beard, angry
    'rower: straining': (STICKERED, '3626bp3r', '3626bp3r'),             # shield strap; frowning, stubble
    'rower: grey-streaked beard': ('973pf2', '3626bpsr', '3626bpsr'),    # chain mail; stern grey brows, cheek lines
    'rower: the young one': (STICKERED, '3626cp08', '3626cp08'),         # belted tunic, seax; stern brows
    'rower: braided moustache': ('973phd', '3626bp45', '3626bp43'),      # fur stole, gold buckles
    'rower: blond beard': ('973p2r', '3626bp8l', '3626bp8l'),            # fur cloak; beard, open mouth
    'rower: the quiet one': ('973p2p', '3626bp3q', '3626bp3q'),          # Viking armour; droopy moustache
    'rower: dark braids': (STICKERED, '3626bp3n', '3626bp3n'),           # tunic over mail; black moustache
    'lookout at the prow': (STICKERED, '3626cpx8@180', '3626cpx8@180'),  # leather vest; shouting, teeth set
    'steersman': (STICKERED, '3626bp4l', '3626bp4l'),                    # the chief's cloak; goatee, bushy brows
    'watchman': ('973p2q', '3626bp8e', '3626bp8e'),                      # Viking leather and cloak; scowl
}


def realised(f: dict) -> dict:
    """The figure with its prints: torso and face as part ids (the library's unless DRAWN), a stickered torso's
    stickers (front, back) and whether its face is turned round."""
    out = dict(f)
    t, c = f['torso']
    out['stickers'] = ()
    out['face_turned'] = False
    if DRAWN:
        out['torso'] = (torso_of(t) if t in TORSOS else t, c)
        out['face'] = face_of(f['face']) if f['face'] in FACES else f['face']
    else:
        torso, face, bare = LIBRARY[f['job']]
        if torso == STICKERED:
            out['torso'] = ('973', c)
            out['stickers'] = stickers_of(t)
        else:
            out['torso'] = (torso, c)
        face = bare if f.get('_bare') else face
        out['face'], out['face_turned'] = face.split('@')[0], face.endswith('@180')
    if f.get('alt'):
        alt = {**f, 'alt': None, **f['alt']}
        alt['_bare'] = 'beard' in f['alt'] and f['alt']['beard'] is None and f['beard'] is not None
        out['alt'] = realised(alt)
    return out


HELM = ('53450', IRON)
# The rowers, in the order they take the oars (starboard from the bow, then port). About half helmeted; the rest
# bare-headed with long hair or braids. alt: the same person where a moulded beard or a helmet meets the loom.
# The lead's lineup2 rules: legs dark (dark brown, black; the Celtic hem's knee wrappings only on those: under the
# render's light reddish brown legs read orange, dark tan tan, dark bluish grey white); hair and beards dark brown,
# black, dark tan, tan, light bluish grey and white for the old, at most three dark orange; arms the tunic's colour;
# tunics dyed wool (dark blue, sand blue, dark bluish grey, reddish brown, dark brown), at most two undyed tan.
ROWERS = [
    fig('rower: the old hand', HELM, ('60749', DARK_BROWN), 'brooch', REDDISH_BROWN, 'weathered',
        legs=(CELTIC, DARK_BROWN), alt={'beard': None, 'face': 'weathered_beard'}),
    fig('rower: red beard', ('21269', DARK_BROWN), ('93223', DARK_ORANGE), 'tunic', DARK_BROWN, 'brow_red',
        legs=(PLAIN_LEGS, BLACK), alt={'beard': None, 'face': 'stern_red'}),
    fig('rower: the scarred one', HELM, ('15501', DBG), 'strap', DBG, 'scar',
        legs=(PLAIN_LEGS, DARK_BROWN), alt={'beard': None, 'face': 'scar_beard'}),
    fig('rower: shieldmaiden', ('2640', DARK_TAN), None, 'apron', DARK_RED, 'maiden_grit',
        legs=(PLAIN_LEGS, DARK_BROWN)),
    fig('rower: war paint', HELM, None, 'jerkin', REDDISH_BROWN, 'paint', legs=(PLAIN_LEGS, BLACK),
        alt={'head': ('36762', BLACK)}),
    # the library's dark brown fur on black: on dark tan it read cream (the lead, lineup3), on dark brown it does not
    # show, on reddish brown it read orange (lineup2's caveman), and the white fur print is a white chest
    fig('rower: the laughing one', ('36806', BLACK), None, 'fur', BLACK, 'laugh',
        legs=(PLAIN_LEGS, DARK_BROWN)),
    fig('rower: grey beard', ('53450', SILVER), ('10052', LBG), 'tunic', DBG, 'weathered_grey',
        legs=(PLAIN_LEGS, BLACK), alt={'beard': None, 'face': 'old_beard'}),
    fig('rower: straining', ('20595', DARK_BROWN), None, 'strap', DARK_BLUE, 'grit', legs=(PLAIN_LEGS, DARK_BROWN)),
    fig('rower: grey-streaked beard', HELM, ('15501', DBG), 'mail', REDDISH_BROWN, 'brow_black',
        legs=(PLAIN_LEGS, DARK_BROWN), alt={'beard': None, 'face': 'stern_black'}),
    fig('rower: the young one', ('21269', DARK_TAN), None, 'tunic', DARK_BLUE, 'young', legs=(PLAIN_LEGS, BLACK)),
    fig('rower: braided moustache', ('53450', SILVER), ('2676', WHITE), 'fur', DBG, 'brow_red_scar',
        legs=(PLAIN_LEGS, DARK_BROWN), alt={'beard': None, 'face': 'stern_red', 'head': ('36806', BLACK)}),
    fig('rower: blond beard', ('36762', TAN), None, 'strap', DARK_BLUE, 'grit_beard', legs=(PLAIN_LEGS, DARK_BROWN)),
    fig('rower: the quiet one', HELM, ('93223', DARK_TAN), 'jerkin', REDDISH_BROWN, 'brow',
        legs=(PLAIN_LEGS, BLACK), alt={'beard': None, 'face': 'scar_beard'}),
    fig('rower: dark braids', ('36806', BLACK), None, 'mail', DARK_BROWN, 'stern_dark', legs=(PLAIN_LEGS, BLACK)),
]
# The lookout at the prow (the second shieldmaiden), her arm out ahead (raised to 100 it read as a hand sign) and
# calling; her hair braided (the black braids 41614, 1988 and 53126 left a 6 or 7 plate seam beside her at the prow,
# signalbox.seams; 3201 none). The steersman, the chieftain, at the tiller: his fur cloak, brooches, the finest
# helmet; the watchman on the headland, cloaked, a spear, by the beacon.
LOOKOUT = fig('lookout at the prow', ('3201', DARK_BROWN), None, 'vest', DARK_BLUE, 'maiden_shout',
              legs=(CELTIC, DARK_BROWN), raise_=(30, 75))
# the chieftain: the one dark helmet aboard, the cape over his shoulders (the five-braided beard 60749 passes into it
# by 1.7 LDU: a rounded black one), the richest tunic (dyed blue under his cloak's red edges, mail, a fur collar, gold
# brooches and their chain)
STEERSMAN = fig('steersman', ('53450', TITANIUM), ('10052', BLACK), 'chief', DARK_BLUE, 'chief',
                legs=(CELTIC, BLACK), raise_=(35, 60), cape=DARK_RED)
WATCHMAN = fig('watchman', HELM, ('93223', LBG), 'watch', DARK_BROWN, 'watch',
               legs=(PLAIN_LEGS, DARK_BROWN), raise_=(20, 15), cape=DARK_RED)
ALL = ROWERS + [LOOKOUT, STEERSMAN, WATCHMAN]
