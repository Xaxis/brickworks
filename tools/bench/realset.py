#!/usr/bin/env python3
"""A blind test against real LEGO® sets: our designer and the set's, given the same brief.

    python3 tools/bench/realset.py sample [--which tune|proof] [--first N] [--show]
    python3 tools/bench/realset.py run --which tune --arm m32 [--checkout DIR]
                                   [--first N | --subjects N,N] [--jobs 2] [--date D]
                                   [--timeout S] [--software] [--audit-later]
    heavy python3 tools/bench/realset.py audit --which tune --arm m32 [--date D]
    python3 tools/bench/realset.py calibrate [--which tune] [--jobs 2] [--software]
    python3 tools/bench/realset.py report --which proof --arm m32 [--date D] [--first N]
    python3 tools/bench/realset.py compare --which proof --arms m32,mine [--dates D1,D2]
                                       [--first N] [--jobs 2]
    heavy python3 tools/bench/realset.py reach --which proof --arm m32 [--date D]
    python3 tools/bench/realset.py judge --arm m32 [--date D] [--per-order 4] [--into twin]
    python3 tools/bench/realset.py screen --label lev=ARM[@D] --label base=ARM[@D][+ARM@D]
                                       [--base base] [--draw 16] [--out FILE.txt]
    python3 tools/bench/realset.py pair --label lev=ARM[+ARM...] --label base=kept --into DIR
    python3 tools/bench/realset.py kept [--since REF]
    python3 tools/bench/realset.py run ... --via relay [--instructions none] [--no-claude-code]

A half is 44 subjects; `--first 10` is the ten it had before 2026-10-19. On
two workers a subject took nine minutes (main, 2026-10-19), a half about 6.5
hours, when each design held a GPU slot for its whole session. A design's app
now runs headless and takes the lease only for a drawer while it draws (37% of
a session, 2026-10-20), so three or four workers fit where the GPU is shared
with short jobs; beside a run that holds a slot a session (an older
`--checkout`), pictures wait (DESIGN_SCORES.md, "What a round costs now"). Set
BENCH_PORTS=LO-HI to keep each design's app to an agent's ports.

Every round so far was steered by subjects we tuned on, and our own judge
once preferred an outside designer 40 of 40 after calling our rounds gains.
Real sets are the ground truth this measures against, on subjects nobody
tuned on, judged blind.

- **Subjects** are sets of LDraw's model repository (vendor/omr), the main
  model of each, 80 to 1,500 parts, from 2000 on. A set is left out when its
  name or theme names a kind of subject any round touched or was steered by
  (`TOUCHED`: every subject of tools/bench/suite.py, every BrickBench prompt
  run, the docs' runs and probes), and when it is not one model to design
  (`NOT_A_MODEL`). Left out by kind, not by number: no car, not only the
  Porsche.
- **Sampling** is fixed: sets in the order of a hash of their number, one
  animal, one person and one creature first in each half, then the rest
  across four sizes, the theme least used so far first. Two halves of
  `PER_HALF`: `tune`, which the tool was built looking at, and `proof`, run
  only at the end. 44 a half takes every set but the characters past one of
  each kind a half (BrickHeadz, all but three): the fewest that give a paired
  95% interval of about 10 points either way on overall and technique
  (docs/DESIGN_SCORES.md, "Enough subjects"). A half's first `FIRST` are the
  ten it had before 2026-10-19, so results of then read on (`--first 10`).
  Tune's first ten have been looked at and tuned on; tune's other 34 may be.
  Proof is never tuned on: no `--show`, no reading its designs to steer.
- **The brief** is what a person would ask for, from the set's name and
  theme, with the set's footprint in studs and a band round its piece
  count, so the two are like for like. The designer never gets the set's
  file, picture or parts: the subject id and name it is started with hold
  the set, and any set of its name, out of every real-set path of the app
  (DesignMemory.holds, src/dev/holdout_probe.gd) and out of design memory,
  and a design's record says whether the log showed it.
- **The designer** is run.py's design stage, the real loop on the
  subscription, the app headless with its pictures drawn on the GPU's lease
  by a drawer that holds it only while it draws (src/ai/leased_shots.gd).
  Each of `--jobs` workers takes its share of the subjects. Run it bare: each
  drawer and each drawing takes the lease for itself (run.py's `gpu`), so
  other jobs get the GPU between them. Under one `gpu` the whole run held
  it, and two such runs kept a probe off the GPU for 40 minutes while the
  CPU stood idle (2026-10-19). The workers
  wait for no CPU slot: in software under `heavy` at load 50 a worker
  waited 30 minutes for one. Only
  the build check's reading of a model is CPU work, under `heavy`, and
  `--audit-later` leaves it to `audit`, one heavy job after the run, so a
  run holding the GPU never waits on the CPU queue. `--software` draws on
  lavapipe and runs each worker as one `heavy` job instead. `--checkout`
  runs another checkout's app as the arm; the renderer, the check and the
  judge are always this one's.
- **The comparison** draws the design and the set with the same renderer
  and cameras and asks the pairwise judge, both orders, which is better on
  likeness, surface, colour, technique, creativity and overall. The judge is
  not told one is a real set. Every verdict sees the pictures under fresh
  random names, alone in a fresh folder outside any checkout, taken away
  after (design34): a name is a seed, so the old fixed names (bench/results/
  blind/), read back on every rerun, made each pair one draw of the judge.
  `--per-order N` asks N each way round; `judge` asks an arm's designs again
  (`--into twin` as a second label); `screen` scores labels over subjects
  with a bootstrap 95% interval, paired against a base, and twins' noise.
  `report` keeps the older Wilson interval over the record's verdicts.
- **Calibration** first: on the tune half the judge must prefer each set
  over a naive stack of itself (calibrate.naive_stack) or the test means
  nothing.
- **Measures**, ours against the set's, from tools/style.py and the build
  check's reading (src/dev/connection_audit.gd): parts, shapes per 100
  parts, shaped share, 1 x 1 share, colours, tiles, SNOT, joints, parts
  turned off the grid, and parts the check calls floating.
- **The owner's path**, `--via relay`: the owner designs with their own Claude
  through the connector, not with Claude Code on the app's port. So each design's
  app is started as a connector tab of a throwaway account (a Resend test address,
  deleted after) on tools/web/relay_server.mjs, with `--mcp` only: no brief heard,
  no world cleared. Claude Code is signed in to the account with OAuth, as
  `claude mcp login` leaves it, and given the brief as the person types it, with
  the relay its only server. `--instructions none` withholds the server's
  instructions at initialize, the bound on a client that shows none: whether
  claude.ai shows them was never measured, and Claude Code shows about 4,096
  characters. `--no-claude-code` starts each tab as a browser is, with no Claude
  Code to find (a PATH without it and a home of its own), so the app takes the
  path it takes in a browser; the designing session is Claude Code as before.
  Without `--via` the path is the bench's, as before. Ports come
  from BENCH_PORTS, two a design (the relay's and the app's), and the app's data
  from a folder of its own under XDG_DATA_HOME.
- **Reach**, `reach`: whether a lever reached the sessions at all, from
  each design's Claude Code transcript (the guide sections read, sections
  turned or hinged and refused, techniques placed, features settled) beside
  the share of parts turned, ours and the set's. Words that reach no
  session move no verdict, and the pictures do not say which happened.

Everything lands in the main checkout's bench/results/ (git-ignored):
realset-<date>-<arm>/<set>/ for an arm's designs, realset-sets/<set>/ for
the set's own pictures, measures and calibration, each design's judged/
(fresh-*.json, a verdict a file), and realset-<date>-<a>-vs-<b>/ for two
arms judged head to head.
"""

from __future__ import annotations

import argparse
import datetime
import functools
import hashlib
import json
import math
import os
import random
import re
import secrets
import shutil
import signal
import socket
import statistics
import subprocess
import sys
import tempfile
import threading
import time
import urllib.request
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))

import probe_watch  # noqa: E402
import steps_score  # noqa: E402
import style  # noqa: E402
from bench import calibrate, facing, judge, pairwise, suite  # noqa: E402
from bench import run as bench  # noqa: E402

FILES = ROOT / "vendor" / "omr" / "files"
INDEX = ROOT / "vendor" / "omr" / "index.json"
RESULTS = bench.RESULTS
SETS_DIR = RESULTS / "realset-sets"
RENDER_DATA = RESULTS / "realset-render-data"   # the app data folder `face` draws with
# How every verdict since design34 was asked: its pictures under fresh random names, alone in
# a fresh folder outside any checkout. A verdict file says so; one that does not was asked under
# the two models' fixed names (bench/results/blind/) and is never read back as a sample.
FRESH = "fresh names and folder a verdict"
# A dry run's arm folder: never the real arm's, which a later real run would resume from.
DRY = "-dry"

SALT = "brickworks realset 1"
FEWEST, MOST = 80, 1500
SINCE = 2000
PER_HALF = 44
FIRST = 10          # a half's size before 2026-10-19, and the start of each half since
CHARACTERS = ("animal", "person", "creature")
SIZES = ((80, 200), (200, 400), (400, 800), (800, MOST + 1))
HALVES = ("tune", "proof")
DIMS = calibrate.VISUAL      # likeness, surface, colour, technique, creativity, overall
VIEWS = bench.VIEWS
PROMPT_VERSION = 1
CANNED_PAIR = bench.CANNED_PAIR
_LOCK = threading.Lock()


# -- what was touched ---------------------------------------------------------

# Every kind of subject a design round touched or was steered by: the words
# that name it in a set's name, and where it was touched. A set is out when
# any of these is a whole word of its name (a plural too).
TOUCHED: dict[str, tuple[str, tuple[str, ...]]] = {
    "bird": ("suite: barn owl; ROADMAP: the parrot of the snippet checks; BrickBench: duck, "
             "penguin",
             ("owl", "owlet", "hedwig", "bird", "parrot", "eagle", "hawk", "falcon", "pelican",
              "chick", "chicken", "hen", "rooster", "turkey", "duck", "penguin", "swan",
              "flamingo", "toucan", "macaw")),
    "car": ("suite: Speed Champions Porsche; ROADMAP: the car; BrickBench: burger car, duck car, "
            "dragster",
            ("car", "racer", "race", "racing", "roadster", "coupe", "convertible", "sedan",
             "porsche", "ferrari", "lamborghini", "mclaren", "mini cooper", "cooper", "beetle",
             "mustang", "fiat", "aston", "caterham", "bugatti", "batmobile", "tumbler",
             "dragster", "kart", "go-kart", "hot rod", "jeep", "buggy", "speedster", "f1",
             "formula", "limousine", "taxi", "4 x 4", "4x4", "off-road", "off road", "off-roader",
             "offroad", "offroader", "rally", "gto", "berlinetta", "f40", "f138",
             "f12berlinetta", "512 s", "wheels")),
    "truck or van": ("suite: fire truck, mobile crane truck; BrickBench: van",
                     ("truck", "lorry", "van", "camper", "pickup", "pick-up", "tow", "tanker",
                      "hook loader", "cement mixer",
                      "rig", "dumper", "dump", "garbage", "transporter", "transport", "hauler",
                      "trailer", "ambulance")),
    "fire": ("suite: fire truck; ROADMAP: fire station",
             ("fire", "firefighter", "fireman", "firehouse")),
    "rocket": ("suite: Falcon Heavy", ("rocket", "saturn", "launch", "launcher", "launchpad")),
    "shop or modular building": ("suite: corner shop; BrickBench: doughnut shop",
                                 ("modular", "corner", "shop", "store", "cafe", "café", "bakery",
                                  "pizzeria", "pizza", "grocer", "grocery", "market",
                                  "boutique", "salon", "diner", "restaurant", "deli",
                                  "parlour", "parlor", "doughnut", "donut", "coffee",
                                  "central perk")),
    "castle or tower": ("suite: castle gatehouse; ROADMAP: castle, Orthanc; BrickBench: knights",
                        ("castle", "gatehouse", "gate", "fort", "fortress", "citadel", "tower",
                         "turret", "orthanc", "knight", "knight's", "kingdom", "dragon")),
    "spaceship": ("suite: starfighter; ROADMAP: Voyager, the space cruiser; BrickBench: "
                  "delivery spaceship",
                  ("starfighter", "fighter", "x-wing", "wing", "tie", "interceptor", "bomber",
                   "cruiser", "starship", "spaceship", "spacecraft", "shuttle", "voyager",
                   "enterprise", "destroyer", "gunship", "freighter", "space", "ufo")),
    "bust or astronaut": ("suite: Apollo astronaut bust",
                          ("bust", "astronaut", "spaceman", "apollo", "cosmonaut")),
    "plant": ("suite: bonsai",
              ("bonsai", "tree", "plant", "flower", "bouquet", "blossom", "garden", "botanical",
               "succulent", "orchid", "rose", "wreath", "cactus", "fern", "sunflower", "tulip",
               "willow")),
    "crane": ("suite: mobile crane", ("crane",)),
    "cabin or vignette": ("suite: mountain lake vignette",
                          ("cabin", "hut", "lodge", "chalet", "lake", "lakeside", "jetty",
                           "vignette", "diorama", "landscape", "mountain")),
    "train": ("suite: steam locomotive; BrickBench: eleven locomotives, a minecart, a trolley",
              ("train", "locomotive", "loco", "steam", "railway", "railroad", "rail", "tram",
               "trolley", "caboose", "express", "metroliner", "freight", "minecart",
               "monorail", "engine", "junction")),
    "ship or boat": ("suite: sailing ship; ROADMAP: pirate ship; BrickBench: submarine, sailboat",
                     ("ship", "schooner", "galleon", "boat", "sailboat", "sailing", "yacht",
                      "catamaran", "submarine", "ferry", "barge", "canoe", "kayak", "raft",
                      "speedboat", "tug", "tugboat", "trawler", "hovercraft", "pirate",
                      "harbour", "harbor", "marina", "triple-e", "titanic")),
    "aircraft": ("suite: passenger aircraft",
                 ("plane", "airplane", "aeroplane", "aircraft", "airliner", "jet", "jetport",
                  "airport", "airline", "flyer", "biplane", "seaplane", "glider", "soarer",
                  "camel", "helicopter", "copter", "rotor", "heli", "flying", "helicarrier")),
    "lighthouse": ("ROADMAP: the lighthouse", ("lighthouse",)),
    "bunny": ("ROADMAP: the brickify bench's bunny", ("bunny", "rabbit")),
    "cat": ("ROADMAP: face_probe's cat head", ("cat", "kitten", "kitty")),
    "bear": ("ROADMAP: face_probe's bear; BrickBench: purple bear", ("bear", "teddy", "panda")),
    "dog": ("BrickBench: armoured dog, balloon dog",
            ("dog", "puppy", "pug", "shepherd", "poodle", "hound", "pluto", "goofy")),
    "frog, crab, turtle": ("BrickBench: frog mech, crab mech, turtle wizard",
                           ("frog", "toad", "crab", "turtle", "tortoise")),
    "robot or mech": ("BrickBench: robots, frog and crab mechs",
                      ("robot", "mech", "mecha", "walker", "exo-suit", "droid", "android",
                       "cyborg", "wall-e", "wall•e", "voltron", "construct-o-mech")),
    "two wheels": ("BrickBench: cruiser bicycle",
                   ("bicycle", "bike", "cycle", "motorbike", "motorcycle", "scooter", "vespa",
                    "harley-davidson", "chopper")),
    "ghost, alien, demon": ("BrickBench: spirit, aliens, demon",
                            ("spirit", "ghost", "phantom", "alien", "martian", "demon",
                             "devil")),
    "wizard or witch": ("BrickBench: wizard, turtle wizard",
                        ("wizard", "witch", "sorcerer", "mage", "warlock")),
    "statue": ("BrickBench: the seated statue, the rooftop mascot",
               ("statue", "sculpture", "thinker", "liberty", "mascot")),
    "furniture and things": ("BrickBench: throne, armchair, toilet, lava lamp, dumpster, "
                             "paperclip, puzzle cube, potato toy, pinball",
                             ("throne", "armchair", "chair", "sofa", "toilet", "lamp",
                              "dumpster", "paperclip", "cube", "potato", "pinball", "arcade",
                              "balloon")),
    "house or building": ("BrickBench: hobbit home, farmhouse and windmill, skyscraper, office, "
                          "mailroom, spy vault, school; suite: the flat over the shop",
                          ("house", "home", "cottage", "villa", "bungalow", "mansion",
                           "townhouse", "apartment", "burrow", "hobbit", "farm", "farmhouse",
                           "barn", "windmill", "skyscraper", "laboratory", "office",
                           "mailroom", "post office", "vault", "bank", "school", "spy",
                           "agent")),
}

# Whole themes that are one touched kind: every set in them is that subject.
TOUCHED_THEMES: dict[str, str] = {
    "Train": "train", "Racers": "car", "Speed Champions": "car", "Speed Racer": "car",
    "Boat": "ship or boat", "Pirates": "ship or boat", "Castle": "castle or tower",
    "Star Wars": "spaceship", "Space": "spaceship", "Botanicals": "plant",
    "Modular Buildings": "shop or modular building", "Mindstorms": "robot or mech",
}

# Not one model a person would ask for: pictures, buckets of parts, other systems.
NOT_A_MODEL_THEMES = ("LEGO Art", "DOTS", "Brick Sketches", "Duplo", "Universal Building Set",
                      "Educational and Dacta", "Dimensions", "Znap", "Factory", "Other")
NOT_A_MODEL_WORDS = ("advent", "calendar", "bucket", "starter", "supplementary", "collection",
                     "pack", "kit", "bonanza", "toolbox", "designer set", "building set",
                     "creative", "parts", "puzzle", "map", "mosaic", "minifigure", "value",
                     "promotional set", "celebrating")


def _words(text: str) -> str:
    """A name as matched: lower case, quotes and dashes plain, '&' as 'and'."""
    text = text.lower().replace("’", "'").replace("–", "-").replace("&", " and ")
    return " " + re.sub(r"\s+", " ", text) + " "


def _names(name: str, word: str) -> bool:
    """Whether a name has the word whole, or its plural."""
    pattern = r"(?<![a-z0-9])" + re.escape(word) + r"(s|es)?(?![a-z0-9])"
    return re.search(pattern, _words(name)) is not None


def top_theme(theme: str) -> str:
    return theme.split(" > ")[0].strip()


# A name can hide its kind (10194 Emerald Night is a locomotive), so the
# modeller's names for the sub-models count too: a set is out when at least
# this share of them, and two or more, name a touched kind.
SUBMODEL_SHARE = 0.25


def _touches(text: str) -> str | None:
    for kind, (_source, words) in TOUCHED.items():
        for word in words:
            if _names(text, word):
                return f"{kind} ({word})"
    return None


def submodels(text: str) -> list[str]:
    """The names a model's author gave its sub-models, without the main one, figures,
    parts carried in the file, and names that are only numbers."""
    names = [line.split(None, 2)[2].strip() for line in text.splitlines()
             if re.match(r"\s*0\s+FILE\s", line, re.I) and len(line.split(None, 2)) > 2]
    out = []
    for raw in names[1:]:
        if re.search(r"\.dat$", raw, re.I):
            continue
        said = re.sub(r"\.(ldr|mpd)$", "", raw, flags=re.I)
        said = re.sub(r"^\d+(-\d+)?\s*-\s*", "", said)
        if re.search(r"minifig|figure", said, re.I) or re.fullmatch(r"[\d\s_.-]*", said):
            continue
        out.append(said)
    return out


def looked_at() -> set[str]:
    """Every set a round showed a judge or a designer: the suite's references, its anchor,
    and calibrate.py's known pairs."""
    numbers = {suite.ANCHOR_HIGH.number}
    for subject in suite.SUITE:
        numbers |= {r.number for r in subject.references if isinstance(r, suite.OmrSet)}
    numbers |= {number for number, _subject in calibrate._SETS}
    return numbers


def excluded(name: str, theme: str, parts: tuple[str, ...] | list[str] = (),
             number: str = "") -> str | None:
    """Why a set is not a subject here (the kind it touches, or why it is no model), or None.
    `parts` are its sub-models' names."""
    top = top_theme(theme)
    if number and number in looked_at():
        return "touched: a reference or anchor of the suite"
    if top in TOUCHED_THEMES:
        return f"touched: {TOUCHED_THEMES[top]} (the {top} theme)"
    if top in NOT_A_MODEL_THEMES:
        return f"not a model to design (the {top} theme)"
    for word in NOT_A_MODEL_WORDS:
        if _names(name, word):
            return f"not a model to design ({word})"
    said = _touches(name)
    if said:
        return f"touched: {said}"
    hits = [h for h in (_touches(p) for p in parts) if h]
    if len(hits) >= 2 and len(hits) >= SUBMODEL_SHARE * len(parts):
        return f"touched: {Counter(hits).most_common(1)[0][0]}, by {len(hits)} of its " \
               f"{len(parts)} sub-models"
    return None


# -- characters -----------------------------------------------------------------

ANIMALS = ("lion", "tiger", "elephant", "giraffe", "zebra", "rhino", "hippo", "monkey",
           "gorilla", "koala", "kangaroo", "fox", "wolf", "deer", "reindeer", "moose", "sheep",
           "lamb", "goat", "pig", "cow", "bull", "horse", "pony", "donkey", "squirrel",
           "hedgehog", "mouse", "bee", "butterfly", "ladybird", "ladybug", "spider",
           "scorpion", "snail", "ant", "fish", "shark", "whale", "dolphin", "octopus", "squid",
           "seahorse", "jellyfish", "starfish", "crocodile", "alligator", "snake", "lizard",
           "chameleon", "gecko", "iguana", "bat", "sloth", "otter", "seal", "walrus", "animal")
CREATURES = ("dinosaur", "dino", "apatosaurus", "pteranodon", "tyrannosaurus", "t-rex",
             "triceratops", "raptor", "velociraptor", "stegosaurus", "brachiosaurus", "monster",
             "beast", "creature", "yeti", "troll", "goblin", "ogre", "gremlin", "unicorn",
             "griffin", "gryphon", "phoenix", "kraken", "hydra", "cyclops", "mummy", "zombie",
             "vampire", "werewolf", "skeleton", "snowman", "olaf", "creeper", "venom", "groot",
             "chewbacca", "yoda", "thanos", "hulk")
CREATURE_THEMES = ("Mixels", "Legends of Chima")
# Named cartoon animals are characters played as people.
PEOPLE = ("mickey", "minnie")
PERSON_THEMES = ("Brickheadz",)


def _heads(name: str) -> list[str]:
    """The last word of each subject a name names: "Steve & Creeper" -> steve, creeper.
    A set is a character only when the character is what the name is of: "Dino
    Explorer" is an explorer's playset with a dinosaur in it."""
    parts = re.split(r"\s+(?:&|and)\s+", clean_name(name).lower())
    return [p.split()[-1] for p in parts if p.split()]


# Remembered: choose() asks each set's kind for every place it fills, 8,321
# times for 142 sets, which took 4.5 s of regular expressions (2026-11-07).
@functools.lru_cache(maxsize=None)
def character(name: str, theme: str) -> str | None:
    """"creature", "animal" or "person" when the set is a character built big, else None."""
    top = top_theme(theme)
    heads = _heads(name)
    if top in CREATURE_THEMES or any(_names(h, w) for h in heads for w in CREATURES):
        return "creature"
    if any(_names(name, w) for w in PEOPLE):
        return "person"
    if any(_names(h, w) for h in heads for w in ANIMALS):
        return "animal"
    if top in PERSON_THEMES:
        return "person"
    return None


# -- the sets -------------------------------------------------------------------


@dataclass(frozen=True, slots=True)
class Candidate:
    number: str     # "4903-1"
    file: str       # "4903-1.mpd"
    name: str
    theme: str
    year: int
    parts: int      # every part placed, figures too, as a box counts pieces
    submodels: tuple[str, ...] = ()
    models: int = 1     # the repository's models of the set: a 3-in-1 has three

    @property
    def kind(self) -> str | None:
        return character(self.name, self.theme)


def _year(value: object) -> int:
    try:
        return int(str(value))
    except ValueError:
        return 0


def candidates(files: Path = FILES, index: Path = INDEX) -> list[Candidate]:
    """Every set's main model in the repository with its size, before any is left out."""
    rows = {r["number"]: r for r in json.loads(index.read_text())} if index.exists() else {}
    found = []
    for path in sorted(files.iterdir()) if files.is_dir() else []:
        if path.suffix.lower() not in (".mpd", ".ldr") or path.stem not in rows:
            continue        # an alternate model (10183-1_Caboose.mpd) is not the set
        row = rows[path.stem]
        text = path.read_text(errors="replace")
        parts, _steps = steps_score.survey(text)
        found.append(Candidate(path.stem, path.name, str(row.get("name", "")).strip(),
                               str(row.get("theme", "")), _year(row.get("year")), parts,
                               tuple(submodels(text)), _year(row.get("models")) or 1))
    return found


def eligible(found: list[Candidate]) -> list[Candidate]:
    """The sets a subject may be drawn from. A set with other models in its box (a 3-in-1,
    a designer set) is named for the box, not for what its main model is, so is left out."""
    return [c for c in found if FEWEST <= c.parts <= MOST and c.year >= SINCE
            and c.models == 1 and excluded(c.name, c.theme, c.submodels, c.number) is None]


def _rank(number: str) -> str:
    return hashlib.sha256(f"{SALT}:{number}".encode()).hexdigest()


def _size(c: Candidate) -> int:
    return next(i for i, (low, high) in enumerate(SIZES) if low <= c.parts < high)


def choose(pool: list[Candidate], per_half: int = PER_HALF) -> dict[str, list[Candidate]]:
    """The two halves: in each, an animal, a person and a creature, then the rest
    across the sizes in turn, each taken in hash order with the theme that half
    has used least first. Tune and proof take turns, so neither gets the better
    pick of a kind or a size; a set is in one half at most."""
    ordered = sorted(pool, key=lambda c: _rank(c.number))
    halves: dict[str, list[Candidate]] = {h: [] for h in HALVES}
    used: set[str] = set()

    def take(which: str, fits) -> bool:
        themes = Counter(top_theme(c.theme) for c in halves[which])
        best = None
        for c in ordered:
            if c.number in used or not fits(c):
                continue
            if best is None or themes[top_theme(c.theme)] < themes[top_theme(best.theme)]:
                best = c
                if themes[top_theme(c.theme)] == 0:
                    break
        if best is None:
            return False
        halves[which].append(best)
        used.add(best.number)
        return True

    for kind in CHARACTERS:
        for which in HALVES:
            take(which, lambda c, k=kind: c.kind == k)
    band = 0
    stalled = 0
    while any(len(halves[h]) < per_half for h in HALVES) and stalled < len(SIZES):
        took = False
        for which in HALVES:
            if len(halves[which]) < per_half:
                took |= take(which, lambda c, b=band: c.kind is None and _size(c) == b)
        stalled = 0 if took else stalled + 1
        band = (band + 1) % len(SIZES)
    return halves


def sample(which: str, first: int = 0) -> list[Candidate]:
    """A half, or its first `first` subjects (`FIRST`: the half as it was before
    2026-10-19)."""
    half = choose(eligible(candidates()))[which]
    return half[:first] if first else half


# -- the brief ------------------------------------------------------------------

STUD = 20.0      # LDU
_SPELLED = {"brickheadz": "BrickHeadz", "lego ideas and cuusoo": "Ideas"}


def clean_name(name: str) -> str:
    """The set's name as a person would say the subject: no bag, edition or promotion."""
    text = re.sub(r"\s*[\(\[][^)\]]*[\)\]]", "", name)
    text = re.sub(r"\s+-\s+.*(promotion|promotional|edition|exclusive).*$", "", text, flags=re.I)
    text = re.sub(r"\b(polybag|promotional|limited edition)\b", "", text, flags=re.I)
    return re.sub(r"\s+", " ", text).strip(" -,")


def theme_words(theme: str) -> str:
    top = top_theme(theme)
    return _SPELLED.get(top.lower(), top)


def footprint(text: str, parts: style.Parts) -> tuple[int, int]:
    """The set's plan, studs across by studs deep (the smaller first), figures left out."""
    model = style.read(text)
    placed = [(p, info) for p in model.placed
              for info in [parts.get(p.part, model.embedded)] if style.building(info)]
    placed, _turned = style._square_up(placed)  # type: ignore[arg-type]
    boxes = style._boxes(placed, parts)
    if not boxes:
        return (0, 0)
    span = [max(b.centre[k] + b.half[k] for b in boxes) - min(b.centre[k] - b.half[k]
                                                                for b in boxes)
            for k in (0, 2)]
    studs = sorted(max(1, round(s / STUD)) for s in span)
    return (studs[0], studs[1])


def band(parts: int) -> tuple[int, int]:
    """A quarter either side of the set's count, to the nearest ten."""
    low = max(10, int(round(parts * 0.75 / 10.0)) * 10)
    high = max(low + 10, int(round(parts * 1.25 / 10.0)) * 10)
    return (low, high)


def brief(c: Candidate, plan: tuple[int, int]) -> str:
    """What the designer is asked: the subject in plain words, its style and its scale."""
    low, high = band(c.parts)
    scale = (f"fitting in about {plan[0]} x {plan[1]} studs" if plan[0] else "")
    return (f"{clean_name(c.name)}, in the style of LEGO® {theme_words(c.theme)} sets: "
            + (f"{scale}, " if scale else "") + f"{low} to {high} pieces.")


def subject_of(c: Candidate, plan: tuple[int, int]) -> suite.Subject:
    """The bench's subject for a set: its id is the set's number and its title the set's
    name, which hold the set, and any set of its name under another number, out of every
    real-set path of the app (--held-out, --held-out-name; src/dev/holdout_probe.gd)."""
    return suite.Subject(c.number, clean_name(c.name), brief(c, plan),
                         f"about {plan[0]} x {plan[1]} studs, {band(c.parts)[0]} to "
                         f"{band(c.parts)[1]} pieces", "other", ())


# -- measures -------------------------------------------------------------------

ONE_BY_ONE = re.compile(r"\b1 x 1\b")
MEASURES = ("parts", "shapes_per_100", "shaped", "one_by_one", "colours", "tile", "snot",
            "angle_parts", "angled", "floating_share")


def measures(text: str, parts: style.Parts) -> dict:
    """tools/style.py's reading of a model, and its 1 x 1 share and shapes per 100 parts."""
    model = style.read(text)
    found = style.measure(model, parts)
    total = int(found.get("parts", 0))
    small = 0
    for placed in model.placed:
        info = parts.get(placed.part, model.embedded)
        if style.building(info) and ONE_BY_ONE.search(info.name):  # type: ignore[union-attr]
            small += 1
    # angle_parts counts parts that let a part turn (hinges, clips, bars); angled, the
    # parts that are turned: main's Flatiron, two thirds turned, read 0% the first way.
    out = {k: found.get(k) for k in ("parts", "shapes", "shaped", "colours", "tile", "snot",
                                    "angle_parts", "angled", "symmetry", "plain")}
    out["shapes_per_100"] = round(100.0 * found.get("shapes", 0) / total, 1) if total else 0.0
    out["one_by_one"] = round(small / total, 3) if total else 0.0
    return out


def audit(models: list[Path], out: Path, log: Path) -> dict[str, dict]:
    """The build check's reading of each model (src/dev/connection_audit.gd), by file name."""
    out.parent.mkdir(parents=True, exist_ok=True)
    rows = _audit_rows(out)
    if not all(m.name in rows for m in models):
        # A model's line when it is done, the slowest file six minutes (tools/connection_audit.py's
        # STALL): the watchdog (tools/probe_watch.py) at 15 min after a script error with nothing
        # since, or half an hour of nothing, inside heavy and the run's own 40 min.
        command = [bench.HEAVY, "timeout", "--kill-after=30", "2400",
                   *probe_watch.command("realset.py: connection_audit.gd", 900, 1800), "godot", "--headless",
                   "--path", str(ROOT), "--log-file", str(log),
                   "--script", "src/dev/connection_audit.gd", "--", f"--out={out}",
                   *[str(m) for m in models]]
        done = subprocess.run(command, cwd=ROOT, env=bench._billing_free_env(), capture_output=True,
                              text=True)
        if watched := probe_watch.verdict(done.stdout):
            bench.say(watched)
        rows = _audit_rows(out)
    return rows


def _audit_rows(out: Path) -> dict[str, dict]:
    rows: dict[str, dict] = {}
    if out.exists():
        for line in out.read_text().splitlines():
            try:
                row = json.loads(line)
            except json.JSONDecodeError:
                continue
            if isinstance(row, dict) and not row.get("begin") and "file" in row:
                rows[str(row["file"])] = row
    return rows


def _with_floating(found: dict, row: dict | None) -> dict:
    if row and "floating" in row:
        found = {**found, "floating": int(row["floating"]), "checked_parts": int(row["parts"])}
        found["floating_share"] = round(row["floating"] / row["parts"], 3) if row["parts"] else 0.0
    return found


# -- the judge ------------------------------------------------------------------

LIKENESS = ("Likeness, silhouette and proportion: which reads at a glance as the subject of the "
            "brief, with its proportions, from every view?")
RUBRIC = {**{d: pairwise.RUBRIC[d] for d in DIMS}, "likeness": LIKENESS}


@dataclass(frozen=True, slots=True)
class Question:
    """What the judge is asked of a pair: its dimensions, each one's words, and the
    prompt's version, kept with every verdict. tools/bench/ideas.py asks its own."""

    dims: tuple[str, ...]
    rubric: dict[str, str]
    version: int

    def schema(self) -> dict:
        return {
            "type": "object",
            "properties": {
                "looked_at": {"type": "array", "items": {"type": "string"},
                              "description": "the file name of every picture you opened"},
                **{dim: {"type": "object",
                         "properties": {"better": {"type": "string", "enum": list(pairwise.PICK)},
                                        "reason": {"type": "string"}},
                         "required": ["better", "reason"]} for dim in self.dims},
            },
            "required": ["looked_at", *self.dims],
        }


SETS = Question(DIMS, RUBRIC, PROMPT_VERSION)


def prompt(brief_text: str, a: tuple[judge.Picture, ...], b: tuple[judge.Picture, ...],
           question: Question = SETS) -> str:
    """The question, the same for every pair but the pictures: nothing says which is a set."""
    lines = [
        "You are comparing two LEGO® models built to the same brief, A and B, as a LEGO® set "
        "designer would judge them. Be strict and be consistent: the same two models must get "
        "the same answers every time.",
        "",
        f"The brief both were built to: \"{brief_text}\"",
        "",
        "Open every picture below with the Read tool before you answer anything.",
    ]
    for name, side in (("A", a), ("B", b)):
        lines += ["", f"MODEL {name}:", *[f"  {p.path}: {p.what}" for p in side]]
    lines += [
        "",
        "Both were drawn by the same renderer from the same views, so picture quality says "
        "nothing. A model is not better for being bigger or for having more parts. The order "
        "means nothing either: you are shown the same two the other way round as well.",
        "",
        "For each dimension say which model is better, A or B, and give one sentence naming "
        "what you see in the two that decides it. You must choose one even when they are "
        "close: pick the one that is better on that dimension, however slightly.",
        *[f"  {dim}: {question.rubric[dim]}" for dim in question.dims],
        "",
        "Reply with only the JSON object the schema asks for, with looked_at listing the file "
        "name of every picture you opened.",
    ]
    return "\n".join(lines)


def parse(reply: dict | str, first: str, second: str,
          dims: tuple[str, ...] = DIMS) -> pairwise.Verdict:
    """A reply read into a winner per dimension of `dims`, or ValueError saying what is wrong."""
    if isinstance(reply, dict) and reply.get("type") == "result":
        if reply.get("is_error"):
            raise ValueError(f"the judge's call failed: {str(reply.get('result'))[:200]}")
        found = reply.get("structured_output")
        if not isinstance(found, dict):
            found = judge._object(str(reply.get("result", "")))
    elif isinstance(reply, dict):
        found = reply
    else:
        found = judge._object(reply)
    winners: dict[str, str] = {}
    reasons: dict[str, str] = {}
    for dim in dims:
        said = found.get(dim)
        pick, reason = ((said.get("better"), said.get("reason", "")) if isinstance(said, dict)
                        else (said, ""))
        side = pairwise._side(pick)
        if side is None:
            raise ValueError(f"no A or B for {dim}: {str(pick)[:40]!r}")
        winners[dim] = first if side == "A" else second
        reasons[dim] = " ".join(str(reason).split())
    looked = found.get("looked_at", [])
    return pairwise.Verdict(first, second, winners, reasons,
                            tuple(str(x) for x in looked if isinstance(x, str)))


def shown(key: str, views: list[Path]) -> tuple[judge.Picture, ...]:
    """A model's views as the judge is to see them: the files where they are. Each verdict
    copies them under fresh names of its own (`_fresh`), so nothing here names the model."""
    return tuple(judge.Picture(Path(source), f"{view} view" + (
        " (a nearer look at one quarter)" if view == "close" else ""))
        for view, source in zip(VIEWS, views))


def _judge_root() -> Path:
    """Where each verdict's folder is made: the system's temporary folder, never a checkout.
    The judge runs in its pictures' folder, and Claude Code puts that folder's path and, in a
    checkout, its branch, status and newest commits into the judge's context (photoreal16)."""
    root = Path(tempfile.gettempdir()).resolve()
    if any((folder / ".git").exists() for folder in (root, *root.parents)):
        raise SystemExit(f"the judge's folders would sit in a checkout ({root}): set TMPDIR "
                         "outside one")
    return root


def _fresh(*sides: tuple[judge.Picture, ...]) -> tuple[Path, list[tuple[judge.Picture, ...]]]:
    """One verdict's pictures under fresh random names, alone in a fresh random folder outside
    any checkout. A blind name is a seed, not a blindfold (photoreal16): the judge read
    byte-identical pictures 0.65 under one name and 0.29 under another, over ten verdicts each,
    and realset kept one name a model and read each pair's verdict back, so asking again
    repeated one draw. A name new to every verdict samples the judge (design34)."""
    folder = Path(tempfile.mkdtemp(prefix="", dir=_judge_root()))
    out = []
    for side in sides:
        copied = []
        for picture in side:
            target = folder / f"{secrets.token_hex(5)}{picture.path.suffix}"
            shutil.copyfile(picture.path, target)
            copied.append(judge.Picture(target, picture.what))
        out.append(tuple(copied))
    return folder, out


def kept(into: Path, a_key: str, b_key: str) -> list[pairwise.Verdict]:
    """The fresh verdicts into/ holds on a shown as A and b as B, each asked under names of its
    own. A verdict asked under the models' fixed names (no "blind" in its file) is not one."""
    found = []
    for path in sorted(into.glob("fresh-*.json")) if into.exists() else ():
        said = json.loads(path.read_text())
        if said.get("blind") == FRESH and said["first"] == a_key and said["second"] == b_key:
            found.append(pairwise.Verdict.from_dict(said))
    return found


def ask(brief_text: str, number: str, first: tuple[str, tuple[judge.Picture, ...]],
        second: tuple[str, tuple[judge.Picture, ...]], into: Path, model: str,
        canned: Path | None = None, question: Question = SETS) -> pairwise.Verdict | None:
    """One ordered pair asked once, a fresh sample of the judge: the pictures under fresh names
    in a fresh folder outside the checkout (`_fresh`), taken away after; the verdict kept in
    into/ under a file name of its own, with the names the judge saw. Never read back here."""
    (a_key, a), (b_key, b) = first, second
    error = ""
    for attempt in (1, 2):
        folder, (a_seen, b_seen) = _fresh(a, b)
        text = prompt(brief_text, a_seen, b_seen, question)
        try:
            if canned is not None:
                reply, seconds = json.loads(canned.read_text()), 0.0
            else:
                bench.say(f"judge {number}: {pairwise.opaque(a_key)} v {pairwise.opaque(b_key)} "
                          f"under fresh names (attempt {attempt})")
                reply, seconds = judge.call(text, folder, [folder], model=model,
                                            schema=question.schema())
            verdict = parse(reply, a_key, b_key, question.dims)
        except (RuntimeError, subprocess.TimeoutExpired, json.JSONDecodeError,
                ValueError) as failed:
            error = str(failed)
            continue
        finally:
            shutil.rmtree(folder, ignore_errors=True)
        used = sorted((reply.get("modelUsage") or {}).keys()) if isinstance(reply, dict) else []
        into.mkdir(parents=True, exist_ok=True)
        (into / "prompt_example.txt").write_text(text)
        bench._write_json(into / f"fresh-{secrets.token_hex(6)}.json", {
            **verdict.as_dict(), "blind": FRESH, "prompt": question.version,
            "shown_as": {a_key: [p.path.name for p in a_seen], b_key: [p.path.name for p in b_seen]},
            "model": ", ".join(used) or ("canned" if canned else model),
            "seconds": round(seconds, 1)})
        return verdict
    bench.say(f"judge {number}: no readable reply ({error[:160]})")
    return None


def both_orders(brief_text: str, number: str, x: tuple[str, tuple[judge.Picture, ...]],
                y: tuple[str, tuple[judge.Picture, ...]], into: Path, model: str,
                canned: Path | None = None, question: Question = SETS,
                per_order: int = 1) -> list[pairwise.Verdict]:
    """x and y, `per_order` fresh verdicts each way round. Fresh verdicts into/ already holds
    count toward them (each was asked under names of its own, so it is a sample, not a name's
    one answer): a judging stopped part way asks only what is missing."""
    found: list[pairwise.Verdict] = []
    for first, second in ((x, y), (y, x)):
        have = kept(into, first[0], second[0])[:per_order]
        found += have
        for _n in range(per_order - len(have)):
            verdict = ask(brief_text, number, first, second, into, model, canned, question)
            if verdict is not None:
                found.append(verdict)
    return found


# -- the set's side -------------------------------------------------------------


def set_side(c: Candidate, parts: style.Parts, software: bool, measure: bool = True,
             later: bool = False) -> dict:
    """The set's footprint, pictures, measures and check, made once for every arm.
    Calibration needs only its pictures (`measure` False: nothing under heavy);
    `later` measures it now and leaves the check's reading to `audit`."""
    where = SETS_DIR / c.number
    where.mkdir(parents=True, exist_ok=True)
    done = where / "set.json"
    record = json.loads(done.read_text()) if done.exists() else {}
    source = FILES / c.file
    text = source.read_text(errors="replace")
    if "plan" not in record:
        record.update({"number": c.number, "name": c.name, "theme": c.theme, "year": c.year,
                       "parts": c.parts, "kind": c.kind, "plan": list(footprint(text, parts))})
        bench._write_json(done, record)
    views = bench.render(source, where / "set", where / "set_render.log", software)
    record["views"] = [str(v) for v in views]
    if measure and later and "measures" not in record:
        record["measures"] = measures(text, parts)
    elif measure and not later and ("measures" not in record
                                    or "floating" not in record["measures"]):
        rows = audit([source], where / "audit.jsonl", where / "audit_godot.log")
        record["measures"] = _with_floating(measures(text, parts), rows.get(source.name))
    bench._write_json(done, record)
    return record


# -- facing: each design drawn turned as its set faces (tools/bench/facing.py) -------------


def _side_matching(title: str, set_views: list[Path], pictures: list[Path],
                   model: str) -> int | None:
    """Which of a design's four side pictures (facing.SIDES, in order) shows it from the side
    the set's front view shows the set, asked of the judge's model with the set's front and
    corner views beside them, all under fresh names; None when it gives no answer."""
    if len(pictures) < len(facing.SIDES) or not all(p.exists() for p in set_views):
        return None
    folder, (refs, seen) = _fresh(tuple(judge.Picture(p, "") for p in set_views),
                                  tuple(judge.Picture(p, "") for p in pictures))
    try:
        said = facing.match_prompt(title, str(refs[0].path), str(refs[1].path),
                                   [str(p.path) for p in seen])
        reply, _took = judge.call(said, folder, [folder], model=model, timeout=600,
                                  schema=facing.MATCH_SCHEMA)
    except (RuntimeError, subprocess.TimeoutExpired, json.JSONDecodeError) as failed:
        bench.say(f"side of {title}: no answer ({str(failed)[:120]})")
        return None
    finally:
        shutil.rmtree(folder, ignore_errors=True)
    return facing.read_match(reply)


def faced(c: Candidate, out: Path, parts: style.Parts, software: bool, model: str,
          look: bool = True) -> dict:
    """design.ldr turned to face as its set does, written beside it as faced.ldr, and why
    (faced.json): by a look at the design's four sides beside the set's front and corner views
    when it answers, else by their outlines (facing.facing). Done once a design; the bench's
    views are of faced.ldr."""
    said_path = out / "faced.json"
    if said_path.exists() and (out / "faced.ldr").exists():
        return json.loads(said_path.read_text())
    text = (out / "design.ldr").read_text(errors="replace")
    outline = facing.facing(facing.boxes(text, parts),
                            facing.boxes((FILES / c.file).read_text(errors="replace"), parts))
    side = None
    if look:
        sides = bench.render(out / "design.ldr", out / "sides", out / "sides_render.log",
                             software, views=facing.SIDES)
        set_views = [SETS_DIR / c.number / f"set_{v}.png" for v in ("front", "corner")]
        side = _side_matching(clean_name(c.name), set_views, sides, model)
    if side is not None:
        quarter, by = facing.quarter_for(side), "look"
    else:
        quarter, by = outline.quarter, "outline"
    said = {"quarter": quarter, "degrees": 90 * quarter, "by": by,
            "matched": facing.SIDES[side] if side is not None else None,
            "outline": outline.as_dict()}
    (out / "faced.ldr").write_text(facing.turned_text(text, quarter))
    bench._write_json(said_path, said)
    return said


def _any_half(subjects: str) -> list[Candidate]:
    """Named subjects from either half, in the order named."""
    by = {c.number: c for which in HALVES for c in sample(which)}
    named = [s.strip() for s in subjects.split(",") if s.strip()]
    missing = [n for n in named if n not in by]
    if missing:
        raise SystemExit(f"in neither half: {', '.join(missing)}")
    return [by[n] for n in named]


def face_arm(args: argparse.Namespace) -> int:
    """An arm drawn before facing, drawn again faced: each design's views as made kept as
    views_asmade_{view}.png, its faced views drawn as views_{view}.png, a design facing as
    its set already drawn again too. Bare, each drawing takes the GPU's lease for itself (in
    design49 an app started on lavapipe at load 50-120 took 4.5 minutes before its first
    picture); with --software, run it under one `heavy`: every drawing takes its slot.

    Its drawings start the app with a data folder of their own (RENDER_DATA): the shared
    probe data folder holds hundreds of custom parts, and an app started on it under load
    had loaded none of its model after 11 minutes (design49), where a fresh one draws in 4."""
    os.environ["XDG_DATA_HOME"] = str(RENDER_DATA)
    RENDER_DATA.mkdir(parents=True, exist_ok=True)
    folder = arm_dir(args.date, args.arm)
    wanted = _any_half(args.subjects) if args.subjects else sample(args.which, args.first)
    parts = style.Parts()

    def one_design(c: Candidate) -> str:
        out = folder / c.number
        record = _record_of(out)
        if record is None or not record.get("design", {}).get("model") \
                or not (out / "design.ldr").exists():
            return f"{c.number}: no design"
        if (out / "faced.json").exists() and all((out / f"views_{v}.png").exists()
                                                 for v in VIEWS):
            return f"{c.number}: faced already ({json.loads((out / 'faced.json').read_text())['degrees']})"
        for v in VIEWS:
            made, kept_as = out / f"views_{v}.png", out / f"views_asmade_{v}.png"
            if made.exists() and not kept_as.exists():
                made.rename(kept_as)
            elif made.exists():
                made.unlink()
        said = faced(c, out, parts, args.software, args.judge_model, not args.dry_run)
        # Drawn again even when not turned, so every design of a comparison is drawn by the
        # same renderer: an arm's views as made may be lavapipe's, and `face` on the GPU.
        bench.render(out / "faced.ldr", out / "views", out / "views_render.log", args.software)
        drawn = all((out / f"views_{v}.png").exists() for v in VIEWS)
        return (f"{c.number}: turned {said['degrees']} by {said['by']} (its {said['matched']} "
                "side is what the set's front view shows)"
                + ("" if drawn else f"; NOT drawn, see {out / 'views_render.log'}"))

    with ThreadPoolExecutor(max_workers=max(1, args.jobs)) as workers:
        for line in workers.map(one_design, wanted):
            print(line, flush=True)
    return 0


# -- an arm's run ---------------------------------------------------------------


def arm_dir(date: str, arm: str) -> Path:
    return RESULTS / f"realset-{date}-{arm}"


def _held_out_said(log: str, number: str) -> bool:
    return f"real sets: holding out {number}" in log


# -- the owner's path: the app as a connector tab -----------------------------

# The relay's account helper and server, of this checkout: the relay is the
# deployment's code, never an arm's.
RELAY_ACCOUNT = ROOT / "tools" / "web" / "relay_account.mjs"
RELAY_SERVER = ROOT / "tools" / "web" / "relay_server.mjs"
# Claude Code waits this long for a tool, as the app's own session does
# (src/ai/claude_code.gd TOOL_TIMEOUT_MS); the relay makes a long call a job.
TOOL_TIMEOUT_MS = 600000
# How long a tab may take to sign in and switch its connector on.
TAB_WAIT_S = 300
# Who may see what the session is given: Claude Code, never the project's keys.
SECRETS = re.compile(r"^(SUPABASE_|RESEND_|VERCEL_|BW_)|SECRET")


def _node(*args: str, timeout: int = 120) -> subprocess.CompletedProcess:
    return subprocess.run(["node", f"--env-file={ROOT / '.env'}", *args], cwd=ROOT,
                          capture_output=True, text=True, timeout=timeout)


def _until(test, seconds: float, every: float = 2.0) -> bool:
    end = time.time() + seconds
    while time.time() < end:
        if test():
            return True
        time.sleep(every)
    return False


def _as_claude(origin: str, token: str, method: str, params: dict) -> dict:
    """One MCP request to the relay as the account's Claude, or {} when it failed."""
    body = json.dumps({"jsonrpc": "2.0", "id": 1, "method": method, "params": params}).encode()
    asked = urllib.request.Request(f"{origin}/api/mcp", data=body, method="POST", headers={
        "content-type": "application/json", "accept": "application/json",
        "authorization": f"Bearer {token}"})
    try:
        with urllib.request.urlopen(asked, timeout=60) as answer:
            return json.loads(answer.read().decode())
    except (OSError, ValueError):
        return {}


def _tab_open(origin: str, token: str) -> bool:
    """Whether the account has a tab listening, as the relay's tabs tool says."""
    said = _as_claude(origin, token, "tools/call", {"name": "tabs", "arguments": {}})
    result = said.get("result") or {}
    text = " ".join(b.get("text", "") for b in result.get("content", []) if isinstance(b, dict))
    return not result.get("isError") and ("tab is open" in text or "tabs are open" in text)


def _save_end(port: int, name: str) -> dict:
    """The bench's own save of what the session left, which no gate may lose.

    A session's save on a bench run waits on the app's gates (CommandSocket.bench_run): the
    features not settled, the parts BrickBench would count as pieces. The harness's save after
    the session is not the session's, and a refusal there measured nothing and kept no model at
    all: 8 sessions of design32-35 over features not settled, design42's 42061-1 over one gear
    (the app now saves without what the exact check finds at fault, design43). So: the features
    are skipped, which lays nothing and takes off any piece the gate laid, and the save asked
    again; the pieces gate saves at its third asking.

    It asks the app to finish the design's plain faces as it saves ("finish", FacesFinish), as
    the app does itself at the save that ends the design chain: a session that stopped before
    the chain's end is finished as one that saw it through."""
    saved = _ask_app(port, "save_model", {"name": name, "finish": True}, FINISH_WAIT)
    for _ in range(3):
        said = json.dumps(saved.get("content") or saved.get("error") or "")
        if "Not saved yet" not in said:
            break
        if "not settled" in said:
            _ask_app(port, "settle_feature", {"feature": "all", "verdict": "skip",
                                               "reason": "the bench saves the model the session left"})
        saved = _ask_app(port, "save_model", {"name": name, "finish": True}, FINISH_WAIT)
    return saved


# A save that finishes the faces checks the model by its parts' real shapes three to five times.
FINISH_WAIT = 600


def _ask_app(port: int, tool: str, arguments: dict, wait: float = 180) -> dict:
    """One call on the app's own port (src/net/command_socket.gd), as tools/brick.py makes one."""
    with socket.create_connection(("127.0.0.1", port), timeout=wait) as sock:
        sock.sendall(json.dumps({"id": 1, "tool": tool, "input": arguments}).encode() + b"\n")
        got = b""
        while b"\n" not in got:
            chunk = sock.recv(1 << 16)
            if not chunk:
                break
            got += chunk
    return json.loads(got.split(b"\n", 1)[0] or b"{}")


def _stop(process: subprocess.Popen | None) -> None:
    """A process started in a session of its own, and everything it started."""
    if process is None or process.poll() is not None:
        return
    for sig, wait in ((signal.SIGTERM, 30), (signal.SIGKILL, 10)):
        try:
            os.killpg(process.pid, sig)
        except ProcessLookupError:
            return
        try:
            process.wait(wait)
            return
        except subprocess.TimeoutExpired:
            continue


def _parts_of(model: Path) -> list[str]:
    """A saved model's part lines, sorted: what it is, whatever the file's header says."""
    if not model.exists():
        return []
    return sorted(line.strip() for line in model.read_text(errors="replace").splitlines()
                  if re.match(r"^1 .*\.dat\s*$", line.strip(), re.I))


def _changed_anything(stream: Path) -> bool:
    """Whether a session called any tool that changes the model (none read-only by its
    annotations, tools/mcp_tools.json), from its stream."""
    tools = json.loads((ROOT / "tools" / "mcp_tools.json").read_text())
    looks = {t["name"] for t in tools if (t.get("annotations") or {}).get("readOnlyHint")}
    for line in stream.read_text(errors="replace").splitlines() if stream.exists() else []:
        try:
            content = (json.loads(line).get("message") or {}).get("content")
        except (ValueError, AttributeError):
            continue
        for block in content if isinstance(content, list) else []:
            if block.get("type") == "tool_use":
                name = str(block.get("name", "")).rsplit("__", 1)[-1]
                if name not in looks and name not in ("tabs", "select_tab", "job"):
                    return True
    return False


def _tab_home(data_home: Path, app_port: int) -> Path:
    """A relay design's tab's own XDG_DATA_HOME, made: its port and random letters, never the
    subject. The app says where it keeps a model in its answers ("Written to robin.ldr, with
    the app's models (/…/relay-41587-1-13211/godot/app_userdata/…)"), so a folder named for
    the subject told every session of round fifty-one its held-out set's number, 534 answers
    in 168 sessions, and d51l2's Robin said so: "A file path in the app named BrickHeadz set
    41587 (Robin), so I built the character." Random as well as the port's: a port is lent
    again, and a folder kept from an earlier design would hand over its models."""
    return Path(tempfile.mkdtemp(prefix=f"relay-{app_port}-", dir=data_home))


def _two_ports() -> tuple[int, int]:
    """The relay's port and the app's. A worker's ports from its last design are its own
    again, but the servers there closed connections, and a port waits out TIME_WAIT for a
    minute before bench's check will bind it: 7630's second design found no free port in
    four (2026-10-26). So it waits for them, up to three minutes."""
    end = time.time() + 180
    while True:
        taken: list[int] = []
        try:
            taken.append(bench._free_port())
            taken.append(bench._free_port())
            return taken[0], taken[1]
        except SystemExit:
            for port in taken:
                bench._port_back(port)
            if time.time() > end:
                raise
            time.sleep(10)


def _session_end(stream: Path) -> dict:
    """The end of a Claude Code session, from its stream-json: the result event."""
    if not stream.exists():
        return {}
    for line in reversed(stream.read_text(errors="replace").splitlines()):
        try:
            said = json.loads(line)
        except ValueError:
            continue
        if said.get("type") == "result":
            return said
    return {}


# What a session's tool call answers when the relay itself could not reach
# Supabase (tools/web/relay_server.mjs), as Claude Code words it.
RELAY_LOST = '{"error":"fetch failed"}'


def relay_lost(stream: Path) -> bool:
    """Whether a session ended on the relay's lost connection: its last tool answer is the
    relay failing to reach Supabase. critic315's excavator stopped so after 8 minutes, said
    "the Brickworks app stopped answering" and was recorded as a design with no model
    (2026-10-28), while this box could reach no Cloudflare address, the Supabase hosts
    among them, on and off from about 08:21Z to 10:31Z, for every arm at once."""
    last = ""
    for line in stream.read_text(errors="replace").splitlines() if stream.exists() else []:
        try:
            content = (json.loads(line).get("message") or {}).get("content")
        except (ValueError, AttributeError):
            continue
        for block in content if isinstance(content, list) else []:
            if isinstance(block, dict) and block.get("type") == "tool_result":
                said = block.get("content")
                last = (" ".join(b.get("text", "") for b in said if isinstance(b, dict))
                        if isinstance(said, list) else str(said))
    return RELAY_LOST in last


# What Claude Code answers a call to a tool the session does not have.
NO_SUCH_TOOL = "No such tool available"


class NoToolReached(SystemExit):
    """A session that reached none of the app's tools: no design, and not the machine's
    fault for long, so it is designed again at once."""


def no_tool_reached(stream: Path) -> bool:
    """Whether a session called tools and every one answered that there is no such tool.
    d9base's 21023-1 asked for the app's tools without their mcp__brickworks__ prefix four
    times and ended in 23 s with no model, while 70 of them were connected; designed
    again on the same snapshot it built (2026-11-02). Nine more sessions of that round
    missed so 1-3 times at their start and recovered."""
    answers: list[str] = []
    for line in stream.read_text(errors="replace").splitlines() if stream.exists() else []:
        try:
            content = (json.loads(line).get("message") or {}).get("content")
        except (ValueError, AttributeError):
            continue
        for block in content if isinstance(content, list) else []:
            if isinstance(block, dict) and block.get("type") == "tool_result":
                said = block.get("content")
                answers.append(" ".join(b.get("text", "") for b in said if isinstance(b, dict))
                               if isinstance(said, list) else str(said))
    return bool(answers) and all(NO_SUCH_TOOL in a for a in answers)


def design_via_relay(subject: suite.Subject, run_dir: Path, timeout: int, app: Path,
                     instructions: str = "all", claude_code: bool = True,
                     software: bool = False) -> dict:
    """One brief designed as the owner designs: Claude through the connector relay, the
    app a signed-in tab of a throwaway account. Recorded in design.json as bench.design
    records one, with the session's own stream beside it (session.jsonl). `software`:
    the tab's pictures drawn on lavapipe in this run's heavy slot, not on the GPU's
    queue (bench.drawer), so the session waits for a picture no longer than a window."""
    done = run_dir / "design.json"
    if done.exists():
        return json.loads(done.read_text())
    relay_port, app_port = _two_ports()
    origin = f"http://127.0.0.1:{relay_port}"
    tab_home = _tab_home(Path(os.environ["XDG_DATA_HOME"]), app_port)
    user_dir = tab_home / "godot" / "app_userdata" / "Brickworks"
    log, stream, relay_log = run_dir / "design.log", run_dir / "session.jsonl", run_dir / "relay.log"
    relay = tab = None
    account: dict = {}
    result: dict = {}
    sha = bench.commit(app)
    bench.say(f"design {subject.id} via the relay: ports {relay_port} and {app_port}, "
              f"instructions {instructions}, {'' if claude_code else 'no '}Claude Code in the "
              f"tab, up to {timeout // 60} min")
    try:
        with relay_log.open("w") as out:
            relay = subprocess.Popen(
                ["node", f"--env-file={ROOT / '.env'}", str(RELAY_SERVER), str(relay_port), "--live-db",
                 *(["--instructions=none"] if instructions == "none" else [])],
                cwd=ROOT, stdout=out, stderr=subprocess.STDOUT, start_new_session=True)
        if not _until(lambda: "functions on" in relay_log.read_text(errors="replace"), 30, 0.5):
            raise SystemExit(f"design {subject.id}: the relay never listened; see {relay_log}")
        opened = _node(str(RELAY_ACCOUNT), "open", f"--origin={origin}")
        if opened.returncode != 0:
            raise SystemExit(f"design {subject.id}: no throwaway account: {opened.stderr[-400:]}")
        account = json.loads(opened.stdout.strip().splitlines()[-1])
        # Signed in as a returning visitor's app is (src/account/account.gd).
        user_dir.mkdir(parents=True, exist_ok=True)
        (user_dir / "session.json").write_text(json.dumps(account["kept"]))
        with log.open("w") as out:
            tab = subprocess.Popen(
                ["godot", "--headless", "--path", str(app), "--log-file",
                 str(run_dir / "godot_design.log"), "--", f"--mcp={app_port}", "--assistant=on",
                 "--signed-in", f"--held-out={subject.id}", f"--held-out-name={subject.title}",
                 "--draw-by=" + json.dumps(bench.drawer(software))],
                cwd=app, stdout=out, stderr=subprocess.STDOUT, start_new_session=True,
                env=_tab_env(bench._billing_free_env(XDG_DATA_HOME=str(tab_home),
                                                     BRICKWORKS_API=origin,
                                                     MESA_VK_WSI_DEBUG="sw"),
                             tab_home, claude_code))
        if not _until(lambda: tab.poll() is None and _tab_open(origin, account["token"]),
                      TAB_WAIT_S, 3.0):
            raise SystemExit(f"design {subject.id}: the tab never switched its connector on; "
                             f"see {log}")
        config = run_dir / "relay-mcp.json"
        config.write_text(json.dumps({"mcpServers": {"brickworks": {
            "type": "http", "url": f"{origin}/api/mcp", "timeout": TOOL_TIMEOUT_MS,
            "headers": {"Authorization": f"Bearer {account['token']}"}}}}))
        env = {k: v for k, v in bench._billing_free_env().items() if not SECRETS.search(k)}
        env.update(MCP_TOOL_TIMEOUT=str(TOOL_TIMEOUT_MS), MCP_TIMEOUT="120000")
        started = time.time()
        # As the app starts its own session (src/ai/claude_code.gd arguments), the
        # relay its only server and its tools all it may use; in the arm's checkout,
        # as the bench's session is.
        with stream.open("w") as said:
            status = subprocess.run(
                ["timeout", "--kill-after=30", str(timeout), "claude", "-p", subject.brief,
                 "--mcp-config", str(config), "--strict-mcp-config", "--tools", "",
                 "--restricted", "--allowedTools", "mcp__brickworks",
                 "--output-format", "stream-json", "--verbose"],
                cwd=app, env=env, stdout=said, stderr=subprocess.STDOUT).returncode
        seconds = time.time() - started
        ended = _session_end(stream)
        if ended.get("is_error") and "API Error" in str(ended.get("result", "")):
            # Claude's service failed (529 Overloaded), not the design: not recorded,
            # so the same command tries it again.
            raise SystemExit(f"design {subject.id}: {str(ended.get('result'))[:160]}")
        if relay_lost(stream):
            # Nor did the design end itself: the relay lost Supabase under it.
            raise SystemExit(f"design {subject.id}: the relay lost Supabase and the session "
                             "ended on it; not recorded")
        if no_tool_reached(stream):
            kept = stream.with_name(f"session.no-tool-{int(started)}.jsonl")
            stream.rename(kept)
            raise NoToolReached(f"design {subject.id}: the session reached none of the app's "
                                f"tools; not recorded, kept as {kept.name}")
        ldr = run_dir / "design.ldr"
        name = f"realset-{subject.id}-{app_port}.ldr"
        saved: dict = {}
        try:
            saved = _save_end(app_port, name)
        except (OSError, ValueError) as trouble:
            bench.say(f"design {subject.id}: the tab would not save: {trouble}")
        kept = user_dir / "models" / name
        # The tab opens on a first visit's example, which is no design: a session
        # that changed nothing leaves it there, and has made no model.
        if kept.exists() and _parts_of(kept) and _changed_anything(stream):
            shutil.copy(kept, ldr)
        result = {
            "status": status, "seconds": round(seconds, 1), "timed_out": status in (124, 137),
            "design_seconds": int(ended["duration_ms"] / 1000) if ended.get("duration_ms") else None,
            "commit": sha, "port": app_port, "relay_port": relay_port, "via": "relay",
            "instructions": instructions, "model": ldr.exists() and ldr.stat().st_size > 0,
            **({} if claude_code else {"claude_code": False}),
            **({} if app == ROOT else {"app": str(app)}),
            "finished": (f"claude code ok={not ended.get('is_error', True)} "
                         f"turns={ended.get('num_turns')} {ended.get('subtype', '')}: "
                         f"{str(ended.get('result', ''))[:240]}") if ended else "",
            "saved": json.dumps(saved.get("content") or saved.get("error") or "")[:200],
            "transcript": str(stream),
        }
    finally:
        _stop(tab)
        if account.get("user"):
            closed = _node(str(RELAY_ACCOUNT), "close", f"--user={account['user']}")
            result["account_deleted"] = closed.returncode == 0
            if closed.returncode != 0:
                bench.say(f"design {subject.id}: the throwaway account {account.get('email')} "
                          f"was NOT deleted: {closed.stdout} {closed.stderr[-300:]}")
        _stop(relay)
        bench._port_back(relay_port)
        bench._port_back(app_port)
    result["pictures_given_up"] = bench.pictures_given_up(run_dir / "godot_design.log")
    result["pictures_waited"] = bench.pictures_waited(run_dir / "godot_design.log")
    result["drawn_in"] = "software" if software else "gpu"
    bench._write_json(done, result)
    shutil.rmtree(tab_home, ignore_errors=True)
    bench.say(f"design {subject.id} via the relay: status {result['status']} in "
              f"{result['seconds'] / 60:.1f} min, {'a model' if result['model'] else 'NO MODEL'}")
    return result


def _tab_env(env: dict[str, str], home: Path, claude_code: bool) -> dict[str, str]:
    """The tab's environment. Without Claude Code it is a browser's, as far as the app
    can tell (ClaudeCode.found() looks on PATH, then where installers put it under
    HOME): a home of its own, and each folder of PATH that holds claude stood in for
    by one with everything else of that folder, so godot, xvfb-run and the rest are
    found as before. The stand-in is the run's, beside the tabs' homes and not in one:
    a home goes when its design ends, and a drawer the tab started still waiting for
    the GPU's lease then found no xvfb-run (44 relay designs' logs end on it,
    2026-10-29 to 11-05). Caches stay where they were, so drawing is no slower."""
    if claude_code:
        return env
    kept = home.parent / "bin-without-claude"
    kept.mkdir(parents=True, exist_ok=True)
    path: list[str] = []
    for folder in env.get("PATH", os.defpath).split(os.pathsep):
        if folder and (Path(folder) / "claude").exists():
            for entry in Path(folder).iterdir():
                if entry.name != "claude" and not os.path.lexists(kept / entry.name):
                    try:
                        (kept / entry.name).symlink_to(entry)
                    except FileExistsError:     # another of the run's tabs, just now
                        pass
            folder = str(kept)
        if folder and folder not in path:
            path.append(folder)
    cache = env.get("XDG_CACHE_HOME") or str(Path(env.get("HOME", Path.home())) / ".cache")
    return {**env, "PATH": os.pathsep.join(path), "HOME": str(home), "XDG_CACHE_HOME": cache}


def one(c: Candidate, args: argparse.Namespace, parts: style.Parts) -> dict:
    """A subject end to end on one arm: the set's side, the design, its pictures, its
    measures, and the judge both orders. Each stage is skipped when its output is there."""
    out = arm_dir(args.date, args.arm) / c.number
    out.mkdir(parents=True, exist_ok=True)
    record_path = out / "record.json"
    if record_path.exists() and not args.rejudge:
        return json.loads(record_path.read_text())
    the_set = set_side(c, parts, args.software, later=args.audit_later)
    plan = (int(the_set["plan"][0]), int(the_set["plan"][1]))
    subject = subject_of(c, plan)
    bench._write_json(out / "brief.json", {"number": c.number, "brief": subject.brief,
                                           "title": subject.title, "kind": c.kind,
                                           "theme": c.theme, "year": c.year})
    canned = bench.CANNED / "design.ldr" if args.dry_run else None
    try:
        if args.via == "relay" and canned is None:
            try:
                made = design_via_relay(subject, out, args.timeout, args.checkout,
                                        args.instructions, not args.no_claude_code,
                                        args.software)
            except NoToolReached as failed:  # once more now, as design9 redid 21023-1 by hand
                bench.say(f"{c.number}: {failed}; designing again")
                made = design_via_relay(subject, out, args.timeout, args.checkout,
                                        args.instructions, not args.no_claude_code,
                                        args.software)
        else:
            made = bench.design(subject, out, args.timeout, canned, app=args.checkout,
                                extra=(f"--held-out-name={subject.title}",))
    except SystemExit as failed:      # the machine failed, not the design: tried again next time
        bench.say(f"{c.number}: {failed}")
        return {}
    log = (out / "design.log").read_text(errors="replace") if (out / "design.log").exists() else ""
    record = {"number": c.number, "name": c.name, "theme": c.theme, "year": c.year,
              "kind": c.kind, "brief": subject.brief, "arm": args.arm, "date": args.date,
              "design": made, "held_out_said": _held_out_said(log, c.number),
              "set": {"parts": c.parts, "plan": the_set["plan"],
                      "measures": the_set.get("measures", {})}}
    if not made.get("model"):
        record["verdicts"] = []
        record["note"] = "no model was produced: every verdict goes to the set"
        bench._write_json(record_path, record)
        return record
    design = out / "design.ldr"
    made["faced"] = faced(c, out, parts, args.software, args.judge_model, not args.dry_run)
    views = bench.render(out / "faced.ldr", out / "views", out / "views_render.log",
                         args.software)
    if len(views) < len(VIEWS) or len(the_set["views"]) < len(VIEWS):
        bench.say(f"{c.number}: missing pictures; see {out}/views_render.log and "
                  f"{SETS_DIR / c.number}/set_render.log")
        return {}
    rows = {} if args.audit_later else audit([design], out / "audit.jsonl",
                                             out / "audit_godot.log")
    record["measures"] = _with_floating(measures(design.read_text(errors="replace"), parts),
                                        rows.get(design.name))
    if args.no_judge:
        bench._write_json(record_path.with_name("unjudged.json"), record)
        return record
    ours_key, set_key = f"{args.arm}:{args.date}:{c.number}", f"set:{c.number}"
    ours = (ours_key, shown(ours_key, views))
    real = (set_key, shown(set_key, [Path(v) for v in the_set["views"]]))
    found = both_orders(subject.brief, c.number, ours, real, out / "judged", args.judge_model,
                        CANNED_PAIR if args.dry_run else None, per_order=args.per_order)
    record["keys"] = {"ours": ours_key, "set": set_key}
    record["verdicts"] = [v.as_dict() for v in found]
    if len(found) < 2 * args.per_order:
        bench.say(f"{c.number}: {len(found)} of {2 * args.per_order} verdicts; run the same "
                  "command again")
        return record
    bench._write_json(record_path, record)
    won = {d: sum(v.winners[d] == ours_key for v in found) for d in DIMS}
    bench.say(f"{c.number} {c.name}: ours won " + ", ".join(f"{d} {won[d]}/{len(found)}"
                                                            for d in DIMS))
    return record


def _imported(checkout: Path) -> None:
    """The arm's checkout with its class list up to date before any design starts. A
    snapshot worktree is never imported by being made, and every design of one that
    wasn't hit a parse error and timed out with nothing made: main292t and design300t,
    2.5 hours each (2026-10-27). fresh_import.sh imports only when the list is behind."""
    script = checkout / "tools" / "fresh_import.sh"
    if not script.exists():
        bench.say(f"{checkout} has no tools/fresh_import.sh: its class list is not checked")
        return
    if subprocess.run(["bash", str(script)], cwd=checkout).returncode:
        raise SystemExit(f"{checkout}: its class list could not be brought up to date")


def run(args: argparse.Namespace) -> int:
    if not args.software and subprocess.run([bench.GPU, "--held"]).returncode == 0:
        bench.say("realset: this run is inside a GPU lease and holds it to the end; run it bare "
                  "and each design and drawing takes the lease for itself")
    if not args.dry_run and not os.environ.get("XDG_DATA_HOME"):
        raise SystemExit("set XDG_DATA_HOME to a folder of this run's: a design must never "
                         "write into the owner's app folder")
    wanted = _wanted(args.which, args.subjects, args.first)
    if args.share:          # "K/N": every Nth subject from the Kth, so a half splits unseen
        k, n = (int(x) for x in args.share.split("/"))
        wanted = wanted[k::n]
    parts = style.Parts()
    out = arm_dir(args.date, args.arm)
    out.mkdir(parents=True, exist_ok=True)
    if args.what == "one":
        if not (out / "arm.json").exists():
            bench._write_json(out / "arm.json", {"arm": args.arm, "checkout": str(args.checkout),
                                                 "commit": bench.commit(args.checkout),
                                                 "date": args.date, "via": args.via,
                                                 "instructions": args.instructions,
                                                 "claude_code": not args.no_claude_code})
        for c in wanted:
            bench.say(f"{c.number} {c.name}: starting")
            try:
                one(c, args, parts)
            except Exception as failed:  # noqa: BLE001 - one subject's fault stops only it
                bench.say(f"{c.number}: failed: {failed!r}")
        return 0
    bench._write_json(out / "arm.json", {"arm": args.arm, "checkout": str(args.checkout),
                                         "commit": bench.commit(args.checkout),
                                         "which": args.which, "date": args.date,
                                         "via": args.via, "instructions": args.instructions,
                                         "claude_code": not args.no_claude_code})
    bench.say(f"realset {args.which}: {len(wanted)} subjects on {args.arm} "
              f"({bench.commit(args.checkout)}), {args.jobs} at a time, into {out}")
    jobs = max(1, min(args.jobs, len(wanted)))
    with ThreadPoolExecutor(max_workers=jobs) as workers:
        list(workers.map(lambda share: _in_a_slot(share, args),
                         [wanted[k::jobs] for k in range(jobs)]))
    done = sum(1 for c in wanted if (out / c.number / "record.json").exists())
    bench.say(f"realset {args.which}: {done} of {len(wanted)} recorded")
    text = report_arm(args.which, args.date, args.arm, args.first)
    (out / _report_name(args)).write_text(text)
    print(text)
    return 0


def _in_a_slot(share: list[Candidate], args: argparse.Namespace) -> int:
    """A worker's subjects end to end, one after another. On the GPU each design and
    each drawing takes the lease for itself and it holds no CPU slot;
    in software it is one `heavy` job, each design, check and drawing taking the slot it
    holds, so it queues for the machine once and --jobs is the slots held."""
    out = arm_dir(args.date, args.arm)
    for c in share:
        (out / c.number).mkdir(parents=True, exist_ok=True)
    command = [*([bench.HEAVY] if args.software else []), sys.executable,
               str(Path(__file__).resolve()), "one",
               "--which", args.which, "--arm", args.arm, "--date", args.date,
               "--judge-model", args.judge_model, "--per-order", str(args.per_order),
               "--subjects", ",".join(c.number for c in share),
               "--checkout", str(args.checkout), "--timeout", str(args.timeout),
               *(["--software"] if args.software else []),
               *(["--audit-later"] if args.audit_later else []),
               *(["--dry-run"] if args.dry_run else []),
               *(["--no-judge"] if args.no_judge else []),
               *(["--rejudge"] if args.rejudge else []),
               "--via", args.via, "--instructions", args.instructions,
               *(["--no-claude-code"] if args.no_claude_code else [])]
    named = ", ".join(c.number for c in share)
    bench.say(f"{named}: queued")
    log_path = out / f"worker-{share[0].number}.log"
    with log_path.open("a") as log:
        status = subprocess.run(command, cwd=ROOT, stdout=log, stderr=subprocess.STDOUT).returncode
    left = [c.number for c in share if not (out / c.number / "record.json").exists()]
    bench.say(f"{named}: ended {status}"
              + (f"; not recorded: {', '.join(left)} (see {log_path})" if left else ""))
    return status


def _report_name(args: argparse.Namespace) -> str:
    return f"report-{args.which}" + (f"-first{args.first}" if args.first else "") + ".md"


def _wanted(which: str, subjects: str, first: int = 0) -> list[Candidate]:
    half = sample(which, first)
    if not subjects:
        return half
    named = [s.strip() for s in subjects.split(",") if s.strip()]
    by = {c.number: c for c in half}
    missing = [n for n in named if n not in by]
    if missing:
        raise SystemExit(f"not in the {which} half: {', '.join(missing)}")
    return [by[n] for n in named]


def audit_later(args: argparse.Namespace) -> int:
    """The build check's reading of every recorded design of an arm, and of each set,
    that a run left for later (--audit-later): run under one `heavy`, each model's
    check takes the slot it holds. The records' measures gain their floating parts."""
    parts = style.Parts()
    done = 0
    for c in _wanted(args.which, args.subjects, args.first):
        where = SETS_DIR / c.number / "set.json"
        if where.exists():
            record = json.loads(where.read_text())
            if "floating" not in record.get("measures", {}):
                source = FILES / c.file
                rows = audit([source], SETS_DIR / c.number / "audit.jsonl",
                             SETS_DIR / c.number / "audit_godot.log")
                record["measures"] = _with_floating(
                    measures(source.read_text(errors="replace"), parts), rows.get(source.name))
                bench._write_json(where, record)
        out = arm_dir(args.date, args.arm) / c.number
        path = out / "record.json"
        if not path.exists():
            continue
        record = json.loads(path.read_text())
        theirs = json.loads(where.read_text()).get("measures", {}) if where.exists() else {}
        record["set"]["measures"] = theirs or record["set"].get("measures", {})
        design = out / "design.ldr"
        if design.exists() and "floating" not in record.get("measures", {}):
            rows = audit([design], out / "audit.jsonl", out / "audit_godot.log")
            record["measures"] = _with_floating(
                measures(design.read_text(errors="replace"), parts), rows.get(design.name))
        bench._write_json(path, record)
        done += 1
    bench.say(f"audit: {done} records read again")
    text = report_arm(args.which, args.date, args.arm, args.first)
    (arm_dir(args.date, args.arm) / _report_name(args)).write_text(text)
    print(text)
    return 0


# -- calibration ----------------------------------------------------------------


def calibrate_half(args: argparse.Namespace) -> int:
    """Each set of the half against a naive stack of itself, both orders: the judge must
    name the set on every dimension, or a win rate against sets means nothing."""
    wanted = _wanted(args.which, args.subjects, args.first)
    parts = style.Parts()
    colours = calibrate.palette()

    def pair(c: Candidate) -> list[pairwise.Verdict]:
        the_set = set_side(c, parts, args.software, measure=False)
        where = SETS_DIR / c.number
        naive = where / "naive.ldr"
        if not naive.exists():
            made, said = calibrate.naive_stack((FILES / c.file).read_text(errors="replace"),
                                               parts, colours)
            naive.write_text(made)
            bench._write_json(where / "naive.json", {"made": said})
        views = bench.render(naive, where / "naive", where / "naive_render.log", args.software)
        if len(views) < len(VIEWS):
            bench.say(f"{c.number}: no pictures of the naive stack")
            return []
        plan = (int(the_set["plan"][0]), int(the_set["plan"][1]))
        real = (f"set:{c.number}", shown(f"set:{c.number}", [Path(v) for v in the_set["views"]]))
        stack = (f"naive:{c.number}", shown(f"naive:{c.number}", views))
        return both_orders(brief(c, plan), c.number, real, stack, where / "calibration",
                           args.judge_model, CANNED_PAIR if args.dry_run else None)

    with ThreadPoolExecutor(max_workers=max(1, args.jobs)) as workers:
        found = [v for got in workers.map(pair, wanted) for v in got]
    text = calibration_report(wanted, found)
    SETS_DIR.mkdir(parents=True, exist_ok=True)
    (SETS_DIR / f"calibration-{args.which}.md").write_text(text)
    print(text)
    return 0


def calibration_report(wanted: list[Candidate], found: list[pairwise.Verdict]) -> str:
    right = {d: sum(v.winners[d].startswith("set:") for v in found) for d in DIMS}
    every = sum(right.values())
    of = len(found) * len(DIMS)
    low, high = pairwise.wilson(every, of)
    out = [f"# The judge on real sets against naive stacks of themselves ({len(wanted)} sets)", "",
           f"Verdicts naming the set: {pairwise.share(every, of)}, 95% {100 * low:.0f}-"
           f"{100 * high:.0f}%.", "", "| dimension | verdicts naming the set |", "|---|---|"]
    out += [f"| {d} | {pairwise.share(right[d], len(found))} |" for d in DIMS]
    out += ["", "| set | name | verdicts | overall to the set |", "|---|---|---|---|"]
    for c in wanted:
        mine = [v for v in found if v.first.endswith(f":{c.number}")]
        out.append(f"| {c.number} | {c.name} | {len(mine)} | "
                   f"{sum(v.winners['overall'].startswith('set:') for v in mine)} |")
    return "\n".join(out) + "\n"


# -- reading an arm -------------------------------------------------------------


def records(which: str, date: str, arm: str, first: int = 0) -> list[dict]:
    out = []
    for c in sample(which, first):
        path = arm_dir(date, arm) / c.number / "record.json"
        if path.exists():
            out.append(json.loads(path.read_text()))
    return out


def shares(found: list[dict], dim: str) -> list[float]:
    """Per subject, the share of its verdicts our design won on one dimension; a subject
    with no model counts 0, as the person got nothing."""
    out = []
    for r in found:
        said = r.get("verdicts", [])
        ours = r.get("keys", {}).get("ours")
        if not said:
            out.append(0.0)
            continue
        out.append(sum(v["winners"][dim] == ours for v in said) / len(said))
    return out


def win_rate(values: list[float]) -> tuple[float, float, float]:
    """The mean share and its 95% Wilson interval over subjects."""
    if not values:
        return (float("nan"), 0.0, 1.0)
    n, z = len(values), 1.96
    p = sum(values) / n         # pairwise.wilson's formula, for a share that need not be whole
    centre = (p + z * z / (2 * n)) / (1 + z * z / n)
    half = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / (1 + z * z / n)
    return (p, max(0.0, centre - half), min(1.0, centre + half))


def _median(values: list[float]) -> float | None:
    values = [v for v in values if v is not None]
    return statistics.median(values) if values else None


def _cell(value: float | None, share: bool) -> str:
    if value is None:
        return ""
    return f"{100 * value:.0f}%" if share else f"{value:.1f}" if value % 1 else f"{value:.0f}"


SHARE_MEASURES = {"shaped", "one_by_one", "tile", "snot", "angle_parts", "angled",
                  "floating_share"}


def report_arm(which: str, date: str, arm: str, first: int = 0) -> str:
    found = records(which, date, arm, first)
    meta = arm_dir(date, arm) / "arm.json"
    commit = json.loads(meta.read_text()).get("commit", "?") if meta.exists() else "?"
    said = f"{which} half" + (f", its first {first}" if first else "")
    out = [f"# Real sets, {said}: {arm} ({commit}), {date}", "",
           f"{len(found)} of {len(sample(which, first))} subjects recorded; the judge saw each design "
           "and the set both ways round, not told which was which.", "",
           "| dimension | our design preferred | 95% |", "|---|---|---|"]
    for dim in DIMS:
        rate, low, high = win_rate(shares(found, dim))
        out.append(f"| {dim} | {100 * rate:.0f}% | {100 * low:.0f}-{100 * high:.0f}% |")
    orders = [r for r in found if len(r.get("verdicts", [])) == 2]
    same = sum(r["verdicts"][0]["winners"][d] == r["verdicts"][1]["winners"][d]
               for r in orders for d in DIMS)
    first = sum(v["winners"][d] == v["first"] for r in found for v in r.get("verdicts", [])
                for d in DIMS)
    every = sum(len(r.get("verdicts", [])) for r in found) * len(DIMS)
    out += ["", f"The two orders named the same model in {pairwise.share(same, len(orders) * len(DIMS))}"
            f" of dimensions; the model shown first won {pairwise.share(first, every)}."]
    out += ["", "Each subject: building parts (figures left out, as tools/style.py counts), the "
            "design's minutes, and the verdicts our design won of those asked.", "",
            "| set | subject | kind | set's parts | ours | minutes | " + " | ".join(DIMS) + " |",
            "|" + "---|" * (6 + len(DIMS))]
    for r in found:
        ours = r.get("keys", {}).get("ours")
        made = r.get("design", {})
        cells = [f"{sum(v['winners'][d] == ours for v in r.get('verdicts', []))}/"
                 f"{len(r.get('verdicts', []))}" for d in DIMS]
        mins = made.get("design_seconds") or made.get("seconds") or 0
        theirs = r["set"].get("measures", {}).get("parts", r["set"]["parts"])
        out.append(f"| {r['number']} | {r['name']} | {r.get('kind') or ''} | {theirs} | "
                   f"{r.get('measures', {}).get('parts', 0)} | {mins / 60:.0f} | "
                   + " | ".join(cells) + " |")
    out += ["", "What they are made of, the median over subjects: ours, the set's, and the "
            "median of ours minus the set's, subject by subject.", "",
            "| measure | ours | sets | difference |", "|---|---|---|---|"]
    for key in MEASURES:
        ours = [r.get("measures", {}).get(key) for r in found if r.get("measures")]
        theirs = [r["set"]["measures"].get(key) for r in found if r.get("measures")]
        gaps = [a - b for a, b in zip(ours, theirs) if a is not None and b is not None]
        share = key in SHARE_MEASURES
        gap = _median(gaps)
        out.append(f"| {key} | {_cell(_median(ours), share)} | {_cell(_median(theirs), share)} | "
                   + (f"{'+' if gap >= 0 else ''}{_cell(gap, share)}" if gap is not None else "")
                   + " |")
    out += ["", gave_up_said(found)]
    held = [r["number"] for r in found if r.get("design", {}).get("model")
            and not r.get("held_out_said")]
    if held:
        out += ["", f"No hold-out line in the design log of {', '.join(held)}: either the "
                "session never searched the real-set index, or its checkout cannot hold a set "
                "out (src/ai/real_snippets.gd)."]
    return "\n".join(out) + "\n"


def gave_up_said(found: list[dict]) -> str:
    """How many pictures the arm's designs were shown as letters because none came in
    time (run.py's pictures_given_up): a design shown letters judges worse, so a lever
    compared on an arm that had them is compared with that against it."""
    counted = [r for r in found if "pictures_given_up" in r.get("design", {})]
    had = [(r["number"], int(r["design"]["pictures_given_up"])) for r in counted
           if r["design"]["pictures_given_up"]]
    said = (f"Pictures given up for the letters (no drawer in time): "
            f"{sum(n for _, n in had)} over {len(counted)} designs counted")
    said += (", in " + ", ".join(f"{number} ({n})" for number, n in had) if had else ", none")
    if len(counted) < len(found):
        said += f"; {len(found) - len(counted)} recorded before the count was kept"
    return said + "."


# -- what the sessions reached --------------------------------------------------

# A lever is a tool, a pattern or a line of guidance; whether a session ever used it
# is in its transcript, not its pictures. On main's and main2's 88 proof designs
# (design281, 2026-10-26) "angle" was read twice and "round" never, 9 of 300
# features took the app's piece, and 82 designs turned under 5% of their parts off
# the grid where the sets turn a median 11%.
PROJECTS = Path.home() / ".claude" / "projects"


def _turned(sections: object) -> bool:
    """Whether a build's sections turn any of them off the grid: an angle that is not a
    whole number of right angles (a section folded 90 degrees on a hinge is square)."""
    found = list(sections.values()) if isinstance(sections, dict) else sections
    for one in found if isinstance(found, list) else []:
        for key in ("yaw", "pitch", "roll", "degrees"):
            angle = one.get(key, 0) if isinstance(one, dict) else 0
            if isinstance(angle, (int, float)) and abs(angle / 90.0 - round(angle / 90.0)) > 0.01:
                return True
    return False


# The words the connector's working method begins with (src/ai/assistant.gd METHOD).
METHOD_SAID = "How to work here, said once"
BUILDS = ("submit_design", "edit_model")


def session_reach(lines: list[str]) -> dict:
    """What one Claude Code session called, from its transcript's lines: the guide
    sections it read, the builds that turned a section and how many were refused, the
    technique calls, how it settled features, and the floor of its first build. And
    whether it worked by the method (HOW TO WORK): how_real_sets_build_this before its
    first build, review_model, settle_feature, a part count given; and whether a tool's
    answer told it the method. A transcript writes each call more than once; each is
    counted once."""
    calls: dict[str, tuple[str, dict]] = {}
    refused: set[str] = set()
    told = False
    laid: set[str] = set()
    for line in lines:
        message = json.loads(line).get("message", {})
        content = message.get("content") if isinstance(message, dict) else None
        if not isinstance(content, list):
            continue
        for block in content:
            if block.get("type") == "tool_use" and block["id"] not in calls:
                calls[block["id"]] = (block["name"].rsplit("__", 1)[-1], block.get("input", {}))
            elif block.get("type") == "tool_result":
                said = block.get("content")
                if isinstance(said, list):
                    said = " ".join(b.get("text", "") for b in said if isinstance(b, dict))
                if str(said).startswith("Not applied"):
                    refused.add(block.get("tool_use_id"))
                told = told or METHOD_SAID in str(said)
                # A real piece laid: its bricks "as laid", and no refusal of the edit.
                if "as laid" in str(said).lower() and "Not applied" not in str(said):
                    laid.add(block.get("tool_use_id"))
    named = Counter(name for name, _ in calls.values())
    turned = [i for i, (name, given) in calls.items()
              if name in ("submit_design", "edit_model")
              and _turned(given.get("sections", []))]
    first = next((given for name, given in calls.values() if name == "submit_design"), {})
    order = [name for name, _ in calls.values()]
    built = next((i for i, name in enumerate(order) if name in BUILDS), len(order))
    # Each feature by the verdict it ended on (a feature accepted in three calls, adjusting
    # it, is one), over the features the last build listed.
    listed = next((given.get("features") for name, given in reversed(list(calls.values()))
                   if name == "submit_design" and given.get("features")), []) or []
    ended: dict[str, str] = {}
    for name, given in calls.values():
        if name == "settle_feature":
            for one in str(given.get("feature", "")).split(","):
                ended[one.strip().lower()] = str(given.get("verdict"))
    return {"calls": len(calls),
            "method": {"real_first": "how_real_sets_build_this" in order[:built],
                       "reviews": named["review_model"], "settled": named["settle_feature"],
                       "passes": sorted({k for n, g in calls.values() if n == "review_model"
                                         for k in ("assembly", "surface", "creative") if g.get(k)}),
                       "parts": any("parts" in g for n, g in calls.values() if n == "submit_design"),
                       "told": told},
            "guide": sorted({str(g.get("section", "")) for n, g in calls.values()
                             if n == "read_guide"}),
            "turned_builds": len(turned), "turned_refused": len(refused & set(turned)),
            "techniques": {k: named[k] for k in ("find_techniques", "show_technique",
                                                 "place_technique")},
            "placed": sum(1 for i, (name, _) in calls.items()
                          if name == "place_technique" and i in laid),
            "features_listed": len(listed),
            "features_accepted": sum(1 for v in ended.values() if v == "accept"),
            "features": dict(Counter(str(g.get("verdict")) for n, g in calls.values()
                                     if n == "settle_feature")),
            "floor": str(first.get("floor", ""))}


def transcript_of(record: dict) -> Path | None:
    """The session that made a recorded design: its own stream, kept beside it by a run
    --via relay (design.json's `transcript`), or else as Claude Code keeps it under its working
    directory, the checkout whose app designed (design.json's `app`, else the arm's own,
    read from the arm the record names: proof's first ten in main's are t2base's), as
    the transcript whose first message is the brief, the last begun before the design
    was written."""
    kept = record.get("design", {}).get("transcript")
    if kept and Path(kept).exists():
        return Path(kept)
    relayed = _relayed_sessions()
    where = arm_dir(record["date"], record["arm"])
    meta = where / "arm.json"
    checkout = (record.get("design", {}).get("app")
                or (json.loads(meta.read_text()).get("checkout") if meta.exists() else None)
                or str(ROOT))
    design = where / record["number"] / "design.json"
    until = design.stat().st_mtime + 60 if design.exists() else float("inf")
    best: tuple[float, Path] | None = None
    for path in (PROJECTS / re.sub(r"[/.]", "-", str(checkout))).glob("*.jsonl"):
        if path.stem in relayed:
            continue
        with path.open(errors="replace") as lines:
            for line in lines:
                said = json.loads(line)
                if said.get("type") != "user":
                    continue
                if said.get("message", {}).get("content") == record["brief"]:
                    began = datetime.datetime.fromisoformat(
                        said["timestamp"].replace("Z", "+00:00")).timestamp()
                    if began <= until and (best is None or began > best[0]):
                        best = (began, path)
                break
    return best[1] if best else None


def _relayed_sessions() -> set[str]:
    """The Claude Code sessions of runs --via relay, by id: each is kept with its design,
    and runs in the arm's checkout too, where a bench session of the same brief at the
    same time would otherwise be taken for it."""
    found = set()
    for stream in RESULTS.glob("realset-*/*/session.jsonl"):
        with stream.open(errors="replace") as lines:
            first = lines.readline()
        try:
            found.add(str(json.loads(first).get("session_id", "")))
        except ValueError:
            continue
    return found


def turned_share(text: str, parts: style.Parts) -> float:
    """The share of a model's parts turned off its grid (tools/style.py's `angled`)."""
    return float(style.measure(style.read(text), parts).get("angled") or 0.0)


def reach_report(which: str, date: str, arm: str, first: int = 0) -> str:
    found = records(which, date, arm, first)
    parts = style.Parts()
    by = {c.number: c for c in sample(which, first)}
    out = [f"# What {arm}'s sessions reached, {which} half, {date}", "",
           "Each subject: overall verdicts won; the share of parts turned off the grid, "
           "ours and the set's; and from its session's transcript the guide sections read, "
           "builds with a turned or hinged section (refused of them), find/show/place "
           "technique calls, features settled, and the first build's floor. Method: "
           "how_real_sets_build_this before the first build (real), review_model calls, "
           "settle_feature calls, a part count given to submit_design, and whether an answer "
           "told the session the method.", "",
           "| set | overall | turned | set's turned | guide | turned builds | techniques "
           "| features | floor | method |", "|" + "---|" * 10]
    ours_turned, sets_turned, guides, turned_any, placed_any, sessions = [], [], Counter(), 0, 0, 0
    method = Counter()
    real_any, listed, accepted = 0, 0, 0
    for r in found:
        design = arm_dir(date, arm) / r["number"] / "design.ldr"
        mine = turned_share(design.read_text(errors="replace"), parts) if design.exists() else None
        theirs = turned_share((FILES / by[r["number"]].file).read_text(errors="replace"),
                              parts) if r["number"] in by else None
        ours_turned.append(mine)
        sets_turned.append(theirs)
        path = transcript_of(r)
        reach = session_reach(path.read_text(errors="replace").splitlines()) if path else None
        ours = r.get("keys", {}).get("ours")
        won = f"{sum(v['winners']['overall'] == ours for v in r.get('verdicts', []))}/" \
              f"{len(r.get('verdicts', []))}"
        if reach is None:
            out.append(f"| {r['number']} | {won} | {_cell(mine, True)} | {_cell(theirs, True)} "
                       "| no transcript found | | | | | |")
            continue
        sessions += 1
        guides.update(reach["guide"])
        turned_any += reach["turned_builds"] > 0
        placed_any += reach["techniques"]["place_technique"] > 0
        # A real piece in the design: one place_technique laid, or a feature's piece accepted.
        real_any += reach["placed"] > 0 or reach["features_accepted"] > 0
        listed += reach["features_listed"]
        accepted += reach["features_accepted"]
        tech = "/".join(str(reach["techniques"][k]) for k in ("find_techniques", "show_technique",
                                                              "place_technique"))
        feats = ", ".join(f"{k} {v}" for k, v in sorted(reach["features"].items()))
        how = reach["method"]
        method.update({k: int(v) for k, v in {
            "real": how["real_first"], "review": how["reviews"] > 0, "settle": how["settled"] > 0,
            "parts": how["parts"], "told": how["told"], **{p: True for p in how["passes"]}}.items()})
        did = (f"real {'yes' if how['real_first'] else 'no'}, review {how['reviews']}"
               + (f" ({', '.join(how['passes'])})" if how["passes"] else "") + ", "
               f"settle {how['settled']}, parts {'yes' if how['parts'] else 'no'}"
               + (", told" if how["told"] else ""))
        out.append(f"| {r['number']} | {won} | {_cell(mine, True)} | {_cell(theirs, True)} | "
                   f"{', '.join(reach['guide'])} | {reach['turned_builds']} "
                   f"({reach['turned_refused']}) | {tech} | {feats} | {reach['floor']} | {did} |")
    out += ["", f"Turned off the grid, the median: ours {_cell(_median(ours_turned), True)}, the "
            f"sets' {_cell(_median(sets_turned), True)}; ours 5% or more in "
            f"{sum(1 for v in ours_turned if v is not None and v >= 0.05)} of {len(found)}.",
            f"Of {sessions} sessions read: {turned_any} built a turned or hinged section, "
            f"{placed_any} placed a real set's technique; guide sections read by how many: "
            + (", ".join(f"{k} {v}" for k, v in guides.most_common()) or "none") + ".",
            f"The method, of {sessions} sessions: how_real_sets_build_this before the first "
            f"build in {method['real']}, review_model in {method['review']} (an assembly's in "
            f"{method['assembly']}, the surface pass in {method['surface']}, the creative pass in "
            f"{method['creative']}), settle_feature in {method['settle']}, a part count given in "
            f"{method['parts']}; told the method by an answer in {method['told']}.",
            f"A real piece in the design (a place_technique laid, or a feature's piece "
            f"accepted): {real_any} of {sessions} sessions. Features accepted: "
            f"{accepted} of the {listed} the last builds listed"
            + (f" ({100 * accepted / listed:.0f}%)" if listed else "") + "."]
    return "\n".join(out) + "\n"


# -- two arms -------------------------------------------------------------------


def compare(args: argparse.Namespace) -> int:
    arms = [a.strip() for a in args.arms.split(",") if a.strip()]
    if len(arms) != 2:
        raise SystemExit("--arms takes two arms: a,b")
    dates = ([d.strip() for d in args.dates.split(",")] if args.dates else [args.date] * 2)
    a_dir, b_dir = arm_dir(dates[0], arms[0]), arm_dir(dates[1], arms[1])
    out = RESULTS / f"realset-{dates[1]}-{arms[0]}-vs-{arms[1]}"
    tasks = []
    for c in sample(args.which, args.first):
        ra, rb = a_dir / c.number / "record.json", b_dir / c.number / "record.json"
        if not (ra.exists() and rb.exists()):
            continue
        x, y = json.loads(ra.read_text()), json.loads(rb.read_text())
        if not (x.get("keys") and y.get("keys")):
            continue
        xa = (x["keys"]["ours"], shown(x["keys"]["ours"],
                                       [a_dir / c.number / f"views_{v}.png" for v in VIEWS]))
        yb = (y["keys"]["ours"], shown(y["keys"]["ours"],
                                       [b_dir / c.number / f"views_{v}.png" for v in VIEWS]))
        tasks.append((c, x, y, xa, yb))

    def judged(task) -> tuple:
        c, x, y, xa, yb = task
        return (c, x, y, both_orders(x["brief"], c.number, xa, yb, out / c.number,
                                     args.judge_model, CANNED_PAIR if args.dry_run else None))

    with ThreadPoolExecutor(max_workers=max(1, args.jobs)) as workers:
        results = list(workers.map(judged, tasks))
    text = compare_report(arms, dates, results, args.which)
    out.mkdir(parents=True, exist_ok=True)
    (out / _report_name(args)).write_text(text)
    print(text)
    return 0


def paired_gap(a: list[float], b: list[float], draws: int = 2000,
               seed: int = 0) -> tuple[float, float, float]:
    """Mean of a minus b over subjects, with a 95% interval from resampling subjects."""
    gaps = [x - y for x, y in zip(a, b)]
    if not gaps:
        return (float("nan"), float("nan"), float("nan"))
    rng = random.Random(seed)
    means = sorted(sum(rng.choice(gaps) for _ in gaps) / len(gaps) for _ in range(draws))
    return (sum(gaps) / len(gaps), means[int(0.025 * (draws - 1))], means[int(0.975 * (draws - 1))])


# -- fresh verdicts: an arm judged again, and a screen scored over subjects (design34) ----------


def _record_of(folder: Path) -> dict | None:
    """A design's record, or the one a --no-judge run left; None when neither is there."""
    for name in ("record.json", "unjudged.json"):
        if (folder / name).exists():
            return json.loads((folder / name).read_text())
    return None


def _ours_key(record: dict) -> str:
    return (record.get("keys") or {}).get("ours") or f"{record['arm']}:{record['date']}:{record['number']}"


def fresh_outcomes(folder: Path, dim: str, into: str = "judged") -> list[float] | None:
    """One design's fresh verdicts against its set on `dim`, 1.0 where it won, both orders:
    [0.0] when it made no model (the person got nothing), None when there is no record or no
    fresh verdict yet. Verdicts kept under the fixed names are not read."""
    record = _record_of(folder)
    if record is None:
        return None
    if not record.get("design", {}).get("model"):
        return [0.0]
    ours, real = _ours_key(record), f"set:{record['number']}"
    said = kept(folder / into, ours, real) + kept(folder / into, real, ours)
    return [float(v.winners[dim] == ours) for v in said] or None


def judge_arm(args: argparse.Namespace) -> int:
    """Every recorded design of an arm against its set, `--per-order` fresh verdicts each way
    round, into each subject's `--into` folder (judged; another name, e.g. twin, judges the same
    designs again as a second label). Fresh verdicts already there count; none is changed."""
    folder = arm_dir(args.date, args.arm)
    tasks = []
    for c in _wanted(args.which, args.subjects, args.first):
        record = _record_of(folder / c.number)
        if record is None or not record.get("design", {}).get("model"):
            continue
        views = [folder / c.number / f"views_{v}.png" for v in VIEWS]
        the_set = json.loads((SETS_DIR / c.number / "set.json").read_text())
        if not all(p.exists() for p in views) or len(the_set.get("views", [])) < len(VIEWS):
            bench.say(f"{c.number}: missing pictures, not judged")
            continue
        ours = _ours_key(record)
        tasks.append((c, record, (ours, shown(ours, views)),
                      (f"set:{c.number}", shown(f"set:{c.number}", [Path(v) for v in the_set["views"]]))))

    def judged(task: tuple) -> tuple[str, list[pairwise.Verdict]]:
        c, record, ours, real = task
        found = both_orders(record["brief"], c.number, ours, real, folder / c.number / args.into,
                            args.judge_model, CANNED_PAIR if args.dry_run else None,
                            per_order=args.per_order)
        return c.number, found, ours[0]

    with ThreadPoolExecutor(max_workers=max(1, args.jobs)) as workers:
        for number, found, ours in workers.map(judged, tasks):
            won = sum(v.winners["overall"] == ours for v in found)
            print(f"{number}: {len(found)} fresh verdicts in {args.into}/, overall won {won}",
                  flush=True)
    return 0


def _boot_mean(groups: dict[str, dict[str, list[float]]], subjects: list[str],
               rng: random.Random | None = None, memo: dict | None = None) -> float:
    """The mean over subjects of each subject's designs' mean share won; with `rng`, each
    design's verdicts drawn again with replacement each time its subject is drawn."""
    total = 0.0
    for place, subject in enumerate(subjects):
        means = []
        for design, outcomes in groups[subject].items():
            if rng is None:
                means.append(statistics.fmean(outcomes))
                continue
            if (place, design) not in memo:
                memo[(place, design)] = statistics.fmean(rng.choices(outcomes, k=len(outcomes)))
            means.append(memo[(place, design)])
        total += statistics.fmean(means)
    return total / len(subjects)


def interval(a: dict[str, dict[str, list[float]]], b: dict | None = None, boot: int = 2000,
             seed: int = 1, draw: int = 0) -> dict:
    """A win rate over subjects with its bootstrap 95% interval (as photoreal16 scores its
    judge): the subjects drawn again with replacement, then each design's verdicts. With `b`,
    a minus b over the subjects both have, the same subjects drawn for both (paired), each
    side's verdicts drawn apart. `draw` subjects a resample, not as many as there are: the
    interval a screen of that many subjects like these would have."""
    subjects = sorted(set(a) & set(b)) if b is not None else sorted(a)
    if not subjects:
        return {}
    point = _boot_mean(a, subjects) - (_boot_mean(b, subjects) if b is not None else 0.0)
    rng = random.Random(seed)
    found = []
    for _ in range(boot):
        chosen = rng.choices(subjects, k=draw or len(subjects))
        x = _boot_mean(a, chosen, rng, {})
        if b is not None:
            x -= _boot_mean(b, chosen, rng, {})
        found.append(x)
    found.sort()
    low, high = found[round(0.025 * (boot - 1))], found[round(0.975 * (boot - 1))]
    return {"mean": round(point, 4), "low": round(low, 4), "high": round(high, 4),
            "half_width": round((high - low) / 2, 4), "subjects": len(subjects),
            "verdicts": sum(len(o) for s in subjects for o in a[s].values())}


# The kept base (design50). Most of what a round costs is designing its base again, though the
# base is the designer the lever branched from, unchanged from one round to the next. So it is
# designed once, four designs a subject, and kept (KEPT_BASE): the label its designs pool, the
# commit they stand for, and the paths the designer is made of. `pair --label base=kept`
# judges a lever against it; `kept --since REF` lists what changed the designer from the
# commit to REF (a lever's branch point), and the base stands only while that is nothing.
KEPT = "kept"
KEPT_BASE = Path(__file__).resolve().parent / "kept_base.json"


def kept_base() -> dict:
    return json.loads(KEPT_BASE.read_text())


def kept_since(ref: str) -> list[str]:
    """The commits from the kept base's commit to `ref` that touch the designer's paths, one
    line each: a lever branched at `ref` is judged against the kept base only when there are
    none."""
    base = kept_base()
    said = subprocess.run(["git", "-C", str(ROOT), "log", "--oneline", f"{base['commit']}..{ref}",
                           "--", *base["designer_paths"]], capture_output=True, text=True)
    if said.returncode != 0:
        raise SystemExit(f"kept: git log {base['commit']}..{ref}: {said.stderr.strip()}")
    return [line for line in said.stdout.splitlines() if line.strip()]


def kept_arm(args: argparse.Namespace) -> int:
    """`kept`: the kept base, how many of its designs each subject has drawn faced, and with
    --since, whether the designer has changed since."""
    base = kept_base()
    print(f"kept base: {base['what']}\n  commit {base['commit']}, {base['k']} designs a subject, "
          f"label {base['label']}")
    short = []
    for number in base["subjects"]:
        got = len(_pair_designs(KEPT, base["date"], number))
        if got < base["k"]:
            short.append(f"{number} {got}")
    print(f"  {len(base['subjects']) - len(short)} of {len(base['subjects'])} subjects have all "
          f"{base['k']}" + (f"; short: {', '.join(short)}" if short else ""))
    if args.since:
        changed = kept_since(args.since)
        for line in changed:
            print(f"  changed the designer since: {line}")
        if changed:
            print(f"  NOT the designer at {args.since}: design the base again")
            return 1
        print(f"  the designer at {args.since} is the kept base's")
    return 1 if short else 0


def _designs(spec: str, date: str) -> list[tuple[Path, str]]:
    """ARM[@DATE][/INTO] joined by '+': the arm folders a label pools, each with the folder its
    fresh verdicts are in. Arms of one commit pooled give a subject more than one design.
    `kept` is the kept base's label (KEPT_BASE)."""
    out = []
    for one in (kept_base()["label"] if spec == KEPT else spec).split("+"):
        one, _, into = one.partition("/")
        arm, _, when = one.partition("@")
        out.append((arm_dir(when or date, arm), into or "judged"))
    return out


def screen_groups(designs: list[tuple[Path, str]], numbers: list[str],
                  dim: str) -> dict[str, dict[str, list[float]]]:
    """subject -> design (its arm folder's name) -> its fresh verdicts' outcomes on `dim`."""
    found: dict[str, dict[str, list[float]]] = {}
    for folder, into in designs:
        for number in numbers:
            got = fresh_outcomes(folder / number, dim, into)
            if got is not None:
                found.setdefault(number, {})[folder.name] = got
    return found


def screen(args: argparse.Namespace) -> int:
    """Labels' win rates against the set with bootstrap 95% intervals over subjects, each one's
    difference from --base (paired by subject), every pair of labels that judged the same
    designs (twins: the judge's own noise), and with --draw N the half-width N subjects would
    give."""
    labels = dict(spec.split("=", 1) for spec in args.label)
    numbers = [c.number for c in _wanted(args.which, args.subjects, args.first)]
    designs = {name: _designs(spec, args.date) for name, spec in labels.items()}
    base = args.base or next(iter(labels))
    rows: dict = {"labels": labels, "base": base, "dims": {}}

    def span(x: dict) -> str:
        return (f"{100 * x['mean']:+5.1f} ({100 * x['low']:+5.1f} .. {100 * x['high']:+5.1f})"
                if x else "-")

    lines = [f"# Fresh verdicts against the set, {args.which} half: {len(numbers)} subjects asked",
             "", "Each label's win rate is the mean over subjects of the share of fresh verdicts"
             " its design(s) won, both orders, with a bootstrap 95% interval over subjects and"
             " verdicts. A label with no model on a subject counts 0 there.", ""]
    for dim in args.dims.split(","):
        groups = {name: screen_groups(d, numbers, dim) for name, d in designs.items()}
        found = {name: {"all": interval(g)} for name, g in groups.items()}
        lines += [f"## {dim}", "", f"{'label':10s} {'subjects':>8s} {'verdicts':>8s}  win rate % (95%)"]
        for name, g in groups.items():
            row = found[name]["all"]
            lines.append(f"{name:10s} {row.get('subjects', 0):8d} {row.get('verdicts', 0):8d}  {span(row)}")
        for name, g in groups.items():
            if name != base and groups[base]:
                found[name]["vs_base"] = interval(g, groups[base])
                lines.append(f"  {name} minus {base}, paired by subject: {span(found[name]['vs_base'])}")
        names = list(groups)
        for i, one in enumerate(names):
            for two in names[i + 1:]:
                if [f for f, _ in designs[one]] != [f for f, _ in designs[two]]:
                    continue
                twin = interval(groups[one], groups[two])
                found.setdefault("twins", []).append({"a": one, "b": two, **twin})
                inside = (found[two]["all"]["low"] <= found[one]["all"]["mean"] <= found[two]["all"]["high"]
                          and found[one]["all"]["low"] <= found[two]["all"]["mean"] <= found[one]["all"]["high"])
                lines.append(f"  twins {one} and {two} (the same designs, judged apart): "
                             f"{span(twin)}, {'each inside' if inside else 'NOT each inside'} the "
                             f"other's interval; tells apart {100 * twin['half_width']:.1f} points")
        if args.draw:
            for name, g in groups.items():
                if name != base and groups[base]:
                    wide = interval(g, groups[base], draw=args.draw)
                    lines.append(f"  {name} minus {base} as {args.draw} subjects like these: "
                                 f"half-width {100 * wide.get('half_width', 0):.1f} points")
        rows["dims"][dim] = found
        lines.append("")
    text = "\n".join(lines)
    if args.out:
        Path(args.out).write_text(text + "\n")
        bench._write_json(Path(args.out).with_suffix(".json"), rows)
    print(text)
    return 0


# -- pair: two labels' designs head to head, the set's views as references ------------------
#
# design48's A/A (the same code against itself, one design a subject an arm) scored -390 ELO
# on 8 subjects, beyond the interval the score gave it: the judge is near certain between two
# designs (5 of 8 subjects went 8 verdicts to 0), so a subject's verdict is which design was
# better, and with one design an arm that is a coin the lever does not throw. `pair` judges
# every design of a label against every design of the other (and, with --within, of its
# own), both orders, `--per-order` fresh verdicts each way; a subject's change is the mean
# ELO of the lever's designs minus the base's (Bradley-Terry over all of them); and the run
# spread in its interval is measured from the round's own designs of one code (pairwise.
# run_spread over each label's designs) unless --run-sd says it.

PAIR_FRESH = FRESH + " (pair)"
PAIR_SCALE = "the brief's own size, the real set's"


def _pair_designs(spec: str, date: str, number: str) -> list[tuple[str, tuple[Path, ...], int]]:
    """A label's designs of one subject: (key, its views, its parts), each arm pooled in the
    label (ARM[@DATE] joined by '+') that has a model and its views drawn faced (faced.json:
    a design drawn as made beside one drawn faced is the bias facing takes out)."""
    out = []
    for folder, _into in _designs(spec, date):
        record = _record_of(folder / number)
        if record is None or not record.get("design", {}).get("model"):
            continue
        if not (folder / number / "faced.json").exists():
            bench.say(f"{folder.name}/{number}: not faced yet (realset face); left out")
            continue
        views = tuple(folder / number / f"views_{v}.png" for v in VIEWS)
        if not all(p.exists() for p in views):
            continue
        out.append((_ours_key(record), views, int(record.get("measures", {}).get("parts", 0))))
    return out


def _pair_kept(into: Path, a: str, b: str) -> list[pairwise.Verdict]:
    out = []
    for path in sorted(into.glob("fresh-*.json")) if into.exists() else ():
        said = json.loads(path.read_text())
        if said.get("blind") == PAIR_FRESH and said["first"] == a and said["second"] == b:
            out.append(pairwise.Verdict.from_dict(said))
    return out


def _pair_ask(record: dict, refs: tuple[judge.Picture, ...], first: tuple, second: tuple,
              into: Path, model: str, canned: Path | None = None) -> pairwise.Verdict | None:
    """One ordered pair asked once with pairwise.py's prompt and the set's views as its
    references, every picture under a fresh name in a fresh folder (_fresh)."""
    (a_key, a_views, a_parts), (b_key, b_views, b_parts) = first, second
    a_pics = tuple(judge.Picture(p, w.what) for p, w in zip(a_views, shown(a_key, list(a_views))))
    b_pics = tuple(judge.Picture(p, w.what) for p, w in zip(b_views, shown(b_key, list(b_views))))
    error = ""
    for attempt in (1, 2):
        folder, (r_seen, a_seen, b_seen) = _fresh(refs, a_pics, b_pics)
        text = pairwise.prompt(record["name"], record["brief"], PAIR_SCALE, list(r_seen),
                               pairwise.Shown(a_seen, a_parts, ""),
                               pairwise.Shown(b_seen, b_parts, ""))
        try:
            if canned is not None:
                reply, seconds = json.loads(canned.read_text()), 0.0
            else:
                bench.say(f"pair {record['number']}: {pairwise.opaque(a_key)} v "
                          f"{pairwise.opaque(b_key)} (attempt {attempt})")
                reply, seconds = judge.call(text, folder, [folder], model=model,
                                            schema=pairwise.SCHEMA)
            verdict = pairwise.parse(reply, a_key, b_key)
        except (RuntimeError, subprocess.TimeoutExpired, json.JSONDecodeError,
                ValueError) as failed:
            error = str(failed)
            continue
        finally:
            shutil.rmtree(folder, ignore_errors=True)
        used = sorted((reply.get("modelUsage") or {}).keys()) if isinstance(reply, dict) else []
        into.mkdir(parents=True, exist_ok=True)
        (into / "prompt_example.txt").write_text(text)
        bench._write_json(into / f"fresh-{secrets.token_hex(6)}.json", {
            **verdict.as_dict(), "blind": PAIR_FRESH,
            "model": ", ".join(used) or ("canned" if canned else model),
            "seconds": round(seconds, 1)})
        return verdict
    bench.say(f"pair {record['number']}: no readable reply ({error[:160]})")
    return None


def pair_pairs(lev: list, base: list, within: bool) -> list[tuple]:
    """The unordered pairs a subject is judged on: each lever design against each base design,
    and with `within` each label's designs against each other (what measures the run spread)."""
    pairs = [(x, y) for x in lev for y in base]
    if within:
        for side in (lev, base):
            pairs += [(side[i], side[j]) for i in range(len(side)) for j in range(i + 1, len(side))]
    return pairs


def pair_score(rows: dict[str, dict], run_sd: float | None, groups_of: dict[str, list[str]],
               dims: tuple[str, ...] = pairwise.DIMENSIONS, subjects_for_floor: int = 24) -> dict:
    """rows[subject] = {"lev": [keys], "base": [keys], "verdicts": [Verdict]}: per dimension,
    the lever's change in ELO over subjects with the judge's and the with-runs 95% intervals,
    the run spread used (measured from each label's own designs when `run_sd` is None), each
    subject's change, and the floor: the with-runs half-width those subjects would have on
    `subjects_for_floor` of them, the smallest change such a round can tell from nothing."""
    out: dict = {}
    for dim in dims:
        rankings = {s: pairwise.rank(r["lev"] + r["base"], r["verdicts"], dim)
                    for s, r in rows.items() if r["verdicts"] and r["lev"] and r["base"]}
        twins = {s: [rows[s]["lev"], rows[s]["base"]] for s in rankings}
        measured = pairwise.run_spread(rankings, twins)
        spread = measured if run_sd is None else run_sd
        spread = spread if spread is not None else pairwise.RUN_SD
        groups = {s: (rows[s]["base"], rows[s]["lev"]) for s in rankings}
        found = {}
        for label, members in groups_of.items():
            used = [s for s in members if s in rankings]
            eff = pairwise.effect("lever", dim, {s: rankings[s] for s in used},
                                  {s: groups[s] for s in used}, spread) if used else None
            if eff is None:
                continue
            per = list(eff.per_subject.values())
            half = (eff.high_runs - eff.low_runs) / 2
            # Each subject's own with-runs interval, the same draws and spread on it alone: a
            # lever that helps on the whole may still cost one kind of model, and a round
            # names any subject it makes surely worse.
            own = {s: pairwise.effect("lever", dim, {s: rankings[s]}, {s: groups[s]}, spread)
                   for s in used}
            subject_runs = {s: [e.low_runs, e.high_runs] for s, e in own.items() if e}
            found[label] = {
                "subjects": len(used), "mean": eff.mean, "judge": [eff.low, eff.high],
                "runs": [eff.low_runs, eff.high_runs],
                "beyond": "better" if eff.low_runs > 0 else "worse" if eff.high_runs < 0 else "-",
                "rms_subject": math.sqrt(statistics.fmean(v * v for v in per)),
                "floor": half * math.sqrt(len(used) / subjects_for_floor),
                "per_subject": eff.per_subject, "subject_runs": subject_runs,
                "below": sorted(s for s, (_low, high) in subject_runs.items() if high < 0)}
        out[dim] = {"run_sd": spread, "run_sd_measured": measured, "groups": found}
    return out


def pair_arms(args: argparse.Namespace) -> int:
    """`pair`: ask what is missing, then score (see the section's head)."""
    labels = dict(spec.split("=", 1) for spec in args.label)
    if set(labels) != {"lev", "base"}:
        raise SystemExit("pair takes --label lev=ARM[+ARM...] and --label base=ARM[+ARM...]")
    into = Path(args.into)
    wanted = _any_half(args.subjects) if args.subjects else sample(args.which, args.first)
    canned = CANNED_PAIR if args.dry_run else None
    rows: dict[str, dict] = {}
    tasks = []
    for c in wanted:
        lev = _pair_designs(labels["lev"], args.date, c.number)
        base = _pair_designs(labels["base"], args.date, c.number)
        if not lev or not base:
            bench.say(f"{c.number}: a label has no design with its views; not asked")
            continue
        record = _record_of(Path(lev[0][1][0]).parent)
        the_set = json.loads((SETS_DIR / c.number / "set.json").read_text())
        refs = tuple(judge.Picture(Path(v), f"the real LEGO® set of this brief, {view} view"
                                   + (" (a nearer look at one quarter)" if view == "close" else ""))
                     for view, v in zip(VIEWS, the_set["views"]))
        rows[c.number] = {"lev": [k for k, _v, _p in lev], "base": [k for k, _v, _p in base],
                          "verdicts": []}
        for x, y in pair_pairs(lev, base, args.within):
            for first, second in ((x, y), (y, x)):
                have = len(_pair_kept(into / c.number, first[0], second[0]))
                for _n in range(args.per_order - have):
                    tasks.append((record, refs, first, second, into / c.number))
    bench.say(f"pair: {len(tasks)} verdicts to ask over {len(rows)} subjects")
    if not args.score_only:
        with ThreadPoolExecutor(max_workers=max(1, args.jobs)) as workers:
            got = list(workers.map(lambda t: _pair_ask(t[0], t[1], t[2], t[3], t[4],
                                                       args.judge_model, canned), tasks))
        bench.say(f"pair: asked {sum(v is not None for v in got)} of {len(tasks)}")
    for number, row in rows.items():
        keys = row["lev"] + row["base"]
        row["verdicts"] = [v for a in keys for b in keys if a != b
                           for v in _pair_kept(into / number, a, b)[:args.per_order]]
    groups_of = {"all": list(rows)}
    run_sd = None if args.run_sd in ("", "measured") else float(args.run_sd)
    found = pair_score(rows, run_sd, groups_of)
    text = pair_report(labels, rows, found)
    if args.out:
        Path(args.out).write_text(text)
        bench._write_json(Path(args.out).with_suffix(".json"), {
            "labels": labels, "per_order": args.per_order, "within": args.within,
            "subjects": {n: {"lev": r["lev"], "base": r["base"], "verdicts": len(r["verdicts"])}
                         for n, r in rows.items()},
            "dims": found})
    print(text)
    return 0


def pair_report(labels: dict, rows: dict, found: dict) -> str:
    lines = [f"# lev ({labels['lev']}) against base ({labels['base']}), head to head, the set's "
             "views as references", "",
             "Every lever design against every base design (and each label's own with --within), "
             "both orders. A subject's change is the mean ELO of its lever designs minus its "
             "base designs' (Bradley-Terry over all of them, half a virtual tie). The run "
             "spread is a design's ELO about its code's mean, measured from each label's own "
             "designs (pairwise.run_spread) unless given; the floor is the with-runs half-width "
             "these subjects would have on 24, the smallest change a round like this can see.", "",
             "| set | lev designs | base designs | verdicts | overall change | its own with runs 95% |",
             "|---|---|---|---|---|---|"]
    whole = found.get("overall", {}).get("groups", {}).get("all", {})
    overall, own = whole.get("per_subject", {}), whole.get("subject_runs", {})
    for number, row in rows.items():
        low, high = own.get(number, (float("nan"), float("nan")))
        lines.append(f"| {number} | {len(row['lev'])} | {len(row['base'])} | "
                     f"{len(row['verdicts'])} | {overall.get(number, float('nan')):+.0f} | "
                     f"({low:+.0f}, {high:+.0f}) |")
    if whole:
        below = whole.get("below", [])
        lines += ["", f"Subjects whose own with-runs interval is below 0 (overall): {len(below)}"
                  + (f" ({', '.join(below)})" if below else "")]
    lines += ["", "| dimension | subjects | change (ELO) | judge's 95% | run spread (measured) | "
              "with runs 95% | beyond | RMS a subject | floor on 24 |", "|---|---|---|---|---|---|---|---|---|"]
    for dim, got in found.items():
        row = got["groups"].get("all")
        if not row:
            continue
        measured = got["run_sd_measured"]
        lines.append(f"| {dim} | {row['subjects']} | {row['mean']:+.0f} | "
                     f"({row['judge'][0]:+.0f}, {row['judge'][1]:+.0f}) | {got['run_sd']:.0f} ("
                     + (f"{measured:.0f}" if measured is not None else "-") + ") | "
                     f"({row['runs'][0]:+.0f}, {row['runs'][1]:+.0f}) | {row['beyond']} | "
                     f"{row['rms_subject']:.0f} | {row['floor']:.0f} |")
    return "\n".join(lines) + "\n"


def compare_report(arms: list[str], dates: list[str], results: list[tuple], which: str) -> str:
    a, b = arms
    xs = [x for _c, x, _y, _v in results]
    ys = [y for _c, _x, y, _v in results]
    out = [f"# Real sets, {which} half: {a} against {b}", "",
           f"{len(results)} subjects with a design of each arm.", "",
           f"Each arm's designs against the set, and the gap, subjects paired:", "",
           f"| dimension | {a} preferred to the set | {b} preferred to the set | {a} minus {b} "
           "(95%) |", "|---|---|---|---|"]
    for dim in DIMS:
        sa, sb = shares(xs, dim), shares(ys, dim)
        ra, rb = win_rate(sa), win_rate(sb)
        gap, low, high = paired_gap(sa, sb)
        out.append(f"| {dim} | {100 * ra[0]:.0f}% ({100 * ra[1]:.0f}-{100 * ra[2]:.0f}) | "
                   f"{100 * rb[0]:.0f}% ({100 * rb[1]:.0f}-{100 * rb[2]:.0f}) | "
                   f"{100 * gap:+.0f} ({100 * low:+.0f}, {100 * high:+.0f}) |")
    out += ["", f"Head to head, both orders: {a}'s design preferred to {b}'s.", "",
            "| dimension | preferred | 95% |", "|---|---|---|"]
    for dim in DIMS:
        per = []
        for _c, x, _y, verdicts in results:
            if verdicts:
                per.append(sum(v.winners[dim] == x["keys"]["ours"] for v in verdicts)
                           / len(verdicts))
        rate, low, high = win_rate(per)
        out.append(f"| {dim} | {100 * rate:.0f}% | {100 * low:.0f}-{100 * high:.0f}% |")
    return "\n".join(out) + "\n"


# -- the command line -----------------------------------------------------------


def _show(which: str, show: bool, first: int = 0) -> int:
    chosen = sample(which, first)
    parts = style.Parts() if show else None
    for c in chosen:
        line = f"{c.number:10} {c.parts:5} {c.kind or '':9} {top_theme(c.theme)}"
        if show and parts is not None:
            plan = footprint((FILES / c.file).read_text(errors="replace"), parts)
            line += f"\n{'':10} {c.name}: {brief(c, plan)}"
        print(line)
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="what", required=True)
    one_ = sub.add_parser("sample", help="the half's sets; --show adds names and briefs")
    one_.add_argument("--which", choices=HALVES, default="tune")
    one_.add_argument("--first", type=int, default=0)
    one_.add_argument("--show", action="store_true",
                      help="names and briefs (never for proof while building the tool)")
    kept_ = sub.add_parser("kept", help="the kept base: its designs, and whether it still stands")
    kept_.add_argument("--since", default="", help="a lever's branch point: has the designer "
                       "changed since the kept base's commit?")
    for name in ("run", "one", "calibrate", "report", "compare", "audit", "reach", "judge", "screen",
                 "face", "pair"):
        p = sub.add_parser(name)
        p.add_argument("--which", choices=HALVES, default="tune")
        p.add_argument("--date", default=f"{datetime.date.today():%Y-%m-%d}")
        p.add_argument("--judge-model", default="opus")
        p.add_argument("--jobs", type=int, default=2)
        p.add_argument("--subjects", default="", help="set numbers of the half, comma-separated")
        p.add_argument("--first", type=int, default=0,
                       help=f"only the half's first N ({FIRST}: the half before 2026-10-19)")
        p.add_argument("--software", action="store_true",
                       help="draw on lavapipe under heavy, not on the GPU (both sides alike), "
                            "the sessions' own pictures too")
        p.add_argument("--dry-run", action="store_true",
                       help="a canned design and canned replies: nothing designed or asked")
        if name in ("run", "one", "report", "audit", "reach", "judge", "face"):
            p.add_argument("--arm", required=True, help="this arm's name: m32, a branch's")
        if name == "pair":
            p.add_argument("--label", action="append", required=True,
                           help="lev=ARM[@DATE][+ARM...] and base=...: each label's designs, "
                           "arms of one code pooled; base=kept is the kept base (kept_base.json)")
            p.add_argument("--into", required=True, help="a folder for the verdicts, a subject a "
                           "folder inside it")
            p.add_argument("--per-order", type=int, default=2,
                           help="fresh verdicts each way round of each pair")
            p.add_argument("--within", action="store_true",
                           help="also each label's designs against each other")
            p.add_argument("--run-sd", default="measured",
                           help="a design's run-to-run spread in ELO, or 'measured' from each "
                           f"label's own designs (else pairwise.RUN_SD)")
            p.add_argument("--score-only", action="store_true", help="ask nothing; score")
            p.add_argument("--out", default="", help="FILE.txt for the table, FILE.json beside")
        if name in ("run", "one", "judge"):
            p.add_argument("--per-order", type=int, default=1,
                           help="fresh verdicts each way round, each under names of its own")
        if name == "judge":
            p.add_argument("--into", default="judged",
                           help="each subject's folder for them; another name judges the same "
                           "designs again as a second label (twins)")
        if name == "screen":
            p.add_argument("--label", action="append", required=True,
                           help="NAME=ARM[@DATE][/INTO][+ARM...]: arms pooled as one label")
            p.add_argument("--base", default="", help="the label the others are paired against")
            p.add_argument("--dims", default=",".join(DIMS))
            p.add_argument("--draw", type=int, default=0,
                           help="also the half-width a screen of N subjects like these gives")
            p.add_argument("--out", default="", help="FILE.txt for the table, FILE.json beside")
        if name in ("run", "one"):
            p.add_argument("--checkout", type=Path, default=ROOT,
                           help="the checkout whose app designs (this one)")
            p.add_argument("--timeout", type=int, default=2700)
            p.add_argument("--no-judge", action="store_true")
            p.add_argument("--rejudge", action="store_true",
                           help="read recorded subjects through again (a verdict asked is kept)")
            p.add_argument("--share", default="",
                           help="K/N: only every Nth subject of the half from the Kth")
            p.add_argument("--via", choices=("port", "relay"), default="port",
                           help="relay: as the owner designs, Claude through the connector "
                           "relay to the app as a throwaway account's tab")
            p.add_argument("--instructions", choices=("all", "none"), default="all",
                           help="none: the server's instructions withheld (with --via relay)")
            p.add_argument("--no-claude-code", action="store_true",
                           help="each tab finds no Claude Code, as a browser tab (with --via "
                           "relay); the designing session is Claude Code as before")
            p.add_argument("--audit-later", action="store_true",
                           help="leave the build check's reading to `audit`, so no worker "
                           "holding the GPU waits for a CPU slot")
        if name == "compare":
            p.add_argument("--arms", required=True)
            p.add_argument("--dates", default="", help="each arm's date, when they differ")
    args = parser.parse_args(argv)
    if args.what == "sample":
        return _show(args.which, args.show, args.first)
    if args.what == "kept":
        return kept_arm(args)
    if args.what in ("run", "one", "calibrate", "audit"):
        bench.classes_current()     # this tree draws, checks and audits every design
    if args.what in ("run", "one"):      # one: a single subject, as run starts it under heavy
        args.checkout = args.checkout.resolve()
        if args.instructions == "none" and args.via != "relay":
            raise SystemExit("--instructions none withholds what the relay serves: with --via relay")
        if args.no_claude_code and args.via != "relay":
            raise SystemExit("--no-claude-code hides it from the relay's tab: with --via relay")
        if args.what == "run" and not args.dry_run:
            _imported(args.checkout)
        if args.dry_run and not args.arm.endswith(DRY):
            # A dry run's canned design and verdicts in the arm's own folder were taken
            # up by the real run after it as made (design34: 42006 and 42049 judged a
            # 60-part fixture), since each stage is skipped when its output is there.
            args.arm += DRY
        bench.classes_current(args.checkout)
        return run(args)
    if args.what == "calibrate":
        return calibrate_half(args)
    if args.what == "judge":
        return judge_arm(args)
    if args.what == "screen":
        return screen(args)
    if args.what == "face":
        bench.classes_current()     # this tree draws every design
        return face_arm(args)
    if args.what == "pair":
        return pair_arms(args)
    if args.what == "audit":
        return audit_later(args)
    if args.what == "report":
        text = report_arm(args.which, args.date, args.arm, args.first)
        (arm_dir(args.date, args.arm) / _report_name(args)).write_text(text)
        print(text)
        return 0
    if args.what == "reach":
        text = reach_report(args.which, args.date, args.arm, args.first)
        name = _report_name(args).replace("report-", "reach-")
        (arm_dir(args.date, args.arm) / name).write_text(text)
        print(text)
        return 0
    return compare(args)


if __name__ == "__main__":
    raise SystemExit(main())
