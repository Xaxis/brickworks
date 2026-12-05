#!/bin/bash
# proofs.sh : fullwalk's proofs of af9583dfe, detached under systemd --user.
#   T = the tip's snapshot, B = pre261's (1a8e5b7a5) with only the new likethis_probe.gd in it.
#   1. both snapshots imported once (fresh_import.sh), then in parallel:
#      the tip's probes; pre261's likethis + likethis_tablet (the Replace checks FAIL there);
#      the Python suite on the tip (full log); a web export of each, then the walk on both at the
#      same moment (run_pair.sh after1).
# Logs and exit codes in R/proofs/; touches $S/proofs.done at the end.
set -u
W=/mnt/Projects/brickworks/.claude/worktrees/fullwalk
T=/mnt/Projects/brickworks/.claude/worktrees/fullwalk-tip
B=/mnt/Projects/brickworks/.claude/worktrees/fullwalk-base
R=$W/bench/results/fullwalk-2026-12-05
P=$R/proofs
S=/tmp/claude-1000/-mnt-Projects-brickworks/1948b9a5-72ca-4d00-9696-158dbd545925/scratchpad/fullwalk
export BOX_HEAVY_WAIT=21600
H=~/.claude/claude-core/bin/heavy
date -u +%FT%TZ > "$P/started.txt"

( cd "$T" && bash tools/fresh_import.sh > "$P/import_tip.log" 2>&1 </dev/null; echo $? > "$P/import_tip.rc" ) &
( cd "$B" && bash tools/fresh_import.sh > "$P/import_base.log" 2>&1 </dev/null; echo $? > "$P/import_base.rc" ) &
wait

probe() {  # probe TREE TAG NAME
  ( cd "$1" && bash tools/probe.sh "$3" > "$P/${3}_$2.log" 2>&1 </dev/null; echo $? > "$P/${3}_$2.rc" )
}
for name in likethis_probe likethis_tablet_probe likethis_phone_probe palette_probe keys4_probe replace_cost_probe handbuild_probe; do
  probe "$T" tip "$name" &
done
probe "$B" base likethis_probe &
probe "$B" base likethis_tablet_probe &

( cd "$T" && $H python3 tools/minitest.py tests/test_*.py > "$P/suite_tip.log" 2>&1 </dev/null; echo $? > "$P/suite_tip.rc" ) &

(
  ( cd "$T" && $H bash tools/export.sh web > "$P/export_tip.log" 2>&1 </dev/null; echo $? > "$P/export_tip.rc" ) &
  ( cd "$B" && $H bash tools/export.sh web > "$P/export_base.log" 2>&1 </dev/null; echo $? > "$P/export_base.rc" ) &
  wait
  if [ "$(cat "$P/export_tip.rc")" = 0 ] && [ "$(cat "$P/export_base.rc")" = 0 ]; then
    bash "$R/run_pair.sh" after1 "$T/build/web" "$B/build/web"
  else
    echo "an export failed: no walk pair" > "$P/after1.skipped"
  fi
) &
wait
date -u +%FT%TZ > "$P/ended.txt"
touch "$S/proofs.done"
