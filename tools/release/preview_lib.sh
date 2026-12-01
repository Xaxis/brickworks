# shellcheck shell=bash
# preview_lib.sh: what ship.sh and unit_preview.sh share, sourced by both:
# a preview of a worktree, and the browser checks run on it. A unit that
# proved its site change on a preview of its own, the same way a release
# does, would not have held four release previews on 2026-10-22.
# The caller is in the worktree and sets W (it, absolute), S (where results
# go) and HERE (the scripts), and gives its name as the one argument: the
# word its lines begin with.
# Checked, since sourced with none it would read the caller's own first one.
WHO=${1:-}
case "$WHO" in SHIP|UNIT) ;; *) echo "preview_lib.sh is sourced with one argument, SHIP or UNIT"; return 1;; esac

# Every check named reported, and passed. A battery that never ran writes
# no results, and "no failed line" read as a pass: m31 went on to deploy
# production with no check run (2026-10-15).
passed() {
  local out=$1 want=$2 line n=0
  [ -s "$out" ] || return 1
  while IFS= read -r line; do
    case "$line" in [a-z0-9_]*" exit="*) ;; *) continue ;; esac
    line_passed "$line" || return 1
    n=$((n + 1))
  done < "$out"
  [ "$want" -eq 0 ] || [ "$n" -eq "$want" ]
}

# line_passed LINE: a battery's line (preview_checks.sh's "NAME exit=E
# fails=F Ts said=S :: ITS LAST LINE") says its check passed: it exited 0,
# counted no FAIL line, and printed a line of its own. A FAIL counted is a
# failure whatever the exit: none of 5,423 exit=0 lines in release-out had one
# (11-30). said=0 is a check that exited 0 having printed nothing of its own,
# which proved nothing (forev2 G6). A line written before said= was has none,
# and is read as it was. Every reader of a battery's lines asks here, or in
# train.sh's copy (a train runs a frozen copy of itself), which
# tests/test_failopen3.py holds to the same answers: a reader of " exit=0 "
# alone took "exit=0 fails=2" for a pass, and the reship skipped that check
# (forev2 G5, 12-01).
line_passed() {
  local head=" ${1%% :: *} "
  case "$head" in *" exit=0 "*) ;; *) return 1 ;; esac
  case "$head" in *" fails="[!0]*|*" fails=0"[0-9]*|*" said=0 "*) return 1 ;; esac
  return 0
}

# line_ran LINE: whether the check of a battery's line ran to a verdict there,
# passed or failed: not when it wrote no line, was never begun (75: the live
# lock stayed busy, 125: not begun in its time, 127: no such check), or exited
# 0 having printed nothing of its own (said=0). Read where a failure must be
# one that ran: on brickworks.diy, "fails there too" lets a release ship past.
line_ran() {
  local head=" ${1%% :: *} "
  [ -n "$1" ] || return 1
  case "$head" in *" exit=75 "*|*" exit=125 "*|*" exit=127 "*) return 1 ;; esac
  case "$head" in *" exit=0 "*" said=0 "*) return 1 ;; esac
  return 0
}

# The browser flows added since BASE that no check runs, by name. A new flow
# proves nothing on a deployment until a check runs it: play and designers
# were proven only against the local server and held m87 three times there
# (2026-10-19). Each one is named in preview_checks.sh, or marked there
# "# local only: NAME" with why.
unwired_flows() {
  local f
  for f in $(git diff --name-only --diff-filter=A "$1" HEAD -- 'tools/web/*_flow.mjs'); do
    grep -qF "$(basename "$f")" "$HERE/preview_checks.sh" || printf ' %s' "$(basename "$f")"
  done
}

# The rule for what the deploy reads, shared with tools/deploy.sh.
. "$HERE/deploy_reads.sh"

# reused_preview NAME SHA: the preview NAME made, in URL, if it was made
# from this very commit, or from one before it when all that changed since is
# the browser checks or the release tools, which the deploy never reads. A
# fixed check otherwise cost a new preview and every check again: m145's
# profile, m148's feed and notifications checks, all on 2026-10-22.
reused_preview() {
  URL=""
  local made; made=$(cat "$S/${1}_preview.sha" 2>/dev/null)
  [ -n "$made" ] || return 1
  local since=""
  if [ "$made" != "$2" ]; then
    unread_since "$made" "$2" || return 1
    since=$(git diff --name-only "$made" "$2")
  fi
  URL=$(grep -oE "deploy done https://[^ ]+" "$S/${1}_preview.log" | cut -d' ' -f3)
  # The commit the reused preview serves, which brickworks.diy will serve
  # once it is promoted: ship.sh reads it.
  # shellcheck disable=SC2034
  [ -n "$URL" ] && PREVIEW_MADE=$made
  [ -n "$URL" ] && echo "$WHO: reusing preview $URL, made from $made${since:+ (since then only checks and release tools: $(printf '%s\n' "$since" | tr '\n' ' '))}"
}

# The import a worktree needs before it can export the web build.
# fresh_import.sh imports only when the class list is behind the scripts
# or a resource's import is unmade,
# waits out an import already running, and fails when it cannot finish. The
# bare `timeout 900 heavy godot --import` this was spent its time waiting for
# a slot at load, said nothing, and m155's gate then read a class list
# without the sculpt: "the tool list is not the app's" (2026-10-23).
import_here() {
  tools/fresh_import.sh
}

# run_owned OWN CMD...: CMD, its output in OWN, a file of this run's own, and
# ended with this run. A TERM, INT or HUP to this shell ends CMD first, then
# the shell: a timeout passes the signal on to its process group, and heavy
# to its job. Killed, a run used to take none of it along: GNU timeout puts
# itself in a process group of its own, so `kill -- -PGID` missed the
# timeout around heavy, and ship.sh's stop (its work's pid alone) missed it
# too. hubprogram's deploy went on after its run was killed, wrote a second
# "deploy done" into the next run's log, and that run took both URLs
# (2026-11-18). This shell only waits while the trap is set, as ship.sh's
# does, so it never comes due in the middle of a "$(...)" (bash 5.2). The
# caller's own TERM, INT and HUP traps are put back after.
run_owned() {
  local own=$1 saved code; shift
  saved=$(trap -p TERM INT HUP)
  OWNED=""
  trap 'owned_end 143' TERM; trap 'owned_end 130' INT; trap 'owned_end 129' HUP
  "$@" > "$own" 2>&1 &
  OWNED=$!
  wait "$OWNED"; code=$?
  trap - TERM INT HUP; eval "$saved"
  return "$code"
}
owned_end() {
  [ -z "${OWNED:-}" ] || { kill -TERM "$OWNED" 2>/dev/null; wait "$OWNED"; }
  exit "$1"
}

# deploy_preview NAME SHA [OPTION...]: this worktree on Vercel, unpromoted
# (tools/deploy.sh without --prod: no domain points at it), in URL, with the
# deploy's options (a unit's: --unit). Its log is NAME_preview.log, and the
# commit it was made from NAME_preview.sha. The deploy's own 50 minutes start
# once heavy gives it a slot; the wait for one is heavy's own BOX_HEAVY_WAIT
# (3 h, or what the caller set). An outer `timeout 10800` round heavy counted
# the queue too, and at load 70 seo2's deploy died in it unstarted (2026-11-22).
# With the timeout outside heavy, shareread's deploy spent its 50 minutes
# queued behind rel-m252's checks and failed with an empty log (2026-11-03).
# The deploy writes into a log of this run's own, NAME_preview.<run>.log,
# which NAME_preview.log links to while it runs and becomes once it ends,
# and the URL is read from that log alone: a deploy that outlived its run
# (a run killed outright) writes only into its own run's log.
deploy_preview() {
  local name=$1 sha=$2 own; shift 2
  own="$S/${name}_preview.$EPOCHSECONDS-$$.log"
  rm -f "$S/${name}_preview.sha"
  : > "$own" && ln -sfn "${own##*/}" "$S/${name}_preview.log"
  run_owned "$own" ~/.claude/claude-core/bin/heavy timeout 3000 tools/deploy.sh "$@"
  URL=$(grep -oE "deploy done https://[^ ]+" "$own" | cut -d' ' -f3)
  mv -f "$own" "$S/${name}_preview.log"
  [ -n "$URL" ] || { echo "$WHO: preview deploy failed"; tail -3 "$S/${name}_preview.log"; return 1; }
  echo "$sha" > "$S/${name}_preview.sha"
  echo "$WHO: preview $URL"
}

# run_checks URL OUT CHECK...: the checks named, on URL, one line each in
# $S/OUT.out (tools/release/preview_checks.sh).
run_checks() {
  local url=$1 out=$2; shift 2
  rm -f "$S/$out.out"
  "$HERE/preview_checks.sh" "$url" "$W" "$out" "$@" || { echo "$WHO: held, the checks did not run"; return 1; }
}
