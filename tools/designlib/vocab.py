"""vocab: how many different part shapes a design uses, by family, against real sets of its size.

ideas20's Monkey Onsen (2,334 parts) used 70 different shapes where real sets of that size use about 262
(check_design's own measure: distinct part numbers, figures' bodies and stickers left out), and blind judges
ranked it 7/6/8 of 8 for "rougher", "simpler", "generic". The generator's vocabulary is the ceiling. This
measures it: the shapes a model uses in each part family (SNOT brackets, jumpers, clips and bars, curved slopes,
arches, foliage, ...) beside the median real set of the same size, and the parts real sets lean on that the
model never places.

    python3 tools/designlib/vocab.py model FILE.ldr               a model's shapes by family
    python3 tools/designlib/vocab.py compare FILE.ldr [--lo N --hi N] [--json OUT]
                                                                 against real sets of N..N parts

Real sets come from two places: the Official Model Repository's LDraw files (vendor/omr/files, by theme
from vendor/omr/index.json) and Rebrickable's set inventories (vendor/rebrickable), both for the themes whose
sets an Ideas entry stands beside: Modular Buildings, LEGO Ideas, Icons and Creator Expert.
"""
from __future__ import annotations

import argparse
import csv
import gzip
import io
import json
import re
import statistics
import sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CATALOGUE = ROOT / 'assets' / 'generated' / 'catalogue.json'
OMR = ROOT / 'vendor' / 'omr'
REBRICKABLE = ROOT / 'vendor' / 'rebrickable'
THEMES = ('Modular Buildings', 'LEGO Ideas', 'Icons', 'Creator Expert')
REBRICKABLE_THEMES = {155, 576, 721, 673}          # their ids in Rebrickable's themes.csv (subthemes included)

# A part's family, from its name (LDraw's or Rebrickable's: the rules read both) and the catalogue's category.
# First match wins, so the specific families come before the plain ones they would otherwise fall in.
FAMILY_RULES: list[tuple[str, str]] = [
    ('printed', r'\b(Pattern|Print|Sticker)\b'),
    ('snot_bracket', r'\bBracket\b'),
    ('snot_brick', r'\bStuds? on\b|\bwith Headlight\b|\bErling\b'),
    ('jumper', r'\bJumper\b|with (Groove with )?1 (Centre |Center )?Stud\b|with\s+1 Stud\b|Studs Offset|'
               r'Plate 1 x 4 with Two Studs|1 Stud with Groove'),
    ('clip', r'\bClip\b'),
    ('bar', r'^Bar\b|\bwith Bar\b|Bar Holder|\bLightsaber\b|\bAntenna\b|\bWhip\b|Bar \d+L'),
    ('handle_rail', r'\bwith (Horizontal |Vertical )?Handle\b|\bDoor Rail\b|\bwith Rail\b|\bwith Ladder\b|'
                    r'\bwith Ring\b|Handle on'),
    ('technic', r'^Technic\b'),
    ('hinge', r'\bHinge\b'),
    ('plant', r'^Plant\b|\bLeaves\b|\bFlower\b|\bPetals\b|\bBamboo\b|\bVine\b|\bStem\b|\bPalm\b'),
    ('tooth_modified', r'\bTooth\b|\bTeeth\b|\bRounded End\b|\bwith Tabs\b|\bwith Bow\b|\bSpike\b|\bFin\b'),
    ('rock', r'^Rock\b'),
    ('window_door', r'^(Window|Door|Glass|Windscreen)\b|\bShutter\b|\bPane\b'),
    ('panel', r'^Panel\b'),
    ('fence_ladder', r'^(Fence|Ladder|Staircase|Stairs|Support|Railing)\b|\bFence\b|\bSpindled\b|\bBalustrade\b'),
    ('arch', r'^Arch\b|\bArch\b|with Curved Top|Bow\b'),
    ('curved_slope', r'\bCurved\b|\bBrick Curved\b|\bMacaroni\b'),
    ('cheese', r'Slope( Brick)? 31\b.*0\.667|Slope( Brick)? 30\b.*0\.667|Cheese|Sloped 30.*2/3|'
               r'Slope( Brick)? 50\b.*0\.667'),
    ('slope_inverted', r'^Slope.*Inverted|Sloped.*Inverted|Slope Inverted'),
    ('slope', r'^Slope\b|^Brick Sloped\b|^Wedge'),
    ('wedge', r'\bWedge\b|^Wing\b'),
    ('wheel', r'^(Wheel|Tyre|Tire|Car Steering|Train Wheel)\b'),
    ('round', r'\bRound\b|\bCylinder\b|\bCone\b|^Dish\b|\bDome\b|\bQuarter\b|\bSemicircle\b|\bCircle\b|'
              r'\bCorner Round\b|^Plate Round|^Tile Round|^Brick Round'),
    ('masonry_texture', r'\bEmbossed\b|\bMasonry\b|\bLog\b|\bPalisade\b|^Brick.*\bGrille\b|\bProfile\b|'
                        r'\bwith Groove\b(?=.*Brick)|Brick.*Bottom Tube'),
    ('tile_grille', r'^Tile.*Grille'),
    ('tile', r'^Tile( Special)? +\d+ x +\d+( with Groove| with Bottom Groove)?$|^Tile +\d+ x +\d+$'),
    ('tile_modified', r'^Tile\b'),
    ('plate', r'^Plate +\d+ x +\d+( with Solid Stud)?$'),
    ('plate_modified', r'^Plate\b'),
    ('brick', r'^Brick +\d+ x +\d+( x +[\d.]+)?( without Understud| without Bottom Tube)?$'),
    ('brick_modified', r'^Brick\b'),
]
CATEGORY_FAMILY = {
    'Bracket': 'snot_bracket', 'Hinge': 'hinge', 'Technic': 'technic', 'Plant': 'plant', 'Rock': 'rock',
    'Window': 'window_door', 'Door': 'window_door', 'Glass': 'window_door', 'Windscreen': 'window_door',
    'Panel': 'panel', 'Fence': 'fence_ladder', 'Ladder': 'fence_ladder', 'Staircase': 'fence_ladder',
    'Support': 'fence_ladder', 'Arch': 'arch', 'Bar': 'bar', 'Antenna': 'bar', 'Container': 'container',
    'Minifig Accessory': 'accessory', 'Figure Accessory': 'accessory', 'Animal': 'animal',
    'Baseplate': 'baseplate', 'Turntable': 'turntable', 'Dish': 'round', 'Cylinder': 'round', 'Cone': 'round',
    'Sphere': 'round', 'Wedge': 'wedge', 'Roadsign': 'sign', 'Flag': 'sign', 'Tap': 'accessory',
}
# Rebrickable part categories that are not LDraw's names (its part_cat_id): only those the rules cannot read.
REBRICKABLE_CATEGORY = {7: 'container', 27: 'accessory', 28: 'plant', 33: 'rock', 16: 'window_door',
                        24: 'accessory', 13: 'animal', 32: 'bar', 46: 'technic', 53: 'technic', 12: 'technic'}
# What a figure is made of (checked as check_design's Minifig.is_body_part leaves them out) and what is not a shape.
SKIP_CATEGORIES = {'Minifig', 'Minifig Head', 'Minifig Headwear', 'Minifig Neckwear', 'Minifig Hipwear',
                   'Minifig Footwear', 'Minifig Upper', 'Minifig Lower', 'Minifig Torso', 'Minifig Leg',
                   'Sticker', 'Sticker Shortcut', 'Figure'}
SKIP_NAMES = re.compile(r'^(Minifig|Sticker)\b')
# What each family is, in a few words (the report's rows).
FAMILY_WORDS = {
    'snot_bracket': 'brackets (studs turned sideways)', 'snot_brick': 'bricks with side studs, headlights',
    'jumper': 'jumpers and offset plates', 'clip': 'clips', 'bar': 'bars, bar holders, antennas',
    'handle_rail': 'plates/tiles with handles, rails', 'technic': 'Technic pins, axles, bricks',
    'hinge': 'hinges', 'plant': 'foliage, flowers, stems', 'tooth_modified': 'teeth, tabs, rounded ends',
    'rock': 'rock pieces', 'window_door': 'windows, doors, panes, shutters', 'panel': 'panels',
    'fence_ladder': 'fences, ladders, stairs, supports', 'arch': 'arches', 'curved_slope': 'curved slopes',
    'cheese': 'cheese slopes', 'slope_inverted': 'inverted slopes', 'slope': 'slopes', 'wedge': 'wedges',
    'round': 'round parts, dishes, cones', 'masonry_texture': 'masonry, logs, grille bricks',
    'tile_grille': 'grille tiles', 'tile': 'plain tiles', 'tile_modified': 'modified tiles',
    'plate': 'plain plates', 'plate_modified': 'modified plates', 'brick': 'plain bricks',
    'brick_modified': 'modified bricks', 'printed': 'printed parts', 'container': 'barrels, crates, boxes',
    'accessory': 'utensils, tools, food', 'animal': 'animals', 'baseplate': 'baseplates',
    'turntable': 'turntables', 'sign': 'signs, flags', 'other': 'other',
}

_CAT: dict | None = None


def catalogue() -> dict:
    global _CAT
    if _CAT is None:
        _CAT = {p['id']: p for p in json.load(open(CATALOGUE))['parts']}
    return _CAT


def resolve(part: str) -> str:
    """LDraw's current number for a part: a moved part's new number (3794 is 3794a now)."""
    cat = catalogue()
    seen = 0
    while part in cat and cat[part].get('moved_to') and seen < 5:
        part = cat[part]['moved_to']
        seen += 1
    return part


def _name(text: str) -> str:
    return re.sub(r'\s+', ' ', text.lstrip('~=_')).strip()


def family_of(name: str, category: str = '') -> str:
    """A part's family from its name (LDraw's or Rebrickable's) and the catalogue's category."""
    name = _name(name)
    for fam, rule in FAMILY_RULES:
        if re.search(rule, name):
            return fam
    return CATEGORY_FAMILY.get(category, 'other')


def skipped(part: str) -> bool:
    """A figure's body part or a sticker: left out of every count, as check_design leaves them out."""
    p = catalogue().get(part)
    if p is None:
        return False
    cat = p.get('category', '')
    if cat in ('Minifig Accessory', 'Figure Accessory'):
        return False
    return cat in SKIP_CATEGORIES or bool(SKIP_NAMES.search(_name(p.get('name', ''))))


def family(part: str) -> str:
    p = catalogue().get(part)
    if p is None:
        return 'other'
    return family_of(p.get('name', ''), p.get('category', ''))


# -- reading models ------------------------------------------------------------------------------------------------

def read_ldraw(path: str | Path) -> list[str]:
    """The part numbers of an LDraw file, one per placement, its sub-models (an MPD's FILE blocks) flattened."""
    text = Path(path).read_text(encoding='utf-8', errors='replace')
    blocks: dict[str, list[str]] = {}
    order: list[str] = []
    cur = None
    for line in text.splitlines():
        f = line.split()
        if len(f) >= 3 and f[0] == '0' and f[1].upper() == 'FILE':
            cur = ' '.join(f[2:]).lower()
            blocks[cur] = []
            order.append(cur)
            continue
        if cur is None:
            cur = '__main__'
            blocks[cur] = []
            order.append(cur)
        if len(f) >= 15 and f[0] == '1':
            blocks[cur].append(' '.join(f[14:]).lower().replace('\\', '/'))
    memo: dict[str, Counter] = {}

    def expand(name: str, depth: int = 0) -> Counter:
        if name in memo:
            return memo[name]
        out: Counter = Counter()
        if depth > 30:
            return out
        for ref in blocks.get(name, []):
            if ref in blocks:
                out.update(expand(ref, depth + 1))
            elif ref.endswith('.dat'):
                part = ref.rsplit('/', 1)[-1][:-4]
                if part in catalogue():          # a primitive (stud, 4-4cyli) drawn inline is not a part
                    out[part] += 1
        memo[name] = out
        return out

    counts = expand(order[0]) if order else Counter()
    ids: list[str] = []
    for part, n in counts.items():
        ids.extend([resolve(part)] * n)
    return ids


def measure(ids: list[str], families: dict | None = None) -> dict:
    """A part list's counts: parts and shapes (figures' bodies and stickers out), and per family the shapes and
    parts. families maps a part to its family where the catalogue cannot (a Rebrickable number)."""
    kept = [p for p in ids if not skipped(p)]
    fam = families or {}
    by: dict[str, Counter] = defaultdict(Counter)
    for p in kept:
        by[fam.get(p) or family(p)][p] += 1
    return {'parts': len(kept), 'shapes': len(set(kept)),
            'families': {f: {'shapes': len(c), 'parts': sum(c.values()), 'ids': dict(c)} for f, c in by.items()}}


# -- real sets ------------------------------------------------------------------------------------------------------

def omr_sets(lo: int, hi: int) -> list[dict]:
    """The OMR's LDraw files of the themes, lo..hi parts (figures' bodies and stickers out): {number, name, theme,
    source, ids}."""
    index = json.loads((OMR / 'index.json').read_text())
    out = []
    for row in index:
        if not any(t in row['theme'] for t in THEMES):
            continue
        f = OMR / 'files' / f"{row['number']}.mpd"
        if not f.exists():
            continue
        ids = [p for p in read_ldraw(f) if not skipped(p)]
        if lo <= len(ids) <= hi:
            out.append({'number': row['number'], 'name': row['name'], 'theme': row['theme'], 'source': 'omr',
                        'ids': ids})
    return out


def _csv(table: str) -> list[dict]:
    with gzip.open(REBRICKABLE / f'{table}.csv.gz', 'rb') as raw:
        return list(csv.DictReader(io.TextIOWrapper(raw, encoding='utf-8', newline='')))


def rebrickable_sets(lo: int, hi: int) -> tuple[list[dict], dict]:
    """Rebrickable's inventories of the themes' sets of lo..hi parts (its own count), first version, spares out:
    ({number, name, theme, source, ids}, {part: family} for numbers the catalogue lacks)."""
    themes = {int(r['id']): (int(r['parent_id']) if r['parent_id'] else 0, r['name']) for r in _csv('themes')}

    def top(t: int) -> int | None:
        while t:
            if t in REBRICKABLE_THEMES:
                return t
            t = themes.get(t, (0, ''))[0]
        return None
    sets = {}
    for r in _csv('sets'):
        t = top(int(r['theme_id']))
        if t is not None and lo <= int(r['num_parts']) <= hi:
            sets[r['set_num']] = {'number': r['set_num'], 'name': r['name'], 'theme': themes[t][1],
                                  'source': 'rebrickable', 'ids': []}
    inv = {}
    for r in _csv('inventories'):
        if r['set_num'] in sets and (r['set_num'] not in inv or int(r['version']) < inv[r['set_num']][1]):
            inv[r['set_num']] = (r['id'], int(r['version']))
    by_inv = {v[0]: k for k, v in inv.items()}
    names = {r['part_num']: (r['name'], int(r['part_cat_id'] or 0)) for r in _csv('parts')}
    cat = catalogue()
    fams: dict[str, str] = {}
    for r in _csv('inventory_parts'):
        s = by_inv.get(r['inventory_id'])
        if s is None or r['is_spare'] == 'True':
            continue
        pn = r['part_num']
        part = resolve(pn) if pn in cat else pn
        if part not in cat and part not in fams:
            name, pc = names.get(pn, ('', 0))
            f = family_of(name)
            if f == 'other':
                f = REBRICKABLE_CATEGORY.get(pc, 'other')
            if re.search(r'pr\d|pat\d', pn):
                f = 'printed'
            fams[part] = f
        if part in cat and skipped(part):
            continue
        sets[s]['ids'].extend([part] * int(r['quantity']))
    return [s for s in sets.values() if s['ids']], fams


# Sets of these themes that are a vehicle, a figure or an object, not a building or a scene: an Ideas scene stands
# beside the rest (--scenes).
NOT_SCENES = re.compile(
    r'Bus\b|Ford|Aston|Locomotive|Maersk|Wright Flyer|Beetle|Saturn|Shuttle|Truck|Camper|Time Machine|Optimus|'
    r'Defender|Concorde|Lamborghini|Soundwave|Aircraft|Pinball|Airliner|Jaguar|Puppy|Enterprise|Voltron|'
    r'Typewriter|Starry Night|Jazz|Table Football|Cat\b|ECTO|Ferris|Mixer|Ship|Car\b|Porsche|Ferrari|Bugatti|'
    r'Mustang|Mini Cooper|Ghostbusters|Motorcycle|Plane|Train|Rocket|Lunar|Piano|Globe|Camera|Bike|Orchid|'
    r'Bonsai|Bouquet|Mech|Robot|Helicopter|Submarine|Bricksy|Boat', re.I)


def real_sets(lo: int, hi: int, scenes: bool = False) -> tuple[list[dict], dict]:
    """Both sources; a set in both is counted once, from its LDraw file (it says where each part sits).
    scenes: buildings and scenes only."""
    omr = omr_sets(lo, hi)
    reb, fams = rebrickable_sets(lo, hi)
    have = {s['number'] for s in omr}
    out = omr + [s for s in reb if s['number'] not in have]
    if scenes:
        out = [s for s in out if not NOT_SCENES.search(s['name'])]
    return out, fams


# -- the report -----------------------------------------------------------------------------------------------------

def compare(model_ids: list[str], lo: int, hi: int, scenes: bool = False) -> dict:
    """The model beside the real sets: per family the median real set's shapes, the share of sets using the family,
    the model's shapes; and the parts real sets use most (by share of sets) that the model never places."""
    sets, fams = real_sets(lo, hi, scenes)
    real = [measure(s['ids'], fams) for s in sets]
    mine = measure(model_ids)
    all_f = sorted({f for r in real for f in r['families']} | set(mine['families']))
    rows = []
    for f in all_f:
        vals = [r['families'].get(f, {}).get('shapes', 0) for r in real]
        rows.append({'family': f, 'words': FAMILY_WORDS.get(f, f), 'real_median': statistics.median(vals),
                     'real_used': sum(1 for v in vals if v) / max(1, len(vals)),
                     'real_parts_median': statistics.median(r['families'].get(f, {}).get('parts', 0) for r in real),
                     'model': mine['families'].get(f, {}).get('shapes', 0),
                     'model_parts': mine['families'].get(f, {}).get('parts', 0)})
    rows.sort(key=lambda r: -(r['real_median'] - r['model']))
    used = Counter()
    for s in sets:
        for p in set(s['ids']):
            used[p] += 1
    have = set(model_ids)
    missing = [{'part': p, 'family': fams.get(p) or family(p), 'name': catalogue().get(p, {}).get('name', ''),
                'sets': n / len(sets)} for p, n in used.most_common() if p not in have and not skipped(p)]
    return {'sets': [{'number': s['number'], 'name': s['name'], 'theme': s['theme'], 'source': s['source'],
                      'parts': r['parts'], 'shapes': r['shapes']} for s, r in zip(sets, real)],
            'real_shapes_median': statistics.median(r['shapes'] for r in real) if real else 0,
            'model': {'parts': mine['parts'], 'shapes': mine['shapes']}, 'families': rows, 'missing': missing}


def _print_model(ids: list[str]) -> None:
    m = measure(ids)
    print(f"{m['parts']} parts, {m['shapes']} different shapes")
    for f, v in sorted(m['families'].items(), key=lambda kv: -kv[1]['shapes']):
        print(f"  {f:16s} {v['shapes']:4d} shapes {v['parts']:6d} parts   {FAMILY_WORDS.get(f, f)}")


def _print_compare(c: dict, lo: int, hi: int) -> None:
    print(f"{len(c['sets'])} real sets of {lo}-{hi} parts (Modular, Ideas, Icons, Creator Expert): median "
          f"{c['real_shapes_median']} different shapes")
    print(f"model: {c['model']['parts']} parts, {c['model']['shapes']} different shapes")
    print(f"  {'family':16s} {'real':>6s} {'used':>5s} {'model':>6s}   what")
    for r in c['families']:
        print(f"  {r['family']:16s} {r['real_median']:6.1f} {r['real_used']:5.0%} {r['model']:6d}   {r['words']}")
    print('parts most real sets use that the model never places, by family (share of sets using each):')
    by: dict[str, list] = defaultdict(list)
    for r in c['missing']:
        if r['sets'] >= 0.25:
            by[r['family']].append(r)
    for f in sorted(by, key=lambda f: -sum(r['sets'] for r in by[f])):
        print(f"  {f} ({FAMILY_WORDS.get(f, f)}): {len(by[f])} parts in a quarter of the sets or more")
        for r in by[f][:8]:
            print(f"    {r['sets']:4.0%} {r['part']:10s} {r['name']}")


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    sub = ap.add_subparsers(dest='cmd', required=True)
    a = sub.add_parser('model')
    a.add_argument('file')
    b = sub.add_parser('compare')
    b.add_argument('file')
    b.add_argument('--lo', type=int, default=1500)
    b.add_argument('--hi', type=int, default=2500)
    b.add_argument('--json', default='')
    b.add_argument('--scenes', action='store_true', help='buildings and scenes only (no vehicles or objects)')
    args = ap.parse_args(argv)
    ids = read_ldraw(args.file)
    if args.cmd == 'model':
        _print_model(ids)
        return 0
    c = compare(ids, args.lo, args.hi, args.scenes)
    _print_compare(c, args.lo, args.hi)
    if args.json:
        Path(args.json).write_text(json.dumps(c, indent=1))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
