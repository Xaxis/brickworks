#!/bin/bash
# run_walk.sh RUN WEBDIR PORT [WALK ARGS...]: a relay on PORT serving WEBDIR (the real API and DB
# behind it), then walk_full.mjs --url=http://127.0.0.1:PORT/app --out=R/RUN ARGS, holding a slot
# of the live database's lock (tools/release/live_db.sh), all in one heavy job (appwalk3's).
# Log in R/RUN.log; touches $S/RUN.done at the end.
set -u
W=/mnt/Projects/brickworks/.claude/worktrees/fullwalk
R=$W/bench/results/fullwalk-2026-12-05
S=/tmp/claude-1000/-mnt-Projects-brickworks/1948b9a5-72ca-4d00-9696-158dbd545925/scratchpad/fullwalk
RUN=$1; WEB=$2; PORT=$3; shift 3
cd "$W" || exit 1
set -a; . ./.env; set +a
export BOX_HEAVY_WAIT=21600
mkdir -p "$R/$RUN"
EXTRA="$*"
~/.claude/claude-core/bin/heavy bash -c "
  node tools/web/relay_server.mjs $PORT --static='$WEB' > '$R/$RUN/relay.log' 2>&1 </dev/null &
  RP=\$!
  for n in \$(seq 1 60); do curl -s -o /dev/null http://127.0.0.1:$PORT/app && break; read -t 1 <> <(:) || true; done
  uptime > '$R/$RUN/load_before.txt'
  bash tools/release/live_db.sh fullwalk_$RUN timeout 7200 node '$R/walk_full.mjs' --url=http://127.0.0.1:$PORT/app --out='$R/$RUN' $EXTRA </dev/null
  echo \"walk rc=\$?\"
  uptime > '$R/$RUN/load_after.txt'
  kill \$RP 2>/dev/null
  wait 2>/dev/null
" > "$R/$RUN.log" 2>&1 </dev/null
touch "$S/$RUN.done"
