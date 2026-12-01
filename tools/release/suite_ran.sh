#!/bin/bash
# suite_ran.sh LOG [FILES] [RUNNER] : whether the Python suite whose output is
# in LOG ran to its end. Exit 0, printing its verdict line, only when LOG holds
# the whole run's own line, as the runner that ran it prints it:
#   minitest  "N passed ... over M files  (tools/minitest.py, not pytest)", M =
#             FILES when given (one file given: that file's own line, as
#             minitest says no "over" for one)
#   pytest    its summary as its last line: `-q`'s "2 passed in 0.01s", or
#             "=== 2 passed in 0.01s ===" without -q (pytest names no files, so
#             FILES is not asked of it)
# The gate names RUNNER (it knows which one it ran). Unnamed, either one's own
# line is taken, each as strictly as above: minitest's per-file lines end in
# its name, which no pytest summary does. Otherwise exit 2 and say it NEVER RAN
# to its end, with heavy's own words when it gave no slot.
#
# A gate that read a suite's log for FAIL lines alone took a run that never
# began for a pass: on 11-30 heavy gave merge_ready's suite no slot in 10800 s
# (exit 2, said on stderr) and four merges went to pre261 untested. A file's
# own "N passed" line is not the run's: minitest prints one per file, and a
# run killed after some files has them. pytest -q's own line, "2 passed in
# 0.01s", read as NEVER RAN while only the "===" form was known, which would
# have failed every green ci_gate and merge_unit on a box with pytest (forev2
# G1, 12-01). Every gate that runs the suite asks here: ci_gate.sh,
# merge_unit.sh, and the lead's merge_ready and batch_gates.
log=${1:?usage: suite_ran.sh LOG [FILES] [RUNNER]}
files=${2:-}; runner=${3:-}
case "$runner" in ""|minitest|pytest) ;; *) echo "suite_ran.sh: RUNNER is minitest or pytest, not $runner"; exit 2 ;; esac
# Read once: LOG may be a pipe (/dev/stdin).
text=$(cat -- "$log" 2>/dev/null)
over="[0-9]+"; [ -n "$files" ] && over=$files
mine="  \\(tools/minitest\\.py, not pytest\\)\$"
if [ "$files" = 1 ]; then minitest="^[0-9]+ passed.* in [0-9.]+s$mine"
else minitest="^[0-9]+ passed.* in [0-9.]+s over $over files$mine"; fi
# pytest's counts: "1 failed, 2 passed, 1 warning", one of them a test that ran.
counts="([0-9]+ (passed|failed|skipped|xfailed|xpassed|errors?|warnings?|deselected|rerun)(, )?)+ in [0-9.]+s( \\([0-9:]+\\))?"
verdict=""
if [ "$runner" != pytest ]; then verdict=$(grep -E "$minitest" <<< "$text" | tail -1); fi
if [ -z "$verdict" ] && [ "$runner" != minitest ]; then
  last=$(grep -vE '^[[:space:]]*$' <<< "$text" | tail -1)
  if grep -qE "^($counts|=+ $counts =+)\$" <<< "$last" && grep -qE '[0-9]+ (passed|failed|errors?)' <<< "$last"; then
    verdict=$last
  fi
fi
if [ -n "$verdict" ]; then echo "$verdict"; exit 0; fi
why=$(grep -m1 -E '^(heavy: no slot within|gpu: no lease within|refused: )' <<< "$text")
[ -n "$why" ] || why=$(grep -vE '^[[:space:]]*$' <<< "$text" | tail -1 | cut -c1-120)
echo "the Python suite NEVER RAN to its end${files:+ over its $files files}${runner:+ ($runner)}: ${why:-its log is empty or missing ($log)}"
exit 2
