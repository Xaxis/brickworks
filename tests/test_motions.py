"""A model's own motions, on its card: one reading of their names, one limit.

The app writes a model's motions into its file as `0 !BRICKWORKS MOTION
"Open the dome" ...` lines (src/assembly/motions.gd), api/share.js reads their
names from the text published (api/_directory.js motionsIn) and keeps them,
and supabase/motions.sql holds them under a check of its own. If the server
kept more or longer names than the database allows, every publish of such a
model would lose them; if it read a name the app does not (a motion that moves
nothing), the card would offer a motion its link cannot play.

And directory_card is defined in several files, the last applied winning:
motions.sql's must carry every key of play.sql's. What the SQL does is proven
by tools/motions_try.sql in a rolled-back dry run, and tools/sql_compare.mjs.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SQL = (ROOT / "supabase/motions.sql").read_text()
PLAY = (ROOT / "supabase/play.sql").read_text()
DIRECTORY = (ROOT / "api/_directory.js").read_text()
LINES = (ROOT / "tests/fixtures/motions/1484-1.motions").read_text()


def function(text: str, name: str) -> str:
    """The body of public.[name] as [text] defines it, last definition first."""
    found = re.findall(rf"create or replace function public\.{name}\(.*?\$\$(.*?)\$\$", text, flags=re.S)
    assert found, f"no public.{name} in the file"
    return found[-1]


def node(script: str) -> object:
    """What [script] prints as JSON, run with api/_directory.js as `m`."""
    if shutil.which("node") is None:
        return None
    wrapped = f"import('./api/_directory.js').then((m) => {{ console.log(JSON.stringify(({script}))); }})"
    out = subprocess.run(["node", "-e", wrapped], cwd=ROOT, capture_output=True, text=True, timeout=60, check=True)
    return json.loads(out.stdout)


def test_the_server_and_the_database_hold_the_same_limits() -> None:
    most = int(re.search(r"export const MOST_MOTIONS = (\d+);", DIRECTORY)[1])
    longest = int(re.search(r"export const MOTION_NAME = (\d+);", DIRECTORY)[1])
    check = function(SQL, "motion_names_ok")
    assert f"<= {most}" in check
    assert f"char_length(name) not between 1 and {longest}" in check


def test_the_names_are_read_as_the_app_writes_them() -> None:
    text = "\n".join([
        "0 FILE house.ldr",
        LINES,
        # A motion that moves nothing is nothing to the app (Motions.read).
        '0 !BRICKWORKS MOTION "Do nothing" AFTER "" SECONDS 1',
        # The same name again, in another case: the app's one motion.
        '0 !BRICKWORKS MOTION_TRACK "open the gates" 3 TURN AT 0 JOINT PART 3186 4 90 -48 -110',
        # A driver moves something.
        '0 !BRICKWORKS MOTION_DRIVER "Turn the  crank" TURNS 3 SECONDS 4 AT 0 JOINT PART 4185 71 0 -40 60',
        "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
    ])
    said = node(f"m.motionsIn({json.dumps(text)})")
    if said is None:
        return
    assert said == ["Open the gates", "Open the mailbox", "Turn the crank"]
    # Twelve at most, each 60 characters at most.
    many = "\n".join(f'0 !BRICKWORKS MOTION_TRACK "Swing {n} {"far " * 20}" 1 TURN AT 0 JOINT ASSEMBLY "A"' for n in range(20))
    kept = node(f"m.motionsIn({json.dumps(many)})")
    assert len(kept) == 12 and all(len(name) <= 60 and name == name.strip() for name in kept)


def test_a_card_says_them_as_a_sentence_says_them() -> None:
    said = node('[m.movesHtml({motions: ["Open the dome", "Extend the telescope"], moves: ["turntable"]}),'
                ' m.movesHtml({motions: ["R2 waves", "LED on", "A gate swings"]}),'
                ' m.movesHtml({moves: ["steering", "boom"]}), m.movesHtml({}),'
                ' m.movesHtml({motions: ["One", "Two", "Three", "Four"]}, 3)]')
    if said is None:
        return
    # Each name its builder's, in whatever language they wrote it (lang=""),
    # never translated; the page's own words outside the marks.
    assert said == ['<span lang="">open the dome</span>, <span lang="">extend the telescope</span>',
                    '<span lang="">R2 waves</span>, <span lang="">LED on</span>, <span lang="">a gate swings</span>',
                    "steering, boom", "",
                    '<span lang="">one</span>, <span lang="">two</span>, <span lang="">three</span> and 1 more']
    # The page says them as the card does: one function, web/card.js's.
    assert "return motionsHtml(motions, most);" in DIRECTORY
    assert re.search(r"^\s*motions: motionsOf\(row\.motions\),$", DIRECTORY, flags=re.M)


def test_the_apps_own_names_are_said_in_the_language_and_the_builders_are_not() -> None:
    # The app offers motions by these names (src/assembly/motion_player.gd
    # suggest); a German page says them in German, a builder's own as written.
    said = node('globalThis.brickworksLang = {code: "de", say: (w) => ({"open the doors": "Türen öffnen",'
                ' "steer left and right": "nach links und rechts lenken", "and {n} more": "und {n} weitere"})[w] ?? w},'
                ' [m.movesHtml({motions: ["Open the doors", "Raise the <flag>", "Steer left and right 2", "Turn it"]}, 3)]')
    if said is None:
        return
    assert said == ['Türen öffnen, <span lang="">raise the &lt;flag&gt;</span>, nach links und rechts lenken 2 und 1 weitere']
    # Every name the app offers is one of APP_MOTIONS.
    player = (ROOT / "src/assembly/motion_player.gd").read_text()
    offered = [one for pair in re.findall(r'_motion\("([^"]+)"(?: if [^\n]*? else "([^"]+)")?\)', player) for one in pair if one]
    offered += re.findall(r'^const DRIVE_NAME := "([^"]+)"', player, flags=re.M)
    cards = (ROOT / "web/card.js").read_text()
    listed = json.loads(re.search(r"export const APP_MOTIONS = (\[.*?\]);", cards, flags=re.S).group(1))
    assert len(offered) >= 8 and {name.lower() for name in offered} == set(listed), (offered, listed)


def test_directory_card_keeps_every_key_of_play_sql_and_says_the_motions() -> None:
    before = function(PLAY, "directory_card")
    after = function(SQL, "directory_card")
    for key in re.findall(r"'([a-z_]+)', ", before):
        assert f"'{key}', " in after, f"motions.sql's directory_card has lost {key}"
    squash = lambda text: re.sub(r"\s+", " ", text).strip()  # noqa: E731
    assert squash(after).replace(", 'motions', to_jsonb(m.motions)", "") == squash(before)


def test_only_additions() -> None:
    plain = re.sub(r"--[^\n]*", "", SQL).lower()
    for word in ["drop ", "rename ", "delete ", "update ", "truncate "]:
        assert word not in plain, f"motions.sql has a {word.strip()}"
    assert "add column if not exists motions text[] not null default '{}'" in plain
    for granted in re.findall(r"grant (\w+) on (?:function )?public\.(\w+)", SQL):
        assert granted[0] == "execute", f"motions.sql grants {granted[0]} on {granted[1]}"
    for name in ["motion_names_ok", "directory_card"]:
        assert re.search(rf"revoke all on function public\.{name}\(.*?\) from public, anon, authenticated;", SQL)
        assert re.search(rf"grant execute on function public\.{name}\(.*?\) to service_role;", SQL)
