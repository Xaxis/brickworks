#!/bin/bash
# ship.sh WORKTREE TAG CHECK... : a release from a staging worktree.
# Preview deploy, the browser checks named, and only if every one passes
# (or fails on brickworks.diy too, where a train accepts it: SHIP_ACCEPT,
# or, a timing check, is no worse there run by turns with it: live_ab.sh),
# and every probe a train runs beside it (SHIP_PROBES): main fast-forwarded
# and pushed, that very preview promoted, the live site checked. Release
# jobs take BOX_HEAVY_PRIORITY, as other projects' do.
#
# SHIP_EXPORT=DIR SHIP_EXPORT_FROM=SHA: the web lane (train.sh). DIR is the
# export brickworks.diy serves, made from SHA (live_export.sh), and this
# commit's app is that one's: no import, no parse gate, no tool-list probe,
# and the preview is DIR with this tree's pages and API (deploy.sh --dir).
# Without it, the export this ship made is kept as the live one once
# brickworks.diy serves it, for the web lane after it.
set -u
TAG=$2
# Absolute: preview_checks runs from a copy and cds to it itself, and a
# relative path from here failed that cd (2026-10-15).
W=$(cd "$1" && pwd) || exit 1
shift 2
# The release's own scripts, not the copy this was started from: m87 was
# started from main's, whose preview_checks did not know the three checks
# m87 added, and held on "no such check" (2026-10-19).
mine="$W/tools/release/ship.sh"
if [ -z "${RELEASE_HERE:-}" ] && [ -x "$mine" ] && [ "$(realpath "$0")" != "$(realpath "$mine")" ]; then
  exec "$mine" "$W" "$TAG" "$@"
fi
# Every release runs the site check, and the frames check when its app is
# its own, named or not: a feature that taxed every frame (the grab handles,
# found twice a second) held a big model's timeline step at 6 s for hours
# while every check named passed (2026-10-17). The web lane's app is the
# export brickworks.diy serves, byte for byte, so its frames are live's: it
# ran frames anyway, 11 minutes of a release with nothing to find
# (fastship, 2026-11-23).
always="site frames"; [ -z "${SHIP_EXPORT:-}" ] || always="site"
for always in $always; do
  case " $* " in *" $always "*) ;; *) set -- "$@" "$always";; esac
done
# The main checkout (where .env and the shared catalogue live), wherever
# this worktree is, and where the release's logs go.
R=$(dirname "$(git -C "$(dirname "$0")" rev-parse --path-format=absolute --git-common-dir)")
HERE=${RELEASE_HERE:-$(cd "$(dirname "$0")" && pwd)}
S=$(realpath -m "${RELEASE_OUT:-${TMPDIR:-/tmp}/brickworks-release}"); mkdir -p "$S"
# Begun, this is TAG's latest attempt: a result left by one before, or by a
# waiter that gave up, would tell the release queued behind it that it had
# ended (m178 held on m177's, 2026-10-26). And it writes its own as it ends,
# begun by hand or queued: m181's promote, begun by hand, wrote none, and
# m182 queued behind it could only have waited for ever (2026-10-26).
rm -f "$S/$TAG.done" "$S/$TAG.gave_up"
# The ship runs in a child of this shell, which only waits for it: bash 5.2
# runs a trap that has come due as it begins to parse a "$(...)" it
# expands, the trap's own parse fails there, and the shell either goes on
# with its next command or keeps on as it was, the stop lost. Stopped so
# while it waited for a train's probes, this one ran on a minute in 4 of
# 1800, and a script of the same traps went on to its next command, writing
# done 0, in 33 of 200 (2026-11-03).
if [ -z "${SHIP_WORK:-}" ]; then
  work=""
  trap 'echo $? > "$S/$TAG.done"' EXIT
  # Stopped, it did not ship: without these the EXIT trap wrote the status
  # of the command the signal cut short, 0, and a waiter read a stopped m185
  # as shipped (2026-10-27). The ship first, which INT spares as a job in
  # the background.
  stopped() { [ -z "$work" ] || { kill -TERM "$work" 2>/dev/null; wait "$work"; }; exit "$1"; }
  trap 'stopped 129' HUP; trap 'stopped 130' INT; trap 'stopped 143' TERM
  SHIP_WORK=1 bash "$0" "$W" "$TAG" "$@" &
  work=$!
  wait "$work"
  exit
fi
export BOX_HEAVY_PRIORITY=1 SHIP_T0=${SHIP_T0:-$EPOCHSECONDS}
# And the CPU while its jobs run, over the project's own units: heavy's
# priority puts a release first in the queue only, and in its slot each
# check had a sixteenth of brickworks' CPU at load 100 beside fifteen units'
# jobs, 9 to 15 minutes a check (rel-m319, 2026-11-23). brickworks' slice
# hands the CPU to no cgroup below it (its cgroup.subtree_control is memory
# and pids), so its jobs share it by nice, which heavy sets to
# BOX_HEAVY_NICE (10): at 0 a release's thread weighs 1024 to a unit's 110.
# Other projects are untouched: between slices the owner's ranks decide
# (heavy --priority).
export BOX_HEAVY_NICE=${BOX_HEAVY_NICE:-0}
# More checks at once than a unit's three, and a timing check's wait for a
# calm project shorter: at load 100 the project never calmed, and oc and
# frames each waited out the whole 600 s, 20 of rel-m319's last 41-minute
# battery, then ran beside the same jobs anyway (2026-11-23).
export PC_AT_ONCE=${PC_AT_ONCE:-6} BOX_HEAVY_SOLO_WAIT=${SHIP_SOLO_WAIT:-180}
# A train runs the release's probes beside its ship (train.sh) and names in
# SHIP_PROBES the file it keeps while they run: "running PID: NAMES", then
# "failed: NAMES", gone once every one has passed. Main never moves while
# it is there. A ship begun by hand names none and waits for none.
probes_failed() {
  local st; st=$(cat "${SHIP_PROBES:-/nonexistent}" 2>/dev/null) || return 1
  case "$st" in failed:*) echo "SHIP: held, the probes failed:${st#failed:}"; return 0 ;; esac
  return 1
}
# The preview and its checks, as unit_preview.sh makes and runs them.
. "$HERE/preview_lib.sh" SHIP || exit 1
cd "$W" || exit 1
if [ -e "$(git rev-parse --git-dir)/merging" ]; then echo "SHIP: a merge in $W is still running its gates"; exit 1; fi
SHA=$(git rev-parse --short HEAD)
git -C $R merge-base --is-ancestor main "$SHA" || { echo "SHIP: $SHA does not contain main"; exit 1; }
# What the release changes, it changes from what is live: the build
# brickworks.diy serves, else origin/main (live_base.sh). The main checkout's
# own `main` lags while releases go live by hand: rel-m410's parse gate read
# every script changed since rel-m387, 506, not rel-m409's 137 (2026-12-09).
LIVE_BASE=$("$HERE/live_base.sh" "$R") || { echo "SHIP: held, no commit to compare with (live_base.sh)"; exit 1; }
unwired=$(unwired_flows "$LIVE_BASE")
[ -z "$unwired" ] || { echo "SHIP: held, a new flow no check runs:$unwired (name it in preview_checks.sh, or mark it there '# local only: NAME')"; exit 1; }
# Every download the page and the changelog link to answers, in seconds: a
# file that 404s fails only the person who clicked it. A manifest naming a
# repository that does not exist yet, or a source repository made private,
# breaks them all at once (the releases' move to Xaxis/brickworks-releases,
# 2026-10-27).
"$HERE/release_links.sh" "$W/web/releases.json" > "$S/${TAG}_links.out" 2>&1 \
  || { echo "SHIP: held, a download link does not answer (release_links.sh)"; grep FAIL "$S/${TAG}_links.out" | head -3; exit 1; }
set -a; . $R/.env; set +a
# SHIP_REUSE=1: the preview this TAG already made, if it was made from this
# very commit. A timing check that failed under load held a release twice
# on 2026-10-16, and the only way on was a fresh deploy and every check
# again. Reused, the checks named are run again on the same build, and
# all of them must pass, as ever.
URL=""
[ -n "${SHIP_REUSE:-}" ] && reused_preview "$TAG" "$SHA"
# The web lane: the app is the live export's, or the ship stops here. Its
# fit is live's too (deploy.sh --no-fit): 188 s of rel-m319's deploy.
DEPLOY_DIR=()
if [ -n "${SHIP_EXPORT:-}" ]; then
  [ -f "$SHIP_EXPORT/index.html" ] && [ -n "${SHIP_EXPORT_FROM:-}" ] \
    || { echo "SHIP: held, no export in SHIP_EXPORT ($SHIP_EXPORT), or SHIP_EXPORT_FROM not said"; exit 1; }
  app=$("$HERE/live_export.sh" app "$SHIP_EXPORT_FROM" HEAD | head -5 | paste -sd' ')
  [ -z "$app" ] || { echo "SHIP: held, app files differ from the export's tree (${SHIP_EXPORT_FROM:0:9}), so it needs an export of its own: $app"; exit 1; }
  DEPLOY_DIR=("--dir=$SHIP_EXPORT" --no-fit)
  echo "SHIP: the web lane: the export made from ${SHIP_EXPORT_FROM:0:9}, no import or probe"
fi
# The export this release made on an attempt before, made once and kept:
# TAG_export.sha names the commit whose export is in build/web, written once
# its gates passed and its preview deployed. A fix since that changed no app
# file (web/, api/, the checks) ships on it, with no import, gates or export
# again; rel-m319's reships exported the same app three times (2026-11-23).
OWN_EXPORT=""
if [ -z "$URL" ] && [ ${#DEPLOY_DIR[@]} -eq 0 ] && made=$(cat "$S/${TAG}_export.sha" 2>/dev/null) \
    && [ -f "$W/build/web/index.html" ] && git merge-base --is-ancestor "$made" HEAD 2>/dev/null \
    && [ -z "$("$HERE/live_export.sh" app "$made" HEAD | head -1)" ]; then
  OWN_EXPORT=$made
  DEPLOY_DIR=("--dir=$W/build/web" --no-fit)
  echo "SHIP: no app file changed since this release's own export (made from ${made:0:9}): it ships on it"
fi
# What CI ran on every push and nobody read: the version, the Python suite,
# the shell scripts. Beside the deploy and the checks, not before them, in a
# process group of its own: it ran 206 to 520 s in its slot, and as long
# again queued, before each of rel-m319's eight attempts made a preview
# (2026-11-23). Main moves only once it has passed (ci_held, below).
CI_PID="" CI_LOG=$S/${TAG}_ci_gate.log
rm -f "$CI_LOG.code"
# Run on a reused preview too, unless it passed on this very tree before: a
# reship whose change was only tests/ or the release tools reused its preview
# and never started the gate, which is what checks those (failopen, 11-30).
CI_TREE=$(git -C "$W" rev-parse "HEAD^{tree}")
if [ -n "$URL" ] && [ "$(cat "$S/${TAG}_ci_gate.passed" 2>/dev/null)" = "$CI_TREE" ]; then
  echo "SHIP: ci_gate.sh passed on this very tree on an attempt before (${TAG}_ci_gate.passed)"
else
  setsid bash -c '"$1" "$2" > "$3" 2>&1; echo $? > "$3.code"' _ "$HERE/ci_gate.sh" "$W" "$CI_LOG" &
  CI_PID=$!
  trap '[ -z "$CI_PID" ] || kill -TERM -- "-$CI_PID" 2>/dev/null' EXIT
fi
# Whether the gate has ended and failed: said once, and the ship ends.
# SHIP_GATE_OK="tests/a.py tests/b.py ...": test files whose failures the
# lead judged (known before the merge, the environment, docs pictures yet
# to be made) and ships past, each named in the log. Anything else failing,
# a shell script or the version, still holds. rel-m321 held 40 minutes on
# seven such failures with nothing visitors would see (2026-11-23).
CI_JUDGED=""
ci_held() {
  [ -n "$CI_PID" ] && [ -s "$CI_LOG.code" ] || return 1
  [ "$(cat "$CI_LOG.code")" = 0 ] && return 1
  local failed other unjudged
  failed=$(sed -n 's/^ *FAIL  \(tests\/[^: ]*\).*/\1/p' "$CI_LOG" | sort -u)
  other=$(grep -E 'FAILED|FAIL' "$CI_LOG" | grep -vE '^ *FAIL  tests/|python FAILED' | head -3)
  unjudged=$(for f in $failed; do case " ${SHIP_GATE_OK:-} " in *" $f "*) ;; *) echo "$f" ;; esac; done)
  # Shipped past only when every part ran: a gate cut off by its timeout or a
  # kill after the suite's judged failures printed no FAIL of its own, and the
  # lint and viewer checks after it never ran (failopen, 11-30).
  if [ -n "$failed" ] && [ -z "$unjudged" ] && [ -z "$other" ] && grep -q '^ci gate: every part ran' "$CI_LOG"; then
    [ -n "$CI_JUDGED" ] || { CI_JUDGED=1; echo "SHIP: ships past the Python suite's judged failures (SHIP_GATE_OK): $(echo $failed)"; }
    return 1
  fi
  tail -40 "$CI_LOG"
  if ! grep -q '^ci gate: every part ran' "$CI_LOG"; then
    echo "SHIP: held, ci_gate.sh NEVER RAN to its end (exit $(cat "$CI_LOG.code"), ${TAG}_ci_gate.log): the version, the Python suite and the scripts are not all checked"
    return 0
  fi
  echo "SHIP: held, the version, the Python suite or a shell script (ci_gate.sh exit $(cat "$CI_LOG.code"), ${TAG}_ci_gate.log)${unjudged:+: not judged: $(echo $unjudged)}"
  return 0
}
if [ -z "$URL" ] && [ ${#DEPLOY_DIR[@]} -eq 0 ]; then
  import_here || { echo "SHIP: held, the import did not finish (tools/fresh_import.sh)"; exit 1; }
  # The merge gates, here under the release's priority: every GDScript file
  # changed since what is live parses, and the tool list is the app's. Run per merge
  # without priority, each waited 30 to 70 minutes for a slot at load 50 on
  # 2026-10-16, before the release waited again (MERGE_GATES=ship).
  "$HERE/parse_gate.sh" "$W" "$LIVE_BASE"; code=$?
  [ "$code" = 2 ] && { echo "SHIP: held, the parse gate NEVER RAN to its end (above)"; exit 1; }
  [ "$code" = 0 ] || { echo "SHIP: held, a script does not parse"; exit 1; }
  # Watched inside heavy (tools/probe_watch.py): a script error then quiet ends in 120 s, not 1200.
  sync=$(~/.claude/claude-core/bin/heavy env XDG_DATA_HOME="$PWD/.scratch-data" timeout 1200 \
    python3 -I tools/probe_watch.py --label "the tool-list check" -- \
    godot --headless --path . --script src/dev/mcp_sync_probe.gd 2>&1); code=$?
  if ! grep -q "the MCP is in step with the app" <<< "$sync"; then
    # A check with no verdict line never ran to its end (no slot, its
    # timeout, a crash): not the same as one that found the list wrong.
    if grep -qE '^[0-9]+ FAILURE' <<< "$sync"; then
      echo "SHIP: held, the tool list is not the app's"; grep -E "FAIL" <<< "$sync" | head -3
    else
      echo "SHIP: held, the tool-list check NEVER RAN to its end (exit $code): $(grep -m1 -E '^(heavy|gpu): ' <<< "$sync" || tail -1 <<< "$sync")"
    fi
    exit 1
  fi
fi
if [ -z "$URL" ]; then
  probes_failed && exit 1
  ci_held && exit 1
  deploy_preview "$TAG" "$SHA" "${DEPLOY_DIR[@]}" || exit 1
  # An export of its own, made and deployed: kept for a reship.
  [ ${#DEPLOY_DIR[@]} -gt 0 ] || echo "$SHA" > "$S/${TAG}_export.sha"
fi
probes_failed && exit 1
ci_held && exit 1
run_checks "$URL" ${TAG}_pv "$@" || exit 1
cut -c1-160 $S/${TAG}_pv.out
probes_failed && exit 1
# A check that failed in the battery, two at a time beside other previews'
# batteries, runs once more alone before the release holds. m162's oc, and
# m164's oc and cloud_library, each stalled under load and passed alone on
# the same deployment (2026-10-24), and each time the rerun was done by
# hand. Each one does, whatever else failed: one timing check among rel-m249's
# five kept keys, library, model_page and together from theirs, and the lead
# reshipped them by hand (2026-11-02). Timing checks never get a second go:
# alone they would pass what the load showed (they run by turns with
# brickworks.diy instead, below). One that wrote no line gets its first.
# Both answers are kept: TAG_pv.out keeps the first, and TAG_alone_NAME.out
# the second.
# load is one: its bytes, when the bin is usable and each cold load's first
# pick in hand (timing_judge.py reads its ceilings). The pick links GL
# programs under SwiftShader, 0.1-2 s below load 40 and 6-35 s at 60-150:
# run alone and then on brickworks.diy at another hour, rel-m539 and rel-m540
# held on it while live failed it alike, and waited hours for a calm box
# (pickfast's 15 same-moment pairs: 1931 against 1929 ms, 2026-12-27).
TIMING=" frames play progress placing grab load "
# Each runs on brickworks.diy as it is (SHIP_STALE, below) beside its run
# alone here, not after them all: rel-m410's tablet and site ran alone one
# after the other, 12 minutes, and only then there, 11 more (trainfast,
# 2026-12-09). The two answers of a check are then had under the same load.
# At the release's priority, for a slot and at the live database's lock, as
# its runs alone here are: as a unit's it waited for the train's own mark,
# which goes only after them. What passes alone needs no answer there, and
# its run there is stopped. Never a timing check (by turns, below) or one
# that cannot run there (NEVER_LIVE, lean.py never-live: the lead's), and
# none while one of those failed unjudged: failing alone too, it holds the
# release with no run there of the rest (below).
NEVER_LIVE=" console console3 discovery "
STALE_PID=""
if [ -n "${SHIP_STALE:-}" ]; then
  early=""
  for name in "$@"; do
    case "$TIMING" in *" $name "*) continue ;; esac
    line_passed "$(grep -m1 "^$name exit=" $S/${TAG}_pv.out)" || early="$early $name"
  done
  # shellcheck disable=SC2086
  refused=" $(python3 "$HERE/lean.py" never-live --tree "$W" $early 2>/dev/null) "
  there=""; unjudged=""
  for name in $early; do
    case "$NEVER_LIVE$refused" in
      *" $name "*) awk -F'\t' -v n="$name" '$1 == n && $2 != "" {f = 1} END {exit !f}' "${SHIP_ACCEPT:-/dev/null}" 2>/dev/null \
                     || unjudged="$unjudged $name" ;;
      *) there="$there $name" ;;
    esac
  done
  rm -f $S/${TAG}_stale.{out,failing,asked}
  if [ -n "$there" ] && [ -z "$unjudged" ]; then
    echo "SHIP: failed beside others:$there; each runs on brickworks.diy now, beside its run alone here"
    echo "${there# }" > $S/${TAG}_stale.asked
    # shellcheck disable=SC2086
    # --live: brickworks.diy on purpose, which a flow refuses unless told (live_guard.mjs).
    setsid "$HERE/preview_checks.sh" --live https://brickworks.diy "$W" ${TAG}_stale $there >/dev/null 2>&1 &
    STALE_PID=$!
    end_beside() { local p; for p in $CI_PID $STALE_PID; do kill -TERM -- "-$p" 2>/dev/null; done; }
    trap end_beside EXIT
  fi
fi
still=""; again=""
for name in "$@"; do
  line=$(grep -m1 "^$name exit=" $S/${TAG}_pv.out)
  line_passed "$line" && continue
  if [ -z "$line" ]; then
    echo "SHIP: $name did not run; once, alone"
  else
    case "$TIMING" in *" $name "*) still="$still $name"; continue ;; esac
    echo "SHIP: $name failed beside others; once more, alone"
  fi
  probes_failed && exit 1
  # Through run_checks, which clears the answer first: a run that died
  # before writing one would leave the last attempt's pass to be read.
  run_checks "$URL" ${TAG}_alone_$name $name >/dev/null 2>&1
  cut -c1-160 $S/${TAG}_alone_$name.out | head -1
  again=1
  passed $S/${TAG}_alone_$name.out 1 || still="$still $name"
done
[ -n "$again" ] && [ -z "$still" ] && echo "SHIP: every check that failed beside others passed alone"
if [ -n "$STALE_PID" ]; then
  needed=""
  for name in $still; do case "$TIMING" in *" $name "*) ;; *) needed=1 ;; esac; done
  if [ -z "$needed" ]; then
    kill -TERM -- "-$STALE_PID" 2>/dev/null; wait "$STALE_PID" 2>/dev/null; STALE_PID=""
    rm -f $S/${TAG}_stale.{out,asked}
  fi
fi
# What passed here, as proof: a reship, or the release after this one,
# runs a check again only where its change since reaches it (lean.py).
# The build's commit and the commit whose checks ran, which differ on a
# reused preview.
mapfile -t ran_alone < <(ls -tr "$S/${TAG}"_alone_*.out 2>/dev/null)
fresh=()
for f in "${ran_alone[@]}"; do [ "$f" -nt "$S/${TAG}_pv.out" ] && fresh+=("$f"); done
python3 "$HERE/lean.py" record checks "$TAG" "${PREVIEW_MADE:-$SHA}" "$SHA" "$S/${TAG}_pv.out" "${fresh[@]}" 2>&1 | sed 's/^/SHIP: /'
ci_held && exit 1
# The release is done with the live database until it is live: the train's
# mark goes, and units take it in their turn again (live_db_lib.sh). Left
# until each train ended, the marks kept units off it for all but an hour
# of the sixteen from rel-m247's staging on, and 13 of their checks gave up
# after an hour each (2026-11-02).
[ -n "${SHIP_LIVE_MARK:-}" ] && rm -f "$SHIP_LIVE_MARK"
# What still fails here runs on brickworks.diy as it is, begun beside its
# run alone (above). A train staged runs it (SHIP_STALE). Every check named used to run there from the
# train's staging, beside the preview's battery: rel-m249's 74, ten hours
# of checks, at load 43 on 24 cores, and its preview's checks waited three
# hours for the lock behind them, to say which of the five that failed on
# its preview already failed there (2026-11-02).
# TAG_stale.failing: those that ran there and failed, as the same script
# (live's build has it unchanged), which a train may ship past
# (SHIP_ACCEPT: CHECK<TAB>REASON lines).
# A timing check runs on the preview and on brickworks.diy by turns
# instead, P L L P, judged by the numbers it prints (live_ab.sh,
# timing_judge.py): it holds the release only where the preview is worse
# than live beyond the noise, and is shipped past otherwise, its numbers in
# TAG_accepted and in a commit on top of the merge. One run there was luck:
# rel-m287 held twice on play while live passed it, and the lead's A/B by
# hand found the preview no slower; m142 and rel-m249 were the same
# (2026-11-11). The others run there first: one that holds the release
# saves the A/B its hour.
if [ -n "$still" ] && [ -n "${SHIP_STALE:-}" ]; then
  timed=""; other=""
  for name in $still; do
    case "$TIMING" in *" $name "*) timed="$timed $name" ;; *) other="$other $name" ;; esac
  done
  timed=${timed# }; other=${other# }
  held=""; there=""
  rm -f $S/${TAG}_ab.asked
  if [ -n "$other" ]; then
    echo "SHIP: failed here: $other; each runs on brickworks.diy as it is now"
    [ -n "$STALE_PID" ] || rm -f $S/${TAG}_stale.out
    rm -f $S/${TAG}_stale.failing
    echo "$other" > $S/${TAG}_stale.asked
    built=$(curl -s --max-time 20 https://brickworks.diy/app | grep -oE '/b/[0-9a-f]{7,40}/' | head -1)
    echo "$built" > $S/${TAG}_stale.build; built=${built#/b/}; built=${built%/}
    for name in $other; do
      script=$(sed -n "s/^[[:space:]]*\[$name\]=\"\([^ \"]*\).*/\1/p" tools/release/preview_checks.sh | head -1)
      [ -n "$script" ] && [ -n "$built" ] && git cat-file -e "$built^{commit}" 2>/dev/null \
        && ! git diff --quiet "$built" HEAD -- "$script" 2>/dev/null && echo "$name"
    done > $S/${TAG}_stale.changed
    # Never run there, as each changes what is live there (NEVER_LIVE): it
    # holds the release, with no run on brickworks.diy to ship past it by.
    # console flipped the real beta's switch until b66e9044a, and refuses
    # that part there now; console3's Run now runs the real crons there (the
    # gallery's front, api/_console_data.js) and writes the owner's audit
    # log; discovery chooses the week's pick that every visitor sees.
    # And those whose own script refuses brickworks.diy, given the check's
    # options (lean.py never-live): rel-m319's designer_period queued 45
    # minutes for a run there that could only exit 2 (2026-11-23). Either
    # kind is the lead's to judge: one named in SHIP_ACCEPT ships past, as
    # the lead said why; any other holds the release at once, with no run
    # there of the rest, as nothing they say could ship it (NEVER_LIVE, above).
    refused=" $(python3 "$HERE/lean.py" never-live --tree "$W" $other 2>/dev/null) "
    ran=""; never=""; unjudged=""
    for name in $other; do
      case "$NEVER_LIVE$refused" in *" $name "*) never="$never $name" ;; *) ran="$ran $name" ;; esac
    done
    echo "${never# }" | tr ' ' '\n' | sed '/^$/d' > $S/${TAG}_stale.never
    [ -z "$never" ] || echo "SHIP: never run on brickworks.diy, as each changes what is live there or its script refuses it:$never"
    for name in $never; do
      why=$(awk -F'\t' -v n="$name" '$1 == n {print $2; exit}' "${SHIP_ACCEPT:-/dev/null}" 2>/dev/null)
      [ -n "$why" ] || unjudged="$unjudged $name"
    done
    if [ -n "$unjudged" ]; then
      echo "SHIP: held, failed on the preview:$unjudged, which cannot run on brickworks.diy: the lead judges it (train.sh reship $TAG --accept NAME \"why\")"
      exit 1
    fi
    if [ -n "$STALE_PID" ]; then
      wait "$STALE_PID"; STALE_PID=""
    elif [ -n "$ran" ]; then
      env -u BOX_HEAVY_PRIORITY "$HERE/preview_checks.sh" --live https://brickworks.diy "$W" ${TAG}_stale $ran >/dev/null 2>&1
    else
      echo "done" > $S/${TAG}_stale.out
    fi
    # Failing there: a line that ran to a verdict (line_ran) and did not pass
    # (line_passed), read as every reader of a battery's lines reads it: an
    # "exit=0 fails=2" there failed there (forev2 G5), and one that printed
    # nothing of its own proved nothing either way.
    for name in $other; do
      line=$(grep -m1 "^$name exit=" $S/${TAG}_stale.out)
      if line_ran "$line" && ! line_passed "$line"; then
        grep -qx "$name" $S/${TAG}_stale.changed || echo "$name"
      fi
    done > $S/${TAG}_stale.failing
    for name in $other; do
      why=$(awk -F'\t' -v n="$name" '$1 == n {print $2; exit}' "${SHIP_ACCEPT:-/dev/null}" 2>/dev/null)
      if [ -n "$why" ] && grep -qx "$name" $S/${TAG}_stale.never; then
        here=$(grep -m1 "^$name exit=" $S/${TAG}_alone_$name.out 2>/dev/null || grep -m1 "^$name exit=" $S/${TAG}_pv.out)
        printf '%s: %s\n  here: %s\n  there: never run (the lead judged it)\n' "$name" "$why" "$(cut -c1-200 <<< "$here")" >> $S/${TAG}_accepted
        echo "SHIP: ships past $name, which cannot run on brickworks.diy, as the lead judged: $why"
      elif [ -n "$why" ] && grep -qx "$name" $S/${TAG}_stale.failing; then
        here=$(grep -m1 "^$name exit=" $S/${TAG}_alone_$name.out 2>/dev/null || grep -m1 "^$name exit=" $S/${TAG}_pv.out)
        printf '%s: %s\n  here: %s\n  there: %s\n' "$name" "$why" "$(cut -c1-200 <<< "$here")" \
          "$(grep -m1 "^$name exit=" $S/${TAG}_stale.out | cut -c1-200)" >> $S/${TAG}_accepted
        echo "SHIP: ships past $name, which fails on brickworks.diy too: $why"
      else
        held="$held $name"
      fi
    done
    there=$(grep -xF -f $S/${TAG}_stale.failing <<< "$(tr ' ' '\n' <<< "${held# }")" | paste -sd' ')
  fi
  if [ -n "$held" ]; then
    [ -z "$timed" ] || echo "SHIP: $timed not run by turns with brickworks.diy: the release holds on$held"
    echo "SHIP: held, failed on the preview:$held${timed:+ $timed}${there:+ (failing on brickworks.diy too: $there)}"; exit 1
  fi
  past=""
  [ -z "$timed" ] || echo "$timed" > $S/${TAG}_ab.asked
  for name in $timed; do
    probes_failed && exit 1
    echo "SHIP: $name failed here, a timing check: it runs on the preview and on brickworks.diy by turns (live_ab.sh)"
    "$HERE/live_ab.sh" "$W" "$TAG" "$name" "$URL" >/dev/null 2>&1; code=$?
    probes_failed && exit 1
    said=$(head -1 $S/${TAG}_ab_$name.judge 2>/dev/null)
    if [ "$code" = 0 ]; then
      why=$(awk -F'\t' -v n="$name" '$1 == n {print $2; exit}' "${SHIP_ACCEPT:-/dev/null}" 2>/dev/null)
      { echo "$name: by turns with brickworks.diy, $said${why:+; $why}"
        sed '1d; s/^/  /' $S/${TAG}_ab_$name.judge; } >> $S/${TAG}_accepted
      past="$past $name"
      echo "SHIP: $name $said"
    else
      held="$held $name"
      echo "SHIP: $name ${said:-could not be judged (live_ab.sh ended exit $code)}"
    fi
  done
  [ -z "$held" ] || { echo "SHIP: held, failed on the preview:$held (by turns with brickworks.diy: ${TAG}_ab_NAME.judge)"; exit 1; }
  # Its numbers in the commit main moves to, on top of the merge: the
  # merge's own words cannot change now, as its commit names the build the
  # checks passed. This one's tree is the merge's, so that build stands for
  # it (deploy_reads.sh) and is the one brickworks.diy will serve.
  if [ -n "$past" ]; then
    { echo "Ships past$past: no worse here than on brickworks.diy beyond the noise, by turns"
      for name in $past; do
        echo; awk -v n="$name: by turns" 'index($0, n) == 1 {on = 1; print; next} on && /^  / {print; next} {on = 0}' $S/${TAG}_accepted
      done
    } > $S/${TAG}_ab.msg
    made=${PREVIEW_MADE:-$SHA}
    # HEAD's own tree, whatever the index holds.
    words=$(git -c user.name=Xaxis -c "user.email=$(bash "$HERE/author.sh")" commit-tree "HEAD^{tree}" -p HEAD \
      -F $S/${TAG}_ab.msg) && git reset -q --soft "$words" \
      || { echo "SHIP: could not commit what it ships past in $W"; exit 1; }
    SHA=$(git rev-parse --short HEAD); PREVIEW_MADE=$made
    echo "SHIP: $SHA says what it ships past, on top of the merge; brickworks.diy will serve $made, the build its checks passed"
  fi
elif [ -n "$still" ]; then
  echo "SHIP: held, failed on the preview:$still"; exit 1
fi
# The train's probes, until every one has passed. The train's pid is in
# the file: one gone with no answer holds the release, where a train
# killed outright would otherwise leave this waiting for SHIP_PROBES_WAIT.
if [ -n "${SHIP_PROBES:-}" ]; then
  until=$(( $(date +%s) + ${SHIP_PROBES_WAIT:-10800} )); said=""
  while [ -e "$SHIP_PROBES" ]; do
    probes_failed && exit 1
    pid=$(sed -n 's/^running \([0-9]*\):.*/\1/p' "$SHIP_PROBES" 2>/dev/null)
    if [ -n "$pid" ] && ! kill -0 "$pid" 2>/dev/null; then
      sleep 1  # its answer, written as it ended
      [ -e "$SHIP_PROBES" ] || break
      probes_failed && exit 1
      echo "SHIP: held, the train running the probes (pid $pid) is gone, with no answer"; exit 1
    fi
    [ "$(date +%s)" -lt "$until" ] || { echo "SHIP: held, the probes ran past SHIP_PROBES_WAIT"; exit 1; }
    [ -n "$said" ] || { said=1; echo "SHIP: the checks passed; main waits for the probes ($(cut -d: -f2- "$SHIP_PROBES" | wc -w) named)"; }
    sleep "${SHIP_POLL:-10}"
  done
  echo "SHIP: every probe passed"
fi
# The CI gate run beside the ship, until it has ended: main moves only once
# it has passed.
if [ -n "$CI_PID" ]; then
  until [ -s "$CI_LOG.code" ]; do
    if ! kill -0 "$CI_PID" 2>/dev/null; then
      sleep 1; [ -s "$CI_LOG.code" ] || { echo "SHIP: held, ci_gate.sh ended with no verdict (${TAG}_ci_gate.log)"; exit 1; }
    fi
    sleep 5
  done
  ci_held && exit 1
  if [ -z "$CI_JUDGED" ]; then
    echo "SHIP: ci_gate.sh passed beside the ship ($(grep -c '^ci gate: .* ok' "$CI_LOG") parts ok)"
    # The tree it passed on, which a reship on a reused preview may skip it by.
    echo "$CI_TREE" > "$S/${TAG}_ci_gate.passed"
  fi
fi
# A rehearsal (SHIP_REHEARSE, train.sh's TRAIN_REHEARSE) ends here, every
# gate passed, with how long the ship took: the release path timed on a
# preview, main and brickworks.diy untouched.
if [ -n "${SHIP_REHEARSE:-}" ]; then
  echo "SHIP: rehearsed: every gate passed; a release would move main to $SHA and promote $URL now, $(( EPOCHSECONDS - SHIP_T0 )) s after the ship began"
  exit 0
fi
# A hold set by hand stops a release here, before main moves, even one
# already under way: $S/HOLD for every release, $S/<tag>.hold for this one.
# Stopping the waiter that queued it does not stop a ship already started:
# m50 went out with a regression the session thought it had held (2026-10-17).
for hold in "$S/HOLD" "$S/${TAG}.hold"; do
  [ -e "$hold" ] && { echo "SHIP: held by $hold ($(cat "$hold" 2>/dev/null))"; exit 1; }
done
# Godot's import makes a .uid beside each script with none. One the release
# now carries, made here untracked, would stop the fast-forward; the
# release's wins, as in merge_unit.sh (stage223's 106, 2026-10-30).
for f in $(git -C $R diff --name-only main "$SHA" -- '*.uid'); do
  if [ -f "$R/$f" ] && ! git -C $R ls-files --error-unmatch "$f" >/dev/null 2>&1; then rm "${R:?}/${f:?}"; fi
done
git -C $R merge --ff-only "$SHA" >/dev/null && env -u GITHUB_TOKEN git -C $R push -q origin main || { echo "SHIP: could not fast-forward or push main"; exit 1; }
# The main checkout's scripts moved, its class list did not: a bench run
# from it drew no pictures ("TouchSizing not declared", 2026-10-27). Its
# import takes 10+ minutes, so it runs beside the deploy, not before it.
(cd "$R" && setsid nohup bash tools/fresh_import.sh > "$S/${TAG}_main_import.log" 2>&1 &)
echo "SHIP: main is $SHA, authors: $(git -C $R log --since='1 day ago' --format='%an <%ae>' | sort | uniq -c | tr '\n' ' ')"
# The build the checks passed goes live itself (deploy.sh --promote): the
# preview is a production build no domain points at yet. m214 waited
# minutes more on deploy.sh --prod, which built, uploaded and checked the
# same commit again, and the lead promoted the preview by hand (2026-10-30).
# Never a unit's preview, which lacks secrets production needs: this one
# was made above without --unit, or is this TAG's own, reused, whose log
# would say so. Should the promotion not go, production is deployed afresh,
# as it was before.
: > "$S/${TAG}_prod.log"
# Each deploy writes into a log of this run's own and is ended with it
# (run_owned): stopped, a ship's promotion went on, put the release live
# after the ship had said it did not, and wrote its "serves" line into the
# next ship's log of the same tag, which a train reads to say it is live.
prod_deploy() {
  local own="$S/${TAG}_prod.$EPOCHSECONDS-$$.log" code
  run_owned "$own" env SHIP_DEPLOY=1 "$@"; code=$?
  cat "$own" >> "$S/${TAG}_prod.log" && rm -f "$own"
  return "$code"
}
deployed=0
# Where brickworks.diy points now, to go back to should the release break it
# (live_smoke.sh guard, below).
PREV=$("$HERE/live_smoke.sh" current 2>/dev/null) || PREV=""
# What the domain will serve: the preview's own commit, before SHA when only
# checks changed since (reused_preview), or SHA built afresh.
LIVE=${PREVIEW_MADE:-$SHA}
if grep -q "a unit's preview" "$S/${TAG}_preview.log" \
    || ! prod_deploy timeout 900 tools/deploy.sh --promote="$URL"; then
  echo "SHIP: $URL not promoted; deploying production afresh"
  LIVE=$SHA
  # On the export this ship deployed, not one made again (deploy.sh --dir).
  PROD_DIR=("${DEPLOY_DIR[@]}")
  [ ${#PROD_DIR[@]} -gt 0 ] || [ ! -f "$W/build/web/index.html" ] || PROD_DIR=("--dir=$W/build/web")
  # The queue is bounded by heavy's BOX_HEAVY_WAIT, the run by the inner timeout (preview_lib.sh).
  prod_deploy ~/.claude/claude-core/bin/heavy timeout 3000 tools/deploy.sh --prod "${PROD_DIR[@]}"
  deployed=$?
fi
# A failed deploy is a failed ship. m174's lost one size of its start check
# to a timed-out connection, was never promoted, and still wrote done 0: its
# live checks passed against m173, and m175's ship began on top of it
# (2026-10-26).
if [ $deployed -ne 0 ]; then
  grep -E "serves|deploy FAILED" $S/${TAG}_prod.log | sed 's/^/SHIP: /'
  echo "SHIP: main is $SHA but production is not (deploy exit $deployed): deploy it again with PROD_BY_HAND=\"$TAG's deploy failed\" tools/deploy.sh --prod${DEPLOY_DIR[*]:+ ${DEPLOY_DIR[*]}}"
  exit 1
fi
# The CDN keeps serving the last pages for a minute or so after the promotion.
sleep "${SHIP_CDN_WAIT:-90}"
# And the live checks go on only against this build.
serves() { curl -s --max-time 30 "https://brickworks.diy/app?v=$EPOCHSECONDS" | grep -q "/b/$LIVE/"; }
serves || { sleep 120; serves; } || {
  grep -E "serves|deploy FAILED" $S/${TAG}_prod.log | sed 's/^/SHIP: /'
  echo "SHIP: deployed, but https://brickworks.diy/app does not serve /b/$LIVE/"; exit 1; }
# The live site looked at, read-only (the home, a model's page, Talk, the
# app's start), and put back on the build before should the release have
# broken it (live_smoke.sh guard, fastship 2026-11-23). Before the line a
# train behind waits for: a release put back never says it serves, every
# release waits behind $S/HOLD, and the export it made is not kept for the
# web lane. Main has it and live does not until the lead reverts or fixes it.
if [ -n "$PREV" ]; then
  LIVE_SMOKE_OUT=$S/${TAG}_smoke "$HERE/live_smoke.sh" guard brickworks.diy "$PREV" "$TAG" > "$S/${TAG}_smoke.out" 2>&1
  smoke=$?
  grep -E '^live_smoke: ' "$S/${TAG}_smoke.out" | tail -3 | sed 's/^/SHIP: /'
  case $smoke in
    0) ;;
    2) echo "SHIP: the live smoke gave no verdict (${TAG}_smoke.out): nothing was rolled back" ;;
    *) echo "$TAG rolled back by its live smoke ($(date -u +%FT%H:%MZ)): main has $SHA, brickworks.diy the build before; revert or fix it, then rm this file" > "$S/HOLD"
       echo "SHIP: held every release ($S/HOLD): main is $SHA and brickworks.diy is not"
       exit 1 ;;
  esac
else
  echo "SHIP: no deployment named for brickworks.diy before the promotion (live_smoke.sh current), so no live smoke to roll back by"
fi
# The export this ship made, or its own one made on an attempt before, kept
# as the live one for the web lane, before the line a train behind waits for
# says it serves: a web lane staged after this release reads it once it
# does. Never fails a ship.
if [ ${#DEPLOY_DIR[@]} -eq 0 ] || [ -n "$OWN_EXPORT" ]; then
  if [ -f "$W/build/web/index.html" ]; then
    RELEASE_OUT=$S "$HERE/live_export.sh" keep "$TAG" "${OWN_EXPORT:-$LIVE}" "$W/build/web" 2>&1 | sed 's/^/SHIP: /'
  else
    echo "SHIP: no export in $W/build/web to keep: a web lane waits for a release that makes one"
  fi
fi
grep -E "serves|deploy FAILED" $S/${TAG}_prod.log | sed 's/^/SHIP: /'
# Written down for the owner's console (/admin#site): which release is live,
# since now, with its train's title and units. Never fails a ship.
"$HERE/release_live.sh" "$TAG" "$LIVE" "$S/$TAG.train" 2>&1 | sed 's/^/SHIP: /'
# And which deployment variables are set in which environments, by name only,
# for its Switches (/admin#switches). Never fails a ship either.
"$HERE/env_names.sh" 2>&1 | sed 's/^/SHIP: /'
# canary: sign-up still shut and a new person still signs in by a code, on
# production's own route and settings (api/_canary.js, 2026-10-24).
# personstart_live: the studio started as a person's browser starts it,
# signed out (nullfn, 2026-12-12: no check started it so before).
# Cleared first, as run_checks clears: an attempt before may have left its own.
rm -f $S/${TAG}_live.out $S/${TAG}_live2.out
"$HERE/preview_checks.sh" --live https://brickworks.diy "$W" ${TAG}_live site share_probe canary personstart_live
if passed $S/${TAG}_live.out 4; then
  cut -c1-160 $S/${TAG}_live.out
else
  sleep 120; "$HERE/preview_checks.sh" --live https://brickworks.diy "$W" ${TAG}_live2 site share_probe canary personstart_live
  cut -c1-160 $S/${TAG}_live2.out 2>/dev/null
  # Judged, not only shown: the second run's answer was printed and the ship
  # ended 0 whatever it said, so a train read live checks that never ran, or
  # failed twice, as passed (failopen, 11-30). Live either way: main has it
  # and brickworks.diy serves it, and the train says so with this exit.
  if ! passed $S/${TAG}_live2.out 4; then
    if [ -s $S/${TAG}_live2.out ] && ! grep -qE ' exit=(2|75|124|125|127|1[3-9][0-9]|2[0-9][0-9]) ' $S/${TAG}_live2.out; then
      echo "SHIP: live, but its live checks failed twice (${TAG}_live.out, ${TAG}_live2.out)"
    else
      echo "SHIP: live, but its live checks NEVER RAN to their end twice (${TAG}_live.out, ${TAG}_live2.out)"
    fi
    exit 1
  fi
fi
