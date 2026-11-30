#!/bin/bash
# suite_ran.sh LOG [FILES] : whether the Python suite whose output is in LOG ran
# to its end. Exit 0, printing its verdict line, only when LOG holds the whole
# run's: minitest's "N passed ... over M files" (M = FILES when given), or
# pytest's "=== N passed ... ===". Otherwise exit 2 and say it NEVER RAN to its
# end, with heavy's own words when it gave no slot.
#
# A gate that read a suite's log for FAIL lines alone took a run that never
# began for a pass: on 11-30 heavy gave merge_ready's suite no slot in 10800 s
# (exit 2, said on stderr) and four merges went to pre261 untested. A file's
# own "N passed" line is not the run's: minitest prints one per file, and a
# run killed after some files has them. Every gate that runs the suite asks
# here: ci_gate.sh, merge_unit.sh, and the lead's merge_ready and batch_gates.
log=${1:?usage: suite_ran.sh LOG [FILES]}
over="[0-9]+"; [ -n "${2:-}" ] && over=$2
# Read once: LOG may be a pipe (/dev/stdin).
text=$(cat -- "$log" 2>/dev/null)
verdict=$(grep -E "^[0-9]+ passed.* over $over files|^=+ .*[0-9]+ (passed|failed).* =+\$" <<< "$text" | tail -1)
if [ -n "$verdict" ]; then echo "$verdict"; exit 0; fi
why=$(grep -m1 -E '^(heavy: no slot within|gpu: no lease within|refused: )' <<< "$text")
[ -n "$why" ] || why=$(grep -vE '^[[:space:]]*$' <<< "$text" | tail -1 | cut -c1-120)
echo "the Python suite NEVER RAN to its end${2:+ over its $2 files}: ${why:-its log is empty or missing ($log)}"
exit 2
