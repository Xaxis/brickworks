#!/bin/bash
# after_proofs.sh : once proofs.sh has ended, keep the snapshots' probe pictures in R/proofs/shots_*
# and remove both snapshots (retire_wt.sh, which keeps their shots/ too). Touches $S/after_proofs.done.
set -u
M=/mnt/Projects/brickworks
T=$M/.claude/worktrees/fullwalk-tip
B=$M/.claude/worktrees/fullwalk-base
R=$M/.claude/worktrees/fullwalk/bench/results/fullwalk-2026-12-05
S=/tmp/claude-1000/-mnt-Projects-brickworks/1948b9a5-72ca-4d00-9696-158dbd545925/scratchpad/fullwalk
while [ ! -e "$S/proofs.done" ]; do sleep 60; done
mkdir -p "$R/proofs/shots_tip" "$R/proofs/shots_base"
[ -d "$T/shots" ] && cp -a "$T/shots/." "$R/proofs/shots_tip/"
[ -d "$B/shots" ] && cp -a "$B/shots/." "$R/proofs/shots_base/"
# pre261's snapshot held only the new probe file: put it back so the tree is clean to retire.
git -C "$B" checkout -- src/dev/likethis_probe.gd
cd "$M" || exit 1
bash tools/release/retire_wt.sh fullwalk-tip fullwalk-base > "$R/proofs/retire.log" 2>&1
git branch -D fullwalk-tip fullwalk-base >> "$R/proofs/retire.log" 2>&1
touch "$S/after_proofs.done"
