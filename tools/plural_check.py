#!/usr/bin/env python3
"""No count is said by putting an English "s" on a word (plurals, 2026-12-04).

"%d set%s" % [n, "" if n == 1 else "s"] draws one form for every count in
German, French and Spanish, whose entries can hold only one; French says one
for 0 as well as 1 ("0 pièce"), which an English rule never gives. A count
is said one way: Language.count(n, one, many) with both whole English
sentences, or Counted.of / Counted.grouped, each an entry with a form for
each count (msgid / msgid_plural / msgstr[n]) in locale/<code>.po.

Refused, in src/ (probes in src/dev aside):
  - an English plural built from a suffix: `"" if ... else "s"`,
    `"s" if ... else ""` (and "es"), on one line;
  - a Counted.of / Counted.grouped of a word with no plural given whose
    plural Counted.MANY does not write out.
Words said only to Claude (the assistant's and the tools' English, never
drawn in a language) may keep theirs: ALLOWED holds each file's count today,
which may fall but not grow. Exits 1 naming each line refused.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SUFFIX = re.compile(r'""\s+if\s[^\n]*?\selse\s+"e?s"|"e?s"\s+if\s[^\n]*?\selse\s+""')
COUNTED = re.compile(r'\bCounted\.(?:of|grouped)\([^,()]+(?:\([^()]*\))?[^,()]*,\s*"([^"]+)"\s*\)')
# Each file's suffix plurals on 2026-12-04, none of them a line with an entry
# in a language (drawn in English in every language, or said to Claude, a log
# or a file: the assistant's and the tools' words, LDraw's part titles). A
# number may fall as a line goes whole; never raise one: a new count is said
# with Language.count or Counted, and its line gets its entries.
ALLOWED = {
    "src/ai/assistant.gd": 41, "src/ai/surface_pass.gd": 17, "src/net/app_tools.gd": 13,
    "src/assembly/sections.gd": 11, "src/assembly/brickify.gd": 6,
    "src/assembly/brickify_steps.gd": 5, "src/ai/shapes.gd": 4, "src/net/see_tools.gd": 4,
    "src/ai/exact_check.gd": 3, "src/assembly/bodies.gd": 3, "src/assembly/simulation.gd": 3,
    "src/net/hand_tools.gd": 3, "src/ai/rooms.gd": 2, "src/assembly/balance.gd": 2,
    "src/assembly/gear_ratios.gd": 2, "src/assembly/instructions.gd": 2,
    "src/assembly/linkage.gd": 2, "src/assembly/swing.gd": 2, "src/net/gallery_tool.gd": 2,
    "src/net/together.gd": 2, "src/ui/grab_drag.gd": 2, "src/ai/claude_code.gd": 1,
    "src/ai/copilot_cli.gd": 1, "src/ai/design_memory.gd": 1, "src/ai/fresh_eyes.gd": 1,
    "src/ai/openai_chat.gd": 1, "src/assembly/art_plan.gd": 1, "src/assembly/booklet_looks.gd": 1,
    "src/assembly/grab.gd": 1, "src/assembly/grab_chain.gd": 1, "src/assembly/lift_test.gd": 1,
    "src/assembly/mechanism.gd": 1, "src/assembly/scene_lights.gd": 1,
    "src/assembly/swing_test.gd": 1, "src/net/palette_tool.gd": 1, "src/net/pattern_tool.gd": 1,
    "src/net/viewer_tools.gd": 1, "src/parts/element_maker.gd": 1, "src/parts/ldd_lxf.gd": 1,
    "src/parts/model_store.gd": 1, "src/parts/model_versions.gd": 1, "src/parts/part_tool.gd": 1,
    "src/parts/set_check.gd": 1, "src/parts/source_file.gd": 1,
}


def many_table(root):
    text = (root / "src/ui/counted.gd").read_text()
    start = text.index("const MANY")
    return dict(re.findall(r'"([^"]+)": "([^"]+)"', text[start:text.index("}", start)]))


def check(root):
    """The lines refused under [root], each "path:line: why"."""
    many = many_table(root)
    refused = []
    for path in sorted((root / "src").rglob("*.gd")):
        name = path.relative_to(root).as_posix()
        if name.startswith("src/dev/"):
            continue
        lines = path.read_text().split("\n")
        found = [n for n, line in enumerate(lines, 1)
                 if SUFFIX.search(line.split("#")[0] if '"#' not in line else line)]
        allowed = ALLOWED.get(name, 0)
        if len(found) > allowed:
            for n in found:
                refused.append('%s:%d: a count said with an English "s" (%d here, %d allowed): '
                               "say it with Language.count or Counted" % (name, n, len(found), allowed))
        text = "\n".join(lines)
        for m in COUNTED.finditer(text):
            if m.group(1) not in many:
                refused.append('%s:%d: Counted of "%s" with no plural: give it, or write it in Counted.MANY'
                               % (name, text.count("\n", 0, m.start()) + 1, m.group(1)))
    return refused


def main():
    refused = check(ROOT)
    for line in refused:
        print(line)
    print("plural_check: %s" % ("%d lines refused" % len(refused) if refused else "no count said with an English s"))
    return 1 if refused else 0


if __name__ == "__main__":
    sys.exit(main())
