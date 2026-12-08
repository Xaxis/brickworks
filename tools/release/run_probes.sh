#!/bin/bash
# run_probes.sh OUT_PREFIX PROBE[:ARGS]... : the probes a release owes, one
# at a time through tools/probe.sh, each judged by its exit and its lines.
#
#   tools/release/run_probes.sh $S/rel/m125 fetch_retry_probe "grab_probe:--only=racks"
#
# Prints one line a probe, "NAME exit=N ok=K fail=F", and exits 1 if any
# failed. A probe that exits 0 but says nothing passed is "unproven" and
# fails too: open_probe and remote_probe printed no ok line and kept their
# data when the worktree had no web pack, and a hand-written loop that read
# $? after a grep called them passed (m125, 2026-10-20).
# Logs: OUT_PREFIX_NAME.log.
set -u
cd "$(dirname "$0")/../.." || exit 1
# The probes run in the checkout this script is in, not the caller's: main's
# copy called from a release worktree probed main (2026-10-22). Said first.
echo "run_probes: in $(pwd) at $(git log --oneline -1 | cut -c1-60)"
prefix="$1"; shift
bad=0
for spec in "$@"; do
  name="${spec%%:*}"
  args=()
  [ "$spec" != "$name" ] && read -r -a args <<< "${spec#*:}"
  log="${prefix}_${name}.log"
  # A bare name runs as the suite lists it (probe.sh, PROBE_LISTED). The
  # 40 minutes bound the run only (PROBE_TIMEOUT, inside heavy): an outer
  # `timeout 2400` counted heavy's queue and killed every probe of a gate
  # run unstarted under a release's solo job (11-22).
  PROBE_LISTED=1 PROBE_TIMEOUT=2400 tools/probe.sh "$name" "${args[@]}" > "$log" 2>&1
  code=$?
  # "ok   ..." in most probes, "PASS: ..." in some (own_copies_probe).
  ok=$(grep -cE '^\s*(ok |PASS:)' "$log")
  fail=$(grep -ciE '^\s*FAIL' "$log")
  verdict="passed"
  if [ "$code" != 0 ] || [ "$fail" != 0 ]; then
    verdict="FAILED"; bad=1
  elif [ "$ok" = 0 ] && ! grep -qE 'lossless|passed|every check|all ok' "$log"; then
    verdict="unproven (no ok line)"; bad=1
  fi
  # A run that did not pass (never ran to its end, a script error, a full
  # disk, no result) is one FAIL at the least: a reader of fail= alone read
  # "fail=0" for a run that never ended (12-07).
  [ "$verdict" = passed ] || [ "$fail" != 0 ] || fail=1
  echo "$name exit=$code ok=$ok fail=$fail $verdict"
  [ "$verdict" = passed ] || grep -E '^\s*FAIL|no web pack|SKIPPED|SCRIPT ERROR|two scripts are|not run:' "$log" | head -3 | sed 's/^/    /'
done
exit $bad
