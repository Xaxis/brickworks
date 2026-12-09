#!/bin/bash
# unit_preview.sh WORKTREE [CHECK...] : a unit proves its site changes on a
# preview of its own before it says ready. Deploys the worktree to Vercel,
# unpromoted (never production, never main), then runs the browser checks
# for what the unit changed (flows_for.py since the commit it was made
# from), or the checks named, and site always. One pass or FAIL line a
# check; exits 0 only when every one passed. The preview goes without the
# secrets unreviewed code is not to hold (tools/deploy.sh --unit):
# orangecheck's signing secret, kept for code assembled for release.
#
# Four release previews held on 2026-10-22, each about an hour, and every
# time the fault was a check a unit had not run: units are not to deploy,
# so a flow that needed a deployment first ran on the release's preview.
#
# Results go to $RELEASE_OUT/<branch>_unit_*: the deploy's log and commit
# (_unit_preview.log, .sha), the checks' lines (_unit_pv.out) and each
# check's log (_unit_pv_<check>.log). UNIT_REUSE=1 runs the checks again on
# the preview this branch last made, if it was made from this very commit.
# While it deploys, _unit_preview.log links to this run's own log
# (_unit_preview.<run>.log), and the URL is read from that alone. Stopped
# (kill -- -PGID, or its pid alone), a run ends its deploy first, heavy's
# queued job too; killed outright, the deploy writes only its own run's log.
set -u
# A unit gives the live database way to a release train within ten minutes,
# not the train's hour: each of a preview's 10-14 live checks waited an hour
# behind m283/m284, so units sat 6-11 h on lines the train runs itself
# (keeptext5, stepnames, subexport, 2026-11-10). Behind other units it waits
# its turn, three hours at most: with ten minutes for both, four units'
# previews at once never ran 20 of pcredesign's 52 checks (2026-11-12).
# LIVE_GIVE_WAY and LIVE_WAIT (SECONDS) override.
export LIVE_GIVE_WAY="${LIVE_GIVE_WAY:-600}" LIVE_WAIT="${LIVE_WAIT:-10800}"
W=$(cd "${1:?usage: unit_preview.sh WORKTREE [CHECK...]}" && pwd) || exit 1
shift
# The worktree's own scripts, which know its own checks (ship.sh, m87).
mine="$W/tools/release/unit_preview.sh"
if [ -z "${RELEASE_HERE:-}" ] && [ -x "$mine" ] && [ "$(realpath "$0")" != "$(realpath "$mine")" ]; then
  exec "$mine" "$W" "$@"
fi
HERE=${RELEASE_HERE:-$(cd "$(dirname "$0")" && pwd)}
# Its checks queue in heavy: a timeout round this script counts that queue
# (three unit previews died unstarted at exit 124 on 11-22). Refused at once.
# shellcheck source=queue_wrap.sh
. "$HERE/queue_wrap.sh"
queue_wrap_check || exit 2
S=$(realpath -m "${RELEASE_OUT:-${TMPDIR:-/tmp}/brickworks-release}"); mkdir -p "$S"
# The release's priority is the release's alone.
unset BOX_HEAVY_PRIORITY
. "$HERE/preview_lib.sh" UNIT || exit 1
cd "$W" || exit 1
R=$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")
BRANCH=$(git rev-parse --abbrev-ref HEAD)
[ "$BRANCH" != HEAD ] || { echo "UNIT: $W is on no branch"; exit 1; }
case "$BRANCH" in main|rel-*) echo "UNIT: $BRANCH is a release's, not a unit's"; exit 1;; esac
TAG=${BRANCH//\//-}_unit
SHA=$(git rev-parse --short HEAD)
# What the unit changed: since where it left main, or the release branch it
# was made from when that is later. A unit made from rel-m147 before m147
# shipped would otherwise run every check m147's own changes call for. The
# local pre branch (pre261) counts too: each unit merged there has run its
# own checks, and the train runs them all again, so a unit that merged
# pre261 runs only its own (11-09: stepnames ran 59 checks over 5 h, most of
# them for six other units' changes).
# Main is what is live (live_base.sh): the main checkout's own `main` lagged at
# rel-m387 while releases went live by hand (2026-12-09).
LIVE=$("$HERE/live_base.sh" "$R") || exit 1
BASE=$(git merge-base HEAD "$LIVE") || exit 1
FROM="live, $(git rev-parse --short "$LIVE")"
for ref in $(git for-each-ref --format='%(refname:short)' 'refs/heads/rel-*' 'refs/heads/pre*'); do
  mb=$(git merge-base HEAD "$ref") || continue
  # A release that has merged this unit already holds all of it.
  [ "$mb" = "$(git rev-parse HEAD)" ] && continue
  if [ "$mb" != "$BASE" ] && git merge-base --is-ancestor "$BASE" "$mb"; then BASE=$mb; FROM=$ref; fi
done
# What is deployed is the working tree, and what is checked is the commit.
dirty=$(git status --porcelain --untracked-files=no; git status --porcelain -- web api tools/web ':!tools/web/node_modules')
[ -z "$dirty" ] || { echo "UNIT: commit first, a preview proves a commit:"; echo "$dirty" | sort -u | head -5; exit 1; }
echo "UNIT: $BRANCH at $SHA, changed since $(git rev-parse --short "$BASE") ($FROM): $(git diff --name-only "$BASE" HEAD | wc -l) files"
if [ $# -eq 0 ]; then
  flows=$(python3 tools/release/flows_for.py --since "$BASE") || exit 1
  echo "$flows" | sed 's/^/  /'
  read -r -a named <<< "$(echo "$flows" | sed -n 's/^checks: \([a-z_0-9 ]*\)$/\1/p')"
  set -- "${named[@]}"
fi
case " $* " in *" site "*) ;; *) set -- "$@" site;; esac
mapfile -t named < <(printf '%s\n' "$@" | awk '!seen[$0]++')
set -- "${named[@]}"
unwired=$(unwired_flows "$BASE")
[ -z "$unwired" ] || { echo "UNIT: held, a new flow no check runs:$unwired (name it in preview_checks.sh, or mark it there '# local only: NAME')"; exit 1; }
set -a; . "$R/.env"; set +a
URL=""
[ -n "${UNIT_REUSE:-}" ] && reused_preview "$TAG" "$SHA"
if [ -z "$URL" ]; then
  import_here || { echo "unit_preview: the import did not finish (tools/fresh_import.sh)"; exit 1; }
  deploy_preview "$TAG" "$SHA" --unit || exit 1
fi
echo "UNIT: checks on $URL: $*"
run_checks "$URL" "${TAG}_pv" "$@" || exit 1
# A check that gave way to a release (exit=75) runs again by itself as soon
# as that release's battery is off the live database, not after the whole
# release: units were told to wait for a train to serve, and sat two to four
# hours after its battery had ended (11-18). The wait holds no CPU slot.
# Its lines replace the gave-way ones; its logs are ${TAG}_pv_again_*.
# UNIT_RETRY_75=0 leaves them as they are.
if [ "${UNIT_RETRY_75:-1}" = 1 ]; then
  . "$HERE/live_db_lib.sh"
  for round in 1 2 3; do
    mapfile -t gave < <(sed -n 's/^\([a-z_0-9]*\) exit=75 .*/\1/p' "$S/${TAG}_pv.out" | awk '!seen[$0]++')
    [ ${#gave[@]} -gt 0 ] || break
    until=$(( EPOCHSECONDS + ${LIVE_WAIT:-10800} ))
    echo "UNIT: ${gave[*]} gave way to a release; again once its battery is off the live database (round $round)"
    while release_waits && [ "$EPOCHSECONDS" -lt "$until" ]; do sleep "${UNIT_RETRY_POLL:-30}"; done
    [ -n "${UNIT_RETRY_DRY:-}" ] && { echo "UNIT: dry, would run again: ${gave[*]}"; break; }
    run_checks "$URL" "${TAG}_pv_again" "${gave[@]}" || exit 1
    keep=$(grep -v -E "^($(IFS='|'; echo "${gave[*]}")) exit=" "$S/${TAG}_pv.out")
    { [ -n "$keep" ] && printf '%s\n' "$keep"; cat "$S/${TAG}_pv_again.out"; } > "$S/${TAG}_pv.out.new" \
      && mv "$S/${TAG}_pv.out.new" "$S/${TAG}_pv.out"
  done
fi
# What passed, as proof a release reads (lean.py): its check is run again
# only where what merged beside this unit since reaches it.
python3 "$HERE/lean.py" record checks "$TAG" "${PREVIEW_MADE:-$SHA}" "$SHA" "$S/${TAG}_pv.out" 2>&1 | sed 's/^/UNIT: /'
for name in "$@"; do
  line=$(grep -m1 "^$name exit=" "$S/${TAG}_pv.out")
  # Read as passed() reads it: " exit=0 " alone took "exit=0 fails=2" for a
  # pass (forev2 G5).
  if [ -z "$line" ]; then echo "FAIL $name did not report"
  elif line_passed "$line"; then echo "pass $line" | cut -c1-200
  else echo "FAIL $line" | cut -c1-200; fi
done
if passed "$S/${TAG}_pv.out" $#; then
  echo "UNIT: exit=0, $# checks passed on $URL"; exit 0
fi
echo "UNIT: exit=1, a check failed or did not run on $URL (logs: $S/${TAG}_pv_<check>.log)"; exit 1
