#!/usr/bin/env bash
# relay_probe.sh NAME : one of the probes tools/suite/out.txt keeps out of
# runs for want of the relay (account, connector, tabs, tabpair, together,
# desktop_cloud, mybricks, mysets, localbricks, keptbuilt,
# partplaces, ppreview, ppreview2, and mcpreach3's r5), run on a relay of its own: .env's keys, a free port, the
# relay's address handed the way the probe's header takes it, the live
# database's lock held (they make accounts in production Supabase), and the
# relay stopped after. Exits as the probe does.
#
# By hand, connector_probe ran with no relay once and with "--" for its port
# once, failed every check each time for the setup, and was read as the
# code's: rel-m252's, then connectany's (2026-11-03).
set -u
cd "$(dirname "$0")/.." || exit 2
name=${1:?usage: relay_probe.sh NAME [-- PROBE ARGS]}; shift; name=${name%.gd}; name=${name##*/}; name=${name%_probe}
port=$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])') || exit 2
api=http://127.0.0.1:$port
hold=(); args=(); env=()
case $name in
  connector|tabs|tabpair) args=("$port") ;;
  account|desktop_cloud|mybricks) env=("BRICKWORKS_API=$api") ;;
  # mysets: a set from a photo, a set's missing parts (its Brickognize is a
  # stand-in of its own on the first free port of 9960-9969).
  mysets) env=("BRICKWORKS_API=$api") ;;
  # localbricks: a set's missing parts kept with the account and left out
  # of what is built from it, signed in through the sign-in screen (APP_UX6 #8).
  localbricks) env=("BRICKWORKS_API=$api") ;;
  # keptbuilt: a set marked Built leaves the counts, kept with the account,
  # in the files and over MCP (APP_UX9 #6).
  keptbuilt) env=("BRICKWORKS_API=$api") ;;
  # partplaces: where each part is kept, with the account, in the parts list,
  # the booklet, the CSV and over MCP (APP_UX9 #14).
  partplaces) env=("BRICKWORKS_API=$api") ;;
  # ppreview, ppreview2: an independent review's attacks on where each part
  # is kept (odd places, Enter and the focus, a paste over 40, a place held
  # no more, Put them there asking first, the booklet), kept by ppfix.
  ppreview|ppreview2) env=("BRICKWORKS_API=$api") ;;
  # mcpreach3: its r5 adds a set to a throwaway account's collection by
  # MCP; the rest runs in the suite, which has no relay (windowed.txt).
  mcpreach3) env=("BRICKWORKS_API=$api") ;;
  together) hold=("--hold=together_sessions,together_ops,together_people,together_snapshot_parts"); args=("--api=$api") ;;
  *) echo "relay_probe: $name is not one of the relay's probes (account connector tabs tabpair together desktop_cloud mybricks mysets localbricks keptbuilt partplaces ppreview ppreview2 mcpreach3)" >&2; exit 2 ;;
esac
# The keys are the main checkout's: a worktree has no .env of its own.
keys=.env
[ -f "$keys" ] || keys="$(cd "$(git rev-parse --git-common-dir)/.." && pwd)/.env"
[ -f "$keys" ] || { echo "relay_probe: no .env here or in the main checkout" >&2; exit 2; }
set -a
# shellcheck disable=SC1090
. "$keys"
set +a
log=$(mktemp "${TMPDIR:-/tmp}/relay_probe.$name.XXXXXX.log") || exit 2
# --live-db: these probes sign throwaways in and write as them (relay_server.mjs).
setsid node tools/web/relay_server.mjs "$port" --live-db "${hold[@]}" > "$log" 2>&1 < /dev/null &
relay=$!
trap 'kill -TERM -- "-$relay" 2>/dev/null' EXIT
for _ in $(seq 1 60); do curl -s -o /dev/null "$api/" && break; sleep 1; done
curl -s -o /dev/null "$api/" || { echo "relay_probe: the relay never answered on $port; its log, $log:" >&2; tail -n 5 "$log" >&2; exit 1; }
echo "relay_probe: $name on the relay at $api (its log $log)"
# What follows NAME goes to the probe (-- --shots=DIR): dropped before
# mysets (2026-11-07), so the recipes' --shots never reached a probe.
[ "${1:-}" != -- ] || shift
tools/release/live_db.sh "relay_probe $name" env "${env[@]}" tools/probe.sh "${name}_probe" "${args[@]}" "$@"
