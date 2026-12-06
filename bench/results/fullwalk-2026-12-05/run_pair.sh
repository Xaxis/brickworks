#!/bin/bash
# run_pair.sh RUN TIPWEB BASEWEB : the walk on two web builds at the same moment, in one heavy job:
# a relay for each (14171 the tip's, 14172 pre261's), each walk holding its own slot of the live
# database's lock (tools/release/live_db.sh). Results in R/RUN_tip and R/RUN_base; log R/RUN.log;
# touches $S/RUN.done at the end.
set -u
W=/mnt/Projects/brickworks/.claude/worktrees/fullwalk
R=$W/bench/results/fullwalk-2026-12-05
S=/tmp/claude-1000/-mnt-Projects-brickworks/1948b9a5-72ca-4d00-9696-158dbd545925/scratchpad/fullwalk
RUN=$1; TIP=$2; BASE=$3
cd "$W" || exit 1
set -a; . ./.env; set +a
export BOX_HEAVY_WAIT=21600
mkdir -p "$R/${RUN}_tip" "$R/${RUN}_base"
~/.claude/claude-core/bin/heavy bash -c "
  node tools/web/relay_server.mjs 14171 --static='$TIP' > '$R/${RUN}_tip/relay.log' 2>&1 </dev/null &
  RT=\$!
  node tools/web/relay_server.mjs 14172 --static='$BASE' > '$R/${RUN}_base/relay.log' 2>&1 </dev/null &
  RB=\$!
  for n in \$(seq 1 60); do curl -s -o /dev/null http://127.0.0.1:14171/app && curl -s -o /dev/null http://127.0.0.1:14172/app && break; read -t 1 <> <(:) || true; done
  uptime > '$R/${RUN}_tip/load_before.txt'
  bash tools/release/live_db.sh fullwalk_${RUN}_tip timeout 7200 node '$R/walk_full.mjs' --url=http://127.0.0.1:14171/app --out='$R/${RUN}_tip' </dev/null > '$R/${RUN}_tip/walk.log' 2>&1 &
  WT=\$!
  bash tools/release/live_db.sh fullwalk_${RUN}_base timeout 7200 node '$R/walk_full.mjs' --url=http://127.0.0.1:14172/app --out='$R/${RUN}_base' </dev/null > '$R/${RUN}_base/walk.log' 2>&1 &
  WB=\$!
  wait \$WT; echo \"tip walk rc=\$?\"
  wait \$WB; echo \"base walk rc=\$?\"
  uptime > '$R/${RUN}_tip/load_after.txt'
  kill \$RT \$RB 2>/dev/null
  wait 2>/dev/null
" > "$R/$RUN.log" 2>&1 </dev/null
touch "$S/$RUN.done"
