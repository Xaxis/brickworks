"""The home's loop never films a path, a session's name or work under way (herostudio2, 2026-11-26).

herostudio's first loop showed its render's status line, "Wrote
/tmp/claude-1000/<session>/scratchpad/herostudio/cap3/...", with "Gathering the
light… 10%" and the share form's placeholder. src/dev/hero_capture_probe.gd now
keeps every word in sight at each recorded frame (DIR/<cut>/texts.json), and
tools/site/hero_capture.py refuses a cut whose words hold one, before it encodes
anything. These plant such words in a run's record and run the real tool on it.
"""

from __future__ import annotations

import importlib.util
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOOL = ROOT / "tools" / "site" / "hero_capture.py"


def tool():
    spec = importlib.util.spec_from_file_location("hero_capture", TOOL)
    module = importlib.util.module_from_spec(spec)
    # Its dataclasses look their module up by name as they are made.
    sys.modules["hero_capture"] = module
    spec.loader.exec_module(module)
    return module


def recorded(folder: Path, words: list[list]) -> Path:
    """A run's frames folder whose desktop cut was recorded and saw [words]."""
    cut = folder / "desktop"
    cut.mkdir(parents=True)
    (cut / "cut.json").write_text(json.dumps({"ok": True, "segments": [{"name": "drop", "frames": 3}]}))
    (cut / "texts.json").write_text(json.dumps({"segments": {"drop": words}}))
    return folder


CLEAN = [[0, "Label", "Placing Brick 2 x 4: click to put it down"], [0, "placeholder", "Search 28,507 parts…"],
         [2, "Button", "Recent 4"], [5, "Label", "2 parts · stands up"]]


def test_a_clean_cut_passes(tmp_path):
    assert tool().refused(recorded(tmp_path, CLEAN) / "desktop") == []


def test_a_planted_path_is_refused(tmp_path):
    planted = CLEAN + [[41, "Label", "Wrote /tmp/claude-1000/abc/scratchpad/herostudio/cap3/render.png"]]
    wrong = tool().refused(recorded(tmp_path, planted) / "desktop")
    assert len(wrong) == 1
    assert wrong[0].startswith("drop, frame 41: a path under /tmp")


def test_each_kind_of_word_is_refused(tmp_path):
    module = tool()
    for words in ["/home/someone/Downloads/car.png", "/mnt/Projects/x", "claude-1000", "scratchpad",
                  "Gathering the light…", "Saving…", "Working out its steps for the link", "10%",
                  "castle, tower, wizard"]:
        folder = tmp_path / str(abs(hash(words)))
        assert module.refused(recorded(folder, [[3, "Label", words]]) / "desktop"), words


def test_a_cut_with_no_record_of_its_words_is_refused(tmp_path):
    cut = recorded(tmp_path, CLEAN) / "desktop"
    (cut / "texts.json").unlink()
    assert tool().refused(cut)


def test_the_tool_refuses_before_it_encodes(tmp_path):
    """The real command on a run with a planted path: it stops, says why, and
    writes nothing where the loop's files would go."""
    frames = recorded(tmp_path / "frames", CLEAN + [[7, "RichTextLabel", "Saved to /home/you/model.png"]])
    out = tmp_path / "out"
    run = subprocess.run([sys.executable, str(TOOL), f"--frames={frames}", "--only=desktop", f"--out={out}"],
                         capture_output=True, text=True, timeout=120)
    assert run.returncode != 0
    assert "refused" in run.stderr and "/home/you/model.png" in run.stderr
    assert not out.exists() or not any(out.iterdir())


def test_a_refusal_names_ten_and_counts_the_rest(tmp_path):
    held = [[n, "Label", "Wrote /tmp/claude-1000/abc/scratchpad/render.png"] for n in range(400)]
    frames = recorded(tmp_path / "frames", CLEAN + held)
    run = subprocess.run([sys.executable, str(TOOL), f"--frames={frames}", "--only=desktop",
                          f"--out={tmp_path / 'out'}"], capture_output=True, text=True, timeout=120)
    assert run.returncode != 0
    assert run.stderr.count("refused, desktop's drop, frame") == 10
    assert "and 390 more" in run.stderr and "400 thing(s)" in run.stderr


# A loop for a language's copy of the home (uxaudit9 #9: /de played the studio in English).
SAID_DE = [[n, "Label (de)", f"Wort {n}"] for n in range(12)]


def test_a_language_s_loop_must_draw_that_language(tmp_path):
    wrong = tool().refused(recorded(tmp_path / "en", CLEAN) / "desktop", lang="de")
    assert any("not in that language" in line for line in wrong), wrong
    assert tool().refused(recorded(tmp_path / "de", CLEAN + SAID_DE) / "desktop", lang="de") == []


def test_a_language_s_own_words_for_work_under_way_are_refused(tmp_path):
    planted = CLEAN + SAID_DE + [[30, "Label (de)", "„Hütte“ wird gespeichert"]]
    wrong = tool().refused(recorded(tmp_path, planted) / "desktop", lang="de")
    assert len(wrong) == 1 and wrong[0].startswith("drop, frame 30: a save at work"), wrong


def test_a_language_run_writes_its_own_folder_and_says_its_language(tmp_path):
    frames = recorded(tmp_path / "frames", CLEAN)
    run = subprocess.run([sys.executable, str(TOOL), f"--frames={frames}", "--only=desktop", "--lang=de",
                          f"--out={tmp_path / 'out'}"], capture_output=True, text=True, timeout=120)
    # Its cut.json says no language: recorded in English, so refused before anything is made.
    assert run.returncode != 0 and "recorded in en, not de" in run.stderr
    assert not (tmp_path / "out").exists()
