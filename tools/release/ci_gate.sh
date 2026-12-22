#!/bin/bash
# ci_gate.sh WORKTREE : what CI's check.yml ran on every push, run here before
# main moves. One version in VERSION, project.godot and CHANGELOG.md; the
# Python suite; and tools/*.sh and tools/release/*.sh linted by shellcheck,
# where this machine has it. CI ran them on GitHub and was red from
# 2026-10-13 to 10-26, a lint warning and then a test that needed a file CI
# lacked, and nobody read it.
# A check that only reports is not read; one that holds the release is.
cd "$1" || exit 1
# In a heavy slot, as the other gates; the timeout counts the run, not the queue.
# 600 s held rel-m270 without a word: the suite had grown to 815 s at load 35
# (2026-11-07), and timeout killed it before it could say what it was doing.
if [ -z "${BOX_HEAVY_HELD:-}" ]; then
  # A timeout round this script counts the queue (idlesleep's gate, 11-22).
  # shellcheck source=queue_wrap.sh
  . "$(dirname "$0")/queue_wrap.sh"
  queue_wrap_check || exit 2
  # heavy's own words are on stderr: kept beside the gate's, so a gate that
  # never got a slot says so (2026-11-30: no slot in 10800 s, at load 100+).
  said=$(mktemp "${TMPDIR:-/tmp}/ci_gate.XXXXXX")
  ~/.claude/claude-core/bin/heavy timeout 1800 "$0" "$PWD" 2>&1 | tee "$said"; code=${PIPESTATUS[0]}
  slot=$(grep -m1 -E '^heavy: no slot within ' "$said")
  ended=$(grep -c '^ci gate: every part ran' "$said")
  rm -f "$said"
  if [ -n "$slot" ]; then
    echo "ci gate: NEVER RAN ($slot): the version, the Python suite and the scripts are unchecked"
    exit 2
  fi
  [ "$code" = 124 ] && echo "ci gate: NEVER RAN to its end: timed out after 1800 s in its slot, before its verdict"
  if [ "$code" -gt 128 ] && [ "$code" != 124 ]; then
    echo "ci gate: NEVER RAN to its end: ended by signal $(( code > 224 ? 256 - code : code - 128 )), before its verdict"
  fi
  # Passed only with the gate's own last line: an exit 0 without it ran
  # nothing this gate can vouch for.
  if [ "$code" = 0 ] && [ "$ended" = 0 ]; then
    echo "ci gate: NEVER RAN to its end: exit 0 with no \"every part ran\" line"; exit 2
  fi
  exit "$code"
fi
fail=0
python3 tools/release.py version || fail=1
# The suite as tools/check.sh runs it: pytest where it is installed, else
# tools/minitest.py on the same files (no pip on this machine).
# The gate names the runner it ran to suite_ran.sh, which reads that one's
# own line: pytest -q's "2 passed in 0.01s" was read as NEVER RAN (forev2 G1).
if python3 -c 'import pytest' 2>/dev/null; then
  runner=pytest; suite=(python3 -m pytest tests/ -q)
else
  runner=minitest; suite=(python3 tools/minitest.py tests/test_*.py)
fi
# The Postgres tests fail without node's pg and a Postgres (tools/pgwhere.py):
# skipped, they hid four reds from every gate (pgtests, 12-22). Only a box
# without one on purpose skips them, and the gate says so.
[ "${NO_POSTGRES:-}" = 1 ] && echo "ci gate: NO_POSTGRES=1: the Postgres tests are skipped, not run"
pyout=$("${suite[@]}" 2>&1); pystatus=$?
verdict=$(grep -oE '[0-9]+ passed[^(]*' <<< "$pyout" | tail -1 | sed 's/ *$//')
# A run is its own verdict line, over every test file (suite_ran.sh), whatever
# its exit. A suite cut mid-run (killed at 137 after printing a failure) has
# no verdict: the files after the cut never ran, and the gate never says
# every part ran, so ship.sh never ships past that failure as a judged one
# (forev F1, 11-30).
cut=""
if ! ran=$("$(dirname "$0")/suite_ran.sh" /dev/stdin "$(ls tests/test_*.py | wc -l)" "$runner" <<< "$pyout"); then
  cut=1
  echo "ci gate: python $ran (exit $pystatus)"
  awk -f tools/failures.awk <<< "$pyout"
  fail=1
elif [ "$pystatus" = 0 ]; then
  echo "ci gate: python ok, ${verdict:-no verdict line}"
else
  echo "ci gate: python FAILED, ${verdict:-no verdict line}"
  said=$(awk -f tools/failures.awk <<< "$pyout")
  if [ -n "$said" ]; then echo "$said"; else grep -E 'FAIL|Error|error' <<< "$pyout" | head -10 | sed 's/^/  /'; fi
  fail=1
fi
# -S warning: style opinions on a deploy script are noise, a quoting bug in
# one is a broken release. A machine without shellcheck says so and goes on,
# and the gate's last line names only the parts that ran: it said "every part
# ran (version, python, shellcheck, viewer)" with no shellcheck on PATH
# (forev2 G4, 12-01). ~/.local/bin, where it is put, is looked in too: a
# systemd unit's or cron's PATH leaves it out.
ran="version, python"
lint=$(command -v shellcheck || { [ -x "$HOME/.local/bin/shellcheck" ] && echo "$HOME/.local/bin/shellcheck"; })
if [ -n "$lint" ]; then
  ran="$ran, shellcheck"
  if "$lint" -S warning tools/*.sh tools/release/*.sh; then
    echo "ci gate: shellcheck ok, $(ls tools/*.sh tools/release/*.sh | wc -l) scripts"
  else
    echo "ci gate: shellcheck FAILED"; fail=1
  fi
else
  echo "ci gate: no shellcheck here, tools/*.sh and tools/release/*.sh not linted (koalaman/shellcheck v0.10.0 into ~/.local/bin)"
fi
# The viewer's two bundles are committed builds (the deploy builds nothing),
# so a change to tools/viewer/ or a merge of two can leave them stale, with
# nothing else to notice. Its pinned three.js and esbuild are kept apart from
# the checkout, as downloaded code is, and fetched once.
deps=${VIEWER_DEPS:-$HOME/.cache/brickworks/viewerdeps}
if [ ! -d "$deps/node_modules/three" ] || [ ! -d "$deps/node_modules/esbuild" ]; then
  mkdir -p "$deps" && npm install --prefix "$deps" --ignore-scripts --save-exact three@0.186.1 esbuild@0.28.2 >/dev/null 2>&1
fi
if viewer=$(node tools/viewer/build.mjs --deps="$deps" --check 2>&1); then
  echo "ci gate: viewer bundles ok"
else
  echo "ci gate: viewer bundles FAILED"; echo "$viewer" | tail -5 | sed 's/^/  /'; fail=1
fi
echo "ci gate: $SECONDS s in its slot"
# The last line, and the only one a reader may take for "it ran": a gate cut
# off after its suite (its timeout, a kill) never prints it, nor one whose
# suite was cut, and ship.sh ships past judged test failures only beside it.
if [ -n "$cut" ]; then
  echo "ci gate: NEVER RAN to its end: the Python suite was cut before its verdict (above)"; exit 2
fi
echo "ci gate: every part ran ($ran, viewer)$([ "$fail" = 0 ] && echo ", all ok" || echo ", not all ok: above")"
exit $fail
