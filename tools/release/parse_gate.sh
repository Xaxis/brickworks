#!/bin/bash
# parse_gate.sh WORKTREE [BASE] : every GDScript file the last merge changed,
# parsed by Godot. Two units each added a "dome" key to one dictionary; git
# merged both without a conflict, Godot could not parse assistant.gd, and the
# tool-list probe hung on it for 20 minutes instead of failing (2026-10-13).
HERE=$(cd "$(dirname "$0")" && pwd)
cd "$1" || exit 1
BASE=${2:-HEAD^1}
# Deleted scripts count as changed: a merge that only took one out said "no
# GDScript changed" and passed before callcheck ran, and a caller of the
# deleted class elsewhere was never read (forev2 G3, 12-01). A rename is a
# deletion and an addition here (--no-renames), so the old name's callers are
# found the same way. Each deleted script's class_name, read from BASE, puts
# every script that still names it among those parsed: one that only names
# the class (Foo.new(), a type) calls no method callcheck could miss.
CHANGED=$(git diff --no-renames --name-only "$BASE" HEAD -- '*.gd')
[ -z "$CHANGED" ] && { echo "parse gate: no GDScript changed"; exit 0; }
FILES=$(while read -r f; do [ -f "$f" ] && echo "$f"; done <<< "$CHANGED")
GONE=$(while read -r f; do [ -f "$f" ] || echo "$f"; done <<< "$CHANGED")
for f in $GONE; do
  class=$(git show "$BASE:$f" 2>/dev/null | sed -nE 's/^class_name[[:space:]]+([A-Za-z_][A-Za-z0-9_]*).*/\1/p' | head -1)
  [ -n "$class" ] || continue
  FILES=$(printf '%s\n%s\n' "$FILES" "$(git grep -lw "$class" -- '*.gd' 2>/dev/null)" | awk 'NF && !seen[$0]++')
done
# Each changed script's class, and every script that extends it: a probe's
# stand-in (class FakeShared extends SharedModels) that overrides a method
# stops parsing when that method's signature changes, in a script the merge
# never touched. SharedModels' _fetch took seconds and enter a challenge,
# Account took answer(), and nine probes could not load for days of releases
# until a full parse found them (2026-12-29).
for f in $(awk 'NF' <<< "$FILES"); do
  class=$(sed -nE 's/^class_name[[:space:]]+([A-Za-z_][A-Za-z0-9_]*).*/\1/p' "$f" | head -1)
  [ -n "$class" ] || continue
  FILES=$(printf '%s\n%s\n' "$FILES" "$(git grep -lE "extends[[:space:]]+$class([^A-Za-z0-9_]|\$)" -- '*.gd' 2>/dev/null)" \
    | awk 'NF && !seen[$0]++')
done
# PARSE_GATE_LIST=1: the scripts it would read, a line each; nothing runs.
[ -n "${PARSE_GATE_LIST:-}" ] && { awk 'NF' <<< "$FILES"; exit 0; }
# A call to a method that is not there parses: Godot's check passed
# `builder._lift_on_top()` on a typed member and `_builder.call("_lift_on_top")`
# after handkeep2 took the method out, and six probes went red on the train
# (2026-11-26). Every script is read, not only the merge's: the callers of a
# removed method are in scripts it never touched. The merged tree's own
# checker, which a tree from before it lacks.
if [ -f tools/callcheck.py ] && ! CALLS=$(python3 tools/callcheck.py --root "$PWD" 2>&1); then
  echo "CALL ERRORS:"; echo "$CALLS" | tail -40; exit 3
fi
if [ -z "$FILES" ]; then
  echo "parse gate: $(echo $GONE | wc -w) GDScript files deleted, none left to parse, and every call names a method that is there"
  exit 0
fi
# Without an import Godot knows none of the project's class names, and every
# script that uses one "fails" (a fresh worktree, 2026-10-14). A list kept
# from before the merge lacks the classes it brought, which fails the same
# way, so it is brought up to date whenever it is behind, not only missing.
# Two scripts of one class_name (fresh_import's 3) is a fault in the code, as a
# parse error is: no import or rerun mends it (forev F4, 11-30).
"$HERE/../fresh_import.sh"; code=$?
[ "$code" = 3 ] && { echo "PARSE ERRORS: two scripts are one class_name (above), which no import mends"; exit 3; }
[ "$code" = 0 ] || { echo "parse gate: NEVER RAN: the import did not finish (tools/fresh_import.sh, above), so no script was checked"; exit 2; }
# Passed only on a mark per file that Godot read it to its end: "parsed FILE"
# when it exited 0 with no error. heavy speaks on stderr, so it is kept here:
# with stdout alone a check that never got a slot, or whose Godot was killed,
# said nothing, and nothing read as "N GDScript files parse" (2026-11-30, at
# a load of 100+ for hours). Exit 2 says it never ran to its end, 3 that a
# script does not parse.
# One Godot reads them all (tools/release/parse_all.gd). A `godot
# --check-only --script F` a file was a whole start each, and each compiled
# most of the project again through the classes F names: rel-m410's 506
# files took 60 minutes of the train at 7 s a file (2026-12-09); one Godot
# read the same tree's 509 in 97 s at a load of 106. Its lines name the file
# and line of each error, which may be a script the changed one uses.
READER=tools/release/parse_all.gd
[ -f "$READER" ] || { echo "parse gate: NEVER RAN: $PWD has no $READER to read the scripts with"; exit 2; }
LIST=$(mktemp); trap 'rm -f "$LIST"' EXIT
echo "$FILES" > "$LIST"
OUT=$(XDG_DATA_HOME="$PWD/.scratch-data" ~/.claude/claude-core/bin/heavy timeout 1200 \
  godot --headless --path . --script "$READER" -- "$LIST" 2>&1); code=$?
# The reader's own lines, FILE:LINE: Parse Error. Godot's SCRIPT ERROR lines
# on stderr say the same without the file; they are the verdict only if the
# reader said none (it never reached its logger).
ERRORS=$(grep -E '^[^ ]+:[0-9]+: (Parse|Compile) Error' <<< "$OUT" | awk '!seen[$0]++')
[ -n "$ERRORS" ] || ERRORS=$(grep -E "Parse Error|Compile Error" <<< "$OUT")
ERRORS=$(printf '%s\n%s' "$ERRORS" "$(grep '^not parsed ' <<< "$OUT")" | awk 'NF')
if [ -n "$ERRORS" ]; then echo "PARSE ERRORS:"; echo "$ERRORS"; exit 3; fi
want=$(echo $FILES | wc -w); got=$(grep -c '^parsed ' <<< "$OUT")
said=$(grep -E '^parse_all: [0-9]+ of [0-9]+ scripts parse' <<< "$OUT")
if [ "$code" != 0 ] || [ "$got" != "$want" ] || [ -z "$said" ]; then
  echo "parse gate: NEVER RAN to its end: $got of $want GDScript files checked, heavy's run ended exit $code$([ "$code" = 124 ] && echo ", at its 1200 s timeout"):"
  grep -vE '^parsed ' <<< "$OUT" | tail -5 | sed 's/^/  /'
  exit 2
fi
echo "parse gate: $want GDScript files parse (one Godot, ${said##* in }), and every call names a method that is there"
